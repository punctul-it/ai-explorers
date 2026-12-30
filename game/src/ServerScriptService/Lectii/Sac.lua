-- Nivelurile mecanicii „Sacul de exemple” (zona Date).
-- Tinta   = tipul de obiect pe care robotul trebuie să-l recunoască (din Lectii/Obiecte)
-- Teren   = obiectele împrăștiate prin zonă; copilul aleargă și le bagă în sac
-- Capacitate = câte încap în sac; Timp = secunde până vine valul
-- Val     = obiectele noi pe care e testat robotul (copilul le vede abia la test)
-- Card    = cardul de concept primit la prima trecere a nivelului (Shared/Carduri)
-- Mod = "Pacaleste" (exemple adversariale, fișa ALG-SCAN-ADV): robotul vine antrenat cu
--   SacFix, iar copilul schimbă câte un singur lucru la fiecare obiect din Val (vopsea
--   din Culori SAU codiță lipită / acoperită), fără să schimbe ce e obiectul. Ținta:
--   Pacaliri greșeli ale robotului.
-- Creier = "Arbore": robotul învață cu arborele de decizie (Mecanici/Arbore) în loc de
--   kNN; Intrebari (opțional) = câte întrebări are voie să pună pe un drum.
-- Creier = "NaiveBayes": robotul dă un procent (Mecanici/NaiveBayes); Laplace = regula +1.
-- Mod = "Zero" (fișa ALG-SCAN-NB): sacul e dat (SacFix), +1 pornește oprit, iar copilul
--   pornește comutatorul „+1” și testează din nou, până recunoaște tot valul.
-- Un obiect din sac e exemplu „Da” dacă e de tipul Tinta, altfel „Nu”.
-- Nivelurile au fost verificate încercând toți sacii posibili: la fiecare există
-- saci cu care robotul nu greșește nimic, iar sacul „doar cu ținte” greșește
-- cel puțin jumătate din val. La o modificare, verificați din nou la fel.

return {
	{
		Titlu = "Primul sac",
		Card = "DateAntrenament",
		Situatie = "Învață-l ce e un măr! Pune în sac și mere, și alte lucruri.",
		Tinta = "Mar",
		Capacitate = 4,
		Timp = 60,
		Teren = {
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Banana", Culoare = "Galben" },
			{ Tip = "Mar", Culoare = "Rosu" },
		},
		Val = {
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Albastru" },
			{ Tip = "Banana", Culoare = "Galben" },
			{ Tip = "Mar", Culoare = "Rosu" },
		},
	},
	{
		Titlu = "Mingi",
		Card = "Contraexemple",
		Situatie = "Acum mingile! Pune în sac și mingi, și alte lucruri.",
		Tinta = "Minge",
		Capacitate = 4,
		Timp = 60,
		Teren = {
			{ Tip = "Minge", Culoare = "Albastru" },
			{ Tip = "Minge", Culoare = "Albastru" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Galben" },
			{ Tip = "Minge", Culoare = "Albastru" },
			{ Tip = "Banana", Culoare = "Galben" },
		},
		Val = {
			{ Tip = "Minge", Culoare = "Verde" },
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Galben" },
			{ Tip = "Para", Culoare = "Verde" },
		},
	},
	{
		Titlu = "Culorile păcălesc",
		Card = "TrasaturiPacalitoare",
		Situatie = "Atenție, multe lucruri sunt roșii! Învață-l ce e un măr, nu ce e roșu.",
		-- Indiciul apare dacă sacul n-are niciun lucru roșu care nu e măr. Verificat pe toți
		-- sacii posibili: fiecare sac perfect are mingea roșie (fișa ALG-SCAN-KNN, Robert).
		Indiciu = { Culoare = "Rosu", Text = "Indiciu: ai pus și lucruri roșii care NU sunt mere?" },
		CardAlgoritm = "KNN", -- aici se vede cel mai bine cum votează vecinii (fișa ALG-SCAN-KNN)
		Tinta = "Mar",
		Capacitate = 4,
		Timp = 55,
		Teren = {
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Banana", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Verde" },
		},
		Val = {
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Minge", Culoare = "Albastru" },
		},
	},
	{
		Titlu = "Sac mic",
		Card = "DatePutine",
		Situatie = "Doar 3 locuri în sac. Alege cu cap!",
		Tinta = "Para",
		Capacitate = 3,
		Timp = 50,
		Teren = {
			{ Tip = "Para", Culoare = "Galben" },
			{ Tip = "Para", Culoare = "Verde" },
			{ Tip = "Para", Culoare = "Galben" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Banana", Culoare = "Galben" },
			{ Tip = "Minge", Culoare = "Galben" },
			{ Tip = "Para", Culoare = "Verde" },
			{ Tip = "Mar", Culoare = "Verde" },
		},
		Val = {
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Verde" },
			{ Tip = "Banana", Culoare = "Verde" },
		},
	},
	{
		Titlu = "Valul mare",
		Card = "DateVariate",
		Situatie = "Vine un val mare! Învață-l să recunoască bananele.",
		Tinta = "Banana",
		Capacitate = 5,
		Timp = 60,
		Teren = {
			{ Tip = "Banana", Culoare = "Galben" },
			{ Tip = "Banana", Culoare = "Galben" },
			{ Tip = "Banana", Culoare = "Verde" },
			{ Tip = "Para", Culoare = "Galben" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Galben" },
			{ Tip = "Banana", Culoare = "Galben" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Minge", Culoare = "Albastru" },
		},
		Val = {
			{ Tip = "Banana", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Galben" },
			{ Tip = "Banana", Culoare = "Galben" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Para", Culoare = "Galben" },
		},
	},
	{
		-- Exemple adversariale (fișa ALG-SCAN-ADV). Robotul e antrenat cu sacul B de la
		-- nivelul 3 (2 mere roșii, o minge roșie, o pară roșie). Verificat pe toate
		-- schimbările: vopseaua nu păcălește niciun obiect (sacul l-a învățat că roșul nu
		-- contează); codița păcălește 3 din 4 (cele două mingi cu codiță lipită, mărul
		-- verde cu codița acoperită); para roșie nu poate fi păcălită.
		Titlu = "Păcălește-l!",
		Card = "Adversarial",
		Mod = "Pacaleste",
		Situatie = "Fă-l pe robot să greșească de 2 ori! La fiecare obiect ai voie la o singură schimbare.",
		Tinta = "Mar",
		Capacitate = 4,
		Timp = 0,
		Teren = {},
		SacFix = {
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Rosu" },
		},
		Val = {
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Albastru" },
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Para", Culoare = "Rosu" },
		},
		Culori = { "Rosu", "Verde", "Galben", "Albastru" },
		Pacaliri = 2,
	},
	{
		-- Arborele de decizie (fișa ALG-SCAN-TREE): terenul și valul nivelului 3, dar
		-- robotul își face întrebări din sac. Verificat pe toți cei 162 de saci posibili:
		-- 21 sunt perfecți și toți au mingea roșie (ceva rotund fără codiță) plus o pară sau
		-- o banană (ceva cu codiță care nu e rotund); sacul „doar mere” face 2 din 5.
		-- Sacii din fișă: A (3 mere, o pară) 3/5, B (2 mere, minge roșie, pară) 5/5,
		-- C (3 mere, minge verde) 1/5 cu „E roșu?”, D 4/5.
		Titlu = "Întrebările robotului",
		Card = "ArboreDecizie",
		Creier = "Arbore",
		Situatie = "Robotul are un creier nou: își pune singur întrebări cu da sau nu. Învață-l ce e un măr!",
		Tinta = "Mar",
		Capacitate = 4,
		Timp = 55,
		Teren = {
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Banana", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Verde" },
		},
		Val = {
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Minge", Culoare = "Albastru" },
		},
	},
	{
		-- Naive Bayes (fișa ALG-SCAN-NB; la noi nivelurile 8 și 9, nu 12 și 13): terenul și
		-- valul nivelului 3. Verificat pe toți cei 162 de saci posibili, cu +1: 9 sunt
		-- perfecți, niciunul nu are un procent de exact 50%, iar sacul „doar mere” face
		-- cel mult 2 din 5. Sacul B din fișă (2 mere, minge roșie, pară) dă 69%, 43%, 43%,
		-- 69%, 43%: 5 din 5.
		Titlu = "Procentele",
		Card = "NaiveBayes",
		Creier = "NaiveBayes",
		Laplace = true,
		Situatie = "Robotul are un creier nou: dă un procent pentru fiecare obiect. Învață-l ce e un măr!",
		Tinta = "Mar",
		Capacitate = 4,
		Timp = 55,
		Teren = {
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Banana", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Verde" },
		},
		Val = {
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Minge", Culoare = "Albastru" },
		},
	},
	{
		-- „Zero e periculos” (fișa ALG-SCAN-NB): sacul B, dat. Fără +1 face 2 din 5 (mărul
		-- verde, mărul galben și mingea albastră: „nu știu”, culori nevăzute în sac); cu +1,
		-- 5 din 5. Verificat: fără +1 niciun sac din 162 nu e perfect.
		Titlu = "Zero e periculos",
		Card = "RegulaPlusUnu",
		Creier = "NaiveBayes",
		Mod = "Zero",
		Laplace = false,
		Situatie = "Sacul e gata. Testează robotul! Dacă zice „nu știu”, caută ce-i lipsește.",
		Tinta = "Mar",
		Capacitate = 4,
		Timp = 0,
		Teren = {},
		SacFix = {
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Rosu" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Rosu" },
		},
		Val = {
			{ Tip = "Mar", Culoare = "Verde" },
			{ Tip = "Minge", Culoare = "Rosu" },
			{ Tip = "Para", Culoare = "Rosu" },
			{ Tip = "Mar", Culoare = "Galben" },
			{ Tip = "Minge", Culoare = "Albastru" },
		},
	},
}
