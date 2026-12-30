-- Sunetele jocului, doar pe client: muzică liniștită cât copilul e într-o lecție,
-- un „ping” când robotul răspunde corect, un sunet scurt când greșește, un „pop” când
-- copilul ia un obiect, o melodie scurtă la finalul unui nivel trecut, câteva note
-- vesele la un card nou, un „aproape!” blând la un rezultat slab, un „whoosh” când apare
-- întrebarea „Vrei să începi?” și zumzetul stației în nucleu.
--
-- Toate sunetele sunt în două grupuri (SoundGroup în SoundService): „Muzica” (muzica din
-- lecții și din intro, zumzetul stației) și „Efecte” (restul). Butonul SUNET din meniu
-- (UI/SunetMeniu) trece prin trei stări: tot pornit, fără muzică, fără niciun sunet.
-- Sunetele sunt fie din client (rbxasset://sounds), fie din bibliotecile licențiate pe
-- care Roblox le dă gratuit (DistroKid, APM); nu folosim sunete urcate de oricine.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sunete = {}

local ID = {
	Muzica = "rbxassetid://75094043560596", -- „Calm Lofi Hip Hop Background Music” (DistroKid)
	Corect = "rbxasset://sounds/electronicpingshort.wav",
	Gresit = "rbxassetid://87519554692663", -- „ui-simple-negative-error”
	Ia = "rbxasset://sounds/clickfast.wav",
	Reusita = "rbxassetid://1848281810", -- „Everything Works Out - Tag2” (APM)
	Tic = "rbxasset://sounds/clickfast.wav",
}
local VOLUM_MUZICA = 0.18

local folder = Instance.new("Folder")
folder.Name = "SuneteLectie"
folder.Parent = SoundService

-- Grupurile de volum; butonul SUNET le schimbă volumul (0 = oprit)
local function grupSunet(nume)
	local g = SoundService:FindFirstChild(nume)
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = nume
		g.Volume = 1
		g.Parent = SoundService
	end
	return g
end
local grupMuzica = grupSunet("Muzica")
local grupEfecte = grupSunet("Efecte")

local function sunet(nume, volum, viteza)
	local s = Instance.new("Sound")
	s.Name = nume
	s.SoundId = ID[nume]
	s.Volume = volum
	s.PlaybackSpeed = viteza or 1
	s.SoundGroup = if nume == "Muzica" or nume == "Zumzet" then grupMuzica else grupEfecte
	s.Parent = folder
	return s
end

-- Sunetele din cutscene-uri (SoundService.Cutscene, puse în Studio): muzica intro-ului
-- intră la Muzica, restul la Efecte. Și copiile lor (Cutscene/Efecte le clonează) păstrează grupul.
task.spawn(function()
	local cutscene = SoundService:WaitForChild("Cutscene", 30)
	if cutscene then
		for _, s in cutscene:GetDescendants() do
			if s:IsA("Sound") then
				s.SoundGroup = if s.Name == "Muzica" then grupMuzica else grupEfecte
			end
		end
	end
end)

local muzica = sunet("Muzica", 0)
muzica.Looped = true
local efecte = {
	Corect = sunet("Corect", 0.5, 1.25),
	Gresit = sunet("Gresit", 0.4),
	Ia = sunet("Ia", 0.5, 1.4),
	Reusita = sunet("Reusita", 0.45),
}

local function canta(nume)
	local s = efecte[nume]
	if s then
		s.TimePosition = 0
		s:Play()
	end
end

-- Pe lângă sunet, un răspuns corect sau greșit se vede și pe ecran (UI/Reactie: marginile
-- clipesc, combo-ul). Reactie se înscrie aici, ca jocurile să nu trebuiască schimbate:
-- toate trec deja prin Sunete.Corect / Sunete.Gresit.
Sunete.LaRaspuns = nil -- function(corect)

function Sunete.Corect()
	canta("Corect")
	if Sunete.LaRaspuns then
		Sunete.LaRaspuns(true)
	end
end

function Sunete.Gresit()
	canta("Gresit")
	if Sunete.LaRaspuns then
		Sunete.LaRaspuns(false)
	end
end

function Sunete.Ia()
	canta("Ia")
end

function Sunete.Reusita()
	canta("Reusita")
end

-- Un „tic” scurt, cu tonul dat (1 = normal). Se pot suprapune: fiecare e o copie.
-- Repetate repede, cu tonul crescând, fac „prrrr”-ul XP-ului care se încarcă.
local sablonTic = sunet("Tic", 0.35)
function Sunete.Tic(ton)
	local s = sablonTic:Clone()
	s.PlaybackSpeed = ton or 1
	s.Parent = folder
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

-- Vocea de robot a lui Dot și a robotului copilului, cât se scrie o replică: „bipuri”
-- scurte, cu tonul ușor schimbat de fiecare dată. Sunetul de bază e un „kalimba” de robot
-- (moale, rotund), care ține 0,5 s; dacă l-am lăsa să sune până la capăt, bipurile s-ar
-- suprapune și vocea ar ieși tare. Așa că e un singur sunet, reluat de la capăt, stins
-- repede după fiecare bip, și cel mult un bip la PAUZA_VOCE secunde.
-- (Înainte era „ping”-ul din client, prea țipător pentru o voce care se aude des.)
local VOLUM_VOCE = 0.6
local DURATA_BIP = 0.22 -- cât se aude un bip înainte să se stingă (la 0,1 s nu apuca să se audă)
local PAUZA_VOCE = 0.12 -- cel puțin atât între două bipuri
local TON_VOCE = { Dot = 1.0, Robot = 0.78 } -- cât de subțire e vocea fiecăruia
-- „Robot Kalimba Technical Beep And Borps 16”, Pro Sound Effects (biblioteca licențiată Roblox)
ID.Voce = "rbxassetid://9118272630"
local voce = sunet("Voce", 0)
local stingereVoce = nil
local ultimulBip = 0
function Sunete.Voce(vorbitor)
	local acum = os.clock()
	if acum - ultimulBip < PAUZA_VOCE then
		return
	end
	ultimulBip = acum
	if stingereVoce then
		stingereVoce:Cancel()
	end
	voce.PlaybackSpeed = (TON_VOCE[vorbitor] or 1) * (0.9 + math.random() * 0.2)
	voce.Volume = VOLUM_VOCE
	voce.TimePosition = 0
	voce:Play()
	stingereVoce = TweenService:Create(voce, TweenInfo.new(DURATA_BIP, Enum.EasingStyle.Quad,
		Enum.EasingDirection.In), { Volume = 0 })
	stingereVoce:Play()
end

-- Notele „kalimba” (același sunet ca vocea), lăsate să sune până la capăt: câteva una după
-- alta fac o mică melodie. Fiecare notă e o copie, deci se pot suprapune.
local function note(tonuri, pauza, volum)
	task.spawn(function()
		for _, ton in tonuri do
			local s = voce:Clone()
			s.Volume = volum
			s.PlaybackSpeed = ton
			s.Parent = folder
			s:Play()
			s.Ended:Once(function()
				s:Destroy()
			end)
			task.wait(pauza)
		end
	end)
end

-- Card nou: trei note care urcă (do-mi-sol), ca o mică fanfară
function Sunete.Card()
	note({ 1, 1.26, 1.5, 2 }, 0.09, 0.55)
end

-- Combo (mai multe răspunsuri corecte la rând): o notă în plus la fiecare treaptă, tot mai sus
function Sunete.Combo(n)
	local tonuri = {}
	for i = 1, math.min(n, 5) do
		tonuri[i] = 1 + (i - 1) * 0.12 + math.min(n - 3, 6) * 0.05
	end
	note(tonuri, 0.06, 0.45)
end

-- O singură notă de kalimba, cu tonul dat (1 = normal): punctele de la final se aprind cu ea
function Sunete.Nota(ton)
	note({ ton or 1 }, 0, 0.5)
end

-- Card de bază (cu ramă aurie): o fanfară mai lungă, care urcă o octavă întreagă
function Sunete.CardAuriu()
	note({ 1, 1.26, 1.5, 2, 2.52, 3 }, 0.08, 0.55)
end

-- Rezultat slab: două note care coboară, încet. Nu e o pedeapsă, e un „aproape!”.
function Sunete.Aproape()
	note({ 1.12, 0.94 }, 0.16, 0.4)
end

-- Emote-urile din lobby: fiecare cu o notă sau două (Salut, Dans, Salt)
local NOTE_EMOTE = {
	Salut = { 1.2, 1.5 },
	Dans = { 1, 1.26, 1, 1.5 },
	Salt = { 0.9, 1.35, 1.8 },
}
function Sunete.Emote(nume)
	note(NOTE_EMOTE[nume] or { 1.2 }, 0.1, 0.45)
end

-- Întrebarea „Vrei să începi?” apare cu un „whoosh” scurt
-- „Whoosh Rising Swish Airy Various Pitches 2”, Pro Sound Effects (biblioteca licențiată Roblox)
ID.Whoosh = "rbxassetid://9120733724"
local whoosh = sunet("Whoosh", 0.35, 1.2)
function Sunete.Whoosh()
	whoosh.TimePosition = 0
	whoosh:Play()
end

-- Zumzetul stației: un motor de navă, foarte încet, care se aude doar în nucleu (sunet 3D
-- într-un punct din centru; se stinge cu distanța, deci în săli e liniște pentru lecții).
-- „Spacecraft Engine Idle Constant Mild Roar 2”, Pro Sound Effects
ID.Zumzet = "rbxassetid://9119386571"
function Sunete.PornesteZumzetul(pozitie)
	local punct = Instance.new("Attachment")
	punct.Name = "ZumzetStatie"
	punct.WorldPosition = pozitie
	punct.Parent = workspace.Terrain
	local s = sunet("Zumzet", 0.12)
	s.Looped = true
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 40
	s.RollOffMaxDistance = 110
	s.Parent = punct
	s:Play()
	return s
end

-- Butonul SUNET: 1 = tot pornit, 2 = fără muzică, 3 = fără niciun sunet
local stareSunet = 1
function Sunete.Stare()
	return stareSunet
end
function Sunete.SeteazaStarea(stare)
	stareSunet = stare
	grupMuzica.Volume = if stare == 1 then 1 else 0
	grupEfecte.Volume = if stare == 3 then 0 else 1
end

-- Click pe butoane: orice buton din interfață face un mic sunet când e apăsat (fără
-- butonul pe tot ecranul din cutscene-uri, „Atingere”, care ar țăcăni la fiecare replică).
-- E o notă scurtă de kalimba, același sunet ca vocea lui Dot, dar mai jos, foarte încet și
-- stinsă repede: un „tap” moale. (Înainte era button.wav din Roblox, strident la apăsări dese.)
local VOLUM_CLICK = 0.22
local TON_CLICK = 0.82
local DURATA_CLICK = 0.12
local click = voce:Clone()
click.Name = "Click"
click.Volume = 0
click.Parent = folder
local stingereClick = nil
local function legaButon(b)
	if b:IsA("GuiButton") and b.Name ~= "Atingere" then
		b.Activated:Connect(function()
			if stingereClick then
				stingereClick:Cancel()
			end
			click.PlaybackSpeed = TON_CLICK * (0.97 + math.random() * 0.06)
			click.Volume = VOLUM_CLICK
			click.TimePosition = 0
			click:Play()
			stingereClick = TweenService:Create(click, TweenInfo.new(DURATA_CLICK, Enum.EasingStyle.Quad,
				Enum.EasingDirection.In), { Volume = 0 })
			stingereClick:Play()
		end)
	end
end
function Sunete.LeagaButoane(playerGui)
	for _, b in playerGui:GetDescendants() do
		legaButon(b)
	end
	playerGui.DescendantAdded:Connect(legaButon)
end

-- Ambianța sălilor: fiecare sală are un fundal sonor al ei, foarte încet (procesoare în
-- Scan Lab, un câmp magnetic în Brain Gym, drone joase în celelalte). Se aude doar cât ești
-- în sală și nu ești într-o lecție (atunci cântă muzica lecției). Trecerea e lină.
-- Toate sunt din biblioteca APM (licențiată, gratuită pe Roblox) și intră în grupul Muzica,
-- deci butonul SUNET le oprește odată cu muzica.
local AMBIANTE = {
	Modul_ScanLab = "rbxassetid://9048216175", -- „Xero Processor” (APM)
	Modul_BrainGym = "rbxassetid://1842641928", -- „Magnetic Field” (APM)
	Modul_BalancePark = "rbxassetid://1843721458", -- „Low Drone 22” (APM)
	Modul_PrecisionTrack = "rbxassetid://1843901061", -- „Moving Drone 110” (APM)
	Modul_ShieldBase = "rbxassetid://1843729234", -- „Heavy Drone 23” (APM)
}
local VOLUM_AMBIANTA = 0.12
local ambiante = {}
local salaAmbianta = nil
local function actualizeazaAmbianta()
	local inLectie = game:GetService("Players").LocalPlayer:GetAttribute("InLectie") == true
	for nume, s in ambiante do
		local vrea = nume == salaAmbianta and not inLectie
		if vrea and not s.IsPlaying then
			s:Play()
		end
		local t = TweenService:Create(s, TweenInfo.new(1.5), { Volume = if vrea then VOLUM_AMBIANTA else 0 })
		if not vrea then
			t.Completed:Once(function()
				if s.Volume < 0.01 then
					s:Pause()
				end
			end)
		end
		t:Play()
	end
end
-- sala: numele modulului (Modul_ScanLab...) sau orice altceva pentru liniște (nucleu)
function Sunete.Ambianta(sala)
	salaAmbianta = sala
	if AMBIANTE[sala] and not ambiante[sala] then
		local s = Instance.new("Sound")
		s.Name = "Ambianta" .. sala
		s.SoundId = AMBIANTE[sala]
		s.Volume = 0
		s.Looped = true
		s.SoundGroup = grupMuzica
		s.Parent = folder
		ambiante[sala] = s
	end
	actualizeazaAmbianta()
end
game:GetService("Players").LocalPlayer:GetAttributeChangedSignal("InLectie"):Connect(actualizeazaAmbianta)

-- Muzica de fundal pornește și se oprește lin; apelurile repetate nu o reiau de la capăt
local pornita = false
local volumMuzica = VOLUM_MUZICA

-- Muzica după etapă: în Învață mai încet și mai rar (copilul citește), în Test cu ritm
-- puțin mai alert și mai tare. Schimbarea e lină, ca să nu se audă „sărituri”.
-- etapa: "Invata", "Test" sau nil (normal)
local RITM = {
	Invata = { Viteza = 0.96, Volum = VOLUM_MUZICA * 0.8 },
	Test = { Viteza = 1.05, Volum = VOLUM_MUZICA * 1.15 },
}
function Sunete.Ritm(etapa)
	local r = RITM[etapa] or { Viteza = 1, Volum = VOLUM_MUZICA }
	volumMuzica = r.Volum
	TweenService:Create(muzica, TweenInfo.new(1.2), {
		PlaybackSpeed = r.Viteza,
		Volume = if pornita then r.Volum else muzica.Volume,
	}):Play()
end
function Sunete.Muzica(porneste)
	if porneste == pornita then
		return
	end
	pornita = porneste
	if porneste then
		if not muzica.IsPlaying then
			muzica:Play()
		end
		TweenService:Create(muzica, TweenInfo.new(1.5), { Volume = volumMuzica }):Play()
	else
		local t = TweenService:Create(muzica, TweenInfo.new(1), { Volume = 0 })
		t.Completed:Once(function()
			if not pornita then
				muzica:Pause()
			end
		end)
		t:Play()
	end
end

return Sunete
