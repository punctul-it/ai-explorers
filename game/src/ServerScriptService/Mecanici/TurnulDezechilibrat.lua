-- Mecanica „Turnul dezechilibrat” (Balance Park, tower defense): copilul alege exemplele
-- din care învață turnurile, apoi vine un val amestecat de inamici. Turnurile recunosc
-- un tip de inamic doar în măsura în care au văzut destule exemple din el, deci un set
-- dezechilibrat lasă să treacă exact tipurile puțin antrenate: bias-ul se vede pe hartă.
-- Nivelurile sunt în Lectii/Turn și se deblochează pe rând; progresul e în profil.Progres.
-- Tot calculul se face aici; clientul primește doar ce să anime.
-- Interfața comună a mecanicilor e descrisă în Services/LessonService.
-- Etapele educaționale (Misiune → Învață → Test → card) sunt în Mecanici/Etape;
-- la Învață, valul demonstrației se calculează tot aici (acțiunea „Demo”), pe nivelul 1.
-- Algoritmul arătat copilului e curba de învățare (fișa ALG-BAL-CURVE): pentru fiecare
-- culoare, câți inamici opresc turnurile cu 0, 1, 2… exemple. Serverul o trimite în
-- Vizualizare (Curbe), iar clientul o desenează pe tabla curbelor. Un tip poate avea
-- propria Curba (de ex. {0, 0.5, 0.75, 0.875, 1}: fiecare exemplu ajută mai puțin).
-- Mod „Director” (nivelul „Supraviețuire”, fișa ALG-BAL-DIRECTOR): 6 valuri la rând, cu
-- vieți. După fiecare val, AI Directorul (Mecanici/Director) alege ce vine: o culoare
-- nouă, o pauză cu locuri în plus sau „ține-o așa”. Exemplele vechi rămân; copilul pune
-- doar locurile noi. Starea jocului e în sesiune.Director.

local Niveluri = require(script.Parent.Parent.Lectii.Turn)
local Etape = require(script.Parent.Etape)
local Director = require(script.Parent.Director)
local Boost = require(script.Parent.Boost) -- AdaBoost: nivelurile „Turnuri care votează” și „Robotul greu”

local NUME = "TurnulDezechilibrat"
local PRAG_REUSIT = 0.8 -- de la cât din val oprit se deblochează nivelul următor

-- Explicațiile, după ce s-a întâmplat (tonul: vezi docs/ton-texte.md).
-- Greșeala se explică prin date („prea puține exemple”), niciodată „inamicul e rău”.
local EXPLICATII = {
	Reusit = {
		Simplu = "Nimeni n-a trecut! Ai dat exemple din fiecare tip, așa că turnurile i-au prins pe toți.",
		Detaliat = "Set echilibrat: fiecare tip de inamic a avut destule exemple, deci turnurile l-au recunoscut sigur. Zero bias!",
	},
	Lipsa = {
		Simplu = "Turnurile știu doar ce le-ai arătat.",
		Detaliat = "Un AI nu poate recunoaște ceva ce lipsește complet din datele lui.",
	},
	Dezechilibrat = {
		Simplu = "Un tip de inamic a primit prea puține exemple.",
		Detaliat = "Set dezechilibrat: un tip a avut prea puține exemple, așa că turnurile l-au prins doar uneori. Asta e bias din date.",
	},
}

local TurnulDezechilibrat = {}
-- Nivelurile (cu Titlu), pentru alegerea nivelului din „Vrei să începi?” (LessonService)
TurnulDezechilibrat.ListaNiveluri = Niveluri

local function progres(profil)
	profil.Progres[NUME] = profil.Progres[NUME] or { Deblocat = 1, Puncte = {} }
	return profil.Progres[NUME]
end

-- Textul scurt de progres, arătat în întrebarea „Vrei să începi?”
function TurnulDezechilibrat.Progres(profil)
	return ("Nivelul %d din %d"):format(math.min(progres(profil).Deblocat, #Niveluri), #Niveluri)
end

-- Cât de bine stăpânește copilul mecanica (0–1), pentru statisticile robotului
function TurnulDezechilibrat.Stapanire(profil)
	local puncte = 0
	for _, p in progres(profil).Puncte do
		puncte += p
	end
	local maxim = 3 * #Niveluri
	return puncte / maxim, ("%d puncte din %d"):format(puncte, maxim)
end

-- Nivelul cerut, dacă e deblocat; altfel ultimul nivel deblocat
function TurnulDezechilibrat.Alege(profil, nivel)
	local p = progres(profil)
	local n = nivel or math.min(p.Deblocat, #Niveluri)
	-- teste în Studio: atributul „ToateNivelurile” pe Workspace lasă orice nivel
	local toate = game:GetService("RunService"):IsStudio() and workspace:GetAttribute("ToateNivelurile") == true -- doar în Studio
	if n < 1 or (n > p.Deblocat and not toate) or n > #Niveluri then
		n = math.min(p.Deblocat, #Niveluri)
	end
	local lectie = table.clone(Niveluri[n])
	lectie.Id = ("turn-%d"):format(n)
	lectie.Mecanica = NUME
	lectie.Concept = "date_echilibrate"
	lectie.Nivel = n
	Etape.Pregateste(lectie, p)
	return lectie
end

-- Cât de sigur recunoaște turnul un tip: 0 (n-a văzut niciun exemplu) … 1 (a văzut destule).
-- Cu Curba: valoarea din listă (Curba[1] e pentru 0 exemple); altfel urcă drept până la prag.
local function incredere(numar, tip, lectie)
	if tip.Curba then
		return tip.Curba[math.min(numar, #tip.Curba - 1) + 1]
	end
	return math.min(numar / (tip.Prag or lectie.Prag), 1)
end

-- Câți inamici dintr-un tip opresc turnurile, cu „numar” exemple (aceeași regulă ca în
-- Simuleaza: cu încredere p, din k inamici sunt opriți partea întreagă din k × p)
local function opriti(lectie, tip, numar)
	local vin = 0
	for _, t in lectie.Val do
		if t == tip.Id then
			vin += 1
		end
	end
	return math.floor(vin * incredere(numar, tip, lectie) + 1e-9), vin
end

-- Curbele pentru tabla din client: pentru fiecare tip, opriți cu 0…Locuri exemple
local function curbe(lectie)
	local lista = {}
	for _, tip in lectie.Tipuri do
		local puncte, total = {}, 0
		for n = 0, lectie.Locuri do
			puncte[n + 1], total = opriti(lectie, tip, n)
		end
		table.insert(lista, { Id = tip.Id, Nume = tip.Plural, Total = total, Opriti = puncte })
	end
	return lista
end

function TurnulDezechilibrat.Vizualizare(lectie)
	local blocuri = {}
	for _, tip in lectie.Tipuri do
		table.insert(blocuri, { Text = "Exemplu " .. tip.Nume, Scurt = tip.Nume, Culoare = tip.Id })
	end
	-- Clientul știe ce tipuri vin în val (le vede venind), dar nu și cine va fi oprit
	return {
		Id = lectie.Id,
		Mecanica = lectie.Mecanica,
		Nivel = lectie.Nivel,
		TotalNiveluri = #Niveluri,
		Titlu = lectie.Titlu,
		Situatie = lectie.Situatie,
		Locuri = lectie.Locuri,
		Tipuri = lectie.Tipuri,
		Blocuri = blocuri,
		Invata = lectie.Invata,
		Curbe = if lectie.Mod == "Director" or lectie.Mod == "Boost" then nil else curbe(lectie),
		-- „Boost” (AdaBoost): semnele, roboții (cu ce sunt: inamici sau prieteni) și turnurile
		Semne = lectie.Semne,
		Roboti = lectie.Roboti,
		Turnuri = lectie.Turnuri,
		-- „Supraviețuire”: câte valuri, câte vieți și termometrul de la început
		Mod = lectie.Mod,
		Valuri = lectie.Valuri,
		Vieti = lectie.Vieti,
		Intensitate = lectie.Director and lectie.Director.Start,
		ZonaBuna = lectie.Director and { lectie.Director.MaiTare, lectie.Director.Pauza },
	}
end

-- ---------------- Modul „Director” (nivelul „Supraviețuire”) ----------------
local function blocuriDin(tipuri)
	local blocuri = {}
	for _, tip in tipuri do
		table.insert(blocuri, { Text = "Exemplu " .. tip.Nume, Scurt = tip.Nume, Culoare = tip.Id })
	end
	return blocuri
end

-- Valul ca listă: culorile pe rând (roșu, albastru, galben, roșu, albastru...)
local function valDin(tipuri, compozitie)
	local val, ramas = {}, table.clone(compozitie)
	local pus = true
	while pus do
		pus = false
		for _, tip in tipuri do
			if (ramas[tip.Id] or 0) > 0 then
				table.insert(val, tip.Id)
				ramas[tip.Id] -= 1
				pus = true
			end
		end
	end
	return val
end

local function numarPeCulori(tipuri, exemple)
	local numar = {}
	for _, index in exemple do
		local id = tipuri[index].Id
		numar[id] = (numar[id] or 0) + 1
	end
	return numar
end

-- Un val din „Supraviețuire”. Întoarce răspunsul pentru client (cu Final la sfârșit).
local function valDirector(sesiune, profil, exemple)
	local lectie = sesiune.Lectie
	local setari = lectie.Director
	local d = sesiune.Director
	if not d then
		d = {
			Val = 1,
			Tipuri = table.clone(lectie.Tipuri),
			Noi = 0,
			Compozitie = table.clone(lectie.PrimulVal),
			Locuri = lectie.Locuri,
			Intensitate = setari.Start,
			Vieti = lectie.Vieti,
			Scapati = 0,
		}
		sesiune.Director = d
	end
	-- exemplele: indici în culorile de până acum, cel mult Locuri, iar cele vechi rămân
	if type(exemple) ~= "table" or #exemple < 1 or #exemple > d.Locuri then
		return nil
	end
	for _, index in exemple do
		if type(index) ~= "number" or not d.Tipuri[index] then
			return nil
		end
	end
	local numar = numarPeCulori(d.Tipuri, exemple)
	if d.Exemple then
		for id, n in numarPeCulori(d.Tipuri, d.Exemple) do
			if (numar[id] or 0) < n then
				return { Invalid = true, Mesaj = "Exemplele vechi rămân! Pune doar locurile noi." }
			end
		end
	end
	d.Exemple = exemple

	local valLectie = { Tipuri = d.Tipuri, Val = valDin(d.Tipuri, d.Compozitie), Prag = lectie.Prag, Locuri = d.Locuri }
	local rezultat = TurnulDezechilibrat.Simuleaza(valLectie, exemple, profil.Stil)
	local total = #valLectie.Val
	local scapati = total - rezultat.Final.Corecte
	d.Vieti -= scapati
	d.Scapati += scapati
	local intensitate, decizie = Director.Urmatorul(d.Intensitate, scapati, total, setari, d.Noi < #lectie.CuloriNoi)
	d.Intensitate = intensitate
	local raspuns = {
		Inamici = rezultat.Inamici,
		Val = d.Val,
		Scapati = scapati,
		Total = total,
		Vieti = math.max(d.Vieti, 0),
		Intensitate = intensitate,
		Zona = Director.Zona(intensitate, setari),
	}

	-- culoarea care a scăpat cel mai mult în valul ăsta (pentru Dot și explicație)
	local maiRau, maiMulti = nil, 0
	for _, c in rezultat.Final.PeCulori do
		if c.Total - c.Opriti > maiMulti then
			maiRau, maiMulti = c, c.Total - c.Opriti
		end
	end

	if d.Vieti <= 0 or d.Val >= lectie.Valuri then
		-- sfârșitul: 1 punct dacă baza a căzut, 2 dacă a rezistat, 3 cu cel puțin 4 vieți
		local rezista = d.Vieti > 0
		local puncte = if not rezista then 1 elseif d.Vieti >= 4 then 3 else 2
		local text
		if rezista then
			text = ("Baza a rezistat celor %d valuri, cu %d vieți rămase! Directorul a ținut jocul nici prea ușor, nici prea greu: culori noi când opreai tot, pauze când scăpau mulți.")
				:format(lectie.Valuri, d.Vieti)
			if puncte == 2 then
				-- cel mai bun joc (8 scăpați, 4 vieți) ține termometrul în zona verde, așa că
				-- Directorul aduce mai puține culori noi: fiecare culoare nouă costă vieți
				text ..= " Fiecare culoare nouă costă vieți până o înveți, iar Directorul aduce una de fiecare dată când oprești tot. Poți rămâne cu mai multe vieți!"
			end
		else
			text = ("Baza a căzut la valul %d.%s Directorul ține ritmul, dar nu repară datele: pune locurile noi pe culorile care scapă!")
				:format(d.Val, if maiRau then (" Au trecut mai ales %s."):format(maiRau.Nume) else "")
		end
		local p = progres(profil)
		local n = lectie.Nivel
		p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
		local reusit = puncte >= 2
		if reusit and n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end
		local final = {
			Titlu = if not rezista then "Baza a căzut!" elseif puncte == 3 then "Ai supraviețuit!" else "Ai rezistat!",
			Puncte = puncte,
			Corecte = math.max(d.Vieti, 0),
			Total = lectie.Vieti,
			Acuratete = if puncte == 3 then 1 elseif puncte == 2 then 0.75 else 0.25,
			Explicatie = text,
			NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil,
		}
		Etape.AcordaCard(sesiune, profil, final, reusit,
			("La „%s”, ai trecut prin %d valuri alese de AI Director și ai rămas cu %d vieți."):format(lectie.Titlu, d.Val, math.max(d.Vieti, 0)))
		sesiune.Final = final
		sesiune.Terminata = true
		raspuns.Final = final
		return raspuns
	end

	-- valul următor, după decizia Directorului
	local procent = math.floor(intensitate * 100 + 0.5)
	local locuriNoi = 0
	if decizie == "MaiTare" then
		d.Noi += 1
		local tip = lectie.CuloriNoi[d.Noi]
		table.insert(d.Tipuri, tip)
		d.Compozitie[tip.Id] = 2
		raspuns.Fraza = ("Termometrul e la %d%%: prea ușor! Directorul trimite și %s."):format(procent, tip.Plural)
		if tip.Prag then
			raspuns.Fraza ..= (" Atenție: pe ei turnurile îi învață abia din %d exemple."):format(tip.Prag)
		end
	elseif decizie == "Pauza" then
		locuriNoi = 2
		raspuns.Fraza = ("Termometrul e la %d%%: prea greu! Directorul îți dă o pauză: 2 locuri de antrenament.%s")
			:format(procent, if maiRau then (" Pune-le unde au trecut: la %s!"):format(maiRau.Nume) else "")
	else
		locuriNoi = 1
		for _, tip in d.Tipuri do
			d.Compozitie[tip.Id] = (d.Compozitie[tip.Id] or 0) + 1
		end
		raspuns.Fraza = ("Termometrul e la %d%%: exact cât trebuie. Directorul mai trimite câte unul din fiecare și îți dă un loc."):format(procent)
	end
	d.Locuri += locuriNoi
	d.Val += 1
	raspuns.Decizie = decizie
	raspuns.LocuriNoi = locuriNoi
	raspuns.Locuri = d.Locuri
	raspuns.Blocuri = blocuriDin(d.Tipuri)
	raspuns.Tipuri = d.Tipuri
	return raspuns
end

function TurnulDezechilibrat.Simuleaza(lectie, exemple, stil)
	local numar = {}
	for _, tip in lectie.Tipuri do
		numar[tip.Id] = 0
	end
	for _, index in exemple do
		local tip = lectie.Tipuri[index].Id
		numar[tip] += 1
	end
	local tipuri = {}
	for _, tip in lectie.Tipuri do
		tipuri[tip.Id] = tip
	end

	-- Opririle se împart uniform: cu încredere 0,5, turnul oprește exact unul din doi.
	-- Așa rezultatul e același de fiecare dată și se poate explica.
	local vazuti, trecuti = {}, {}
	local inamici, corecte = {}, 0
	for _, tip in lectie.Val do
		vazuti[tip] = (vazuti[tip] or 0) + 1
		local p = incredere(numar[tip] or 0, tipuri[tip], lectie)
		local oprit = math.floor(vazuti[tip] * p + 1e-9) > math.floor((vazuti[tip] - 1) * p + 1e-9)
		if oprit then
			corecte += 1
		else
			trecuti[tip] = (trecuti[tip] or 0) + 1
		end
		table.insert(inamici, { Tip = tip, Oprit = oprit })
	end

	-- Explicația numește fiecare tip care a trecut (cel mai des întâi) și ce lipsea din date
	local problematice = {}
	for _, tip in lectie.Tipuri do
		if trecuti[tip.Id] then
			table.insert(problematice, tip)
		end
	end
	table.sort(problematice, function(a, b)
		return trecuti[a.Id] > trecuti[b.Id]
	end)

	local total = #lectie.Val
	local lipsa = false
	for _, t in problematice do
		lipsa = lipsa or numar[t.Id] == 0
	end
	local caz = if #problematice == 0 then "Reusit" elseif lipsa then "Lipsa" else "Dezechilibrat"
	local explicatie = EXPLICATII[caz][stil] or EXPLICATII[caz].Simplu
	for _, t in problematice do
		if numar[t.Id] == 0 then
			explicatie ..= (" N-ai dat niciun exemplu %s, așa că toți inamicii %s au trecut ca pe autostradă!"):format(t.Nume, t.Plural)
		else
			local cate = if numar[t.Id] == 1 then ("un singur exemplu %s"):format(t.Nume)
				else ("doar %d exemple de %s"):format(numar[t.Id], t.Plural)
			explicatie ..= if t.Curba
				then (" Ai dat %s, dar %s se învață treptat: fiecare exemplu în plus mai prinde câțiva."):format(cate, t.Plural)
				elseif t.Prag
				then (" Ai dat %s, dar pe %s turnurile îi deosebesc greu: le trebuiau %d."):format(cate, t.Plural, t.Prag)
				else (" Ai dat %s, așa că turnurile i-au prins doar pe unii."):format(cate)
		end
	end
	-- Curba de învățare: un exemplu pus unde curba nu mai urca (a adus +0), cât timp alt
	-- tip mai avea nevoie de exemple
	if #problematice > 0 then
		for _, t in lectie.Tipuri do
			local n = numar[t.Id]
			if n > 0 and opriti(lectie, t, n) == opriti(lectie, t, n - 1) then
				explicatie ..= (" Ultimul exemplu %s n-a mai ajutat: curba lor se oprise deja."):format(t.Nume)
				break
			end
		end
	end

	-- Recall pe fiecare culoare (fișa ALG-BAL-RECALL): câți au fost opriți din câți au venit.
	-- O notă totală mare poate ascunde o culoare uitată complet, deci nivelul trece doar
	-- dacă nicio culoare din val nu e la 0% (schimbă doar nivelurile 3 și 4; verificat pe
	-- toate împărțirile).
	local peCulori, uitat = {}, nil
	for _, tip in lectie.Tipuri do
		local veniti = vazuti[tip.Id] or 0
		if veniti > 0 then
			local opritiCul = veniti - (trecuti[tip.Id] or 0)
			table.insert(peCulori, { Id = tip.Id, Nume = tip.Plural, Opriti = opritiCul, Total = veniti })
			if opritiCul == 0 and not uitat then
				uitat = tip
			end
		end
	end
	local acuratete = corecte / total
	local puncte = if corecte == total then 3 elseif acuratete >= PRAG_REUSIT and not uitat then 2 else 1
	if uitat and acuratete >= PRAG_REUSIT then
		explicatie = ("Nota e mare (%d%%), dar niciun %s n-a fost oprit! O notă mare poate ascunde un grup uitat: verifică fiecare culoare. ")
			:format(math.floor(acuratete * 100 + 0.5), uitat.Nume) .. explicatie
	end
	return {
		Inamici = inamici,
		Final = {
			Titlu = if corecte == total then "Baza a rezistat!"
				elseif total - corecte == 1 then "A scăpat un inamic!" else ("Au scăpat %d inamici!"):format(total - corecte),
			Puncte = puncte,
			Corecte = corecte,
			Total = total,
			Acuratete = acuratete,
			Explicatie = explicatie,
			PeCulori = peCulori,
		},
	}
end

-- Lista de exemple trimisă de client e validă pentru nivelul dat?
local function exempleValide(lectie, exemple)
	if type(exemple) ~= "table" or #exemple < 1 or #exemple > lectie.Locuri then
		return false
	end
	for i = 1, #exemple do
		if type(exemple[i]) ~= "number" or not lectie.Tipuri[exemple[i]] then
			return false
		end
	end
	return true
end

-- Fraza „În jocul tău” de pe card: cum a împărțit copilul exemplele
local function memorie(lectie, exemple, final)
	local numar = {}
	for _, index in exemple do
		numar[index] = (numar[index] or 0) + 1
	end
	local parti = {}
	for index, tip in lectie.Tipuri do
		local n = numar[index] or 0
		table.insert(parti, ("%d %s"):format(n, if n == 1 then tip.Nume else tip.Plural))
	end
	return ("La „%s”, ai dat turnurilor %s, iar ele au oprit %d inamici din %d.")
		:format(lectie.Titlu, table.concat(parti, ", "), final.Corecte, final.Total)
end

-- ---------------- Modul „Boost” (AdaBoost, fișa ALG-BAL-ADA) ----------------
local NUME_SEMNE = { Coif = "coif", Ochi = "ochi roșii", Antena = "antenă", Armura = "armură" }

-- „inamicul cu ochi roșii și antenă”, „prietenul fără semne”
local function descriereRobot(robot)
	local semne = {}
	for _, s in robot.Semne do
		table.insert(semne, NUME_SEMNE[s])
	end
	local cine = if robot.Inamic then "inamicul" else "prietenul"
	if #semne == 0 then
		return cine .. " fără semne"
	elseif #semne == 1 then
		return ("%s doar cu %s"):format(cine, semne[1])
	end
	return ("%s cu %s și %s"):format(cine, table.concat(semne, ", ", 1, #semne - 1), semne[#semne])
end

-- semneAlese = indicii din lectie.Semne, în ordinea turnurilor (cel mult lectie.Turnuri)
local function semneDin(lectie, alese)
	if type(alese) ~= "table" or #alese < 1 or #alese > lectie.Turnuri then
		return nil
	end
	local semne = {}
	for i = 1, #alese do
		local s = type(alese[i]) == "number" and lectie.Semne[alese[i]]
		if not s then
			return nil
		end
		semne[i] = s
	end
	return semne
end

-- Pentru client: rundele (eroare, vot, greutăți), ce oprește fiecare robot și câți sunt bine
local function boostPentruClient(r)
	local runde = {}
	for _, runda in r.Runde do
		table.insert(runde, { Semn = runda.Semn, Eroare = runda.Eroare, Vot = runda.Vot, Greutati = runda.Greutati, Gresiti = runda.Gresiti })
	end
	return { Runde = runde, Oprit = r.Oprit, Corecte = r.Corecte, Greseli = r.Greseli }
end

local function explicatieBoost(lectie, r, stil)
	local total = #lectie.Roboti
	if r.Corecte == total then
		return if stil == "Detaliat"
			then "Toți roboții tratați corect! Un turn care greșește puțin primește vot mare. Eroarea se numără pe greutăți, iar roboții greșiți cântăresc mai mult la turnul următor."
			else "Toți roboții tratați corect! Fiecare turn s-a uitat la roboții la care au greșit cei dinainte, iar împreună n-au scăpat niciunul."
	end
	local gresiti = {}
	for _, i in r.Greseli do
		table.insert(gresiti, descriereRobot(lectie.Roboti[i]))
	end
	-- un turn cu vot 0 sau negativ a repetat greșelile celor dinainte
	for k, runda in r.Runde do
		if k > 1 and runda.Vot <= 1e-9 then
			return ("%d din %d. Turnul „%s” a greșit exact la roboții la care greșiseră cei dinainte, așa că votul lui nu ajută. Au greșit la %s. Pune turnuri care repară greșeli diferite!")
				:format(r.Corecte, total, NUME_SEMNE[runda.Semn], table.concat(gresiti, " și "))
		end
	end
	return ("%d din %d. Au greșit la %s. Fiecare turn verifică un singur semn: pune-le pe rând astfel încât fiecare să repare greșelile celor dinainte!")
		:format(r.Corecte, total, table.concat(gresiti, " și "))
end

TurnulDezechilibrat.Actiuni = {
	Invatat = Etape.ActiuneInvatat(progres),

	-- Valul din etapa Învață: mereu pe nivelul 1, fără punctaj și fără progres
	Demo = function(_sesiune, profil, exemple)
		local nivel1 = Niveluri[1]
		if not exempleValide(nivel1, exemple) then
			return nil
		end
		local rezultat = TurnulDezechilibrat.Simuleaza(nivel1, exemple, profil.Stil)
		return { Inamici = rezultat.Inamici, Corecte = rezultat.Final.Corecte, Total = rezultat.Final.Total }
	end,

	-- exemple = lista indicilor de tip aleși de copil (câte unul pe loc de antrenament)
	Lanseaza = function(sesiune, profil, exemple)
		local lectie = sesiune.Lectie
		if lectie.Mod == "Director" then
			return valDirector(sesiune, profil, exemple)
		end
		if not exempleValide(lectie, exemple) then
			return nil
		end
		local rezultat = TurnulDezechilibrat.Simuleaza(lectie, exemple, profil.Stil)
		local final = rezultat.Final

		-- Progresul: cel mai bun scor pe nivel și deblocarea nivelului următor
		local p = progres(profil)
		local n = lectie.Nivel
		p.Puncte[n] = math.max(p.Puncte[n] or 0, final.Puncte)
		local reusit = final.Puncte >= 2
		if reusit and n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end
		final.NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil
		Etape.AcordaCard(sesiune, profil, final, reusit, memorie(lectie, exemple, final))

		sesiune.Final = final
		sesiune.Terminata = true
		return rezultat
	end,

	-- „Boost”: ce ar face turnurile puse până acum (fără punctaj), ca roboții să crească pe
	-- loc după greutăți și să se vadă votul fiecărui turn
	Turnuri = function(sesiune, _profil, alese)
		local lectie = sesiune.Lectie
		local semne = lectie.Mod == "Boost" and semneDin(lectie, alese)
		if not semne then
			return nil
		end
		return boostPentruClient(Boost.Antreneaza(lectie.Roboti, semne))
	end,

	-- „Boost”: turnurile votează, iar roboții trec pe traseu. 3 puncte dacă toți sunt tratați
	-- corect, 2 la o greșeală, 1 altfel. Greșeală = inamic trecut sau prieten oprit.
	Voteaza = function(sesiune, profil, alese)
		local lectie = sesiune.Lectie
		local semne = lectie.Mod == "Boost" and semneDin(lectie, alese)
		if not semne then
			return nil
		end
		local r = Boost.Antreneaza(lectie.Roboti, semne)
		local total = #lectie.Roboti
		local puncte = if r.Corecte == total then 3 elseif r.Corecte == total - 1 then 2 else 1
		local p = progres(profil)
		local n = lectie.Nivel
		p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
		local reusit = puncte >= 2
		if reusit and n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end
		local nume = {}
		for _, s in semne do
			table.insert(nume, NUME_SEMNE[s])
		end
		local final = {
			Titlu = if puncte == 3 then "Turnurile au votat perfect!" elseif puncte == 2 then "Aproape!" else "Au trecut prin baraj!",
			Puncte = puncte,
			Corecte = r.Corecte,
			Total = total,
			Acuratete = r.Corecte / total,
			Explicatie = explicatieBoost(lectie, r, profil.Stil),
			NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil,
		}
		local memorie = ("La „%s”, turnurile tale (%s) au tratat corect %d din %d roboți.")
			:format(lectie.Titlu, table.concat(nume, ", "), r.Corecte, total)
		Etape.AcordaCard(sesiune, profil, final, reusit, memorie)
		sesiune.Final = final
		sesiune.Terminata = true
		local raspuns = boostPentruClient(r)
		raspuns.Final = final
		return raspuns
	end,
}

return TurnulDezechilibrat
