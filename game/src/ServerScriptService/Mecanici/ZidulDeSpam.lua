-- Mecanica „Zidul de spam” (Shield Base): copilul pune filtre pe zid, apoi vin valuri
-- de mesaje. Zidul blochează un mesaj dacă are măcar un semn prins de un filtru.
-- Lecția: te uiți după semnele de păcăleală înainte să ai încredere, iar un filtru prea
-- larg („orice link”) te apără, dar îți blochează și mesajele bune.
-- Fiecare nivel are două valuri; între ele copilul își poate muta filtrele.
-- Algoritmul e un sistem expert (fișa ALG-SHIELD-RULES): fiecare filtru e o regulă
-- DACĂ–ATUNCI scrisă de oameni, iar zidul spune mereu ce regulă a prins mesajul. La
-- nivelul 5 vine o păcăleală pe care nicio regulă n-o știe; după valul 1 copilul primește
-- regula nouă (FiltreNoi), iar punctele se dau pe valul 2 (PunctePeUltimulVal).
-- La nivelul 6, filtrul „Seamănă” calculează distanța Levenshtein (fișa ALG-SHIELD-LEV)
-- de la site-ul din mesaj până la site-urile cunoscute și blochează gemenii falși.
-- La nivelul 7 („Zidul care învață”, Mod = "Invatare", fișa ALG-SHIELD-NB) zidul nu are
-- filtre: copilul marchează mesajele din Zid.Invatare („Mesaj”, „Marcheaza”), zidul învață
-- singur din ele cu filtrul Bayes (Mecanici/BayesCuvinte) și dă testul după 10, 20 și 40
-- de mesaje. La primul test copilul caută cuvântul care a păcălit zidul („Vinovat”).
-- Nivelurile, filtrele și mesajele sunt în Lectii/Zid. Interfața comună: Services/LessonService.
-- Etapele educaționale (Misiune → Învață → Test → card) sunt în Mecanici/Etape;
-- la Învață, mesajele demonstrației (Zid.Demo) trec tot pe aici (acțiunea „Demo”).

local Zid = require(script.Parent.Parent.Lectii.Zid)
local Etape = require(script.Parent.Etape)
local Levenshtein = require(script.Parent.Levenshtein)
local BayesCuvinte = require(script.Parent.BayesCuvinte)

local NUME = "ZidulDeSpam"
local Niveluri = Zid.Niveluri

-- Ce spune explicația când trece o păcăleală, după primul ei semn
local SFATURI = {
	CereDate = "Nimeni de încredere nu-ți cere parola!",
	PreaBun = "Premiile gratis din senin sunt aproape mereu păcăleli.",
	Graba = "Cine te grăbește sau te sperie vrea să nu mai stai să gândești.",
	LinkCiudat = "Un link cu nume ciudat te poate duce oriunde.",
	FaraSursa = "Un AI poate spune prostii foarte sigur pe el. Caută sursa!",
	Neverificat = "Un video de necrezut poate fi făcut cu AI. Verifică înainte să crezi.",
	Secret = "Cine îți cere să ascunzi ceva de părinți nu e de încredere.",
	Geaman = "Un site care seamănă aproape leit cu unul cunoscut poate fi un geamăn fals. Uită-te literă cu literă!",
}

local function pasi(n)
	return if n == 1 then "1 pas" else ("%d pași"):format(n)
end

local ZidulDeSpam = {}
-- Nivelurile (cu Titlu), pentru alegerea nivelului din „Vrei să începi?” (LessonService)
ZidulDeSpam.ListaNiveluri = Niveluri

local function progres(profil)
	profil.Progres[NUME] = profil.Progres[NUME] or { Deblocat = 1, Puncte = {} }
	return profil.Progres[NUME]
end

function ZidulDeSpam.Progres(profil)
	return ("Nivelul %d din %d"):format(math.min(progres(profil).Deblocat, #Niveluri), #Niveluri)
end

-- Cât de bine stăpânește copilul mecanica (0–1), pentru statisticile robotului
function ZidulDeSpam.Stapanire(profil)
	local puncte = 0
	for _, p in progres(profil).Puncte do
		puncte += p
	end
	local maxim = 3 * #Niveluri
	return puncte / maxim, ("%d puncte din %d"):format(puncte, maxim)
end

function ZidulDeSpam.Alege(profil, nivel)
	local p = progres(profil)
	local n = nivel or math.min(p.Deblocat, #Niveluri)
	-- teste în Studio: atributul „ToateNivelurile” pe Workspace lasă orice nivel
	local toate = game:GetService("RunService"):IsStudio() and workspace:GetAttribute("ToateNivelurile") == true -- doar în Studio
	if n < 1 or (n > p.Deblocat and not toate) or n > #Niveluri then
		n = math.min(p.Deblocat, #Niveluri)
	end
	local lectie = table.clone(Niveluri[n])
	lectie.Filtre = table.clone(lectie.Filtre) -- la nivelul 5 se adaugă regula nouă după valul 1
	lectie.Id = ("zid-%d"):format(n)
	lectie.Mecanica = NUME
	lectie.Concept = "verificarea_surselor"
	lectie.Nivel = n
	Etape.Pregateste(lectie, p)
	return lectie
end

-- Blocurile editorului: filtrele dintr-o listă de Id-uri
local function blocuri(filtre)
	local lista = {}
	for _, id in filtre do
		table.insert(lista, { Text = Zid.Filtre[id].Text, Id = id })
	end
	return lista
end

-- Pragul filtrului „Seamănă” dintre filtrele puse (nil dacă nu e pus)
local function pragSeamana(filtre)
	for _, id in filtre do
		if Zid.Filtre[id].Seamana then
			return Zid.Filtre[id].Seamana
		end
	end
	return nil
end

-- Clientul primește filtrele, nu și mesajele (le vede abia când vin)
function ZidulDeSpam.Vizualizare(lectie)
	local cuSeamana = false
	for _, id in lectie.Filtre do
		cuSeamana = cuSeamana or Zid.Filtre[id].Seamana ~= nil
	end
	return {
		SiteuriCunoscute = if cuSeamana then Zid.SiteuriCunoscute else nil,
		Id = lectie.Id,
		Mecanica = lectie.Mecanica,
		Nivel = lectie.Nivel,
		TotalNiveluri = #Niveluri,
		Titlu = lectie.Titlu,
		Situatie = lectie.Situatie,
		Blocuri = blocuri(lectie.Filtre),
		Sloturi = lectie.Sloturi,
		NumarValuri = #lectie.Valuri,
		Mod = lectie.Mod, -- „Invatare”: zidul care învață din mesajele marcate (nivelul 7)
		NumarMesaje = if lectie.Mod == "Invatare" then #Zid.Invatare.Lectie else nil,
		TestDupa = if lectie.Mod == "Invatare" then Zid.Invatare.TestDupa else nil,
		Invata = lectie.Invata,
		-- filtrele demonstrației din etapa Învață (clientul o poate juca la orice nivel)
		Demo = { Blocuri = blocuri(Zid.Demo.Filtre), Sloturi = Zid.Demo.Sloturi },
	}
end

-- Primul filtru (din cele puse) care prinde mesajul, sau nil dacă mesajul trece
function ZidulDeSpam.FiltruCarePrinde(filtre, mesaj)
	for _, id in filtre do
		local filtru = Zid.Filtre[id]
		if filtru.Seamana then
			-- geamăn fals: la 1..prag pași de un site cunoscut (0 = chiar site-ul cunoscut)
			if mesaj.Domeniu then
				local _, d = Levenshtein.CelMaiApropiat(mesaj.Domeniu, Zid.SiteuriCunoscute)
				if d >= 1 and d <= filtru.Seamana then
					return id
				end
			end
		elseif table.find(mesaj.Etichete, filtru.Prinde) then
			return id
		end
	end
	return nil
end

-- Ce a calculat filtrul „Seamănă” pentru un mesaj, ca clientul să arate literele diferite
local function geaman(mesaj, prag)
	local cunoscut, d = Levenshtein.CelMaiApropiat(mesaj.Domeniu, Zid.SiteuriCunoscute)
	return {
		Domeniu = mesaj.Domeniu,
		Cunoscut = cunoscut,
		Pasi = d,
		Litere = Levenshtein.LitereDiferite(mesaj.Domeniu, cunoscut),
		Prag = prag,
	}
end

-- Trece o listă de mesaje prin zid; întoarce rezultatele (pentru animație) și greșelile
local function treceMesajele(filtre, mesaje)
	local rezultate, greseli = {}, {}
	local prag = pragSeamana(filtre)
	for _, idMesaj in mesaje do
		local mesaj = Zid.Mesaje[idMesaj]
		local filtru = ZidulDeSpam.FiltruCarePrinde(filtre, mesaj)
		local blocat = filtru ~= nil
		local corect = blocat == (mesaj.Pacaleala == true)
		table.insert(rezultate, {
			Expeditor = mesaj.Expeditor,
			Text = mesaj.Text,
			Pacaleala = mesaj.Pacaleala == true,
			Blocat = blocat,
			Filtru = if filtru then Zid.Filtre[filtru].Text else nil,
			Semn = if mesaj.Pacaleala then mesaj.Etichete[1] else nil,
			Corect = corect,
			Geaman = if prag and mesaj.Domeniu then geaman(mesaj, prag) else nil,
		})
		if not corect then
			table.insert(greseli, { Mesaj = mesaj, Filtru = filtru, Prag = prag })
		end
	end
	return rezultate, greseli
end

-- Precizie și recall (fișa ALG-SHIELD-PR): fiecare mesaj cade într-una din 4 cutii.
--   Prinse = păcăleli blocate, Scapari = păcăleli trecute,
--   AlarmeFalse = mesaje bune blocate, BuneTrecute = mesaje bune trecute.
--   Recall („Prinde”) = Prinse / toate păcălelile; Precizie („Nu încurcă”) = Prinse / tot ce a blocat.
function ZidulDeSpam.Tabel(rezultate)
	local t = { Prinse = 0, Scapari = 0, AlarmeFalse = 0, BuneTrecute = 0 }
	for _, r in rezultate do
		if r.Pacaleala then
			if r.Blocat then t.Prinse += 1 else t.Scapari += 1 end
		else
			if r.Blocat then t.AlarmeFalse += 1 else t.BuneTrecute += 1 end
		end
	end
	local pacaleli, blocate = t.Prinse + t.Scapari, t.Prinse + t.AlarmeFalse
	t.Recall = if pacaleli > 0 then t.Prinse / pacaleli else 1
	t.Precizie = if blocate > 0 then t.Prinse / blocate else 1
	return t
end

-- Trece un val al nivelului prin zid
function ZidulDeSpam.Simuleaza(lectie, filtre, indexVal)
	return treceMesajele(filtre, lectie.Valuri[indexVal])
end

-- Filtrele alese de copil (indici în lista „disponibile”), ca Id-uri; nil dacă nu sunt valide
local function filtreAlese(disponibile, sloturi, alese)
	if type(alese) ~= "table" or #alese < 1 or #alese > sloturi then
		return nil
	end
	local filtre = {}
	for _, i in alese do
		local id = type(i) == "number" and disponibile[i]
		if not id or table.find(filtre, id) then
			return nil
		end
		table.insert(filtre, id)
	end
	return filtre
end

-- Filtrul din nivel care ar fi prins păcăleala (după semnele ei)
local function filtruPotrivit(lectie, mesaj)
	for _, id in lectie.Filtre do
		local prinde = Zid.Filtre[id].Prinde
		if SFATURI[prinde] and table.find(mesaj.Etichete, prinde) then
			return Zid.Filtre[id].Text
		end
	end
	return nil
end

local function explicatie(lectie, greseala, numarGreseli, stil)
	if not greseala then
		return if stil == "Detaliat"
			then "Zid perfect! Filtrele tale au prins exact semnele de păcăleală, fără să blocheze mesajele bune. Așa lucrează și un filtru de spam adevărat."
			else "Zid perfect! Ai blocat toate păcălelile și n-a picat niciun mesaj bun."
	end
	local inceput = if numarGreseli == 1 then "O greșeală." else ("%d greșeli."):format(numarGreseli)
	local mesaj = greseala.Mesaj
	if greseala.Prag and mesaj.Domeniu then
		-- filtrul „Seamănă” (nivelul 6): explicăm cu pașii, ca robotul
		local cunoscut, d = Levenshtein.CelMaiApropiat(mesaj.Domeniu, Zid.SiteuriCunoscute)
		if mesaj.Pacaleala then
			return ("%s A trecut %s, la %s de %s: un geamăn fals! Filtrul tău bloca doar până la %s.%s")
				:format(inceput, mesaj.Domeniu, pasi(d), cunoscut, pasi(greseala.Prag),
					if mesaj.Domeniu:find("rn", 1, true) then " „rn” arată ca „m”, dar sunt două litere." else "")
		end
		return ("%s Ai blocat %s, de la %s, care era bun: e la %s de %s, deci e alt site, nu un geamăn. Pragul %d e prea larg.")
			:format(inceput, mesaj.Domeniu, mesaj.Expeditor, pasi(d), cunoscut, greseala.Prag)
	end
	if mesaj.Pacaleala then
		local sfat = ""
		for _, semn in mesaj.Etichete do
			if SFATURI[semn] then
				sfat = SFATURI[semn]
				break
			end
		end
		local filtru = filtruPotrivit(lectie, mesaj)
		return ("%s A trecut: „%s”. %s%s"):format(inceput, mesaj.Text, sfat,
			if filtru then (" Filtrul „%s” l-ar fi prins."):format(filtru) else "")
	end
	return ("%s Ai blocat și mesajul de la %s, care era ok! Filtrul „%s” e prea larg: prinde și mesaje bune.")
		:format(inceput, mesaj.Expeditor, Zid.Filtre[greseala.Filtru].Text)
end

-- ---------------- „Zidul care învață”: filtrul Bayes (fișa ALG-SHIELD-NB) ----------------
local Invatare = Zid.Invatare

local function mesajPentruClient(m)
	return { Expeditor = m.Expeditor, Text = m.Text }
end

-- Panoul de lângă zid: cuvintele care trag cel mai tare, învățate până acum
local function cuvinteInvatate(model)
	local pacaleli, bune = BayesCuvinte.CeleMaiTari(model, 5)
	return { Pacaleli = pacaleli, Bune = bune }
end

-- Zidul dă singur testul pe cele 10 mesaje pe care nu le-a văzut la lecție
local function testeaza(sesiune)
	local rezultate, corecte = {}, 0
	for i, m in Invatare.Test do
		local p = BayesCuvinte.Probabilitate(sesiune.Model, m.Text)
		local blocat = p > 0.5
		local corect = blocat == (m.Pacaleala == true)
		if corect then
			corecte += 1
		end
		table.insert(rezultate, {
			Expeditor = m.Expeditor,
			Text = m.Text,
			Pacaleala = m.Pacaleala == true,
			Blocat = blocat,
			Corect = corect,
			Procent = math.floor(p * 100 + 0.5),
			Cheie = i == Invatare.CheieTest,
		})
	end
	table.insert(sesiune.Scoruri, corecte)
	return rezultate, corecte
end

-- Finalul nivelului, după testul de la 40 de mesaje. Punctele vin din căutarea cuvântului
-- vinovat (3 din prima, 2 din a doua, 1 altfel); dacă zidul n-ar fi greșit la primul test,
-- n-ar fi avut ce căuta, așa că primește 3.
local function finalInvatare(sesiune, profil)
	local lectie = sesiune.Lectie
	local puncte = sesiune.PuncteVinovat or 3
	local scoruri = sesiune.Scoruri
	local ultim = scoruri[#scoruri]
	local p = progres(profil)
	local n = lectie.Nivel
	p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
	local reusit = puncte >= 2
	if reusit and n == p.Deblocat and n < #Niveluri then
		p.Deblocat = n + 1
	end
	local curba = {}
	for i, scor in scoruri do
		local dupa = Invatare.TestDupa[i]
		-- de la 20 în sus se spune „de mesaje”
		table.insert(curba, ("%d/10 după %d %s"):format(scor, dupa, if dupa >= 20 then "de mesaje" else "mesaje"))
	end
	sesiune.Final = {
		Titlu = if puncte == 3 then "Detectiv de cuvinte!" elseif puncte == 2 then "Bine găsit!" else "Zidul a învățat!",
		Puncte = puncte,
		Corecte = ultim,
		Total = #Invatare.Test,
		Acuratete = ultim / #Invatare.Test,
		Explicatie = if profil.Stil == "Detaliat"
			then ("Testul zidului: %s. Filtrul Bayes pornește de la câte păcăleli a văzut și, pentru fiecare cuvânt, înmulțește cu cât de des apare în păcăleli față de mesajele bune. Cu mai multe exemple, cuvintele mărunte contează mai puțin.")
				:format(table.concat(curba, ", "))
			else ("Testul zidului: %s. N-a primit nicio regulă: zidul nu știe ce înseamnă cuvintele, doar numără unde le-a mai văzut.")
				:format(table.concat(curba, ", ")),
		NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil,
	}
	local memorie = ("La „%s”, zidul tău a ajuns de la %d/10 la %d/10 doar din mesajele marcate de tine.")
		:format(lectie.Titlu, scoruri[1], ultim)
	Etape.AcordaCard(sesiune, profil, sesiune.Final, reusit, memorie)
	sesiune.Terminata = true
	return sesiune.Final
end

ZidulDeSpam.Actiuni = {
	Invatat = Etape.ActiuneInvatat(progres),

	-- Mesajele din etapa Învață: fără punctaj și fără progres
	Demo = function(_sesiune, _profil, alese)
		local filtre = filtreAlese(Zid.Demo.Filtre, Zid.Demo.Sloturi, alese)
		if not filtre then
			return nil
		end
		local rezultate, greseli = treceMesajele(filtre, Zid.Demo.Mesaje)
		return { Rezultate = rezultate, Greseli = #greseli }
	end,

	-- filtre = lista indicilor din lectie.Filtre (fără repetări), cel mult lectie.Sloturi
	Val = function(sesiune, profil, alese)
		local lectie = sesiune.Lectie
		local filtre = filtreAlese(lectie.Filtre, lectie.Sloturi, alese)
		if not filtre then
			return nil
		end

		sesiune.Val = (sesiune.Val or 0) + 1
		local rezultate, greseli = ZidulDeSpam.Simuleaza(lectie, filtre, sesiune.Val)
		sesiune.Greseli = sesiune.Greseli or {}
		for _, g in greseli do
			table.insert(sesiune.Greseli, g)
		end
		local raspuns = { Rezultate = rezultate, Val = sesiune.Val, GreseliVal = #greseli, Tabel = ZidulDeSpam.Tabel(rezultate) }
		-- tabelul adunat pe tot nivelul (la nivelul 5, doar pe valul cu regula nouă)
		local adunat = if lectie.PunctePeUltimulVal then nil else sesiune.TabelTotal
		adunat = adunat or { Prinse = 0, Scapari = 0, AlarmeFalse = 0, BuneTrecute = 0 }
		for _, k in { "Prinse", "Scapari", "AlarmeFalse", "BuneTrecute" } do
			adunat[k] += raspuns.Tabel[k]
		end
		sesiune.TabelTotal = adunat

		-- Regula care lipsea (nivelul 5): după valul 1 apare pe lista de filtre
		if sesiune.Val == 1 and lectie.FiltreNoi then
			for _, id in lectie.FiltreNoi do
				if not table.find(lectie.Filtre, id) then
					table.insert(lectie.Filtre, id)
				end
			end
			raspuns.Blocuri = blocuri(lectie.Filtre)
			raspuns.RegulaNoua = Zid.Filtre[lectie.FiltreNoi[1]].Text
		end

		if sesiune.Val >= #lectie.Valuri then
			-- la nivelul 5 valul 1 nu poate fi perfect (nicio regulă nu știe păcăleala nouă):
			-- contează doar valul 2, după ce copilul a adăugat regula
			local total = if lectie.PunctePeUltimulVal then #greseli else #sesiune.Greseli
			local puncte = if total == 0 then 3 elseif total <= 2 then 2 else 1
			-- Explicăm cea mai recentă greșeală (din ultimul val, dacă are)
			local greseala = if lectie.PunctePeUltimulVal then greseli[1] else (greseli[1] or sesiune.Greseli[1])
			local p = progres(profil)
			local n = lectie.Nivel
			p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
			local reusit = puncte >= 2
			if reusit and n == p.Deblocat and n < #Niveluri then
				p.Deblocat = n + 1
			end
			sesiune.Final = {
				Titlu = if puncte == 3 then "Zid perfect!" elseif puncte == 2 then "Aproape!" else "Au trecut prin zid!",
				Puncte = puncte,
				Corecte = if total == 0 then 1 else 0,
				Total = 1,
				Acuratete = if puncte == 3 then 1 elseif puncte == 2 then 0.75 else 0.25,
				Explicatie = explicatie(lectie, greseala, total, profil.Stil) .. (if total > 0
					then (" Pe tot nivelul: ai prins %d din %d păcăleli și ai blocat %s."):format(
						sesiune.TabelTotal.Prinse, sesiune.TabelTotal.Prinse + sesiune.TabelTotal.Scapari,
						if sesiune.TabelTotal.AlarmeFalse == 0 then "niciun mesaj bun"
							elseif sesiune.TabelTotal.AlarmeFalse == 1 then "1 mesaj bun"
							else ("%d mesaje bune"):format(sesiune.TabelTotal.AlarmeFalse))
					else ""),
				NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil,
			}
			local texte = {}
			for _, id in filtre do
				table.insert(texte, Zid.Filtre[id].Text)
			end
			local memorie = ("La „%s”, zidul tău a avut filtrele „%s”%s.")
				:format(lectie.Titlu, table.concat(texte, "” și „"), if total == 0 then ", fără nicio greșeală" else "")
			Etape.AcordaCard(sesiune, profil, sesiune.Final, reusit, memorie)
			sesiune.Terminata = true
			raspuns.Final = sesiune.Final
		end
		return raspuns
	end,

	-- „Zidul care învață”: mesajul de marcat acum (la început; după aceea vine în „Marcheaza”)
	Mesaj = function(sesiune)
		if sesiune.Lectie.Mod ~= "Invatare" then
			return nil
		end
		sesiune.Marcate = sesiune.Marcate or {}
		sesiune.Scoruri = sesiune.Scoruri or {}
		sesiune.Model = sesiune.Model or BayesCuvinte.Invata({})
		local m = Invatare.Lectie[#sesiune.Marcate + 1]
		return if m then { Mesaj = mesajPentruClient(m), Index = #sesiune.Marcate + 1 } else nil
	end,

	-- pacaleala = true sau false: ce zice copilul despre mesajul curent. Zidul învață
	-- eticheta corectă (dacă copilul a greșit, Dot îl corectează). La 10, 20 și 40 de mesaje
	-- vine și testul; la primul, întrebarea cu cuvântul vinovat.
	Marcheaza = function(sesiune, profil, pacaleala)
		if sesiune.Lectie.Mod ~= "Invatare" or type(pacaleala) ~= "boolean" or not sesiune.Marcate
			or sesiune.AsteaptaVinovat then
			return nil
		end
		local m = Invatare.Lectie[#sesiune.Marcate + 1]
		if not m then
			return nil
		end
		table.insert(sesiune.Marcate, m)
		sesiune.Model = BayesCuvinte.Invata(sesiune.Marcate)
		local raspuns = {
			Corect = pacaleala == (m.Pacaleala == true),
			Pacaleala = m.Pacaleala == true,
			Marcate = #sesiune.Marcate,
			Cuvinte = cuvinteInvatate(sesiune.Model),
		}
		if table.find(Invatare.TestDupa, #sesiune.Marcate) then
			local rezultate, corecte = testeaza(sesiune)
			raspuns.Test = { Rezultate = rezultate, Corecte = corecte, Scoruri = table.clone(sesiune.Scoruri) }
			local cheie = Invatare.Test[Invatare.CheieTest]
			local vinovat = BayesCuvinte.Vinovat(sesiune.Model, cheie.Text)
			if #sesiune.Scoruri == 1 and rezultate[Invatare.CheieTest].Blocat and vinovat then
				sesiune.AsteaptaVinovat = vinovat.Cuvant
				sesiune.IncercariVinovat = 0
				raspuns.Test.Intrebare = { Cuvinte = BayesCuvinte.Imparte(cheie.Text), Mesaj = mesajPentruClient(cheie) }
			end
			if #sesiune.Marcate >= #Invatare.Lectie then
				raspuns.Final = finalInvatare(sesiune, profil)
			end
		end
		local urmator = Invatare.Lectie[#sesiune.Marcate + 1]
		raspuns.Urmator = if urmator then mesajPentruClient(urmator) else nil
		return raspuns
	end,

	-- index = cuvântul ales din Intrebare.Cuvinte. Două încercări; după a doua greșeală,
	-- zidul arată singur cuvântul.
	Vinovat = function(sesiune, _profil, index)
		local cuvant = sesiune.AsteaptaVinovat
		local cuvinte = BayesCuvinte.Imparte(Invatare.Test[Invatare.CheieTest].Text)
		if not cuvant or type(index) ~= "number" or not cuvinte[index] then
			return nil
		end
		local ales = cuvinte[index]
		sesiune.IncercariVinovat += 1
		local corect = ales == cuvant
		local gata = corect or sesiune.IncercariVinovat >= 2
		if gata then
			sesiune.AsteaptaVinovat = nil
			sesiune.PuncteVinovat = if not corect then 1 elseif sesiune.IncercariVinovat == 1 then 3 else 2
		end
		local model = sesiune.Model
		local function info(c)
			return {
				Cuvant = c,
				Factor = BayesCuvinte.Factor(model, c),
				InPacaleli = model.Cuvinte.P[c] or 0,
				InBune = model.Cuvinte.B[c] or 0,
			}
		end
		return { Corect = corect, Gata = gata, Ales = info(ales), Vinovat = if gata then info(cuvant) else nil }
	end,
}

return ZidulDeSpam
