-- Mecanica „Cursa pe comenzi” (zona Prompt): copilul alcătuiește un program din
-- comenzi, iar robotul îl execută literal pe o grilă. Dacă îi spui „Înainte” spre o
-- groapă, cade; dacă îi spui „Ia” pe pătratul greșit, ia ce găsește acolo.
-- Nivelurile (Lectii/Cursa) se deblochează pe rând; progresul e în profil.Progres.
-- Tot calculul se face aici; clientul primește pașii, ca să-i anime.
-- Interfața comună a mecanicilor e descrisă în Services/LessonService.
-- Etapele educaționale (Misiune → Învață → Test → card) sunt în Mecanici/Etape;
-- la Învață, programele demonstrației se execută tot aici (acțiunea „Demo”), pe
-- harta nivelului DEMO_NIVEL (colțul).

local Niveluri = require(script.Parent.Parent.Lectii.Cursa)
local Etape = require(script.Parent.Etape)
local Evolutie = require(script.Parent.Evolutie) -- algoritmul genetic, nivelul „Grădina de programe”

local NUME = "CursaPeComenzi"
local DEMO_NIVEL = 2

-- Textul fiecărei comenzi, așa cum apare în editor
local BLOCURI = {
	Inainte = "Înainte",
	Stanga = "Stânga",
	Dreapta = "Dreapta",
	Sari = "Sari",
	Ia = "Ia obiectul",
}

local DIRECTII = { N = { -1, 0 }, E = { 0, 1 }, S = { 1, 0 }, W = { 0, -1 } }
local ROTIRE = {
	Stanga = { N = "W", W = "S", S = "E", E = "N" },
	Dreapta = { N = "E", E = "S", S = "W", W = "N" },
}

-- Explicațiile, după ce s-a întâmplat
local EXPLICATII = {
	Reusit = {
		Simplu = "La fix! Comenzile tale au fost exacte, iar robotul a ajuns unde trebuia.",
		Detaliat = "Fiecare pas corect, în ordinea bună. Și un AI face la fel: execută literal ce-i ceri.",
	},
	Cazut = {
		Simplu = "Pleosc! A mers fix unde i-ai zis, iar acolo era gol. Robotul nu vede gropile, doar numără pașii.",
		Detaliat = "Pleosc! Robotul nu verifică dacă o comandă are sens, o execută și gata. O comandă greșită îl duce direct în groapă.",
	},
	NuAjuns = {
		Simplu = "S-au terminat comenzile înainte de steag! Îi mai trebuie câțiva pași.",
		Detaliat = "Program incomplet: robotul se oprește când se termină comenzile, chiar dacă treaba nu e gata.",
	},
	Depasit = {
		Simplu = "A ajuns la steag... și a mers mai departe, fiindcă așa scria în program!",
		Detaliat = "Robotul nu știe care e scopul, știe doar pașii. Cu comenzi în plus, trece de țintă.",
	},
	FaraMar = {
		Simplu = "A ajuns, dar fără măr! Nu i-ai zis să-l ia.",
		Detaliat = "Trebuia adus și mărul, dar în program nu era comanda să-l ia. Robotul nu completează singur ce lipsește.",
	},
	MarGresit = {
		Simplu = "A luat mărul verde! „Ia” nu știe ce voiai tu, ia ce găsește sub el.",
		Detaliat = "„Ia” înseamnă „ia ce e sub tine”, nu „ia ce vreau eu”. Ca să primești ce vrei, comanda trebuie să fie precisă.",
	},
}

local CursaPeComenzi = {}
-- Nivelurile (cu Titlu), pentru alegerea nivelului din „Vrei să începi?” (LessonService)
CursaPeComenzi.ListaNiveluri = Niveluri
CursaPeComenzi.BLOCURI = BLOCURI

local function progres(profil)
	profil.Progres[NUME] = profil.Progres[NUME] or { Deblocat = 1, Puncte = {} }
	return profil.Progres[NUME]
end

-- Textul scurt de progres, arătat în întrebarea „Vrei să începi?”
function CursaPeComenzi.Progres(profil)
	return ("Nivelul %d din %d"):format(math.min(progres(profil).Deblocat, #Niveluri), #Niveluri)
end

-- Cât de bine stăpânește copilul mecanica (0–1) și un text scurt, pentru statisticile
-- robotului (Services/Statistici): cele mai bune puncte de pe fiecare nivel, din 3.
function CursaPeComenzi.Stapanire(profil)
	local puncte = 0
	for _, p in progres(profil).Puncte do
		puncte += p
	end
	local maxim = 3 * #Niveluri
	return puncte / maxim, ("%d puncte din %d"):format(puncte, maxim)
end

-- Nivelul cerut, dacă e deblocat; altfel ultimul nivel deblocat
function CursaPeComenzi.Alege(profil, nivel)
	local p = progres(profil)
	local n = nivel or math.min(p.Deblocat, #Niveluri)
	-- teste în Studio: atributul „ToateNivelurile” pe Workspace lasă orice nivel
	local toate = game:GetService("RunService"):IsStudio() and workspace:GetAttribute("ToateNivelurile") == true -- doar în Studio
	if n < 1 or (n > p.Deblocat and not toate) or n > #Niveluri then
		n = math.min(p.Deblocat, #Niveluri)
	end
	local lectie = table.clone(Niveluri[n])
	lectie.Id = ("cursa-%d"):format(n)
	lectie.Mecanica = NUME
	lectie.Concept = "instructiuni_exacte"
	lectie.Nivel = n
	Etape.Pregateste(lectie, p)
	return lectie
end

-- Blocurile unui nivel, așa cum le arată editorul
local function blocuri(nivel)
	local lista = {}
	for _, tip in nivel.Blocuri do
		table.insert(lista, { Text = BLOCURI[tip], Tip = tip })
	end
	return lista
end

function CursaPeComenzi.Vizualizare(lectie)
	local demo = Niveluri[DEMO_NIVEL]
	return {
		Id = lectie.Id,
		Mecanica = lectie.Mecanica,
		Nivel = lectie.Nivel,
		TotalNiveluri = #Niveluri,
		Titlu = lectie.Titlu,
		Situatie = lectie.Situatie,
		Harta = lectie.Harta,
		Directie = lectie.Directie,
		Obiectiv = lectie.Obiectiv,
		Mod = lectie.Mod, -- „Recompense”: robotul învață singur (Q-learning)
		ModuriCautare = lectie.ModuriCautare, -- nivelul cu busola: cum poate căuta Cercetașul
		-- „Evolutie” (algoritmul genetic): mărimea grupei, generațiile și mutațiile de ales
		Populatie = lectie.Populatie,
		Generatii = lectie.Generatii,
		Mutatii = lectie.Mutatii,
		Optim = lectie.Optim,
		MaxBlocuri = lectie.MaxBlocuri,
		Blocuri = blocuri(lectie),
		Invata = lectie.Invata,
		-- harta demonstrației din etapa Învață (clientul o poate juca la orice nivel)
		Demo = { Harta = demo.Harta, Directie = demo.Directie, Blocuri = blocuri(demo), MaxBlocuri = demo.MaxBlocuri },
	}
end

local function celula(harta, r, c)
	local rand = harta[r]
	if not rand or c < 1 or c > #rand then
		return " "
	end
	return rand:sub(c, c)
end

-- Execută programul; întoarce pașii pentru animație și ce s-a întâmplat la final
function CursaPeComenzi.Executa(lectie, program)
	local harta = lectie.Harta
	local r, c
	for i, rand in harta do
		local j = rand:find("S", 1, true)
		if j then
			r, c = i, j
		end
	end
	local dir = lectie.Directie
	local mana = nil
	local luate = {}
	local pasi = {}
	local caz = nil
	local peSteag = false

	for i, id in program do
		local tip = lectie.Blocuri[id]
		local d = tip and DIRECTII[dir]
		if tip == "Sari" and celula(harta, r + d[1], c + d[2]) ~= " " then
			-- „Sari” sare doar peste o groapă; altfel robotul sare pe loc. (Înainte sărea
			-- 2 pătrate oriunde, iar nivelul 6 se putea face din 5 comenzi, nu din Optim = 7.
			-- Verificat pe toate programele posibile: acum Optim e minimul la toate nivelurile.)
			table.insert(pasi, { Tip = "Mesaj", Bloc = i, Mesaj = "Aici nu e nicio groapă! Sar pe loc." })
		elseif tip == "Inainte" or tip == "Sari" then
			local lungime = if tip == "Sari" then 2 else 1
			local nr, nc = r + d[1] * lungime, c + d[2] * lungime
			if celula(harta, nr, nc) == " " then
				table.insert(pasi, { Tip = "Cade", Bloc = i, Poz = { nr, nc }, Sarit = tip == "Sari" })
				caz = "Cazut"
				break
			end
			r, c = nr, nc
			peSteag = peSteag or celula(harta, r, c) == "F"
			table.insert(pasi, { Tip = tip, Bloc = i, Poz = { r, c } })
		elseif tip == "Stanga" or tip == "Dreapta" then
			dir = ROTIRE[tip][dir]
			table.insert(pasi, { Tip = "Roteste", Bloc = i, Dir = dir })
		elseif tip == "Ia" then
			local ch = celula(harta, r, c)
			local cheie = r .. "," .. c
			if mana then
				table.insert(pasi, { Tip = "Mesaj", Bloc = i, Mesaj = "Am deja ceva în mână!" })
			elseif (ch == "M" or ch == "V") and not luate[cheie] then
				luate[cheie] = true
				mana = if ch == "M" then "Rosu" else "Verde"
				table.insert(pasi, { Tip = "Ia", Bloc = i, Poz = { r, c } })
			else
				table.insert(pasi, { Tip = "Mesaj", Bloc = i, Mesaj = "Aici nu-i nimic!" })
			end
		end
	end

	if not caz then
		if celula(harta, r, c) ~= "F" then
			caz = if peSteag then "Depasit" else "NuAjuns"
		elseif lectie.Obiectiv and mana ~= lectie.Obiectiv then
			caz = if mana then "MarGresit" else "FaraMar"
		else
			caz = "Reusit"
		end
	end
	return pasi, caz
end

-- ---------------- Cercetașul: căutarea în lățime (BFS) ----------------
-- Fișa ALG-PREC-BFS. O stare e tot ce contează pentru robot: rândul, coloana, direcția,
-- ce are în mână și ce mere a luat. BFS încearcă întâi tot ce se poate face dintr-o
-- comandă, apoi din două..., așa că primul program care ajunge la steag e cel mai scurt.
-- Două programe care duc în aceeași stare sunt la fel de bune de acolo încolo, deci o
-- stare se ține minte doar prima dată (așa sunt zeci de stări, nu milioane de programe).
-- Pasul de mai jos urmează exact regulile din Executa; la pornirea serverului verificăm
-- pe toate nivelurile că programul găsit trece prin Executa și are lungimea Optim.

local function pozitiaDeStart(harta)
	for i, rand in harta do
		local j = rand:find("S", 1, true)
		if j then
			return i, j
		end
	end
end

-- Starea următoare după o comandă, sau nil dacă robotul cade (ca în Executa)
local function pasStare(harta, s, tip)
	local d = DIRECTII[s.Dir]
	if tip == "Sari" and celula(harta, s.R + d[1], s.C + d[2]) ~= " " then
		return s -- sare pe loc
	elseif tip == "Inainte" or tip == "Sari" then
		local lungime = if tip == "Sari" then 2 else 1
		local nr, nc = s.R + d[1] * lungime, s.C + d[2] * lungime
		if celula(harta, nr, nc) == " " then
			return nil
		end
		return { R = nr, C = nc, Dir = s.Dir, Mana = s.Mana, Luate = s.Luate }
	elseif tip == "Stanga" or tip == "Dreapta" then
		return { R = s.R, C = s.C, Dir = ROTIRE[tip][s.Dir], Mana = s.Mana, Luate = s.Luate }
	elseif tip == "Ia" then
		local ch = celula(harta, s.R, s.C)
		local cheie = s.R .. "," .. s.C
		if not s.Mana and (ch == "M" or ch == "V") and not s.Luate:find("[" .. cheie .. "]", 1, true) then
			return { R = s.R, C = s.C, Dir = s.Dir, Mana = if ch == "M" then "Rosu" else "Verde",
				Luate = s.Luate .. "[" .. cheie .. "]" }
		end
		return s
	end
	return s
end

-- Caută cel mai scurt program. Întoarce { Program = indici de blocuri, Inele = { {R, C, D} },
-- Stari = câte stări a văzut } sau nil dacă nu există program de cel mult MaxBlocuri comenzi.
-- Inele: pentru fiecare pătrat atins, din câte comenzi ajunge robotul acolo cel mai repede.
function CursaPeComenzi.Cauta(lectie)
	local harta = lectie.Harta
	local r, c = pozitiaDeStart(harta)
	local start = { R = r, C = c, Dir = lectie.Directie, Mana = nil, Luate = "" }
	local function cheie(s)
		return ("%d,%d,%s,%s,%s"):format(s.R, s.C, s.Dir, s.Mana or "-", s.Luate)
	end
	local vazute = { [cheie(start)] = true }
	local coada = { { Stare = start, Program = {} } }
	local distanta = { [r .. "," .. c] = { R = r, C = c, D = 0 } }
	local gasit = nil
	local i = 1
	while i <= #coada and not gasit do
		local nod = coada[i]
		i += 1
		local s = nod.Stare
		if celula(harta, s.R, s.C) == "F" and (not lectie.Obiectiv or s.Mana == lectie.Obiectiv) then
			gasit = nod
		elseif #nod.Program < lectie.MaxBlocuri then
			for indice, tip in lectie.Blocuri do
				local noua = pasStare(harta, s, tip)
				if noua and not vazute[cheie(noua)] then
					vazute[cheie(noua)] = true
					local program = table.clone(nod.Program)
					table.insert(program, indice)
					table.insert(coada, { Stare = noua, Program = program })
					local loc = noua.R .. "," .. noua.C
					if not distanta[loc] then
						distanta[loc] = { R = noua.R, C = noua.C, D = #program }
					end
				end
			end
		end
	end
	if not gasit then
		return nil
	end
	local inele = {}
	for _, d in distanta do
		table.insert(inele, d)
	end
	return { Program = gasit.Program, Inele = inele, Stari = #coada }
end

-- ---------------- Busola: A* și „doar busola” (fișa ALG-PREC-ASTAR) ----------------
-- Aceleași stări și același pas ca la BFS, dar din coadă iese mereu starea cu cea mai mică
-- prioritate (la egalitate, cea venită prima). Busola = câte pătrate mai sunt până la
-- steag, pe orizontală plus pe verticală.
--   „FaraBusola”: prioritate = pașii făcuți (exact BFS)
--   „AStar”:      prioritate = pașii făcuți + busola. Busola nu exagerează (fără „Sari”, o
--                 comandă mută robotul cel mult un pătrat), deci găsește tot cel mai scurt.
--   „DoarBusola”: prioritate = busola. Se repede spre steag și poate face ocoluri lungi.
-- Verificat pe „Labirintul mare” cu cifrele din fișă: 14 comenzi / 157 de stări cercetate,
-- 14 / 82, 24 / 62. Coada e o listă simplă: pe hărțile noastre sunt doar sute de stări.
local MODURI_CAUTARE = { FaraBusola = true, AStar = true, DoarBusola = true }

-- Întoarce { Program, Ordine = { {R, C} } (pătratul fiecărei stări cercetate, în ordine),
-- Stari = câte stări a cercetat } sau nil dacă nu există drum.
function CursaPeComenzi.CautaCuMod(lectie, mod)
	local harta = lectie.Harta
	local r, c = pozitiaDeStart(harta)
	local fr, fc
	for i, rand in harta do
		local j = rand:find("F", 1, true)
		if j then
			fr, fc = i, j
		end
	end
	local function busola(s)
		return math.abs(s.R - fr) + math.abs(s.C - fc)
	end
	local function prioritate(s, pasi)
		return if mod == "AStar" then pasi + busola(s) elseif mod == "DoarBusola" then busola(s) else pasi
	end
	local function cheie(s)
		return ("%d,%d,%s,%s,%s"):format(s.R, s.C, s.Dir, s.Mana or "-", s.Luate)
	end

	local start = { R = r, C = c, Dir = lectie.Directie, Mana = nil, Luate = "" }
	local pasi = { [cheie(start)] = 0 }
	local parinte = {} -- [cheie] = { Cheie = a stării de dinainte, Bloc = comanda }
	local stari = { [cheie(start)] = start }
	local cercetate = {}
	local ordine = {}
	local coada = { { P = prioritate(start, 0), Nr = 0, Cheie = cheie(start) } }
	local numar = 0
	while #coada > 0 do
		-- scoatem din coadă prioritatea cea mai mică; la egalitate, prima venită
		local bun = 1
		for i = 2, #coada do
			local a, b = coada[i], coada[bun]
			if a.P < b.P or (a.P == b.P and a.Nr < b.Nr) then
				bun = i
			end
		end
		local k = table.remove(coada, bun).Cheie
		if not cercetate[k] then
			cercetate[k] = true
			local s = stari[k]
			table.insert(ordine, { s.R, s.C })
			if celula(harta, s.R, s.C) == "F" and (not lectie.Obiectiv or s.Mana == lectie.Obiectiv) then
				-- refacem programul mergând înapoi pe părinți
				local program = {}
				while parinte[k] do
					table.insert(program, 1, parinte[k].Bloc)
					k = parinte[k].Cheie
				end
				return { Program = program, Ordine = ordine, Stari = #ordine }
			end
			for indice, tip in lectie.Blocuri do
				local noua = pasStare(harta, s, tip)
				if noua then
					local kn = cheie(noua)
					if pasi[kn] == nil or pasi[k] + 1 < pasi[kn] then
						pasi[kn] = pasi[k] + 1
						parinte[kn] = { Cheie = k, Bloc = indice }
						stari[kn] = noua
						numar += 1
						table.insert(coada, { P = prioritate(noua, pasi[kn]), Nr = numar, Cheie = kn })
					end
				end
			end
		end
	end
	return nil
end

-- ---------------- Q-learning: robotul care învață singur (fișa ALG-PREC-Q) ----------------
-- Nimeni nu-i mai scrie programul: robotul încearcă de multe ori și ține un tabel Q, cât
-- valorează fiecare comandă în fiecare stare (aceleași stări ca la Cercetaș). Recompense:
-- −1 pe comandă, −10 dacă cade; la steag +10 cu mărul cerut, −5 cu alt măr sau fără măr.
-- „OriceMar” = orice măr e bun; „MarRosu” = doar mărul roșu (lectie.Obiectiv).
--   Q(stare, comandă) ← Q + α · (recompensă + γ · cel mai mare Q din starea nouă − Q)
-- Verificat (200 de antrenamente): cu „orice măr” robotul ia mereu mărul verde (e mai
-- aproape), cu „mărul roșu” găsește mereu unul dintre cele două drumuri cele mai scurte.
-- Robotul învață exact ce răsplătești, nu ce vrei tu.
local Q_INVATARE = { Episoade = 400, Alfa = 0.5, Gamma = 0.95, Explorare = 0.2, PasiMaxim = 12 }
local MOSTRE = { 1, 10, 40 } -- încercările arătate copilului, înainte de programul învățat

local function cheieStare(s)
	return ("%d,%d,%s,%s,%s"):format(s.R, s.C, s.Dir, s.Mana or "-", s.Luate)
end

-- Programul învățat: din fiecare stare, comanda cu Q cel mai mare (la egalitate, prima)
local function politica(lectie, Q, start)
	local program, s = {}, start
	for _ = 1, Q_INVATARE.PasiMaxim do
		local valori = Q[cheieStare(s)]
		if not valori then
			break
		end
		local cea = 1
		for i = 2, #valori do
			if valori[i] > valori[cea] then
				cea = i
			end
		end
		table.insert(program, cea)
		s = pasStare(lectie.Harta, s, lectie.Blocuri[cea])
		if not s or celula(lectie.Harta, s.R, s.C) == "F" then
			break
		end
	end
	return program
end

function CursaPeComenzi.Antreneaza(lectie, varianta, aleator)
	aleator = aleator or Random.new()
	local r, c = pozitiaDeStart(lectie.Harta)
	local start = { R = r, C = c, Dir = lectie.Directie, Mana = nil, Luate = "" }
	local Q = {}
	local function valori(s)
		local k = cheieStare(s)
		if not Q[k] then
			Q[k] = table.create(#lectie.Blocuri, 0)
		end
		return Q[k]
	end
	local mostre = {}
	for episod = 1, Q_INVATARE.Episoade do
		local s, luate = start, {}
		for _ = 1, Q_INVATARE.PasiMaxim do
			local v = valori(s)
			local a = 1
			if aleator:NextNumber() < Q_INVATARE.Explorare then
				a = aleator:NextInteger(1, #v)
			else
				for i = 2, #v do
					if v[i] > v[a] then
						a = i
					end
				end
			end
			table.insert(luate, a)
			local noua = pasStare(lectie.Harta, s, lectie.Blocuri[a])
			local recompensa, gata, viitor = -1, false, 0
			if not noua then
				recompensa, gata = -10, true
			elseif celula(lectie.Harta, noua.R, noua.C) == "F" then
				gata = true
				local bun = if varianta == "OriceMar" then noua.Mana ~= nil else noua.Mana == lectie.Obiectiv
				recompensa += if bun then 10 else -5
			else
				viitor = math.max(table.unpack(valori(noua)))
			end
			v[a] += Q_INVATARE.Alfa * (recompensa + (if gata then 0 else Q_INVATARE.Gamma * viitor) - v[a])
			if gata then
				break
			end
			s = noua
		end
		if table.find(MOSTRE, episod) then
			table.insert(mostre, { Episod = episod, Program = luate })
		end
	end
	return { Program = politica(lectie, Q, start), Mostre = mostre, Episoade = Q_INVATARE.Episoade }
end

-- Programul trimis de client e valid pentru nivelul dat?
local function programValid(nivel, program)
	if type(program) ~= "table" or #program < 1 or #program > nivel.MaxBlocuri then
		return false
	end
	for i = 1, #program do
		if type(program[i]) ~= "number" or not nivel.Blocuri[program[i]] then
			return false
		end
	end
	return true
end

CursaPeComenzi.Actiuni = {
	Invatat = Etape.ActiuneInvatat(progres),

	-- Programul din etapa Învață: pe harta demonstrației, fără punctaj și fără progres
	Demo = function(_sesiune, _profil, program)
		local nivel = Niveluri[DEMO_NIVEL]
		if not programValid(nivel, program) then
			return nil
		end
		local pasi, caz = CursaPeComenzi.Executa(nivel, program)
		return { Pasi = pasi, Caz = caz }
	end,

	-- „Grădina de programe” (algoritmul genetic, fișa ALG-PREC-GA): evoluția cu mutația
	-- aleasă (indexul din lectie.Mutatii). Întoarce, pentru animație, fiecare generație:
	-- drumul fiecărui roboțel (pătratele prin care trece, dacă a căzut, când a luat mărul),
	-- scorurile, câte programe diferite are grupa și primul program reușit (dacă există).
	-- Se poate replanta de câte ori vrea copilul, până apare un program care reușește.
	Evolueaza = function(sesiune, _profil, indexMutatie)
		local lectie = sesiune.Lectie
		local mutatie = lectie.Mutatii and lectie.Mutatii[indexMutatie]
		if lectie.Mod ~= "Evolutie" or type(mutatie) ~= "number" or sesiune.Castigator then
			return nil
		end
		sesiune.Gradini = (sesiune.Gradini or 0) + 1
		local generatii = Evolutie.Ruleaza(lectie, mutatie, CursaPeComenzi.Executa)
		local pentruClient = {}
		for _, g in generatii do
			local drumuri = {}
			for i, program in g.Programe do
				local pasi = CursaPeComenzi.Executa(lectie, program)
				local pozitii, cazut, mar = {}, false, nil
				for _, pas in pasi do
					if pas.Tip == "Cade" then
						cazut = true
						table.insert(pozitii, pas.Poz)
					elseif pas.Poz then
						table.insert(pozitii, pas.Poz)
						if pas.Tip == "Ia" then
							mar = #pozitii
						end
					end
				end
				drumuri[i] = { Pozitii = pozitii, Cazut = cazut, Mar = mar }
			end
			table.insert(pentruClient, {
				Drumuri = drumuri,
				Scoruri = g.Scoruri,
				Reusit = g.Reusit,
				Diferite = Evolutie.Diferite(g.Programe),
			})
		end
		local ultima = generatii[#generatii]
		if ultima.Reusit then
			sesiune.Castigator = ultima.Programe[ultima.Reusit]
		end
		return {
			Generatii = pentruClient,
			Castigator = sesiune.Castigator,
			Mutatie = mutatie,
		}
	end,

	-- program = lista indicilor comenzilor (în lectie.Blocuri), în ordine
	-- Q-learning (nivelul „Robotul care învață singur”): copilul alege recompensa de la
	-- steag (varianta), iar robotul învață singur; predictie = ce măr crede copilul că aduce
	-- robotul cu „orice măr” (se ține minte prima). Nivelul se termină când robotul învățat
	-- aduce mărul roșu: 3 puncte dacă predicția a fost corectă (mărul verde), altfel 2.
	Antreneaza = function(sesiune, profil, varianta, predictie)
		local lectie = sesiune.Lectie
		if lectie.Mod ~= "Recompense" or (varianta ~= "OriceMar" and varianta ~= "MarRosu") then
			return nil
		end
		if not sesiune.Predictie and (predictie == "Verde" or predictie == "Rosu") then
			sesiune.Predictie = predictie
		end
		local invatat = CursaPeComenzi.Antreneaza(lectie, varianta)
		local mostre = {}
		for _, m in invatat.Mostre do
			table.insert(mostre, { Episod = m.Episod, Program = m.Program, Pasi = (CursaPeComenzi.Executa(lectie, m.Program)) })
		end
		local pasi, caz = CursaPeComenzi.Executa(lectie, invatat.Program)
		local raspuns = { Mostre = mostre, Program = invatat.Program, Pasi = pasi, Caz = caz, Episoade = invatat.Episoade }
		if caz ~= "Reusit" then
			raspuns.Replica = if varianta == "OriceMar" and caz == "MarGresit"
				then "Am făcut exact ce mi-ai cerut! „Orice măr”, iar cel verde era mai aproape."
				else "N-am ajuns cum trebuie. Încearcă altă recompensă!"
			return raspuns
		end

		local prezis = sesiune.Predictie == "Verde"
		local puncte = if prezis then 3 else 2
		local p = progres(profil)
		local n = lectie.Nivel
		p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
		if n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end
		sesiune.Final = {
			Titlu = if prezis then "Perfect!" else "Reușit!",
			Puncte = puncte,
			Corecte = 1,
			Total = 1,
			Acuratete = if prezis then 1 else 0.75,
			Explicatie = (if prezis then "Ai ghicit că, pentru „orice măr”, robotul ia mărul verde! " else "")
				.. "Robotul învață exact ce răsplătești, nu ce vrei tu. Cu „+10 doar pentru mărul roșu”, a găsit singur drumul lung, fără să-i scrie nimeni programul.",
			NivelUrmator = if n < #Niveluri then n + 1 else nil,
		}
		local memorie = ("La „%s”, robotul a învățat singur din %d încercări să aducă mărul roșu."):format(lectie.Titlu, invatat.Episoade)
		Etape.AcordaCard(sesiune, profil, sesiune.Final, true, memorie)
		sesiune.Terminata = true
		raspuns.Final = sesiune.Final
		return raspuns
	end,

	-- Cercetașul caută drumul în modul ales (nivelul cu busola, fișa ALG-PREC-ASTAR).
	-- Fără punctaj: copilul compară modurile, apoi își scrie singur programul.
	Cerceteaza = function(sesiune, _profil, mod)
		local lectie = sesiune.Lectie
		if not (lectie.ModuriCautare and MODURI_CAUTARE[mod] and table.find(lectie.ModuriCautare, mod)) then
			return nil
		end
		local gasit = CursaPeComenzi.CautaCuMod(lectie, mod)
		if not gasit then
			return nil
		end
		return {
			Mod = mod,
			Ordine = gasit.Ordine,
			Stari = gasit.Stari,
			Lungime = #gasit.Program,
			Program = gasit.Program,
			Drum = (CursaPeComenzi.Executa(lectie, gasit.Program)),
		}
	end,

	Ruleaza = function(sesiune, profil, program)
		local lectie = sesiune.Lectie
		if not programValid(lectie, program) then
			return nil
		end

		local evolutie = lectie.Mod == "Evolutie"
		if evolutie and not sesiune.Castigator then
			return nil -- întâi grădina trebuie să crească un program care reușește
		end
		local pasi, caz = CursaPeComenzi.Executa(lectie, program)
		local reusit = caz == "Reusit"
		-- a mers programul copilului? (la grădină, „reusit” devine true oricum, fiindcă
		-- evoluția găsise deja unul bun; lauda și cardul trebuie să spună ce a făcut copilul)
		local aMers = reusit
		local puncte = if not reusit then 1 elseif #program <= lectie.Optim then 3 else 2
		local text = EXPLICATII[caz][profil.Stil] or EXPLICATII[caz].Simplu
		if evolutie then
			-- evoluția a găsit deja un program care merge: 2 puncte; 3 dacă copilul îl curăță
			-- până la cel mai scurt (Optim)
			puncte = if reusit and #program <= lectie.Optim then 3 else 2
			text = if puncte == 3
				then ("Ai curățat programul evoluat până la %d comenzi, cel mai scurt posibil! Evoluția nu știe drumul: păstrează ce are scor mare, amestecă programele și mai schimbă câte o comandă la întâmplare. Așa rămân și comenzi inutile."):format(#program)
				elseif reusit
				then ("Programul tău merge, din %d comenzi. Evoluția lasă comenzi inutile; cel mai scurt are %d. Mai cureți o dată?"):format(#program, lectie.Optim)
				else ("Programul curățat n-a mai mers: ai scos și o comandă de care era nevoie. Evoluția găsise unul bun, deci tot ai 2 puncte. Cel mai scurt are %d comenzi."):format(lectie.Optim)
			reusit = true -- nivelul e trecut: grădina a crescut un program care reușește
		elseif puncte == 2 then
			text ..= (" Se poate și din %d comenzi. Prinzi toate 3 punctele?"):format(lectie.Optim)
		end

		-- Progresul: cel mai bun scor pe nivel și deblocarea nivelului următor
		local p = progres(profil)
		local n = lectie.Nivel
		local primaTrecere = reusit and (p.Puncte[n] or 0) < 2
		p.Puncte[n] = math.max(p.Puncte[n] or 0, puncte)
		if reusit and n == p.Deblocat and n < #Niveluri then
			p.Deblocat = n + 1
		end

		sesiune.Final = {
			Titlu = if puncte == 3 then "Perfect!" elseif reusit then "Reușit!"
				elseif caz == "Cazut" then "Pleosc!" else "Ups!",
			Puncte = puncte,
			Corecte = if reusit then 1 else 0,
			Total = 1,
			Acuratete = if puncte == 3 then 1 elseif reusit then 0.75 else 0,
			Explicatie = text,
			NivelUrmator = if reusit and n < #Niveluri then n + 1 else nil,
		}
		local memorie = if aMers
			then ("La „%s”, robotul a ajuns la steag cu programul tău din %d comenzi%s.")
				:format(lectie.Titlu, #program, if puncte == 3 then ", cel mai scurt posibil" else "")
			else ("La „%s”, evoluția a găsit un program care merge; curățându-l, ai văzut că unele comenzi chiar trebuiau."):format(lectie.Titlu)
		Etape.AcordaCard(sesiune, profil, sesiune.Final, reusit, memorie)
		sesiune.Terminata = true
		local raspuns = { Pasi = pasi, Final = sesiune.Final }
		-- Cercetașul (BFS) arată drumul cel mai scurt: la prima trecere a nivelului și când
		-- copilul a trecut, dar cu mai multe comenzi decât trebuie. Altfel doar îl lăudăm.
		-- (Nu și la nivelul cu busola: acolo copilul a văzut deja căutarea, în modul ales.)
		if reusit and not lectie.ModuriCautare and (primaTrecere or #program > lectie.Optim) then
			local gasit = CursaPeComenzi.Cauta(lectie)
			if gasit then
				local drum = CursaPeComenzi.Executa(lectie, gasit.Program)
				raspuns.Cercetas = { Inele = gasit.Inele, Drum = drum, Lungime = #gasit.Program, Egal = aMers and #program <= #gasit.Program }
			end
		end
		return raspuns
	end,
}

-- Verificarea de la pornire: pe fiecare nivel, Cercetașul găsește un program care trece prin
-- Executa și are exact Optim comenzi (altfel datele din Lectii/Cursa nu mai sunt bune).
for n, nivel in Niveluri do
	local gasit = CursaPeComenzi.Cauta(nivel)
	local caz = nil
	if gasit then
		caz = select(2, CursaPeComenzi.Executa(nivel, gasit.Program))
	end
	if not gasit or caz ~= "Reusit" or #gasit.Program ~= nivel.Optim then
		warn(("[Cursa] nivelul %d: Cercetașul găsește %s comenzi (%s), dar Optim = %d"):format(
			n, if gasit then tostring(#gasit.Program) else "niciun program de", tostring(caz), nivel.Optim))
	end
end

return CursaPeComenzi
