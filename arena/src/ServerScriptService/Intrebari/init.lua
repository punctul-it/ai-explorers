-- Toate întrebările din Arenă, adunate din modulele de mai jos (câte unul pe temă).
-- Stau pe server, nu în ReplicatedStorage: altfel răspunsurile corecte s-ar putea citi din
-- jocul copilului.
--
-- Câmpurile unei întrebări:
--   Zona      tema, scrisă deasupra întrebării
--   Nivel     1 = ușoară, 2 = medie, 3 = grea (lipsă = 1). O rundă merge de la ușor la greu.
--   Text      întrebarea, scurtă: pe telefon încap 2 rânduri
--   Raspunsuri  4 variante; PRIMA e cea corectă (serverul le amestecă la fiecare întrebare)
--   DeCe      explicația de după răspuns, o propoziție sau două
-- Textele urmează docs/ton-texte.md: scurte, la persoana a 2-a, fără „robotul e prost”.
-- Răspunsurile greșite sunt ce ar putea crede un copil care n-a înțeles încă.

local TEME = { "DinJoc", "Algoritmi", "CumInvata", "Chatboti", "Date", "Siguranta", "Lume" }

local toate = {}
for _, tema in TEME do
	for _, intrebare in require(script:WaitForChild(tema)) do
		table.insert(toate, intrebare)
	end
end
return toate
