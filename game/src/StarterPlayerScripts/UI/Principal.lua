-- Meniul principal: primul ecran după încărcare (la prima intrare, după intro).
-- În spate e stația adevărată, cu holograma din nucleu și ceilalți copii care trec, iar în
-- față stă robotul copilului. Butoanele:
--   JOACĂ        închide meniul; copilul se trezește în stație;
--   ARENA        cere direct teleportul spre quiz (Services/ArenaService), fără drumul până la portal;
--   ROBOTUL MEU  deschide Atelierul; la „Gata!” ne întoarcem aici;
--   SUNET        același buton ca în „⋯” (UI/SunetMeniu).
-- Cine se întoarce din Arenă nu mai vede meniul (atributul „DinArena”, pus de server): era
-- deja în joc.
--
-- Construit în Studio: StarterGui.MeniuPrincipal, cu Umbra (fundalul închis din stânga, ca
-- textul să se citească), Panou (Titlu, Salut, Joaca, Arena, Robot; butoanele au textul în
-- Eticheta), Sunet (Iconita, Eticheta, Tasta) și NumeRobot (Eticheta: numele și OVR-ul).
-- DisplayOrder e sub Atelier și Dex, ca ferestrele lor să se deschidă deasupra.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Mecanici = script.Parent.Parent:WaitForChild("Mecanici")
local Comun = require(Mecanici:WaitForChild("Comun"))
local Sunete = require(Mecanici:WaitForChild("Sunete"))
local Atelier = require(script.Parent:WaitForChild("Atelier"))
local SunetMeniu = require(script.Parent:WaitForChild("SunetMeniu"))
local Viu = require(script.Parent:WaitForChild("Viu"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local jucator = Players.LocalPlayer
local playerGui = jucator:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("MeniuPrincipal")
local panou = gui:WaitForChild("Panou")
local umbra = gui:WaitForChild("Umbra")
local butonSunet = gui:WaitForChild("Sunet")
local numeRobot = gui:WaitForChild("NumeRobot")
local meniuSus = playerGui:WaitForChild("Meniu") -- butoanele din dreapta sus, ascunse cât stă meniul

-- Scena: podeaua nucleului e la y = 300, centrul lui la (0, 300, 400). Camera privește spre
-- hologramă, cu robotul în dreapta cadrului (în stânga stau butoanele).
local PODEA = 300
local LOC_ROBOT = Vector3.new(4.7, PODEA, 429)
local CAMERA = CFrame.lookAt(Vector3.new(1.2, 304.2, 438), Vector3.new(0.9, 302.6, 400))
local UNGHI = 50
local PLUTIRE = 3.2 -- la ce înălțime stau roboții care nu ating podeaua
local LEGANARE = 0.35 -- cât se plimbă camera stânga-dreapta, în studs

local Principal = {}

local deschis = false
local inAtelier = false
local legatura = nil -- mișcarea camerei și a robotului cât stă meniul
local tinta = nil -- Attachment-ul la care vine robotul
local luminaRobot = nil
local salutDin = -10 -- când începe salutul robotului (două sărituri, la deschidere)

local textArena = panou.Arena.Eticheta.Text
gui.Enabled = false

local function cadrul()
	local t = os.clock()
	return CAMERA * CFrame.new(math.sin(t * 0.25) * LEGANARE, math.sin(t * 0.37) * LEGANARE * 0.4, 0)
end

-- Robotul privește spre cameră, respiră și se mai uită în jur
local function locRobot(robot)
	local t = os.clock()
	local sol = robot:GetAttribute("Sol")
	local y = if sol then sol + math.sin(t * 2) * 0.04 else PLUTIRE + math.sin(t * 2) * 0.15
	local f = (t - salutDin) / 0.9
	if f > 0 and f < 1 then
		y += math.abs(math.sin(f * math.pi * 2)) * 0.5
	end
	local p = LOC_ROBOT + Vector3.new(0, y, 0)
	return CFrame.lookAt(p, Vector3.new(CAMERA.X, p.Y, CAMERA.Z)) * CFrame.Angles(0, math.sin(t * 0.6) * 0.22, 0)
end

local function salutul(robot)
	local eticheta = robot.PrimaryPart and robot.PrimaryPart:FindFirstChild("Eticheta")
	local nume = if robot:GetAttribute("Numit") and eticheta then eticheta.Nume.Text else "Robotul tău"
	panou.Salut.Text = ("Salut, %s! %s te așteaptă."):format(jucator.DisplayName, nume)
	numeRobot.Eticheta.Text = ("%s  ·  OVR %d"):format(nume, robot:GetAttribute("OVR") or 0)
end

local function opresteScena()
	if legatura then
		legatura:Disconnect()
		legatura = nil
	end
	if tinta then
		tinta:Destroy()
		tinta = nil
	end
	if luminaRobot then
		luminaRobot:Destroy()
		luminaRobot = nil
	end
end

-- Comun.FixeazaCamera ascunde acoperișurile (pentru camerele de lecție, de sus); aici camera e
-- înăuntru, deci tavanul rămâne
local function fixeaza(faraClipire)
	Comun.FixeazaCamera(cadrul(), faraClipire, true)
	Comun.AcoperisuriVizibile(true)
end

local function pornesteScena(faraClipire)
	opresteScena()
	local robot = RobotClient.Asteapta()
	tinta = Instance.new("Attachment")
	tinta.Name = "TintaMeniu"
	tinta.Parent = Workspace.Terrain
	tinta.WorldCFrame = locRobot(robot)
	robot:PivotTo(tinta.WorldCFrame) -- direct în cadru, nu în zbor prin stație
	RobotClient.Trimite(tinta)
	-- o lumină caldă pe fața robotului: holograma îl luminează doar din spate
	local lumina = Instance.new("PointLight")
	lumina.Color = Color3.fromRGB(255, 240, 220)
	lumina.Brightness = 1.6
	lumina.Range = 11
	local loc = Instance.new("Attachment")
	loc.Position = Vector3.new(0, 1.5, -5) -- în fața lui
	lumina.Parent = loc
	loc.Parent = robot.PrimaryPart
	luminaRobot = loc
	fixeaza(faraClipire)
	legatura = RunService.RenderStepped:Connect(function()
		local camera = Workspace.CurrentCamera
		-- Roblox pune camera înapoi pe personaj când acesta apare (la intrare, după respawn)
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			fixeaza(true)
		end
		camera.CFrame = cadrul()
		camera.FieldOfView = UNGHI
		tinta.WorldCFrame = locRobot(robot)
	end)
end

function Principal.Deschis()
	return deschis
end

function Principal.Arata()
	if deschis or jucator:GetAttribute("InLectie") then
		return
	end
	deschis = true
	meniuSus.Enabled = false
	panou.Arena.Eticheta.Text = textArena
	salutul(RobotClient.Asteapta())
	pornesteScena()
	Sunete.Muzica(true)
	gui.Enabled = true
	umbra.BackgroundTransparency = 1
	TweenService:Create(umbra, TweenInfo.new(0.5), { BackgroundTransparency = 0 }):Play()
	Viu.Apar({ panou.Joaca, panou.Arena, panou.Robot, butonSunet }, 0.25, 0.09)
	salutDin = os.clock() + 0.7
end

function Principal.Ascunde()
	if not deschis then
		return
	end
	deschis = false
	inAtelier = false
	gui.Enabled = false
	opresteScena()
	RobotClient.Cheama()
	Comun.ElibereazaCamera()
	Sunete.Muzica(false)
	meniuSus.Enabled = true
end

-- ---------------- Butoanele ----------------
panou.Joaca.Activated:Connect(Principal.Ascunde)

-- Atelierul își așază singur robotul și camera. Când le dă drumul (la „Gata!”), camera revine
-- pe Custom: exact atunci o luăm înapoi, ca să nu se vadă stația o clipă între ele.
panou.Robot.Activated:Connect(function()
	if not deschis or inAtelier then
		return
	end
	inAtelier = true
	gui.Enabled = false
	opresteScena()
	Atelier.Arata(true)
	local camera = Workspace.CurrentCamera
	while deschis and camera.CameraType == Enum.CameraType.Scriptable do
		camera:GetPropertyChangedSignal("CameraType"):Wait()
	end
	if not deschis then
		return
	end
	inAtelier = false
	pornesteScena(true)
	salutul(RobotClient.Asteapta())
	gui.Enabled = true
end)

-- Răspunsul serverului (ArenaStare) îl spune și robotul (Main.client); aici îl scriem și sus
local cerutArena = 0
panou.Arena.Activated:Connect(function()
	if os.clock() - cerutArena < 4 then
		return
	end
	cerutArena = os.clock()
	Remotes.CereLectie:FireServer("Arena")
end)
jucator:GetAttributeChangedSignal("ArenaStareNr"):Connect(function()
	if deschis then
		panou.Salut.Text = jucator:GetAttribute("ArenaStare") or ""
	end
end)

SunetMeniu.LeagaCopia(butonSunet)

return Principal
