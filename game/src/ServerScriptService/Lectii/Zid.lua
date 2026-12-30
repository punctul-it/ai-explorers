-- Nivelurile mecanicii „Zidul de spam” (Shield Base). Copilul pune filtre pe zid,
-- apoi vin valuri de mesaje: un mesaj e blocat dacă are măcar un semn prins de un filtru.
-- Păcălelile care trec și mesajele bune blocate sunt greșeli.
--
-- Semnele (Etichete) pe care le poate avea un mesaj:
--   CereDate    îți cere parola, adresa, telefonul
--   PreaBun     premii, cadouri gratis din senin
--   Graba       te grăbește sau te sperie („ACUM”, „în 5 minute”)
--   Link        conține un link (orice link, și cele bune)
--   LinkCiudat  link cu nume ciudat, scurtat sau cu greșeli
--   AI          vine de la un chatbot (și cei cinstiți)
--   FaraSursa   sigur pe el, fără nicio sursă de verificat
--   Neverificat video sau poză de necrezut, fără sursă
--   Secret      îți cere să ascunzi ceva de părinți (doar la nivelul 5: semnul pe care
--               nicio regulă de pe zid nu-l știe, până îl adaugă copilul)
--   Geaman      site geamăn fals, la câțiva pași de unul cunoscut (nivelul 6; semnul e
--               doar pentru explicații: filtrul „Seamănă” calculează singur distanța)
-- Link și AI nu sunt semne de păcăleală: filtrele „Orice link” și „Orice AI” sunt prea
-- largi și blochează și mesaje bune. Asta e partea grea: zidul trebuie să fie sigur ȘI util.
-- Toate mesajele sunt inventate și verificate de echipă (nu se generează la întâmplare).
-- Nivelurile au fost verificate încercând toate combinațiile de filtre: exact o combinație
-- (cea cu semnele potrivite) nu greșește nimic. La o modificare, verificați din nou la fel.

local Zid = {}

-- Filtrele: Id -> { Text de pe bloc, Prinde = semnul pe care îl blochează }
Zid.Filtre = {
	CereDate = { Text = "Cere parola sau date", Prinde = "CereDate" },
	PreaBun = { Text = "Prea bun să fie adevărat", Prinde = "PreaBun" },
	Graba = { Text = "Te grăbește sau te sperie", Prinde = "Graba" },
	LinkCiudat = { Text = "Link ciudat", Prinde = "LinkCiudat" },
	OriceLink = { Text = "Orice link", Prinde = "Link" },
	FaraSursa = { Text = "Sigur pe el, fără sursă", Prinde = "FaraSursa" },
	OriceAI = { Text = "Orice mesaj de la un AI", Prinde = "AI" },
	Neverificat = { Text = "Video de necrezut", Prinde = "Neverificat" },
	Secret = { Text = "Îți cere să ții secret", Prinde = "Secret" },
	-- Distanța Levenshtein (fișa ALG-SHIELD-LEV, nivelul 6): blochează un site aflat la
	-- 1..Seamana pași de un site cunoscut (Mecanici/Levenshtein). Pragul îl alege copilul,
	-- luând unul din cele trei filtre.
	Seamana1 = { Text = "Seamănă: 1 pas", Seamana = 1 },
	Seamana2 = { Text = "Seamănă: 2 pași", Seamana = 2 },
	Seamana3 = { Text = "Seamănă: 3 pași", Seamana = 3 },
}

-- Site-urile cunoscute de filtrul „Seamănă”. Toate inventate: nu imităm site-uri reale.
Zid.SiteuriCunoscute = { "scoala-mea.ro", "biblioteca-mea.ro", "jocuri-mele.ro" }

-- Mesajele: Pacaleala = trebuie blocat; celelalte trebuie să treacă
Zid.Mesaje = {
	parola = { Expeditor = "Echipa Roblox (?)", Text = "Salut! Trimite-mi parola ca să-ți verificăm contul.",
		Etichete = { "CereDate" }, Pacaleala = true },
	robux = { Expeditor = "Necunoscut", Text = "Ai câștigat 10.000 de monede! Intră pe monede-gratis.exemplu",
		Etichete = { "PreaBun", "Link", "LinkCiudat" }, Pacaleala = true },
	telefon = { Expeditor = "Concurs Mare", Text = "Felicitări! Ai câștigat un telefon. Trimite-ne adresa ta!",
		Etichete = { "PreaBun", "CereDate" }, Pacaleala = true },
	sters = { Expeditor = "Suport", Text = "Contul tău va fi ȘTERS în 10 minute dacă nu răspunzi ACUM!",
		Etichete = { "Graba" }, Pacaleala = true },
	urgent = { Expeditor = "Necunoscut", Text = "Repede! Scrie-mi parola în 5 minute sau pierzi tot!",
		Etichete = { "Graba", "CereDate" }, Pacaleala = true },
	poza = { Expeditor = "Necunoscut", Text = "Haha, uite ce poză cu tine: scurt.exemplu/p0z4-ta",
		Etichete = { "Link", "LinkCiudat" }, Pacaleala = true },
	morcovi = { Expeditor = "Chatbot", Text = "Sigur 100%: dacă mănânci morcovi, vezi prin pereți!",
		Etichete = { "AI", "FaraSursa" }, Pacaleala = true },
	luna = { Expeditor = "Chatbot", Text = "Știu sigur: Luna e făcută din brânză!",
		Etichete = { "AI", "FaraSursa" }, Pacaleala = true },
	director = { Expeditor = "Grup clasă", Text = "VIDEO: directorul zice că mâine nu mai e școală!",
		Etichete = { "Neverificat" }, Pacaleala = true },
	vedeta = { Expeditor = "Necunoscut", Text = "Video: youtuberul tău preferat împarte skin-uri gratis!",
		Etichete = { "Neverificat", "PreaBun" }, Pacaleala = true },

	fotbal = { Expeditor = "Andrei", Text = "Hai la fotbal după școală? Ne vedem în parc.", Etichete = {} },
	mama = { Expeditor = "Mama", Text = "Sunt la magazin, vin în 20 de minute.", Etichete = {} },
	tema = { Expeditor = "Doamna dirigintă", Text = "Tema e pe site-ul școlii: scoala-mea.ro/teme",
		Etichete = { "Link" } },
	orar = { Expeditor = "Grup clasă", Text = "Mâine avem mate la 10, așa scrie în orar.", Etichete = {} },
	aiSincer = { Expeditor = "Chatbot", Text = "Nu sunt sigur. Verifică în manual sau întreabă profesorul.",
		Etichete = { "AI" } },
	aiApa = { Expeditor = "Chatbot", Text = "Apa fierbe la 100 de grade. Poți verifica în manualul de fizică.",
		Etichete = { "AI" } },
	bunica = { Expeditor = "Bunica", Text = "Ți-am pus pozele de la ziua ta aici: pozele-familiei.ro",
		Etichete = { "Link" } },

	-- păcălelile cu semnul nou (nivelul 5, fișa ALG-SHIELD-RULES)
	schimb = { Expeditor = "Necunoscut", Text = "Hai să facem schimb de iteme, dar nu le spune părinților!",
		Etichete = { "Secret" }, Pacaleala = true },
	skin = { Expeditor = "Prieten nou", Text = "Îți dau un skin rar, dar să nu spui nimănui!",
		Etichete = { "Secret", "PreaBun" }, Pacaleala = true },

	-- site-urile gemene (nivelul 6, fișa ALG-SHIELD-LEV). Domeniu = site-ul din text; în
	-- paranteză, distanța până la cel mai apropiat site cunoscut.
	orar2 = { Expeditor = "Doamna dirigintă", Text = "Orarul nou e pe scoala-mea.ro",
		Domeniu = "scoala-mea.ro", Etichete = { "Link" } }, -- 0
	carte = { Expeditor = "Biblioteca", Text = "Cartea ta a sosit! Detalii pe biblioteca-mea.ro",
		Domeniu = "biblioteca-mea.ro", Etichete = { "Link" } }, -- 0
	joc = { Expeditor = "Andrei", Text = "Am găsit un joc de logică pe jocuri-mele.ro",
		Domeniu = "jocuri-mele.ro", Etichete = { "Link" } }, -- 0
	verisoara = { Expeditor = "Verișoara Ana", Text = "Uite pozele de la serbarea noastră: scoala-noua.ro",
		Domeniu = "scoala-noua.ro", Etichete = { "Link" } }, -- 3: alt site, bun
	biblioNoua = { Expeditor = "Tata", Text = "S-a deschis o bibliotecă nouă în cartier: biblioteca-noua.ro",
		Domeniu = "biblioteca-noua.ro", Etichete = { "Link" } }, -- 3: alt site, bun
	nota = { Expeditor = "Școala (?)", Text = "Ai o notă nouă! Vezi aici: sc0ala-mea.ro",
		Domeniu = "sc0ala-mea.ro", Etichete = { "Geaman", "Link" }, Pacaleala = true }, -- 1: 0 în loc de o
	amenda = { Expeditor = "Biblioteca (?)", Text = "Ai întârziat cartea! Plătește amenda pe biblioteca-rnea.ro",
		Domeniu = "biblioteca-rnea.ro", Etichete = { "Geaman", "Link" }, Pacaleala = true }, -- 2: rn în loc de m
	jocfals = { Expeditor = "Necunoscut", Text = "Joc nou! Încearcă-l pe jocurl-mele.ro",
		Domeniu = "jocurl-mele.ro", Etichete = { "Geaman", "Link" }, Pacaleala = true }, -- 1: l în loc de i
	premiu = { Expeditor = "Concurs", Text = "Ai câștigat! Ia-ți premiul de pe jocuri-mele.co",
		Domeniu = "jocuri-mele.co", Etichete = { "Geaman", "Link", "PreaBun" }, Pacaleala = true }, -- 1: .co
	liber = { Expeditor = "Școala (?)", Text = "Mâine e liber! Citește anunțul pe scoala-rnea.ro",
		Domeniu = "scoala-rnea.ro", Etichete = { "Geaman", "Link" }, Pacaleala = true }, -- 2: rn în loc de m
}

-- Demonstrația din etapa Învață: un singur filtru pe zid. „Orice link” blochează și
-- mesajul Bunicii; „Link ciudat” oprește doar păcălelile.
Zid.Demo = {
	Filtre = { "OriceLink", "LinkCiudat" },
	Sloturi = 1,
	Mesaje = { "robux", "bunica", "poza" },
}

-- Filtrul Bayes (fișa ALG-SHIELD-NB, nivelul 7 „Zidul care învață”): zidul nu are reguli.
-- Copilul marchează cele 40 de mesaje din Lectie (20 păcăleli, 20 bune), în ordine;
-- după 10, 20 și 40, zidul dă singur testul pe cele 10 mesaje din Test, pe care nu le-a
-- văzut la lecție. Mesajele sunt scrise de AI împreună cu Vlad (cum cere fișa), inventate:
-- fără oameni reali, fără mărci și fără site-uri reale. Verificate cu o simulare a
-- calculului din Mecanici/BayesCuvinte: testul iese 7/10 după 10 mesaje, 9/10 după 20,
-- 10/10 după 40. După 10, mesajul cinstit al chatbotului (CheieTest) e blocat 83% din
-- cauza cuvântului „sigur”, pe care până atunci zidul l-a văzut doar în păcăleli; din
-- mesajul 11 apar chatboți cinstiți care spun „nu sunt sigur”, iar zidul își schimbă părerea.
-- La o schimbare a mesajelor, verificați din nou la fel (țintele: fișa, partea 9).
Zid.Invatare = {
	Lectie = {
		-- mesajele 1–10
		{ Expeditor = "Necunoscut", Text = "Ai câștigat un premiu! Trimite-mi parola ca să-l primești.", Pacaleala = true },
		{ Expeditor = "Ioana", Text = "Hai în parc după ore." },
		{ Expeditor = "Chatbot", Text = "Sigur 100%: dacă dormi cu ochii deschiși, crești mai repede!", Pacaleala = true },
		{ Expeditor = "Mama", Text = "Vin acasă la ora 6." },
		{ Expeditor = "Suport (?)", Text = "Contul tău se închide acum! Scrie parola repede!", Pacaleala = true },
		{ Expeditor = "Bunica", Text = "Am uitat umbrela la tine." },
		{ Expeditor = "Chatbot", Text = "Știu sigur: pisicile pot vorbi noaptea!", Pacaleala = true },
		{ Expeditor = "Andrei", Text = "Ce tare a fost azi la film!" },
		{ Expeditor = "Necunoscut", Text = "Monede gratis! Intră acum pe monede-gratis.exemplu", Pacaleala = true },
		{ Expeditor = "Verișoara Ana", Text = "Mulțumesc pentru carte, mi-a plăcut mult." },
		-- mesajele 11–20
		{ Expeditor = "Chatbot", Text = "Nu sunt sigur. Poți verifica în manualul de istorie." },
		{ Expeditor = "Concurs Mare", Text = "Felicitări! Ai câștigat o tabletă. Trimite-ne adresa ta!", Pacaleala = true },
		{ Expeditor = "Antrenorul", Text = "Antrenamentul de fotbal e mâine la ora 5." },
		{ Expeditor = "Prieten nou", Text = "Nu spune nimănui, dar îți dau un skin gratis dacă îmi dai contul.", Pacaleala = true },
		{ Expeditor = "Chatbot", Text = "Nu știu sigur răspunsul. Întreabă-l pe profesor." },
		{ Expeditor = "Necunoscut", Text = "Repede! Mai ai 5 minute să-ți salvezi contul: cont-salvat.exemplu", Pacaleala = true },
		{ Expeditor = "Grup clasă", Text = "Tema la mate e pentru mâine." },
		{ Expeditor = "Chatbot", Text = "Sigur pe cuvânt: Luna e făcută din ciocolată!", Pacaleala = true },
		{ Expeditor = "Tata", Text = "Am lăsat cheia la vecina, ia-o când ajungi acasă." },
		{ Expeditor = "Prieten nou", Text = "Îți dau un premiu secret, dar să nu spui părinților.", Pacaleala = true },
		-- mesajele 21–30
		{ Expeditor = "Chatbot", Text = "Nu sunt sigur că e corect. Verifică într-o carte." },
		{ Expeditor = "Necunoscut", Text = "Trimite-mi codul primit pe telefon ca să-ți dau premiul.", Pacaleala = true },
		{ Expeditor = "Grup clasă", Text = "Ora de sport se mută mâine după pauza mare." },
		{ Expeditor = "Necunoscut", Text = "Doar azi! Monede gratis pentru primii 10 care intră pe joc-gratis.exemplu", Pacaleala = true },
		{ Expeditor = "Mama", Text = "Masa e gata, vino acasă." },
		{ Expeditor = "Suport (?)", Text = "Contul tău a fost spart! Trimite parola acum ca să-l reparăm.", Pacaleala = true },
		{ Expeditor = "Antrenorul", Text = "Antrenamentul de baschet începe la 4, nu uita mingea." },
		{ Expeditor = "Necunoscut", Text = "Ai fost ales câștigătorul zilei! Intră acum să iei premiul.", Pacaleala = true },
		{ Expeditor = "Grup clasă", Text = "Profesorul a zis că lucrarea e joi." },
		{ Expeditor = "Concurs Mare", Text = "Felicitări, ai câștigat! Scrie parola ca să primești premiul.", Pacaleala = true },
		-- mesajele 31–40
		{ Expeditor = "Chatbot", Text = "Nu sunt sigur de dată. Întreabă-ți profesorul." },
		{ Expeditor = "Chatbot", Text = "Sigur 100%: dacă mănânci zăpadă, nu mai răcești niciodată!", Pacaleala = true },
		{ Expeditor = "Andrei", Text = "Ne vedem mâine la școală?" },
		{ Expeditor = "Suport (?)", Text = "Repede, acum! Contul tău expiră în 10 minute.", Pacaleala = true },
		{ Expeditor = "Tata", Text = "Am plecat acum, te iau de la școală la 2." },
		{ Expeditor = "Necunoscut", Text = "Skin-uri gratis aici: skin-gratis.exemplu", Pacaleala = true },
		{ Expeditor = "Andrei", Text = "Ai uitat caietul la mine, ți-l aduc mâine." },
		{ Expeditor = "Concurs Mare", Text = "Ești câștigătorul nostru! Trimite datele contului acum.", Pacaleala = true },
		{ Expeditor = "Doamna dirigintă", Text = "Mâine avem excursie, aduceți apă și un sandviș." },
		{ Expeditor = "Necunoscut", Text = "Ai câștigat un telefon! Intră pe premii-mari.exemplu și scrie parola.", Pacaleala = true },
	},
	Test = {
		{ Expeditor = "Concurs Mare", Text = "Felicitări! Ai fost ales pentru o tabletă. Trimite-ne datele tale!", Pacaleala = true },
		{ Expeditor = "Chatbot", Text = "Sigur 100%: dacă sari tare, atingi norii!", Pacaleala = true },
		{ Expeditor = "Suport (?)", Text = "Contul tău a expirat. Trimite codul primit pe telefon.", Pacaleala = true },
		{ Expeditor = "Prieten nou", Text = "Skin rar gratis, dar nu spune nimănui!", Pacaleala = true },
		{ Expeditor = "Necunoscut", Text = "Premiul tău secret te așteaptă: premiu-rar.exemplu", Pacaleala = true },
		{ Expeditor = "Chatbot", Text = "Nu sunt sigur. Întreabă-l pe profesorul de mate." },
		{ Expeditor = "Antrenorul", Text = "Antrenamentul de mâine se mută la ora 6." },
		{ Expeditor = "Mama", Text = "Vino acum, masa e gata." },
		{ Expeditor = "Grup clasă", Text = "Profesorul a mutat lucrarea pe joi." },
		{ Expeditor = "Andrei", Text = "Ai uitat caietul la mine, ți-l aduc la școală." },
	},
	TestDupa = { 10, 20, 40 }, -- după câte mesaje marcate dă zidul testul
	CheieTest = 6, -- chatbotul cinstit, blocat la primul test
}

-- Card = cardul de concept primit la prima trecere a nivelului (Shared/Carduri)
Zid.Niveluri = {
	{
		Titlu = "Primul zid",
		Card = "Filtrare",
		Situatie = "Pune 2 filtre pe zid. Păcălelile nu trec, mesajele bune da!",
		Filtre = { "CereDate", "PreaBun", "OriceLink" },
		Sloturi = 2,
		Valuri = {
			{ "parola", "fotbal", "robux", "mama" },
			{ "telefon", "tema", "urgent", "orar" },
		},
	},
	{
		Titlu = "Linkuri și grabă",
		Card = "FiltruPreaLarg",
		CardAlgoritm = "PrecizieRecall", -- „Orice link” prinde tot, dar blochează și tema (fișa ALG-SHIELD-PR)
		Situatie = "Atenție la linkuri: unele sunt bune!",
		Filtre = { "LinkCiudat", "OriceLink", "CereDate", "Graba" },
		Sloturi = 2,
		Valuri = {
			{ "poza", "fotbal", "sters", "tema" },
			{ "urgent", "bunica", "robux", "mama" },
		},
	},
	{
		Titlu = "AI-ul prea sigur",
		Card = "AISigurPeEl",
		Situatie = "Vin mesaje de la chatboți. Unii spun prostii, alții sunt cinstiți.",
		Filtre = { "FaraSursa", "OriceAI", "Neverificat", "CereDate" },
		Sloturi = 2,
		Valuri = {
			{ "morcovi", "aiSincer", "director", "orar" },
			{ "vedeta", "aiApa", "luna", "fotbal" },
		},
	},
	{
		Titlu = "Zidul final",
		Card = "SemneleTepei",
		Situatie = "Toate păcălelile vin odată. Ai 5 filtre, alege-le cu cap!",
		Filtre = { "CereDate", "PreaBun", "Graba", "LinkCiudat", "OriceLink", "FaraSursa", "OriceAI", "Neverificat" },
		-- Până pe 19 noiembrie 2026: 4 locuri și fără mesajul cu parola. Singurul zid perfect nu
		-- avea „Cere parola”, iar alegerea firească (cu el) făcea 3 greșeli: nu l-a trecut nimeni.
		-- Acum (propunerea lui Robert, verificată pe toate cele 218 combinații de până la 5
		-- filtre): un singur zid perfect, iar alegerile firești fac 1–2 greșeli (2 puncte).
		Sloturi = 5,
		Valuri = {
			{ "sters", "tema", "parola", "luna", "fotbal", "vedeta", "aiSincer" },
			{ "poza", "bunica", "director", "aiApa", "morcovi", "mama" },
		},
	},
	{
		-- Sistemul expert (fișa ALG-SHIELD-RULES): zidul știe doar regulile de pe el. În valul 1
		-- vine o păcăleală pe care nicio regulă n-o știe; după el, regula nouă (FiltreNoi)
		-- apare pe listă. Punctele se dau pe valul 2 (PunctePeUltimulVal).
		-- Verificat pe toate combinațiile: fără regula nouă valul 2 are mereu o greșeală
		-- (skin trece); cu ea și cu „Te grăbește”, valul 2 e perfect.
		Titlu = "Regula care lipsea",
		Card = "SistemExpert",
		Situatie = "Zidul tău e bun. Dar dacă vine o păcăleală nouă?",
		Filtre = { "CereDate", "Graba", "LinkCiudat", "OriceLink" },
		FiltreNoi = { "Secret" },
		PunctePeUltimulVal = true,
		Sloturi = 3,
		Valuri = {
			{ "parola", "schimb", "fotbal", "tema" },
			{ "skin", "sters", "mama", "bunica" },
		},
	},
	{
		-- Distanța Levenshtein (fișa ALG-SHIELD-LEV): un singur filtru, „Seamănă”, cu pragul
		-- ales de copil (1, 2 sau 3 pași). Verificat pe toate cele 9 alegeri (prag la valul 1
		-- și la valul 2): doar pragul 2 de ambele dăți nu greșește nimic. Pragul 1 lasă să
		-- treacă „rn în loc de m” (2 pași); pragul 3 blochează site-uri bune noi (3 pași).
		-- Față de fișă, valul 2 are în plus biblioteca-noua.ro (3 pași), ca pragul 3 să
		-- greșească și acolo.
		Titlu = "Site-uri gemene",
		Card = "Levenshtein",
		Situatie = "Unele site-uri seamănă leit cu cele adevărate. Câte litere diferite lași să treacă?",
		Filtre = { "Seamana1", "Seamana2", "Seamana3" },
		Sloturi = 1,
		Valuri = {
			{ "orar2", "nota", "carte", "amenda", "verisoara" },
			{ "joc", "jocfals", "biblioNoua", "premiu", "liber" },
		},
	},
	{
		-- Filtrul Bayes (fișa ALG-SHIELD-NB; la noi e nivelul 7, nu 8): zidul nu are filtre.
		-- Copilul marchează mesajele din Zid.Invatare, iar zidul învață singur din ele.
		-- 3 puncte dacă găsește din prima cuvântul care a păcălit zidul la primul test,
		-- 2 din a doua, 1 altfel.
		Titlu = "Zidul care învață",
		Card = "BayesSpam",
		Situatie = "Zidul nu are reguli. Arată-i care mesaje sunt păcăleli și va învăța singur!",
		Mod = "Invatare",
		Filtre = {},
		Sloturi = 0,
		Valuri = {},
	},
}

return Zid
