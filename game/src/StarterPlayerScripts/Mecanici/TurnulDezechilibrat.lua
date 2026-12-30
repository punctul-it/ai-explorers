-- Partea de client a mecanicii „Turnul dezechilibrat”: copilul alege exemplele de
-- antrenament în editor, apoi valul de inamici merge pe traseu. Turnurile îi „împușcă”
-- doar pe cei pe care serverul spune că i-au recunoscut; ceilalți lovesc nucleul.
-- Stația e construită în Studio: Workspace.Statii.TurnulDezechilibrat, cu
--   Traseu.P1..Pn (punctele drumului, în ordine), Turnuri.TurnN (atribut „Punct” = la ce
--   punct lovește, și Cap.Varf = de unde pleacă raza), Nucleu.Punct, LocRobot, Camera.
-- Modelul inamicului: ReplicatedStorage.Modele.Inamic (piesa „Culoare” se recolorează;
-- atributul „Inaltime” = cât plutește deasupra drumului).
--
-- Lecția are etapele din designul educațional (vezi și Mecanici/Etape):
--   1. Misiune: titlul BIAS și problema turnurilor;
--   2. Învață: Dot antrenează turnurile cu 3 exemple roșii și doar unul albastru, iar
--      jumătate din albaștri trec. Apoi copilul schimbă un exemplu roșu pe albastru și
--      valul e oprit tot (valurile se calculează pe server, acțiunea „Demo”);
--   3. Test: nivelul propriu-zis; 4. cardul de concept, la prima trecere a nivelului.
-- La „Supraviețuire” (AI Director, fișa ALG-BAL-DIRECTOR) sunt 6 valuri la rând: după
-- fiecare, panoul UI/Termometru arată termometrul Directorului, Dot spune ce a hotărât
-- (culoare nouă, pauză sau „ține-o așa”), iar editorul se redeschide cu locurile noi.
-- La „Turnuri care votează” și „Robotul greu” (Mod = "Boost", AdaBoost, fișa ALG-BAL-ADA)
-- roboții (inamici și prieteni) au semne: coif, ochi roșii, antenă, armură (modelele din
-- ReplicatedStorage.Modele.Semne, puse peste inamic). Stau în șir pe traseu, cu eticheta
-- INAMIC sau PRIETEN. Copilul pune turnurile în editor (fiecare pe un semn); la fiecare
-- schimbare, roboții la care s-a greșit cresc (greutatea AdaBoost), deasupra turnurilor
-- din stație apare semnul și votul, iar panoul UI/VotTurnuri arată erorile și voturile.
-- La „Votați!”, roboții trec pe traseu: inamicii opriți sunt loviți, prietenii trec.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Comun = require(script.Parent:WaitForChild("Comun"))
local Sunete = require(script.Parent:WaitForChild("Sunete"))
local Etape = require(script.Parent:WaitForChild("Etape"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Lectie = require(UI:WaitForChild("Lectie"))
local Rezultat = require(UI:WaitForChild("Rezultat"))
local Program = require(UI:WaitForChild("Program"))
local TablaCurbe = require(UI:WaitForChild("TablaCurbe"))
local Termometru = require(UI:WaitForChild("Termometru"))
local VotTurnuri = require(UI:WaitForChild("VotTurnuri"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local sablonInamic = ReplicatedStorage:WaitForChild("Modele"):WaitForChild("Inamic")
local statie = Workspace:WaitForChild("Statii"):WaitForChild("TurnulDezechilibrat")
local traseu = statie:WaitForChild("Traseu")
local turnuri = statie:WaitForChild("Turnuri")
local punctNucleu = statie:WaitForChild("Nucleu"):WaitForChild("Punct")
local locRobot = statie:WaitForChild("LocRobot")
local pozitieCamera = statie:WaitForChild("Camera")

local VITEZA = 14            -- studs pe secundă
local PAUZA_INTRE = 0.7      -- secunde între doi inamici
local ROSU = Color3.fromRGB(255, 70, 70)
local TEXTE_EDITOR = {
	Blocuri = "Exemple",
	Program = "Antrenament",
	Gol = "Atinge exemplele de jos ca să antrenezi turnurile.",
	Indiciu = "Atinge un exemplu ca să-l schimbi.",
	Porneste = "Pornește",
}

-- Demonstrația din etapa Învață: nivelul 1 (roșii și albaștri, câte 2 exemple ajung).
-- Serverul calculează valul pe nivelul 1, oricare ar fi nivelul lecției.
local DEMO = {
	Blocuri = {
		{ Text = "Exemplu roșu", Culoare = "Rosu" },
		{ Text = "Exemplu albastru", Culoare = "Albastru" },
	},
	Locuri = 4,
	ExempleDot = { 1, 1, 1, 2 }, -- 3 roșii, un singur albastru
}

local MISIUNE = {
	Titlu = "BIAS",
	Sub = "Misiunea: antrenează turnurile pe TOȚI inamicii",
	Replici = {
		{ Replica = "Turnurile mele opresc doar inamicii pe care îi recunosc.", Vorbitor = "Robot" },
		{ Replica = "Și recunosc doar ce au văzut în exemple. Ce lipsește din date, scapă!", Vorbitor = "Dot" },
		{ Replica = "Asta se numește BIAS. Hai să vezi cum arată.", Vorbitor = "Dot" },
	},
}

local TurnulDezechilibrat = {}

local curenta = nil -- lecția în curs; o lecție nouă sau închiderea o înlocuiesc
local folder = nil
local tinta = nil
local culoareNucleu = punctNucleu.Color
local ultimeleExemple = {} -- [id lecție] = exemplele alese, pentru „Încearcă din nou”

-- Punctele traseului, în ordine (P1, P2, ...)
local function puncte()
	local lista = {}
	local i = 1
	while traseu:FindFirstChild("P" .. i) do
		table.insert(lista, traseu["P" .. i].Position)
		i += 1
	end
	return lista
end

-- Turnurile, după punctul la care lovesc
local function turnuriDupaPunct()
	local rez = {}
	for _, t in turnuri:GetChildren() do
		rez[t:GetAttribute("Punct")] = t
	end
	return rez
end

-- Inamicii sunt mai mari decât modelul din Studio: camera stă sus, ca să se vadă tot
-- traseul, iar pe telefon modelul de mărime normală abia se vedea.
local SCARA_INAMIC = 1.5

local function inamic(tip)
	local model = sablonInamic:Clone()
	model:ScaleTo(SCARA_INAMIC)
	model.Culoare.Color = Config.Culori[tip] or model.Culoare.Color
	model.Parent = folder
	return model
end

-- O rază scurtă de la turn la inamic, apoi inamicul se micșorează și dispare
local function loveste(turn, model)
	local varf = turn.Cap.Varf
	local tinta2 = Instance.new("Attachment")
	tinta2.Parent = model.PrimaryPart
	local raza = Instance.new("Beam")
	raza.Attachment0, raza.Attachment1 = varf, tinta2
	raza.Color = ColorSequence.new(Color3.fromRGB(80, 220, 255))
	raza.LightEmission, raza.Width0, raza.Width1, raza.FaceCamera = 1, 0.5, 0.25, true
	raza.Parent = model
	Sunete.Corect()
	turn.Cap.Size = Vector3.new(3.2, 3.2, 3.2)
	task.delay(0.15, function()
		turn.Cap.Size = Vector3.new(2.6, 2.6, 2.6)
	end)
	local start = os.clock()
	while model.Parent and os.clock() - start < 0.25 do
		model:ScaleTo(SCARA_INAMIC * math.max(1 - (os.clock() - start) / 0.25, 0.05))
		task.wait()
	end
	model:Destroy()
end

-- Nucleul clipește roșu când e lovit
local function nucleuLovit()
	punctNucleu.Color = ROSU
	Sunete.Gresit()
	TweenService:Create(punctNucleu, TweenInfo.new(0.5), { Color = culoareNucleu }):Play()
end

-- Un inamic merge punct cu punct; dacă e oprit, turnul lui îl lovește la punctul acela
-- prieten = true (AdaBoost): dacă trece, nu lovește nucleul (un prieten are voie să intre)
local function mergi(lectie, model, drum, puncteOprire, oprit, turn, laFinal, prieten)
	-- cât de sus plutește inamicul deasupra drumului (atributul „Inaltime” al modelului;
	-- fără el, stă pe drum)
	local inaltime = Vector3.new(0, if model:GetAttribute("Inaltime") then model:GetAttribute("Inaltime") * SCARA_INAMIC
		else model.PrimaryPart.Size.Y / 2 - 0.2, 0)
	model:PivotTo(CFrame.lookAt(drum[1] + inaltime, drum[2] + inaltime))
	-- legănarea de plutire: un mic sus-jos și o înclinare, fiecare inamic în ritmul lui
	local faza = math.random() * math.pi * 2
	for i = 2, #drum do
		local a, b = drum[i - 1] + inaltime, drum[i] + inaltime
		local durata = (b - a).Magnitude / VITEZA
		local t0 = os.clock()
		while os.clock() - t0 < durata do
			if curenta ~= lectie or not model.Parent then
				return
			end
			local p = a:Lerp(b, (os.clock() - t0) / durata)
			local leagan = math.sin(os.clock() * 9 + faza)
			model:PivotTo(CFrame.lookAt(p, b) * CFrame.new(0, leagan * 0.25, 0) * CFrame.Angles(0, 0, leagan * 0.1))
			task.wait()
		end
		if oprit and puncteOprire == i then
			loveste(turn, model)
			laFinal(true)
			return
		end
	end
	model:Destroy()
	if prieten then
		Sunete.Corect()
	else
		nucleuLovit()
	end
	laFinal(false)
end

function TurnulDezechilibrat.Curata()
	curenta = nil
	Etape.Intrerupe() -- un tutorial pornit se oprește odată cu lecția (dialogul lui Dot, SARI TUTORIALUL)
	if folder then
		folder:Destroy()
		folder = nil
	end
	if tinta then
		tinta:Destroy()
		tinta = nil
	end
	punctNucleu.Color = culoareNucleu
	RobotClient.Spune(nil)
	RobotClient.Cheama()
	Lectie.Ascunde()
	Rezultat.Ascunde()
	Program.Ascunde()
	TablaCurbe.Ascunde()
	Termometru.Ascunde()
	VotTurnuri.Ascunde()
	-- etichetele de vot de deasupra turnurilor (AdaBoost)
	for _, t in turnuri:GetChildren() do
		local eticheta = t:FindFirstChild("VotTurn")
		if eticheta then
			eticheta:Destroy()
		end
	end
	Comun.ElibereazaCamera()
end

function TurnulDezechilibrat.Opreste()
	TurnulDezechilibrat.Curata()
	Remotes.OpresteLectia:FireServer()
end

local function iesire(definitiv)
	if definitiv then
		TurnulDezechilibrat.Opreste()
	else
		TurnulDezechilibrat.Curata()
	end
end

-- Animează un val: inamicii merg pe traseu, cei opriți sunt loviți de turnuri.
-- Întoarce true când au ajuns toți, false dacă lecția s-a închis între timp.
local function animeazaVal(lectie, inamici, pauza)
	local drum = puncte()
	local dupaPunct = turnuriDupaPunct()
	local puncteTurn = {}
	for punct in dupaPunct do
		table.insert(puncteTurn, punct)
	end
	table.sort(puncteTurn)

	local total, oprite, trecuti = #inamici, 0, 0
	local function progres()
		Lectie.Progres(("Opriți: %d · Au trecut: %d · Mai vin: %d"):format(oprite, trecuti, total - oprite - trecuti))
	end
	RobotClient.Spune("Atenție, vin!")
	progres()

	for i, date in inamici do
		if curenta ~= lectie then
			return false
		end
		-- Inamicii opriți se împart pe rând între turnuri
		local punct = puncteTurn[(i - 1) % #puncteTurn + 1]
		task.spawn(mergi, lectie, inamic(date.Tip), drum, punct, date.Oprit, dupaPunct[punct], function(aFostOprit)
			if curenta ~= lectie then
				return
			end
			if aFostOprit then
				oprite += 1
			else
				trecuti += 1
				RobotClient.Spune("Pe ăsta nu l-am recunoscut!")
			end
			progres()
		end)
		task.wait(pauza or PAUZA_INTRE)
	end

	-- Așteaptă să ajungă toți (opriți sau la nucleu)
	while curenta == lectie and oprite + trecuti < total do
		task.wait(0.1)
	end
	task.wait(0.8)
	RobotClient.Spune(nil)
	return curenta == lectie
end

local function val(lectie, exemple)
	ultimeleExemple[lectie.Id] = exemple
	local raspuns = Comun.Actiune("Lanseaza", exemple)
	if curenta ~= lectie then
		return
	end
	if not raspuns then
		-- cererea n-a ajuns (rețea, prea multe apăsări): editorul revine, cu exemplele puse
		Lectie.Progres("Ceva n-a mers. Mai apasă o dată pe buton.")
		Program.Arata(lectie.Blocuri, lectie.Locuri, exemple, function(e)
			task.spawn(val, lectie, e)
		end, TEXTE_EDITOR)
		return
	end
	if not animeazaVal(lectie, raspuns.Inamici) then
		return
	end
	-- Recall pe fiecare culoare (fișa ALG-BAL-RECALL): câteva secunde înainte de rezultat,
	-- ca să se vadă dacă o culoare a trecut toată, chiar cu o notă mare
	if raspuns.Final.PeCulori and lectie.Curbe then
		TablaCurbe.ArataRecall(raspuns.Final.PeCulori)
		RobotClient.Spune("Hai să vedem pe fiecare culoare!")
		task.wait(3.2)
		if curenta ~= lectie then
			return
		end
	end
	Lectie.Ascunde()
	TablaCurbe.Ascunde()
	Comun.ArataRezultat(lectie, raspuns.Final, iesire)
end

-- Editorul de exemple al demonstrației; așteaptă până apasă copilul „Pornește valul”.
-- Întoarce exemplele alese sau nil dacă lecția s-a închis între timp.
local function asteaptaExemple(lectie, initial)
	local alese = nil
	Program.Arata(DEMO.Blocuri, DEMO.Locuri, initial, function(exemple)
		alese = exemple
	end, TEXTE_EDITOR)
	-- Sus, pasul următor se schimbă pe măsură ce copilul lucrează: scoate un roșu,
	-- pune un albastru, pornește valul
	Program.CandSeSchimba(function(exemple)
		local albastre = 0
		for _, index in exemple do
			if DEMO.Blocuri[index].Culoare == "Albastru" then
				albastre += 1
			end
		end
		Lectie.Progres(if #exemple < DEMO.Locuri then "Acum atinge „Exemplu albastru” de jos, ca să-l pui."
			elseif albastre >= 2 then "Gata! Apasă PORNEȘTE VALUL."
			else "Atinge un exemplu roșu ca să-l scoți.")
	end)
	while curenta == lectie and not alese do
		task.wait(0.1)
	end
	return if curenta == lectie then alese else nil
end

-- Un val al demonstrației, calculat de server pe nivelul 1. Întoarce rezultatul
-- ({ Inamici, Corecte, Total }) sau nil dacă lecția s-a închis între timp.
local function valDemo(lectie, exemple)
	local raspuns = Comun.Actiune("Demo", exemple)
	if not raspuns or curenta ~= lectie or not animeazaVal(lectie, raspuns.Inamici) then
		return nil
	end
	return raspuns
end

-- Etapele Misiune și Învață, înainte de primul nivel. Întoarce false dacă lecția s-a
-- închis între timp. Explicațiile vin în dialogul lui Dot (jos, cu „atinge ca să
-- continui”), ca să fie citite; sus rămâne doar ce ai de făcut acum, în câteva cuvinte.
local function misiuneSiInvata(lectie)
	-- 1. Misiunea
	Etape.Misiune(pozitieCamera, MISIUNE)
	if curenta ~= lectie then
		return false
	end

	-- 2. Învață, partea întâi: valul cu exemplele lui Dot (un singur albastru)
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata("Privește valul!", { Inchide = TurnulDezechilibrat.Opreste })
	Lectie.Etapa("Invata")
	Lectie.Progres("")
	Etape.Dialog({
		{ Replica = "Vin inamici ROȘII și ALBAȘTRI. Turnurile îi recunosc din exemple.", Vorbitor = "Dot" },
		{ Replica = "Eu le-am dat 3 exemple roșii și doar UNUL albastru. Fii atent ce se întâmplă!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie or not valDemo(lectie, DEMO.ExempleDot) then
		return false
	end
	Etape.Dialog({
		{ Replica = "Au trecut albaștri! Pe ei nu i-am recunoscut.", Vorbitor = "Robot" },
		{ Replica = "N-a greșit din prostie. A văzut un singur albastru, așa că nu i-a recunoscut pe ceilalți.", Vorbitor = "Dot" },
		{ Replica = "Asta e BIAS: datele au fost dezechilibrate, iar turnurile greșesc la cei puțin văzuți.", Vorbitor = "Dot" },
		{ Replica = "Repară tu: schimbă un exemplu roșu cu unul albastru, apoi pornește valul!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end

	-- Învață, partea a doua: copilul echilibrează exemplele, până nu mai scapă nimeni
	while true do
		Lectie.Text("Schimbă un roșu cu un albastru!")
		local exemple = asteaptaExemple(lectie, DEMO.ExempleDot)
		if not exemple then
			return false
		end
		Lectie.Text("Privește valul!")
		local rezultat = valDemo(lectie, exemple)
		if not rezultat then
			return false
		end
		if rezultat.Corecte == rezultat.Total then
			break
		end
		Etape.Dialog({
			{ Replica = "Tot au scăpat câțiva. Fiecare culoare are nevoie de 2 exemple. Mai încearcă!", Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return false
		end
	end
	Etape.Dialog({
		{ Replica = "N-a scăpat nimeni! 2 roșii și 2 albaștri: fiecare culoare a avut destule exemple.", Vorbitor = "Dot" },
		{ Replica = "Asta înseamnă date echilibrate. Așa scapi de bias!", Vorbitor = "Dot" },
		{ Replica = "Acum e rândul tău, fără ajutor!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end
	Etape.Gata(lectie)
	return true
end

function TurnulDezechilibrat.Porneste(lectie)
	curenta = lectie
	folder = Instance.new("Folder")
	folder.Name = "ObiecteLectie"
	folder.Parent = Workspace

	-- Robotul „alimentează” turnurile: stă deasupra celui din mijloc, cu fața spre cameră
	tinta = Instance.new("Attachment")
	tinta.Name = "TintaRobot"
	tinta.Parent = locRobot
	tinta.WorldCFrame = CFrame.lookAt(locRobot.Position, pozitieCamera.Position * Vector3.new(1, 0, 1) + Vector3.new(0, locRobot.Position.Y, 0))
	RobotClient.Trimite(tinta)
	Comun.FixeazaCamera(pozitieCamera)

	task.spawn(function()
		if Etape.TrebuieInvata(lectie) then
			local r = Etape.CuSari(lectie, misiuneSiInvata)
			if r == "sarit" then
				-- SARI TUTORIALUL: demonstrația a lăsat obiecte și camera pe loc, așa că
				-- strângem tot și pornim din nou lecția, direct cu testul
				if curenta == lectie then
					TurnulDezechilibrat.Curata()
					-- o copie: firele rămase din tutorial verifică „curenta == lectie” și altfel
					-- ar trece verificarea și ar scrie peste test (bug găsit la verificarea din 10 dec)
					TurnulDezechilibrat.Porneste(table.clone(lectie))
				end
				return
			elseif not r then
				return
			end
		end
		if curenta == lectie then
			TurnulDezechilibrat.Incepe(lectie)
		end
	end)
end

-- ---------------- „Supraviețuire”: AI Director (fișa ALG-BAL-DIRECTOR) ----------------
local PAUZA_DIRECTOR = 0.45 -- valurile cresc până la 18 inamici: vin mai des

local valDirector -- definită mai jos

local function editorDirector(lectie)
	Program.Arata(lectie.Blocuri, lectie.Locuri, ultimeleExemple[lectie.Id], function(exemple)
		task.spawn(valDirector, lectie, exemple)
	end, TEXTE_EDITOR)
end

function valDirector(lectie, exemple)
	local raspuns = Comun.Actiune("Lanseaza", exemple)
	if curenta ~= lectie then
		return
	end
	if not raspuns or raspuns.Invalid then
		RobotClient.Spune(if raspuns then raspuns.Mesaj else "Ceva n-a mers. Mai încearcă o dată.")
		editorDirector(lectie)
		return
	end
	ultimeleExemple[lectie.Id] = exemple
	if not animeazaVal(lectie, raspuns.Inamici, PAUZA_DIRECTOR) then
		return
	end
	Termometru.Arata({ Val = raspuns.Val, Valuri = lectie.Valuri, Vieti = raspuns.Vieti, VietiMax = lectie.Vieti,
		Intensitate = raspuns.Intensitate, ZonaBuna = lectie.ZonaBuna, Decizie = raspuns.Decizie })
	Lectie.Progres(("Valul %d: au scăpat %d din %d · Vieți: %d"):format(raspuns.Val, raspuns.Scapati, raspuns.Total, raspuns.Vieti))
	if raspuns.Final then
		task.wait(2.5)
		if curenta ~= lectie then
			return
		end
		Lectie.Ascunde()
		Comun.ArataRezultat(lectie, raspuns.Final, iesire)
		return
	end
	Etape.Dialog({ { Replica = raspuns.Fraza, Vorbitor = "Dot" } })
	if curenta ~= lectie then
		return
	end
	lectie.Blocuri, lectie.Locuri, lectie.Tipuri = raspuns.Blocuri, raspuns.Locuri, raspuns.Tipuri
	Lectie.Progres(if raspuns.LocuriNoi == 0
		then ("Valul %d/%d · Fără locuri noi: vin %s!"):format(raspuns.Val + 1, lectie.Valuri, lectie.Tipuri[#lectie.Tipuri].Plural)
		else ("Valul %d/%d · %s nou%s: pune-l%s unde au trecut!"):format(raspuns.Val + 1, lectie.Valuri,
			if raspuns.LocuriNoi == 1 then "Un loc" else ("%d locuri"):format(raspuns.LocuriNoi),
			if raspuns.LocuriNoi == 1 then "" else "i", if raspuns.LocuriNoi == 1 then "" else "e"))
	editorDirector(lectie)
end

local function incepeDirector(lectie)
	-- la „Încearcă din nou” se pornește de la zero: exemplele vechi aveau și culori noi
	ultimeleExemple[lectie.Id] = nil
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie), { Inchide = TurnulDezechilibrat.Opreste })
	Lectie.Etapa("Test")
	Termometru.Arata({ Val = 1, Valuri = lectie.Valuri, Vieti = lectie.Vieti, VietiMax = lectie.Vieti,
		Intensitate = lectie.Intensitate, ZonaBuna = lectie.ZonaBuna })
	Etape.Dialog({
		{ Replica = "Șase valuri la rând! După fiecare val, un AI Director se uită câți au scăpat și alege ce vine.", Vorbitor = "Dot" },
		{ Replica = "Ca în Mario Kart sau Duolingo: nici prea ușor, nici prea greu. Termometrul din stânga arată cât de greu ți-a fost.", Vorbitor = "Dot" },
		{ Replica = "Fiecare inamic scăpat costă o viață. Exemplele rămân de la un val la altul, iar locurile noi le pui tu.", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return
	end
	RobotClient.Spune("Învață-mă cum arată inamicii!")
	Lectie.Progres(("Valul 1/%d · Ai %d locuri de antrenament."):format(lectie.Valuri, lectie.Locuri))
	editorDirector(lectie)
end

-- ---------------- „Boost”: AdaBoost (fișa ALG-BAL-ADA) ----------------
local semneModele = ReplicatedStorage:WaitForChild("Modele"):WaitForChild("Semne")
local MOV = Color3.fromRGB(150, 110, 220) -- toți roboții au aceeași culoare: îi deosebesc doar semnele
local VERDE_ETICHETA = Color3.fromRGB(61, 220, 132)
local ROSU_ETICHETA = Color3.fromRGB(255, 90, 90)
local NUME_SEMNE = { Coif = "Coif", Ochi = "Ochi roșii", Antena = "Antenă", Armura = "Armură" }
local TEXTE_BOOST = {
	Blocuri = "Semne",
	Program = "Turnurile tale",
	Gol = "Atinge un semn: turnul oprește roboții care îl au.",
	Indiciu = "Atinge un turn ca să-l scoți.",
	Porneste = "Votați!",
}
local ultimeleTurnuri = {} -- [id lecție] = semnele alese, pentru „Încearcă din nou”
local boostVazut = {} -- [id lecție] = Dot a explicat nivelul (o dată pe sesiune)

-- Un robot cu semnele lui (fără eticheta INAMIC / PRIETEN, dacă eticheta = false)
local function robotCuSemne(date, eticheta)
	local model = sablonInamic:Clone()
	model.Culoare.Color = MOV
	for _, semn in date.Semne do
		local accesoriu = semneModele:FindFirstChild(semn)
		if accesoriu then
			for _, piesa in accesoriu:GetChildren() do
				piesa:Clone().Parent = model
			end
		end
	end
	model:ScaleTo(SCARA_INAMIC)
	if eticheta ~= false then
		local gui = Instance.new("BillboardGui")
		gui.Name = "Eticheta"
		gui.Size = UDim2.fromOffset(84, 24)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
		-- fără AlwaysOnTop: etichetele cu AlwaysOnTop nu se vedeau deloc
		gui.Adornee = model.PrimaryPart
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundColor3 = if date.Inamic then ROSU_ETICHETA else VERDE_ETICHETA
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.Text = if date.Inamic then "INAMIC" else "PRIETEN"
		local colt = Instance.new("UICorner")
		colt.CornerRadius = UDim.new(0, 6)
		colt.Parent = t
		t.Parent = gui
		gui.Parent = model
	end
	model.Parent = folder
	return model
end

-- Punctul de pe traseu aflat la fracțiunea f (0 = start, 1 = nucleu)
local function peDrum(drum, f)
	local lungimi, total = {}, 0
	for i = 2, #drum do
		lungimi[i] = (drum[i] - drum[i - 1]).Magnitude
		total += lungimi[i]
	end
	local tinta = f * total
	for i = 2, #drum do
		if tinta <= lungimi[i] then
			local a, b = drum[i - 1], drum[i]
			return a:Lerp(b, tinta / lungimi[i]), b
		end
		tinta -= lungimi[i]
	end
	return drum[#drum], drum[#drum] + (drum[#drum] - drum[#drum - 1])
end

-- Roboții, în șir pe traseu (mărimea = greutatea lor; greutăți = nil: toți la fel)
local function aseazaSirul(lectie, modele, greutati, gresiti)
	local drum = puncte()
	local n = #modele
	for i, model in modele do
		local scara = SCARA_INAMIC
		if greutati then
			scara = SCARA_INAMIC * math.clamp(math.sqrt(greutati[i] * n), 0.7, 1.9)
		end
		model:ScaleTo(scara)
		local p, spre = peDrum(drum, 0.08 + 0.8 * (i - 1) / math.max(n - 1, 1))
		local inaltime = Vector3.new(0, (model:GetAttribute("Inaltime") or 1.3) * scara, 0)
		model:PivotTo(CFrame.lookAt(p + inaltime, spre + inaltime))
		local h = model:FindFirstChild("Gresit")
		if gresiti and table.find(gresiti, i) then
			if not h then
				h = Instance.new("Highlight")
				h.Name = "Gresit"
				h.FillColor = ROSU_ETICHETA
				h.OutlineColor = ROSU_ETICHETA
				h.FillTransparency = 0.6
				h.Parent = model
			end
		elseif h then
			h:Destroy()
		end
	end
end

-- Deasupra turnurilor din stație: semnul și votul fiecăruia (turnul k = runda k)
local function etichetaTurnuri(r)
	local dupaPunct = turnuriDupaPunct()
	local ordine = {}
	for punct in dupaPunct do
		table.insert(ordine, punct)
	end
	table.sort(ordine)
	for k, punct in ordine do
		local turn = dupaPunct[punct]
		local gui = turn:FindFirstChild("VotTurn")
		local runda = r and r.Runde[k]
		if not runda then
			if gui then
				gui:Destroy()
			end
		else
			if not gui then
				gui = Instance.new("BillboardGui")
				gui.Name = "VotTurn"
				gui.Size = UDim2.fromOffset(120, 44)
				gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
				-- fără AlwaysOnTop: etichetele cu AlwaysOnTop nu se vedeau deloc
				gui.Adornee = turn.Cap
				local t = Instance.new("TextLabel")
				t.Name = "Text"
				t.Size = UDim2.fromScale(1, 1)
				t.BackgroundColor3 = Color3.fromRGB(13, 22, 38)
				t.BackgroundTransparency = 0.15
				t.TextColor3 = Color3.new(1, 1, 1)
				t.Font = Enum.Font.GothamBold
				t.TextScaled = true
				t.RichText = true
				local colt = Instance.new("UICorner")
				colt.CornerRadius = UDim.new(0, 8)
				colt.Parent = t
				t.Parent = gui
				gui.Parent = turn -- turnurile sunt ale stației: eticheta o ștergem noi (și la Curata)
			end
			local vot = if runda.Vot <= 1e-9 then '<font color="#ff5a5a">vot 0</font>'
				else ("vot %s"):format((("%.2f"):format(runda.Vot):gsub("%.", ",")))
			gui.Text.Text = ("%s\n%s"):format(NUME_SEMNE[runda.Semn] or runda.Semn, vot)
		end
	end
end

local function stergeEticheteTurnuri()
	for _, t in turnuri:GetChildren() do
		local gui = t:FindFirstChild("VotTurn")
		if gui then
			gui:Destroy()
		end
	end
end

local function voteaza(lectie, alese, modele)
	ultimeleTurnuri[lectie.Id] = alese
	local r = Comun.Actiune("Voteaza", alese)
	if curenta ~= lectie then
		return
	end
	if not r then
		-- cererea n-a ajuns (de ex. multe schimbări foarte repede): editorul revine, cu turnurile puse
		Lectie.Progres("Ceva n-a mers. Mai apasă o dată pe buton.")
		local blocuri = {}
		for i, semn in lectie.Semne do
			blocuri[i] = { Text = NUME_SEMNE[semn] or semn }
		end
		Program.Arata(blocuri, lectie.Turnuri, alese, function(a)
			task.spawn(voteaza, lectie, a, modele)
		end, TEXTE_BOOST)
		return
	end
	etichetaTurnuri(r)
	VotTurnuri.Arata(r, #lectie.Roboti)
	for _, model in modele do
		model:Destroy()
	end
	-- roboții trec pe traseu, pe rând; turnurile votează pentru fiecare
	local drum = puncte()
	local dupaPunct = turnuriDupaPunct()
	local puncteTurn = {}
	for punct in dupaPunct do
		table.insert(puncteTurn, punct)
	end
	table.sort(puncteTurn)
	local total, gata, bine = #lectie.Roboti, 0, 0
	RobotClient.Spune("Turnurile votează! Atenție, vin!")
	Lectie.Progres(("Votați! Tratați corect: 0 · Mai vin: %d"):format(total))
	for i, date in lectie.Roboti do
		if curenta ~= lectie then
			return
		end
		local punct = puncteTurn[(i - 1) % #puncteTurn + 1]
		local oprit = r.Oprit[i] == true
		task.spawn(mergi, lectie, robotCuSemne(date), drum, punct, oprit, dupaPunct[punct], function(aFostOprit)
			if curenta ~= lectie then
				return
			end
			gata += 1
			if aFostOprit == date.Inamic then
				bine += 1
			elseif date.Inamic then
				RobotClient.Spune("Un inamic a trecut!")
			else
				RobotClient.Spune("Oops, era un prieten!")
			end
			Lectie.Progres(("Tratați corect: %d · Mai vin: %d"):format(bine, total - gata))
		end, not date.Inamic)
		task.wait(PAUZA_INTRE + 0.3)
	end
	while curenta == lectie and gata < total do
		task.wait(0.1)
	end
	task.wait(0.8)
	if curenta ~= lectie then
		return
	end
	RobotClient.Spune(nil)
	stergeEticheteTurnuri()
	Lectie.Ascunde()
	VotTurnuri.Ascunde()
	Comun.ArataRezultat(lectie, r.Final, iesire)
end

local function incepeBoost(lectie)
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = TurnulDezechilibrat.Opreste })
	Lectie.Etapa("Test")
	stergeEticheteTurnuri()
	local modele = {}
	for i, date in lectie.Roboti do
		modele[i] = robotCuSemne(date)
	end
	aseazaSirul(lectie, modele, nil, nil)
	VotTurnuri.Arata(nil, #lectie.Roboti)
	if not boostVazut[lectie.Id] then
		local replici = if table.find(lectie.Semne, "Armura")
			then {
				{ Replica = "Un semn nou: armura! Turnul cu armură e cel mai bun singur: greșește doar la un robot.", Vorbitor = "Dot" },
				{ Replica = "Dar care turnuri repară greșeala lui? Uită-te ce robot crește după primul turn!", Vorbitor = "Dot" },
			}
			else {
				{ Replica = "Acum vin și roboți PRIETENI! Turnurile au voie să oprească doar inamicii.", Vorbitor = "Dot" },
				{ Replica = "Un turn verifică un singur semn și oprește pe oricine îl are. Singur, greșește des.", Vorbitor = "Dot" },
				{ Replica = "Pui 3 turnuri pe rând. Roboții la care au greșit turnurile de dinainte cresc: turnul următor e mai atent la ei.", Vorbitor = "Dot" },
				{ Replica = "La final, turnurile votează. Cine greșește mai puțin are vot mai mare. Asta e AdaBoost!", Vorbitor = "Dot" },
			}
		Etape.Dialog(replici)
		if curenta ~= lectie then
			return
		end
		boostVazut[lectie.Id] = true
	end
	RobotClient.Spune("Pune turnurile! Le văd pe toate deodată.")
	Lectie.Progres(("Pune %d turnuri. 3 puncte dacă toți roboții sunt tratați corect!"):format(lectie.Turnuri))
	local blocuri = {}
	for i, semn in lectie.Semne do
		blocuri[i] = { Text = NUME_SEMNE[semn] or semn }
	end
	Program.Arata(blocuri, lectie.Turnuri, ultimeleTurnuri[lectie.Id], function(alese)
		task.spawn(voteaza, lectie, alese, modele)
	end, TEXTE_BOOST)
	-- la fiecare schimbare: ce ar face turnurile de până acum (serverul calculează)
	local cerere = 0
	Program.CandSeSchimba(function(alese)
		cerere += 1
		local eu = cerere
		if #alese == 0 then
			aseazaSirul(lectie, modele, nil, nil)
			etichetaTurnuri(nil)
			VotTurnuri.Arata(nil, #lectie.Roboti)
			return
		end
		task.spawn(function()
			local r = Comun.Actiune("Turnuri", alese)
			if curenta ~= lectie or eu ~= cerere or not r then
				return
			end
			local ultima = r.Runde[#r.Runde]
			aseazaSirul(lectie, modele, ultima and ultima.Greutati, r.Greseli)
			etichetaTurnuri(r)
			VotTurnuri.Arata(r, #lectie.Roboti)
		end)
	end)
end

-- 3. Testul: nivelul propriu-zis, cu punctaj
function TurnulDezechilibrat.Incepe(lectie)
	if lectie.Mod == "Boost" then
		task.spawn(incepeBoost, lectie)
		return
	end
	if lectie.Mod == "Director" then
		task.spawn(incepeDirector, lectie)
		return
	end
	Comun.FixeazaCamera(pozitieCamera)
	RobotClient.Spune("Învață-mă cum arată inamicii!")
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie), { Inchide = TurnulDezechilibrat.Opreste })
	Lectie.Etapa("Test")
	Lectie.Progres(("Ai %d locuri de antrenament. 3 puncte dacă nu scapă nimeni!"):format(lectie.Locuri))
	Program.Arata(lectie.Blocuri, lectie.Locuri, ultimeleExemple[lectie.Id], function(exemple)
		task.spawn(val, lectie, exemple)
	end, TEXTE_EDITOR)
	-- Tabla curbelor (fișa ALG-BAL-CURVE): pe loc, cât copilul pune sau scoate exemple
	if lectie.Curbe then
		TablaCurbe.Arata(lectie.Curbe)
		Program.CandSeSchimba(function(exemple)
			local numere = {}
			for _, index in exemple do
				local tip = lectie.Tipuri[index]
				if tip then
					numere[tip.Id] = (numere[tip.Id] or 0) + 1
				end
			end
			TablaCurbe.Actualizeaza(numere)
		end)
	end
end

return TurnulDezechilibrat
