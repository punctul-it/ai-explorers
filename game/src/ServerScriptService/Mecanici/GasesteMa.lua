-- Mecanica „Găsește-mă, robotule!” (zona Antrenare): hide and seek cu robotul.
-- În antrenament copilul se ascunde de câteva ori, iar robotul reține ce au în comun
-- toate ascunzătorile (o trăsătură care a fost mereu la fel e „importantă”, una care
-- s-a schimbat „nu contează”). La test zona se schimbă, iar robotul caută întâi
-- locurile care se potrivesc cel mai bine cu ce a reținut.
-- Lecția: exemplele variate în ce NU contează îl învață pe robot regula adevărată;
-- exemplele prea asemănătoare îl fac să rețină și detalii fără importanță.
-- Algoritmul e Find-S (Tom Mitchell, 1997), fișa ALG-BRAIN-FINDS: robotul pornește de la
-- prima ascunzătoare și, la fiecare ascunzătoare nouă, orice trăsătură care diferă devine
-- „orice”. Ca copilul să vadă asta pe loc, serverul trimite după FIECARE ascundere
-- căsuțele panoului „Robotul crede” (formă, culoare, mărime) și ce s-a șters acum.
-- Mod „Prinde” (fișa ALG-BRAIN-TS, „Prinde-mă dacă poți”): 8 runde, locurile se pot
-- refolosi. Robotul ține pentru fiecare loc un borcan: bilă verde când te-a găsit acolo,
-- bilă roșie când a căutat degeaba. În primele RundeSigur runde caută „doar unde e
-- sigur” (în ordinea borcanelor), apoi primește creierul Thompson sampling: din fiecare
-- borcan trage un „vis” Beta(1 + verzi, 1 + roșii) și caută în ordinea viselor.
-- Nivelurile sunt în Lectii/Ascunzatori. Interfața comună: Services/LessonService.

local Workspace = game:GetService("Workspace")

local Niveluri = require(script.Parent.Parent.Lectii.Ascunzatori)
local Etape = require(script.Parent.Etape)
local BayesConcept = require(script.Parent.BayesConcept) -- creierul nivelului „Harta de căldură”
local Arbore = require(script.Parent.Arbore) -- creierul nivelului „Unde nu m-aș ascunde” (fișa ALG-BRAIN-TREE)

local NUME = "GasesteMa"
local TRASATURI = { "Tip", "Culoare", "Marime" }
local RAZA_ASCUNDERE = 6.5 -- cât de aproape (în studs) de o ascunzătoare trebuie să fii; puțin peste cea din client

-- Cuvintele pentru descrieri: „un butoi roșu mare”, „lângă cutii albastre”
local TIPURI = {
	Butoi = { Un = "un butoi", Plural = "butoaie", Feminin = false },
	Cutie = { Un = "o cutie", Plural = "cutii", Feminin = true },
	Tufa = { Un = "o tufă", Plural = "tufe", Feminin = true },
}
local ADJECTIVE = { -- { masculin/neutru, feminin, plural }
	Rosu = { "roșu", "roșie", "roșii" },
	Albastru = { "albastru", "albastră", "albastre" },
	Verde = { "verde", "verde", "verzi" },
	Galben = { "galben", "galbenă", "galbene" },
	Mare = { "mare", "mare", "mari" },
	Mic = { "mic", "mică", "mici" },
}
local NUME_TRASATURI = { Tip = "felul lucrului", Culoare = "culoarea", Marime = "mărimea" }
local ACEEASI = { Tip = "aceeași formă", Culoare = "aceeași culoare", Marime = "aceeași mărime" }

-- Pentru panoul „Robotul crede” și replicile de după fiecare ascundere.
-- (cu majuscule scrise de mână: string.upper nu știe de ș, ă, ț)
local CASUTE = { Tip = "FORMĂ", Culoare = "CULOARE", Marime = "MĂRIME" }
local MAJUSCULE = {
	Butoi = "BUTOI", Cutie = "CUTIE", Tufa = "TUFĂ",
	Rosu = "ROȘU", Albastru = "ALBASTRU", Verde = "VERDE", Galben = "GALBEN",
	Mare = "MARE", Mic = "MIC",
}
local MICI = {
	Butoi = "butoi", Cutie = "cutie", Tufa = "tufă",
	Rosu = "roșu", Albastru = "albastru", Verde = "verde", Galben = "galben",
	Mare = "mare", Mic = "mic",
}
local ALTA = { Tip = "Altă formă", Culoare = "Altă culoare", Marime = "Altă mărime" }
local NU_CONTEAZA = { Tip = "forma", Culoare = "culoarea", Marime = "mărimea" }
local DIFERITE = { Tip = "forme", Culoare = "culori", Marime = "mărimi" }

local GasesteMa = {}
-- Nivelurile (cu Titlu), pentru alegerea nivelului din „Vrei să începi?” (LessonService)
GasesteMa.ListaNiveluri = Niveluri

-- ---------------- Thompson sampling (fișa ALG-BRAIN-TS) ----------------
-- Un vis Beta(a, b), cu a și b întregi: al a-lea cel mai mic dintre a + b − 1 numere la
-- întâmplare. Borcanele cu puține bile dau vise împrăștiate, cele pline, vise sigure.
-- Simulat pe 2.000 de jocuri (8 runde, bilă roșie la fiecare căutare degeaba): contra
-- unui copil care se ascunde mereu unde e cel mai puțin sigur robotul, „doar sigur”
-- verifică toate 8 locurile, Thompson 5,5, la întâmplare 4,5; contra unui copil cu loc
-- preferat (70%), 2,6 / 3,1 / 4,5. Thompson e greu de păcălit și tot învață.
local aleator = Random.new()

local function vis(a, b)
	local numere = {}
	for i = 1, a + b - 1 do
		numere[i] = aleator:NextNumber()
	end
	table.sort(numere)
	return numere[a]
end

-- Cât de sigur e robotul de un loc (media borcanului)
local function medie(verzi, rosii)
	return (1 + verzi) / (2 + verzi + rosii)
end

-- Borcanele de la început: locurile care se potrivesc cu ce știe robotul (tufele mari)
-- pornesc cu câte o bilă verde pentru fiecare exemplu din ExempleRobot.
local function borcaneInitiale(lectie)
	local ipoteza = GasesteMa.Ipoteza(lectie.ExempleRobot)
	local verzi, rosii = {}, {}
	for i, loc in lectie.Test do
		local potrivit = true
		for t, valoare in ipoteza do
			potrivit = potrivit and loc[t] == valoare
		end
		verzi[i] = if potrivit then #lectie.ExempleRobot else 0
		rosii[i] = 0
	end
	return verzi, rosii
end

local function borcane(verzi, rosii)
	local lista = {}
	for i in verzi do
		lista[i] = { Verzi = verzi[i], Rosii = rosii[i] }
	end
	return lista
end

local function progres(profil)
	profil.Progres[NUME] = profil.Progres[NUME] or { Deblocat = 1, Puncte = {} }
	return profil.Progres[NUME]
end

-- „un butoi roșu mare”
function GasesteMa.Descriere(loc)
	local tip = TIPURI[loc.Tip]
	local gen = if tip.Feminin then 2 else 1
	return ("%s %s %s"):format(tip.Un, ADJECTIVE[loc.Culoare][gen], ADJECTIVE[loc.Marime][gen])
end

-- Ce a reținut robotul, în cuvinte: „butoaie roșii mari”, „lucruri mari”, „orice loc”
function GasesteMa.DescriereIpoteza(ipoteza)
	if not (ipoteza.Tip or ipoteza.Culoare or ipoteza.Marime) then
		return "orice loc"
	end
	local cuvinte = { if ipoteza.Tip then TIPURI[ipoteza.Tip].Plural else "lucruri" }
	if ipoteza.Culoare then
		table.insert(cuvinte, ADJECTIVE[ipoteza.Culoare][3])
	end
	if ipoteza.Marime then
		table.insert(cuvinte, ADJECTIVE[ipoteza.Marime][3])
	end
	return table.concat(cuvinte, " ")
end

-- Ce au în comun toate exemplele: fiecare trăsătură care a fost mereu la fel
function GasesteMa.Ipoteza(exemple)
	local ipoteza = {}
	for _, t in TRASATURI do
		local valoare = exemple[1] and exemple[1][t]
		for _, e in exemple do
			if e[t] ~= valoare then
				valoare = nil
				break
			end
		end
		ipoteza[t] = valoare
	end
	return ipoteza
end

local function potriviri(ipoteza, loc)
	local n = 0
	for _, t in TRASATURI do
		if ipoteza[t] and ipoteza[t] == loc[t] then
			n += 1
		end
	end
	return n
end

local function respecta(regula, loc)
	for t, valoare in regula do
		if loc[t] ~= valoare then
			return false
		end
	end
	return true
end

-- Ordinea în care caută robotul: întâi locurile cu cele mai multe potriviri;
-- la egalitate, în ordinea locurilor (Loc1, Loc2...)
function GasesteMa.OrdineCautare(ipoteza, locuri)
	local ordine = {}
	for i in locuri do
		table.insert(ordine, i)
	end
	table.sort(ordine, function(a, b)
		local pa, pb = potriviri(ipoteza, locuri[a]), potriviri(ipoteza, locuri[b])
		if pa ~= pb then
			return pa > pb
		end
		return a < b
	end)
	return ordine
end

-- Căsuțele panoului „Robotul crede”, în ordinea formă, culoare, mărime:
--   { Nume = "CULOARE", Valoare = "VERDE" sau "ORICE" sau "?", Orice = true/false,
--     Tinta = ce cere regula copilului („BUTOI” sau „ORICE”), Bine = căsuța e ca în regulă }
-- ipoteza = nil înseamnă că robotul n-a văzut încă nicio ascunzătoare („?” peste tot).
-- regula = nil (de ex. la „Păcălește-l!”): fără Tinta și fără Bine.
function GasesteMa.Casute(ipoteza, regula)
	local casute = {}
	for _, t in TRASATURI do
		local valoare = ipoteza and ipoteza[t]
		local casuta = {
			Trasatura = t,
			Nume = CASUTE[t],
			Valoare = if not ipoteza then "?" elseif valoare then MAJUSCULE[valoare] else "ORICE",
			Orice = ipoteza ~= nil and valoare == nil,
		}
		if regula then
			casuta.Tinta = if regula[t] then MAJUSCULE[regula[t]] else "ORICE"
			casuta.Bine = ipoteza ~= nil and regula[t] == valoare
		end
		table.insert(casute, casuta)
	end
	return casute
end

-- Ce spune robotul imediat după o ascundere: ce trăsături tocmai s-au șters (au devenit
-- „orice”) sau, dacă nu s-a șters nimic, că le crede în continuare pe toate.
function GasesteMa.ReplicaAscundere(exemple, inainte, acum)
	if #exemple == 1 then
		return ("Notat: %s! Deocamdată cred că toate trei contează."):format(GasesteMa.Descriere(exemple[1]))
	end
	local sterse = {}
	for _, t in TRASATURI do
		if inainte[t] and not acum[t] then
			table.insert(sterse, t)
		end
	end
	if #sterse > 0 then
		local alta, nuConteaza = {}, {}
		for i, t in sterse do
			table.insert(alta, if i == 1 then ALTA[t] else ALTA[t]:lower())
			table.insert(nuConteaza, NU_CONTEAZA[t])
		end
		return ("%s? Deci %s nu contează!"):format(table.concat(alta, " și "), table.concat(nuConteaza, " și "))
	end
	local pastrate = {}
	for _, t in TRASATURI do
		if acum[t] then
			table.insert(pastrate, MICI[acum[t]])
		end
	end
	if #pastrate == 0 then
		return "Iar altceva? Deci orice loc e bun!"
	end
	return ("Iar %s? Atunci %s!"):format(table.concat(pastrate, ", "),
		if #pastrate == 1 then "asta contează" else "toate astea contează")
end

-- Ce-i spunem copilului să facă la antrenament, concret: „Ascunde-te de 3 ori la butoaie
-- de culori și mărimi diferite!” (trăsăturile care NU sunt în regulă trebuie să varieze)
function GasesteMa.Sfat(lectie)
	local diferite = {}
	for _, t in TRASATURI do
		if not lectie.Regula[t] then
			table.insert(diferite, DIFERITE[t])
		end
	end
	return ("Ascunde-te de %d ori la %s de %s diferite!"):format(lectie.Ascunderi,
		GasesteMa.DescriereIpoteza(lectie.Regula), table.concat(diferite, " și "))
end

-- Locurile unde robotul caută întâi (cele cu cele mai multe potriviri cu ce a reținut);
-- gol dacă nu se potrivește nimic. Clientul le aprinde înainte de test.
function GasesteMa.Primele(ipoteza, locuri)
	local maxim = 0
	for _, loc in locuri do
		maxim = math.max(maxim, potriviri(ipoteza, loc))
	end
	local primele = {}
	if maxim > 0 then
		for i, loc in locuri do
			if potriviri(ipoteza, loc) == maxim then
				table.insert(primele, i)
			end
		end
	end
	return primele
end

-- Progresul arătat în întrebarea „Vrei să începi?”
function GasesteMa.Progres(profil)
	return ("Nivelul %d din %d"):format(math.min(progres(profil).Deblocat, #Niveluri), #Niveluri)
end

-- Cât de bine stăpânește copilul mecanica (0–1) și un text scurt, pentru statisticile
-- robotului (Services/Statistici): cele mai bune puncte de pe fiecare nivel, din 3.
function GasesteMa.Stapanire(profil)
	local puncte = 0
	for _, p in progres(profil).Puncte do
		puncte += p
	end
	local maxim = 3 * #Niveluri
	return puncte / maxim, ("%d puncte din %d"):format(puncte, maxim)
end

function GasesteMa.Alege(profil, nivel)
	local p = progres(profil)
	local n = nivel or math.min(p.Deblocat, #Niveluri)
	-- teste în Studio: atributul „ToateNivelurile” pe Workspace lasă orice nivel
	local toate = game:GetService("RunService"):IsStudio() and Workspace:GetAttribute("ToateNivelurile") == true -- doar în Studio
	if n < 1 or (n > p.Deblocat and not toate) or n > #Niveluri then
		n = math.min(p.Deblocat, #Niveluri)
	end
	local lectie = table.clone(Niveluri[n])
	lectie.Id = ("gasestema-%d"):format(n)
	lectie.Mecanica = NUME
	lectie.Concept = "generalizare"
	lectie.Nivel = n
	Etape.Pregateste(lectie, p)
	return lectie
end

function GasesteMa.Vizualizare(lectie)
	return {
		Id = lectie.Id,
		Mecanica = lectie.Mecanica,
		Nivel = lectie.Nivel,
		TotalNiveluri = #Niveluri,
		Titlu = lectie.Titlu,
		Mod = lectie.Mod,
		Regula = if lectie.Regula then GasesteMa.DescriereIpoteza(lectie.Regula) else nil,
		Ascunderi = lectie.Ascunderi,
		Runde = lectie.Runde,
		Antrenament = lectie.Antrenament,
		Test = lectie.Test,
		IpotezaRobot = if lectie.ExempleRobot
			then GasesteMa.DescriereIpoteza(GasesteMa.Ipoteza(lectie.ExempleRobot)) else nil,
		Invata = lectie.Invata,
		-- panoul „Robotul crede” la început: „?” peste tot, sau ce știe robotul antrenat de altcineva
		Creier = lectie.Creier,
		SteaguriNu = lectie.SteaguriNu, -- „Arbore”: câte steaguri „aici nu m-aș ascunde” pune copilul
		Casute = if lectie.ExempleRobot
			then GasesteMa.Casute(GasesteMa.Ipoteza(lectie.ExempleRobot), nil)
			else GasesteMa.Casute(nil, lectie.Regula),
		Sfat = if lectie.Regula then GasesteMa.Sfat(lectie) else nil,
		-- „Prinde-mă dacă poți”: borcanele de la început și după câte runde vine Thompson
		Borcane = if lectie.Mod == "Prinde" then borcane(borcaneInitiale(lectie)) else nil,
		RundeSigur = lectie.RundeSigur,
	}
end

-- Locul lângă care stă copilul (validat pe server după poziția personajului)
local function locAles(sesiune, index)
	local locuri = Workspace.Statii[NUME].Locuri
	local piesa = type(index) == "number" and locuri:FindFirstChild("Loc" .. index)
	local personaj = sesiune.Jucator and sesiune.Jucator.Character
	local radacina = personaj and personaj:FindFirstChild("HumanoidRootPart")
	if not (piesa and radacina) then
		return false
	end
	local d = radacina.Position - piesa.Position
	return Vector3.new(d.X, 0, d.Z).Magnitude <= RAZA_ASCUNDERE
end

-- De ce a greșit robotul, spus prin ce a văzut în antrenament
local function explicatieInvata(lectie, exemple, ipoteza, greseli, stil)
	local regula, textRegula = lectie.Regula, GasesteMa.DescriereIpoteza(lectie.Regula)
	local invatat = GasesteMa.DescriereIpoteza(ipoteza)
	if greseli == 0 then
		return if stil == "Detaliat"
			then ("Zero greșeli! Ascunzătorile tale au avut în comun doar regula ta (%s) și au fost diferite în rest, așa că robotul a înțeles ce contează și ce nu."):format(textRegula)
			else ("Te-a găsit fără nicio greșeală! A prins fix regula ta: te ascunzi lângă %s."):format(textRegula)
	end
	local inceput = if greseli == 1 then "A căutat o dată pe lângă!" else ("A căutat de %d ori pe lângă!"):format(greseli)
	-- Prea general: în antrenament te-ai ascuns și unde nu respecta regula
	for _, e in exemple do
		if not respecta(regula, e) then
			for t, valoare in regula do
				if e[t] ~= valoare then
					return ("%s La antrenament te-ai ascuns și lângă %s, așa că robotul a zis că %s nu contează.")
						:format(inceput, GasesteMa.Descriere(e), NUME_TRASATURI[t])
				end
			end
		end
	end
	-- Prea specific: ascunzătorile au mai avut ceva în comun, din întâmplare
	local laFel = {}
	for _, t in TRASATURI do
		if ipoteza[t] and not regula[t] then
			table.insert(laFel, ACEEASI[t])
		end
	end
	if #laFel > 0 then
		return ("%s A crezut că te ascunzi doar lângă %s, fiindcă la antrenament toate ascunzătorile tale au avut și %s. Data viitoare alege-le diferite în rest!")
			:format(inceput, invatat, table.concat(laFel, " și "))
	end
	return ("%s A învățat „%s”."):format(inceput, invatat)
end

-- Explicația pentru creierul Bayes: ce regulă i s-a părut cea mai probabilă și de ce
local function explicatieBayes(lectie, sesiune, greseli)
	local top = BayesConcept.Top(sesiune.Posterior, 1)[1]
	local regula = if top then GasesteMa.DescriereIpoteza(top.Regula) else "orice loc"
	local procent = if top then math.floor(top.P * 100 + 0.5) else 0
	if greseli == 0 then
		return ("Zero greșeli! Ascunderile tale au fost variate, așa că regula cea mai probabilă a fost „%s” (%d%%). Bayes cântărește toate regulile și caută întâi unde e cel mai cald.")
			:format(regula, procent)
	end
	return ("A căutat de %d ori pe lângă. Regula cea mai probabilă i s-a părut „%s” (%d%%): ascunderile tale semănau prea mult, iar o regulă strâmtă care se potrivește de fiecare dată e o coincidență prea mare ca s-o ignore.")
		:format(greseli, regula, procent)
end

-- Arborele cu exemple negative (fișa ALG-BRAIN-TREE): ascunderile copilului sunt „da”,
-- steagurile lui sunt „nu”. Trăsăturile locurilor sunt tip, culoare și mărime.
local function trasaturiLoc(loc)
	return { Tip = loc.Tip, Culoare = loc.Culoare, Marime = loc.Marime }
end

local function arboreDin(sesiune)
	local exemple = {}
	for _, loc in sesiune.Exemple do
		table.insert(exemple, { Trasaturi = trasaturiLoc(loc), Da = true })
	end
	for _, loc in sesiune.SteaguriNu do
		table.insert(exemple, { Trasaturi = trasaturiLoc(loc), Da = false })
	end
	return Arbore.Construieste(exemple, nil, Arbore.IntrebariLocuri)
end

-- Ordinea de căutare cu arborele: întâi locurile la care arborele zice „da”, apoi cele la
-- care nu știe, apoi restul; în fiecare grup, în ordinea locurilor (Loc1, Loc2...)
local function ordineArbore(arbore, locuri)
	local clasa = {}
	for i, loc in locuri do
		clasa[i] = (Arbore.Clasifica(arbore, trasaturiLoc(loc)))
	end
	local ordine = {}
	for _, grup in { "Da", "NuStiu", "Nu" } do
		for i in locuri do
			if clasa[i] == grup then
				table.insert(ordine, i)
			end
		end
	end
	return ordine, clasa
end

local function descrieri(lista)
	local d = {}
	for _, loc in lista do
		table.insert(d, GasesteMa.Descriere(loc))
	end
	return table.concat(d, " și ")
end

local function explicatieArbore(sesiune, greseli, stil)
	local intrebare = if sesiune.Arbore.Frunza then nil else sesiune.Arbore.Text
	local steaguri = descrieri(sesiune.SteaguriNu)
	if greseli == 0 then
		return if stil == "Detaliat"
			then ("Zero greșeli! Ai zis „nu” la %s. Arborele a ales întrebarea care desparte cel mai bine „da” de „nu”: „%s”. Steagurile tale au tăiat toate coincidențele.")
				:format(steaguri, intrebare or "?")
			else ("Zero greșeli! Ai zis „nu” la %s, așa că robotul a întrebat „%s” și a prins regula. Un „nu” bine ales spune mai mult decât trei „da” la fel!")
				:format(steaguri, intrebare or "?")
	end
	local inceput = if greseli == 1 then "A căutat o dată pe lângă!" else ("A căutat de %d ori pe lângă!"):format(greseli)
	if not intrebare then
		return ("%s Steagurile tale semănau prea mult cu ascunzătorile, așa că robotul n-a avut ce întrebare să pună. Pune steaguri pe locuri diferite de regula ta!")
			:format(inceput)
	end
	return ("%s Ai zis „nu” la %s, așa că robotul a crezut că important e „%s”. Pune steaguri pe locuri care seamănă cu ascunzătorile tale în tot, în afară de regula ta!")
		:format(inceput, steaguri, intrebare)
end

local function finalizeaza(sesiune, profil, puncte, text)
	local lectie = sesiune.Lectie
	local p = progres(profil)
	local n = lectie.Nivel
	p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
	local reusit = puncte >= 2
	if reusit and n == p.Deblocat and n < #Niveluri then
		p.Deblocat = n + 1
	end
	sesiune.Final = {
		Titlu = if puncte == 3 then "Antrenament perfect!" elseif puncte == 2 then "Aproape!" else "Ups!",
		Puncte = puncte,
		Corecte = if puncte == 3 then 1 else 0,
		Total = 1,
		Acuratete = if puncte == 3 then 1 elseif puncte == 2 then 0.75 else 0.25,
		Explicatie = text,
		NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil,
	}
	-- Cardul nivelului, cu ce a învățat robotul din ascunzătorile copilului
	local memorie = if lectie.Mod == "Prinde"
		then ("La „%s”, robotul cu Thompson a învățat din borcane unde te ascunzi, dar a mai încercat și alte locuri."):format(lectie.Titlu)
		elseif sesiune.Arbore and not sesiune.Arbore.Frunza
		then ("La „%s”, din ascunzătorile și steagurile tale „nu”, robotul și-a pus întrebarea „%s”."):format(
			lectie.Titlu, sesiune.Arbore.Text)
		elseif lectie.Mod == "Invata"
		then ("La „%s”, robotul a învățat din ascunzătorile tale că te ascunzi lângă %s."):format(
			lectie.Titlu, GasesteMa.DescriereIpoteza(sesiune.Ipoteza))
		else ("La „%s”, robotul a căutat întâi unde știa el, iar tu te-ai ascuns în altă parte."):format(lectie.Titlu)
	Etape.AcordaCard(sesiune, profil, sesiune.Final, reusit, memorie)
	sesiune.Terminata = true
	return sesiune.Final
end

GasesteMa.Actiuni = {
	-- Copilul a terminat Misiunea și etapa Învață
	Invatat = Etape.ActiuneInvatat(progres),

	-- Antrenament: copilul s-a ascuns lângă locul „index”
	Ascuns = function(sesiune, _profil, index)
		local lectie = sesiune.Lectie
		sesiune.Exemple = sesiune.Exemple or {}
		if lectie.Mod ~= "Invata" or #sesiune.Exemple >= lectie.Ascunderi then
			return nil
		end
		if not locAles(sesiune, index) or not lectie.Antrenament[index] then
			return { Invalid = true, Mesaj = "Nu te-am văzut lângă nimic! Hai încă o dată." }
		end
		local loc = lectie.Antrenament[index]
		local inainte = GasesteMa.Ipoteza(sesiune.Exemple)
		table.insert(sesiune.Exemple, loc)
		sesiune.IndexuriAscuns = sesiune.IndexuriAscuns or {}
		table.insert(sesiune.IndexuriAscuns, index)
		-- Find-S după fiecare ascundere (nu doar la final), ca panoul să se schimbe pe loc
		local acum = GasesteMa.Ipoteza(sesiune.Exemple)
		local gata = #sesiune.Exemple >= lectie.Ascunderi
		if gata then
			sesiune.Ipoteza = acum
		end
		-- Creierul Bayes (fișa ALG-BRAIN-BAYES): primele 3 reguli cu procentele lor și, după
		-- ultima ascundere, „căldura” fiecărui loc de test
		local bayes = nil
		if lectie.Creier == "Bayes" then
			local post = BayesConcept.Posterior(lectie.Antrenament, sesiune.Exemple)
			local top = {}
			for _, r in BayesConcept.Top(post, 3) do
				table.insert(top, { Text = GasesteMa.DescriereIpoteza(r.Regula), P = r.P })
			end
			bayes = { Top = top }
			if gata then
				sesiune.Posterior = post
				bayes.Caldura = BayesConcept.Caldura(post, lectie.Test)
			end
		end
		return {
			Bayes = bayes,
			Numar = #sesiune.Exemple,
			Loc = GasesteMa.Descriere(loc),
			Gata = gata,
			Ipoteza = GasesteMa.DescriereIpoteza(acum),
			Casute = GasesteMa.Casute(acum, lectie.Regula),
			Replica = GasesteMa.ReplicaAscundere(sesiune.Exemple, inainte, acum),
			-- după ultima ascundere: unde caută robotul întâi pe terenul de test (la arbore,
			-- abia după steagurile „nu”)
			Primele = if gata and lectie.Creier ~= "Arbore" then GasesteMa.Primele(acum, lectie.Test) else nil,
			Steaguri = if gata and lectie.Creier == "Arbore" then lectie.SteaguriNu else nil,
		}
	end,

	-- „Unde nu m-aș ascunde” (fișa ALG-BRAIN-TREE): după ascunderi, copilul stă lângă un loc
	-- unde NU s-ar ascunde. După ultimul steag, robotul își crește arborele din „da” și „nu”.
	MarcheazaNu = function(sesiune, _profil, index)
		local lectie = sesiune.Lectie
		if lectie.Creier ~= "Arbore" or not sesiune.Ipoteza or sesiune.Arbore then
			return nil
		end
		sesiune.SteaguriNu = sesiune.SteaguriNu or {}
		sesiune.IndexuriNu = sesiune.IndexuriNu or {}
		if not locAles(sesiune, index) or not lectie.Antrenament[index] then
			return { Invalid = true, Mesaj = "Nu te-am văzut lângă nimic! Hai încă o dată." }
		end
		if table.find(sesiune.IndexuriAscuns or {}, index) then
			return { Invalid = true, Mesaj = "Aici te-ai ascuns! Pune steagul lângă un loc unde NU te-ai ascunde." }
		end
		if table.find(sesiune.IndexuriNu, index) then
			return { Invalid = true, Mesaj = "Aici e deja un steag! Alege alt loc." }
		end
		local loc = lectie.Antrenament[index]
		table.insert(sesiune.SteaguriNu, loc)
		table.insert(sesiune.IndexuriNu, index)
		local raspuns = { Numar = #sesiune.SteaguriNu, Loc = GasesteMa.Descriere(loc) }
		if #sesiune.SteaguriNu >= lectie.SteaguriNu then
			sesiune.Arbore = arboreDin(sesiune)
			local ordine, clasa = ordineArbore(sesiune.Arbore, lectie.Test)
			local primele = {}
			for _, i in ordine do
				if clasa[i] == "Da" then
					table.insert(primele, i)
				end
			end
			raspuns.Gata = true
			raspuns.Arbore = Arbore.Pentru(sesiune.Arbore)
			raspuns.Primele = primele
			raspuns.Replica = if sesiune.Arbore.Frunza
				then "Hmm, „da” și „nu” arată la fel. Nu găsesc nicio întrebare!"
				else ("Ai zis „nu” la %s. Deci mă întreb: „%s”"):format(descrieri(sesiune.SteaguriNu), sesiune.Arbore.Text)
		end
		return raspuns
	end,

	-- Test: copilul s-a ascuns lângă locul „index”; robotul caută
	Cauta = function(sesiune, profil, index)
		local lectie = sesiune.Lectie
		if lectie.Mod == "Invata" and not sesiune.Ipoteza then
			return nil
		end
		if lectie.Creier == "Arbore" and not sesiune.Arbore then
			return nil -- întâi steagurile „nu”
		end
		if lectie.Mod == "Prinde" and not sesiune.Verzi then
			sesiune.Verzi, sesiune.Rosii = borcaneInitiale(lectie)
			sesiune.Ipoteza = GasesteMa.Ipoteza(lectie.ExempleRobot)
			sesiune.Faze = { Sigur = { Runde = 0, Cautate = 0 }, Thompson = { Runde = 0, Cautate = 0 } }
		end
		if lectie.Mod == "Pacaleste" and not sesiune.Ipoteza then
			sesiune.Exemple = table.clone(lectie.ExempleRobot)
			sesiune.Ipoteza = GasesteMa.Ipoteza(sesiune.Exemple)
		end
		if not locAles(sesiune, index) or not lectie.Test[index] then
			return { Invalid = true, Mesaj = "Nu te-am văzut lângă nimic! Hai încă o dată." }
		end
		sesiune.Folosite = sesiune.Folosite or {}
		if sesiune.Folosite[index] and lectie.Mod ~= "Prinde" then -- la „Prinde” locurile se pot refolosi
			return { Invalid = true, Mesaj = "Aici ai mai fost! Alege alt loc." }
		end
		local loc = lectie.Test[index]
		if lectie.Mod == "Invata" and not respecta(lectie.Regula, loc) then
			return { Invalid = true, Mesaj = ("Hei, asta nu-i regula ta! Ascunde-te lângă %s."):format(GasesteMa.DescriereIpoteza(lectie.Regula)) }
		end

		sesiune.Folosite[index] = true
		local ordine, vise, creier, explorare = nil, nil, nil, false
		if lectie.Mod == "Prinde" then
			-- „doar sigur”: ordinea borcanelor; Thompson: ordinea viselor (la egalitate, Loc1, Loc2...)
			creier = if (sesiune.Runda or 0) < lectie.RundeSigur then "Sigur" else "Thompson"
			local cheie = {}
			if creier == "Thompson" then
				vise = {}
				for i in lectie.Test do
					vise[i] = vis(1 + sesiune.Verzi[i], 1 + sesiune.Rosii[i])
					cheie[i] = vise[i]
				end
			else
				for i in lectie.Test do
					cheie[i] = medie(sesiune.Verzi[i], sesiune.Rosii[i])
				end
			end
			ordine = {}
			for i in lectie.Test do
				table.insert(ordine, i)
			end
			table.sort(ordine, function(a, b)
				if cheie[a] ~= cheie[b] then
					return cheie[a] > cheie[b]
				end
				return a < b
			end)
			-- Thompson a „visat” primul un loc care nu era cel mai sigur: explorează
			if creier == "Thompson" then
				local maxim = 0
				for i in lectie.Test do
					maxim = math.max(maxim, medie(sesiune.Verzi[i], sesiune.Rosii[i]))
				end
				explorare = medie(sesiune.Verzi[ordine[1]], sesiune.Rosii[ordine[1]]) < maxim - 1e-9
			end
		elseif sesiune.Arbore then
			ordine = (ordineArbore(sesiune.Arbore, lectie.Test))
		elseif sesiune.Posterior then
			ordine = (BayesConcept.Ordine(sesiune.Posterior, lectie.Test))
		else
			ordine = GasesteMa.OrdineCautare(sesiune.Ipoteza, lectie.Test)
		end
		local cautate = {}
		local greseli = 0
		for _, i in ordine do
			table.insert(cautate, i)
			if i == index then
				break
			end
			if lectie.Mod == "Invata" and not respecta(lectie.Regula, lectie.Test[i]) then
				greseli += 1
			end
		end
		sesiune.Runda = (sesiune.Runda or 0) + 1
		sesiune.Greseli = (sesiune.Greseli or 0) + greseli
		sesiune.Pacaliri = (sesiune.Pacaliri or 0) + (if #cautate > #lectie.Test / 2 then 1 else 0)

		local raspuns = { Cautate = cautate, Greseli = greseli }
		if lectie.Mod == "Prinde" then
			-- borcanele: bilă roșie la fiecare loc căutat degeaba, verde unde te-a găsit
			for _, i in cautate do
				if i == index then
					sesiune.Verzi[i] += 1
				else
					sesiune.Rosii[i] += 1
				end
			end
			local faza = sesiune.Faze[creier]
			faza.Runde += 1
			faza.Cautate += #cautate
			if creier == "Sigur" and #cautate > #lectie.Test / 2 then
				sesiune.PacaliriSigur = (sesiune.PacaliriSigur or 0) + 1
			end
			raspuns.Creier = creier
			raspuns.Vise = vise
			raspuns.Borcane = borcane(sesiune.Verzi, sesiune.Rosii)
			raspuns.Explorare = explorare
			raspuns.CreierNou = if sesiune.Runda == lectie.RundeSigur then "Thompson" else nil
		elseif lectie.Mod == "Pacaleste" then
			-- Robotul învață și din locul în care te-a găsit
			local vechi = GasesteMa.DescriereIpoteza(sesiune.Ipoteza)
			table.insert(sesiune.Exemple, loc)
			sesiune.Ipoteza = GasesteMa.Ipoteza(sesiune.Exemple)
			raspuns.Ipoteza = GasesteMa.DescriereIpoteza(sesiune.Ipoteza)
			raspuns.IpotezaVeche = vechi
			raspuns.Casute = GasesteMa.Casute(sesiune.Ipoteza, nil)
		end

		if sesiune.Runda >= lectie.Runde then
			local puncte, text
			if lectie.Mod == "Prinde" then
				local s, t = sesiune.Faze.Sigur, sesiune.Faze.Thompson
				local pacaliri = sesiune.PacaliriSigur or 0
				puncte = if pacaliri >= 2 then 3 elseif pacaliri >= 1 then 2 else 1
				local medieS = s.Cautate / math.max(s.Runde, 1)
				local medieT = t.Cautate / math.max(t.Runde, 1)
				local ms = ("%.1f"):format(medieS):gsub("%.", ",")
				local mt = ("%.1f"):format(medieT):gsub("%.", ",")
				-- concluzia după ce s-a întâmplat de fapt în jocul copilului
				local concluzie
				if pacaliri == 0 then
					concluzie = "Ca să-l păcălești pe robotul previzibil, ascunde-te unde e cel mai puțin sigur (borcanul cu bilele cele mai roșii)!"
				elseif medieS > medieT then
					concluzie = "Robotul previzibil e ușor de păcălit. Thompson mai încearcă și locuri nesigure, așa că e greu de păcălit, dar tot învață din ce a mers."
				else
					concluzie = "Pe Thompson l-ai păcălit și tu uneori: visele sunt la întâmplare. Dar pe robotul „doar sigur” îl păcălești de fiecare dată, dacă te ascunzi unde e cel mai puțin sigur."
				end
				text = ("Cu creierul „doar sigur”, robotul a verificat în medie %s locuri până te-a găsit; cu Thompson, %s. %s")
					:format(ms, mt, concluzie)
			elseif lectie.Mod == "Invata" then
				puncte = if sesiune.Greseli == 0 then 3 elseif sesiune.Greseli <= 2 then 2 else 1
				text = if sesiune.Arbore then explicatieArbore(sesiune, sesiune.Greseli, profil.Stil)
					elseif sesiune.Posterior then explicatieBayes(lectie, sesiune, sesiune.Greseli)
					else explicatieInvata(lectie, sesiune.Exemple, sesiune.Ipoteza, sesiune.Greseli, profil.Stil)
			else
				puncte = if sesiune.Pacaliri >= lectie.Runde then 3 elseif sesiune.Pacaliri >= 1 then 2 else 1
				local initiala = GasesteMa.DescriereIpoteza(GasesteMa.Ipoteza(lectie.ExempleRobot))
				text = if puncte == 3
					then ("L-ai păcălit! Robotul știa doar de %s, așa că a căutat întâi acolo. Un AI e slab fix unde datele lui au goluri."):format(initiala)
					else ("Te-a prins! Robotul știa doar de %s și a căutat întâi acolo. Ca să-l păcălești, ascunde-te lângă ceva ce n-a văzut niciodată."):format(initiala)
			end
			raspuns.Final = finalizeaza(sesiune, profil, puncte, text)
		end
		return raspuns
	end,
}

return GasesteMa
