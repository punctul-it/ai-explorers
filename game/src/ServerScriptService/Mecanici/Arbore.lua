-- Arborele de decizie (fișa ALG-SCAN-TREE): al doilea „creier” al robotului din Scan Lab,
-- lângă kNN (Mecanici/Robot). Învață din același sac, dar își face reguli: întrebări cu
-- da sau nu („Are codiță?”, „E rotund?”), alese singur din exemple. Algoritmul e ID3
-- (Ross Quinlan, 1979–1986), cu întrebări da/nu:
--   dacă toate exemplele au același răspuns (sau nu mai are voie la întrebări): frunză
--   altfel alege întrebarea cu cel mai mare câștig de informație (entropia lui Shannon),
--   adică cea care lasă două grupuri cât mai „curate”, și continuă pe fiecare grup.
-- La egalitate câștigă prima întrebare din INTREBARI (culoare, formă, codiță), ca arborele
-- să fie mereu același: la sacul „3 mere roșii și o minge verde”, „E roșu?” și „Are
-- codiță?” despart la fel de bine, iar robotul o alege pe prima (greșit, pe val).
-- Verificat cu tabelul din fișă (sacii A–D: 3/5, 5/5, 1/5, 4/5 pe valul nivelului 3).
-- Același arbore merge și în Brain Gym (fișa ALG-BRAIN-TREE), pe ascunzători: acolo
-- întrebările sunt despre tip, culoare și mărime (Arbore.IntrebariLocuri), iar exemplele
-- „nu” sunt steagurile puse de copil.

local Arbore = {}

-- Întrebările posibile, în ordinea de la egalitate. Trasatura = câmp din Robot.Trasaturi.
local INTREBARI = {
	{ Trasatura = "Culoare", Valoare = "Rosu", Text = "E roșu?" },
	{ Trasatura = "Culoare", Valoare = "Verde", Text = "E verde?" },
	{ Trasatura = "Culoare", Valoare = "Galben", Text = "E galben?" },
	{ Trasatura = "Culoare", Valoare = "Albastru", Text = "E albastru?" },
	{ Trasatura = "Forma", Valoare = "rotund", Text = "E rotund?" },
	{ Trasatura = "Forma", Valoare = "para", Text = "Are formă de pară?" },
	{ Trasatura = "Forma", Valoare = "lung", Text = "E lung?" },
	{ Trasatura = "Codita", Valoare = true, Text = "Are codiță?" },
}

-- Întrebările despre ascunzătorile din Brain Gym (Lectii/Ascunzatori), în ordinea de la
-- egalitate: întâi tipul, apoi culoarea, apoi mărimea (ca în fișa ALG-BRAIN-TREE)
Arbore.IntrebariLocuri = {
	{ Trasatura = "Tip", Valoare = "Butoi", Text = "E butoi?" },
	{ Trasatura = "Tip", Valoare = "Cutie", Text = "E cutie?" },
	{ Trasatura = "Tip", Valoare = "Tufa", Text = "E tufă?" },
	{ Trasatura = "Culoare", Valoare = "Rosu", Text = "E roșu?" },
	{ Trasatura = "Culoare", Valoare = "Albastru", Text = "E albastru?" },
	{ Trasatura = "Culoare", Valoare = "Verde", Text = "E verde?" },
	{ Trasatura = "Culoare", Valoare = "Galben", Text = "E galben?" },
	{ Trasatura = "Marime", Valoare = "Mare", Text = "E mare?" },
}

-- Entropia unui grup de exemple (0 = toate la fel, 1 = jumătate-jumătate)
local function entropie(exemple)
	local n = #exemple
	if n == 0 then
		return 0
	end
	local da = 0
	for _, e in exemple do
		if e.Da then
			da += 1
		end
	end
	local h = 0
	for _, k in { da, n - da } do
		if k > 0 then
			h -= k / n * math.log(k / n, 2)
		end
	end
	return h
end

local function frunza(exemple)
	local da = 0
	for _, e in exemple do
		if e.Da then
			da += 1
		end
	end
	local nu = #exemple - da
	return { Frunza = if da > nu then "Da" elseif nu > da then "Nu" else "NuStiu" }
end

-- exemple = { { Trasaturi = {...}, Da = bool } }; maxIntrebari = câte întrebări poate pune
-- pe un drum (nil = oricâte); intrebari = lista de întrebări (nil = cele din Scan Lab).
-- Un nod: { Intrebare, Text, Castig, Curata (0–1: cât din amestecul grupului a despărțit),
-- Da = nod, Nu = nod } sau { Frunza = "Da"/"Nu"/"NuStiu" }.
function Arbore.Construieste(exemple, maxIntrebari, intrebari)
	intrebari = intrebari or INTREBARI
	local h = entropie(exemple)
	if h == 0 or maxIntrebari == 0 then
		return frunza(exemple)
	end
	local bun, castigBun, grupe = nil, 1e-9, nil
	for _, q in intrebari do
		local da, nu = {}, {}
		for _, e in exemple do
			table.insert(if e.Trasaturi[q.Trasatura] == q.Valoare then da else nu, e)
		end
		if #da > 0 and #nu > 0 then
			local castig = h - #da / #exemple * entropie(da) - #nu / #exemple * entropie(nu)
			if castig > castigBun + 1e-9 then -- strict mai mare: la egalitate rămâne prima
				bun, castigBun, grupe = q, castig, { da, nu }
			end
		end
	end
	if not bun then
		return frunza(exemple) -- exemplele nu se pot despărți (aceleași trăsături)
	end
	local rest = if maxIntrebari then maxIntrebari - 1 else nil
	return {
		Intrebare = bun,
		Text = bun.Text,
		Castig = castigBun,
		Curata = castigBun / h,
		Da = Arbore.Construieste(grupe[1], rest, intrebari),
		Nu = Arbore.Construieste(grupe[2], rest, intrebari),
	}
end

-- Trece un obiect prin arbore: întoarce răspunsul și drumul ({ Text, Raspuns = bool })
function Arbore.Clasifica(arbore, trasaturi)
	local drum = {}
	local nod = arbore
	while not nod.Frunza do
		local da = trasaturi[nod.Intrebare.Trasatura] == nod.Intrebare.Valoare
		table.insert(drum, { Text = nod.Text, Raspuns = da })
		nod = if da then nod.Da else nod.Nu
	end
	return nod.Frunza, drum
end

-- Arborele pentru client, fără exemple: { Text, Curata, Da, Nu } sau { Frunza }
function Arbore.Pentru(arbore)
	if arbore.Frunza then
		return { Frunza = arbore.Frunza }
	end
	return { Text = arbore.Text, Curata = arbore.Curata, Da = Arbore.Pentru(arbore.Da), Nu = Arbore.Pentru(arbore.Nu) }
end

return Arbore
