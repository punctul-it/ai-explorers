-- „Creierul” robotului, comun tuturor mecanicilor de clasificare: robotul răspunde
-- ca cel mai asemănător exemplu din antrenare. Totul se calculează prin cod (cap. 5).

local Obiecte = require(script.Parent.Parent.Lectii.Obiecte)

-- Forma de masculin/neutru și de feminin a fiecărei culori
local NUME_CULORI = {
	Rosu = { "roșu", "roșie" },
	Verde = { "verde", "verde" },
	Galben = { "galben", "galbenă" },
	Albastru = { "albastru", "albastră" },
}

local Robot = {}

local function trasaturi(obiect)
	local t = { Culoare = obiect.Culoare }
	for nume, valoare in Obiecte[obiect.Tip].Trasaturi do
		t[nume] = valoare
	end
	-- un obiect poate avea codița schimbată (lipită sau acoperită cu un abțibild), fără să
	-- devină alt lucru: așa se fac exemplele adversariale din Scan Lab (fișa ALG-SCAN-ADV)
	if obiect.Codita ~= nil then
		t.Codita = obiect.Codita
	end
	return t
end

-- Trăsăturile văzute de robot (folosite și de arborele de decizie, Mecanici/Arbore)
Robot.Trasaturi = trasaturi

local function distanta(a, b)
	local d = 0
	for nume, valoare in a do
		if b[nume] ~= valoare then
			d += 1
		end
	end
	return d
end

-- „un măr roșu”, „o pară galbenă”
function Robot.Denumire(obiect)
	local tip = Obiecte[obiect.Tip]
	local gen = if tip.Feminin then 2 else 1
	return ("%s %s %s"):format(if tip.Feminin then "o" else "un", tip.Nume, NUME_CULORI[obiect.Culoare][gen])
end

-- Dacă mai multe exemple sunt la fel de asemănătoare, votează; la vot egal robotul nu știe.
-- Întoarce „Da”, „Nu” sau „NuStiu” și exemplul care l-a convins, apoi (pentru a-i arăta
-- copilului metoda) vecinii, câte trăsături diferă la ei și voturile Da / Nu.
-- Algoritmul e k-Nearest Neighbors (fișa ALG-SCAN-KNN), cu distanța Hamming (câte
-- trăsături diferă), iar „vecinii” sunt toate exemplele de pe inelul cel mai apropiat.
function Robot.Clasifica(antrenare, obiect)
	local t = trasaturi(obiect)
	local minim, apropiate = math.huge, {}
	for _, exemplu in antrenare do
		local d = distanta(t, trasaturi(exemplu))
		if d < minim then
			minim, apropiate = d, { exemplu }
		elseif d == minim then
			table.insert(apropiate, exemplu)
		end
	end

	local voturiDa = 0
	for _, exemplu in apropiate do
		if exemplu.Da then
			voturiDa += 1
		end
	end
	local voturiNu = #apropiate - voturiDa
	if voturiDa == voturiNu then
		return "NuStiu", nil, apropiate, minim, voturiDa, voturiNu
	end
	local castigator = voturiDa > voturiNu
	for _, exemplu in apropiate do
		if exemplu.Da == castigator then
			return (if castigator then "Da" else "Nu"), exemplu, apropiate, minim, voturiDa, voturiNu
		end
	end
end

return Robot
