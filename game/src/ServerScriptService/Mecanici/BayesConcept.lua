-- Creierul Bayes pentru Brain Gym (fișa ALG-BRAIN-BAYES, „Harta de căldură”).
-- În loc de o singură regulă (Find-S), robotul ține minte TOATE regulile posibile:
-- tip (Butoi, Cutie, Tufa sau „orice”) × culoare (4 sau „orice”) × mărime (2 sau „orice”)
-- = 60 de reguli, fiecare cu o probabilitate. După fiecare ascundere, regulile care nu se
-- potrivesc dispar, iar dintre cele rămase cresc mai mult cele strâmte: ar fi o coincidență
-- prea mare să te ascunzi mereu doar acolo dacă regula ar fi largă („principiul mărimii”):
--   P(regulă | ascunderi) ∝ (1 / câte locuri de antrenament respectă regula) ^ ascunderi
-- La test, „căldura” unui loc = suma probabilităților regulilor pe care le respectă;
-- robotul caută întâi unde e cel mai cald (la egalitate, în ordinea locurilor).
-- Verificat pe nivelul 2 cu cifrele din fișă: după un butoi verde mare, „butoaie verzi
-- mari” 18%, „butoaie verzi” 18%, „butoaie mari” 14%, „butoaie” 11%.

local BayesConcept = {}

local TIPURI = { "Butoi", "Cutie", "Tufa", false } -- false = „orice”
local CULORI = { "Rosu", "Albastru", "Verde", "Galben", false }
local MARIMI = { "Mare", "Mic", false }

-- Toate cele 60 de reguli, ca tabele { Tip?, Culoare?, Marime? } (lipsă = orice)
local REGULI = {}
for _, t in TIPURI do
	for _, c in CULORI do
		for _, m in MARIMI do
			table.insert(REGULI, { Tip = t or nil, Culoare = c or nil, Marime = m or nil })
		end
	end
end
BayesConcept.Reguli = REGULI

local function respecta(regula, loc)
	return (not regula.Tip or regula.Tip == loc.Tip)
		and (not regula.Culoare or regula.Culoare == loc.Culoare)
		and (not regula.Marime or regula.Marime == loc.Marime)
end

-- Probabilitatea fiecărei reguli (aceeași ordine ca REGULI), după ascunderile „exemple”,
-- pe terenul de antrenament „locuri”. Fără ascunderi, toate regulile au aceeași șansă.
function BayesConcept.Posterior(locuri, exemple)
	local ponderi, suma = {}, 0
	for i, regula in REGULI do
		local cate = 0
		for _, loc in locuri do
			if respecta(regula, loc) then
				cate += 1
			end
		end
		local p = if cate > 0 then 1 else 0
		for _, e in exemple do
			if p == 0 then
				break
			end
			p = if respecta(regula, e) then p / cate else 0
		end
		ponderi[i] = p
		suma += p
	end
	for i in ponderi do
		ponderi[i] = if suma > 0 then ponderi[i] / suma else 0
	end
	return ponderi
end

-- Primele „n” reguli, cele mai probabile: { { Regula, P } }
function BayesConcept.Top(posterior, n)
	local lista = {}
	for i, p in posterior do
		if p > 0 then
			table.insert(lista, { Regula = REGULI[i], P = p, Index = i })
		end
	end
	table.sort(lista, function(a, b)
		if math.abs(a.P - b.P) > 1e-9 then
			return a.P > b.P
		end
		return a.Index < b.Index
	end)
	local top = {}
	for i = 1, math.min(n, #lista) do
		top[i] = lista[i]
	end
	return top
end

-- „Căldura” fiecărui loc: cât de probabil e că regula copilului îl permite (0–1)
function BayesConcept.Caldura(posterior, locuri)
	local caldura = {}
	for j, loc in locuri do
		local s = 0
		for i, regula in REGULI do
			if respecta(regula, loc) then
				s += posterior[i]
			end
		end
		caldura[j] = s
	end
	return caldura
end

-- Ordinea de căutare: întâi locul cel mai cald; la egalitate, în ordinea locurilor
function BayesConcept.Ordine(posterior, locuri)
	local caldura = BayesConcept.Caldura(posterior, locuri)
	local ordine = {}
	for j in locuri do
		table.insert(ordine, j)
	end
	table.sort(ordine, function(a, b)
		if math.abs(caldura[a] - caldura[b]) > 1e-9 then
			return caldura[a] > caldura[b]
		end
		return a < b
	end)
	return ordine, caldura
end

return BayesConcept
