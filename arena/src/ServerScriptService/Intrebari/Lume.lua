-- Întrebări pentru Arenă: istorie, meserii, roboți și AI-ul din viața de zi cu zi.
-- Câmpurile sunt explicate în Intrebari/init.lua. PRIMUL răspuns e cel corect.

local ZONA = "AI în lume"

return {
	{
		Zona = ZONA, Nivel = 1,
		Text = "Are orice AI un corp de robot?",
		Raspunsuri = { "Nu, multe sunt doar programe", "Da, mereu", "Da, dar ascuns", "Da, dar mic" },
		DeCe = "Traducerea din telefon e AI și n-are nici mâini, nici picioare.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Robotul aspirator ocolește scaunul. Cum îl simte?",
		Raspunsuri = { "Cu senzori", "Cu mirosul", "Cu internetul", "Ghicește" },
		DeCe = "Senzorii sunt ochii și pielea robotului.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Un AI care compune muzică a învățat din...",
		Raspunsuri = { "multe melodii", "o singură notă", "desene", "parole" },
		DeCe = "Tot din exemple! A găsit tipare în melodii și compune după ele.",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Cum înveți să faci și tu AI?",
		Raspunsuri = { "Exersezi, cu proiecte mici", "Doar dacă ești geniu", "Doar la facultate", "Nu se poate" },
		DeCe = "Ai început deja: ți-ai antrenat robotul!",
	},
	{
		Zona = ZONA, Nivel = 1,
		Text = "Într-un joc vechi din Asia, AlphaGo a bătut un campion. Care joc?",
		Raspunsuri = { "Go", "Șah", "Table", "X și 0" },
		DeCe = "Numele îl dă de gol: Alpha-Go. A fost în 2016.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cine a propus testul în care un calculator se dă drept om?",
		Raspunsuri = { "Alan Turing", "Albert Einstein", "Isaac Newton", "Henri Coandă" },
		DeCe = "În 1950, Turing a întrebat dacă mașinile pot gândi.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "În 1997, Deep Blue l-a învins pe campionul mondial la...",
		Raspunsuri = { "șah", "fotbal", "tenis", "poker" },
		DeCe = "Campionul era Garri Kasparov.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "De ce e celebră Ada Lovelace?",
		Raspunsuri = { "A scris un program în anii 1840", "A inventat telefonul", "A mers pe Lună", "A descoperit gravitația" },
		DeCe = "L-a scris pentru o mașină de calcul care nici nu fusese construită.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cum îi ajută AI-ul pe doctori?",
		Raspunsuri = { "Găsește semne în radiografii", "Înlocuiește toți doctorii", "Inventează boli", "Nu ajută deloc" },
		DeCe = "AI-ul arată unde să se uite, iar doctorul hotărăște.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cu ce „vede” drumul o mașină autonomă?",
		Raspunsuri = { "Cu camere și senzori", "Doar cu GPS-ul", "Cu ochi adevărați", "Nu-l vede" },
		DeCe = "AI-ul pune cap la cap ce văd toți senzorii.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "De ce sunt bune plăcile video (GPU) pentru AI?",
		Raspunsuri = { "Fac multe calcule deodată", "Au internet rapid", "Țin minte parole", "Sunt mai ușoare" },
		DeCe = "Antrenarea înseamnă foarte multe calcule simple, făcute în paralel.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "De ce consumă mult curent antrenarea unui AI mare?",
		Raspunsuri = { "Face enorm de multe calcule", "Ține lumina aprinsă", "Vorbește mult", "Se mișcă mult" },
		DeCe = "Mii de procesoare pot lucra săptămâni sau chiar luni.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "În ce limbaj se fac jocurile de pe Roblox?",
		Raspunsuri = { "Luau", "Python", "HTML", "Scratch" },
		DeCe = "Și Arena asta e scrisă în Luau!",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce limbaj de programare e foarte folosit la AI?",
		Raspunsuri = { "Python", "HTML", "Morse", "Latina" },
		DeCe = "Python e ușor de citit și are multe unelte gata făcute pentru AI.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Cum prezice un AI vremea?",
		Raspunsuri = { "Caută tipare în date vechi", "Se uită pe geam", "Întreabă păsările", "Dă cu zarul" },
		DeCe = "A văzut cum a fost vremea zeci de ani la rând.",
	},
	{
		Zona = ZONA, Nivel = 2,
		Text = "Ce înseamnă că un program e open source?",
		Raspunsuri = { "Oricine îi poate vedea codul", "E stricat", "Codul e secret", "Merge doar online" },
		DeCe = "Poți să înveți din el și să-l îmbunătățești.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Când a apărut numele „inteligență artificială”?",
		Raspunsuri = { "În anii 1950", "În anii 1800", "În anii 1990", "În anii 2020" },
		DeCe = "L-au ales câțiva cercetători pentru o întâlnire din 1956.",
	},
	{
		Zona = ZONA, Nivel = 3,
		Text = "Ce prezice AlphaFold, un AI folosit de biologi?",
		Raspunsuri = { "Forma proteinelor", "Rezultate la fotbal", "Prețul jocurilor", "Cutremurele" },
		DeCe = "Forma arată cum funcționează proteina și ajută la medicamente noi.",
	},
}
