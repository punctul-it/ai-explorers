-- Nivelurile mecanicii „Găsește-mă, robotule!” (zona Antrenare).
-- Fiecare ascunzătoare are trei trăsături: Tip (Butoi, Cutie, Tufa), Culoare
-- (Rosu, Albastru, Verde, Galben) și Marime (Mare, Mic). Poziția NU e trăsătură:
-- robotul învață „ce fel de loc”, nu „unde” (altfel ar fi memorare, nu antrenare).
-- Antrenament și Test = ascunzătorile de pe cele 8 locuri ale stației (Locuri.Loc1..8),
-- înainte și după ce zona se schimbă.
-- Card = cardul de concept primit la prima trecere a nivelului (Shared/Carduri).
-- Creier = "Bayes" (opțional): robotul ține toate regulile cu probabilități (Mecanici/BayesConcept)
--   în loc de Find-S; la test caută întâi unde e „cel mai cald”.
-- CardAlgoritm (opțional) = cardul cu numele algoritmului, primit tot atunci (Find-S la nivelul 2).
-- Creier = "Arbore" (fișa ALG-BRAIN-TREE): după ascunderi, copilul pune SteaguriNu steaguri
--   „aici nu m-aș ascunde”; robotul își crește un arbore de decizie (Mecanici/Arbore) din
--   „da” și „nu” și caută întâi locurile la care arborele zice „da”.
--
-- Mod „Invata”: copilul are o regulă secretă (Regula) și se ascunde de Ascunderi ori
--   în antrenament; robotul reține ce au în comun ascunzătorile. La test (Runde runde)
--   copilul se ascunde oriunde respectă regula, iar robotul caută; fiecare loc
--   verificat care nu respectă regula e o greșeală a robotului.
-- Mod „Pacaleste”: robotul vine antrenat (ExempleRobot); copilul se ascunde unde crede
--   că robotul caută ultimul. După fiecare rundă robotul învață și din locul în care
--   te-a găsit.
-- Mod „Prinde” (Thompson sampling, fișa ALG-BRAIN-TS): ca „Pacaleste”, dar Runde runde,
--   cu locuri refolosibile și borcane; după RundeSigur runde robotul trece la Thompson.
-- Nivelurile „Invata” au fost verificate încercând toate felurile în care se poate
-- ascunde copilul la antrenament: doar regula corectă garantează zero greșeli la test;
-- orice ipoteză prea specifică (de ex. te-ai ascuns de 3 ori în același loc) greșește
-- la cel puțin un loc din test. La o modificare, verificați din nou la fel.

return {
	{
		Titlu = "Lucruri mari",
		Card = "Generalizare",
		Mod = "Invata",
		Regula = { Marime = "Mare" },
		Ascunderi = 3,
		Runde = 2,
		Antrenament = {
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mic" },
		},
		Test = {
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mic" },
		},
	},
	{
		Titlu = "Butoaie",
		Card = "Tocit",
		CardAlgoritm = "FindS",
		Mod = "Invata",
		Regula = { Tip = "Butoi" },
		Ascunderi = 3,
		Runde = 2,
		Antrenament = {
			{ Tip = "Butoi", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mare" },
		},
		Test = {
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mic" },
		},
	},
	{
		Titlu = "Albastru",
		Card = "CeConteaza",
		Mod = "Invata",
		Regula = { Culoare = "Albastru" },
		Ascunderi = 3,
		Runde = 2,
		Antrenament = {
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mic" },
		},
		Test = {
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mare" },
		},
	},
	{
		Titlu = "Două reguli",
		Card = "DouaReguli",
		Mod = "Invata",
		Regula = { Tip = "Cutie", Marime = "Mare" },
		Ascunderi = 3,
		Runde = 2,
		Antrenament = {
			{ Tip = "Cutie", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mare" },
		},
		Test = {
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mic" },
		},
	},
	{
		Titlu = "Păcălește-l!",
		Card = "GoluriInDate",
		Mod = "Pacaleste",
		Runde = 2,
		-- Robotul a fost antrenat de altcineva, doar cu tufe mari
		ExempleRobot = {
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mare" },
		},
		Test = {
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mic" },
		},
	},
	{
		-- Creierul Bayes (fișa ALG-BRAIN-BAYES), pe terenul nivelului 2. Verificat cu cifrele
		-- din fișă: cu butoaie variate 0 greșeli; cu 3 butoaie verzi mari identice, 1,67 în medie.
		Titlu = "Harta de căldură",
		Card = "Bayes",
		Mod = "Invata",
		Creier = "Bayes",
		Regula = { Tip = "Butoi" },
		Ascunderi = 3,
		Runde = 2,
		Antrenament = {
			{ Tip = "Butoi", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mare" },
		},
		Test = {
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mic" },
		},
	},
	{
		-- Thompson sampling (fișa ALG-BRAIN-TS, „Prinde-mă dacă poți”): terenul nivelului 5,
		-- 8 runde, locuri refolosibile. Primele 3 runde robotul caută „doar unde e sigur”
		-- (previzibil: copilul isteț îl păcălește de fiecare dată), apoi trece la Thompson.
		-- Simulat pe 2.000 de jocuri: vezi Mecanici/GasesteMa, la Thompson sampling.
		Titlu = "Prinde-mă dacă poți",
		Card = "Thompson",
		Mod = "Prinde",
		Runde = 8,
		RundeSigur = 3,
		ExempleRobot = {
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mare" },
		},
		Test = {
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mic" },
		},
	},
	{
		-- Arborele cu exemple negative (fișa ALG-BRAIN-TREE; la noi e nivelul 8, nu 10): datele
		-- nivelului 1. Verificat pe toate cele 1568 de combinații (3 ascunderi + 2 steaguri pe
		-- alte locuri): 252 garantează zero greșeli. Cu 3 ascunderi lângă un butoi roșu mare:
		-- steagurile „butoi galben mic” și „tufă roșie mică” dau „E mare?” și 0 greșeli; un
		-- singur steag pe o cutie albastră mică dă „E butoi?” și 2,33 greșeli pe rundă (ca în
		-- fișă); pe un butoi galben mic, „E roșu?” și 3 (fișa: 3,33).
		Titlu = "Unde nu m-aș ascunde",
		Card = "ExempleNegative",
		Creier = "Arbore",
		SteaguriNu = 2,
		Mod = "Invata",
		Regula = { Marime = "Mare" },
		Ascunderi = 3,
		Runde = 2,
		Antrenament = {
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mic" },
		},
		Test = {
			{ Tip = "Butoi", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Verde", Marime = "Mare" },
			{ Tip = "Tufa", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Butoi", Culoare = "Albastru", Marime = "Mare" },
			{ Tip = "Cutie", Culoare = "Rosu", Marime = "Mic" },
			{ Tip = "Tufa", Culoare = "Galben", Marime = "Mare" },
			{ Tip = "Butoi", Culoare = "Galben", Marime = "Mic" },
			{ Tip = "Cutie", Culoare = "Albastru", Marime = "Mic" },
		},
	},
}
