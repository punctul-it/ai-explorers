-- Întrebări pentru Arenă: date bune și date proaste, corectitudine, acordul oamenilor.
-- Câmpurile sunt explicate în Intrebari/init.lua. PRIMUL răspuns e cel corect.

local ZONA = "Date și bias"

return {
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce înseamnă că un AI are bias?",
		Raspunsuri = { "E nedrept cu unii", "Are un virus", "Are parola slabă", "E prea lent" },
		DeCe = "De obicei vine din date: unii au fost arătați prea puțin sau greșit.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ai 1000 de exemple, dar toate identice. Te ajută?",
		Raspunsuri = { "Nu, e ca și cum ai avea unul", "Da, sunt foarte multe", "Da, dacă sunt mari", "Da, merge mai repede" },
		DeCe = "Contează să fie diferite, nu doar multe.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Care dintre astea sunt date personale?",
		Raspunsuri = { "Numele, adresa și pozele tale", "Prognoza meteo", "Tabla înmulțirii", "Regulile jocului" },
		DeCe = "Tot ce spune cine ești sau unde ești e personal.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Un AI ajută la o decizie importantă despre un om. Cine verifică?",
		Raspunsuri = { "Un om", "Nimeni", "Alt AI, singur", "Cine vine primul" },
		DeCe = "La decizii importante, ultimul cuvânt îl are omul.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Un AI a învățat doar din voci de adulți. Pe cine înțelege mai greu?",
		Raspunsuri = { "Pe copii", "Pe adulți", "Pe toți la fel", "Pe nimeni" },
		DeCe = "Vocile de copii lipsesc din date, deci acolo greșește mai des.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Un AI învață din decizii vechi și nedrepte. Ce riscă să facă?",
		Raspunsuri = { "Să repete nedreptatea", "Să devină corect singur", "Să învețe istorie", "Să nu învețe nimic" },
		DeCe = "AI-ul copiază ce vede în date, și bune, și rele.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "AI-ul recunoaște prost un grup de oameni. Cum îl ajuți?",
		Raspunsuri = { "Adaugi exemple cu acel grup", "Îl repornești", "Scoți acel grup", "Îi dai alt nume" },
		DeCe = "Ca în Balance Park: fiecare are nevoie de destule exemple.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ai pus din greșeală eticheta „câine” pe pisici. Ce învață AI-ul?",
		Raspunsuri = { "Să zică „câine” la pisici", "Numele corect, oricum", "Să ignore pozele", "Nimic" },
		DeCe = "AI-ul are încredere în etichete. Nu știe că ai greșit.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Care date sunt cele mai bune?",
		Raspunsuri = { "Variate și corecte", "Multe, oricum ar fi", "Puține și rapide", "Doar cele mai noi" },
		DeCe = "Degeaba ai multe date, dacă sunt greșite sau toate la fel.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Întrebi doar echipa de fotbal ce sport preferă școala. Ce greșești?",
		Raspunsuri = { "Ai întrebat un singur grup", "Ai întrebat prea mulți", "Fotbalul nu e sport", "Nimic, e corect" },
		DeCe = "Răspunsul e despre echipă, nu despre toată școala.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Vrei să antrenezi un AI cu poze ale colegilor. Ce-ți trebuie întâi?",
		Raspunsuri = { "Acordul lor", "Un telefon mai bun", "O parolă", "Nimic" },
		DeCe = "Pozele sunt ale lor. Întrebi întâi, iar la copii și părinții.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Un AI deosebea lupii de câini după zăpada din poză. Ce a învățat?",
		Raspunsuri = { "Fundalul, nu animalul", "Forma urechilor", "Rasele de câini", "Să numere lupi" },
		DeCe = "Lupii erau pozați pe zăpadă, așa că AI-ul s-a luat după ea.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Vara cresc și înghețata, și arsurile de soare. Înghețata te arde?",
		Raspunsuri = { "Nu, soarele le crește pe ambele", "Da, așa arată datele", "Da, dacă mănânci multă", "Doar la mare" },
		DeCe = "Două lucruri pot crește împreună fără ca unul să-l provoace pe celălalt.",
	},
}
