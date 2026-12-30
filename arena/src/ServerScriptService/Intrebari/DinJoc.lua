-- Întrebări pentru Arenă: ce ai jucat în Stația Neuron. Fiecare vine dintr-un card de concept
-- (game/src/ReplicatedStorage/Shared/Carduri.lua; câmpul Card e Id-ul lui).
-- Câmpurile sunt explicate în Intrebari/init.lua. PRIMUL răspuns e cel corect.

return {
	-- Scan Lab
	{
		Zona = "Scan Lab", Card = "DateAntrenament",
		Text = "Robotul n-a văzut niciodată o banană. Îi arăți una. Ce face?",
		Raspunsuri = { "Nu știe ce e", "O recunoaște sigur", "Ghicește mereu corect", "Întreabă pe internet" },
		DeCe = "Un AI știe doar ce i-ai arătat. Ce lipsește din date, nu știe.",
	},
	{
		Zona = "Scan Lab", Card = "Contraexemple",
		Text = "Vrei ca robotul să recunoască merele. Ce mai pui în sac, pe lângă mere?",
		Raspunsuri = { "Lucruri care NU sunt mere", "Doar mere, multe", "Nimic altceva", "Mere de aceeași culoare" },
		DeCe = "Ca să știe ce E un măr, robotul trebuie să vadă și ce NU e măr.",
	},
	{
		Zona = "Scan Lab", Card = "TrasaturiPacalitoare",
		Text = "În sac sunt doar mere roșii. Robotul vede o minge roșie. Ce zice?",
		Raspunsuri = { "Că e măr", "Că e minge", "Nu știe", "Că e pară" },
		DeCe = "A văzut doar mere roșii, așa că a crezut că roșu înseamnă măr.",
	},
	{
		Zona = "Scan Lab", Card = "DatePutine",
		Text = "Ai loc doar pentru 3 exemple. Cum le alegi?",
		Raspunsuri = { "Cât mai diferite", "Toate la fel", "Primele găsite", "Cele mai mari" },
		DeCe = "Cu puține exemple, fiecare trebuie să-l învețe ceva nou.",
	},
	{
		Zona = "Scan Lab", Card = "DateVariate",
		Text = "De ce te înțelege asistentul vocal și când ești răcit?",
		Raspunsuri = { "A auzit mii de voci diferite", "Ghicește", "Citește pe buze", "Are microfon mai bun" },
		DeCe = "Cu exemple variate, un AI recunoaște și ce n-a mai auzit.",
	},

	-- Brain Gym
	{
		Zona = "Brain Gym", Card = "Generalizare", Nivel = 2,
		Text = "Ce face un AI bun cu exemplele lui?",
		Raspunsuri = { "Învață regula din ele", "Le ține minte pe de rost", "Le uită", "Le copiază" },
		DeCe = "Un AI bun prinde regula și o folosește și în locuri noi.",
	},
	{
		Zona = "Brain Gym", Card = "Tocit",
		Text = "Te ascunzi de 3 ori lângă butoaie verzi mari. Ce crede robotul?",
		Raspunsuri = { "Că și verdele contează", "Că doar butoiul contează", "Că orice loc e bun", "Nimic" },
		DeCe = "Exemplele au fost prea la fel, așa că a reținut și culoarea, și mărimea.",
	},
	{
		Zona = "Brain Gym", Card = "FindS", Nivel = 2,
		Text = "Te ascunzi lângă un butoi roșu și lângă un butoi verde. Ce reține Find-S?",
		Raspunsuri = { "Butoaie, orice culoare", "Butoaie roșii", "Butoaie verzi", "Orice loc" },
		DeCe = "Find-S păstrează doar ce au în comun toate exemplele: butoiul.",
	},
	{
		Zona = "Brain Gym", Card = "CeConteaza",
		Text = "Cum îl înveți pe robot că doar culoarea albastră contează?",
		Raspunsuri = { "Schimbi forma și mărimea", "Folosești mereu cutii", "Te ascunzi în același loc", "Îi spui regula" },
		DeCe = "Schimbi în exemple tot ce NU contează, iar ce rămâne la fel e regula.",
	},
	{
		Zona = "Brain Gym", Card = "DouaReguli", Nivel = 2,
		Text = "Regula e „cutii mari”. Ce trebuie să fie la fel în toate exemplele?",
		Raspunsuri = { "Și forma, și mărimea", "Doar culoarea", "Doar mărimea", "Nimic" },
		DeCe = "Regula are două condiții, deci exemplele trebuie să le arate pe amândouă.",
	},
	{
		Zona = "Brain Gym", Card = "GoluriInDate",
		Text = "Robotul a fost antrenat doar cu tufe. Unde e cel mai ușor să-l păcălești?",
		Raspunsuri = { "Lângă ceva ce n-a văzut", "Lângă o tufă", "În mijloc", "Nicăieri" },
		DeCe = "Un AI e slab exact acolo unde datele lui au goluri.",
	},

	-- Balance Park
	{
		Zona = "Balance Park", Card = "Bias",
		Text = "Turnul a văzut multe exemple roșii și unul singur albastru. Pe cine oprește mai prost?",
		Raspunsuri = { "Pe cei albaștri", "Pe cei roșii", "Pe toți la fel", "Pe nimeni" },
		DeCe = "Ce lipsește din date e tratat prost. Asta e bias.",
	},
	{
		Zona = "Balance Park", Card = "DateEchilibrate",
		Text = "Ai 3 categorii de inamici. Câte exemple îi dai turnului?",
		Raspunsuri = { "Destule din fiecare", "Doar din prima", "Toate din cea mai mare", "Unul în total" },
		DeCe = "Fiecare categorie are nevoie de destule exemple.",
	},
	{
		Zona = "Balance Park", Card = "NuDoarCeEDes", Nivel = 2,
		Text = "Vin mai ales inamici roșii. Pui toate exemplele pe roșu. Ce se întâmplă?",
		Raspunsuri = { "Ceilalți trec de turn", "Turnul îi oprește pe toți", "Nu contează", "Turnul se strică" },
		DeCe = "Dacă te uiți doar la ce apare des, ratezi restul.",
	},
	{
		Zona = "Balance Park", Card = "CazuriRare",
		Text = "Un inamic apare foarte rar. Are nevoie de exemple?",
		Raspunsuri = { "Da, altfel nu-l recunoaște", "Nu, e prea rar", "Doar dacă e roșu", "Nu, ghicește oricum" },
		DeCe = "Și ce apare rar are nevoie de exemple, altfel AI-ul nu-l vede deloc.",
	},
	{
		Zona = "Balance Park", Card = "CazuriAsemanatoare", Nivel = 2,
		Text = "Doi inamici seamănă mult. De ce are nevoie turnul?",
		Raspunsuri = { "De mai multe exemple din ei", "De mai puține exemple", "De nimic", "De alt turn" },
		DeCe = "Ce seamănă cere mai multe exemple, ca AI-ul să le deosebească.",
	},

	-- Precision Track
	{
		Zona = "Precision Track", Card = "Algoritm",
		Text = "Ce e un algoritm?",
		Raspunsuri = { "Pași exacți, în ordine", "Un robot", "Un joc video", "O ghicitoare" },
		DeCe = "Un algoritm e o listă de pași exacți, pe care calculatorul îi urmează literal.",
	},
	{
		Zona = "Precision Track", Card = "FiecarePas",
		Text = "Drumul cotește, dar n-ai scris „Dreapta”. Ce face robotul?",
		Raspunsuri = { "Merge drept înainte", "Se întoarce singur", "Se oprește", "Te întreabă" },
		DeCe = "Calculatorul nu face nimic din proprie inițiativă: fiecare pas trebuie scris.",
	},
	{
		Zona = "Precision Track", Card = "NuVede",
		Text = "E o groapă pe drum și n-ai scris „Sari”. Ce face robotul?",
		Raspunsuri = { "Cade în groapă", "O ocolește", "Sare singur", "Se oprește" },
		DeCe = "Un program nu observă ce n-ai prevăzut tu.",
	},
	{
		Zona = "Precision Track", Card = "PromptPrecis",
		Text = "Îi ceri unui AI „un desen”. Ce primești?",
		Raspunsuri = { "Orice desen, poate nu ce voiai", "Exact ce voiai", "Nimic", "Un desen cu tine" },
		DeCe = "Dacă ceri ceva vag, primești altceva. Spune exact ce vrei.",
	},
	{
		Zona = "Precision Track", Card = "Debugging",
		Text = "Programul tău are 8 pași și unul e greșit. Ce faci?",
		Raspunsuri = { "Cauți pasul greșit", "Ștergi tot", "Apeși de mai multe ori", "Renunți" },
		DeCe = "La debugging cauți pasul greșit, nu o iei de la capăt.",
	},

	-- Shield Base
	{
		Zona = "Shield Base", Card = "Filtrare",
		Text = "„Trimite-mi parola ca să-ți verificăm contul.” Ce faci?",
		Raspunsuri = { "Nu trimit, e o țeapă", "Trimit parola", "Trimit doar jumătate", "Răspund mai târziu" },
		DeCe = "Nimeni de încredere nu-ți cere parola în mesaj.",
	},
	{
		Zona = "Shield Base", Card = "FiltruPreaLarg", Nivel = 2,
		Text = "Blochezi ORICE mesaj cu link. Ce pățești?",
		Raspunsuri = { "Blochezi și mesaje bune", "Ești perfect protejat", "Nu se întâmplă nimic", "Primești mai multe mesaje" },
		DeCe = "Un filtru prea larg oprește și mesajul cu tema de la doamna dirigintă.",
	},
	{
		Zona = "Shield Base", Card = "AISigurPeEl",
		Text = "Un chatbot zice „Sigur 100%!”, dar nu spune de unde știe. Ce faci?",
		Raspunsuri = { "Verifici în altă sursă", "Îl crezi", "Îl întrebi din nou", "Dai mai departe" },
		DeCe = "Un AI poate spune lucruri false foarte convins. Caută sursa.",
	},
	{
		Zona = "Shield Base", Card = "SemneleTepei",
		Text = "Care e un semn de țeapă?",
		Raspunsuri = { "Te grăbește: „în 5 minute!”", "Vine de la mama", "Are o poză", "E scurt" },
		DeCe = "Graba, premiile din senin, parola cerută, linkul ciudat: toate sunt semne.",
	},
}
