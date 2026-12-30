-- Indicatoarele din nucleu arată singure drumul spre fiecare sală:
--   - cele 3 săgeți de pe podea se aprind pe rând, ca un val care curge spre tunel;
--   - holograma cu simbolul sălii (lupă, creier, balanță, țintă, scut, săbii) plutește
--     deasupra proiectorului și se leagănă puțin, ca să se vadă că e „vie”.
-- Animația e doar pe client (fiecare copil o vede la el), deci nu încarcă serverul.
-- Stă pe loc în lecții și când camera e departe de nucleu, ca să nu consume pe telefon.
-- Construit în Studio: Workspace.StatiaNeuron.Indicatoare.<Sala>, cu
--   Sageata1..Sageata3 (modele din piese de neon; 1 = cea mai apropiată de mijloc),
--   Proiector + Lentila (cu Beam-ul „Raza” și particulele „Scantei”)
--   și Holograma (PrimaryPart = Centru, invizibil, în mijlocul emblemei).
-- „Unde merg acum?”: sala recomandată (prima, în ordinea poveștii, din care copilul n-are
-- încă niciun card; dacă are din toate, cea cu cele mai puține) are săgețile mai rapide și
-- deasupra hologramei eticheta „URMEAZĂ”. Se recalculează când copilul primește un card nou
-- (atributul Carduri). Eticheta e construită în Studio, din cipul kitului de UI:
-- Indicatoare.Urmeaza (BillboardGui oprit, cu Cip.Text și vârful Varf); aici doar se mută.
-- „De ce acolo?”: motivul îl spune robotul, în balonul lui, când copilul intră în nucleu
-- (cel mult o dată la 30 s) și oricând îl atinge. (Vlad: „URMEAZĂ” singur nu spunea de ce.)
-- Piesele robotului au CanQuery oprit (să nu încurce clicurile din lecții), așa că pentru
-- atingere îl urmează o cutie invizibilă cu ClickDetector, doar cât copilul nu e în lecție.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Indicatoare = {}

local PERIOADA_VAL = 1.6 -- secunde pentru o trecere a valului peste cele 3 săgeți
local SALI = { "ScanLab", "BrainGym", "BalancePark", "PrecisionTrack", "ShieldBase", "Arena" }
local STINS = 0.65 -- transparența unei săgeți între două valuri (puțin vizibilă)
local LEGANARE = math.rad(28) -- cât se rotește holograma stânga-dreapta
local PERIOADA_LEGANARE = 5 -- secunde pentru o leganare completă
local PLUTIRE = 0.25 -- cât urcă și coboară holograma, în studs
local PERIOADA_PLUTIRE = 2.6
-- nucleul are ~60 de studs pe fiecare parte; mai departe de atât copilul e într-un tunel
-- sau într-o sală și nu mai vede indicatoarele
local DISTANTA_MAXIMA = 90
local CENTRU = Vector3.new(0, 300, 400)

local jucator = game:GetService("Players").LocalPlayer
local Carduri = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Carduri"))

local ORDINE = { "ScanLab", "BrainGym", "BalancePark", "PrecisionTrack", "ShieldBase" }
local PERIOADA_RECOMANDATA = 0.9 -- valul pe săgețile sălii recomandate curge mai repede

-- Ce spune robotul despre sala recomandată: ce nu știe încă să facă (din ce învață acolo)
local MOTIVE = {
	ScanLab = "Hai la Scan Lab! Încă n-am văzut destule exemple ca să recunosc lucruri.",
	BrainGym = "Hai la Brain Gym! Vreau să învăț să găsesc singur regula.",
	BalancePark = "Hai la Balance Park! Încă nu știu să fiu corect cu toată lumea.",
	PrecisionTrack = "Hai la Precision Track! Încă nu înțeleg exact ce-mi ceri.",
	ShieldBase = "Hai la Shield Base! Încă nu recunosc mesajele-capcană.",
}
local NUME_SALI = {
	ScanLab = "Scan Lab", BrainGym = "Brain Gym", BalancePark = "Balance Park",
	PrecisionTrack = "Precision Track", ShieldBase = "Shield Base",
}
local RAZA_NUCLEU = 55 -- de aici înăuntru copilul e în nucleu (lângă indicatoare)
local PAUZA_INTRE_INDEMNURI = 30 -- secunde
local CAT_STA_BALONUL = 7

-- Sala recomandată, după cardurile copilului (numele folderului: „Scan Lab” -> „ScanLab”)
local function salaRecomandata()
	local ok, avute = pcall(HttpService.JSONDecode, HttpService, jucator:GetAttribute("Carduri") or "{}")
	if not ok or type(avute) ~= "table" then
		avute = {}
	end
	local total, are = {}, {}
	-- întoarce sala și câte carduri are copilul deja de acolo
	for id, card in Carduri do
		if type(card) == "table" and card.Zona then
			local sala = card.Zona:gsub(" ", "")
			total[sala] = (total[sala] or 0) + 1
			if avute[id] then
				are[sala] = (are[sala] or 0) + 1
			end
		end
	end
	local alesa, minim = nil, math.huge
	for _, sala in ORDINE do
		local parte = (are[sala] or 0) / math.max(total[sala] or 1, 1)
		if (are[sala] or 0) == 0 then
			return sala, 0
		end
		if parte < minim then
			alesa, minim = sala, parte
		end
	end
	if minim < 1 then
		return alesa, are[alesa]
	end
	return nil, 0
end

-- Fraza robotului: unde să mergeți și de ce
local function motivul()
	local sala, avute = salaRecomandata()
	if not sala then
		return "Am fost peste tot! Hai să trecem nivelurile grele: dau piese noi în Atelier."
	end
	if avute == 0 then
		return MOTIVE[sala] or ("Hai la " .. (NUME_SALI[sala] or sala) .. "!")
	end
	return ("Mai am de învățat la %s! Acolo sunt carduri pe care încă nu le avem."):format(NUME_SALI[sala] or sala)
end

-- Robotul spune motivul o vreme, apoi balonul dispare (dacă între timp n-a zis altceva)
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local ultimulIndemn = -math.huge
local function spuneMotivul()
	local text = motivul()
	ultimulIndemn = os.clock()
	RobotClient.Spune(text)
	task.delay(CAT_STA_BALONUL, function()
		local robot = Workspace:FindFirstChild("Roboti") and Workspace.Roboti:FindFirstChild("Robot_" .. jucator.UserId)
		local balon = robot and robot.PrimaryPart and robot.PrimaryPart:FindFirstChild("Balon")
		if balon and balon.Enabled and balon.Fundal.Text.Text == text then
			RobotClient.Spune(nil)
		end
	end)
end

-- Poate robotul să vorbească acum? Nu în lecții, nu în cutscene-uri / Atelier (camera fixă).
local function liber()
	return jucator:GetAttribute("InLectie") ~= true
		and Workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable
end

-- Cutia invizibilă pe care o atingi ca să-ți spună robotul încotro
local function pornesteAtingerea()
	local cutie = Instance.new("Part")
	cutie.Name = "AtingeRobotul"
	cutie.Size = Vector3.new(2.2, 3.2, 2.2) -- cât un robot, cu tot cu cap și mers
	cutie.Transparency = 1
	cutie.Anchored, cutie.CanCollide, cutie.CanTouch, cutie.CastShadow = true, false, false, false
	cutie.CanQuery = true -- ClickDetector-ul are nevoie de ea
	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = 25
	detector.Parent = cutie
	detector.MouseClick:Connect(function()
		if liber() then
			spuneMotivul()
		end
	end)
	RunService.Heartbeat:Connect(function()
		local robot = Workspace:FindFirstChild("Roboti") and Workspace.Roboti:FindFirstChild("Robot_" .. jucator.UserId)
		if robot and liber() then
			cutie.CFrame = robot:GetPivot() * CFrame.new(0, 0.6, 0)
			cutie.Parent = Workspace
		else
			cutie.Parent = nil -- în lecții nu stă în calea clicurilor
		end
	end)
end

-- Când copilul intră în nucleu (venind dintr-o sală sau după intro), robotul îi spune
-- încotro. Verificăm de două ori pe secundă, nu la fiecare cadru.
local function pornesteIndemnul()
	local inauntru = false
	while true do
		task.wait(0.5)
		local corp = jucator.Character and jucator.Character:FindFirstChild("HumanoidRootPart")
		local acum = corp ~= nil and (corp.Position - CENTRU).Magnitude < RAZA_NUCLEU and liber()
		if acum and not inauntru and os.clock() - ultimulIndemn > PAUZA_INTRE_INDEMNURI then
			task.wait(1.5) -- să apuce copilul să vadă unde e
			if liber() then
				spuneMotivul()
			end
		end
		inauntru = acum
	end
end

function Indicatoare.Porneste()
	task.spawn(pornesteAtingerea)
	task.spawn(pornesteIndemnul)
	local folder = Workspace:WaitForChild("StatiaNeuron"):WaitForChild("Indicatoare", 30)
	if not folder then
		return
	end

	local sali = {}
	for _, nume in SALI do
		local sala = folder:WaitForChild(nume)
		local holograma = sala:WaitForChild("Holograma")
		-- modelele sunt Persistent în Studio (vin întregi); fără piesa din centru, GetPivot() ar
		-- da (0, 0, 0) și holograma s-ar muta acolo (la fel în Harta/Nucleu)
		while not holograma.PrimaryPart do
			task.wait(0.1)
		end
		local sageti = {}
		for i = 1, 3 do
			local s = sala:FindFirstChild("Sageata" .. i)
			if s then
				local piese = {}
				for _, p in s:GetChildren() do
					if p:IsA("BasePart") then
						table.insert(piese, p)
					end
				end
				sageti[i] = piese
			end
		end
		table.insert(sali, {
			Nume = sala.Name,
			Holograma = holograma,
			Start = holograma and holograma:GetPivot(),
			Sageti = sageti,
			-- fiecare sală pornește din alt punct, ca să nu clipească toate deodată
			Decalaj = #sali * 0.37,
		})
	end

	-- Sala recomandată: săgeți mai rapide și eticheta deasupra hologramei
	local semn = folder:FindFirstChild("Urmeaza")
	if semn then
		semn = semn:Clone() -- șablonul rămâne în Studio, neatins
		semn.Enabled = true
	else
		semn = Instance.new("BillboardGui") -- fără șablon: nicio etichetă (nu se vede nimic)
	end
	local inaltimeSemn = semn.StudsOffsetWorldSpace.Y
	local recomandata = nil
	local function actualizeazaRecomandarea()
		local nume = salaRecomandata()
		recomandata = nil
		semn.Parent = nil
		for _, sala in sali do
			if sala.Nume == nume and sala.Holograma then
				recomandata = sala
				semn.Adornee = sala.Holograma.PrimaryPart or sala.Holograma:FindFirstChildWhichIsA("BasePart", true)
				semn.Parent = sala.Holograma
			end
		end
	end
	actualizeazaRecomandarea()
	jucator:GetAttributeChangedSignal("Carduri"):Connect(actualizeazaRecomandarea)

	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		if jucator:GetAttribute("InLectie") == true
			or (Workspace.CurrentCamera.CFrame.Position - CENTRU).Magnitude > DISTANTA_MAXIMA then
			return
		end
		t += dt
		-- eticheta „URMEAZĂ” sare ușor, ca să atragă privirea
		semn.StudsOffsetWorldSpace = Vector3.new(0, inaltimeSemn + 0.25 * math.abs(math.sin(t * 3)), 0)
		for _, sala in sali do
			local faza = (t / (if sala == recomandata then PERIOADA_RECOMANDATA else PERIOADA_VAL) + sala.Decalaj) % 1
			for i, piese in sala.Sageti do
				-- valul trece prin săgeata i când faza ajunge la (i - 1) / 3
				local d = (faza - (i - 1) / 3) % 1
				local lumina = math.max(0, 1 - d * 3) -- 1 chiar când trece valul, apoi se stinge
				local transparenta = STINS - (STINS - 0.05) * lumina
				for _, p in piese do
					p.Transparency = transparenta
				end
			end
			if sala.Holograma then
				local unghi = LEGANARE * math.sin((t + sala.Decalaj * 3) * 2 * math.pi / PERIOADA_LEGANARE)
				local sus = PLUTIRE * math.sin((t + sala.Decalaj * 2) * 2 * math.pi / PERIOADA_PLUTIRE)
				sala.Holograma:PivotTo(sala.Start * CFrame.new(0, sus, 0) * CFrame.Angles(0, unghi, 0))
			end
		end
	end)
end

return Indicatoare
