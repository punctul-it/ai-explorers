-- Întrebări pentru Arenă: AI-ul care scrie și desenează (prompturi, halucinații, deepfake, folosire corectă).
-- Câmpurile sunt explicate în Intrebari/init.lua. PRIMUL răspuns e cel corect.

local ZONA = "Chatboți"

return {
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce face un chatbot când îți răspunde?",
		Raspunsuri = { "Compune textul bucată cu bucată", "Citește dintr-o carte", "Întreabă un om", "Copiază de la alt copil" },
		DeCe = "Alege pe rând bucata de text care se potrivește cel mai bine.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce e un prompt?",
		Raspunsuri = { "Ce îi ceri AI-ului", "Răspunsul AI-ului", "Un virus", "Un tip de ecran" },
		DeCe = "Promptul e cererea ta. Cu cât e mai clară, cu atât e mai bun răspunsul.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Care prompt e cel mai bun?",
		Raspunsuri = { "„Poveste scurtă cu un dragon timid”", "„Fă ceva”", "„Poveste”", "„Hai, zi”" },
		DeCe = "Spui ce vrei, cât de lung și despre ce.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Poate un AI să deseneze ceva ce n-a existat niciodată?",
		Raspunsuri = { "Da, combină ce a învățat", "Nu, niciodată", "Doar alb-negru", "Doar animale" },
		DeCe = "A văzut pisici și astronauți, deci poate face o pisică astronaut.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Te-a ajutat un AI la temă. Ce e cel mai corect?",
		Raspunsuri = { "Verifici și spui că l-ai folosit", "O predai fără s-o citești", "Zici că ai scris tu tot", "O dai și colegilor" },
		DeCe = "AI-ul poate greși, iar tema e a ta. Verifică și spune cinstit.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Îi spui unui chatbot adresa ta de acasă?",
		Raspunsuri = { "Nu, e informație personală", "Da, e doar un robot", "Da, dacă întreabă frumos", "Doar seara" },
		DeCe = "Adresa, școala, parola și pozele tale nu se trimit.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Un chatbot îți poate ține loc de prieten adevărat?",
		Raspunsuri = { "Nu, e un program", "Da, mă ascultă mereu", "Da, dacă scrie frumos", "Da, dacă are nume" },
		DeCe = "Scrie ca un om, dar nu simte. Pentru lucruri grele, vorbește cu oameni.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce e o „halucinație” a unui AI?",
		Raspunsuri = { "Un răspuns inventat", "Un vis al robotului", "Un ecran stricat", "O poză neclară" },
		DeCe = "Sună convingător, dar nu e adevărat. De-asta verifici.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "AI-ul îți recomandă o carte care nu există. Ce s-a întâmplat?",
		Raspunsuri = { "A inventat ceva ce sună real", "Cartea e secretă", "Cartea e prea veche", "Ai scris prea repede" },
		DeCe = "AI-ul compune text care sună bine, nu verifică dacă e adevărat.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cum verifici ce ți-a spus un chatbot?",
		Raspunsuri = { "Cauți în surse de încredere", "Îl întrebi dacă e sigur", "Vezi cât de lung e textul", "Te iei după ton" },
		DeCe = "Și când greșește, AI-ul poate spune „sunt sigur”.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce e un deepfake?",
		Raspunsuri = { "Un video fals făcut cu AI", "Un video de sub apă", "Un joc foarte greu", "Un filtru de culoare" },
		DeCe = "Pare că cineva spune ceva ce n-a spus niciodată.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "O vedetă îți promite bani într-un clip. Ce te gândești?",
		Raspunsuri = { "Poate e fals, verific", "I se vede fața, deci e real", "Trimit repede datele", "Îl dau mai departe" },
		DeCe = "Fața și vocea se pot copia cu AI. Caută pe canalul oficial.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "De ce primești alt răspuns la aceeași întrebare?",
		Raspunsuri = { "Alegerea cuvintelor are și noroc", "AI-ul s-a supărat", "Ai alt telefon", "A uitat limba" },
		DeCe = "Când mai multe cuvinte se potrivesc, AI-ul alege unul dintre ele.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Pui în prompt două exemple cu ce vrei. De ce ajută?",
		Raspunsuri = { "AI-ul vede modelul și îl urmează", "AI-ul se grăbește", "Promptul e mai frumos", "Nu ajută deloc" },
		DeCe = "Și într-un prompt, un exemplu bun face cât o explicație lungă.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Un chatbot fără internet nu știe ce a fost azi. De ce?",
		Raspunsuri = { "Datele lui se opresc la o dată", "E un secret", "Nu-i place să spună", "E prea ocupat" },
		DeCe = "Știe doar ce era în datele de antrenament.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Răspunsul AI-ului nu e bun. Ce faci?",
		Raspunsuri = { "Îi spui clar ce să schimbe", "Repeți exact aceeași cerere", "Scrii cu majuscule", "Îl crezi oricum" },
		DeCe = "„Mai scurt”, „fără cuvinte grele”: spune ce nu ți-a plăcut.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Publici un text făcut cu AI și e greșit. Cine răspunde?",
		Raspunsuri = { "Tu, care l-ai publicat", "AI-ul", "Nimeni", "Calculatorul" },
		DeCe = "AI-ul e o unealtă. Ce publici e responsabilitatea ta.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ce e un token pentru un chatbot?",
		Raspunsuri = { "O bucată de text", "O monedă", "O parolă", "O poză" },
		DeCe = "AI-ul sparge textul în bucăți: cuvinte sau părți de cuvinte.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ce înseamnă LLM?",
		Raspunsuri = { "Model mare de limbaj", "Robot care vorbește", "Listă lungă de mesaje", "Limbaj pentru muzică" },
		DeCe = "Large Language Model: un AI antrenat pe foarte mult text.",
	},
}
