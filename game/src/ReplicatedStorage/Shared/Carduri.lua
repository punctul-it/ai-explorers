-- Cardurile de concept: ce rămâne după fiecare nivel. Fiecare card are numele
-- conceptului, o frază care îl explică și un exemplu din viața reală. Copilul primește
-- cardul când trece prima dată nivelul care îl predă (profil.Carduri), iar toate se văd
-- în AI Dex (UI/Dex); cardurile adunate devin întrebările din Arenă.
-- Textele urmează docs/ton-texte.md: scurte, cu energie, pe înțelesul unui copil de 8–16 ani.
--
-- Câmpurile unui card:
--   Id, Nume, Fraza, Exemplu (din viața reală), Zona (numele din Zone, mai jos),
--   Unde (indiciul arătat cât cardul nu e descoperit), Baza = true pentru conceptul
--   de bază al unei zone (ramă aurie în Dex), InCurand = true dacă jocul care îl dă
--   nu e încă refăcut, Algoritm = true pentru cardurile care numesc algoritmul real din
--   spatele unui joc (din fișele ALG-... ale lui Robert); nivelul îl dă prin CardAlgoritm.
-- Carduri.Lista păstrează ordinea din Dex; Carduri[id] dă cardul după id.

local Carduri = {}

-- Zonele, în ordinea din Dex; Modul = modelul din Workspace.StatiaNeuron (de la el se ia culoarea)
Carduri.Zone = {
	{ Nume = "Scan Lab", Modul = "Modul_ScanLab" },
	{ Nume = "Brain Gym", Modul = "Modul_BrainGym" },
	{ Nume = "Balance Park", Modul = "Modul_BalancePark" },
	{ Nume = "Precision Track", Modul = "Modul_PrecisionTrack" },
	{ Nume = "Shield Base", Modul = "Modul_ShieldBase" },
}

Carduri.Lista = {
	-- Scan Lab: Sacul de exemple
	{
		Id = "DateAntrenament",
		Nume = "Date de antrenament",
		Fraza = "Un AI învață doar din exemplele pe care i le dai. Ce nu i-ai arătat, nu știe.",
		Exemplu = "Telefonul îți recunoaște fața pentru că a văzut-o în multe poze.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 1",
		Baza = true,
	},
	{
		Id = "Contraexemple",
		Nume = "Contraexemple",
		Fraza = "Ca să știe ce E ceva, un AI trebuie să vadă și ce NU e.",
		Exemplu = "Filtrul de spam a învățat și din mesaje-capcană, și din mesaje bune.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 2",
	},
	{
		Id = "TrasaturiPacalitoare",
		Nume = "Trăsături care păcălesc",
		Fraza = "Un AI se poate agăța de ce nu contează, de exemplu de culoare.",
		Exemplu = "Un AI care a văzut vaci doar pe iarbă se încurcă la o vacă pe plajă.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 3",
	},
	{
		Id = "DatePutine",
		Nume = "Puține date, alese cu cap",
		Fraza = "Când ai puține exemple, contează să fie cât mai diferite între ele.",
		Exemplu = "La un test te ajută mai mult 3 exerciții diferite decât același exercițiu de 10 ori.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 4",
	},
	{
		Id = "DateVariate",
		Nume = "Date variate",
		Fraza = "Cu exemple variate, un AI recunoaște și lucruri pe care nu le-a văzut niciodată.",
		Exemplu = "Asistentul vocal te înțelege și când ești răcit: a auzit mii de voci diferite.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 5",
	},

	{
		-- fișa ALG-SCAN-KNN: creierul robotului din Scan Lab (Mecanici/Robot.Clasifica)
		Id = "KNN",
		Nume = "k-Nearest Neighbors",
		Fraza = "Robotul se uită la exemplele care seamănă cel mai mult și face ce fac cele mai multe. „Spune-mi cu cine semeni…”",
		Exemplu = "Spotify îți găsește melodii noi căutând ce e cel mai aproape de ce asculți.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 3",
		Algoritm = true,
	},

	{
		-- fișa ALG-SCAN-ADV: nivelul „Păcălește-l!” (Mecanici/SaculDeExemple, acțiunea Pacaleste)
		Id = "Adversarial",
		Nume = "Adversarial examples",
		Fraza = "O schimbare mică, pe care tu abia o observi, poate păcăli un AI.",
		Exemplu = "O bandă neagră de 5 cm pe un semn de 35 a făcut camera unei mașini să citească 85.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 6",
		Algoritm = true,
	},

	-- Brain Gym: Găsește-mă
	{
		Id = "Generalizare",
		Nume = "Generalizare",
		Fraza = "Un AI bun învață regula, nu exemplele pe de rost.",
		Exemplu = "Google Photos îți găsește câinele și în poze noi, nu doar în cele văzute.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 1",
		Baza = true,
	},
	{
		Id = "Tocit",
		Nume = "A tocit",
		Fraza = "Dacă exemplele seamănă prea mult între ele, AI-ul reține și detalii care nu contează.",
		Exemplu = "Un AI care a văzut câini doar pe iarbă poate crede că iarba face parte din „câine”.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 2",
	},
	{
		-- fișa ALG-BRAIN-FINDS: algoritmul care rulează în Găsește-mă (Mecanici/GasesteMa.Ipoteza)
		Id = "FindS",
		Nume = "Find-S",
		Fraza = "Robotul păstrează doar ce au în comun toate exemplele. Dacă au ceva în comun din întâmplare, crede și asta.",
		Exemplu = "Dacă vezi doar lebede albe, ai putea crede că toate lebedele sunt albe.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 2",
		Algoritm = true,
	},
	{
		-- fișa ALG-BRAIN-BAYES: nivelul „Harta de căldură” (Mecanici/BayesConcept)
		Id = "Bayes",
		Nume = "Teorema lui Bayes",
		Fraza = "Fiecare indiciu nou schimbă cât de mult crezi o regulă. Cauți întâi unde e cel mai probabil.",
		Exemplu = "Garda de Coastă americană caută oamenii pierduți pe mare cu o hartă de probabilități.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 6",
		Algoritm = true,
	},
	{
		Id = "CeConteaza",
		Nume = "Ce contează și ce nu",
		Fraza = "Ca un AI să afle ce contează, schimbi în exemple tot ce nu contează.",
		Exemplu = "O mașină care se conduce singură vede semnul de stop ziua, noaptea și pe ploaie, ca să-l recunoască oricum.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 3",
	},
	{
		Id = "DouaReguli",
		Nume = "Reguli din două părți",
		Fraza = "Uneori regula are două condiții deodată, iar exemplele trebuie să le arate pe amândouă.",
		Exemplu = "Un filtru de e-mail învață că un mesaj e periculos dacă cere parola și vine de la un necunoscut.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 4",
	},
	{
		Id = "GoluriInDate",
		Nume = "Goluri în date",
		Fraza = "Un AI e ușor de păcălit exact acolo unde n-a văzut exemple.",
		Exemplu = "Unele mașini care se conduc singure au confundat semne de circulație pe care cineva lipise abțibilduri.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 5",
	},

	-- Balance Park: Turnul dezechilibrat
	{
		Id = "Bias",
		Nume = "Bias",
		Fraza = "Când unele cazuri lipsesc din date, AI-ul le tratează prost.",
		Exemplu = "Unele aplicații recunosc mai greu fețele oamenilor rar văzuți în date.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 1",
		Baza = true,
	},
	{
		Id = "DateEchilibrate",
		Nume = "Date echilibrate",
		Fraza = "Când ai mai multe categorii, fiecare are nevoie de destule exemple.",
		Exemplu = "Un traducător automat e mai bun la limbile din care a citit mult și mai slab la cele rare.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 2",
	},
	{
		Id = "NuDoarCeEDes",
		Nume = "Nu doar ce apare des",
		Fraza = "Dacă pui toate exemplele pe ce apare cel mai des, AI-ul ratează restul.",
		Exemplu = "Un asistent vocal care a auzit mai ales adulți îi înțelege mai greu pe copii.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 3",
	},
	{
		Id = "CazuriRare",
		Nume = "Cazuri rare",
		Fraza = "Și ce apare rar are nevoie de exemple, altfel AI-ul nu-l recunoaște deloc.",
		Exemplu = "Un AI care ajută medicii poate scăpa o boală rară, dacă a văzut prea puține cazuri.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 4",
	},
	{
		Id = "CazuriAsemanatoare",
		Nume = "Cazuri care seamănă",
		Fraza = "Lucrurile care seamănă între ele cer mai multe exemple, ca AI-ul să le deosebească.",
		Exemplu = "Telefonul îi poate confunda pe doi frați care seamănă, dacă a văzut puține poze cu ei.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 5",
	},

	{
		-- fișa ALG-BAL-CURVE: curba de învățare a turnurilor (Mecanici/TurnulDezechilibrat)
		Id = "CurbaDeInvatare",
		Nume = "Curba de învățare",
		Fraza = "Primele exemple ajută cel mai mult; după un timp, încă unul abia mai contează. Pune-l unde curba încă urcă.",
		Exemplu = "DeepMind a făcut un AI de 4 ori mai mic, cu de 4 ori mai multe date, și l-a întrecut pe cel mare.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 6",
		Algoritm = true,
	},

	{
		-- fișa ALG-BAL-RECALL: nota pe fiecare culoare (Mecanici/TurnulDezechilibrat.Simuleaza)
		Id = "RecallPeGrup",
		Nume = "Recall pe fiecare grup",
		Fraza = "O notă mare poate ascunde un grup pe care AI-ul îl ratează mereu. Verifică fiecare grup.",
		Exemplu = "Joy Buolamwini a verificat AI-uri care analizau fețe pe fiecare grup de oameni și a găsit greșeli ascunse de nota totală.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 4",
		Algoritm = true,
	},

	-- Precision Track: Cursa pe comenzi
	{
		-- fișa ALG-PREC-BFS: Cercetașul care caută cel mai scurt program (Mecanici/CursaPeComenzi.Cauta)
		Id = "CautareInLatime",
		Nume = "Căutarea în lățime (BFS)",
		Fraza = "Încearcă întâi tot ce e la un pas, apoi la doi. Primul drum găsit e cel mai scurt.",
		Exemplu = "Firele din cipuri au fost trasate cu un algoritm pornit din BFS, inventat în 1961.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 1",
		Algoritm = true,
	},
	{
		-- fișa ALG-PREC-Q: nivelul „Robotul care învață singur” (CursaPeComenzi.Antreneaza)
		Id = "QLearning",
		Nume = "Q-learning",
		Fraza = "Robotul încearcă, primește recompense și ține minte cât valorează fiecare mișcare. Învață exact ce răsplătești, nu ce vrei tu.",
		Exemplu = "Un AI de la DeepMind a învățat singur 49 de jocuri Atari, doar din imagine și scor.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 7",
		Algoritm = true,
	},
	{
		-- fișa ALG-PREC-ASTAR: Cercetașul cu busolă (Mecanici/CursaPeComenzi.CautaCuMod)
		Id = "AStar",
		Nume = "A*",
		Fraza = "Caută drumul cel mai scurt uitându-se și la pașii făcuți, și la cât mai e până la țintă.",
		Exemplu = "A* a fost inventat în 1968 pentru Shakey, primul robot care își plănuia singur drumul.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 8",
		Algoritm = true,
	},
	{
		Id = "Algoritm",
		Nume = "Algoritm",
		Fraza = "Pași exacți, în ordine, pe care un calculator îi urmează literal.",
		Exemplu = "GPS-ul care îți arată drumul și o rețetă de prăjitură funcționează așa.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 1",
		Baza = true,
	},
	{
		Id = "FiecarePas",
		Nume = "Fiecare pas contează",
		Fraza = "Calculatorul nu face nimic din proprie inițiativă: fiecare întoarcere trebuie scrisă.",
		Exemplu = "GPS-ul îți spune fiecare viraj, nu doar „mergi spre casă”.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 2",
	},
	{
		Id = "NuVede",
		Nume = "Programul nu vede",
		Fraza = "Un program nu observă ce n-ai prevăzut tu. Dacă nu-i spui de groapă, cade în ea.",
		Exemplu = "Un robot-aspirator se poate bloca într-un loc la care nu s-a gândit cine l-a programat.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 3",
	},
	{
		Id = "ComenziExacte",
		Nume = "Comenzi exacte",
		Fraza = "O comandă face doar ce scrie în ea, exact acolo unde ești.",
		Exemplu = "Un asistent vocal aprinde lumina din camera în care ești, nu din cea la care te gândești.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 4",
	},
	{
		Id = "PromptPrecis",
		Nume = "Prompt precis",
		Fraza = "Dacă ceri ceva vag, primești altceva decât voiai. Spune exact ce vrei.",
		Exemplu = "Dacă îi ceri lui ChatGPT „un desen cu un animal”, poate desena orice animal.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 5",
	},
	{
		Id = "Debugging",
		Nume = "Debugging",
		Fraza = "Când programul nu merge, cauți pasul greșit în loc s-o iei de la capăt.",
		Exemplu = "Programatorii petrec mult timp căutând greșelile din programe, pas cu pas.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 6",
	},

	-- Shield Base: Zidul de spam
	{
		Id = "Filtrare",
		Nume = "Filtrare",
		Fraza = "Un filtru bun prinde semnele păcălelii, nu orice mesaj.",
		Exemplu = "Filtrul de spam din e-mail oprește mesajele-capcană înainte să le vezi.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 1",
		Baza = true,
	},
	{
		Id = "FiltruPreaLarg",
		Nume = "Filtru prea larg",
		Fraza = "Un filtru care oprește orice link blochează și mesajele bune.",
		Exemplu = "Uneori un e-mail important ajunge la Spam pentru că filtrul e prea strict.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 2",
	},
	{
		Id = "AISigurPeEl",
		Nume = "AI sigur pe el",
		Fraza = "Un AI poate spune lucruri false foarte convins, iar un video poate fi fals. Caută sursa.",
		Exemplu = "Un chatbot poate inventa o carte sau o dată din istorie și să pară sigur pe el.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 3",
	},
	{
		Id = "SemneleTepei",
		Nume = "Semnele unei țepe",
		Fraza = "Cere parola, se grăbește, promite un premiu, are un link ciudat: fiecare e un semn de păcăleală.",
		Exemplu = "„Ai câștigat un telefon! Intră pe link în 5 minute” are trei semne deodată.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 4",
	},
	{
		-- fișa ALG-SHIELD-PR: cele două bare de după fiecare val (Mecanici/ZidulDeSpam.Tabel)
		Id = "PrecizieRecall",
		Nume = "Precizie și recall",
		Fraza = "Recall: câte păcăleli prinzi. Precizie: cât de des ai dreptate când blochezi. De obicei, când una crește, cealaltă scade.",
		Exemplu = "Un filtru de spam bun prinde aproape tot spamul și pierde foarte rar un mesaj bun.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 2",
		Algoritm = true,
	},
	{
		-- fișa ALG-BAL-DIRECTOR: modul „Supraviețuire” din Balance Park (Mecanici/Director)
		Id = "AIDirector",
		Nume = "AI Director",
		Fraza = "Un AI care urmărește cum te descurci și alege ce vine, ca jocul să nu fie nici prea ușor, nici prea greu.",
		Exemplu = "Duolingo îți alege exerciții la care ai cam 80% șanse să răspunzi corect.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 7",
		Algoritm = true,
	},
	{
		-- fișa ALG-BRAIN-TS: borcanele din „Prinde-mă dacă poți” (Mecanici/GasesteMa)
		Id = "Thompson",
		Nume = "Thompson sampling",
		Fraza = "Robotul încearcă mai des ce a mers, dar mai încearcă uneori și ce știe puțin. Așa e greu de păcălit.",
		Exemplu = "Site-urile arată mai multe variante ale unei pagini și o arată mai des pe cea care merge.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 7",
		Algoritm = true,
	},
	{
		-- fișa ALG-SCAN-TREE: al doilea creier din Scan Lab (Mecanici/Arbore)
		Id = "ArboreDecizie",
		Nume = "Arbore de decizie",
		Fraza = "Robotul își face singur o listă de întrebări cu da sau nu, alese din exemple. Dacă sacul are o coincidență, o crede.",
		Exemplu = "Kinect de la Xbox îți recunoștea mâinile și picioarele cu arbori de decizie.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 7",
		Algoritm = true,
	},
	{
		-- fișa ALG-SHIELD-RULES: zidul de filtre e un sistem expert (Mecanici/ZidulDeSpam)
		Id = "SistemExpert",
		Nume = "Sistem expert",
		Fraza = "Reguli DACĂ–ATUNCI scrise de oameni pricepuți. Robotul le aplică și îți spune de ce, dar nu știe nimic în afara lor.",
		Exemplu = "În anii ’70, programul MYCIN îi ajuta pe medici cu sute de reguli și își explica recomandările.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 5",
		Algoritm = true,
	},
	{
		-- fișa ALG-SHIELD-LEV: filtrul „Seamănă” măsoară distanța (Mecanici/Levenshtein)
		Id = "Levenshtein",
		Nume = "Distanța Levenshtein",
		Fraza = "Numără câte litere trebuie schimbate, adăugate sau șterse ca un cuvânt să devină altul. Un site la o literă de cel adevărat e un geamăn fals.",
		Exemplu = "Chrome te avertizează când un site seamănă la o literă cu unul cunoscut.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 6",
		Algoritm = true,
	},
	{
		-- fișa ALG-BAL-ADA: turnurile care votează din Balance Park (Mecanici/Boost)
		Id = "AdaBoost",
		Nume = "AdaBoost",
		Fraza = "Mai mulți roboței slabi, fiecare atent la greșelile celor dinainte, votează și fac un robot puternic.",
		Exemplu = "Multe aparate foto găseau fețele în poză cu un detector construit cu AdaBoost.",
		Zona = "Balance Park",
		Unde = "Balance Park, nivelul 8",
		Algoritm = true,
	},
	{
		-- fișa ALG-PREC-GA: grădina de programe din Precision Track (Mecanici/Evolutie)
		Id = "AlgoritmGenetic",
		Nume = "Algoritm genetic",
		Fraza = "Cele mai bune soluții au „copii”, iar micile schimbări la întâmplare aduc idei noi.",
		Exemplu = "NASA a trimis în spațiu, în 2006, o antenă desenată de un algoritm evolutiv.",
		Zona = "Precision Track",
		Unde = "Precision Track, nivelul 9",
		Algoritm = true,
	},
	{
		-- fișa ALG-BRAIN-TREE: arborele din Brain Gym, cu steaguri „aici nu m-aș ascunde”
		Id = "ExempleNegative",
		Nume = "Exemple negative",
		Fraza = "Ca să afle regula, robotul are nevoie și de locurile unde NU te-ai ascunde. Un „nu” bine ales spune mai mult decât trei „da” la fel.",
		Exemplu = "Filtrele de spam învață mai bine când marchezi și mesajele bune, nu doar spamul.",
		Zona = "Brain Gym",
		Unde = "Brain Gym, nivelul 8",
	},
	{
		-- fișa ALG-SCAN-NB: Naive Bayes în Scan Lab (Mecanici/NaiveBayes)
		Id = "NaiveBayes",
		Nume = "Naive Bayes",
		Fraza = "Robotul înmulțește indiciile și dă un procent. Ca un zero să nu strice tot, adaugă +1.",
		Exemplu = "Filtrele de spam din e-mail folosesc tot Bayes: învață din mesajele pe care le marchezi tu.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 8",
		Algoritm = true,
	},
	{
		-- fișa ALG-SCAN-NB: regula lui Laplace (Scan Lab, „Zero e periculos”)
		Id = "RegulaPlusUnu",
		Nume = "Regula +1 (Laplace)",
		Fraza = "Un singur zero într-o înmulțire strică tot. Adaugi +1 la fiecare numărătoare și nimic nu mai e imposibil.",
		Exemplu = "Laplace a calculat cât de sigur poți fi că mâine răsare soarele: foarte sigur, dar niciodată 100%.",
		Zona = "Scan Lab",
		Unde = "Scan Lab, nivelul 9",
	},
	{
		-- fișa ALG-SHIELD-NB: zidul care învață din mesajele marcate (Mecanici/BayesCuvinte)
		Id = "BayesSpam",
		Nume = "Filtrul Bayes",
		Fraza = "Învață din mesajele marcate ce cuvinte apar în păcăleli. Nu știe ce înseamnă cuvintele, doar le numără.",
		Exemplu = "Filtrele de spam din e-mail învață din fiecare mesaj pe care îl marchezi ca spam.",
		Zona = "Shield Base",
		Unde = "Shield Base, nivelul 7",
		Algoritm = true,
	},
}
for _, card in Carduri.Lista do
	Carduri[card.Id] = card
end

return Carduri
