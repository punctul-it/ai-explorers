-- AdaBoost (fișa ALG-BAL-ADA, Balance Park nivelurile 8 și 9). Yoav Freund și Robert
-- Schapire, 1995–1997: mai mulți „roboței slabi” (aici turnuri care verifică un singur semn:
-- coif, ochi roșii, antenă, armură) puși pe rând; fiecare turn nou se uită mai atent la
-- roboții la care au greșit cei dinainte, iar la final turnurile votează, fiecare cu vocea
-- câștigată. Un turn oprește roboții care au semnul lui.
--   greutate(robot) = 1 / numărul de roboți
--   pentru fiecare turn, pe rând:
--     eroare = suma greutăților roboților la care turnul greșește
--     vot = ln((1 − eroare) / eroare)            (eroare mică → vot mare; peste 1/2 → negativ)
--     roboții greșiți: greutate × (1 − eroare) / eroare; apoi greutățile se împart la sumă
--   la final: scor = voturile turnurilor care îl opresc − voturile celor care îl lasă;
--   dacă scor > 0, robotul e oprit
-- (forma din scikit-learn; Freund și Schapire folosesc jumătate din vot, decizia iese la fel).
-- Greșeală = inamic care trece sau prieten oprit. Verificat cu fișa: la nivelul 8, turnurile
-- coif, ochi, antenă au erorile 1/4, 1/6, 1/10 și voturile 1,10, 1,61, 2,20 (8 din 8); la
-- nivelul 9, din cele 24 de ordini cu 3 semne diferite, 10 tratează corect toți roboții.

local Boost = {}

local MIC = 1e-4 -- eroarea nu poate fi exact 0 (votul ar fi infinit)

local function are(robot, semn)
	return table.find(robot.Semne, semn) ~= nil
end

-- roboti = { { Semne = { "Coif", ... }, Inamic = bool }, ... }; semne = semnele turnurilor, în
-- ordine. Întoarce { Runde = { { Semn, Eroare, Vot, Gresiti = { indici }, Greutati = { după
-- runda asta } } }, Oprit = { [i] = bool }, Scor = { [i] = număr }, Corecte, Greseli = { indici } }
function Boost.Antreneaza(roboti, semne)
	local n = #roboti
	local greutati = {}
	for i = 1, n do
		greutati[i] = 1 / n
	end
	local runde = {}
	for _, semn in semne do
		local eroare, gresiti = 0, {}
		for i, r in roboti do
			if are(r, semn) ~= r.Inamic then
				eroare += greutati[i]
				table.insert(gresiti, i)
			end
		end
		local e = math.clamp(eroare, MIC, 1 - MIC)
		local vot = math.log((1 - e) / e)
		local factor = (1 - e) / e
		for _, i in gresiti do
			greutati[i] *= factor
		end
		local suma = 0
		for i = 1, n do
			suma += greutati[i]
		end
		for i = 1, n do
			greutati[i] /= suma
		end
		table.insert(runde, { Semn = semn, Eroare = eroare, Vot = vot, Gresiti = gresiti, Greutati = table.clone(greutati) })
	end
	local oprit, scor, corecte, greseli = {}, {}, 0, {}
	for i, r in roboti do
		local s = 0
		for _, runda in runde do
			s += if are(r, runda.Semn) then runda.Vot else -runda.Vot
		end
		scor[i] = s
		oprit[i] = s > 1e-9
		if oprit[i] == r.Inamic then
			corecte += 1
		else
			table.insert(greseli, i)
		end
	end
	return { Runde = runde, Oprit = oprit, Scor = scor, Corecte = corecte, Greseli = greseli }
end

-- Cât de bine e un turn singur (pentru verificare): câți roboți tratează corect
function Boost.Singur(roboti, semn)
	local bine = 0
	for _, r in roboti do
		if are(r, semn) == r.Inamic then
			bine += 1
		end
	end
	return bine
end

return Boost
