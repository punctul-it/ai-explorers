-- Setări comune pentru client și server.

local Config = {}

Config.Versiune = "0.1.0"

-- Ordinea zonelor pe hartă (vezi documentația de design, cap. 3). Id = subiectul din AI,
-- Nume = cum se cheamă zona în joc (după statistica pe care o antrenează)
Config.Zone = {
	{ Id = "Date", Nume = "Scan Lab" },
	{ Id = "Antrenare", Nume = "Brain Gym" },
	{ Id = "Bias", Nume = "Balance Park" },
	{ Id = "Prompt", Nume = "Precision Track" },
	{ Id = "Siguranta", Nume = "Shield Base" },
}

-- Stilul explicațiilor, ales de copil (nu depinde de vârstă)
Config.StiluriExplicatie = {
	Simplu = { Id = "Simplu", MaxCuvinte = 40 },
	Detaliat = { Id = "Detaliat", MaxCuvinte = 90 },
}

-- Place-ul Arenei (quiz pentru 2–10 copii, arena/src în repo), în aceeași experiență cu Stația.
-- Portalul din sala Arenei teleportează aici (Services/ArenaService).
Config.ArenaPlaceId = 91022391777933

-- Scorul de la care un concept e considerat stăpânit
Config.PragStapanire = 0.8

-- Robotul companion (documentația de design, cap. 2)
Config.Robot = {
	-- Unde plutește față de jucător: în dreapta, puțin în spate
	Pozitie = Vector3.new(3, 0, 1),
	-- Cât urcă și coboară când plutește, în studs
	Plutire = 0.25,
	NumeMin = 2,
	NumeMax = 16,
	SugestiiNume = {
		"Bip", "Pixel", "Scânteie", "Zumzet", "Rotiță", "Cip",
		"Nova", "Robi", "Bitu", "Luminiță", "Zig", "Bolt",
	},

	-- Din ce e făcut robotul: câte o piesă din fiecare categorie, alese în Atelier.
	-- Id-urile sunt numele modelelor din ReplicatedStorage.Modele.PieseRobot.<categorie>
	-- (fețele sunt SurfaceGui-uri în PieseRobot.Fata); Nume e textul de pe buton.
	-- Ordinea de aici e ordinea filelor și a butoanelor din Atelier.
	-- Piese-recompensă: o opțiune cu Deblocare = { Stele = N } sau { Carduri = N } se
	-- poate alege abia după ce copilul a strâns atâtea stele (din toate lecțiile) sau
	-- atâtea carduri în AI Dex; cu Deblocare = { Sala = "<mecanica>", Nivel = N }, după ce
	-- a trecut (cu cel puțin 2 stele) nivelul N din sala aceea. Fiecare sală dă o culoare
	-- pe la jumătate și o piesă cu tema ei la ultimul nivel: motiv să joci tot (și din nou).
	-- Până atunci opțiunea apare cu lacăt în Atelier (vezi Deblocat).
	Piese = {
		{ Id = "Cap", Nume = "Cap", Optiuni = {
			{ Id = "Patrat", Nume = "Pătrat" },
			{ Id = "Rotund", Nume = "Rotund" },
			{ Id = "Triunghi", Nume = "Triunghi" },
			{ Id = "Cilindru", Nume = "Conservă" },
			{ Id = "Dom", Nume = "Dom", Deblocare = { Carduri = 3 } },
		} },
		{ Id = "Fata", Nume = "Față", Optiuni = {
			{ Id = "Ovali", Nume = "Ovali" },
			{ Id = "Rotunzi", Nume = "Rotunzi" },
			{ Id = "Pixeli", Nume = "Pixeli" },
			{ Id = "Vizor", Nume = "Vizor" },
			{ Id = "Mari", Nume = "Mari" },
			{ Id = "Linii", Nume = "Liniștit" },
			{ Id = "Clipit", Nume = "Clipit" },
			{ Id = "Zambet", Nume = "Zâmbet" },
		} },
		{ Id = "Corp", Nume = "Corp", Optiuni = {
			{ Id = "Bila", Nume = "Bilă" },
			{ Id = "Cutie", Nume = "Cutie" },
			{ Id = "Capsula", Nume = "Capsulă" },
			{ Id = "Turn", Nume = "Turn" },
			{ Id = "Erou", Nume = "Erou", Deblocare = { Stele = 8 } },
		} },
		{ Id = "Mers", Nume = "Mers", Optiuni = {
			{ Id = "Plutire", Nume = "Plutește" },
			{ Id = "Roata", Nume = "Roată" },
			{ Id = "Picioare", Nume = "Picioare" },
			{ Id = "Senile", Nume = "Șenile" },
			{ Id = "Arc", Nume = "Arc" },
			{ Id = "Jet", Nume = "Jet", Deblocare = { Stele = 12 } },
		} },
		{ Id = "Antena", Nume = "Antenă", Optiuni = {
			{ Id = "Bec", Nume = "Bec" },
			{ Id = "Dubla", Nume = "Dublă" },
			{ Id = "Radar", Nume = "Radar" },
			{ Id = "Urechi", Nume = "Urechi" },
			{ Id = "Elice", Nume = "Elice", Deblocare = { Stele = 5 } },
			{ Id = "Neuron", Nume = "Neuron", Deblocare = { Sala = "GasesteMa", Nivel = 8 } },
			{ Id = "Fara", Nume = "Fără" },
		} },
		-- Accesoriile se prind de robot după atributul „Ancora” al modelului (vezi
		-- ServerScriptService/Services/AsamblareRobot)
		{ Id = "Accesoriu", Nume = "Extra", Optiuni = {
			{ Id = "Fara", Nume = "Fără" },
			{ Id = "Sapca", Nume = "Șapcă" },
			{ Id = "Palarie", Nume = "Joben" },
			{ Id = "Casti", Nume = "Căști" },
			{ Id = "Ochelari", Nume = "Ochelari" },
			{ Id = "Papion", Nume = "Papion" },
			{ Id = "Pelerina", Nume = "Pelerină" },
			{ Id = "Rucsac", Nume = "Jetpack", Deblocare = { Stele = 15 } },
			{ Id = "Aura", Nume = "Aură", Deblocare = { Carduri = 6 } },
			{ Id = "Coroana", Nume = "Coroană", Deblocare = { Stele = 25 } },
			{ Id = "Lupa", Nume = "Lupă", Deblocare = { Sala = "SaculDeExemple", Nivel = 9 } },
			{ Id = "Balanta", Nume = "Balanță", Deblocare = { Sala = "TurnulDezechilibrat", Nivel = 9 } },
			{ Id = "Eleron", Nume = "Eleron", Deblocare = { Sala = "CursaPeComenzi", Nivel = 9 } },
			{ Id = "Scut", Nume = "Scut", Deblocare = { Sala = "ZidulDeSpam", Nivel = 7 } },
		} },
		-- Stickerul se lipește pe pieptul robotului (vezi „Sticker” în AsamblareRobot).
		-- Stickerele cu Start ONG (pe care scrie „by Kaufland”) și Kaufland au fost scoase la
		-- cererea lui Vlad (14 dec 2026). Modelele lor au rămas în PieseRobot.Sticker: ca să
		-- revină, adaugi la loc { Id = "StartOng", Nume = "Start ONG" } și
		-- { Id = "Kaufland", Nume = "Kaufland" }. Cu o singură opțiune, fila din Atelier se
		-- ascunde, iar roboții care aveau un sticker rămân fără el (Valideaza).
		{ Id = "Sticker", Nume = "Sticker", Optiuni = {
			{ Id = "Fara", Nume = "Fără" },
		} },
		-- Culoarea se aplică pieselor cu atributul „Vopsea”
		{ Id = "Culoare", Nume = "Culoare", Optiuni = {
			{ Id = "Alb", Nume = "Alb", Culoare = Color3.fromRGB(235, 240, 245) },
			{ Id = "Albastru", Nume = "Albastru", Culoare = Color3.fromRGB(70, 150, 240) },
			{ Id = "Turcoaz", Nume = "Turcoaz", Culoare = Color3.fromRGB(60, 205, 200) },
			{ Id = "Verde", Nume = "Verde", Culoare = Color3.fromRGB(110, 200, 90) },
			{ Id = "Galben", Nume = "Galben", Culoare = Color3.fromRGB(245, 205, 60) },
			{ Id = "Portocaliu", Nume = "Portocaliu", Culoare = Color3.fromRGB(245, 140, 55) },
			{ Id = "Rosu", Nume = "Roșu", Culoare = Color3.fromRGB(225, 70, 70) },
			{ Id = "Roz", Nume = "Roz", Culoare = Color3.fromRGB(240, 130, 190) },
			{ Id = "Mov", Nume = "Mov", Culoare = Color3.fromRGB(150, 100, 225) },
			{ Id = "Gri", Nume = "Gri", Culoare = Color3.fromRGB(110, 120, 135) },
			{ Id = "Negru", Nume = "Negru", Culoare = Color3.fromRGB(38, 42, 52) },
			{ Id = "Auriu", Nume = "Auriu", Culoare = Color3.fromRGB(235, 160, 35), Deblocare = { Stele = 30 } },
			{ Id = "Laser", Nume = "Laser", Culoare = Color3.fromRGB(0, 235, 255), Deblocare = { Sala = "SaculDeExemple", Nivel = 5 } },
			{ Id = "Lime", Nume = "Lime", Culoare = Color3.fromRGB(175, 235, 40), Deblocare = { Sala = "GasesteMa", Nivel = 4 } },
			{ Id = "Menta", Nume = "Mentă", Culoare = Color3.fromRGB(150, 230, 195), Deblocare = { Sala = "TurnulDezechilibrat", Nivel = 5 } },
			{ Id = "Bordo", Nume = "Bordo", Culoare = Color3.fromRGB(140, 30, 55), Deblocare = { Sala = "CursaPeComenzi", Nivel = 5 } },
			{ Id = "Cosmic", Nume = "Cosmic", Culoare = Color3.fromRGB(45, 55, 130), Deblocare = { Sala = "ZidulDeSpam", Nivel = 4 } },
		} },
	},
}

-- Robotul cu care pornește orice copil (câte o opțiune din fiecare categorie de mai sus)
Config.Robot.AspectImplicit = {
	Cap = "Patrat", Fata = "Ovali", Corp = "Bila", Mers = "Plutire", Antena = "Bec", Accesoriu = "Fara",
	Sticker = "Fara", Culoare = "Alb",
}

-- E deblocată opțiunea? „progres” = { Stele = câte stele are copilul, Carduri = câte carduri,
-- Niveluri = { [mecanică] = cel mai mare nivel trecut } }.
-- Opțiunile fără Deblocare sunt mereu libere.
function Config.Robot.Deblocat(optiune, progres)
	local d = optiune and optiune.Deblocare
	if not d then
		return true
	end
	progres = progres or {}
	if d.Sala then
		local trecut = progres.Niveluri and progres.Niveluri[d.Sala] or 0
		if trecut < (d.Nivel or 1) then
			return false
		end
	end
	return (progres.Stele or 0) >= (d.Stele or 0) and (progres.Carduri or 0) >= (d.Carduri or 0)
end

-- Numele sălii unei mecanici („SaculDeExemple” → „Scan Lab”, sau scurt: „Scan”), din
-- Config.Statistici
function Config.NumeSala(mecanica, scurt)
	for _, s in Config.Statistici do
		if s.Mecanica == mecanica then
			return if scurt then s.Nume else s.Zona
		end
	end
	return mecanica
end

-- Ce trebuie pentru deblocare, pe scurt (pe butonul cu lacăt): „5 ★”, „3 carduri” sau
-- „Scan 9” (nivelul 9 din Scan Lab)
function Config.Robot.TextDeblocare(optiune)
	local d = optiune and optiune.Deblocare
	if not d then
		return nil
	end
	if d.Sala then
		return Config.NumeSala(d.Sala, true) .. " " .. (d.Nivel or 1)
	end
	if d.Stele then
		return d.Stele .. " ★"
	end
	return d.Carduri .. (if d.Carduri == 1 then " card" else " carduri")
end

-- Fraza întreagă pentru o opțiune blocată (în Atelier, când o atingi)
function Config.Robot.MesajBlocat(optiune, progres)
	local d = optiune and optiune.Deblocare or {}
	progres = progres or {}
	if d.Sala then
		return ("Se deblochează când treci nivelul %d din %s."):format(d.Nivel or 1, Config.NumeSala(d.Sala))
	end
	if d.Stele then
		return ("Se deblochează la %d ★. Ai %d ★: strânge stele la lecții!"):format(d.Stele, progres.Stele or 0)
	end
	return ("Se deblochează la %d carduri în AI Dex. Ai %d."):format(d.Carduri or 0, progres.Carduri or 0)
end

-- Caută opțiunea „id” din categoria „categorie”; întoarce nil dacă nu există
function Config.Robot.Optiune(categorie, id)
	for _, c in Config.Robot.Piese do
		if c.Id == categorie then
			for _, o in c.Optiuni do
				if o.Id == id then
					return o
				end
			end
		end
	end
	return nil
end

-- Statisticile robotului (documentul de design, „Progres și robot”): câte una pe zonă
-- (Zona = numele zonei din joc, Unde = jocul din zonă care o crește, Iconita = imaginea randată
-- în Blender din art/ui/Iconite.blend și urcată pe Roblox),
-- de la 0 la 99, calculate din ce a înțeles copilul în mecanica zonei (nu din timpul
-- jucat). OVR = media lor. Serverul le pune pe robot ca atribute Stat<Id>, Detaliu<Id>
-- și OVR (vezi Services/Statistici); panoul StarterGui.Statistici le afișează.
Config.Statistici = {
	{ Id = "Scan", Nume = "Scan", Zona = "Scan Lab", Mecanica = "SaculDeExemple",
		Descriere = "Vede ce date merită.", Unde = "Sacul de exemple", Iconita = "rbxassetid://140345652420432" },
	{ Id = "Brain", Nume = "Brain", Zona = "Brain Gym", Mecanica = "GasesteMa",
		Descriere = "Învață din exemple, nu tocește.", Unde = "Găsește-mă, robotule!", Iconita = "rbxassetid://133940681748002" },
	{ Id = "Balance", Nume = "Balance", Zona = "Balance Park", Mecanica = "TurnulDezechilibrat",
		Descriere = "Joacă fair cu toată lumea.", Unde = "Turnul dezechilibrat", Iconita = "rbxassetid://74955569769979" },
	{ Id = "Precision", Nume = "Precision", Zona = "Precision Track", Mecanica = "CursaPeComenzi",
		Descriere = "Lovește fix unde țintești.", Unde = "Cursa pe comenzi", Iconita = "rbxassetid://75038156997240" },
	{ Id = "Shield", Nume = "Shield", Zona = "Shield Base", Mecanica = "ZidulDeSpam",
		Descriere = "Scut împotriva păcălelilor.", Unde = "Zidul de spam", Iconita = "rbxassetid://87701571419030" },
}

-- Culorile în care pot apărea obiectele din lecții (piesele numite „Culoare”)
Config.Culori = {
	Rosu = Color3.fromRGB(215, 45, 45),
	Verde = Color3.fromRGB(120, 200, 60),
	Galben = Color3.fromRGB(240, 200, 50),
	Albastru = Color3.fromRGB(60, 130, 235),
	Portocaliu = Color3.fromRGB(245, 135, 35),
}

return Config
