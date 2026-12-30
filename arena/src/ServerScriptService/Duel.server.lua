-- Serverul Arenei: o rundă de întrebări pentru toți copiii de pe server (2–10), ca la Kahoot.
-- E un place separat al experienței AI Explorers, cu Server Size = 10. Portalul din sala
-- Arenei îi trimite aici (Stația: Services/ArenaService). Numele „Duel” al scriptului și al
-- ecranelor vine de la prima variantă, 1 la 1.
--
-- Cum merge:
--   1. Așteptare: când sunt 2 copii pregătiți începe o numărătoare de NUMARATOARE secunde, ca
--      să mai apuce și alții să intre. Un copil singur poate juca, după ASTEPTARE_ROBOTEL
--      secunde, cu Robotel (un adversar-robot), ca să nu stea degeaba la atelier.
--   2. Runda: NR_INTREBARI întrebări din ServerScriptService.Intrebari, aceleași pentru
--      toți, de la ușor la greu și din teme diferite.
--      Ai TIMP secunde; răspunsul corect dă 500 de puncte plus până la 500 pentru viteză.
--      După fiecare întrebare: răspunsul corect și de ce, apoi clasamentul.
--      Cine intră în timpul rundei prinde întrebarea următoare și pornește de la 0 puncte.
--   3. Final: primii 3 urcă pe podium; „Încă o rundă” sau „Înapoi în stație”.
-- Tot calculul (timp, puncte, ordinea răspunsurilor) e aici, pe server; clientul doar arată.
-- Scena e construită în Studio, în Workspace.Arena: Podium1..10 (unde stau copiii),
-- Pupitru1..10 (cu numele și scorul pe ecran), Final1..3 (treptele podiumului, ascunse în
-- timpul rundei), Sala (decorul), Ecrane, Camera și Robotel. Modelele vin din Blender:
-- art/harta/arena_sala.py -> art/harta/export/camere/Arena/ArenaSala.fbx.
--
-- Mesajele către client (Remotes.Stare, către fiecare jucător):
--   "Asteptare" { Text, Robotel = poate alege Robotel acum }
--   "Start"     { Nume = numele tău, Cati = câți joacă }
--   "Intrebare" { Nr, Total, Zona, Text, Raspunsuri (4), Timp, Scor, Loc, Cati }
--   "Numar"     { Cati, Din } = câți au răspuns până acum
--   "Raspuns"   { Corect = indicele, Ales = indicele tău sau nil, Puncte, DeCe, Scor, Loc, Cati,
--                 Alegeri = de câte ori a fost ales fiecare răspuns }
--   "Clasament" { Lista = { { Nume, Scor, Loc, Eu } }, Ultima = true după ultima întrebare }
--   "Final"     { Lista, Loc, Cati }
--   "Plecare"   { Text, Client = true dacă serverul n-a reușit și clientul încearcă singur }
-- Cererile clientului (Remotes.Cere): "Robotel", "IncaOData", "Inapoi"; răspunsul la o
-- întrebare: Remotes.Raspunde(nr, indice).
--
-- Test în Studio: atributul TestBoti (număr) pe Workspace adaugă boți în rundă, ca să se vadă
-- clasamentul și podiumul fără alți copii. În jocul publicat nu face nimic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Intrebari = require(script.Parent:WaitForChild("Intrebari"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local STATIA = 97100512878899 -- placeId-ul Stației Neuron (jocul principal)
local LOCURI = 10 -- câte pupitre sunt în scenă (la fel ca Server Size)
local RETETA = { 1, 1, 1, 2, 2, 2, 3 } -- nivelul fiecărei întrebări dintr-o rundă
local NR_INTREBARI = #RETETA
local TIMP = 15 -- secunde pentru o întrebare
local PAUZA_RASPUNS = 5 -- cât stă pe ecran răspunsul corect
local PAUZA_CLASAMENT = 3.5 -- cât stă pe ecran clasamentul dintre întrebări
local NUMARATOARE = 20 -- secunde până la start, de când sunt 2 copii pregătiți
local NUMARATOARE_SCURTA = 5 -- când nu mai e pe cine aștepta
local ASTEPTARE_ROBOTEL = 15 -- după câte secunde de așteptare poți juca cu Robotel
local ROBOTEL_CORECT = 0.7 -- cât de des răspunde corect Robotel

-- Runda în desfășurare sau nil: { Jucatori = { participant }, Nr, Total, Curenta }
-- Un participant: { Jucator = Player } sau { Bot = true }, plus Nume, Loc (pupitrul), Scor,
-- Nr (ultima întrebare primită), Ales, Timp
local runda = nil
local pregatit = {} -- [Player] = os.clock() de când așteaptă runda următoare
local pupitre = {} -- [număr] = Player sau participantul-bot care stă acolo
local startLa = nil -- os.clock() la care pornește runda
local aFostRunda = false -- după prima rundă, dacă toți vor încă una, nu mai așteptăm mult

local function trimite(player, tip, date)
	if player and player.Parent then
		Remotes.Stare:FireClient(player, tip, date)
	end
end

local function amesteca(lista)
	local copie = table.clone(lista)
	for i = #copie, 2, -1 do
		local j = math.random(i)
		copie[i], copie[j] = copie[j], copie[i]
	end
	return copie
end

-- ---------------- Scena ----------------

local function dinArena(nume)
	local arena = Workspace:FindFirstChild("Arena")
	return arena and arena:FindFirstChild(nume)
end

-- Mută copilul (sau Robotel) pe o piesă: pupitrul lui ori o treaptă a podiumului
local function peLoc(participant, numePiesa)
	local piesa = dinArena(numePiesa)
	if not piesa then
		return
	end
	if participant.Jucator then
		local personaj = participant.Jucator.Character
		if personaj then
			personaj:PivotTo(piesa.CFrame * CFrame.new(0, piesa.Size.Y / 2 + 3, 0))
		end
	elseif participant.Robotel then
		local robotel = dinArena("Robotel")
		if robotel then
			-- Robotel are fața spre +Z, podiumurile privesc tot spre +Z cu LookVector: îl întoarcem
			robotel:PivotTo(piesa.CFrame * CFrame.new(0, piesa.Size.Y / 2 + 2, 0) * CFrame.Angles(0, math.pi, 0))
		end
	end
end

local function ascundeRobotel()
	local robotel = dinArena("Robotel")
	if robotel then
		robotel:PivotTo(CFrame.new(0, -200, 0))
	end
end

-- Ecranul pupitrului i: PupitruDuel_EcranFond.SurfaceGui.Fond.Nume și .Scor
local function pePupitru(i, text, scor)
	local pupitru = dinArena("Pupitru" .. i)
	local ecran = pupitru and pupitru:FindFirstChild("PupitruDuel_EcranFond")
	local fond = ecran and ecran:FindFirstChild("SurfaceGui") and ecran.SurfaceGui:FindFirstChild("Fond")
	if fond then
		fond.Nume.Text = text
		fond.Scor.Text = if scor then tostring(scor) else ""
	end
end

-- Treptele podiumului se văd doar la final (altfel ar acoperi pupitrele)
local function arataPodiumul(vizibil)
	for i = 1, 3 do
		local treapta = dinArena("Final" .. i)
		if treapta then
			-- treapta e o piesă invizibilă (locul pe care stai), cu modelul din Blender în ea
			treapta.CanCollide = vizibil
			for _, d in treapta:GetDescendants() do
				if d:IsA("SurfaceGui") then
					d.Enabled = vizibil
				elseif d:IsA("BasePart") then
					d.Transparency = if vizibil then 0 else 1
				end
			end
		end
	end
end

local function iaPupitru(cine)
	for i = 1, LOCURI do
		if pupitre[i] == cine then
			return i
		end
	end
	for i = 1, LOCURI do
		if pupitre[i] == nil then
			pupitre[i] = cine
			return i
		end
	end
	return LOCURI
end

local function elibereazaPupitrul(cine)
	for i = 1, LOCURI do
		if pupitre[i] == cine then
			pupitre[i] = nil
			pePupitru(i, "", nil)
		end
	end
end

-- ---------------- Runda ----------------

-- Clasamentul: lista ordonată după scor. La scor egal, același loc.
local function clasament()
	local lista = table.clone(runda.Jucatori)
	table.sort(lista, function(x, y)
		if x.Scor ~= y.Scor then
			return x.Scor > y.Scor
		end
		return x.Loc < y.Loc
	end)
	local locuri = {}
	for i, p in lista do
		locuri[p] = if i > 1 and lista[i - 1].Scor == p.Scor then locuri[lista[i - 1]] else i
	end
	return lista, locuri
end

-- Lista pentru client, cu rândul copilului însemnat
local function listaPentru(participant, lista, locuri)
	local rezultat = {}
	for i, p in lista do
		rezultat[i] = { Nume = p.Nume, Scor = p.Scor, Loc = locuri[p], Eu = p == participant }
	end
	return rezultat
end

local function adauga(participant)
	participant.Scor = 0
	participant.Nume = if participant.Jucator then participant.Jucator.DisplayName else participant.Nume
	participant.Loc = iaPupitru(participant.Jucator or participant)
	table.insert(runda.Jucatori, participant)
	peLoc(participant, "Podium" .. participant.Loc)
	pePupitru(participant.Loc, participant.Nume, 0)
end

local function participantul(player)
	if runda then
		for i, p in runda.Jucatori do
			if p.Jucator == player then
				return p, i
			end
		end
	end
	return nil
end

-- Scoate din scenă boții rundei și eliberează pupitrele lor
local function scoateBotii()
	for _, p in runda.Jucatori do
		if p.Bot then
			elibereazaPupitrul(p)
		end
	end
end

local function termina()
	local lista, locuri = clasament()
	arataPodiumul(true)
	for i = 1, math.min(3, #lista) do
		peLoc(lista[i], "Final" .. i)
	end
	for _, p in runda.Jucatori do
		trimite(p.Jucator, "Final", { Lista = listaPentru(p, lista, locuri), Loc = locuri[p], Cati = #lista })
	end
	scoateBotii()
	runda = nil
	startLa = nil
	aFostRunda = true
end

-- Robotel răspunde după câteva secunde, de cele mai multe ori corect
local function raspunsBot(participant, aceasta, intrebare)
	task.delay(3 + math.random() * 6, function()
		if runda == aceasta and aceasta.Curenta == intrebare and not participant.Ales then
			participant.Ales = if math.random() < ROBOTEL_CORECT
				then intrebare.Corect
				else ((intrebare.Corect + math.random(1, 3) - 1) % 4) + 1
			participant.Timp = os.clock() - intrebare.Start
			aceasta.Anunta()
		end
	end)
end

local function puncte(participant, intrebare)
	if participant.Ales ~= intrebare.Corect then
		return 0
	end
	local rest = math.clamp(1 - participant.Timp / TIMP, 0, 1)
	return math.floor(500 + 500 * rest + 0.5)
end

-- Câți au răspuns din cei care au primit întrebarea
local function catiAuRaspuns(nr)
	local cati, din = 0, 0
	for _, p in runda.Jucatori do
		if p.Nr == nr then
			din += 1
			if p.Ales then
				cati += 1
			end
		end
	end
	return cati, din
end

-- Întrebările unei runde, după RETETA. Cele puse deja pe serverul ăsta nu se repetă până nu
-- se termină toate de nivelul lor; în aceeași rundă, pe cât se poate, teme diferite.
local folosite = {} -- [întrebare] = true
local function alegeIntrebarile()
	local alese, teme = {}, {}
	for _, nivel in RETETA do
		local libere = {}
		for _, q in Intrebari do
			if (q.Nivel or 1) == nivel and not folosite[q] then
				table.insert(libere, q)
			end
		end
		if #libere == 0 then
			for _, q in Intrebari do
				if (q.Nivel or 1) == nivel and not table.find(alese, q) then
					folosite[q] = nil
					table.insert(libere, q)
				end
			end
		end
		libere = amesteca(libere)
		local aleasa = libere[1]
		for _, q in libere do
			if not teme[q.Zona] then
				aleasa = q
				break
			end
		end
		folosite[aleasa] = true
		teme[aleasa.Zona] = true
		table.insert(alese, aleasa)
	end
	return alese
end

local function joaca(aceasta)
	task.wait(4.2) -- „3, 2, 1, START” pe ecran
	local alese = alegeIntrebarile()
	aceasta.Total = #alese
	for nr, q in alese do
		if runda ~= aceasta then
			return
		end
		-- răspunsurile amestecate, aceeași ordine pentru toți (în Intrebari, primul e corect)
		local ordine = amesteca({ 1, 2, 3, 4 })
		local raspunsuri, corect = {}, nil
		for pozitie, i in ordine do
			raspunsuri[pozitie] = q.Raspunsuri[i]
			if i == 1 then
				corect = pozitie
			end
		end
		local intrebare = { Nr = nr, Corect = corect, Start = os.clock() }
		aceasta.Nr, aceasta.Curenta = nr, intrebare
		local _, locuri = clasament()
		for _, p in aceasta.Jucatori do
			p.Ales, p.Timp, p.Nr = nil, nil, nr
			trimite(p.Jucator, "Intrebare", {
				Nr = nr, Total = #alese, Zona = q.Zona, Text = q.Text, Raspunsuri = raspunsuri,
				Timp = TIMP, Scor = p.Scor, Loc = locuri[p], Cati = #aceasta.Jucatori,
			})
			if p.Bot then
				raspunsBot(p, aceasta, intrebare)
			end
		end

		-- până răspund toți sau expiră timpul
		while runda == aceasta and os.clock() - intrebare.Start < TIMP do
			local cati, din = catiAuRaspuns(nr)
			if cati >= din then
				break
			end
			task.wait(0.1)
		end
		if runda ~= aceasta then
			return
		end

		aceasta.Curenta = nil -- de aici nu se mai primesc răspunsuri
		local alegeri = { 0, 0, 0, 0 }
		local castigate = {}
		for _, p in aceasta.Jucatori do
			if p.Nr == nr then
				castigate[p] = puncte(p, intrebare)
				p.Scor += castigate[p]
				if p.Ales then
					alegeri[p.Ales] += 1
				end
				pePupitru(p.Loc, p.Nume, p.Scor)
			end
		end
		local lista, locuriNoi = clasament()
		for _, p in aceasta.Jucatori do
			if p.Nr == nr then
				trimite(p.Jucator, "Raspuns", {
					Corect = corect, Ales = p.Ales, Puncte = castigate[p], DeCe = q.DeCe, Alegeri = alegeri,
					Scor = p.Scor, Loc = locuriNoi[p], Cati = #lista,
				})
			end
		end
		task.wait(PAUZA_RASPUNS)
		if runda ~= aceasta then
			return
		end

		-- clasamentul dintre întrebări; după ultima vine direct finalul
		if nr < #alese then
			lista, locuriNoi = clasament()
			for _, p in aceasta.Jucatori do
				trimite(p.Jucator, "Clasament", { Lista = listaPentru(p, lista, locuriNoi) })
			end
			task.wait(PAUZA_CLASAMENT)
		end
	end
	if runda == aceasta then
		termina()
	end
end

local function porneste(copii, cuRobotel)
	arataPodiumul(false)
	ascundeRobotel()
	startLa = nil
	runda = { Jucatori = {}, Nr = 0, Total = NR_INTREBARI }
	local aceasta = runda
	function aceasta.Anunta()
		local cati, din = catiAuRaspuns(aceasta.Nr)
		for _, p in aceasta.Jucatori do
			if p.Nr == aceasta.Nr then
				trimite(p.Jucator, "Numar", { Cati = cati, Din = din })
			end
		end
	end
	for _, player in copii do
		pregatit[player] = nil
		adauga({ Jucator = player })
	end
	if cuRobotel then
		adauga({ Bot = true, Robotel = true, Nume = "Robotel" })
	end
	if RunService:IsStudio() then
		for i = 1, math.min(Workspace:GetAttribute("TestBoti") or 0, LOCURI - #runda.Jucatori) do
			adauga({ Bot = true, Nume = "Bot " .. i })
		end
	end
	for _, p in runda.Jucatori do
		trimite(p.Jucator, "Start", { Nume = p.Nume, Cati = #runda.Jucatori })
	end
	-- O eroare într-o rundă nu are voie să blocheze Arena pentru toți: runda se închide
	-- și copiii se întorc la așteptare.
	task.spawn(function()
		local ok, eroare = pcall(joaca, aceasta)
		if not ok then
			warn("[Arena] runda s-a oprit:", eroare)
			if runda == aceasta then
				scoateBotii()
				runda = nil
				for _, player in Players:GetPlayers() do
					pregatit[player] = os.clock()
				end
			end
		end
	end)
end

-- ---------------- Așteptarea ----------------

-- Copilul vrea să joace: prinde runda în desfășurare sau o așteaptă pe următoarea
local function vreaSaJoace(player)
	if participantul(player) then
		return
	end
	if runda and runda.Nr < runda.Total then
		pregatit[player] = nil
		adauga({ Jucator = player })
		trimite(player, "Asteptare", { Text = "Runda a început deja. Prinzi întrebarea următoare!" })
		return
	end
	pregatit[player] = pregatit[player] or os.clock()
end

local function copiiiPregatiti()
	local lista = {}
	for _, player in Players:GetPlayers() do
		if pregatit[player] then
			table.insert(lista, player)
		end
	end
	return lista
end

local function pasDeAsteptare()
	local lista = copiiiPregatiti()
	if runda then
		for _, player in lista do
			trimite(player, "Asteptare", { Text = "Runda e la final. Intri imediat la următoarea!" })
		end
		return
	end
	local acum = os.clock()
	if #lista >= 2 then
		startLa = startLa or acum + NUMARATOARE
		local totiVor = #lista == #Players:GetPlayers()
		if #lista >= LOCURI or (aFostRunda and totiVor) then
			startLa = math.min(startLa, acum + NUMARATOARE_SCURTA)
		end
		if acum >= startLa then
			porneste(lista, false)
			return
		end
		local secunde = math.ceil(startLa - acum)
		for _, player in lista do
			trimite(player, "Asteptare", {
				Text = ("Sunteți %d jucători.\nÎncepem în %d!"):format(#lista, secunde),
			})
		end
	elseif #lista == 1 then
		startLa = nil
		local player = lista[1]
		local ramase = math.ceil(ASTEPTARE_ROBOTEL - (acum - pregatit[player]))
		trimite(player, "Asteptare", {
			Text = if ramase > 0
				then ("Așteptăm să mai vină cineva...\nRobotel e gata de joacă în %d secunde."):format(ramase)
				else "Așteptăm să mai vină cineva...\nSau joacă acum cu Robotel!",
			Robotel = ramase <= 0,
		})
	else
		startLa = nil
	end
end

-- Răspunsul unui copil: doar primul contează, doar la întrebarea curentă
Remotes.Raspunde.OnServerEvent:Connect(function(player, nr, indice)
	local intrebare = runda and runda.Curenta
	if not intrebare or type(indice) ~= "number" or nr ~= intrebare.Nr then
		return
	end
	local p = participantul(player)
	if p and p.Nr == nr and not p.Ales and indice >= 1 and indice <= 4 then
		p.Ales = math.floor(indice)
		p.Timp = os.clock() - intrebare.Start
		runda.Anunta()
	end
end)

-- Înapoi în Stație. La atelierul din 7 noiembrie butonul „n-a mers” după un duel, iar din
-- jocul publicat nu vedem de ce: acum copilul vede că pleacă („Plecare”), serverul încearcă
-- de până la 3 ori, iar dacă tot nu merge, clientul face singur teleportul (Duel.client).
local pleaca = {} -- [Player] = true cât timp încercăm teleportul
local function inapoiInStatie(player)
	if pleaca[player] then
		return
	end
	pleaca[player] = true
	Remotes.Stare:FireClient(player, "Plecare", { Text = "Te ducem înapoi în stație..." })
	if RunService:IsStudio() then
		warn("[Arena] teleportul înapoi merge doar în jocul publicat")
		pleaca[player] = nil
		return
	end
	for incercare = 1, 3 do
		local ok, eroare = pcall(TeleportService.TeleportAsync, TeleportService, STATIA, { player })
		if ok then
			return
		end
		warn(("[Arena] teleport eșuat (încercarea %d): %s"):format(incercare, tostring(eroare)))
		task.wait(2)
		if not player.Parent then
			return
		end
	end
	pleaca[player] = nil
	Remotes.Stare:FireClient(player, "Plecare", { Text = "Încă o dată...", Client = true })
end

-- Teleportul pornit dar picat pe drum (de ex. serverul Stației nu răspunde): mai încercăm
TeleportService.TeleportInitFailed:Connect(function(player, rezultat, mesaj)
	warn("[Arena] teleport picat:", rezultat, mesaj)
	if player.Parent and pleaca[player] then
		pleaca[player] = nil
		task.wait(1)
		inapoiInStatie(player)
	end
end)

-- În Arenă nu te miști: stai pe podium și răspunzi (pe telefon, joystick-ul ar acoperi
-- butoanele). Clientul oprește și comenzile, dar la atelier unii copii tot s-au mișcat,
-- așa că blocăm și personajul de aici.
local function opresteMersul(personaj)
	local humanoid = personaj:WaitForChild("Humanoid", 5)
	if humanoid then
		humanoid.WalkSpeed = 0
		humanoid.UseJumpPower = false
		humanoid.JumpHeight = 0
		humanoid.AutoRotate = false
	end
end

Remotes.Cere.OnServerEvent:Connect(function(player, cerere)
	if cerere == "Robotel" then
		local lista = copiiiPregatiti()
		if not runda and #lista == 1 and lista[1] == player
			and os.clock() - pregatit[player] >= ASTEPTARE_ROBOTEL - 1 then
			porneste({ player }, true)
		end
	elseif cerere == "IncaOData" then
		if #Players:GetPlayers() == 1 and not runda then
			porneste({ player }, true) -- singur pe server: altă rundă cu Robotel, fără așteptare
		else
			vreaSaJoace(player)
		end
	elseif cerere == "Inapoi" then
		inapoiInStatie(player)
	end
end)

local function aIntrat(player)
	local loc = iaPupitru(player)
	pePupitru(loc, player.DisplayName, nil)
	local function laPersonaj(personaj)
		opresteMersul(personaj)
		task.wait(0.2)
		peLoc({ Jucator = player }, "Podium" .. iaPupitru(player))
	end
	player.CharacterAdded:Connect(laPersonaj)
	if player.Character then
		task.spawn(laPersonaj, player.Character)
	end
	task.wait(1) -- clientul își leagă ecranele
	if player.Parent then
		vreaSaJoace(player)
	end
end

Players.PlayerAdded:Connect(aIntrat)
for _, player in Players:GetPlayers() do
	task.spawn(aIntrat, player)
end

Players.PlayerRemoving:Connect(function(player)
	pregatit[player] = nil
	pleaca[player] = nil
	local _, i = participantul(player)
	if i then
		table.remove(runda.Jucatori, i)
		-- a rămas cineva? runda merge mai departe; altfel se închide
		local oameni = false
		for _, p in runda.Jucatori do
			oameni = oameni or p.Jucator ~= nil
		end
		if not oameni then
			scoateBotii()
			runda = nil
		end
	end
	elibereazaPupitrul(player)
end)

arataPodiumul(false)
for i = 1, LOCURI do
	if not pupitre[i] then
		pePupitru(i, "", nil)
	end
end

-- Numărătoarea până la start, o dată pe secundă
task.spawn(function()
	while true do
		pasDeAsteptare()
		task.wait(1)
	end
end)

print("[Arena] server pornit")
