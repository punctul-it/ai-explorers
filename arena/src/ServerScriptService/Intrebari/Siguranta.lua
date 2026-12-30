-- Întrebări pentru Arenă: parole, țepe, filtre de spam, ce faci când ceva te sperie.
-- Câmpurile sunt explicate în Intrebari/init.lua. PRIMUL răspuns e cel corect.

local ZONA = "Siguranță online"

return {
	{
		Zona = ZONA, Nivel = 1,
		Text = "Care e cea mai bună parolă?",
		Raspunsuri = { "O frază lungă, doar a ta", "123456", "parola", "Numele tău" },
		DeCe = "Lungă și greu de ghicit. Și n-o spui nimănui.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Unde folosești aceeași parolă?",
		Raspunsuri = { "Nicăieri, una la fiecare cont", "Peste tot, e mai ușor", "La toate jocurile", "La prieteni" },
		DeCe = "Dacă se află una, celelalte conturi rămân în siguranță.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "„Ai câștigat 10.000 de Robux! Apasă aici!” Ce e?",
		Raspunsuri = { "O țeapă", "Un cadou", "O temă", "O actualizare" },
		DeCe = "Premiul din senin e un semn clasic de țeapă.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Cineva necunoscut din joc vrea să vă vedeți. Ce faci?",
		Raspunsuri = { "Refuz și spun unui adult", "Merg cu un prieten", "Îi dau adresa", "Îi cer o poză" },
		DeCe = "Nu știi cine e de partea cealaltă. Spune unui adult de încredere.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "O aplicație de lanternă îți cere contactele. Ce faci?",
		Raspunsuri = { "Refuz, n-are nevoie de ele", "Accept, altfel nu luminează", "Accept mereu", "Îi dau doar parola" },
		DeCe = "Întreabă-te mereu: la ce-i trebuie?",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ceva de pe net te sperie. Cui îi spui?",
		Raspunsuri = { "Unui adult de încredere", "Nimănui", "Cuiva necunoscut din joc", "Doar unui chatbot" },
		DeCe = "Nu e vina ta și nu trebuie să te descurci fără ajutor.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce e verificarea în doi pași?",
		Raspunsuri = { "Parola plus un cod", "Două parole la fel", "Două telefoane", "Să intri de două ori" },
		DeCe = "Chiar dacă îți află cineva parola, fără cod nu intră.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce e phishing-ul?",
		Raspunsuri = { "Mesaje false care vor datele tale", "Un joc cu pești", "Un tip de internet", "O reclamă la mare" },
		DeCe = "Momeala e mesajul, iar peștele... ai putea fi tu. Nu mușca!",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Adresa site-ului are o literă schimbată. Ce faci?",
		Raspunsuri = { "Nu intru, e un site fals", "Intru, e aproape la fel", "Intru repede", "O trimit și altora" },
		DeCe = "Copiile false arată la fel. Adresa le dă de gol.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Un prieten îți cere brusc bani pe chat. Ce faci?",
		Raspunsuri = { "Îl suni să verifici", "Îi trimiți repede", "Îi dai parola ta", "Nu-i mai vorbești" },
		DeCe = "Poate i-a furat cineva contul. Verifică pe altă cale.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "AI-ul poate copia voci. Cum verifici un apel ciudat de la „mama”?",
		Raspunsuri = { "Închizi și o suni tu", "Te iei după voce", "Faci ce zice", "Vorbești mai tare" },
		DeCe = "Dacă suni tu la numărul știut, afli sigur dacă era ea.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cum prinde un filtru de spam mesajele rele?",
		Raspunsuri = { "A învățat din multe mesaje", "Le citește un om", "Le blochează pe toate", "Ghicește" },
		DeCe = "A văzut mii de mesaje bune și rele și a învățat semnele.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "De ce faci actualizările telefonului?",
		Raspunsuri = { "Repară găuri de securitate", "Ca să se umple memoria", "Ca să pară nou", "Nu ajută la nimic" },
		DeCe = "Hoții caută găurile vechi. Actualizarea le astupă.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Filtrul a blocat un mesaj bun. Cum se numește greșeala?",
		Raspunsuri = { "Fals pozitiv", "Fals negativ", "Overfitting", "Phishing" },
		DeCe = "A dat alarma degeaba: a zis „rău” la ceva bun.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Filtrul a lăsat să treacă o țeapă. Ce greșeală e?",
		Raspunsuri = { "Fals negativ", "Fals pozitiv", "Bias", "Nicio greșeală" },
		DeCe = "A zis „bun” la ceva rău. La țepe, asta doare cel mai tare.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Câteva abțibilduri pe un semn STOP păcălesc AI-ul. Ce e asta?",
		Raspunsuri = { "Un atac adversarial", "O actualizare", "O sortare", "Un phishing" },
		DeCe = "O schimbare mică, pe care omul o ignoră, poate încurca un AI.",
	},
}
