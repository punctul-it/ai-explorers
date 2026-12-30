-- Întrebări pentru Arenă: programare și algoritmi (pași, bucle, căutare, sortare, structuri de date).
-- Câmpurile sunt explicate în Intrebari/init.lua. PRIMUL răspuns e cel corect.

local ZONA = "Algoritmi"

return {
	{
		Zona = ZONA, Nivel = 1,
		Text = "Rețeta de clătite e un algoritm. De ce?",
		Raspunsuri = { "Are pași clari, în ordine", "E scrisă pe hârtie", "Are ingrediente bune", "O știe și bunica" },
		DeCe = "Un algoritm e orice listă de pași clari, nu doar ceva din calculator.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Schimbi ordinea pașilor într-un algoritm. Ce se întâmplă?",
		Raspunsuri = { "Poate ieși altceva", "Iese mereu la fel", "Merge mai repede", "Se pun singuri în ordine" },
		DeCe = "Întâi iei paharul, apoi torni sucul. Invers, faci baltă!",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Vrei ca robotul să sară de 100 de ori. Ce pui în program?",
		Raspunsuri = { "O buclă (repetă)", "100 de programe", "O parolă", "O poză" },
		DeCe = "Bucla repetă un pas de câte ori vrei, fără să-l scrii de 100 de ori.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "„Dacă plouă, iau umbrela.” Cum se numește asta în programare?",
		Raspunsuri = { "O condiție", "O buclă", "Un virus", "O sortare" },
		DeCe = "Condiția e „dacă... atunci...”: programul alege ce face.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce e o variabilă?",
		Raspunsuri = { "Un nume care ține o valoare", "O greșeală în cod", "Un tip de robot", "O tastă specială" },
		DeCe = "De exemplu „scor”: valoarea se schimbă, numele rămâne.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Ce e un bug?",
		Raspunsuri = { "O greșeală în program", "Un joc cu insecte", "Un cablu stricat", "Un robot mic" },
		DeCe = "Bug = greșeală în program. Când o repari, faci debugging.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "La ce folosește un algoritm de sortare?",
		Raspunsuri = { "Pune lucrurile în ordine", "Caută pe internet", "Ascunde mesaje", "Desenează hărți" },
		DeCe = "Clasamentul de aici e sortat după puncte, chiar acum!",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "De ce împarți o problemă mare în bucăți mici?",
		Raspunsuri = { "Fiecare bucată e mai ușoară", "Ca să ai mai mult cod", "Ca să pară grea", "Așa cere calculatorul" },
		DeCe = "Se numește descompunere: rezolvi bucățile pe rând și le pui la loc.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Calculatorul lucrează în binar. Ce cifre folosește?",
		Raspunsuri = { "0 și 1", "1 și 2", "De la 0 la 9", "De la 1 la 10" },
		DeCe = "Totul, de la poze la jocuri, e făcut din 0 și 1.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cauți un cuvânt în dicționar. Care e cea mai rapidă metodă?",
		Raspunsuri = { "Deschizi la mijloc și alegi jumătatea", "Citești de la prima pagină", "Deschizi la întâmplare", "Citești de la coadă" },
		DeCe = "Asta e căutarea binară: la fiecare pas arunci jumătate din pagini.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Când merge căutarea binară?",
		Raspunsuri = { "Când lista e ordonată", "Pe orice listă", "Doar pe liste scurte", "Doar cu numere pare" },
		DeCe = "Dacă lista nu e în ordine, nu știi în ce jumătate să cauți.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Compari doi vecini și îi schimbi dacă sunt invers. Ce algoritm e?",
		Raspunsuri = { "Bubble sort", "Căutare binară", "A*", "Find-S" },
		DeCe = "La bubble sort, numerele mari urcă spre capăt, ca bulele.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "GPS-ul îți alege drumul. Ce caută algoritmul?",
		Raspunsuri = { "Drumul cu costul cel mai mic", "Drumul cu cele mai multe străzi", "Primul drum pe care îl vede", "Drumul cel mai drept" },
		DeCe = "Costul poate fi timpul sau distanța. Câștigă drumul cu totalul cel mai mic.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce are A* în plus față de o căutare oarbă?",
		Raspunsuri = { "Estimează cât mai e până la țintă", "Știe drumul dinainte", "Merge la întâmplare", "Are internet" },
		DeCe = "A* încearcă întâi drumurile care par să ducă spre țintă.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "O funcție care se cheamă pe ea însăși se numește...",
		Raspunsuri = { "recursivă", "infinită", "stricată", "aleatoare" },
		DeCe = "Recursivitate: problema se rezolvă cu o variantă mai mică a ei.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce e o buclă infinită?",
		Raspunsuri = { "O repetare care nu se oprește", "O listă foarte lungă", "Un program foarte rapid", "Un joc fără final" },
		DeCe = "Ai uitat condiția de oprire? Programul se învârte la nesfârșit.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cât e 101 din binar, în numere obișnuite?",
		Raspunsuri = { "5", "3", "2", "101" },
		DeCe = "De la stânga: un 4, zero de 2 și un 1. Adică 4 + 1 = 5.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Primul venit, primul servit, ca la magazin. Ce structură de date e?",
		Raspunsuri = { "Coadă (queue)", "Stivă (stack)", "Arbore", "Tabel" },
		DeCe = "La o coadă, cine intră primul iese primul.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Din teancul de farfurii o iei mereu pe cea de sus. Ce structură e?",
		Raspunsuri = { "Stivă (stack)", "Coadă (queue)", "Graf", "Tabel" },
		DeCe = "La o stivă, ce ai pus ultimul iese primul. Așa merge și butonul Undo!",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Orașe legate prin drumuri. Ce e harta asta pentru calculator?",
		Raspunsuri = { "Un graf", "O stivă", "O buclă", "Un pixel" },
		DeCe = "Un graf are puncte și legături. Și prieteniile dintr-un joc fac un graf.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Doi algoritmi rezolvă aceeași problemă. Cum alegi?",
		Raspunsuri = { "Compari timpul și memoria", "Îl iei pe cel mai lung", "Îl iei pe cel mai vechi", "Alegi la întâmplare" },
		DeCe = "Un algoritm bun dă răspunsul corect, repede și fără memorie în plus.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Alegi mereu ce pare cel mai bun ACUM. Ce fel de algoritm e?",
		Raspunsuri = { "Greedy (lacom)", "Binar", "Recursiv", "Aleator" },
		DeCe = "Greedy ia pe loc cea mai bună bucată, fără să se gândească la ce urmează.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Programul a dat eroare. Ce faci prima dată?",
		Raspunsuri = { "Citești mesajul de eroare", "Ștergi programul", "Îl pornești de 10 ori", "Schimbi calculatorul" },
		DeCe = "Mesajul spune de obicei la ce rând e problema.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cum ascunde un mesaj cifrul lui Cezar?",
		Raspunsuri = { "Mută literele în alfabet", "Scoate vocalele", "Scrie cu majuscule", "Șterge spațiile" },
		DeCe = "Cu mutare 3, A devine D, B devine E și tot așa.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ai 1000 de numere ordonate. Cam câți pași face căutarea binară?",
		Raspunsuri = { "10", "100", "500", "1000" },
		DeCe = "1000, 500, 250... După vreo 10 înjumătățiri rămâne un singur număr.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "O funcție recursivă n-are condiție de oprire. Ce se întâmplă?",
		Raspunsuri = { "Se tot cheamă, până dă eroare", "Se oprește singură", "Întoarce zero", "Merge mai repede" },
		DeCe = "Fiecare chemare ocupă memorie. La un moment dat, nu mai e loc.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Câte valori diferite încap pe 8 biți (un byte)?",
		Raspunsuri = { "256", "8", "100", "1000" },
		DeCe = "Fiecare bit dublează: 2 × 2 × ... de 8 ori = 256.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Un algoritm greedy găsește mereu cea mai bună soluție?",
		Raspunsuri = { "Nu, uneori o ratează", "Da, de fiecare dată", "Da, dacă e rapid", "Nu găsește nimic" },
		DeCe = "Ce pare cel mai bun acum te poate duce într-o fundătură.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ce face un algoritm genetic?",
		Raspunsuri = { "Combină soluțiile bune", "Citește ADN", "Încearcă o singură soluție", "Sortează o listă" },
		DeCe = "Ca în evoluție: ce merge bine rămâne, se combină și se schimbă puțin.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Cifrul lui Cezar, mutare 1: A devine B. Cum se scrie „AI”?",
		Raspunsuri = { "BJ", "ZH", "CK", "IA" },
		DeCe = "A devine B, iar I devine J.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ai de vizitat 4 orașe, pe rând. În câte ordini poți?",
		Raspunsuri = { "24", "4", "8", "16" },
		DeCe = "4 × 3 × 2 × 1 = 24. La 10 orașe sunt deja peste 3 milioane!",
	},
}
