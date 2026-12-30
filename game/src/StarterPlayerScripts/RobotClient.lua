-- Partea de client a robotului companion.
-- Clientul calculează fizica propriului robot (serverul i-a dat-o), așa că schimbările
-- locale ale țintei îl mișcă de-adevăratelea, iar ceilalți jucători văd mișcarea.
-- Robotul are atributele puse de server la asamblare (ServerScriptService/Services/AsamblareRobot):
--   Sol  = cât coboară sub rădăcină (doar dacă merge pe sol, cu roată sau picioare)
--   Sus  = cât urcă deasupra rădăcinii
--   AspectMers = felul în care merge („Plutire”, „Roata”, „Picioare”), la fel AspectCap etc.
-- Ca să pară viu: clipește, iar când copilul stă pe loc câteva secunde robotul se întoarce
-- spre el, „respiră” (urcă și coboară puțin) și se mai uită în stânga și în dreapta.
-- (Am încercat și pași care se aud: la mers veneau ~8 ticuri pe secundă, exact ritmul vocii
-- lui Dot, și părea că vorbește cineva. Scoși.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local UI = script.Parent:WaitForChild("UI")
local Replica = require(UI:WaitForChild("Replica"))
local Scalare = require(UI:WaitForChild("Scalare"))

local jucator = Players.LocalPlayer

local APLECARE = math.rad(10) -- cât se apleacă în față robotul pe roată când merge
local UNGHI_PAS = math.rad(35) -- cât de mult își mișcă picioarele în față și în spate
local FRECVENTA_PAS = 1.6 -- câți radiani de pas la fiecare stud mers
local VITEZA_PAS_COMPLET = 6 -- de la ce viteză (studs/s) pașii sunt compleți
local RAZA_ROATA = 0.5
local PAUZA_PANA_LA_ODIHNA = 3 -- după câte secunde pe loc se întoarce robotul spre copil
local RESPIRATIE = 0.12 -- cât urcă și coboară robotul când stă, în studs
local PRIVIRE = math.rad(18) -- cât se uită în stânga și în dreapta
local CLIPIT = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)

local RobotClient = {}

local function robotulMeu()
	local roboti = Workspace:FindFirstChild("Roboti")
	return roboti and roboti:FindFirstChild("Robot_" .. jucator.UserId)
end

local function tintaJucator()
	local personaj = jucator.Character
	local radacina = personaj and personaj:FindFirstChild("HumanoidRootPart")
	return radacina and radacina:FindFirstChild("TintaRobot")
end

-- Serverul creează robotul după ce încarcă profilul, deci poate dura câteva secunde.
function RobotClient.Asteapta()
	return Workspace:WaitForChild("Roboti"):WaitForChild("Robot_" .. jucator.UserId)
end

-- Cât de sus stă robotul față de centrul personajului (HumanoidRootPart):
-- robotul pe sol stă cu roata/tălpile pe pământ, cel care plutește urcă și coboară.
function RobotClient.Inaltime()
	local robot = robotulMeu()
	local sol = robot and robot:GetAttribute("Sol")
	local personaj = jucator.Character
	local humanoid = personaj and personaj:FindFirstChildOfClass("Humanoid")
	local radacina = personaj and personaj:FindFirstChild("HumanoidRootPart")
	if sol and humanoid and radacina then
		return sol - humanoid.HipHeight - radacina.Size.Y / 2
	end
	return math.sin(os.clock() * 2) * Config.Robot.Plutire
end

-- Robotul pe roată se apleacă puțin în față cât merge
function RobotClient.Inclinare(merge)
	local robot = robotulMeu()
	if merge and robot and robot:GetAttribute("AspectMers") == "Roata" then
		return CFrame.Angles(-APLECARE, 0, 0)
	end
	return CFrame.identity
end

-- Animația de mers, pentru toți roboții din joc (fiecare client și-o calculează singur,
-- după viteza robotului): picioarele pășesc pe rând, roata se învârte.
-- Piesele mobile au o sudură „Articulatie” și atributele Articulatie, Baza, Pivot
-- (puse de AsamblareRobot pe server).
local stari = {} -- [robot] = { Pas, Rotire, Amplitudine }

local function unghi(articulatie, stare)
	if articulatie == "Picior1" then
		return math.sin(stare.Pas) * UNGHI_PAS * stare.Amplitudine
	elseif articulatie == "Picior2" then
		return -math.sin(stare.Pas) * UNGHI_PAS * stare.Amplitudine
	elseif articulatie == "Roata" then
		return -stare.Rotire
	end
	return 0
end

function RobotClient.PornesteMersul()
	local folder = Workspace:FindFirstChild("Roboti")
	if not folder then
		-- serverul creează dosarul la pornire; nu blocăm restul clientului cât așteptăm
		task.spawn(function()
			Workspace:WaitForChild("Roboti")
			RobotClient.PornesteMersul()
		end)
		return
	end
	folder.ChildRemoved:Connect(function(robot)
		stari[robot] = nil
	end)
	RunService.RenderStepped:Connect(function(dt)
		for _, robot in folder:GetChildren() do
			local radacina = robot.PrimaryPart
			if radacina then
				local v = radacina.AssemblyLinearVelocity
				local viteza = Vector3.new(v.X, 0, v.Z).Magnitude
				local stare = stari[robot] or { Pas = 0, Rotire = 0, Amplitudine = 0 }
				stari[robot] = stare
				stare.Pas += viteza * dt * FRECVENTA_PAS
				stare.Rotire += viteza * dt / RAZA_ROATA
				-- Picioarele se opresc lin când robotul stă pe loc
				local tinta = math.clamp(viteza / VITEZA_PAS_COMPLET, 0, 1)
				stare.Amplitudine += (tinta - stare.Amplitudine) * math.min(dt * 10, 1)

				for _, parte in robot:GetChildren() do
					local articulatie = parte:GetAttribute("Articulatie")
					local sudura = articulatie and parte:FindFirstChild("Articulatie")
					local baza, pivot = parte:GetAttribute("Baza"), parte:GetAttribute("Pivot")
					if sudura and baza and pivot then
						sudura.C0 = CFrame.new(pivot) * CFrame.Angles(unghi(articulatie, stare), 0, 0)
							* CFrame.new(-pivot) * baza
					end
				end
			end
		end
	end)
end

-- Emote-urile din lobby (UI/Emote, Harta/Lobby): o mișcare scurtă a robotului, adăugată
-- peste poziția lui lângă copil. Robotul e simulat de clientul copilului, deci toți văd mișcarea.
-- emote = { Nume, Start } sau nil
local emote = nil
local DURATE_EMOTE = { Salut = 1.4, Dans = 2.4, Salt = 1.2 }

local function miscareEmote()
	if not emote then
		return CFrame.identity
	end
	local t = os.clock() - emote.Start
	local durata = DURATE_EMOTE[emote.Nume] or 1
	if t >= durata then
		emote = nil
		return CFrame.identity
	end
	local f = t / durata
	if emote.Nume == "Salut" then
		-- se apleacă de două ori, ca o plecăciune veselă
		return CFrame.Angles(math.sin(f * math.pi * 4) * 0.35, 0, 0)
	elseif emote.Nume == "Dans" then
		-- leagăn stânga-dreapta, țopăit și o rotire întreagă la final
		local rotire = if f > 0.6 then (f - 0.6) / 0.4 * math.pi * 2 else 0
		return CFrame.new(math.sin(f * math.pi * 6) * 1.2, math.abs(math.sin(f * math.pi * 6)) * 0.8, 0)
			* CFrame.Angles(0, rotire, math.sin(f * math.pi * 6) * 0.3)
	else
		-- un salt înalt, cu o tumbă
		return CFrame.new(0, math.sin(f * math.pi) * 5, 0) * CFrame.Angles(f * math.pi * 2, 0, 0)
	end
end

function RobotClient.Emote(nume)
	if DURATE_EMOTE[nume] then
		emote = { Nume = nume, Start = os.clock() }
	end
end

-- Odihna: cât de întors e robotul spre copil (0 = privește înainte, 1 = spre copil).
-- Crește lin după PAUZA_PANA_LA_ODIHNA secunde pe loc și scade repede când copilul pleacă.
local odihna = 0
local peLocDin = os.clock()

local function miscareOdihna(merge, dt)
	if merge then
		peLocDin = os.clock()
	end
	local vrea = if os.clock() - peLocDin > PAUZA_PANA_LA_ODIHNA then 1 else 0
	odihna += (vrea - odihna) * math.min(dt * (if vrea > odihna then 1.5 else 6), 1)
	if odihna < 0.01 then
		return CFrame.identity
	end
	-- direcția spre copil, văzută de la robot (robotul stă la Config.Robot.Pozitie)
	local spreCopil = -Config.Robot.Pozitie * Vector3.new(1, 0, 1)
	local unghiSpreCopil = if spreCopil.Magnitude > 0.1 then math.atan2(-spreCopil.X, -spreCopil.Z) else 0
	local t = os.clock()
	local privire = PRIVIRE * math.sin(t * 0.7) * math.sin(t * 0.23) -- se uită în jur, neregulat
	local respiratie = RESPIRATIE * math.sin(t * 2)
	return CFrame.new(0, respiratie * odihna, 0) * CFrame.Angles(0, (unghiSpreCopil + privire) * odihna, 0)
end

function RobotClient.PornestePlutirea()
	RunService.Heartbeat:Connect(function(dt)
		local tinta = tintaJucator()
		if tinta then
			local humanoid = tinta.Parent.Parent:FindFirstChildOfClass("Humanoid")
			local merge = humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.1
			tinta.CFrame = CFrame.new(Config.Robot.Pozitie + Vector3.new(0, RobotClient.Inaltime(), 0))
				* RobotClient.Inclinare(merge) * miscareOdihna(merge or emote ~= nil, dt) * miscareEmote()
		end
	end)
end

-- Robotul clipește din când în când (doar pe ecranul acestui copil, dar e robotul lui)
function RobotClient.PornesteClipitul()
	task.spawn(function()
		while true do
			task.wait(2.5 + math.random() * 3)
			local robot = robotulMeu()
			local ecran = robot and robot:FindFirstChild("Ecran")
			local fata = ecran and ecran:FindFirstChild("Fata")
			if fata then
				for _, ochi in fata:GetChildren() do
					local deschis = ochi:GetAttribute("Deschis")
					if ochi:IsA("GuiObject") and typeof(deschis) == "UDim2" then
						ochi.Size = deschis
						local inchis = UDim2.new(deschis.X.Scale, deschis.X.Offset, deschis.Y.Scale * 0.1, 0)
						TweenService:Create(ochi, CLIPIT, { Size = inchis }):Play()
					end
				end
			end
		end
	end)
end

-- Trimite robotul la un Attachment din lume (de ex. lângă piedestalul de test).
function RobotClient.Trimite(atasament)
	local robot = RobotClient.Asteapta()
	robot.Urmarire.Attachment1 = atasament
	robot.Orientare.Attachment1 = atasament
end

-- Robotul se întoarce lângă jucător. Balonul de vorbă de până atunci (de ex. „Hmm...”
-- de la o lecție închisă) dispare; robotul poate vorbi din nou după aceea.
function RobotClient.Cheama()
	Replica.Ascunde()
	local robot = robotulMeu()
	local tinta = tintaJucator()
	if robot and tinta then
		robot.Urmarire.Attachment1 = tinta
		robot.Orientare.Attachment1 = tinta
		local balon = robot.PrimaryPart and robot.PrimaryPart:FindFirstChild("Balon")
		if balon then
			balon.Enabled = false
		end
	end
end

-- Pe telefon, balonul din Studio (300 x 76 px) acoperea prea mult: îl strângem pe text.
local TEXT_TELEFON = 14 -- mărimea literelor din balon
local LATIME_TELEFON = 190 -- cât poate fi de lat un rând
local function strangeBalonul(balon)
	local text = balon.Fundal.Text
	local limita = text:FindFirstChildOfClass("UITextSizeConstraint")
	local cerere = Instance.new("GetTextBoundsParams")
	cerere.Text = text.Text
	cerere.Font = text.FontFace
	cerere.Size = TEXT_TELEFON
	cerere.Width = LATIME_TELEFON
	local ok, marime = pcall(TextService.GetTextBoundsAsync, TextService, cerere)
	if ok and limita then
		limita.MaxTextSize = TEXT_TELEFON
		-- marginile din Studio: câte 5% în lateral și 12% sus și jos
		balon.Size = UDim2.fromOffset(math.ceil((marime.X + 8) / 0.9), math.ceil((marime.Y + 4) / 0.76))
	end
end

-- Balonul de vorbă e local: îl vede doar copilul care face lecția.
-- În lecții, pe telefon, replica apare ca mesaj mic sub panoul de sus (UI/Replica).
function RobotClient.Spune(text)
	local balon = RobotClient.Asteapta().PrimaryPart.Balon
	local telefon = Scalare.Telefon()
	if not text then
		Replica.Ascunde()
		balon.Enabled = false
		return
	end
	if telefon and jucator:GetAttribute("InLectie") == true and Replica.Arata(text) then
		balon.Enabled = false
		return
	end
	balon.Fundal.Text.Text = text
	if telefon then
		strangeBalonul(balon)
	end
	balon.Enabled = true
end

return RobotClient
