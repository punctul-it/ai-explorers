-- AI Director (fișa ALG-BAL-DIRECTOR): după fiecare val din modul „Supraviețuire” al
-- Balance Park se uită cât de greu i-a fost copilului și alege ce vine. Ideea vine din
-- jocurile video (Mike Booth, 2008); în joc, Dot dă exemple din Mario Kart și Duolingo.
--
-- Termometrul (intensitatea) e o medie care uită încet cât din val a scăpat:
--   intensitate = (1 − Pondere) × intensitate + Pondere × scăpați / total
-- Apoi una din trei mișcări:
--   intensitate < MaiTare și mai sunt culori noi → „MaiTare”: vine o culoare nouă (2 inamici)
--   intensitate > Pauza                          → „Pauza”: +2 locuri de antrenament, același val
--   altfel                                       → „Tine”: +1 inamic din fiecare culoare, +1 loc
-- Directorul se uită la cât a scăpat, nu la cât de repede apasă copilul (lecția din
-- doctorat: o regulă care urcă dificultatea după activitate scoate elevul din zona bună).
-- E determinist: aceleași alegeri dau aceleași valuri.

local Director = {}

-- setari = { Start, Pondere, MaiTare, Pauza }; maiSuntCulori = mai există culori de adus
function Director.Urmatorul(intensitate, scapati, total, setari, maiSuntCulori)
	local noua = (1 - setari.Pondere) * intensitate + setari.Pondere * scapati / math.max(total, 1)
	local decizie
	if noua < setari.MaiTare and maiSuntCulori then
		decizie = "MaiTare"
	elseif noua > setari.Pauza then
		decizie = "Pauza"
	else
		decizie = "Tine"
	end
	return noua, decizie
end

-- Zona termometrului, pentru text: „prea ușor”, „zona bună”, „prea greu”
function Director.Zona(intensitate, setari)
	if intensitate < setari.MaiTare then
		return "PreaUsor"
	elseif intensitate > setari.Pauza then
		return "PreaGreu"
	end
	return "Buna"
end

return Director
