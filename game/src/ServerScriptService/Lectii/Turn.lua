-- Nivelurile mecanicii „Turnul dezechilibrat” (Balance Park).
-- Tipuri  = culorile inamicilor { Id (culoare din Config.Culori), Nume, Plural, Prag? }
-- Locuri  = câte exemple de antrenament poate alege copilul
-- Prag    = câte exemple dintr-un tip trebuie ca turnurile să-l recunoască mereu
--           (un tip poate avea propriul Prag, dacă seamănă cu altul și e mai greu de deosebit)
-- Curba   = (opțional, pe tip) cât de sigur e turnul cu 0, 1, 2… exemple, de ex.
--           { 0, 0.5, 0.75, 0.875, 1 }: fiecare exemplu ajută mai puțin (fișa ALG-BAL-CURVE)
-- Val     = ordinea inamicilor (Id-uri de tip)
-- Card    = cardul de concept primit la prima trecere a nivelului (Shared/Carduri)
-- Nivelurile au fost verificate încercând toate felurile de a împărți locurile: fiecare
-- nivel are o singură împărțire care oprește tot valul. La o modificare, verificați la fel.

local ROSU = { Id = "Rosu", Nume = "roșu", Plural = "roșii" }
local ALBASTRU = { Id = "Albastru", Nume = "albastru", Plural = "albaștri" }
local GALBEN = { Id = "Galben", Nume = "galben", Plural = "galbeni" }
local VERDE = { Id = "Verde", Nume = "verde", Plural = "verzi" }

return {
	{
		Titlu = "Două culori",
		Card = "Bias",
		Situatie = "Vin roșii și albaștri! Turnurile au nevoie de 2 exemple din fiecare ca să-i recunoască sigur.",
		Tipuri = { ROSU, ALBASTRU },
		Locuri = 4,
		Prag = 2,
		Val = { "Rosu", "Rosu", "Albastru", "Rosu", "Albastru", "Rosu", "Rosu", "Albastru" },
	},
	{
		Titlu = "Trei culori",
		Card = "DateEchilibrate",
		Situatie = "Acum vin trei culori. Împarte bine cele 6 exemple!",
		Tipuri = { ROSU, ALBASTRU, GALBEN },
		Locuri = 6,
		Prag = 2,
		Val = { "Rosu", "Albastru", "Galben", "Rosu", "Galben", "Albastru", "Rosu", "Galben", "Albastru", "Rosu", "Albastru", "Galben" },
	},
	{
		Titlu = "Val păcălitor",
		Card = "NuDoarCeEDes",
		Situatie = "Vin mai ales roșii... dar nu doar roșii!",
		Tipuri = { ROSU, ALBASTRU, GALBEN },
		Locuri = 6,
		Prag = 2,
		Val = { "Rosu", "Rosu", "Rosu", "Rosu", "Albastru", "Rosu", "Rosu", "Galben", "Rosu", "Rosu", "Albastru", "Rosu", "Galben", "Rosu" },
	},
	{
		Titlu = "Cei rari",
		Card = "CazuriRare",
		CardAlgoritm = "RecallPeGrup", -- nota mare care ascunde verdele uitat (fișa ALG-BAL-RECALL)
		Situatie = "Patru culori. Unele apar rar, dar tot trec dacă turnurile nu le știu!",
		Tipuri = { ROSU, ALBASTRU, GALBEN, VERDE },
		Locuri = 8,
		Prag = 2,
		Val = { "Rosu", "Albastru", "Galben", "Rosu", "Albastru", "Galben", "Rosu", "Albastru", "Galben", "Rosu", "Verde" },
	},
	{
		Titlu = "Gemenii",
		Card = "CazuriAsemanatoare",
		Situatie = "Galbenii și portocaliii seamănă! Pe ei turnurile îi deosebesc abia din 3 exemple fiecare.",
		Tipuri = {
			ROSU,
			{ Id = "Galben", Nume = "galben", Plural = "galbeni", Prag = 3 },
			{ Id = "Portocaliu", Nume = "portocaliu", Plural = "portocalii", Prag = 3 },
		},
		Locuri = 8,
		Prag = 2,
		Val = { "Galben", "Portocaliu", "Rosu", "Galben", "Portocaliu", "Galben", "Rosu", "Portocaliu", "Galben", "Portocaliu", "Rosu", "Galben", "Portocaliu" },
	},
	{
		-- Curba de învățare (fișa ALG-BAL-CURVE): roșii se învață repede, albaștrii treptat.
		-- Opriți: roșii 0, 3, 6, 6 cu 0–3 exemple; albaștri 0, 4, 6, 7, 8. Verificat pe toate
		-- împărțirile: doar 2 roșii + 4 albaștri opresc tot valul (14 din 14); 3 + 3 oprește 13.
		Titlu = "Unde mai urcă curba?",
		Card = "CurbaDeInvatare",
		Situatie = "Roșii se învață repede, albaștrii încet. Ai 6 exemple: pune-le unde curba încă urcă!",
		Tipuri = {
			{ Id = "Rosu", Nume = "roșu", Plural = "roșii", Curba = { 0, 0.5, 1 } },
			{ Id = "Albastru", Nume = "albastru", Plural = "albaștri", Curba = { 0, 0.5, 0.75, 0.875, 1 } },
		},
		Locuri = 6,
		Prag = 2,
		Val = { "Albastru", "Rosu", "Albastru", "Albastru", "Rosu", "Albastru", "Rosu",
			"Albastru", "Rosu", "Albastru", "Albastru", "Rosu", "Albastru", "Rosu" },
	},
	{
		-- AI Director (fișa ALG-BAL-DIRECTOR): 6 valuri la rând, 12 vieți (un inamic scăpat =
		-- o viață). Primul val: 3 roșii și 3 albaștri; copilul are 4 locuri. După fiecare val,
		-- Directorul (Mecanici/Director) aduce o culoare nouă (galben, verde, portocaliu),
		-- dă o pauză (+2 locuri) sau „ține-o așa” (+1 inamic din fiecare culoare, +1 loc).
		-- Verificat încercând toate felurile de a pune locurile, pe toate valurile (cifrele
		-- din fișă): cel mai bun joc lasă să scape 8 și rămâne cu 4 vieți (3 puncte); copilul
		-- atent (pune fiecare loc pe culoarea cea mai puțin învățată) termină cu 2 vieți;
		-- cel neatent (totul pe roșu) pierde în valul 5.
		Titlu = "Supraviețuire",
		Card = "AIDirector",
		Mod = "Director",
		Situatie = "Șase valuri la rând! Directorul se uită cum te descurci și alege ce vine.",
		Tipuri = { ROSU, ALBASTRU },
		CuloriNoi = { GALBEN, VERDE, { Id = "Portocaliu", Nume = "portocaliu", Plural = "portocalii", Prag = 3 } },
		PrimulVal = { Rosu = 3, Albastru = 3 },
		Locuri = 4,
		Prag = 2,
		Valuri = 6,
		Vieti = 12,
		Director = { Start = 0.25, Pondere = 0.5, MaiTare = 0.15, Pauza = 0.25 },
		Val = {}, -- valurile le alege Directorul, pe rând
	},
	{
		-- AdaBoost (fișa ALG-BAL-ADA; la noi nivelurile 8 și 9, nu 9 și 10): turnuri care
		-- verifică un singur semn și votează (Mecanici/Boost). 8 roboți, câte unul pentru
		-- fiecare combinație de coif, ochi roșii și antenă; inamic = cel puțin 2 semne.
		-- Verificat ca în fișă: coif, ochi, antenă au erorile 1/4, 1/6, 1/10 și voturile
		-- 1,10, 1,61, 2,20; cu 1 sau 2 turnuri, 6 din 8; cu toate 3, 8 din 8. Un al doilea
		-- turn „coif” are eroarea 1/2 și votul 0.
		Titlu = "Turnuri care votează",
		Card = "AdaBoost",
		Mod = "Boost",
		Situatie = "Vin și roboți prieteni! Pune 3 turnuri, fiecare pe un semn: inamicii opriți, prietenii lăsați să treacă.",
		Semne = { "Coif", "Ochi", "Antena" },
		Roboti = {
			{ Semne = {  }, Inamic = false },
			{ Semne = { "Coif" }, Inamic = false },
			{ Semne = { "Ochi" }, Inamic = false },
			{ Semne = { "Coif", "Ochi" }, Inamic = true },
			{ Semne = { "Antena" }, Inamic = false },
			{ Semne = { "Coif", "Antena" }, Inamic = true },
			{ Semne = { "Ochi", "Antena" }, Inamic = true },
			{ Semne = { "Coif", "Ochi", "Antena" }, Inamic = true },
		},
		Turnuri = 3,
		Tipuri = {},
		Val = {},
	},
	{
		-- „Robotul greu” (fișa ALG-BAL-ADA): aceiași 8 roboți, plus armura, pe care o au 3 din
		-- cei 4 inamici (îi lipsește inamicului cu ochi și antenă). Turnul „armură” e cel mai
		-- bun singur (7 din 8). Verificat: din cele 64 de feluri de a pune 3 turnuri, 10 tratează
		-- corect toți roboții (toate cu 3 semne diferite). „Armură, apoi coif” greșește: după
		-- armură, robotul greu e inamicul fără coif, iar turnul „coif” are eroarea 57% și
		-- vot negativ.
		Titlu = "Robotul greu",
		Mod = "Boost",
		Situatie = "Un semn nou: armura! Cel mai bun turn singur nu e destul. Ce turnuri repară greșelile lui?",
		Semne = { "Coif", "Ochi", "Antena", "Armura" },
		Roboti = {
			{ Semne = {}, Inamic = false },
			{ Semne = { "Antena" }, Inamic = false },
			{ Semne = { "Ochi" }, Inamic = false },
			{ Semne = { "Ochi", "Antena" }, Inamic = true },
			{ Semne = { "Coif" }, Inamic = false },
			{ Semne = { "Coif", "Antena", "Armura" }, Inamic = true },
			{ Semne = { "Coif", "Ochi", "Armura" }, Inamic = true },
			{ Semne = { "Coif", "Ochi", "Antena", "Armura" }, Inamic = true },
		},
		Turnuri = 3,
		Tipuri = {},
		Val = {},
	},
}
