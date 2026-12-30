-- Algoritmul genetic (fișa ALG-PREC-GA, Precision Track nivelul 9 „Grădina de programe”).
-- John Holland, 1975: o grupă (populație) de programe la întâmplare; fiecare primește un
-- scor; cele mai bune au „copii”. Fără să știe drumul, evoluția păstrează ce are scor mare,
-- amestecă programele și mai schimbă câte o comandă la întâmplare (mutația).
--   scor = 100 dacă robotul ajunge la steag cu mărul cerut; altfel
--          20 − 3 × (pătrate până la steag) + 10 dacă are mărul − 10 dacă a căzut
--          (la cădere contează pătratul de dinainte)
--   la fiecare generație: cele mai bune 2 programe trec neschimbate (elitism); restul sunt
--   copii: fiecare părinte se alege din 2 programe la întâmplare (turneu: câștigă scorul
--   mai mare); părinții se taie în același loc și se lipesc (încrucișare); apoi fiecare
--   comandă a copilului se schimbă la întâmplare cu probabilitatea „mutație”.
-- Programul se rulează cu aceleași reguli ca programele copilului (CursaPeComenzi.Executa).
-- Cifrele de reușită sunt în Lectii/Cursa, la nivel (simulate cu Evolutie.Simuleaza).

local Evolutie = {}

local ELITA = 2

-- Distanța „în pătrate” (Manhattan) de la (r, c) până la steag
local function laSteag(harta, r, c)
	for i, rand in harta do
		local j = rand:find("F", 1, true)
		if j then
			return math.abs(i - r) + math.abs(j - c)
		end
	end
	return 0
end

-- Scorul unui program; executa = CursaPeComenzi.Executa (dat de cine cheamă, ca să nu
-- avem dependență circulară între module)
function Evolutie.Scor(lectie, program, executa)
	local pasi, caz = executa(lectie, program)
	if caz == "Reusit" then
		return 100, caz
	end
	local r, c
	for i, rand in lectie.Harta do
		local j = rand:find("S", 1, true)
		if j then
			r, c = i, j
		end
	end
	local cazut, mar = false, false
	for _, p in pasi do
		if p.Tip == "Cade" then
			cazut = true
		elseif p.Tip == "Ia" then
			mar = true
		elseif p.Poz then
			r, c = p.Poz[1], p.Poz[2]
		end
	end
	return 20 - 3 * laSteag(lectie.Harta, r, c) + (if mar then 10 else 0) - (if cazut then 10 else 0), caz
end

local function programAleator(lectie, rng)
	local p = {}
	for i = 1, lectie.Lungime do
		p[i] = rng:NextInteger(1, #lectie.Blocuri)
	end
	return p
end

-- O generație nouă din cea veche (programe + scoruri)
local function urmatoarea(lectie, programe, scoruri, mutatie, rng)
	local ordine = {}
	for i in programe do
		ordine[i] = i
	end
	table.sort(ordine, function(a, b)
		return scoruri[a] > scoruri[b] or (scoruri[a] == scoruri[b] and a < b)
	end)
	local noi, parinti = {}, {}
	for k = 1, ELITA do
		table.insert(noi, table.clone(programe[ordine[k]]))
		table.insert(parinti, { ordine[k] })
	end
	local function turneu()
		local a, b = rng:NextInteger(1, #programe), rng:NextInteger(1, #programe)
		return if scoruri[a] >= scoruri[b] then a else b
	end
	while #noi < #programe do
		local m, t = turneu(), turneu()
		local taietura = rng:NextInteger(1, lectie.Lungime - 1)
		local copil = {}
		for i = 1, lectie.Lungime do
			copil[i] = if i <= taietura then programe[m][i] else programe[t][i]
			if rng:NextNumber() < mutatie then
				copil[i] = rng:NextInteger(1, #lectie.Blocuri)
			end
		end
		table.insert(noi, copil)
		table.insert(parinti, { m, t })
	end
	return noi, parinti
end

-- Rulează evoluția până reușește un program sau până la lectie.Generatii generații.
-- Întoarce lista generațiilor: { Programe, Scoruri, Parinti (de unde vine fiecare, din
-- generația dinainte), Reusit = indexul primului program reușit sau nil }.
function Evolutie.Ruleaza(lectie, mutatie, executa, rng)
	rng = rng or Random.new()
	local programe = {}
	for i = 1, lectie.Populatie do
		programe[i] = programAleator(lectie, rng)
	end
	local generatii, parinti = {}, nil
	for _ = 1, lectie.Generatii do
		local scoruri, reusit = {}, nil
		for i, p in programe do
			scoruri[i] = Evolutie.Scor(lectie, p, executa)
			if not reusit and scoruri[i] >= 100 then
				reusit = i
			end
		end
		table.insert(generatii, { Programe = programe, Scoruri = scoruri, Parinti = parinti, Reusit = reusit })
		if reusit then
			break
		end
		programe, parinti = urmatoarea(lectie, programe, scoruri, mutatie, rng)
	end
	return generatii
end

-- Câte programe diferite are o generație (cu 0% mutație ajung să semene între ele)
function Evolutie.Diferite(programe)
	local vazute, n = {}, 0
	for _, p in programe do
		local cheie = table.concat(p, ",")
		if not vazute[cheie] then
			vazute[cheie] = true
			n += 1
		end
	end
	return n
end

-- Pentru verificarea nivelului: `jocuri` evoluții cu fiecare mutație. Întoarce, pentru
-- fiecare mutație, câte au reușit și mediana generațiilor până la reușită.
function Evolutie.Simuleaza(lectie, executa, jocuri, samanta)
	local rng = Random.new(samanta or 1)
	local rezultat = {}
	for _, mutatie in lectie.Mutatii do
		local reusite, gen = 0, {}
		for _ = 1, jocuri do
			local g = Evolutie.Ruleaza(lectie, mutatie, executa, rng)
			if g[#g].Reusit then
				reusite += 1
				table.insert(gen, #g)
			end
		end
		table.sort(gen)
		table.insert(rezultat, { Mutatie = mutatie, Reusite = reusite, Mediana = gen[math.max(1, math.ceil(#gen / 2))] })
	end
	return rezultat
end

return Evolutie
