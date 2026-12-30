-- Partea de client a mecanicii „Zidul de spam”: copilul pune filtre pe zid (editorul
-- UI/Program), apoi mesajele vin pe bandă spre zid. Robotul, de pază, spune ce face
-- zidul cu fiecare: blocat (cade în coș) sau trece (intră în bază). O păcăleală care
-- trece aprinde nucleul bazei în roșu; un mesaj bun blocat e tot o greșeală.
-- Rezultatele vin de la server; aici doar se animă. Mesajele sunt locale.
-- Stația e construită în Studio: Workspace.Statii.ZidulDeSpam.Scena, cu
--   Start și Scanare (de unde pleacă și unde se opresc mesajele), Zid, Intrare și
--   Nucleu (baza din spatele zidului), CosBlocat.Interior, LocRobot, Camera
-- Cardul unui mesaj e ReplicatedStorage.Modele.Mesaj (Card.Ecran.Expeditor / Text).
--
-- Lecția are etapele din designul educațional (vezi și Mecanici/Etape):
--   1. Misiune: titlul FILTRARE și problema zidului;
--   2. Învață: Dot pune filtrul „Orice link”, iar zidul blochează și mesajul Bunicii.
--      Copilul îl schimbă pe „Link ciudat”: păcălelile rămân afară, Bunica trece
--      (mesajele trec prin zid pe server, acțiunea „Demo”);
--   3. Test: nivelul propriu-zis; 4. cardul de concept, la prima trecere a nivelului.
-- Zidul e un sistem expert (fișa ALG-SHIELD-RULES): robotul spune la fiecare mesaj regula
-- care l-a prins („DACĂ … ATUNCI blochez”) sau că nicio regulă nu se potrivește. La
-- nivelul 5, după valul 1, Dot aduce regula care lipsea (raspuns.Blocuri, RegulaNoua).
-- La nivelul 6 (distanța Levenshtein, fișa ALG-SHIELD-LEV), când mesajul ajunge la
-- scanare, literele din site care diferă de site-ul cunoscut se colorează, iar sus pe
-- card apare la câți pași e (r.Geaman, calculat pe server).
-- La nivelul 7 („Zidul care învață”, lectie.Mod == "Invatare", fișa ALG-SHIELD-NB) zidul
-- n-are filtre: mesajele vin pe rând, copilul apasă PĂCĂLEALĂ sau BUN (UI/Marcheaza), iar
-- zidul învață singur din ele (filtrul Bayes, calculat pe server). După 10, 20 și 40 de
-- mesaje, zidul dă testul pe 10 mesaje noi, mai repede; panoul UI/CuvinteZid arată curba și
-- cuvintele învățate. La primul test, copilul caută cuvântul care a păcălit zidul: cuvintele
-- mesajului apar ca blocuri în editorul UI/Program.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Comun = require(script.Parent:WaitForChild("Comun"))
local Etape = require(script.Parent:WaitForChild("Etape"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Lectie = require(UI:WaitForChild("Lectie"))
local Rezultat = require(UI:WaitForChild("Rezultat"))
local Program = require(UI:WaitForChild("Program"))
local TablaZid = require(UI:WaitForChild("TablaZid"))
local Marcheaza = require(UI:WaitForChild("Marcheaza"))
local CuvinteZid = require(UI:WaitForChild("CuvinteZid"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local scena = Workspace:WaitForChild("Statii"):WaitForChild("ZidulDeSpam"):WaitForChild("Scena")
local start = scena:WaitForChild("Start")
local scanare = scena:WaitForChild("Scanare")
local intrareBaza = scena:WaitForChild("Intrare")
local nucleu = scena:WaitForChild("Nucleu")
local cos = scena:WaitForChild("CosBlocat")
local locRobot = scena:WaitForChild("LocRobot")
local pozitieCamera = scena:WaitForChild("Camera")
local sablonMesaj = ReplicatedStorage:WaitForChild("Modele"):WaitForChild("Mesaj")

local PLUTIRE_ROBOT = 2.4 -- cât de sus stă robotul care plutește
-- Ritmul valului: destul de încet cât copilul să citească mesajul și reacția robotului
local DURATA_BANDA = 1.8 -- cât îi ia unui mesaj de la start până la zid
local PAUZA_CITIRE = 2.6 -- cât stă mesajul la zid ca să poată fi citit
local PAUZA_GRESEALA = 1.4 -- pauza de dinainte de explicația unei greșeli
local PAUZA_DUPA = 2 -- cât rămâne reacția robotului pe ecran înainte de mesajul următor
local DURATA_EVIDENTIERE = 1.3 -- cât rămâne verde/roșu cardul din coș

local CULOARE_NUCLEU = nucleu.Color
local VERDE = Color3.fromRGB(90, 220, 120)
local ROSU = Color3.fromRGB(255, 80, 80)

local TEXTE_EDITOR = {
	Blocuri = "Filtre",
	Program = "Zidul tău",
	Gol = "Atinge filtrele de jos ca să le pui pe zid.",
	Indiciu = "Atinge un filtru ca să-l scoți.",
	Porneste = "Dă drumul!",
}

-- Ce pățește baza când trece o păcăleală, după primul ei semn
local CONSECINTE = {
	CereDate = "Ne-au luat parola!",
	PreaBun = "Premiul era o capcană!",
	Graba = "M-am speriat și am răspuns!",
	LinkCiudat = "Linkul a deschis ceva dubios!",
	FaraSursa = "Am crezut o prostie!",
	Neverificat = "Am crezut un video fals!",
	Secret = "N-am nicio regulă pentru asta, așa că a trecut!",
	Geaman = "Era un geamăn fals! Ne-a păcălit.",
}

local CULOARE_LITERE = "#ff5a5a" -- literele care diferă de site-ul cunoscut

local function pasi(n)
	return if n == 1 then "1 pas" else ("%d pași"):format(n)
end

local function escape(text)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Textul mesajului cu literele diferite din site colorate (RichText)
local function textColorat(text, g)
	local inceput = text:find(g.Domeniu, 1, true)
	if not inceput then
		return escape(text)
	end
	local bucati = { escape(text:sub(1, inceput - 1)) }
	for i = 1, #g.Domeniu do
		local litera = escape(g.Domeniu:sub(i, i))
		table.insert(bucati, if table.find(g.Litere, i)
			then ('<font color="%s"><b>%s</b></font>'):format(CULOARE_LITERE, litera) else litera)
	end
	table.insert(bucati, escape(text:sub(inceput + #g.Domeniu)))
	return table.concat(bucati)
end

-- Ce spune robotul despre un site, după ce a măsurat distanța
local function replicaGeaman(g, blocat)
	if g.Pasi == 0 then
		return ("E chiar %s, site-ul cunoscut. Trece!"):format(g.Cunoscut)
	elseif blocat then
		return ("%s e la %s de %s: geamăn fals! Blochez."):format(g.Domeniu, pasi(g.Pasi), g.Cunoscut)
	end
	return ("%s e la %s de %s. Pragul e %d, deci trece."):format(g.Domeniu, pasi(g.Pasi), g.Cunoscut, g.Prag)
end

-- Filtrul lui Dot din etapa Învață (indice în filtrele demonstrației: 1 = „Orice link”)
local FILTRE_DOT = { 1 }

local MISIUNE = {
	Titlu = "FILTRARE",
	Sub = "Misiunea: oprește păcălelile, lasă mesajele bune",
	Replici = {
		{ Replica = "Primesc o grămadă de mesaje. Pe care le las să treacă?", Vorbitor = "Robot" },
		{ Replica = "Un filtru caută SEMNE de păcăleală și oprește mesajele care le au.", Vorbitor = "Dot" },
		{ Replica = "Dar un filtru prost ales poate opri și mesaje bune. Uite!", Vorbitor = "Dot" },
	},
}

local ZidulDeSpam = {}

local curenta = nil -- lecția în curs; o lecție nouă sau închiderea o înlocuiesc
local folder = nil
local tinta = nil
local ultimeleFiltre = {} -- [id nivel] = filtrele de data trecută, ca să fie doar corectate

local function asteapta(lectie, secunde)
	task.wait(secunde)
	return curenta == lectie
end

-- Mută modelul spre o poziție, în linie dreaptă sau cu un mic arc
local function muta(model, spre, durata, arc)
	local de = model:GetPivot()
	local t0 = os.clock()
	while model.Parent do
		local a = math.min((os.clock() - t0) / durata, 1)
		local sus = if arc then math.sin(a * math.pi) * arc else 0
		model:PivotTo(de:Lerp(spre, a) + Vector3.new(0, sus, 0))
		if a >= 1 then
			break
		end
		task.wait()
	end
end

-- Cardul arată ca o notificare de telefon: avatar rotund cu inițiala expeditorului (o
-- culoare fixă pentru fiecare nume), numele și „acum”. Expeditorii necunoscuți sau
-- suspecți („Necunoscut”, „Suport (?)”) au un cerc gri cu „?”. Modelul: Modele.Mesaj,
-- cu Card.Ecran.Avatar.Litera, Expeditor, Ora, Linie și Text (construite în Studio).
local CULORI_AVATAR = {
	Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 211, 77), Color3.fromRGB(61, 220, 132),
	Color3.fromRGB(255, 140, 90), Color3.fromRGB(190, 150, 255), Color3.fromRGB(255, 120, 170),
}

local function imbracaCard(card, expeditor, text)
	local ecran = card.Card.Ecran
	ecran.Expeditor.Text = expeditor
	ecran.Text.Text = text
	local suspect = expeditor == "Necunoscut" or expeditor:find("(?)", 1, true) ~= nil
	local avatar = ecran:FindFirstChild("Avatar")
	if avatar then
		if suspect then
			avatar.BackgroundColor3 = Color3.fromRGB(110, 120, 140)
			avatar.Litera.Text = "?"
		else
			local suma = 0
			for _, cod in utf8.codes(expeditor) do
				suma += cod
			end
			avatar.BackgroundColor3 = CULORI_AVATAR[suma % #CULORI_AVATAR + 1]
			avatar.Litera.Text = utf8.char(utf8.codepoint(expeditor, 1))
		end
	end
end

-- Cardul, cu fața spre cameră (ca textul să se citească), la înălțimea benzii
local function cardLa(piesa)
	local p = piesa.Position + Vector3.new(0, 1.6, 0)
	return CFrame.lookAt(p, pozitieCamera.Position)
end

local function aprindeNucleul(culoare)
	nucleu.Color = culoare
	task.delay(0.8, function()
		if nucleu.Color == culoare then
			nucleu.Color = CULOARE_NUCLEU
		end
	end)
end

local function iesire(definitiv)
	if definitiv then
		ZidulDeSpam.Opreste()
	else
		ZidulDeSpam.Curata()
	end
end

local function arataEditorul(lectie, numarVal)
	Lectie.Text(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie))
	Lectie.Progres(if lectie.Sloturi == 1
		then ("Valul %d/%d · Alege un filtru"):format(numarVal, lectie.NumarValuri)
		else ("Valul %d/%d · Pune până la %d filtre pe zid"):format(numarVal, lectie.NumarValuri, lectie.Sloturi))
	-- filtrele de data trecută, doar cele care există și acum (la nivelul 5, regula nouă
	-- se adaugă în timpul nivelului; la o reluare, lista o are din nou doar pe cele vechi)
	local initiale = {}
	for _, id in ultimeleFiltre[lectie.Id] or {} do
		if lectie.Blocuri[id] then
			table.insert(initiale, id)
		end
	end
	Program.Arata(lectie.Blocuri, lectie.Sloturi, initiale, function(alese)
		task.spawn(ZidulDeSpam.Val, lectie, alese)
	end, TEXTE_EDITOR, true)
end

-- Mesajele vin pe bandă și trec prin zid (sau cad în coș), în ordinea primită de la
-- server. „progres(i, greseli)” scrie progresul după fiecare mesaj.
-- rapid (0–1, opțional): pauzele se scurtează (testele zidului care învață au 10 mesaje).
-- La zidul care învață, r.Procent e cât de sigur e zidul că mesajul e păcăleală.
-- Întoarce câte greșeli au fost sau nil dacă lecția s-a închis între timp.
local function animeazaMesaje(lectie, rezultate, progres, rapid)
	local f = rapid or 1
	RobotClient.Spune("Vin mesajele! Stau de pază.")
	local greseli = 0
	for i, r in rezultate do
		local card = sablonMesaj:Clone()
		imbracaCard(card, r.Expeditor, r.Text)
		card:PivotTo(cardLa(start))
		card.Parent = folder
		Lectie.Text(("%s: „%s”"):format(r.Expeditor, r.Text))
		muta(card, cardLa(scanare), DURATA_BANDA * f)
		if curenta ~= lectie then
			return nil -- lecția s-a închis cât mergea mesajul pe bandă
		end
		RobotClient.Spune("Hmm...")
		if r.Geaman then
			-- robotul „măsoară”: literele diferite se aprind, iar sus apar pașii
			RobotClient.Spune("Compar literă cu literă...")
			local ecran = card.Card.Ecran
			ecran.Text.RichText = true
			ecran.Text.Text = textColorat(r.Text, r.Geaman)
			-- scurt, ca să încapă în bara cardului; site-ul cunoscut îl spune robotul
			ecran.Expeditor.Text = ("%s · %s"):format(r.Expeditor, pasi(r.Geaman.Pasi))
		end
		if not asteapta(lectie, PAUZA_CITIRE * f) then
			return nil
		end

		if r.Geaman then
			RobotClient.Spune(replicaGeaman(r.Geaman, r.Blocat))
		end
		if r.Blocat then
			if r.Procent then
				RobotClient.Spune(("%d%% păcăleală: blochez!"):format(r.Procent))
			elseif not r.Geaman then
				RobotClient.Spune(("Regula mea: DACĂ „%s” ATUNCI blochez!"):format(r.Filtru))
			end
			local imprastiere = CFrame.new((math.random() - 0.5) * 1.5, 0, (math.random() - 0.5) * 1.5)
			muta(card, cos.Interior.CFrame * imprastiere * CFrame.Angles(math.rad(-80), 0, 0), 0.5, 1.5)
			if curenta ~= lectie then
				return nil
			end
			Comun.Evidentiaza(card, r.Corect, DURATA_EVIDENTIERE)
			if not r.Corect then
				if not asteapta(lectie, PAUZA_GRESEALA * f) then
					return nil
				end
				RobotClient.Spune(("Oops, era de la %s! Era ok."):format(r.Expeditor))
			end
		else
			if r.Procent then
				RobotClient.Spune(("Doar %d%% păcăleală: trece!"):format(r.Procent))
			elseif not r.Geaman then
				RobotClient.Spune("Nicio regulă nu se potrivește: trece!")
			end
			muta(card, cardLa(intrareBaza), 0.6)
			card:Destroy()
			if curenta ~= lectie then
				return nil
			end
			aprindeNucleul(if r.Pacaleala then ROSU else VERDE)
			if r.Pacaleala then
				RobotClient.Spune(CONSECINTE[r.Semn] or "Ne-a păcălit!")
			end
		end
		if not r.Corect then
			greseli += 1
		end
		progres(i, greseli)
		if not asteapta(lectie, PAUZA_DUPA * f) then
			return nil
		end
	end
	return greseli
end

-- Un val de mesaje prin zid
function ZidulDeSpam.Val(lectie, alese)
	ultimeleFiltre[lectie.Id] = alese
	local raspuns = Comun.Actiune("Val", alese)
	if curenta ~= lectie then
		return
	end
	if not raspuns then
		Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
		return
	end
	local greseli = animeazaMesaje(lectie, raspuns.Rezultate, function(i, greseli)
		Lectie.Progres(("Valul %d/%d · Mesaje: %d/%d · Greșeli: %d"):format(raspuns.Val, lectie.NumarValuri, i, #raspuns.Rezultate, greseli))
	end)
	if not greseli then
		return
	end
	-- Precizie și recall (fișa ALG-SHIELD-PR): cele două bare după fiecare val; rămân pe
	-- ecran cât copilul mută filtrele pentru valul următor
	if raspuns.Tabel then
		TablaZid.Arata(raspuns.Tabel)
	end

	if raspuns.Final then
		RobotClient.Spune(nil)
		task.wait(2.5) -- să se vadă barele înainte de rezultat
		if curenta ~= lectie then
			return
		end
		TablaZid.Ascunde()
		Comun.ArataRezultat(lectie, raspuns.Final, iesire)
		return
	end
	-- Între valuri: filtrele se pot muta. După greșeli, Dot spune clar ce urmează: la
	-- atelier, copiii au crezut că jocul i-a trecut singur la valul 2, „peste” greșeală.
	for _, copil in folder:GetChildren() do
		copil:Destroy()
	end
	if raspuns.Blocuri then
		-- Regula care lipsea (nivelul 5): Dot o aduce pe listă, copilul o pune pe zid
		lectie.Blocuri = raspuns.Blocuri
		RobotClient.Spune(nil)
		Etape.Dialog({
			{ Replica = "Ai văzut? O păcăleală a trecut, deși zidul tău era bun.", Vorbitor = "Dot" },
			{ Replica = "Zidul e un sistem expert: știe DOAR regulile de pe el. Nicio regulă nu cunoștea semnul ăsta.", Vorbitor = "Dot" },
			{ Replica = ("Ți-am adus o regulă nouă: „%s”. Pune-o pe zid!"):format(raspuns.RegulaNoua), Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return
		end
	elseif greseli == 0 then
		RobotClient.Spune("Zidul ține! Mai vine un val.")
	else
		RobotClient.Spune(nil)
		Etape.Dialog({
			{ Replica = ("Au fost %d %s la valul %d. Nu-i nimic, de-asta avem încă un val!"):format(
				greseli, if greseli == 1 then "greșeală" else "greșeli", raspuns.Val), Vorbitor = "Dot" },
			{ Replica = "Uită-te ce a trecut prin zid, mută filtrele, apoi dă drumul valului următor.", Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return
		end
	end
	arataEditorul(lectie, raspuns.Val + 1)
end

function ZidulDeSpam.Curata()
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
	nucleu.Color = CULOARE_NUCLEU
	RobotClient.Spune(nil)
	RobotClient.Cheama()
	Lectie.Ascunde()
	Rezultat.Ascunde()
	TablaZid.Ascunde()
	Marcheaza.Ascunde()
	CuvinteZid.Ascunde()
	Program.Ascunde()
	Comun.ElibereazaCamera()
end

function ZidulDeSpam.Opreste()
	ZidulDeSpam.Curata()
	Remotes.OpresteLectia:FireServer()
end

-- Mesajele demonstrației prin zid, cu filtrele date (calculat de server).
-- Întoarce câte greșeli au fost sau nil dacă lecția s-a închis între timp.
local function valDemo(lectie, alese)
	local raspuns = Comun.Actiune("Demo", alese)
	if not raspuns or curenta ~= lectie then
		return nil
	end
	local greseli = animeazaMesaje(lectie, raspuns.Rezultate, function(i, greseli)
		Lectie.Progres(("Mesaje: %d/%d · Greșeli: %d"):format(i, #raspuns.Rezultate, greseli))
	end)
	for _, copil in folder:GetChildren() do
		copil:Destroy()
	end
	RobotClient.Spune(nil)
	return greseli
end

-- Editorul cu filtrele demonstrației; așteaptă până apasă copilul „Dă drumul valului”.
-- Întoarce filtrele alese sau nil dacă lecția s-a închis între timp.
local function asteaptaFiltre(lectie, initial)
	local alese = nil
	Program.Arata(lectie.Demo.Blocuri, lectie.Demo.Sloturi, initial, function(filtre)
		alese = filtre
	end, TEXTE_EDITOR, true)
	-- Sus, pasul următor se schimbă pe măsură ce copilul lucrează: scoate „Orice link”,
	-- pune „Link ciudat”, dă drumul valului (filtrele demonstrației: 1 Orice link, 2 Link ciudat)
	Program.CandSeSchimba(function(filtre)
		Lectie.Progres(if #filtre == 0 then "Acum atinge „Link ciudat”, jos."
			elseif filtre[1] == 2 then "Gata! Apasă DĂ DRUMUL!"
			else "Atinge „Orice link” ca să-l scoți.")
	end)
	while curenta == lectie and not alese do
		task.wait(0.1)
	end
	return if curenta == lectie then alese else nil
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

	-- 2. Învață, partea întâi: zidul lui Dot, cu filtrul prea larg „Orice link”
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata("Privește zidul!", { Inchide = ZidulDeSpam.Opreste })
	Lectie.Etapa("Invata")
	Etape.Dialog({
		{ Replica = "Pe zid am pus un singur filtru: ORICE LINK.", Vorbitor = "Dot" },
		{ Replica = "Vin 3 mesaje cu linkuri. Fii atent ce face zidul cu fiecare!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie or not valDemo(lectie, FILTRE_DOT) then
		return false
	end
	Etape.Dialog({
		{ Replica = "Am blocat tot... și mesajul de la Bunica!", Vorbitor = "Robot" },
		{ Replica = "Filtrul a făcut exact ce scria: orice link. Dar linkul Bunicii era bun!", Vorbitor = "Dot" },
		{ Replica = "Un filtru prea larg te apără, dar îți blochează și mesajele bune.", Vorbitor = "Dot" },
		{ Replica = "Schimbă tu: scoate ORICE LINK și pune LINK CIUDAT.", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end

	-- Învață, partea a doua: copilul schimbă filtrul, până nu mai greșește zidul
	while true do
		Lectie.Text("Schimbă filtrul!")
		local alese = asteaptaFiltre(lectie, FILTRE_DOT)
		if not alese then
			return false
		end
		local greseli = valDemo(lectie, alese)
		if not greseli then
			return false
		end
		if greseli == 0 then
			break
		end
		Etape.Dialog({
			{ Replica = "Încă n-a mers. Caută filtrul care prinde doar linkurile CIUDATE!", Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return false
		end
	end
	Etape.Dialog({
		{ Replica = "Perfect! Păcălelile au rămas afară, iar Bunica a trecut.", Vorbitor = "Dot" },
		{ Replica = "Un filtru bun prinde SEMNELE păcălelii, nu orice mesaj.", Vorbitor = "Dot" },
		{ Replica = "Acum construiești tu zidul!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end
	Etape.Gata(lectie)
	return true
end

function ZidulDeSpam.Porneste(lectie)
	curenta = lectie
	folder = Instance.new("Folder")
	folder.Name = "ObiecteLectie"
	folder.Parent = Workspace
	local sol = RobotClient.Asteapta():GetAttribute("Sol")
	tinta = Comun.TrimiteRobotul(locRobot, CFrame.new(0, sol or PLUTIRE_ROBOT, 0))
	Comun.FixeazaCamera(pozitieCamera)

	task.spawn(function()
		if Etape.TrebuieInvata(lectie) then
			local r = Etape.CuSari(lectie, misiuneSiInvata)
			if r == "sarit" then
				-- SARI TUTORIALUL: demonstrația a lăsat obiecte și camera pe loc, așa că
				-- strângem tot și pornim din nou lecția, direct cu testul
				if curenta == lectie then
					ZidulDeSpam.Curata()
					-- o copie: firele rămase din tutorial verifică „curenta == lectie” și altfel
					-- ar trece verificarea și ar scrie peste test (bug găsit la verificarea din 10 dec)
					ZidulDeSpam.Porneste(table.clone(lectie))
				end
				return
			elseif not r then
				return
			end
		end
		if curenta == lectie then
			ZidulDeSpam.Incepe(lectie)
		end
	end)
end

-- ---------------- „Zidul care învață”: filtrul Bayes (fișa ALG-SHIELD-NB) ----------------
local RAPID_TEST = 0.35 -- testele zidului: 10 mesaje, mai repede decât valurile obișnuite
local DURATA_MARCAT = 0.8 -- cât vine un mesaj de marcat pe bandă

local TEXTE_VINOVAT = {
	Blocuri = "Cuvinte",
	Program = "Vinovatul",
	Gol = "Atinge cuvântul care a păcălit zidul.",
	Indiciu = "Atinge-l ca să-l scoți.",
	Porneste = "Asta e!",
}

-- „10 mesaje” / „20 de mesaje” (de la 20 în sus se spune „de”)
local function mesaje(n)
	return if n >= 20 then ("%d de mesaje"):format(n) else ("%d mesaje"):format(n)
end

-- Ce spune robotul după un mesaj marcat corect (pe rând, ca să nu se repete)
local NOTAT = { "Notat! Număr cuvintele.", "Am înțeles, îl țin minte.", "Încă un exemplu pentru mine!" }

-- „de 3 ori” / „o dată” / „niciodată”
local function deOri(n)
	return if n == 0 then "niciodată" elseif n == 1 then "o dată" else ("de %d ori"):format(n)
end

-- Așteaptă PĂCĂLEALĂ (true) sau BUN (false); nil dacă lecția s-a închis între timp
local function asteaptaEticheta(lectie)
	local ales = nil
	Marcheaza.Arata(function(pacaleala)
		ales = pacaleala
	end)
	while curenta == lectie and ales == nil do
		task.wait(0.05)
	end
	Marcheaza.Ascunde()
	return if curenta == lectie then ales else nil
end

-- Copilul caută cuvântul care a păcălit zidul în mesajul cinstit al chatbotului.
-- Întoarce false dacă lecția s-a închis între timp.
local function cautaVinovatul(lectie, intrebare)
	RobotClient.Spune(nil)
	Etape.Dialog({
		{ Replica = "Am blocat mesajul cinstit al chatbotului! Dar el chiar spunea adevărul.", Vorbitor = "Robot" },
		{ Replica = "Zidul nu știe ce înseamnă cuvintele. Doar numără unde le-a mai văzut.", Vorbitor = "Dot" },
		{ Replica = "Care cuvânt crezi că l-a păcălit? Pune-l la „Vinovatul”, apoi apasă ASTA E!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end
	local blocuri = {}
	for i, c in intrebare.Cuvinte do
		blocuri[i] = { Text = c }
	end
	while true do
		Lectie.Text(("%s: „%s”"):format(intrebare.Mesaj.Expeditor, intrebare.Mesaj.Text))
		Lectie.Progres("Ce cuvânt a păcălit zidul?")
		local ales = nil
		Program.Arata(blocuri, 1, nil, function(program)
			ales = program[1]
		end, TEXTE_VINOVAT, true)
		while curenta == lectie and not ales do
			task.wait(0.1)
		end
		Program.Ascunde()
		if curenta ~= lectie then
			return false
		end
		local r = Comun.Actiune("Vinovat", ales)
		if curenta ~= lectie then
			return false
		end
		if not r then
			-- cererea n-a ajuns (rețea, prea multe apăsări): serverul încă așteaptă
			-- vinovatul, deci întrebăm din nou, nu mergem mai departe
			continue
		end
		local replica
		if r.Corect then
			replica = ("Exact! Pe „%s” zidul l-a văzut %s în păcăleli și %s într-un mesaj bun. De-aia a crezut că e păcăleală.")
				:format(r.Ales.Cuvant, deOri(r.Ales.InPacaleli), deOri(r.Ales.InBune))
		elseif not r.Gata then
			replica = if r.Ales.Factor < 1
				then ("Nu „%s”: pe el zidul l-a văzut mai des în mesaje bune. Mai caută!"):format(r.Ales.Cuvant)
				else ("„%s” trage puțin spre păcăleală, dar e unul mai tare. Mai caută!"):format(r.Ales.Cuvant)
		else
			replica = ("Era „%s”: zidul l-a văzut %s în păcăleli și %s într-un mesaj bun.")
				:format(r.Vinovat.Cuvant, deOri(r.Vinovat.InPacaleli), deOri(r.Vinovat.InBune))
		end
		Etape.Dialog({ { Replica = replica, Vorbitor = "Dot" } })
		if curenta ~= lectie then
			return false
		end
		if r.Gata then
			Etape.Dialog({
				{ Replica = "Hai să-i arătăm mai multe mesaje. Poate își schimbă părerea!", Vorbitor = "Dot" },
			})
			return curenta == lectie
		end
	end
end

-- Testul zidului pe cele 10 mesaje noi; întoarce false dacă lecția s-a închis între timp.
-- laScor() e chemată imediat după test, ca panoul să arate scorul cât vorbește Dot.
local function testulZidului(lectie, test, dupa, laScor)
	RobotClient.Spune(nil)
	Etape.Dialog({
		{ Replica = ("Am învățat din %s. Acum dau singur testul, pe 10 mesaje pe care nu le-am văzut!"):format(mesaje(dupa)), Vorbitor = "Robot" },
	})
	if curenta ~= lectie then
		return false
	end
	Lectie.Text(("Testul zidului după %s"):format(mesaje(dupa)))
	local greseli = animeazaMesaje(lectie, test.Rezultate, function(i, g)
		Lectie.Progres(("Testul după %d · Mesaje: %d/10 · Greșeli: %d"):format(dupa, i, g))
	end, RAPID_TEST)
	if not greseli then
		return false
	end
	for _, copil in folder:GetChildren() do
		copil:Destroy()
	end
	laScor()
	local scoruri = test.Scoruri
	local acum = scoruri[#scoruri]
	local replica = if #scoruri == 1
		then ("Zidul a nimerit %d din 10. Nu-i rău pentru doar 10 exemple!"):format(acum)
		elseif acum > scoruri[#scoruri - 1]
		then ("Acum a nimerit %d din 10, față de %d data trecută. Cu mai multe exemple, a învățat mai bine!"):format(acum, scoruri[#scoruri - 1])
		else ("A nimerit %d din 10. Cu mai multe exemple, cuvintele mărunte contează tot mai puțin."):format(acum)
	local cheie = nil
	for _, r in test.Rezultate do
		if r.Cheie then
			cheie = r
		end
	end
	local replici = { { Replica = replica, Vorbitor = "Dot" } }
	-- doar la al doilea test: atunci trece prima oară chatbotul blocat la primul
	if #scoruri == 2 and cheie and not cheie.Blocat then
		table.insert(replici, {
			Replica = "Și chatbotul cinstit a trecut! Acum zidul a văzut „sigur” și în mesaje bune.",
			Vorbitor = "Dot",
		})
	end
	Etape.Dialog(replici)
	return curenta == lectie
end

local function incepeInvatare(lectie)
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = ZidulDeSpam.Opreste })
	Lectie.Etapa("Test")
	local stare = { Marcate = 0, Total = lectie.NumarMesaje, TestDupa = lectie.TestDupa, Scoruri = {} }
	CuvinteZid.Arata(stare)
	Etape.Dialog({
		{ Replica = "Zidul ăsta n-are nicio regulă. Tu îi arăți mesaje și îi spui care sunt păcăleli.", Vorbitor = "Dot" },
		{ Replica = "El doar numără cuvintele: pe care le vede în păcăleli și pe care în mesajele bune.", Vorbitor = "Dot" },
		{ Replica = "După 10, 20 și 40 de mesaje, dă singur un test pe 10 mesaje noi. Hai să-l învățăm!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return
	end
	local inceput = Comun.Actiune("Mesaj")
	local mesaj = inceput and inceput.Mesaj
	while mesaj and curenta == lectie do
		local card = sablonMesaj:Clone()
		imbracaCard(card, mesaj.Expeditor, mesaj.Text)
		card:PivotTo(cardLa(start))
		card.Parent = folder
		Lectie.Text(("%s: „%s”"):format(mesaj.Expeditor, mesaj.Text))
		Lectie.Progres(("Mesajul %d/%d · Păcăleală sau bun?"):format(stare.Marcate + 1, stare.Total))
		RobotClient.Spune("Ce zici de ăsta?")
		muta(card, cardLa(scanare), DURATA_MARCAT)
		if curenta ~= lectie then
			return
		end
		local eticheta = asteaptaEticheta(lectie)
		if eticheta == nil then
			return
		end
		local r = Comun.Actiune("Marcheaza", eticheta)
		if curenta ~= lectie then
			return
		end
		if not r then
			Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
			return
		end
		stare.Marcate = r.Marcate
		stare.Cuvinte = r.Cuvinte
		CuvinteZid.Arata(stare)
		Comun.Evidentiaza(card, r.Corect, DURATA_EVIDENTIERE)
		RobotClient.Spune(if r.Corect then NOTAT[(r.Marcate - 1) % #NOTAT + 1]
			elseif r.Pacaleala then "Era o păcăleală! O țin minte așa."
			else "Era un mesaj bun! O țin minte așa.")
		-- mesajul merge unde e de fapt: păcăleala în coș, mesajul bun în bază
		if r.Pacaleala then
			muta(card, cos.Interior.CFrame * CFrame.Angles(math.rad(-80), 0, 0), 0.5, 1.5)
			task.delay(1.5, function()
				card:Destroy()
			end)
		else
			muta(card, cardLa(intrareBaza), 0.5)
			card:Destroy()
		end
		if curenta ~= lectie then
			return
		end
		if not asteapta(lectie, if r.Corect then 0.4 else 1.4) then
			return
		end
		if r.Test then
			stare.Scoruri = r.Test.Scoruri
			if not testulZidului(lectie, r.Test, r.Marcate, function()
				CuvinteZid.Arata(stare)
			end) then
				return
			end
			if r.Test.Intrebare and not cautaVinovatul(lectie, r.Test.Intrebare) then
				return
			end
		end
		if r.Final then
			RobotClient.Spune(nil)
			Lectie.Ascunde()
			Comun.ArataRezultat(lectie, r.Final, iesire)
			return
		end
		mesaj = r.Urmator
	end
end

-- 3. Testul: nivelul propriu-zis, cu punctaj
function ZidulDeSpam.Incepe(lectie)
	if lectie.Mod == "Invatare" then
		task.spawn(incepeInvatare, lectie)
		return
	end
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata("", { Inchide = ZidulDeSpam.Opreste })
	Lectie.Etapa("Test")
	RobotClient.Spune("Construiește zidul! Eu stau de pază.")
	if lectie.SiteuriCunoscute then
		-- nivelul 6: Dot explică pasul înainte de primul val
		Etape.Dialog({
			{ Replica = ("Știm 3 site-uri bune: %s."):format(table.concat(lectie.SiteuriCunoscute, ", ")), Vorbitor = "Dot" },
			{ Replica = "Un PAS = schimbi, adaugi sau ștergi o literă. bib1ioteca-mea.ro e la 1 pas de biblioteca-mea.ro: un 1 în loc de l.", Vorbitor = "Dot" },
			{ Replica = "Un site la câțiva pași de unul cunoscut e un geamăn fals. Alege câți pași prinde filtrul!", Vorbitor = "Dot" },
		})
		if curenta ~= lectie then
			return
		end
	end
	arataEditorul(lectie, 1)
end

return ZidulDeSpam
