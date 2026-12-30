-- Etapele educaționale comune tuturor mecanicilor, partea de server
-- (Misiune → Învață → Test → card; vezi designul educațional):
--   - etapa Învață (cu Misiunea înainte) se joacă înaintea primului nivel, până când
--     copilul o termină o dată; atunci clientul trimite acțiunea „Invatat”;
--   - la prima trecere a unui nivel, copilul primește cardul de concept al nivelului
--     (câmpul Card din Lectii/*), cu o frază despre ce a făcut el („În jocul tău”).
-- Folosire, într-o mecanică:
--   Alege:        Etape.Pregateste(lectie, progres(profil))
--   Vizualizare:  Invata = lectie.Invata
--   Actiuni:      Invatat = Etape.ActiuneInvatat(progres)
--   la final:     Etape.AcordaCard(sesiune, profil, final, reusit, memorie)

local CarduriService = require(script.Parent.Parent.Services.CarduriService)

local Etape = {}

-- Marchează lecția: se joacă etapa Învață? (doar la nivelul 1, până e terminată o dată)
function Etape.Pregateste(lectie, progresMecanica)
	lectie.Invata = lectie.Nivel == 1 and not progresMecanica.Invatat
end

-- Acțiunea „Invatat”: copilul a terminat Misiunea și Învață
function Etape.ActiuneInvatat(progres)
	return function(_sesiune, profil)
		progres(profil).Invatat = true
		return true
	end
end

-- Cardul de concept al nivelului, la prima trecere; îl pune în final.Card ca să-l arate clientul.
-- Dacă nivelul are și CardAlgoritm (numele algoritmului real, de ex. Find-S), îl dă tot
-- atunci, în final.CardAlgoritm; clientul le arată pe rând.
function Etape.AcordaCard(sesiune, profil, final, reusit, memorie)
	if not reusit then
		return
	end
	local id = sesiune.Lectie.Card
	if id and CarduriService.Acorda(sesiune.Jucator, profil, id, memorie) then
		final.Card = id
	end
	local alg = sesiune.Lectie.CardAlgoritm
	if alg and CarduriService.Acorda(sesiune.Jucator, profil, alg, memorie) then
		final.CardAlgoritm = alg
	end
end

return Etape
