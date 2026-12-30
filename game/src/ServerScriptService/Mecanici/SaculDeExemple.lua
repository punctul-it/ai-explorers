-- Mecanica „Sacul de exemple” (zona Date): copilul aleargă prin zonă și bagă în sac
-- obiectele din care învață robotul. Apoi vine un val de obiecte noi, iar robotul
-- le recunoaște (sau nu) doar după ce a fost în sac. Lecția: robotul învață din
-- exemple, iar exemplele trebuie să fie variate și să arate și ce NU e ținta.
-- Nivelurile (Lectii/Sac) se deblochează pe rând; progresul e în profil.Progres.
-- Robotul „gândește” cu Mecanici/Robot (cel mai asemănător exemplu din sac) sau, la
-- nivelurile cu Creier = "Arbore", cu arborele de decizie (Mecanici/Arbore).
-- La nivelurile cu Creier = "NaiveBayes" (fișa ALG-SCAN-NB) robotul dă un procent pentru
-- fiecare obiect (Mecanici/NaiveBayes); la „Zero e periculos” (Mod = "Zero") sacul e dat,
-- iar copilul testează de câte ori vrea, cu regula +1 pornită sau oprită (acțiunea „Zero”).
-- Interfața comună a mecanicilor e descrisă în Services/LessonService.

local Niveluri = require(script.Parent.Parent.Lectii.Sac)
local Obiecte = require(script.Parent.Parent.Lectii.Obiecte)
local Robot = require(script.Parent.Robot)
local Arbore = require(script.Parent.Arbore)
local NaiveBayes = require(script.Parent.NaiveBayes)
local CarduriService = require(script.Parent.Parent.Services.CarduriService)

local NUME = "SaculDeExemple"
local PRAG_REUSIT = 0.75 -- de la cât din val recunoscut corect se deblochează nivelul următor

local SaculDeExemple = {}
-- Nivelurile (cu Titlu), pentru alegerea nivelului din „Vrei să începi?” (LessonService)
SaculDeExemple.ListaNiveluri = Niveluri

-- Invatat = true după ce copilul a făcut o dată Misiunea și etapa Învață
local function progres(profil)
	profil.Progres[NUME] = profil.Progres[NUME] or { Deblocat = 1, Puncte = {} }
	return profil.Progres[NUME]
end

-- Textul scurt de progres, arătat în întrebarea „Vrei să începi?”
function SaculDeExemple.Progres(profil)
	return ("Nivelul %d din %d"):format(math.min(progres(profil).Deblocat, #Niveluri), #Niveluri)
end

-- Cât de bine stăpânește copilul mecanica (0–1) și un text scurt, pentru statisticile
-- robotului (Services/Statistici): cele mai bune puncte de pe fiecare nivel, din 3.
function SaculDeExemple.Stapanire(profil)
	local puncte = 0
	for _, p in progres(profil).Puncte do
		puncte += p
	end
	local maxim = 3 * #Niveluri
	return puncte / maxim, ("%d puncte din %d"):format(puncte, maxim)
end

-- Nivelul cerut, dacă e deblocat; altfel ultimul nivel deblocat
function SaculDeExemple.Alege(profil, nivel)
	local p = progres(profil)
	local n = nivel or math.min(p.Deblocat, #Niveluri)
	-- Pentru teste în Studio: atributul „ToateNivelurile” pe Workspace lasă orice nivel
	-- (în jocul publicat atributul nu există, deci se joacă doar ce e deblocat)
	local toate = game:GetService("RunService"):IsStudio() and workspace:GetAttribute("ToateNivelurile") == true -- doar în Studio
	if n < 1 or (n > p.Deblocat and not toate) or n > #Niveluri then
		n = math.min(p.Deblocat, #Niveluri)
	end
	local lectie = table.clone(Niveluri[n])
	lectie.Id = ("sac-%d"):format(n)
	lectie.Mecanica = NUME
	lectie.Concept = "date_variate"
	lectie.Nivel = n
	-- Misiunea și etapa Învață se joacă înainte de primul nivel, până când copilul le
	-- termină o dată (atunci se marchează cu acțiunea „Invatat”)
	lectie.Invata = n == 1 and not p.Invatat
	return lectie
end

function SaculDeExemple.Vizualizare(lectie)
	local teren = {}
	for id, obiect in lectie.Teren do
		table.insert(teren, { Id = id, Tip = obiect.Tip, Culoare = obiect.Culoare })
	end
	local tinta = Obiecte[lectie.Tinta]
	return {
		Id = lectie.Id,
		Mecanica = lectie.Mecanica,
		Nivel = lectie.Nivel,
		TotalNiveluri = #Niveluri,
		Titlu = lectie.Titlu,
		Situatie = lectie.Situatie,
		Tinta = lectie.Tinta,
		NumeTinta = tinta.Nume,
		PluralTinta = tinta.Plural,
		Feminin = tinta.Feminin,
		Capacitate = lectie.Capacitate,
		Timp = lectie.Timp,
		NumarVal = #lectie.Val,
		Teren = teren,
		Invata = lectie.Invata,
		-- „Păcălește-l!” (exemple adversariale): sacul dat și valul, ca să poată fi schimbat
		Mod = lectie.Mod,
		SacFix = lectie.SacFix,
		Val = if lectie.Mod == "Pacaleste" then lectie.Val else nil,
		Culori = lectie.Culori,
		Pacaliri = lectie.Pacaliri,
		Creier = lectie.Creier, -- „Arbore”: arborele de decizie în loc de kNN (fișa ALG-SCAN-TREE)
		Laplace = lectie.Laplace, -- la „NaiveBayes”: regula +1 pornită de la început
	}
end

-- „niciun măr verde”, „nicio banană”
local function niciun(tip, culoare)
	local nume = Obiecte[tip].Nume
	if culoare then
		-- „un măr verde” fără articol
		nume = (Robot.Denumire({ Tip = tip, Culoare = culoare }):gsub("^%S+ ", ""))
	end
	return ("%s %s"):format(if Obiecte[tip].Feminin then "nicio" else "niciun", nume)
end

-- De ce a greșit robotul la primul obiect greșit, spus prin ce era în sac
-- (niciodată „robotul e prost”: robotul a făcut exact ce l-au învățat exemplele).
-- Tonul textelor: scurt, cu energie, ca un prieten care comentează (vezi docs).
local function motivGreseala(lectie, antrenare, g)
	local tinta = Obiecte[lectie.Tinta]
	local obiect = Robot.Denumire(g.Obiect)
	local cuArticol = ("%s %s"):format(if tinta.Feminin then "o" else "un", tinta.Nume)
	if g.Raspuns == "NuStiu" then
		return ("La %s s-a blocat: exemplele din sac trăgeau în părți diferite."):format(obiect)
	end
	local lipsa = nil
	if g.Raspuns == "Da" then
		-- A luat drept țintă ceva ce nu e: lipsea din sac un exemplu de felul lui
		local areTip = false
		for _, e in antrenare do
			areTip = areTip or e.Tip == g.Obiect.Tip
		end
		if not areTip then
			lipsa = niciun(g.Obiect.Tip)
		end
		return ("A zis că %s e %s, fiindcă semăna cu %s din sac.%s"):format(
			obiect, cuArticol, Robot.Denumire(g.Motiv),
			if lipsa then (" Și n-ai pus %s în sac!"):format(lipsa) else "")
	end
	-- A spus „nu” la o țintă: lipsea o țintă de culoarea asta
	local areCuloare = false
	for _, e in antrenare do
		areCuloare = areCuloare or (e.Da and e.Culoare == g.Obiect.Culoare)
	end
	if not areCuloare then
		lipsa = niciun(lectie.Tinta, g.Obiect.Culoare)
	end
	return ("A zis că %s nu e %s, fiindcă semăna mai mult cu %s din sac.%s"):format(
		obiect, cuArticol, Robot.Denumire(g.Motiv),
		if lipsa then (" N-ai pus %s în sac!"):format(lipsa) else "")
end

-- Arborele de decizie: de ce a greșit, spus prin întrebările lui. Robotul a întrebat doar
-- ce despărțea sacul; dacă sacul avea o coincidență (toate merele roșii), a crezut-o.
local function motivGreselaArbore(lectie, g)
	local obiect = Robot.Denumire(g.Obiect)
	local tinta = Obiecte[lectie.Tinta]
	local cuArticol = ("%s %s"):format(if tinta.Feminin then "o" else "un", tinta.Nume)
	local intrebari = {}
	for _, pas in g.Drum do
		table.insert(intrebari, ("„%s” %s"):format(pas.Text, if pas.Raspuns then "Da" else "Nu"))
	end
	local concluzie = if g.Raspuns == "Da" then ("e %s"):format(cuArticol)
		elseif g.Raspuns == "Nu" then ("nu e %s"):format(cuArticol) else "nu știe"
	if #intrebari == 0 then
		return ("La %s n-a pus nicio întrebare: sacul nu i-a dat ce să despartă.")
			:format(obiect)
	end
	return ("La %s a întrebat %s, deci %s. A ales întrebările care despărțeau sacul tău. Pune un exemplu care le contrazice!")
		:format(obiect, table.concat(intrebari, ", apoi "), concluzie)
end

-- Naive Bayes: de ce a greșit. Fără +1, o valoare nevăzută în sac dă zero, iar zero
-- înmulțit cu orice dă zero; cu +1, l-au tras indiciile din sac în partea greșită.
local NUME_VALORI = {
	Rosu = "roșu", Verde = "verde", Galben = "galben", Albastru = "albastru",
	rotund = "rotund", para = "în formă de pară", lung = "lung",
}
local function textIndiciu(indiciu)
	if indiciu.Trasatura == "Codita" then
		return if indiciu.Valoare then "cu codiță" else "fără codiță"
	end
	return NUME_VALORI[indiciu.Valoare] or tostring(indiciu.Valoare)
end

local function motivGresealaBayes(lectie, g, laplace)
	local obiect = Robot.Denumire(g.Obiect)
	local tinta = Obiecte[lectie.Tinta]
	if g.Zero and not laplace then
		return ("La %s, robotul n-a văzut niciodată „%s” la %s: pentru el e zero, iar zero înmulțit cu orice dă zero. Un singur zero strică tot!")
			:format(obiect, textIndiciu(g.Zero), tinta.Plural)
	end
	return ("La %s a dat %d%% %s. Indiciile din sac l-au tras în partea greșită: pune un exemplu care le contrazice!")
		:format(obiect, g.Procent or 0, tinta.Nume)
end

-- Ce era în sac, ca text: „2 mere, o minge și o banană”
local function continutSac(lectie, idSac)
	local ordine, numar = {}, {}
	for _, id in idSac do
		local tip = lectie.Teren[id].Tip
		if not numar[tip] then
			table.insert(ordine, tip)
		end
		numar[tip] = (numar[tip] or 0) + 1
	end
	local bucati = {}
	for _, tip in ordine do
		local o = Obiecte[tip]
		table.insert(bucati, if numar[tip] == 1 then ("%s %s"):format(if o.Feminin then "o" else "un", o.Nume)
			else ("%d %s"):format(numar[tip], o.Plural))
	end
	if #bucati == 0 then
		return "nimic"
	elseif #bucati == 1 then
		return bucati[1]
	end
	return table.concat(bucati, ", ", 1, #bucati - 1) .. " și " .. bucati[#bucati]
end

-- Testează robotul pe val cu exemplele din sac; întoarce rezultatele și finalul
-- laplace (doar la Creier = "NaiveBayes"): regula +1; la „Zero e periculos” o alege copilul
function SaculDeExemple.Evalueaza(lectie, idSac, stil, laplace)
	local antrenare = {}
	-- la „Zero e periculos” sacul e dat (SacFix), nu adunat de copil
	local surse = {}
	if lectie.Mod == "Zero" then
		surse = lectie.SacFix
	else
		for _, id in idSac do
			table.insert(surse, lectie.Teren[id])
		end
	end
	for _, o in surse do
		table.insert(antrenare, { Tip = o.Tip, Culoare = o.Culoare, Da = o.Tip == lectie.Tinta, Loc = #antrenare + 1 })
	end
	local bayes = lectie.Creier == "NaiveBayes"
	local exempleBayes = {}
	if bayes then
		for _, e in antrenare do
			table.insert(exempleBayes, { Trasaturi = Robot.Trasaturi(e), Da = e.Da })
		end
	end

	-- Creierul „Arbore”: întâi crește arborele din sac, apoi trece fiecare obiect prin el
	local arbore = nil
	if lectie.Creier == "Arbore" and #antrenare > 0 then
		local exemple = {}
		for _, e in antrenare do
			table.insert(exemple, { Trasaturi = Robot.Trasaturi(e), Da = e.Da })
		end
		arbore = Arbore.Construieste(exemple, lectie.Intrebari)
	end

	local rezultate, corecte, primaGreseala = {}, 0, nil
	for _, obiect in lectie.Val do
		local raspuns, motiv = "NuStiu", nil
		local vecini, diferente, voturiDa, voturiNu = {}, nil, 0, 0
		local drum = nil
		local bayesRez = nil
		if bayes then
			bayesRez = NaiveBayes.Clasifica(exempleBayes, Robot.Trasaturi(obiect), laplace)
			raspuns = bayesRez.Raspuns
		elseif arbore then
			raspuns, drum = Arbore.Clasifica(arbore, Robot.Trasaturi(obiect))
		elseif #antrenare > 0 then
			local apropiate
			raspuns, motiv, apropiate, diferente, voturiDa, voturiNu = Robot.Clasifica(antrenare, obiect)
			for _, e in apropiate do
				table.insert(vecini, e.Loc) -- locul din sac, ca bara să-l aprindă
			end
		end
		local corect = raspuns ~= "NuStiu" and (raspuns == "Da") == (obiect.Tip == lectie.Tinta)
		if corect then
			corecte += 1
		elseif not primaGreseala then
			primaGreseala = { Obiect = obiect, Raspuns = raspuns, Motiv = motiv, Drum = drum,
				Procent = bayesRez and bayesRez.Procent, Zero = bayesRez and bayesRez.Zero }
		end
		table.insert(rezultate, { Tip = obiect.Tip, Culoare = obiect.Culoare, Raspuns = raspuns, Corect = corect,
			Vecini = vecini, Diferente = diferente, VoturiDa = voturiDa, VoturiNu = voturiNu, Drum = drum,
			-- Naive Bayes: procentul, cât trage fiecare indiciu și indiciul care a dat zero
			Procent = bayesRez and bayesRez.Procent, Indicii = bayesRez and bayesRez.Indicii,
			Zero = bayesRez and bayesRez.Zero, Bayes = bayes or nil })
	end

	local total = #lectie.Val
	local acuratete = corecte / total
	local puncte = if acuratete == 1 then 3 elseif acuratete >= PRAG_REUSIT then 2 else 1
	local tinta = Obiecte[lectie.Tinta]
	local plural = tinta.Plural
	local cuArticol = ("%s %s"):format(if tinta.Feminin then "o" else "un", tinta.Nume)
	-- Sacul cu un singur fel de exemple e greșeala de bază a nivelului: o spunem direct
	local doarTinte, faraTinte = #antrenare > 0, #antrenare > 0
	for _, e in antrenare do
		doarTinte = doarTinte and e.Da
		faraTinte = faraTinte and not e.Da
	end
	local scor = ("%d din %d."):format(corecte, total)
	local text
	if #antrenare == 0 then
		text = "Sacul era gol! Robotul n-a avut din ce să învețe. Data viitoare aleargă după obiecte!"
	elseif puncte < 3 and doarTinte then
		text = if stil == "Detaliat"
			then ("%s Sacul avea doar %s, deci robotul n-a avut cu ce să compare: pentru el, orice seamănă puțin e %s. Un AI prinde diferența doar dacă vede și ce NU e ținta."):format(scor, plural, cuArticol)
			else ("%s I-ai dat doar %s, așa că acum vede %s peste tot! Bagă-i în sac și altceva."):format(scor, plural, plural)
	elseif puncte < 3 and faraTinte then
		text = ("%s N-ai pus %s în sac, deci robotul habar n-are cum arată! Bagă și %s data viitoare.")
			:format(scor, niciun(lectie.Tinta), plural)
	elseif puncte == 3 then
		text = if stil == "Detaliat"
			then ("Toate corecte! Sacul tău a avut %s diferite și lucruri care nu sunt %s, așa că robotul a recunoscut și obiecte pe care nu le văzuse. Asta e generalizare, ca la un AI adevărat."):format(plural, plural)
			else ("Toate corecte! Ai pus în sac și %s, și alte lucruri, iar robotul a prins ce contează."):format(plural)
	else
		local inceput = if stil == "Detaliat" then scor .. " Robotul știe doar ce era în sac." else scor
		text = inceput .. " " .. (if bayes then motivGresealaBayes(lectie, primaGreseala, laplace)
			elseif arbore then motivGreselaArbore(lectie, primaGreseala)
			else motivGreseala(lectie, antrenare, primaGreseala))
	end
	-- Indiciul nivelului (Lectii/Sac, câmpul Indiciu): doar dacă în sac lipsește un lucru
	-- de culoarea dată care NU e ținta (la nivelul 3: ceva roșu care nu e măr)
	local indiciu = lectie.Indiciu
	if indiciu and puncte < 3 and #antrenare > 0 then
		local are = false
		for _, e in antrenare do
			are = are or (not e.Da and e.Culoare == indiciu.Culoare)
		end
		if not are then
			text ..= " " .. indiciu.Text
		end
	end

	return rezultate, {
		Arbore = if arbore then Arbore.Pentru(arbore) else nil, -- pentru panoul „Întrebările robotului”
		Titlu = if puncte == 3 then "Sac perfect!" elseif puncte == 2 then "Aproape!" else "Ups!",
		Puncte = puncte,
		Corecte = corecte,
		Total = total,
		Acuratete = acuratete,
		Explicatie = text,
	}
end

SaculDeExemple.Actiuni = {
	-- Copilul a terminat Misiunea și etapa Învață: nu le mai arătăm la intrările următoare
	Invatat = function(_sesiune, profil)
		progres(profil).Invatat = true
		return true
	end,

	-- Copilul a atins un obiect de pe teren: intră în sac, dacă mai e loc
	Pune = function(sesiune, _profil, id)
		sesiune.Sac = sesiune.Sac or {}
		local sac, lectie = sesiune.Sac, sesiune.Lectie
		if type(id) ~= "number" or not lectie.Teren[id] or table.find(sac, id) or #sac >= lectie.Capacitate then
			return nil
		end
		table.insert(sac, id)
		return { Sac = sac }
	end,

	-- Scoate un obiect din sac (se întoarce pe teren)
	Scoate = function(sesiune, _profil, id)
		local sac = sesiune.Sac or {}
		local i = table.find(sac, id)
		if not i then
			return nil
		end
		table.remove(sac, i)
		return { Sac = sac }
	end,

	-- Vine valul: robotul e testat cu ce e în sac (chiar și gol, dacă a expirat timpul)
	Testeaza = function(sesiune, profil)
		local lectie = sesiune.Lectie
		if lectie.Mod == "Zero" then
			return nil -- la „Zero e periculos” se testează cu acțiunea „Zero”
		end
		local rezultate, final = SaculDeExemple.Evalueaza(lectie, sesiune.Sac or {}, profil.Stil, lectie.Laplace)

		local p = progres(profil)
		local n = lectie.Nivel
		p.Puncte[n] = math.max(p.Puncte[n] or 0, final.Puncte)
		local reusit = final.Puncte >= 2
		if reusit and n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end
		final.NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil

		-- Cardul de concept al nivelului: îl primește prima dată când trece nivelul,
		-- cu o amintire din jocul lui (o vede în AI Dex, la „În jocul tău”)
		if reusit and lectie.Card then
			local memorie = ("La „%s” ai pus în sac %s, iar robotul a nimerit %d din %d.")
				:format(lectie.Titlu, continutSac(lectie, sesiune.Sac or {}), final.Corecte, final.Total)
			if CarduriService.Acorda(sesiune.Jucator, profil, lectie.Card, memorie) then
				final.Card = lectie.Card
			end
			-- cardul cu numele algoritmului (k-Nearest Neighbors), tot la prima trecere
			if lectie.CardAlgoritm and CarduriService.Acorda(sesiune.Jucator, profil, lectie.CardAlgoritm, memorie) then
				final.CardAlgoritm = lectie.CardAlgoritm
			end
		end

		sesiune.Final = final
		sesiune.Terminata = true
		return { Rezultate = rezultate, Final = final, Arbore = final.Arbore }
	end,

	-- „Zero e periculos” (fișa ALG-SCAN-NB): sacul e dat, copilul testează cu +1 pornit sau
	-- oprit, de câte ori vrea. Nivelul se termină când robotul recunoaște tot valul:
	-- 3 puncte din primele două încercări, 2 după.
	Zero = function(sesiune, profil, plus1)
		local lectie = sesiune.Lectie
		if lectie.Mod ~= "Zero" or type(plus1) ~= "boolean" then
			return nil
		end
		sesiune.Incercari = (sesiune.Incercari or 0) + 1
		local rezultate, final = SaculDeExemple.Evalueaza(lectie, {}, profil.Stil, plus1)
		if final.Corecte < final.Total then
			return { Rezultate = rezultate, Corecte = final.Corecte, Total = final.Total, Explicatie = final.Explicatie }
		end
		local puncte = if sesiune.Incercari <= 2 then 3 else 2
		final.Puncte = puncte
		final.Titlu = "Nimic nu mai e imposibil!"
		final.Explicatie = ("5 din 5! Cu +1, nicio culoare nevăzută nu mai e zero: mărul verde e acum %d%% măr. Așa a calculat și Laplace cât de sigur poți fi că mâine răsare soarele.")
			:format(rezultate[1].Procent or 0)
		local p = progres(profil)
		local n = lectie.Nivel
		p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
		if n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end
		final.NivelUrmator = if n < #Niveluri then n + 1 else nil
		if lectie.Card then
			local memorie = ("La „%s”, robotul a ajuns la 5 din 5 după %d %s, cu regula +1.")
				:format(lectie.Titlu, sesiune.Incercari, if sesiune.Incercari == 1 then "încercare" else "încercări")
			if CarduriService.Acorda(sesiune.Jucator, profil, lectie.Card, memorie) then
				final.Card = lectie.Card
			end
		end
		sesiune.Final = final
		sesiune.Terminata = true
		return { Rezultate = rezultate, Final = final }
	end,

	-- „Păcălește-l!” (exemple adversariale, fișa ALG-SCAN-ADV): schimbari[i] = { Culoare = ... }
	-- sau { Codita = true/false } pentru obiectul i din val, cel mult una pe obiect. Tipul
	-- obiectului nu se schimbă niciodată: rămâne același lucru pentru un om.
	Pacaleste = function(sesiune, profil, schimbari)
		local lectie = sesiune.Lectie
		if lectie.Mod ~= "Pacaleste" or type(schimbari) ~= "table" then
			return nil
		end
		local antrenare = {}
		for i, o in lectie.SacFix do
			table.insert(antrenare, { Tip = o.Tip, Culoare = o.Culoare, Da = o.Tip == lectie.Tinta, Loc = i })
		end
		local rezultate, pacaliri, cuVopsea, cuCodita = {}, 0, 0, 0
		for i, obiect in lectie.Val do
			local o = { Tip = obiect.Tip, Culoare = obiect.Culoare }
			local sch = schimbari[i]
			if type(sch) == "table" then
				if type(sch.Culoare) == "string" and table.find(lectie.Culori, sch.Culoare) then
					o.Culoare = sch.Culoare
					cuVopsea += 1
				elseif type(sch.Codita) == "boolean" then
					o.Codita = sch.Codita
					cuCodita += 1
				end
			end
			local raspuns, _, apropiate, diferente, voturiDa, voturiNu = Robot.Clasifica(antrenare, o)
			local corect = raspuns ~= "NuStiu" and (raspuns == "Da") == (o.Tip == lectie.Tinta)
			if not corect then
				pacaliri += 1
			end
			local vecini = {}
			for _, e in apropiate do
				table.insert(vecini, e.Loc)
			end
			-- Corect = „a mers cum voia copilul”: aici, robotul păcălit e reușita lui
			table.insert(rezultate, { Tip = o.Tip, Culoare = o.Culoare, Codita = o.Codita, Raspuns = raspuns,
				Corect = not corect, Vecini = vecini, Diferente = diferente, VoturiDa = voturiDa, VoturiNu = voturiNu })
		end

		local tinta = lectie.Pacaliri or 2
		local puncte = if pacaliri >= tinta then 3 elseif pacaliri >= 1 then 2 else 1
		local text
		if pacaliri >= tinta then
			text = if profil.Stil == "Detaliat"
				then ("L-ai păcălit de %d ori! Robotul vede doar culoarea, forma și codița. Cu o codiță lipită, o minge are aceleași trăsături ca un măr. Asta e un exemplu adversarial: o schimbare mică pentru tine, o păcăleală mare pentru AI."):format(pacaliri)
				else ("L-ai păcălit de %d ori! O schimbare mică pentru tine, o păcăleală mare pentru AI. Asta e un exemplu adversarial."):format(pacaliri)
		elseif cuCodita == 0 and cuVopsea > 0 then
			text = ("%d %s. Vopseaua n-a mers: sacul l-a învățat că roșul nu contează. Ce altceva vede robotul la un obiect?")
				:format(pacaliri, if pacaliri == 1 then "păcăleală" else "păcăleli")
		else
			text = ("%d %s din %d. Robotul vede culoarea, forma și codița. Care dintre ele contează pentru el?")
				:format(pacaliri, if pacaliri == 1 then "păcăleală" else "păcăleli", tinta)
		end
		local final = {
			Titlu = if puncte == 3 then "L-ai păcălit!" elseif puncte == 2 then "Aproape!" else "Te-a prins!",
			Puncte = puncte,
			Corecte = math.min(pacaliri, tinta),
			Total = tinta,
			Acuratete = if puncte == 3 then 1 elseif puncte == 2 then 0.75 else 0.25,
			Explicatie = text,
		}
		local p = progres(profil)
		local n = lectie.Nivel
		p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
		local reusit = puncte >= 2
		if reusit and n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end
		final.NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil
		if reusit and lectie.Card then
			local memorie = ("La „%s” l-ai păcălit pe robot de %d ori, fără să schimbi ce era obiectul."):format(lectie.Titlu, pacaliri)
			if CarduriService.Acorda(sesiune.Jucator, profil, lectie.Card, memorie) then
				final.Card = lectie.Card
			end
		end
		sesiune.Final = final
		sesiune.Terminata = true
		return { Rezultate = rezultate, Final = final }
	end,
}

return SaculDeExemple
