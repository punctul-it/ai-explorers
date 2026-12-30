-- Nivelurile mecanicii „Cursa pe comenzi” (zona Prompt), în ordine. Fiecare nivel
-- aduce un singur lucru nou, ca să se învețe pe rând: mersul drept, întoarcerea,
-- săritura, luatul unui obiect și, la final, o instrucțiune care poate fi înțeleasă greșit.
--
-- Harta: un rând pe linie, de sus (nord) în jos. Caractere:
--   "S" start   "F" steag (finalul)   "." pătrat gol   " " gol (robotul cade)
--   "M" măr roșu   "V" măr verde
-- Directie: încotro privește robotul la start ("N", "E", "S", "W").
-- Blocuri: comenzile disponibile (vezi CursaPeComenzi.BLOCURI).
-- Optim: cel mai scurt program; cu atâtea comenzi se câștigă toate cele 3 puncte.
--   Verificat încercând toate programele posibile (căutare în lățime, ca BFS din fișa
--   ALG-PREC-BFS): la fiecare nivel, Optim e chiar minimul. „Sari” sare doar peste o groapă.
--   La o hartă nouă, verificați din nou la fel.
-- Obiectiv (opțional): culoarea mărului pe care robotul trebuie să-l aducă la steag.
-- Card: cardul de concept primit la prima trecere a nivelului (Shared/Carduri).

return {
	{
		Titlu = "Drept înainte",
		Card = "Algoritm",
		CardAlgoritm = "CautareInLatime", -- Cercetașul (BFS) apare la prima trecere
		Situatie = "Du robotul la steag! Face fix ce scrii în program, pas cu pas.",
		Harta = { "F", ".", ".", "S" },
		Directie = "N",
		Blocuri = { "Inainte", "Stanga", "Dreapta" },
		Optim = 3,
		MaxBlocuri = 5,
	},
	{
		Titlu = "Colțul",
		Card = "FiecarePas",
		Situatie = "Drumul cotește. Robotul nu se întoarce singur: zi-i tu!",
		Harta = { "...F", ".   ", "S   " },
		Directie = "N",
		Blocuri = { "Inainte", "Stanga", "Dreapta" },
		Optim = 6,
		MaxBlocuri = 8,
	},
	{
		Titlu = "Groapa",
		Card = "NuVede",
		Situatie = "Atenție, groapă! Robotul n-o vede. Dacă-l trimiți în ea, pică.",
		Harta = { "F", ".", " ", ".", "S" },
		Directie = "N",
		Blocuri = { "Inainte", "Sari", "Stanga", "Dreapta" },
		Optim = 3,
		MaxBlocuri = 5,
	},
	{
		Titlu = "Mărul",
		Card = "ComenziExacte",
		Situatie = "Adu mărul roșu la steag! Robotul ia doar ce e fix sub el.",
		Harta = { "S.M.", "   .", "   F" },
		Directie = "E",
		Blocuri = { "Inainte", "Stanga", "Dreapta", "Ia" },
		Optim = 7,
		MaxBlocuri = 9,
		Obiectiv = "Rosu",
	},
	{
		Titlu = "Care măr?",
		Card = "PromptPrecis",
		Situatie = "Mărul ROȘU la steag! „Ia” ia orice găsește, nu ce vrei tu.",
		Harta = { "V.F", ". .", "S.M" },
		Directie = "N",
		Blocuri = { "Inainte", "Stanga", "Dreapta", "Ia" },
		Optim = 7,
		MaxBlocuri = 9,
		Obiectiv = "Rosu",
	},
	{
		Titlu = "Totul la un loc",
		Card = "Debugging",
		Situatie = "Groapă, măr și colț, toate odată. Gândește tot drumul înainte să apeși „Pornește”!",
		Harta = { "..F", ".  ", "M  ", "   ", "S  " },
		Directie = "N",
		Blocuri = { "Inainte", "Sari", "Stanga", "Dreapta", "Ia" },
		Optim = 7,
		MaxBlocuri = 9,
		Obiectiv = "Rosu",
	},
	{
		-- Q-learning (fișa ALG-PREC-Q): harta nivelului 5, fără editor de program. Copilul
		-- alege recompensa de la steag, robotul învață singur (CursaPeComenzi.Antreneaza).
		-- Optim și MaxBlocuri sunt doar pentru verificarea Cercetașului de la pornire.
		Titlu = "Robotul care învață singur",
		Card = "QLearning",
		Mod = "Recompense",
		Situatie = "Nu-i mai scrii programul! Alegi ce primește la steag, iar el învață singur din încercări.",
		Harta = { "V.F", ". .", "S.M" },
		Directie = "N",
		Blocuri = { "Inainte", "Stanga", "Dreapta", "Ia" },
		Optim = 7,
		MaxBlocuri = 12,
		Obiectiv = "Rosu",
	},
	{
		-- A* (fișa ALG-PREC-ASTAR): harta mare, 8 × 8. Înainte să-și scrie programul, copilul
		-- alege cum caută Cercetașul: fără busolă (BFS), A* sau doar busola
		-- (CursaPeComenzi.CautaCuMod). Verificat cu cifrele din fișă: 14 comenzi din 157 de
		-- stări cercetate, 14 din 82 cu A*, 24 din 62 doar cu busola. Fără „Sari”, ca busola
		-- să nu exagereze.
		Titlu = "Labirintul mare",
		Card = "AStar",
		Situatie = "Hartă mare! Cercetașul te ajută: cu busolă sau fără?",
		Harta = { "........", "....F...", "..   ...", "...     ",
			"........", "..    ..", "........", "...S...." },
		Directie = "N",
		Blocuri = { "Inainte", "Stanga", "Dreapta" },
		Optim = 14,
		MaxBlocuri = 18,
		ModuriCautare = { "FaraBusola", "AStar", "DoarBusola" },
	},
	{
		-- Algoritmul genetic (fișa ALG-PREC-GA; la noi e tot nivelul 9): harta nivelului 6.
		-- Fișa avea 12 roboți, 30 de generații și programe de 9 comenzi, calculate cu vechiul
		-- „Sari” (sărea 2 pătrate oriunde, cel mai scurt program avea 5 comenzi). Cu „Sari”
		-- de acum (doar peste groapă, Optim = 7) evoluția e mai grea, așa că am mărit grupa.
		-- Simulat cu Evolutie.Simuleaza, 200 de jocuri pe mutație: 0% → 13 reușite,
		-- 10% → 121 (mediana 17 generații), 50% → 48. Ca în fișă: fără mutații grupa se
		-- blochează, cu prea multe se pierde ce era bun.
		Titlu = "Grădina de programe",
		Card = "AlgoritmGenetic",
		Mod = "Evolutie",
		Situatie = "24 de roboței cu programe la întâmplare. Cei mai buni au copii. Câte mutații pui?",
		Harta = { "..F", ".  ", "M  ", "   ", "S  " },
		Directie = "N",
		Blocuri = { "Inainte", "Sari", "Stanga", "Dreapta", "Ia" },
		Obiectiv = "Rosu",
		Populatie = 24,
		Generatii = 40,
		Lungime = 10,
		Mutatii = { 0, 0.1, 0.5 },
		Optim = 7,
		MaxBlocuri = 10,
	},
}
