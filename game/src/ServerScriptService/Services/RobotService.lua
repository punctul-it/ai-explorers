-- Robotul companion: fiecare jucător primește unul, și-l construiește în Atelier
-- (cap, față, corp, mers, antenă, culoare), îl numește, iar robotul îl urmează.
-- Baza e construită în Studio: ServerStorage.Modele.RobotBaza, cu
--   Radacina (PrimaryPart invizibil, cu Attachment „Ancora” și BillboardGui-urile
--   Eticheta.Nume și Balon), Urmarire (AlignPosition), Orientare (AlignOrientation).
-- Piesele se pun peste bază în AsamblareRobot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local AsamblareRobot = require(script.Parent.AsamblareRobot)
local DataService = require(script.Parent.DataService)
local Statistici = require(script.Parent.Statistici)

local GRI = Color3.fromRGB(120, 135, 155)
local LUMINA = Color3.fromRGB(80, 220, 255)

local PAUZA_NUMIRE = 1 -- secunde între două încercări de numire
local PAUZA_ASPECT = 0.15 -- secunde între două schimbări de piesă

local RobotService = {}

local sablon = nil
local folder = nil
local roboti = {} -- [Player] = Model
local ultimaNumire = {} -- [Player] = os.clock()
local ultimulAspect = {} -- [Player] = os.clock()

-- Luminile robotului (piesele cu atributul „Lumina”) se aprind când primește un nume.
local function aprindeLuminile(robot)
	local aprins = robot:GetAttribute("Numit") == true
	for _, parte in robot:GetChildren() do
		if parte:IsA("BasePart") and parte:GetAttribute("Lumina") then
			parte.Color = if aprins then LUMINA else GRI
			parte.Material = if aprins then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

local function afiseazaNume(robot, numeAfisat)
	local eticheta = robot.PrimaryPart.Eticheta
	eticheta.Nume.Text = numeAfisat or ""
	eticheta.Enabled = numeAfisat ~= nil
	robot:SetAttribute("Numit", numeAfisat ~= nil)
	aprindeLuminile(robot)
end

-- Textul afișat altor jucători trebuie filtrat de Roblox. Întoarce nil la eroare.
local function filtreaza(player, text)
	local ok, rezultat = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
			:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		warn("[RobotService] filtrarea textului a eșuat:", rezultat)
		return nil
	end
	return rezultat
end

local function legaDePersonaj(player, robot, personaj)
	local radacina = personaj:WaitForChild("HumanoidRootPart", 10)
	if not radacina or personaj.Parent == nil or robot.Parent == nil then
		return
	end
	local tinta = Instance.new("Attachment")
	tinta.Name = "TintaRobot"
	tinta.Position = Config.Robot.Pozitie
	tinta.Parent = radacina
	robot.Urmarire.Attachment1 = tinta
	robot.Orientare.Attachment1 = tinta
	robot:PivotTo(tinta.WorldCFrame)
	robot.PrimaryPart.Anchored = false
	robot.PrimaryPart:SetNetworkOwner(player)
end

local function laNumire(player, nume)
	if type(nume) ~= "string" then
		return false, "Numele nu e valid."
	end
	local acum = os.clock()
	if ultimaNumire[player] and acum - ultimaNumire[player] < PAUZA_NUMIRE then
		return false, "Stai o secundă și mai încearcă!"
	end
	ultimaNumire[player] = acum

	local robot, profil = roboti[player], DataService.Obtine(player)
	if not (robot and profil) then
		return false, "Robotul tău încă se trezește. O secundă!"
	end

	nume = nume:gsub("%c", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
	local lungime = utf8.len(nume)
	if not lungime or lungime < Config.Robot.NumeMin or lungime > Config.Robot.NumeMax then
		return false, ("Numele trebuie să aibă între %d și %d litere."):format(Config.Robot.NumeMin, Config.Robot.NumeMax)
	end

	local filtrat = filtreaza(player, nume)
	if not filtrat then
		return false, "Nu am putut verifica numele. Mai încearcă o dată."
	end
	if filtrat ~= nume then
		return false, "Numele ăsta nu e voie. Alege altul!"
	end

	profil.Robot.Nume = nume
	afiseazaNume(robot, filtrat)
	-- Salvarea prinde și piesele alese în Atelier (acolo se apasă „Gata!”)
	task.spawn(DataService.Salveaza, player)
	return true, filtrat
end

-- Copilul a ales o piesă în Atelier: robotul se reconstruiește pe loc.
-- Se salvează la „Gata!” (laNumire) sau la ieșirea din joc.
local function laSchimbareAspect(player, categorie, id)
	local robot, profil = roboti[player], DataService.Obtine(player)
	if not (robot and profil) or type(categorie) ~= "string" or type(id) ~= "string" then
		return false
	end
	local optiune = Config.Robot.Optiune(categorie, id)
	if not optiune then
		return false
	end
	-- piesele-recompensă se pot alege doar după ce sunt deblocate
	if not Config.Robot.Deblocat(optiune, Statistici.Progres(profil)) then
		return false
	end
	local acum = os.clock()
	if ultimulAspect[player] and acum - ultimulAspect[player] < PAUZA_ASPECT then
		return false
	end
	ultimulAspect[player] = acum

	profil.Robot.Aspect[categorie] = id
	profil.Robot.Aspect = AsamblareRobot.Asambleaza(robot, profil.Robot.Aspect, Statistici.Progres(profil))
	aprindeLuminile(robot)
	-- Piesele noi s-au sudat de rădăcină; clientul rămâne cel care mișcă robotul
	if not robot.PrimaryPart.Anchored then
		pcall(robot.PrimaryPart.SetNetworkOwner, robot.PrimaryPart, player)
	end
	return true
end

function RobotService.Init()
	sablon = ServerStorage:WaitForChild("Modele"):WaitForChild("RobotBaza")

	folder = Instance.new("Folder")
	folder.Name = "Roboti"
	folder.Parent = Workspace

	ReplicatedStorage.Remotes.NumesteRobot.OnServerInvoke = laNumire
	ReplicatedStorage.Remotes.SchimbaAspect.OnServerInvoke = laSchimbareAspect
	-- Copilul e în meniul principal, în intro sau în Atelier: robotul lui nu se vede la ceilalți
	-- (ascunderea o face fiecare client, vezi Mecanici/Comun)
	ReplicatedStorage.Remotes.Pregatire.OnServerEvent:Connect(function(player, da)
		local robot = roboti[player]
		if robot then
			robot:SetAttribute("InPregatire", if da == true then true else nil)
		end
	end)
	-- Emote-urile din lobby: serverul doar le anunță pe robot (atributul „Emote”), ca toți
	-- copiii să vadă emoji-ul deasupra lui; mișcarea o face clientul copilului (RobotClient)
	local EMOTE = { Salut = true, Dans = true, Salt = true }
	local ultimulEmote = {}
	ReplicatedStorage.Remotes.Emote.OnServerEvent:Connect(function(player, nume)
		local robot = roboti[player]
		local acum = os.clock()
		if not robot or not EMOTE[nume] or (ultimulEmote[player] and acum - ultimulEmote[player] < 1.5) then
			return
		end
		ultimulEmote[player] = acum
		robot:SetAttribute("Emote", ("%s:%d"):format(nume, math.floor(acum * 10)))
	end)
	Players.PlayerRemoving:Connect(function(player)
		ultimulEmote[player] = nil
	end)
end

function RobotService.Adauga(player, profil)
	local robot = sablon:Clone()
	robot.Name = "Robot_" .. player.UserId
	robot:SetAttribute("Proprietar", player.UserId)
	robot:SetAttribute("InPregatire", true) -- până când clientul lui spune că umblă prin stație
	robot.PrimaryPart.Anchored = true
	robot.PrimaryPart.Balon.Enabled = false

	profil.Robot.Aspect = AsamblareRobot.Asambleaza(robot, profil.Robot.Aspect, Statistici.Progres(profil))
	Statistici.PunePeRobot(robot, profil)
	local nume = profil.Robot.Nume
	afiseazaNume(robot, if nume ~= "" then filtreaza(player, nume) or "Robot" else nil)
	if player.Parent ~= Players then
		robot:Destroy()
		return
	end

	robot.Parent = folder
	robot:AddPersistentPlayer(player)
	roboti[player] = robot

	player.CharacterAdded:Connect(function(personaj)
		legaDePersonaj(player, robot, personaj)
	end)
	-- Cât jucătorul reapare, robotul rămâne pe loc în aer
	player.CharacterRemoving:Connect(function()
		if robot.Parent then
			robot.PrimaryPart.Anchored = true
		end
	end)
	if player.Character then
		task.spawn(legaDePersonaj, player, robot, player.Character)
	end
end

-- După fiecare lecție: statisticile robotului se recalculează din profil
function RobotService.ActualizeazaStatistici(player)
	local robot, profil = roboti[player], DataService.Obtine(player)
	if robot and profil then
		Statistici.PunePeRobot(robot, profil)
	end
end

function RobotService.Scoate(player)
	if roboti[player] then
		roboti[player]:Destroy()
	end
	roboti[player] = nil
	ultimaNumire[player] = nil
	ultimulAspect[player] = nil
end

return RobotService
