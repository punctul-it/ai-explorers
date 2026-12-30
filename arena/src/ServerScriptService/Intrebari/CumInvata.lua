-- Întrebări pentru Arenă: învățarea automată (exemple, tipuri de învățare, rețele neuronale, testare).
-- Câmpurile sunt explicate în Intrebari/init.lua. PRIMUL răspuns e cel corect.

local ZONA = "Cum învață AI-ul"

return {
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce înseamnă machine learning?",
		Raspunsuri = { "Calculatorul învață din exemple", "Roboți care merg la școală", "Un calculator foarte rapid", "Un joc de logică" },
		DeCe = "Nu-i scrii regula: îi dai exemple și o găsește el.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Cu ce e diferit un AI care învață de un program obișnuit?",
		Raspunsuri = { "Scoate regula din date", "N-are nevoie de curent", "Nu greșește niciodată", "Cu nimic" },
		DeCe = "La programul obișnuit, regula o scrie omul. AI-ul o învață din exemple.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce e o poză pentru un calculator?",
		Raspunsuri = { "O grilă de numere", "O amintire", "O singură culoare", "O propoziție" },
		DeCe = "Fiecare pixel e un punct colorat, iar culoarea e scrisă în numere.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "De unde știe aplicația ce clipuri să-ți recomande?",
		Raspunsuri = { "Din ce ai urmărit până acum", "Îți citește gândurile", "Ghicește la noroc", "De la vecini" },
		DeCe = "Fiecare clip la care te uiți e un exemplu pentru AI.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Poate un AI să învețe ceva greșit?",
		Raspunsuri = { "Da, dacă datele sunt greșite", "Nu, niciodată", "Doar dacă e vechi", "Doar pe telefon" },
		DeCe = "AI-ul învață ce îi dai. Date greșite, răspunsuri greșite.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Care dintre astea folosește AI?",
		Raspunsuri = { "Deblocarea cu fața", "Un bec simplu", "O riglă", "Un ceas cu nisip" },
		DeCe = "Telefonul a învățat cum arată fața ta și o recunoaște.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Care dintre astea NU învață din exemple?",
		Raspunsuri = { "Calculatorul de buzunar", "Asistentul vocal", "Traducerea automată", "Filtrul de spam" },
		DeCe = "Calculatorul de buzunar urmează reguli fixe: 2 + 2 e mereu 4.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce simte un AI când pierde la un joc?",
		Raspunsuri = { "Nimic, doar calculează", "Tristețe", "Furie", "Rușine" },
		DeCe = "Poate scrie „sunt trist”, dar sunt doar cuvinte. Nu simte.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce e un set de date (dataset)?",
		Raspunsuri = { "Colecția de exemple pentru AI", "O parolă lungă", "Un tip de calculator", "Un set de jocuri" },
		DeCe = "Sacul cu exemple din Scan Lab e un set de date mic.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Îi dai poze cu etichetă: „pisică”, „câine”. Ce fel de învățare e?",
		Raspunsuri = { "Supravegheată", "Nesupravegheată", "Prin recompensă", "Pe de rost" },
		DeCe = "Supravegheată = fiecare exemplu vine cu răspunsul corect.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Un AI grupează cântece care seamănă, fără etichete. Ce învățare e?",
		Raspunsuri = { "Nesupravegheată", "Supravegheată", "Prin recompensă", "Manuală" },
		DeCe = "Fără etichete, AI-ul caută singur ce seamănă.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Un AI învață un joc primind puncte când face bine. Cum se numește?",
		Raspunsuri = { "Învățare prin recompensă", "Învățare cu etichete", "Sortare", "Căutare binară" },
		DeCe = "Încearcă, primește puncte, repetă ce a mers. Cam ca un cățel cu recompense.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "De ce testezi un AI pe exemple noi?",
		Raspunsuri = { "Ca să vezi dacă a prins regula", "Ca să uite ce știa", "Ca să meargă mai repede", "Ca să-l obosești" },
		DeCe = "La exemplele vechi putea să știe răspunsul pe de rost.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "100% la exemplele vechi, 50% la cele noi. Ce a pățit AI-ul?",
		Raspunsuri = { "Le-a învățat pe de rost", "E gata de folosit", "E prea rapid", "A uitat tot" },
		DeCe = "Se numește overfitting: a tocit exemplele, n-a prins regula.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Din ce e inspirată o rețea neuronală?",
		Raspunsuri = { "Din creier", "Din pânza de păianjen", "Din internet", "Din metrou" },
		DeCe = "Are „neuroni” simpli, legați între ei, ca în creier.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce face un neuron artificial?",
		Raspunsuri = { "Adună semnale și dă un rezultat", "Gândește ca un om", "Păstrează poze", "Trimite mesaje" },
		DeCe = "Unul singur face puțin. Milioane, împreună, recunosc o față.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce e un model AI?",
		Raspunsuri = { "Ce rezultă după antrenare", "Un robot frumos", "O poză făcută cu AI", "Un cablu special" },
		DeCe = "Îl antrenezi cu date și rămâne modelul, care dă răspunsuri.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce e o predicție a unui AI?",
		Raspunsuri = { "Răspunsul cel mai probabil", "Un adevăr sigur", "O copie din date", "O dorință" },
		DeCe = "AI-ul alege ce se potrivește cel mai bine cu datele lui. Poate greși.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "AI-ul zice „80% pisică”. Ce înseamnă?",
		Raspunsuri = { "Destul de sigur, dar poate greși", "E pisică sigur", "80% din poză e pisică", "Sunt 80 de pisici" },
		DeCe = "E cât de sigur e AI-ul, nu cât de adevărat e.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cu ce seamănă un arbore de decizie?",
		Raspunsuri = { "Cu jocul „Ghicește cine e”", "Cu o loterie", "Cu un puzzle", "Cu o listă de cumpărături" },
		DeCe = "Pune întrebări cu da sau nu, până rămâne un singur răspuns.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "AI-ul recunoaște fructe. Ce trăsături îl ajută?",
		Raspunsuri = { "Culoarea și forma", "Prețul fructului", "Numele vânzătorului", "Ora din zi" },
		DeCe = "Trăsăturile sunt lucrurile după care AI-ul deosebește exemplele.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "De ce ții deoparte o parte din date când antrenezi un AI?",
		Raspunsuri = { "Ca să-l testezi cinstit", "Pentru că nu încap", "Ca să fie secrete", "Ca să meargă mai repede" },
		DeCe = "Dacă a văzut deja întrebările, testul nu mai arată nimic.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Traducerea automată strică o glumă. De ce?",
		Raspunsuri = { "Gluma depinde de context", "Nu știe alfabetul", "N-are microfon", "Glumele sunt interzise" },
		DeCe = "Cuvintele se traduc, dar dublul sens se pierde ușor.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ce se schimbă într-o rețea neuronală când învață?",
		Raspunsuri = { "Greutățile legăturilor", "Culoarea neuronilor", "Lungimea cablurilor", "Viteza procesorului" },
		DeCe = "Fiecare legătură are un număr. Învățarea le reglează puțin câte puțin.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ce înseamnă „deep” în deep learning?",
		Raspunsuri = { "Rețeaua are multe straturi", "E foarte greu", "Datele sunt secrete", "Învață noaptea" },
		DeCe = "Primele straturi văd linii, următoarele forme, ultimele obiecte.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Cele mai apropiate 3 exemple: două mere și o pară. Ce zice KNN?",
		Raspunsuri = { "Măr", "Pară", "Nu știe", "Banană" },
		DeCe = "KNN se uită la vecini și votează: 2 la 1 pentru măr.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "De ce încearcă AI-ul uneori o mutare nouă, nu pe cea mai bună știută?",
		Raspunsuri = { "Poate descoperă ceva mai bun", "S-a stricat", "Te lasă să câștigi", "A uitat regulile" },
		DeCe = "Se numește explorare. Dacă nu încerci nimic nou, nu afli ce ratezi.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "1 om din 100 e bolnav. AI-ul zice mereu „sănătos” și are 99%. E bun?",
		Raspunsuri = { "Nu, nu găsește niciun bolnav", "Da, are 99%", "Da, e aproape perfect", "Da, e rapid" },
		DeCe = "Un procent mare poate păcăli. Uită-te și la ce ratează.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ce măsoară funcția de eroare (loss)?",
		Raspunsuri = { "Cât de greșit e răspunsul", "Cât de rapid e AI-ul", "Câtă memorie folosește", "Câte poze are" },
		DeCe = "La antrenare, AI-ul se reglează ca eroarea să scadă.",
	},
}
