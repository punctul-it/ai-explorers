-- Partea de client a mecanicii „Găsește-mă, robotule!”: hide and seek cu robotul.
-- Robotul numără cu spatele, copilul aleargă și se ascunde lângă o ascunzătoare.
-- În antrenament robotul „se uită” unde te-ai ascuns; la test zona se schimbă, iar
-- robotul caută, loc cu loc, în ordinea primită de la server.
-- Ascunzătorile sunt locale: fiecare copil își vede doar lecția lui.
-- Stația e construită în Studio: Workspace.Statii.GasesteMa, cu
--   Locuri.Loc1..Loc8 (piese invizibile pe sol, cu fața spre centru), Centru (unde
--   numără robotul, cu spatele la teren), Camera (de sus, pentru căutare)
-- Ascunzătorile sunt modele în ReplicatedStorage.Modele.Ascunzatori (Butoi, Cutie, Tufa),
-- desenate la mărimea „Mare”; piesele numite „Culoare” iau culoarea din nivel.
--
-- Lecția are etapele din designul educațional (vezi și Mecanici/Etape):
--   1. Misiune: titlul GENERALIZARE și problema robotului;
--   2. Învață: Dot se ascunde de trei ori lângă butoaie roșii și mari, iar robotul
--      reține „roșu și mare” și caută pe lângă. Apoi copilul se ascunde, ghidat, lângă
--      butoaie diferite în rest, iar robotul prinde regula adevărată (butoiul);
--   3. Test: nivelul propriu-zis; 4. cardul de concept, la prima trecere a nivelului.
-- În Test, panoul „Robotul crede” (UI/RegulaRobot) arată după fiecare ascundere ce a
-- reținut robotul (Find-S), iar înainte de căutare se aprind locurile unde caută întâi.
-- La „Prinde-mă dacă poți” (Thompson sampling, fișa ALG-BRAIN-TS) deasupra fiecărui loc
-- stă borcanul robotului (bile verzi: te-a găsit aici; roșii: a căutat degeaba), iar cu
-- creierul Thompson, înainte de căutare, apare „visul” tras din fiecare borcan.
-- La „Unde nu m-aș ascunde” (Creier = "Arbore", fișa ALG-BRAIN-TREE), după ascunderi
-- copilul pune steaguri „nu”: robotul numără, copilul stă lângă un loc unde NU s-ar ascunde,
-- iar acolo apare un steag roșu. Apoi robotul își arată arborele (UI/ArboreRobot, ca în
-- Scan Lab) și caută întâi unde arborele zice „da”.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Comun = require(script.Parent:WaitForChild("Comun"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Lectie = require(UI:WaitForChild("Lectie"))
local Rezultat = require(UI:WaitForChild("Rezultat"))
local RegulaRobot = require(UI:WaitForChild("RegulaRobot"))
local ArboreRobot = require(UI:WaitForChild("ArboreRobot"))
local Etape = require(script.Parent:WaitForChild("Etape"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local jucator = Players.LocalPlayer
local statie = Workspace:WaitForChild("Statii"):WaitForChild("GasesteMa")
local locuri = statie:WaitForChild("Locuri")
local centru = statie:WaitForChild("Centru")
local pozitieCamera = statie:WaitForChild("Camera")
local sabloane = ReplicatedStorage:WaitForChild("Modele"):WaitForChild("Ascunzatori")

local RAZA = 5 -- cât de aproape de o ascunzătoare trebuie să stai (în studs, pe orizontală)
local NUMARATOARE = 6 -- câte secunde numără robotul
local MIC = 0.4 -- cât de mici sunt ascunzătorile „Mic” față de „Mare” (până la genunchi; cele mari sunt mai înalte decât personajul)
local LANGA = 4.8 -- cât de departe de ascunzătoare se oprește robotul când caută
local PLUTIRE_ROBOT = 2.2 -- cât de sus stă robotul care plutește
local PAUZA_LOC = 0.9 -- cât stă robotul la fiecare loc verificat

-- Demonstrația din etapa Învață (aceeași mereu: e scrisă, nu calculată)
local DEMO = {
	-- terenul de antrenament: Dot folosește Loc1..3 (butoaie roșii mari), copilul Loc6..8
	-- (butoaie de alte culori și mărimi)
	Antrenament = {
		{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
		{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
		{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
		{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mic" },
		{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
		{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
		{ Tip = "Butoi", Culoare = "Galben", Marime = "Mare" },
		{ Tip = "Butoi", Culoare = "Verde", Marime = "Mic" },
	},
	LocuriDot = { 1, 2, 3 },
	LocuriCopil = { 6, 7, 8 },
	DescrieriCopil = { [6] = "un butoi albastru mic", [7] = "un butoi galben mare", [8] = "un butoi verde mic" },
	-- terenul de test: Dot se ascunde la Loc3 (butoiul albastru mic)
	Test = {
		{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mare" },
		{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mare" },
		{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
		{ Tip = "Cutie", Culoare = "Verde", Marime = "Mic" },
		{ Tip = "Tufa", Culoare = "Galben", Marime = "Mic" },
		{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mic" },
		{ Tip = "Tufa", Culoare = "Verde", Marime = "Mic" },
		{ Tip = "Cutie", Culoare = "Galben", Marime = "Mic" },
	},
	LocDotTest = 3,
	-- unde caută robotul după ce a învățat „roșu și mare”, apoi după ce a învățat „butoi”
	CautareGresita = { 1, 2, 3 },
	CautareCorecta = { 3 },
}

local MISIUNE = {
	Titlu = "GENERALIZARE",
	Sub = "Misiunea: învață-l pe robot regula, nu locurile",
	Replici = {
		{ Replica = "Te găsesc doar unde te-am mai văzut? Sau și în locuri noi?", Vorbitor = "Robot" },
		{ Replica = "Un AI bun prinde regula din exemple și o folosește și în locuri noi. Asta e generalizarea.", Vorbitor = "Dot" },
		{ Replica = "Dar totul depinde de exemplele pe care i le dai. Uite ce se întâmplă când seamănă prea mult între ele.", Vorbitor = "Dot" },
	},
}

local GasesteMa = {}

local curenta = nil -- lecția în curs; o lecție nouă sau închiderea o înlocuiesc
local folder = nil
local modele = {} -- [index loc] = modelul ascunzătorii
local tinta = nil -- Attachment-ul la care stă robotul

-- Așteaptă; întoarce false dacă lecția s-a schimbat între timp
local function asteapta(lectie, secunde)
	task.wait(secunde)
	return curenta == lectie
end

local function inaltimeRobot()
	return RobotClient.Asteapta():GetAttribute("Sol") or PLUTIRE_ROBOT
end

-- Șterge evidențierile (Highlight) și semnele ✓/✗ de deasupra (SemnCorect, din
-- Comun.Evidentiaza); altfel semnele se adunau de la o rundă la alta.
local function stergeEvidentieri()
	for _, model in modele do
		for _, h in model:GetChildren() do
			if h:IsA("Highlight") or h.Name == "SemnCorect" then
				h:Destroy()
			end
		end
	end
end

-- Pune ascunzătorile nivelului pe cele 8 locuri (în locul celor de dinainte)
local function construiesteLocuri(lista)
	for _, model in modele do
		model:Destroy()
	end
	table.clear(modele)
	for i, a in lista do
		local loc = locuri:FindFirstChild("Loc" .. i)
		if loc then
			local model = sabloane[a.Tip]:Clone()
			for _, parte in model:GetDescendants() do
				if parte:IsA("BasePart") and parte.Name == "Culoare" then
					parte.Color = Config.Culori[a.Culoare]
				end
			end
			if a.Marime == "Mic" then
				model:ScaleTo(MIC)
			end
			model:PivotTo(loc.CFrame)
			model.Parent = folder
			modele[i] = model
		end
	end
end

-- Locul lângă care stă copilul acum (cel mai apropiat, dacă e destul de aproape)
local function locApropiat()
	local personaj = jucator.Character
	local radacina = personaj and personaj:FindFirstChild("HumanoidRootPart")
	if not radacina then
		return nil
	end
	local ales, minim = nil, RAZA
	for _, loc in locuri:GetChildren() do
		local d = radacina.Position - loc.Position
		local distanta = Vector3.new(d.X, 0, d.Z).Magnitude
		local index = tonumber(loc.Name:match("%d+"))
		if distanta <= minim and index and modele[index] then
			ales, minim = index, distanta
		end
	end
	return ales
end

-- ---------------- Borcanele (Thompson sampling) ----------------
local etichete = {} -- [index loc] = { Bile = TextLabel, Vis = TextLabel }
local FONT = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)

local function eticheta(parinte, inaltime, pozitieY)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, inaltime, 0)
	t.Position = UDim2.fromScale(0, pozitieY)
	t.BackgroundColor3 = Color3.fromRGB(13, 22, 38)
	t.BackgroundTransparency = 0.15
	t.TextColor3 = Color3.new(1, 1, 1)
	t.FontFace = FONT
	t.TextScaled = true
	t.RichText = true
	t.Parent = parinte
	local colt = Instance.new("UICorner")
	colt.CornerRadius = UDim.new(0, 8)
	colt.Parent = t
	return t
end

-- Pune (sau actualizează) borcanele deasupra locurilor: borcane[i] = { Verzi, Rosii }
local function arataBorcane(borcane)
	for i, b in borcane do
		local model = modele[i]
		if model then
			local e = etichete[i]
			if not e or not e.Bile.Parent then
				local gui = Instance.new("BillboardGui")
				gui.Name = "Borcan"
				gui.Size = UDim2.fromOffset(92, 58)
				gui.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y + 1.6, 0)
				gui.Adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
				local vis = eticheta(gui, 0.45, 0)
				vis.Visible = false
				e = { Bile = eticheta(gui, 0.5, 0.5), Vis = vis }
				gui.Parent = model
				etichete[i] = e
			end
			e.Bile.Text = ('<font color="#3ddc84">● %d</font>  <font color="#ff5a5a">● %d</font>'):format(b.Verzi, b.Rosii)
		end
	end
end

-- Visele lui Thompson, deasupra borcanelor (vise[i] = 0–1); nil le ascunde
local function arataVise(vise)
	for i, e in etichete do
		if vise and vise[i] then
			e.Vis.Text = ("vis %d%%"):format(math.floor(vise[i] * 100 + 0.5))
			e.Vis.TextColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(255, 211, 77), vise[i])
			e.Vis.Visible = true
		else
			e.Vis.Visible = false
		end
	end
end

-- Robotul merge lângă ascunzătoarea „index”, cu fața spre ea
local function robotLaLoc(index)
	local loc = locuri["Loc" .. index]
	local h = Vector3.new(0, inaltimeRobot(), 0)
	local langa = loc.Position + loc.CFrame.LookVector * LANGA
	tinta.WorldCFrame = CFrame.lookAt(langa + h, loc.Position + h)
end

-- Robotul stă în centru, cu spatele la teren, și numără. „mesaj” (opțional) e textul
-- numărătorii, cu %d pentru număr (la steagurile „nu”, robotul se poate uita).
local function numara(lectie, mesaj)
	tinta.WorldCFrame = centru.CFrame + Vector3.new(0, inaltimeRobot(), 0)
	for n = NUMARATOARE, 1, -1 do
		RobotClient.Spune((mesaj or "Nu mă uit! %d..."):format(n))
		if not asteapta(lectie, 1) then
			return false
		end
	end
	RobotClient.Spune(if mesaj then "Gata! Să vedem unde ești." else "Gata sau nu, vin!")
	return asteapta(lectie, 0.6)
end

local function iesire(definitiv)
	if definitiv then
		GasesteMa.Opreste()
	else
		GasesteMa.Curata()
	end
end

-- Antrenamentul: copilul se ascunde de câteva ori, robotul reține unde
local function antrenament(lectie)
	construiesteLocuri(lectie.Antrenament)
	local numar = 0
	while numar < lectie.Ascunderi do
		Lectie.Progres(("Antrenament %d/%d: ascunde-te cât numără!"):format(numar, lectie.Ascunderi))
		if not numara(lectie) then
			return false
		end
		local index = locApropiat()
		local r = index and Comun.Actiune("Ascuns", index)
		if curenta ~= lectie then
			return false
		end
		if not r or r.Invalid then
			RobotClient.Spune(if r then r.Mesaj else "Nu te-am văzut lângă nimic! Hai încă o dată.")
			if not asteapta(lectie, 2.2) then
				return false
			end
		else
			-- Find-S pe loc: robotul spune ce a șters, iar panoul taie căsuța care devine ORICE
			numar = r.Numar
			robotLaLoc(index)
			Comun.Evidentiaza(modele[index], true)
			if r.Bayes then
				-- creierul Bayes: primele 3 reguli cu procente, în loc de o singură regulă
				local primul = r.Bayes.Top[1]
				RobotClient.Spune(if primul
					then ("Notat! Cel mai probabil: %s (%d%%)."):format(primul.Text, math.floor(primul.P * 100 + 0.5))
					else "Notat!")
				RegulaRobot.ArataReguli(r.Bayes.Top, lectie.Regula)
			else
				RobotClient.Spune(r.Replica)
				RegulaRobot.Actualizeaza(r.Casute)
			end
			if not asteapta(lectie, 3) then
				return false
			end
			stergeEvidentieri()
			if r.Gata and r.Steaguri then
				-- arborele: întâi steagurile „nu” (steaguriNu, după antrenament)
				RobotClient.Spune(("Gata! Cred că te ascunzi lângă %s. Dar sunt sigur?"):format(r.Ipoteza))
				if not asteapta(lectie, 2.5) then
					return false
				end
			elseif r.Gata then
				lectie.Primele = r.Primele
				lectie.Caldura = r.Bayes and r.Bayes.Caldura
				RobotClient.Spune(if r.Bayes
					then "Gata! Am o hartă cu toate regulile posibile."
					else ("Gata! Cred că te ascunzi lângă %s."):format(r.Ipoteza))
				Lectie.Text("Robotul a învățat. Acum schimbăm terenul!")
				if not asteapta(lectie, 3) then
					return false
				end
			end
		end
	end
	return true
end

-- Un steag roșu „NU” lângă ascunzătoarea „index” (copil al modelului, ca să dispară odată
-- cu terenul de antrenament)
local function puneSteag(index)
	local model = modele[index]
	local loc = locuri:FindFirstChild("Loc" .. index)
	if not (model and loc) then
		return
	end
	local baza = loc.Position + loc.CFrame.RightVector * 2.2
	local stalp = Instance.new("Part")
	stalp.Name = "SteagNu"
	stalp.Anchored, stalp.CanCollide, stalp.CanQuery, stalp.CanTouch = true, false, false, false
	stalp.Size = Vector3.new(0.25, 6, 0.25)
	stalp.Color = Color3.fromRGB(230, 230, 235)
	stalp.Material = Enum.Material.SmoothPlastic
	stalp.CFrame = CFrame.new(baza + Vector3.new(0, 3, 0))
	stalp.Parent = model
	local panza = Instance.new("Part")
	panza.Name = "Panza"
	panza.Anchored, panza.CanCollide, panza.CanQuery, panza.CanTouch = true, false, false, false
	panza.Size = Vector3.new(0.1, 1.5, 2.2)
	panza.Color = Color3.fromRGB(255, 70, 70)
	panza.Material = Enum.Material.Neon
	panza.CFrame = CFrame.new(baza + Vector3.new(0, 5.2, 0)) * CFrame.new(0, 0, 1.1)
	panza.Parent = stalp
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(60, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0)
	gui.Adornee = panza
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
	t.TextColor3 = Color3.new(1, 1, 1)
	t.FontFace = FONT
	t.TextScaled = true
	t.Text = "NU"
	t.Parent = gui
	local colt = Instance.new("UICorner")
	colt.CornerRadius = UDim.new(0, 8)
	colt.Parent = t
	gui.Parent = panza
end

-- Steagurile „aici nu m-aș ascunde” (fișa ALG-BRAIN-TREE). Întoarce false dacă lecția
-- s-a închis între timp.
local function steaguriNu(lectie)
	RobotClient.Spune(nil)
	Etape.Dialog({
		{ Replica = "Robotul a văzut doar unde te-ai ascuns. Arată-i și unde NU te-ai ascunde!", Vorbitor = "Dot" },
		{ Replica = ("Pune %d steaguri „nu”. Un „nu” bine ales spune mai mult decât trei „da” la fel!"):format(lectie.SteaguriNu), Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end
	local numar = 0
	while numar < lectie.SteaguriNu do
		Lectie.Progres(("Steagul „nu” %d/%d: stai lângă un loc unde NU te-ai ascunde!"):format(numar + 1, lectie.SteaguriNu))
		if not numara(lectie, "Du-te lângă un loc unde NU te-ai ascunde! %d...") then
			return false
		end
		local index = locApropiat()
		local r = index and Comun.Actiune("MarcheazaNu", index)
		if curenta ~= lectie then
			return false
		end
		if not r or r.Invalid then
			RobotClient.Spune(if r then r.Mesaj else "Nu te-am văzut lângă nimic! Hai încă o dată.")
			if not asteapta(lectie, 2.2) then
				return false
			end
		else
			numar = r.Numar
			puneSteag(index)
			robotLaLoc(index)
			RobotClient.Spune(("Notat: aici NU. Lângă %s nu te ascunzi."):format(r.Loc))
			if not asteapta(lectie, 2.5) then
				return false
			end
			if r.Gata then
				-- arborele crescut din „da” și „nu”, în locul panoului „Robotul crede”
				lectie.Primele = r.Primele
				RegulaRobot.Ascunde()
				ArboreRobot.Arata(r.Arbore, "ascunzătoarea ta")
				RobotClient.Spune(r.Replica)
				Lectie.Text("Robotul și-a făcut întrebarea. Acum schimbăm terenul!")
				if not asteapta(lectie, 4) then
					return false
				end
			end
		end
	end
	return true
end

-- Testul: zona se schimbă, copilul se ascunde, robotul caută
local function test(lectie)
	if lectie.Mod == "Invata" then
		RobotClient.Spune("Schimbăm terenul!")
		construiesteLocuri(lectie.Test)
		if not asteapta(lectie, 1.5) then
			return
		end
		-- Creierul Bayes: harta de căldură. Fiecare ascunzătoare se colorează după cât de
		-- probabil e că regula ta o permite, cu procentul deasupra; robotul caută întâi
		-- unde e cel mai cald.
		if lectie.Caldura then
			local maxim = 0
			for _, c in lectie.Caldura do
				maxim = math.max(maxim, c)
			end
			local semne = {}
			for i, c in lectie.Caldura do
				local model = modele[i]
				if model then
					local h = Instance.new("Highlight")
					h.FillColor = Color3.fromRGB(255, 140, 40)
					h.OutlineColor = if c >= maxim - 1e-6 then Color3.fromRGB(255, 211, 77) else Color3.fromRGB(255, 140, 40)
					h.FillTransparency = 1 - 0.7 * c
					h.OutlineTransparency = 1 - c
					h.Parent = model
					table.insert(semne, h)
					local b = Instance.new("BillboardGui")
					b.Size = UDim2.fromOffset(64, 30)
					b.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y + 1.2, 0)
					b.Adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
					local t = Instance.new("TextLabel")
					t.Size = UDim2.fromScale(1, 1)
					t.BackgroundColor3 = Color3.fromRGB(13, 22, 38)
					t.BackgroundTransparency = 0.15
					t.TextColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(255, 160, 60), c)
					t.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
					t.TextScaled = true
					t.Text = ("%d%%"):format(math.floor(c * 100 + 0.5))
					t.Parent = b
					local colt = Instance.new("UICorner")
					colt.CornerRadius = UDim.new(0, 8)
					colt.Parent = t
					b.Parent = model
					table.insert(semne, b)
				end
			end
			Comun.FixeazaCamera(pozitieCamera)
			RobotClient.Spune("Caut întâi unde e cel mai cald!")
			Lectie.Text("Harta de căldură: cât de sigur e robotul pentru fiecare loc.")
			Lectie.Progres("")
			local ramas = asteapta(lectie, 5)
			for _, x in semne do
				x:Destroy()
			end
			Comun.ElibereazaCamera()
			if not ramas then
				return
			end
		-- Înainte de test, robotul arată unde va căuta întâi: copilul vede urmarea
		-- antrenamentului înainte să se ascundă (dacă a reținut și culoarea, se vede aici)
		elseif lectie.Primele and #lectie.Primele > 0 then
			-- galben: nu se confundă nici cu ascunzătorile albastre, nici cu verde/roșu
			-- de la „te-am găsit” / „nu e aici”
			local lumini = {}
			for _, i in lectie.Primele do
				local h = Instance.new("Highlight")
				h.FillColor = Color3.fromRGB(255, 211, 77)
				h.OutlineColor = Color3.fromRGB(255, 211, 77)
				h.FillTransparency = 0.78 -- abia colorat: culoarea ascunzătorii trebuie să rămână clară
				h.Parent = modele[i]
				table.insert(lumini, h)
			end
			Comun.FixeazaCamera(pozitieCamera) -- de sus, ca să se vadă tot terenul
			RobotClient.Spune("Aici caut întâi: la locurile luminate!")
			Lectie.Text("Locurile luminate: acolo caută robotul întâi.")
			Lectie.Progres("")
			local ramas = asteapta(lectie, 4)
			for _, h in lumini do
				h:Destroy()
			end
			Comun.ElibereazaCamera()
			if not ramas then
				return
			end
		end
		Lectie.Text("Acum robotul te caută!")
	end
	local runda = 1
	while runda <= lectie.Runde do
		Lectie.Progres(if lectie.Mod == "Invata"
			then ("Runda %d/%d: ascunde-te lângă %s (de fiecare dată în alt loc)."):format(runda, lectie.Runde, lectie.Regula)
			elseif lectie.Mod == "Prinde"
			then ("Runda %d/%d · creierul: %s. Ascunde-te unde nu caută!"):format(runda, lectie.Runde,
				if runda <= lectie.RundeSigur then "doar sigur" else "Thompson")
			else ("Runda %d/%d: ascunde-te unde nu se gândește să caute!"):format(runda, lectie.Runde))
		if not numara(lectie) then
			return
		end
		local index = locApropiat()
		if index then
			Comun.FixeazaCamera(pozitieCamera)
		end
		local r = index and Comun.Actiune("Cauta", index)
		if curenta ~= lectie then
			return
		end
		if not r or r.Invalid then
			Comun.ElibereazaCamera()
			RobotClient.Spune(if r then r.Mesaj else "Nu te-am văzut lângă nimic! Hai încă o dată.")
			if not asteapta(lectie, 2.5) then
				return
			end
		else
			-- „Prinde-mă dacă poți”: întâi spune cum alege unde caută (cu Thompson, visele)
			if r.Creier == "Thompson" then
				arataVise(r.Vise)
				RobotClient.Spune(if r.Explorare
					then "Am tras din fiecare borcan un vis... La un loc nesigur am visat mare. Încerc acolo!"
					else "Am tras din fiecare borcan un vis. Caut întâi unde am visat cel mai mare!")
				if not asteapta(lectie, 3) then
					return
				end
			elseif r.Creier == "Sigur" then
				RobotClient.Spune("Caut întâi unde e cel mai sigur: borcanul cu cele mai multe bile verzi!")
				if not asteapta(lectie, 2) then
					return
				end
			end
			-- Robotul caută, loc cu loc
			for _, i in r.Cautate do
				robotLaLoc(i)
				RobotClient.Spune("Hmm...")
				if not asteapta(lectie, PAUZA_LOC) then
					return
				end
				local gasit = i == index
				Comun.Evidentiaza(modele[i], gasit)
				RobotClient.Spune(if gasit then "Te-am găsit!" else "Nu e aici...")
				if not asteapta(lectie, if gasit then 1.2 else 0.5) then
					return
				end
			end
			Lectie.Progres(if lectie.Mod == "Invata"
				then (if r.Greseli == 0 then "Te-a găsit fără greșeli!" elseif r.Greseli == 1 then "A căutat o dată pe lângă." else ("A căutat de %d ori pe lângă."):format(r.Greseli))
				else (if #r.Cautate == 1 then "Te-a găsit din prima!" else ("Te-a găsit abia la încercarea %d!"):format(#r.Cautate)))
			if r.Ipoteza and r.Ipoteza ~= r.IpotezaVeche then
				RobotClient.Spune(("Aha, am învățat ceva! Acum caut lângă %s."):format(r.Ipoteza))
			end
			if r.Casute then
				RegulaRobot.Actualizeaza(r.Casute)
			end
			if r.Borcane then
				arataVise(nil)
				arataBorcane(r.Borcane)
			end
			if not asteapta(lectie, 2.5) then
				return
			end
			stergeEvidentieri()
			if r.CreierNou and not r.Final then
				-- după rundele cu „doar sigur”, Dot îi dă robotului creierul Thompson
				RobotClient.Spune(nil)
				Etape.Dialog({
					{ Replica = "Ai văzut? Robotul caută mereu întâi unde e cel mai sigur, așa că știi mereu unde să NU te ascunzi.", Vorbitor = "Dot" },
					{ Replica = "Îi dau un creier nou: Thompson sampling. Din fiecare borcan trage un „vis” la întâmplare.", Vorbitor = "Dot" },
					{ Replica = "Borcanele cu puține bile visează mai sălbatic, așa că mai încearcă și locuri nesigure. Acum păcălește-l, dacă poți!", Vorbitor = "Dot" },
				})
				if curenta ~= lectie then
					return
				end
			end
			if r.Final then
				RobotClient.Spune(nil)
				RegulaRobot.Ascunde()
				Comun.ArataRezultat(lectie, r.Final, iesire)
				return
			end
			Comun.ElibereazaCamera()
			runda += 1
		end
	end
end

-- La Învață: Dot e ascuns la DEMO.LocDotTest pe terenul de test, iar robotul caută în
-- ordinea dată. „replica” = ce spune Dot înainte (copilul apasă ca să pornească).
-- Întoarce false dacă lecția s-a închis între timp.
local function cautareDemo(lectie, ordine, replica)
	construiesteLocuri(DEMO.Test)
	Comun.FixeazaCamera(pozitieCamera)
	local ghid = Etape.ColoanaGhid(locuri["Loc" .. DEMO.LocDotTest], Color3.fromRGB(110, 225, 255))
	tinta.WorldCFrame = centru.CFrame + Vector3.new(0, inaltimeRobot(), 0)
	Lectie.Text("Unde caută robotul?")
	Etape.Dialog({ { Replica = replica, Vorbitor = "Dot" } })
	RobotClient.Spune("Gata sau nu, vin!")
	if not asteapta(lectie, 1.5) then
		ghid:Destroy()
		return false
	end
	for _, i in ordine do
		robotLaLoc(i)
		RobotClient.Spune("Hmm...")
		if not asteapta(lectie, PAUZA_LOC) then
			ghid:Destroy()
			return false
		end
		local gasit = i == DEMO.LocDotTest
		Comun.Evidentiaza(modele[i], gasit)
		RobotClient.Spune(if gasit then "Te-am găsit!" else "Nu e aici...")
		if not asteapta(lectie, if gasit then 1.4 else 0.8) then
			ghid:Destroy()
			return false
		end
	end
	ghid:Destroy()
	return true
end

-- Etapele Misiune și Învață, înainte de primul nivel. Întoarce false dacă lecția s-a
-- închis între timp.
local function misiuneSiInvata(lectie)
	tinta.WorldCFrame = centru.CFrame + Vector3.new(0, inaltimeRobot(), 0)

	-- 1. Misiunea
	Etape.Misiune(pozitieCamera, MISIUNE)
	if curenta ~= lectie then
		return false
	end

	-- 2. Învață, partea întâi: Dot se ascunde de trei ori lângă butoaie roșii și mari
	-- Explicațiile vin în dialogul lui Dot (jos, cu „atinge ca să continui”), ca să fie
	-- citite; sus rămâne doar ce ai de făcut acum, în câteva cuvinte.
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata("Privește robotul!", { Inchide = GasesteMa.Opreste })
	Lectie.Etapa("Invata")
	construiesteLocuri(DEMO.Antrenament)
	Etape.Dialog({
		{ Replica = "Am o regulă secretă: mă ascund mereu lângă un BUTOI.", Vorbitor = "Dot" },
		{ Replica = "Dar acum aleg doar butoaie roșii și mari. Fii atent ce învață robotul!", Vorbitor = "Dot" },
	})
	for _, i in DEMO.LocuriDot do
		robotLaLoc(i)
		Comun.Evidentiaza(modele[i], true)
		RobotClient.Spune("Te-am văzut lângă un butoi roșu mare!")
		if not asteapta(lectie, 1.6) then
			return false
		end
		stergeEvidentieri()
	end
	RobotClient.Spune("Am prins! Te ascunzi lângă butoaie roșii și mari.")
	if not asteapta(lectie, 2.2) then
		return false
	end
	local intrebare = "Acum mă ascund lângă butoiul albastru mic, cel cu lumină. Unde crezi că mă caută robotul?"
	if not cautareDemo(lectie, DEMO.CautareGresita, intrebare) then
		return false
	end
	Etape.Dialog({
		{ Replica = "Am căutat la lucruri roșii și mari... și nu erai acolo!", Vorbitor = "Robot" },
		{ Replica = "N-a greșit din prostie. Toate exemplele mele erau roșii și mari.", Vorbitor = "Dot" },
		{ Replica = "Așa că a crezut că și culoarea, și mărimea contează. A tocit exemplele!", Vorbitor = "Dot" },
		{ Replica = "Ajută-l tu: ascunde-te lângă 3 butoaie DIFERITE. Mergi la lumina galbenă!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end

	-- Învață, partea a doua: copilul se ascunde, ghidat, lângă butoaie diferite în rest
	stergeEvidentieri()
	construiesteLocuri(DEMO.Antrenament)
	Comun.ElibereazaCamera()
	tinta.WorldCFrame = centru.CFrame + Vector3.new(0, inaltimeRobot(), 0)
	Lectie.Text("Mergi la lumina galbenă!")
	for k, i in DEMO.LocuriCopil do
		Lectie.Progres(("Butoiul %d din %d"):format(k, #DEMO.LocuriCopil))
		local ghid = Etape.ColoanaGhid(locuri["Loc" .. i])
		while curenta == lectie and locApropiat() ~= i do
			task.wait(0.2)
		end
		ghid:Destroy()
		if curenta ~= lectie then
			return false
		end
		robotLaLoc(i)
		Comun.Evidentiaza(modele[i], true)
		RobotClient.Spune(("Te-am văzut lângă %s!"):format(DEMO.DescrieriCopil[i]))
		if not asteapta(lectie, 1.4) then
			return false
		end
		stergeEvidentieri()
	end
	RobotClient.Spune("Am prins! Te ascunzi lângă butoaie, orice culoare și mărime ar avea.")
	Lectie.Progres("")
	if not asteapta(lectie, 2.2) then
		return false
	end

	-- Același test: acum robotul caută direct la butoi
	if not cautareDemo(lectie, DEMO.CautareCorecta, "Mă ascund iar la butoiul albastru mic. Unde mă caută robotul acum?") then
		return false
	end
	Etape.Dialog({
		{ Replica = "A prins regula! Butoaiele tale erau diferite, deci singurul lucru comun a rămas BUTOIUL.", Vorbitor = "Dot" },
		{ Replica = "Asta e generalizarea: un AI bun învață regula, nu exemplele pe de rost.", Vorbitor = "Dot" },
		{ Replica = "Acum e rândul tău, cu regula ta secretă!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end

	-- Gata: serverul ține minte, iar terenul se golește pentru test
	Etape.Gata(lectie)
	stergeEvidentieri()
	construiesteLocuri({})
	RobotClient.Spune(nil)
	Comun.ElibereazaCamera()
	return true
end

function GasesteMa.Curata()
	curenta = nil
	Etape.Intrerupe() -- un tutorial pornit se oprește odată cu lecția (dialogul lui Dot, SARI TUTORIALUL)
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(modele)
	if tinta then
		tinta:Destroy()
		tinta = nil
	end
	table.clear(etichete)
	RobotClient.Spune(nil)
	RobotClient.Cheama()
	RegulaRobot.Ascunde()
	ArboreRobot.Ascunde()
	Lectie.Ascunde()
	Rezultat.Ascunde()
	Comun.ElibereazaCamera()
end

function GasesteMa.Opreste()
	GasesteMa.Curata()
	Remotes.OpresteLectia:FireServer()
end

function GasesteMa.Porneste(lectie)
	curenta = lectie
	folder = Instance.new("Folder")
	folder.Name = "ObiecteLectie"
	folder.Parent = Workspace
	tinta = Instance.new("Attachment")
	tinta.Name = "TintaRobot"
	tinta.Parent = centru
	RobotClient.Trimite(tinta)

	task.spawn(function()
		if Etape.TrebuieInvata(lectie) then
			local r = Etape.CuSari(lectie, misiuneSiInvata)
			if r == "sarit" then
				-- SARI TUTORIALUL: demonstrația a lăsat obiecte și camera pe loc, așa că
				-- strângem tot și pornim din nou lecția, direct cu testul
				if curenta == lectie then
					GasesteMa.Curata()
					-- o copie: firele rămase din tutorial verifică „curenta == lectie” și altfel
					-- ar trece verificarea și ar scrie peste test (bug găsit la verificarea din 10 dec)
					GasesteMa.Porneste(table.clone(lectie))
				end
				return
			elseif not r then
				return
			end
		end
		if curenta == lectie then
			GasesteMa.Incepe(lectie)
		end
	end)
end

-- 3. Testul: nivelul propriu-zis, cu punctaj
function GasesteMa.Incepe(lectie)
	-- Sus, doar ce ai de făcut, concret („la butoaie de culori și mărimi diferite”);
	-- regula și ce crede robotul stau în panoul din stânga (UI/RegulaRobot)
	local text = if lectie.Mod == "Invata"
		then lectie.Sfat
		elseif lectie.Mod == "Prinde"
		then "8 runde! Uită-te la borcane și ascunde-te unde robotul nu caută."
		else "Altcineva l-a antrenat. Păcălește-l: ascunde-te unde nu caută!"
	Lectie.Arata(text, { Inchide = GasesteMa.Opreste })
	Lectie.Etapa("Test")
	if lectie.Mod == "Prinde" then
		RegulaRobot.Ascunde() -- aici robotul gândește cu borcanele de deasupra locurilor
	elseif lectie.Creier == "Bayes" then
		RegulaRobot.ArataReguli({}, lectie.Regula)
	else
		RegulaRobot.Arata(lectie.Casute, if lectie.Mod == "Invata" then lectie.Regula else nil)
	end

	task.spawn(function()
		if lectie.Mod == "Invata" then
			RobotClient.Spune("Arată-mi unde te ascunzi! Număr până la 6.")
			if not asteapta(lectie, 2) or not antrenament(lectie) then
				return
			end
			if lectie.Creier == "Arbore" and not steaguriNu(lectie) then
				return
			end
		elseif lectie.Mod == "Prinde" then
			construiesteLocuri(lectie.Test)
			arataBorcane(lectie.Borcane)
			Comun.FixeazaCamera(pozitieCamera)
			Etape.Dialog({
				{ Replica = "Am câte un borcan pentru fiecare loc. Bilă verde: te-am găsit acolo. Bilă roșie: am căutat degeaba.", Vorbitor = "Robot" },
				{ Replica = ("Deocamdată știu doar de %s, așa că acolo am bile verzi."):format(lectie.IpotezaRobot), Vorbitor = "Robot" },
			})
			Comun.ElibereazaCamera()
			if curenta ~= lectie then
				return
			end
		else
			construiesteLocuri(lectie.Test)
			RobotClient.Spune(("Eu știu unde te ascunzi: lângă %s!"):format(lectie.IpotezaRobot))
			if not asteapta(lectie, 2.5) then
				return
			end
		end
		test(lectie)
	end)
end

return GasesteMa
