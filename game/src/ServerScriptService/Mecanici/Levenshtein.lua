-- Distanța Levenshtein (fișa ALG-SHIELD-LEV): cel mai mic număr de pași care transformă
-- un cuvânt în altul, unde un pas = schimbi, adaugi sau ștergi o literă. Vladimir
-- Levenshtein, 1965. Folosită în Shield Base de filtrul „Seamănă”: un site la 1–2 pași de
-- unul cunoscut e un geamăn fals (sc0ala-mea.ro în loc de scoala-mea.ro).
--
-- Se calculează într-un tabel: literele lui a pe rânduri, ale lui b pe coloane;
-- d[i][j] = distanța dintre primele i litere din a și primele j din b.
-- Lucrează pe octeți: domeniile din joc sunt doar litere fără diacritice, cifre, „-” și „.”.

local Levenshtein = {}

local function tabel(a, b)
	local d = {}
	for i = 0, #a do
		d[i] = { [0] = i } -- de la primele i litere la „”: i ștergeri
	end
	for j = 0, #b do
		d[0][j] = j -- de la „” la primele j litere: j adăugări
	end
	for i = 1, #a do
		for j = 1, #b do
			local diferit = if a:sub(i, i) == b:sub(j, j) then 0 else 1
			d[i][j] = math.min(
				d[i - 1][j] + 1, -- șterge litera din a
				d[i][j - 1] + 1, -- adaugă litera din b
				d[i - 1][j - 1] + diferit -- schimbă litera (sau nimic, dacă e la fel)
			)
		end
	end
	return d
end

function Levenshtein.Distanta(a, b)
	return tabel(a, b)[#a][#b]
end

-- Ce litere din a nu se potrivesc cu b, pe drumul cel mai scurt prin tabel (de la coadă
-- spre început): întoarce lista pozițiilor din a schimbate sau în plus, ca să le
-- colorăm pe ecran. Literele lipsă (ștergerile din b) nu au poziție în a.
function Levenshtein.LitereDiferite(a, b)
	local d = tabel(a, b)
	local diferite = {}
	local i, j = #a, #b
	while i > 0 or j > 0 do
		if i > 0 and j > 0 and d[i][j] == d[i - 1][j - 1] and a:sub(i, i) == b:sub(j, j) then
			i, j = i - 1, j - 1 -- aceeași literă
		elseif i > 0 and j > 0 and d[i][j] == d[i - 1][j - 1] + 1 then
			table.insert(diferite, 1, i) -- literă schimbată
			i, j = i - 1, j - 1
		elseif i > 0 and d[i][j] == d[i - 1][j] + 1 then
			table.insert(diferite, 1, i) -- literă în plus în a
			i -= 1
		else
			j -= 1 -- literă care lipsește din a
		end
	end
	return diferite
end

-- Cel mai apropiat cuvânt din listă: întoarce cuvântul și distanța
function Levenshtein.CelMaiApropiat(cuvant, lista)
	local bun, minim = nil, math.huge
	for _, c in lista do
		local d = Levenshtein.Distanta(cuvant, c)
		if d < minim then
			bun, minim = c, d
		end
	end
	return bun, minim
end

return Levenshtein
