-- Partea de client a mecanicii „Cursa pe comenzi”: construiește grila nivelului
-- (pătrate înălțate, deci gropile sunt gropi adevărate), copilul își face programul,
-- iar robotul lui îl execută pas cu pas: merge, se întoarce, sare, ia mere, cade.
-- Pașii vin de la server; aici doar se animă. Grila e locală: fiecare copil își
-- vede nivelul lui.
-- Stația e construită în Studio: Workspace.Statii.CursaPeComenzi, cu
--   Grila (piesă invizibilă: centrul grilei; LookVector = „nordul” hărții, adică
--   direcția „înainte” văzută de cameră), Camera (poziția camerei), Panou.Start
--
-- Lecția are etapele din designul educațional (vezi și Mecanici/Etape):
--   1. Misiune: titlul ALGORITM și ce face robotul cu un program;
--   2. Învață: pe harta cu colț (lectie.Demo, de la server), programul lui Dot zice
--      „Stânga” în loc de „Dreapta” la pasul 3 și robotul cade. Copilul repară pasul,
--      iar robotul ajunge la steag (programele se execută pe server, acțiunea „Demo”);
--   3. Test: nivelul propriu-zis; 4. cardul de concept, la prima trecere a nivelului.
-- La „Grădina de programe” (lectie.Mod == "Evolutie", algoritmul genetic, fișa ALG-PREC-GA)
-- copilul alege mutația, iar pe grilă pornesc deodată roboței fantomă (copii mici ale robotului, ca niște
-- holograme), câte unul
-- pentru fiecare program din grupă, cu scorul deasupra; cei mai buni 2 strălucesc. Evoluția
-- se calculează pe server (acțiunea „Evolueaza”); la final, programul câștigător intră în
-- editor, iar copilul îl curăță de comenzile inutile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Comun = require(script.Parent:WaitForChild("Comun"))
local Sunete = require(script.Parent:WaitForChild("Sunete"))
local Etape = require(script.Parent:WaitForChild("Etape"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Lectie = require(UI:WaitForChild("Lectie"))
local Rezultat = require(UI:WaitForChild("Rezultat"))
local Program = require(UI:WaitForChild("Program"))
local Scalare = require(UI:WaitForChild("Scalare"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local statie = Workspace:WaitForChild("Statii"):WaitForChild("CursaPeComenzi")
local grila = statie:WaitForChild("Grila")
local pozitieCamera = statie:WaitForChild("Camera")

local PAS = 5            -- distanța dintre centrele a două pătrate, în studs
local ADANCIME = 4       -- cât de înalte sunt pătratele (adâncimea gropilor)
local INALTIME_ROBOT = 3.2
local DURATA_PAS = 0.55
local SUB_ROBOT = Vector3.new(0, -1.9, 0) -- unde atârnă obiectul ținut de robotul care plutește
local PESTE_CAP = 0.2 -- robotul pe sol ține obiectul deasupra capului
local GROSIME_PLACA = 0.3

-- Grila arată ca o pistă: plăci închise cu ramă mov (culoarea sălii), startul turcoaz,
-- sosirea în carouri, cu steag
local CULORI = {
	Patrat = Color3.fromRGB(46, 51, 68),
	Coloana = Color3.fromRGB(24, 28, 40),
	Rama = Color3.fromRGB(150, 112, 210),
	Start = Color3.fromRGB(70, 190, 160),
	Alb = Color3.fromRGB(235, 240, 248),
	Negru = Color3.fromRGB(22, 24, 30),
	Steag = Color3.fromRGB(170, 120, 240),
	Stalp = Color3.fromRGB(200, 206, 216),
}
local VECTORI = {
	N = Vector3.new(0, 0, -1), E = Vector3.new(1, 0, 0),
	S = Vector3.new(0, 0, 1), W = Vector3.new(-1, 0, 0),
}
-- Iconițele comenzilor pe cipuri (art/ui/kit/comanda-*.svg), după tipul blocului
local ICONITE = {
	Inainte = "rbxassetid://85219318875516",
	Stanga = "rbxassetid://139759351300961",
	Dreapta = "rbxassetid://101802239506474",
	Sari = "rbxassetid://137958570960694",
	Ia = "rbxassetid://88669531019404",
}
local TEXTE_EDITOR = {
	Blocuri = "Comenzi",
	Program = "Programul tău",
	Gol = "Atinge comenzile de jos ca să le pui în program.",
	Indiciu = "Atinge o comandă ca s-o schimbi.",
	Porneste = "Pornește",
	Selectare = true, -- alegi un pas și îl schimbi pe loc (vezi UI/Program)
}

-- Programul lui Dot din etapa Învață, pe harta cu colț (blocurile ei: 1 Înainte,
-- 2 Stânga, 3 Dreapta). Pasul 3 e greșit: Stânga în loc de Dreapta.
local PROGRAM_DOT = { 1, 1, 2, 1, 1, 1 }
local PROGRAM_BUN = { 1, 1, 3, 1, 1, 1 }

local MISIUNE = {
	Titlu = "ALGORITM",
	Sub = "Misiunea: dă-i robotului pași exacți",
	Replici = {
		{ Replica = "Eu fac FIX ce scrie în program. Nici mai mult, nici mai puțin!", Vorbitor = "Robot" },
		{ Replica = "O listă de pași exacți, în ordine, se numește algoritm.", Vorbitor = "Dot" },
		{ Replica = "Dar dacă un singur pas e greșit... uite ce se întâmplă.", Vorbitor = "Dot" },
	},
}

local CursaPeComenzi = {}

local curenta = nil -- lecția în curs; o lecție nouă sau închiderea o înlocuiesc
local folder = nil
local tinta = nil
local obiecte = {} -- ["r,c"] = modelul mărului de pe pătrat
local urmarire = nil -- conexiunea care ține mărul sub robot
local ultimulProgram = {} -- [id nivel] = program, pentru „Încearcă din nou”

-- Poziția (în lume) a centrului de sus al pătratului (r, c)
local function pozitie(harta, r, c)
	local coloane = 0
	for _, rand in harta do
		coloane = math.max(coloane, #rand)
	end
	local x = (c - (coloane + 1) / 2) * PAS
	local z = (r - (#harta + 1) / 2) * PAS
	return grila.CFrame * CFrame.new(x, 0, z)
end

-- Unde stă robotul pe pătratul (r, c), privind în direcția dir. Cel care plutește
-- stă deasupra, cel cu roată sau picioare stă pe placă (atributul „Sol”).
local function locRobot(harta, r, c, dir)
	local sol = RobotClient.Asteapta():GetAttribute("Sol")
	local inaltime = if sol then GROSIME_PLACA + sol else INALTIME_ROBOT
	local p = (pozitie(harta, r, c) * CFrame.new(0, inaltime, 0)).Position
	return CFrame.lookAt(p, p + grila.CFrame:VectorToWorldSpace(VECTORI[dir]))
end

local function parte(nume, marime, cf, culoare, material)
	local p = Instance.new("Part")
	p.Name = nume; p.Size = marime; p.CFrame = cf; p.Color = culoare
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Parent = folder
	return p
end

-- Construiește grila unei hărți (a nivelului sau a demonstrației)
local function construiesteGrila(harta)
	for r, rand in harta do
		for c = 1, #rand do
			local ch = rand:sub(c, c)
			if ch ~= " " then
				local sus = pozitie(harta, r, c)
				parte("Coloana", Vector3.new(PAS - 0.3, ADANCIME, PAS - 0.3), sus * CFrame.new(0, -ADANCIME / 2, 0), CULORI.Coloana)
				-- rama mov, puțin sub placă, ca o dungă de lumină în jurul ei
				parte("Rama", Vector3.new(PAS - 0.4, 0.22, PAS - 0.4), sus * CFrame.new(0, 0.11, 0), CULORI.Rama, Enum.Material.Neon)
				local culoare = if ch == "S" then CULORI.Start elseif ch == "F" then CULORI.Alb else CULORI.Patrat
				local placa = parte("Patrat", Vector3.new(PAS - 0.7, 0.3, PAS - 0.7), sus * CFrame.new(0, 0.15, 0), culoare)
				if ch == "F" then
					-- sosirea: placa în carouri (4 × 4) și un steag
					local n, latura = 4, (PAS - 0.7) / 4
					for i = 0, n - 1 do
						for j = 0, n - 1 do
							if (i + j) % 2 == 1 then
								local dx, dz = (i - (n - 1) / 2) * latura, (j - (n - 1) / 2) * latura
								parte("Carou", Vector3.new(latura, 0.02, latura), sus * CFrame.new(dx, 0.31, dz), CULORI.Negru)
							end
						end
					end
					parte("Stalp", Vector3.new(0.3, 5, 0.3), sus * CFrame.new(1.6, 2.5, 1.6), CULORI.Stalp)
					parte("Steag", Vector3.new(0.15, 1.3, 2), sus * CFrame.new(1.6, 4.3, 0.6), CULORI.Steag, Enum.Material.Neon)
				elseif ch == "M" or ch == "V" then
					local mar = Comun.Obiect("Mar", if ch == "M" then "Rosu" else "Verde")
					Comun.PePlaca(mar, placa)
					mar.Parent = folder
					obiecte[r .. "," .. c] = mar
				end
			end
		end
	end
end

local function lasa()
	if urmarire then
		urmarire:Disconnect()
		urmarire = nil
	end
end

local function tine(model)
	lasa()
	local robot = RobotClient.Asteapta()
	local corp = robot.PrimaryPart
	urmarire = RunService.RenderStepped:Connect(function()
		local loc = if robot:GetAttribute("Sol") then Vector3.new(0, (robot:GetAttribute("Sus") or 2) + PESTE_CAP, 0) else SUB_ROBOT
		model:PivotTo(CFrame.new(corp.Position + loc))
	end)
end

-- Șterge grila (de ex. după demonstrație, înainte de grila nivelului)
local function stergeGrila()
	lasa()
	folder:ClearAllChildren()
	table.clear(obiecte)
end

function CursaPeComenzi.Curata()
	curenta = nil
	Etape.Intrerupe() -- un tutorial pornit se oprește odată cu lecția (dialogul lui Dot, SARI TUTORIALUL)
	lasa()
	if folder then
		folder:Destroy()
		folder = nil
	end
	if tinta then
		tinta:Destroy()
		tinta = nil
	end
	table.clear(obiecte)
	RobotClient.Spune(nil)
	RobotClient.Cheama()
	Lectie.Ascunde()
	Rezultat.Ascunde()
	Program.Ascunde()
	Comun.ElibereazaCamera()
end

function CursaPeComenzi.Opreste()
	CursaPeComenzi.Curata()
	Remotes.OpresteLectia:FireServer()
end

local function iesire(definitiv)
	if definitiv then
		CursaPeComenzi.Opreste()
	else
		CursaPeComenzi.Curata()
	end
end

-- Pune robotul la start (și după o cădere, înainte de o nouă încercare).
-- „nivel” = lecția sau demonstrația: { Harta, Directie, Blocuri }
local function laStart(nivel)
	for r, rand in nivel.Harta do
		local c = rand:find("S", 1, true)
		if c then
			tinta.WorldCFrame = locRobot(nivel.Harta, r, c, nivel.Directie)
			return r, c
		end
	end
end

-- Robotul execută pașii primiți de la server, spunând fiecare comandă (viteza: vezi mai jos).
-- Întoarce false dacă lecția s-a închis între timp.
local function animeaza(lectie, nivel, program, pasi, viteza)
	local f = viteza or 1 -- sub 1: mai repede (încercările de antrenament de la Q-learning)
	local r, c = laStart(nivel)
	local dir = nivel.Directie
	task.wait(0.6 * f)

	for _, pas in pasi do
		if curenta ~= lectie then
			return false
		end
		RobotClient.Spune(nivel.Blocuri[program[pas.Bloc]].Text)
		if pas.Tip == "Inainte" then
			r, c = pas.Poz[1], pas.Poz[2]
			tinta.WorldCFrame = locRobot(nivel.Harta, r, c, dir)
			task.wait(DURATA_PAS * f)
		elseif pas.Tip == "Sari" then
			local de = locRobot(nivel.Harta, r, c, dir)
			r, c = pas.Poz[1], pas.Poz[2]
			local la = locRobot(nivel.Harta, r, c, dir)
			tinta.WorldCFrame = de:Lerp(la, 0.5) + Vector3.new(0, 3, 0)
			task.wait(0.3 * f)
			tinta.WorldCFrame = la
			task.wait(DURATA_PAS * f)
		elseif pas.Tip == "Roteste" then
			dir = pas.Dir
			tinta.WorldCFrame = locRobot(nivel.Harta, r, c, dir)
			task.wait(0.4 * f)
		elseif pas.Tip == "Ia" then
			local mar = obiecte[pas.Poz[1] .. "," .. pas.Poz[2]]
			if mar then
				tine(mar)
			end
			task.wait(0.5 * f)
		elseif pas.Tip == "Mesaj" then
			RobotClient.Spune(pas.Mesaj)
			task.wait(1.2 * f)
		elseif pas.Tip == "Cade" then
			-- Robotul pășește în gol și cade în groapă
			local jos = pozitie(nivel.Harta, pas.Poz[1], pas.Poz[2]) * CFrame.new(0, -ADANCIME + 1, 0)
			tinta.WorldCFrame = CFrame.lookAt(jos.Position, jos.Position + grila.CFrame:VectorToWorldSpace(VECTORI[dir]))
			RobotClient.Spune("Aaaa! Acolo era gol!")
			Sunete.Gresit()
			task.wait(1.4 * f)
		end
	end

	task.wait(0.6 * f)
	RobotClient.Spune(nil)
	return curenta == lectie
end

-- Cercetașul (BFS, fișa ALG-PREC-BFS): pe pătrate apar inelele, din câte comenzi ajunge
-- robotul acolo cel mai repede (0, 1, 2…, val cu val), apoi drumul cel mai scurt se aprinde.
-- c = { Inele = { {R, C, D} }, Drum = pașii programului găsit, Lungime, Egal }, de la server.
-- Întoarce false dacă lecția s-a închis între timp.
local function cercetas(lectie, c)
	local etichete = {}
	-- o plăcuță subțire pe pătrat, cu numărul scris pe ea (ca inelele de pe podea din fișă)
	local function eticheta(r, col, text, culoare)
		-- rotită cu 90°, ca cifra să stea dreaptă văzută din camera de sus (care privește spre nord)
		local placa = parte("Cercetas", Vector3.new(PAS - 1.6, 0.06, PAS - 1.6),
			pozitie(lectie.Harta, r, col) * CFrame.new(0, GROSIME_PLACA + 0.04, 0) * CFrame.Angles(0, math.rad(-90), 0), culoare)
		placa.Transparency = 0.1
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.CanvasSize = Vector2.new(200, 200)
		sg.LightInfluence = 0
		sg.Parent = placa
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(0.8, 0.8)
		t.Position = UDim2.fromScale(0.1, 0.1)
		t.BackgroundTransparency = 1
		t.TextColor3 = Color3.new(1, 1, 1)
		t.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
		t.TextScaled = true
		t.Text = text
		t.Parent = sg
		local contur = Instance.new("UIStroke")
		contur.Color = Color3.fromRGB(13, 22, 38)
		contur.Thickness = 6
		contur.Parent = t
		etichete[r .. "," .. col] = placa
		return placa
	end
	RobotClient.Spune("Cercetașul încearcă tot ce e la o comandă, apoi la două...")
	local maxim = 0
	for _, inel in c.Inele do
		maxim = math.max(maxim, inel.D)
	end
	for d = 0, maxim do
		for _, inel in c.Inele do
			if inel.D == d then
				eticheta(inel.R, inel.C, tostring(d), Color3.fromRGB(80, 220, 255))
			end
		end
		Sunete.Tic(1 + d * 0.06)
		task.wait(0.45)
		if curenta ~= lectie then
			return false
		end
	end
	-- drumul cel mai scurt, pătrat cu pătrat
	for _, pas in c.Drum do
		local e = pas.Poz and etichete[pas.Poz[1] .. "," .. pas.Poz[2]]
		if e then
			e.Color = Color3.fromRGB(255, 211, 77)
			task.wait(0.2)
		end
	end
	RobotClient.Spune(if c.Egal
		then ("Ai găsit la fel de scurt ca Cercetașul: %d comenzi!"):format(c.Lungime)
		else ("Cel mai scurt drum: %d comenzi. Primul găsit e mereu cel mai scurt!"):format(c.Lungime))
	task.wait(2.6)
	for _, e in etichete do
		e:Destroy()
	end
	return curenta == lectie
end

local function ruleaza(lectie, program)
	ultimulProgram[lectie.Id] = program
	local raspuns = Comun.Actiune("Ruleaza", program)
	if curenta ~= lectie then
		return
	end
	if not raspuns then
		Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
		return
	end

	-- Cât lucrează, robotul își spune comenzile; sarcina de sus ar acoperi balonul pe telefon
	Lectie.AscundePanoul()
	if not animeaza(lectie, lectie, program, raspuns.Pasi) then
		return
	end
	if raspuns.Cercetas and not cercetas(lectie, raspuns.Cercetas) then
		return
	end
	Comun.ArataRezultat(lectie, raspuns.Final, iesire)
end

-- Un program al demonstrației, executat de server pe harta ei. Întoarce cum s-a
-- terminat („Reusit”, „Cazut”...) sau nil dacă lecția s-a închis între timp.
local function ruleazaDemo(lectie, program)
	local raspuns = Comun.Actiune("Demo", program)
	if not raspuns or curenta ~= lectie or not animeaza(lectie, lectie.Demo, program, raspuns.Pasi) then
		return nil
	end
	return raspuns.Caz
end

-- Editorul cu programul demonstrației; așteaptă până apasă copilul „Pornește”.
-- Întoarce programul sau nil dacă lecția s-a închis între timp.
local function asteaptaProgram(lectie, initial)
	local ales = nil
	Program.Arata(lectie.Demo.Blocuri, lectie.Demo.MaxBlocuri, initial, function(program)
		ales = program
	end, TEXTE_EDITOR)
	-- Sus, pasul următor se schimbă pe măsură ce copilul lucrează: primul pas care nu e bun,
	-- apoi ce comandă îi ia locul. Merge și dacă între timp a schimbat sau a șters altceva.
	Program.CandSeSchimba(function(program, pasulAles)
		local pozitie = 1
		while pozitie <= #PROGRAM_BUN and program[pozitie] == PROGRAM_BUN[pozitie] do
			pozitie += 1
		end
		local bloc = lectie.Demo.Blocuri[PROGRAM_BUN[pozitie]]
		Lectie.Progres(
			if #program == #PROGRAM_BUN and not bloc then "Gata! Apasă PORNEȘTE."
			elseif not bloc then (if pasulAles then "Apasă ȘTERGE." else ("Ai un pas în plus: atinge pasul %d."):format(pozitie))
			elseif pozitie > #program then ("Atinge %s, jos."):format(bloc.Text)
			elseif pasulAles == pozitie then ("Acum alege %s, jos."):format(bloc.Text)
			else ("Atinge pasul %d din program."):format(pozitie))
	end)
	while curenta == lectie and not ales do
		task.wait(0.1)
	end
	return if curenta == lectie then ales else nil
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

	-- 2. Învață, partea întâi: programul lui Dot, cu un pas greșit
	for _, bloc in lectie.Demo.Blocuri do
		bloc.Iconita = ICONITE[bloc.Tip]
	end
	construiesteGrila(lectie.Demo.Harta)
	laStart(lectie.Demo)
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata("Privește robotul!", { Inchide = CursaPeComenzi.Opreste })
	Lectie.Etapa("Invata")
	Etape.Dialog({
		{ Replica = "Am scris un program ca robotul să ajungă la steag.", Vorbitor = "Dot" },
		{ Replica = "Robotul spune fiecare comandă când o face. Urmărește-l!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie or not ruleazaDemo(lectie, PROGRAM_DOT) then
		return false
	end
	Etape.Dialog({
		{ Replica = "Am făcut exact ce scria... și am căzut!", Vorbitor = "Robot" },
		{ Replica = "Robotul n-a greșit. Programul meu zice STÂNGA la pasul 3, dar drumul o ia la DREAPTA.", Vorbitor = "Dot" },
		{ Replica = "Un calculator nu ghicește ce vrei. Face fix ce scrie, pas cu pas.", Vorbitor = "Dot" },
		{ Replica = "Repară tu: atinge pasul 3 și pune DREAPTA în locul lui.", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end

	-- Învață, partea a doua: copilul repară pasul greșit, până ajunge robotul la steag
	while true do
		Lectie.Text("Repară pasul greșit!")
		laStart(lectie.Demo) -- robotul se întoarce la start (după o cădere rămânea lângă drum)
		local program = asteaptaProgram(lectie, PROGRAM_DOT)
		if not program then
			return false
		end
		Lectie.Text("Privește robotul!")
		Lectie.Progres("")
		local caz = ruleazaDemo(lectie, program)
		if not caz then
			return false
		end
		if caz == "Reusit" then
			break
		end
		Etape.Dialog({
			{ Replica = "Încă nu. Uită-te încotro o ia drumul după pasul 2 și mai încearcă!", Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return false
		end
	end
	Etape.Dialog({
		{ Replica = "La fix! Ai găsit pasul greșit și l-ai reparat. Asta se cheamă debugging.", Vorbitor = "Dot" },
		{ Replica = "Pași exacți, în ordinea bună: asta e un ALGORITM.", Vorbitor = "Dot" },
		{ Replica = "Acum scrii tu tot programul!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end
	Etape.Gata(lectie)
	stergeGrila()
	return true
end

function CursaPeComenzi.Porneste(lectie)
	curenta = lectie
	folder = Instance.new("Folder")
	folder.Name = "ObiecteLectie"
	folder.Parent = Workspace

	tinta = Instance.new("Attachment")
	tinta.Name = "TintaRobot"
	tinta.Parent = grila
	RobotClient.Trimite(tinta)

	task.spawn(function()
		if Etape.TrebuieInvata(lectie) then
			local r = Etape.CuSari(lectie, misiuneSiInvata)
			if r == "sarit" then
				-- SARI TUTORIALUL: demonstrația a lăsat obiecte și camera pe loc, așa că
				-- strângem tot și pornim din nou lecția, direct cu testul
				if curenta == lectie then
					CursaPeComenzi.Curata()
					-- o copie: firele rămase din tutorial verifică „curenta == lectie” și altfel
					-- ar trece verificarea și ar scrie peste test (bug găsit la verificarea din 10 dec)
					CursaPeComenzi.Porneste(table.clone(lectie))
				end
				return
			elseif not r then
				return
			end
		end
		if curenta == lectie then
			CursaPeComenzi.Incepe(lectie)
		end
	end)
end

-- ---------------- Q-learning: robotul care învață singur (fișa ALG-PREC-Q) ----------------
-- Fără editor de program. Copilul ghicește întâi ce măr aduce robotul cu „+10 pentru orice
-- măr”, apoi robotul se antrenează (câteva încercări arătate repede, apoi ce a învățat).
-- După aceea copilul alege el recompensa, până când robotul învață să aducă mărul roșu.
-- Alegerile folosesc tot editorul UI/Program, cu un singur loc.

-- Arată variantele ca blocuri și așteaptă alegerea; întoarce Valoare sau nil (lecția s-a închis)
local function alege(lectie, variante, eticheta)
	local ales = nil
	local blocuri = {}
	for i, v in variante do
		blocuri[i] = { Text = v.Text, Culoare = v.Culoare }
	end
	Program.Arata(blocuri, 1, nil, function(program)
		ales = program[1]
	end, { Blocuri = "Variante", Program = "Alegerea ta", Gol = "Atinge o variantă de jos.",
		Indiciu = "Atinge-o ca s-o schimbi.", Porneste = eticheta }, true)
	while curenta == lectie and not ales do
		task.wait(0.1)
	end
	return if curenta == lectie and ales then variante[ales].Valoare else nil
end

-- Un antrenament: încercările-mostră (repede), apoi programul învățat (normal).
-- Întoarce true dacă nivelul s-a terminat (robotul a adus mărul roșu), false altfel,
-- nil dacă lecția s-a închis.
local function antreneaza(lectie, varianta, predictie)
	local raspuns = Comun.Actiune("Antreneaza", varianta, predictie)
	if curenta ~= lectie then
		return nil
	end
	if not raspuns then
		Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
		return nil
	end
	for _, m in raspuns.Mostre do
		Lectie.Progres(("Se antrenează... încercarea %d din %d"):format(m.Episod, raspuns.Episoade))
		stergeGrila()
		construiesteGrila(lectie.Harta)
		if not animeaza(lectie, lectie, m.Program, m.Pasi, 0.45) then
			return nil
		end
	end
	Lectie.Progres(("După %d de încercări, asta a învățat:"):format(raspuns.Episoade))
	stergeGrila()
	construiesteGrila(lectie.Harta)
	if not animeaza(lectie, lectie, raspuns.Program, raspuns.Pasi) then
		return nil
	end
	if raspuns.Final then
		Lectie.Ascunde() -- ca la celelalte niveluri: fără X peste card și rezultat
		Comun.ArataRezultat(lectie, raspuns.Final, iesire)
		return true
	end
	Etape.Dialog({ { Replica = raspuns.Replica, Vorbitor = "Robot" } })
	return if curenta == lectie then false else nil
end

local function incepeRecompense(lectie)
	construiesteGrila(lectie.Harta)
	laStart(lectie)
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = CursaPeComenzi.Opreste })
	Lectie.Etapa("Test")

	-- 1. Predicția
	RobotClient.Spune("Primesc +10 la steag dacă am ORICE măr. Pe care crezi că-l iau?")
	Lectie.Progres("Ghicește: cu „+10 pentru orice măr”, ce măr aduce robotul?")
	local predictie = alege(lectie, {
		{ Text = "Mărul verde", Valoare = "Verde", Culoare = "Verde" },
		{ Text = "Mărul roșu", Valoare = "Rosu", Culoare = "Rosu" },
	}, "Ghicesc!")
	if not predictie then
		return
	end

	-- 2. Antrenamentul cu „orice măr”
	local gata = antreneaza(lectie, "OriceMar", predictie)
	if gata == nil or gata then
		return
	end
	Etape.Dialog({
		{ Replica = if predictie == "Verde"
			then "Ai ghicit! Recompensa nu cerea culoarea, iar mărul verde era mai aproape."
			else "Ai zis roșu, dar a luat mărul verde. Recompensa nu cerea culoarea!",
			Vorbitor = "Dot" },
		{ Replica = "Robotul învață exact ce răsplătești, nu ce vrei tu. Alege tu recompensa, ca să aducă mărul ROȘU!", Vorbitor = "Dot" },
	})

	-- 3. Copilul alege recompensa, până când robotul aduce mărul roșu
	while curenta == lectie do
		-- grila din nou ca la început (robotul nu mai stă cu mărul pe steag cât alegi)
		stergeGrila()
		construiesteGrila(lectie.Harta)
		laStart(lectie)
		Lectie.Progres("Alege ce primește robotul la steag.")
		local varianta = alege(lectie, {
			{ Text = "+10 pentru orice măr", Valoare = "OriceMar" },
			{ Text = "+10 doar pentru mărul roșu", Valoare = "MarRosu", Culoare = "Rosu" },
		}, "Antrenează!")
		if not varianta then
			return
		end
		gata = antreneaza(lectie, varianta, nil)
		if gata == nil or gata then
			return
		end
	end
end

-- ---------------- Busola lui Shakey: A* (fișa ALG-PREC-ASTAR) ----------------
-- Nivelul „Labirintul mare” (8 × 8). Înainte să-și scrie programul, copilul alege cum caută
-- Cercetașul: fără busolă (BFS), A* sau doar busola. Pătratele cercetate se aprind unul
-- câte unul, cu numărul de stări sus, apoi drumul găsit se face galben, iar robotul compară
-- modurile. Căutarea e pe server (acțiunea „Cerceteaza”); aici doar se animă.

local MODURI = {
	FaraBusola = { Text = "Fără busolă", Culoare = Color3.fromRGB(80, 170, 255) },
	AStar = { Text = "Cu busolă (A*)", Culoare = Color3.fromRGB(80, 230, 150) },
	DoarBusola = { Text = "Doar busola", Culoare = Color3.fromRGB(255, 120, 70) },
}
local GALBEN = Color3.fromRGB(255, 211, 77)
local busolaVazuta = {} -- [id nivel] = true după prima căutare (la „Încearcă din nou” nu mai explicăm)

-- Camera: hărțile mici se văd din poziția din Studio; una mare (8 × 8) are nevoie de o
-- cameră mai sus și mai în spate. Punctul privit e puțin spre cameră, ca grila să urce pe
-- ecran (jos e editorul de program, mai înalt la 18 pași: două rânduri).
local function cameraPentru(harta)
	local coloane = 0
	for _, rand in harta do
		coloane = math.max(coloane, #rand)
	end
	if #harta <= 5 and coloane <= 5 then
		return pozitieCamera
	end
	local latura = math.max(#harta, coloane) * PAS
	-- Pe telefon, între panoul de sus și editor rămâne o fâșie îngustă: camera stă mai sus, ca
	-- să încapă toată harta, cu steagul (măsurat pe iPhone 17 Pro, 12 dec 2026)
	local telefon = Scalare.Telefon()
	local ochi = (grila.CFrame * CFrame.new(0, latura * (if telefon then 1.5 else 1.15),
		latura * (if telefon then 0.8 else 0.62))).Position
	local tinta = (grila.CFrame * CFrame.new(0, 0, latura * (if telefon then -0.04 else 0.18))).Position
	return CFrame.lookAt(ochi, tinta)
end

-- Plăcuța colorată de pe un pătrat cercetat
local function placaCercetata(lectie, r, c, culoare)
	local placa = parte("Cercetas", Vector3.new(PAS - 1.2, 0.06, PAS - 1.2),
		pozitie(lectie.Harta, r, c) * CFrame.new(0, GROSIME_PLACA + 0.04, 0), culoare, Enum.Material.Neon)
	placa.Transparency = 0.35
	return placa
end

-- O căutare în modul ales. Întoarce răspunsul serverului sau nil dacă lecția s-a închis.
local function cerceteaza(lectie, mod, vazute)
	local raspuns = Comun.Actiune("Cerceteaza", mod)
	if curenta ~= lectie or not raspuns then
		return nil
	end
	stergeGrila()
	construiesteGrila(lectie.Harta)
	laStart(lectie)
	local placi = {}
	local culoare = MODURI[mod].Culoare
	RobotClient.Spune(if mod == "FaraBusola" then "Caut în toate direcțiile..."
		elseif mod == "AStar" then "Pași făcuți + cât mai e până la steag..."
		else "Direct spre steag!")
	for i, loc in raspuns.Ordine do
		local cheie = loc[1] .. "," .. loc[2]
		if not placi[cheie] then
			placi[cheie] = placaCercetata(lectie, loc[1], loc[2], culoare)
			Sunete.Tic(1 + math.min(i, 160) * 0.004)
		end
		Lectie.Progres(("%s · stări cercetate: %d"):format(MODURI[mod].Text, i))
		task.wait(0.035)
		if curenta ~= lectie then
			return nil
		end
	end
	-- drumul găsit, pătrat cu pătrat
	for _, pas in raspuns.Drum do
		if pas.Poz then
			local cheie = pas.Poz[1] .. "," .. pas.Poz[2]
			if not placi[cheie] then
				placi[cheie] = placaCercetata(lectie, pas.Poz[1], pas.Poz[2], GALBEN)
			end
			placi[cheie].Color = GALBEN
			placi[cheie].Transparency = 0.1
			task.wait(0.12)
			if curenta ~= lectie then
				return nil -- lecția s-a închis: fără dialogul lui Dot în lobby
			end
		end
	end
	Lectie.Progres(("%s · %d stări cercetate · drum de %d comenzi"):format(MODURI[mod].Text, raspuns.Stari, raspuns.Lungime))
	RobotClient.Spune(nil)
	vazute[mod] = raspuns

	-- ce spune robotul, comparând cu modurile încercate deja
	local fara = vazute.FaraBusola
	local replica
	if mod == "FaraBusola" then
		replica = ("Fără busolă am cercetat %d de stări, în toate direcțiile. Drumul: %d comenzi."):format(raspuns.Stari, raspuns.Lungime)
	elseif mod == "AStar" then
		replica = ("Cu busola am cercetat %d de stări%s și am găsit tot cel mai scurt drum: %d comenzi!"):format(
			raspuns.Stari, if fara then (" în loc de %d"):format(fara.Stari) else "", raspuns.Lungime)
	else
		replica = ("M-am grăbit spre steag și am dat de gropi. Doar %d de stări, dar drumul are %d de comenzi!"):format(
			raspuns.Stari, raspuns.Lungime)
	end
	local replici = { { Replica = replica, Vorbitor = "Robot" } }
	if mod == "DoarBusola" then
		table.insert(replici, { Replica = "Busola singură nu ajunge: steagul e aproape, dar gropile te obligă la ocoluri.", Vorbitor = "Dot" })
	elseif mod == "AStar" then
		table.insert(replici, { Replica = "A* adună pașii făcuți cu cât mai e până la steag. Cercetează mai puțin și tot găsește cel mai scurt drum.", Vorbitor = "Dot" })
	end
	if curenta ~= lectie then
		return nil
	end
	Etape.Dialog(replici)
	for _, placa in placi do
		placa:Destroy()
	end
	return if curenta == lectie then raspuns else nil
end

local function editorul(lectie)
	RobotClient.Spune("Zi-mi pe unde s-o iau!")
	Lectie.Progres(("3 puncte dacă reușești din %d comenzi!"):format(lectie.Optim))
	for _, bloc in lectie.Blocuri do
		bloc.Iconita = ICONITE[bloc.Tip]
	end
	Program.Arata(lectie.Blocuri, lectie.MaxBlocuri, ultimulProgram[lectie.Id], function(program)
		task.spawn(ruleaza, lectie, program)
	end, TEXTE_EDITOR)
end

local function incepeBusola(lectie)
	construiesteGrila(lectie.Harta)
	laStart(lectie)
	Comun.FixeazaCamera(cameraPentru(lectie.Harta))
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = CursaPeComenzi.Opreste })
	Lectie.Etapa("Test")
	if not busolaVazuta[lectie.Id] then
		Etape.Dialog({
			{ Replica = "Hartă mare! Înainte să scrii programul, Cercetașul caută drumul.", Vorbitor = "Dot" },
			{ Replica = "Fără busolă, încearcă tot ce e la o comandă, apoi la două... în toate direcțiile.", Vorbitor = "Dot" },
			{ Replica = "Cu busola, se uită și cât mai e până la steag. Alege cum caută și urmărește pătratele!", Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return
		end
	end

	local vazute = {}
	while curenta == lectie do
		local variante = {}
		for _, mod in lectie.ModuriCautare do
			table.insert(variante, { Text = MODURI[mod].Text, Valoare = mod })
		end
		if busolaVazuta[lectie.Id] then
			table.insert(variante, { Text = "Scriu programul!", Valoare = "Program", Culoare = "Verde" })
		end
		Lectie.Progres(if busolaVazuta[lectie.Id]
			then "Încearcă alt mod sau scrie-ți programul."
			else "Alege cum caută Cercetașul.")
		local ales = alege(lectie, variante, "Caută!")
		if not ales then
			return
		elseif ales == "Program" then
			break
		end
		if not cerceteaza(lectie, ales, vazute) then
			return
		end
		busolaVazuta[lectie.Id] = true
	end
	if curenta == lectie then
		stergeGrila()
		construiesteGrila(lectie.Harta)
		laStart(lectie)
		Lectie.Text("Scrie programul până la steag!") -- scurt, ca să se vadă harta
		editorul(lectie)
	end
end

-- ---------------- „Grădina de programe”: algoritmul genetic (fișa ALG-PREC-GA) ----------------
local TweenService = game:GetService("TweenService")
local CYAN = Color3.fromRGB(80, 220, 255)
local CU_MAR = Color3.fromRGB(255, 90, 90)
local GALBEN_FANTOMA = Color3.fromRGB(255, 211, 77)
local VERDE_FANTOMA = Color3.fromRGB(61, 220, 132)
local VARIANTE_MUTATIE = {
	{ Text = "Fără mutații (0%)" },
	{ Text = "Puțină mutație (10%)" },
	{ Text = "Multă mutație (50%)" },
}
local gradinaVazuta = {} -- [id nivel] = Dot a explicat grădina (o dată pe sesiune)

-- Așteaptă; întoarce false dacă lecția s-a schimbat între timp
local function asteapta(lectie, secunde)
	task.wait(secunde)
	return curenta == lectie
end

-- Fiecare fantomă are locul ei în pătrat (o grilă mică de 5 × 5), ca să nu stea una în alta
local function decalaj(k)
	return Vector3.new(((k - 1) % 5 - 2) * 0.85, 0.9, (math.floor((k - 1) / 5) - 2) * 0.85)
end

local function startul(harta)
	for r, rand in harta do
		local c = rand:find("S", 1, true)
		if c then
			return r, c
		end
	end
end

-- Fantomele sunt copii mici ale robotului copilului, ca niște holograme (neon pe jumătate transparent),
-- colorate după ce fac: cyan la start, roșu cu mărul, galben părinții, verde câștigătorul.
-- O fantomă = { Model, Valoare (CFrameValue: tween-ul ei mută modelul), Scara }.
local SCARA_FANTOMA = 0.42 -- față de robotul copilului
local SCARA_PARINTE = 0.6

local function coloreaza(f, culoare)
	for _, piesa in f.Model:GetDescendants() do
		if piesa:IsA("BasePart") and piesa.Transparency < 1 then
			piesa.Color = culoare
		end
	end
end

local function creeazaFantoma(sursa, cf)
	local model = sursa:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("Constraint") or d:IsA("BillboardGui") or d:IsA("LuaSourceContainer") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			if d.Transparency < 1 then
				d.Material = Enum.Material.Neon
				d.Transparency = 0.35
			end
		end
	end
	local scaraRobot = sursa:GetScale()
	model:ScaleTo(scaraRobot * SCARA_FANTOMA)
	model:PivotTo(cf)
	model.Name = "Fantoma"
	-- scorul, deasupra
	local gui = Instance.new("BillboardGui")
	gui.Name = "Eticheta"
	gui.Size = UDim2.fromOffset(44, 24)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0)
	gui.Adornee = model.PrimaryPart
	-- fără AlwaysOnTop: etichetele cu AlwaysOnTop nu se vedeau deloc
	local t = Instance.new("TextLabel")
	t.Name = "Scor"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(13, 22, 38)
	t.BackgroundTransparency = 0.2
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = ""
	t.Visible = false
	local colt = Instance.new("UICorner")
	colt.CornerRadius = UDim.new(0, 6)
	colt.Parent = t
	t.Parent = gui
	gui.Parent = model
	model.Parent = folder
	local valoare = Instance.new("CFrameValue")
	valoare.Value = cf
	valoare.Changed:Connect(function(v)
		if model.Parent then
			model:PivotTo(v)
		end
	end)
	local f = { Model = model, Valoare = valoare, Scara = scaraRobot }
	coloreaza(f, CYAN)
	return f
end

local function fantome(lectie)
	local lista = {}
	local r, c = startul(lectie.Harta)
	local sursa = RobotClient.Asteapta()
	local spre = pozitie(lectie.Harta, r - 1, c).Position -- „înainte”, ca robotul de la start
	for k = 1, lectie.Populatie do
		local p = pozitie(lectie.Harta, r, c).Position + decalaj(k)
		lista[k] = creeazaFantoma(sursa, CFrame.lookAt(p, spre + decalaj(k)))
	end
	return lista
end

-- O generație: toate fantomele pornesc de la start deodată și își fac drumul; apoi scorul
-- apare deasupra, iar cei mai buni 2 (părinții generației următoare) se fac galbeni și mai mari.
-- Întoarce false dacă lecția s-a închis între timp.
local function animeazaGeneratia(lectie, bile, gen, rapid)
	local harta = lectie.Harta
	local r0, c0 = startul(harta)
	local spre = pozitie(harta, r0 - 1, c0).Position
	local maxim = 0
	for k, f in bile do
		f.Model:ScaleTo(f.Scara * SCARA_FANTOMA)
		local p = pozitie(harta, r0, c0).Position + decalaj(k)
		f.Valoare.Value = CFrame.lookAt(p, spre + decalaj(k))
		coloreaza(f, CYAN)
		f.Model.Eticheta.Scor.Visible = false
		local d = gen.Drumuri[k]
		maxim = math.max(maxim, d and #d.Pozitii or 0)
	end
	local durata = if rapid then 0.07 else 0.18
	for pasul = 1, maxim do
		for k, f in bile do
			local d = gen.Drumuri[k]
			local poz = d and d.Pozitii[pasul]
			if poz then
				local tinta = pozitie(harta, poz[1], poz[2]).Position + decalaj(k)
				if d.Cazut and pasul == #d.Pozitii then
					tinta -= Vector3.new(0, ADANCIME + 1, 0) -- a căzut în groapă
				end
				local acum = f.Valoare.Value.Position
				local orizontal = Vector3.new(tinta.X - acum.X, 0, tinta.Z - acum.Z)
				local cf = if orizontal.Magnitude > 0.05
					then CFrame.lookAt(tinta, tinta + orizontal)
					else f.Valoare.Value - acum + tinta
				TweenService:Create(f.Valoare, TweenInfo.new(durata), { Value = cf }):Play()
				if d.Mar == pasul then
					coloreaza(f, CU_MAR)
				end
			end
		end
		if not asteapta(lectie, durata) then
			return false
		end
	end
	-- scorurile și părinții (cei mai buni 2)
	local ordine = {}
	for k in bile do
		table.insert(ordine, k)
	end
	table.sort(ordine, function(a, b)
		return gen.Scoruri[a] > gen.Scoruri[b] or (gen.Scoruri[a] == gen.Scoruri[b] and a < b)
	end)
	for k, f in bile do
		local scor = f.Model.Eticheta.Scor
		scor.Text = tostring(gen.Scoruri[k])
		scor.Visible = true
	end
	for i = 1, 2 do
		local f = bile[ordine[i]]
		f.Model:ScaleTo(f.Scara * SCARA_PARINTE)
		coloreaza(f, if gen.Reusit == ordine[i] then VERDE_FANTOMA else GALBEN_FANTOMA)
	end
	if gen.Reusit then
		local f = bile[gen.Reusit]
		f.Model:ScaleTo(f.Scara * SCARA_PARINTE)
		coloreaza(f, VERDE_FANTOMA)
	end
	return true
end

local function incepeEvolutie(lectie)
	construiesteGrila(lectie.Harta)
	laStart(lectie)
	Comun.FixeazaCamera(cameraPentru(lectie.Harta))
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = CursaPeComenzi.Opreste })
	Lectie.Etapa("Test")
	if not gradinaVazuta[lectie.Id] then
		Etape.Dialog({
			{ Replica = ("Grădina de programe! %d de roboței primesc programe la întâmplare."):format(lectie.Populatie), Vorbitor = "Dot" },
			{ Replica = "Fiecare primește un scor: cât de aproape ajunge de steag și dacă are mărul. Cei mai buni au copii, cu bucăți din programele lor.", Vorbitor = "Dot" },
			{ Replica = "Mutația schimbă din când în când câte o comandă la întâmplare. Tu alegi câtă mutație pui!", Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return
		end
		gradinaVazuta[lectie.Id] = true
	end
	while curenta == lectie do
		local variante = {}
		for i, v in VARIANTE_MUTATIE do
			variante[i] = { Text = v.Text, Valoare = i }
		end
		Lectie.Progres("Alege câtă mutație pui, apoi plantează grădina!")
		local ales = alege(lectie, variante, "Plantează!")
		if not ales then
			return
		end
		local raspuns = Comun.Actiune("Evolueaza", ales)
		if curenta ~= lectie then
			return
		end
		if not raspuns then
			Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
			return
		end
		local bile = fantome(lectie)
		RobotClient.Spune("Uite-i cum cresc!")
		local ultima = nil
		for gi, gen in raspuns.Generatii do
			local cel = 0
			for _, scor in gen.Scoruri do
				cel = math.max(cel, scor)
			end
			Lectie.Progres(("Generația %d/%d · cel mai bun scor: %d · programe diferite: %d"):format(
				gi, lectie.Generatii, cel, gen.Diferite))
			if not animeazaGeneratia(lectie, bile, gen, gi > 2) then
				return
			end
			-- pauza în care se văd scorurile și părinții (galbeni) înainte de generația următoare
			if not asteapta(lectie, if gi > 2 then 0.7 else 1.2) then
				return
			end
			ultima = gen
		end
		RobotClient.Spune(nil)
		if raspuns.Castigator then
			Etape.Dialog({
				{ Replica = ("Generația %d: un roboțel a ajuns cu mărul roșu! Copiii celor mai buni au moștenit bucățile bune."):format(#raspuns.Generatii), Vorbitor = "Dot" },
				{ Replica = ("Evoluția nu știe drumul, așa că programul lui are și comenzi inutile. Scoate-le și pornește-l! 3 puncte dacă rămâne din %d comenzi."):format(lectie.Optim), Vorbitor = "Dot" },
			})
			if curenta ~= lectie then
				return
			end
			for _, f in bile do
				f.Model:Destroy()
			end
			laStart(lectie)
			for _, bloc in lectie.Blocuri do
				bloc.Iconita = ICONITE[bloc.Tip]
			end
			RobotClient.Spune("Programul câștigător! Curăță-l de ce e în plus.")
			Lectie.Progres(("Scoate comenzile inutile. 3 puncte din %d comenzi!"):format(lectie.Optim))
			Program.Arata(lectie.Blocuri, lectie.MaxBlocuri, raspuns.Castigator, function(program)
				task.spawn(ruleaza, lectie, program)
			end, TEXTE_EDITOR)
			return
		end
		Etape.Dialog({
			{ Replica = if raspuns.Mutatie == 0
				then ("Toți roboțeii au ajuns să semene între ei: doar %d programe diferite. Fără mutații nu mai apare nimic nou. Pune puțină mutație!"):format(ultima and ultima.Diferite or 0)
				elseif raspuns.Mutatie >= 0.5
				then "Cu atâtea mutații, copiii nu mai seamănă cu părinții și se pierde ce era bun. Încearcă mai puțină!"
				else "De data asta n-a apărut niciun program bun. Evoluția are și noroc: replantează grădina!",
				Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return
		end
		for _, f in bile do
			f.Model:Destroy()
		end
	end
end

-- 3. Testul: nivelul propriu-zis, cu punctaj
function CursaPeComenzi.Incepe(lectie)
	if lectie.Mod == "Evolutie" then
		task.spawn(incepeEvolutie, lectie) -- algoritmul genetic: întâi grădina, apoi programul
		return
	end
	if lectie.Mod == "Recompense" then
		task.spawn(incepeRecompense, lectie) -- robotul învață singur: fără editor de program
		return
	elseif lectie.ModuriCautare then
		task.spawn(incepeBusola, lectie) -- nivelul cu busola: întâi Cercetașul, apoi programul
		return
	end
	construiesteGrila(lectie.Harta)
	laStart(lectie)
	Comun.FixeazaCamera(cameraPentru(lectie.Harta))

	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = CursaPeComenzi.Opreste })
	Lectie.Etapa("Test")
	editorul(lectie)
end

return CursaPeComenzi
