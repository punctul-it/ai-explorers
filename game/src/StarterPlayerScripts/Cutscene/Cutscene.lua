-- Motorul de cutscene-uri: joacă o listă de pași (mișcări de cameră, titluri mari,
-- replici cu portret, treceri prin negru). Scenariile stau în fișiere separate, de ex.
-- Cutscene/Intro.lua, și sunt doar date, ușor de citit și de schimbat.
--
-- Interfața e construită în Studio: StarterGui.Cutscene, cu
--   Atingere (buton pe tot ecranul: trece la replica următoare), BaraSus, BaraJos
--   (benzile negre de cinema), Titlu.Text / Titlu.Sub / Titlu.Fundal (CanvasGroup, pata întunecată
--   din spatele titlului), Dialog (Portret = ViewportFrame,
--   Nume, Text, Continua), Sari (buton din kit, cu textul în Eticheta), Fade
--
-- Pașii (câte un tabel, în ordine):
--   { Camera = CFrame sau function() -> CFrame, Durata = 3, Asteapta = false?,
--     Orbita = Vector3?, Stil = Enum.EasingStyle?, Directie = Enum.EasingDirection? }
--       mută camera lin; cu Asteapta = false, pasul următor pornește imediat; cu
--       Orbita (un centru), camera merge pe un arc în jurul lui, nu în linie dreaptă.
--       Durata = 0 e o tăietură (camera sare direct acolo). Vezi „camera lină” mai jos.
--   { Titlu = "TEXT", Sub = "subtitlu", Durata = 3, Culoare = Color3? }
--                                                      titlu mare peste imagine (Culoare =
--                                                      liniile și subtitlul, implicit cyan)
--   { Replica = "text", Vorbitor = "Dot" | "Robot" }   așteaptă o atingere
--   { Replica = "text", Auto = 2, Nume = "DOT · RADIO" }
--       merge singură mai departe după Auto secunde (fără atingere), de ex. un mesaj
--       radio; Nume schimbă numele de deasupra textului
--   { Fade = "negru" | "imagine", Durata = 0.6 }       trecere prin negru
--   { Pauza = 1.5 }
--   { Functie = function() ... end, PastreazaCamera = true? }
--       cod propriu (de ex. Atelierul); cu PastreazaCamera, camera nu e eliberată înainte
--       (codul o preia de unde e, fără clipire)
--   { Benzi = true | false }                           benzile de cinema apar / dispar
--   { Evidentiaza = "Modul_ScanLab" }                  o coloană de lumină pe modul, în
--                                                      culoarea lui (false o stinge)
--   { DotLa = CFrame sau function() -> CFrame, Durata = 0.6 }
--       Dot zboară lin până acolo (cu Durata = 0 apare direct)
--   { Drona = function() -> { Puncte = { Vector3... }, CuDot = true }, Durata = 5 }
--       zbor ca de dronă pe o curbă prin puncte. Cu CuDot, Dot zboară în față și
--       camera îl urmărește din spate; altfel camera zboară singură, privind înainte.
--   { Executa = function() ... end }                   cod scurt care nu atinge camera sau
--                                                      interfața (de ex. mută personajul)
--   { Acoperisuri = true | false }                     acoperișurile se văd / nu se văd
--       (implicit nu, ca la camerele de sus; cadrele din interior le vor la loc)
-- Butonul SARI oprește tot: pașii rămași se sar, camera revine la normal, Dot se
-- întoarce la recepție.
--
-- Sunetele sunt în SoundService.Cutscene (puse în Studio): Muzica (în buclă, pornește
-- și se stinge odată cu cutscene-ul), Whoosh (la mișcările mari de cameră). Vocea de robot,
-- cât se scrie o replică (mai subțire la Dot, mai groasă la robotul copilului), e în
-- Mecanici/Sunete: Sunete.Voce.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Comun = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Comun"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Dot = require(script.Parent.Parent:WaitForChild("Harta"):WaitForChild("Dot"))
local Ochi3D = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Ochi3D"))
local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))

local sunete = SoundService:WaitForChild("Cutscene")
local VOLUM_MUZICA = 0.35

local jucator = Players.LocalPlayer
local playerGui = jucator:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("Cutscene")
local atingere = gui:WaitForChild("Atingere")
local baraSus, baraJos = gui:WaitForChild("BaraSus"), gui:WaitForChild("BaraJos")
-- Pe telefoanele cu cameră în ecran, interfața stă în zona sigură, iar benzile negre se
-- opreau înainte de margine: sunt mai late decât ecranul cu IESIRE pixeli în fiecare parte
-- (la fel Fade și Atingere; poziția lor e în Studio, la -IESIRE)
local IESIRE = -baraSus.Position.X.Offset
local function marimeBara(h)
	return UDim2.new(1, 2 * IESIRE, h, 0)
end
local titlu = gui:WaitForChild("Titlu")
local dialog = gui:WaitForChild("Dialog")
local portret = dialog:WaitForChild("Portret")
local butonSari = gui:WaitForChild("Sari")
local fade = gui:WaitForChild("Fade")

local INALTIME_BENZI = 0.11 -- cât din ecran acoperă fiecare bandă neagră
local VITEZA_TEXT = 45 -- litere pe secundă la scrierea replicilor

gui.Enabled = false

local Cutscene = {}

local sarit = false -- copilul a apăsat SARI
-- Pazele camerei din Joaca (vezi acolo). Stau aici, nu doar în Joaca, ca să le poată opri
-- și Curata: dacă firul cutscene-ului e oprit din afară (lecția închisă în timpul misiunii),
-- pazele rămâneau legate și fixau camera la loc la nesfârșit (camera blocată în sală).
local pazeCamera = nil -- { Activ = bool, Legaturi = { RBXScriptConnection } }
local function opresteaPazele()
	if pazeCamera then
		pazeCamera.Activ = false
		for _, legatura in pazeCamera.Legaturi do
			legatura:Disconnect()
		end
		pazeCamera = nil
	end
end
local sariPermis = true -- butonul SARI al cutscene-ului poate apărea (vezi Cutscene.ButonSari)
local ascunse = {} -- ecranele ascunse cât rulează cutscene-ul, ca să le aducem înapoi
local semnalAtingere = Instance.new("BindableEvent")
local evidentiere = nil -- Highlight-ul modulului prezentat acum
local praf = nil -- particulele luminoase care plutesc în fața camerei
local legaturaPraf = nil

-- Particule mici și luminoase care plutesc prin fața camerei: dau adâncime cadrelor
local function pornestePraful()
	praf = Instance.new("Part")
	praf.Name = "PrafCutscene"
	praf.Anchored, praf.CanCollide, praf.CanTouch, praf.CanQuery = true, false, false, false
	praf.Transparency = 1
	praf.Size = Vector3.new(40, 24, 30)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(80, 220, 255), Color3.fromRGB(235, 245, 255))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.18), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.2)
	e.Lifetime = NumberRange.new(4, 7)
	e.Rate = 25
	e.Speed = NumberRange.new(0.3, 1)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Parent = praf
	praf.Parent = Workspace.CurrentCamera
	legaturaPraf = game:GetService("RunService").RenderStepped:Connect(function()
		local cam = Workspace.CurrentCamera.CFrame
		praf.CFrame = cam * CFrame.new(0, 0, -24)
	end)
end

local function opresteaPraful()
	if legaturaPraf then
		legaturaPraf:Disconnect()
		legaturaPraf = nil
	end
	if praf then
		praf:Destroy()
		praf = nil
	end
end

-- Modulul prezentat primește o coloană de lumină în culoarea zonei, care urcă din
-- mijlocul lui (un Highlight pe tot modulul colora și tunelul și pâlpâia)
local function evidentiaza(numeModul)
	if evidentiere then
		local vechi = evidentiere
		evidentiere = nil
		local stinge = TweenService:Create(vechi, TweenInfo.new(0.4), { Transparency = 1 })
		stinge.Completed:Once(function()
			vechi:Destroy()
		end)
		stinge:Play()
	end
	local statie = Workspace:FindFirstChild("StatiaNeuron")
	local modul = numeModul and statie and statie:FindFirstChild(numeModul)
	if not modul then
		return
	end
	local culoare = modul:GetAttribute("Culoare") or Color3.fromRGB(80, 220, 255)
	local centru = modul:GetAttribute("Centru")
	local INALTIME = 70
	local coloana = Instance.new("Part")
	coloana.Name = "ColoanaLumina"
	coloana.Shape = Enum.PartType.Cylinder
	coloana.Anchored, coloana.CanCollide, coloana.CanTouch, coloana.CanQuery = true, false, false, false
	coloana.CastShadow = false
	coloana.Material = Enum.Material.Neon
	coloana.Color = culoare
	coloana.Transparency = 1
	coloana.Size = Vector3.new(INALTIME, 10, 10) -- cilindrul e culcat pe X; îl ridicăm mai jos
	coloana.CFrame = CFrame.new(centru + Vector3.new(0, INALTIME / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	coloana.Parent = Workspace.CurrentCamera
	evidentiere = coloana
	TweenService:Create(coloana, TweenInfo.new(0.6), { Transparency = 0.72 }):Play()
end

-- Un „bip” al vocii de robot: scurt, stins repede, unul câte unul (vezi Sunete.Voce)
local function silaba(vorbitor)
	Sunete.Voce(vorbitor)
end

local function muzica(porneste)
	local m = sunete:FindFirstChild("Muzica")
	if not m then
		return
	end
	if porneste then
		m.Volume = 0
		m.TimePosition = 0
		m:Play()
		TweenService:Create(m, TweenInfo.new(2), { Volume = VOLUM_MUZICA }):Play()
	else
		local stingere = TweenService:Create(m, TweenInfo.new(1.5), { Volume = 0 })
		stingere.Completed:Once(function()
			if m.Volume == 0 then
				m:Stop()
			end
		end)
		stingere:Play()
	end
end

local function tween(obiect, durata, proprietati, stil)
	local t = TweenService:Create(obiect, TweenInfo.new(durata, stil or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), proprietati)
	t:Play()
	return t
end

-- Așteaptă „secunde” sau până apasă copilul SARI
local function asteapta(secunde)
	local sfarsit = os.clock() + secunde
	while os.clock() < sfarsit and not sarit do
		task.wait()
	end
end

-- Ascunde restul interfeței (meniul, statisticile...) cât rulează cutscene-ul.
-- Ecranele cu atributul „RamaneInCutscene” rămân (de ex. butonul SARI TUTORIALUL).
local function ascundeInterfata()
	for _, ecran in playerGui:GetChildren() do
		if ecran:IsA("ScreenGui") and ecran ~= gui and ecran.Enabled and not ecran:GetAttribute("RamaneInCutscene") then
			ecran.Enabled = false
			table.insert(ascunse, ecran)
		end
	end
end

local function aratInterfata()
	for _, ecran in ascunse do
		ecran.Enabled = true
	end
	table.clear(ascunse)
end

local function benzi(vizibile, durata)
	local h = if vizibile then INALTIME_BENZI else 0
	tween(baraSus, durata or 0.6, { Size = marimeBara(h) })
	tween(baraJos, durata or 0.6, { Size = marimeBara(h) })
end

-- Pune în portret o copie a celui care vorbește (Dot sau robotul copilului)
local function puneInPortret(vorbitor)
	portret:ClearAllChildren()
	local sursa
	if vorbitor == "Robot" then
		sursa = RobotClient.Asteapta()
	else
		local miez = Workspace:FindFirstChild("StatiaNeuron") and Workspace.StatiaNeuron:FindFirstChild("Miez")
		sursa = miez and miez:FindFirstChild("Dot")
	end
	if not sursa then
		return
	end
	local copie = sursa:Clone()
	for _, d in copie:GetDescendants() do
		if d:IsA("BillboardGui") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	copie:PivotTo(CFrame.new())
	Ochi3D.Pune(copie) -- ochii de pe ecranul feței, ca să apară și în portret
	copie.Parent = portret
	local centru, marime = copie:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- și Dot, și robotul privesc spre -Z (fața pivotului); camera stă în fața lor,
	-- puțin într-o parte și de sus
	local distanta = marime.Magnitude / 2 / math.tan(math.rad(15)) * 0.9
	camera.CFrame = CFrame.lookAt(centru.Position + Vector3.new(0.3, 0.12, -1).Unit * distanta, centru.Position)
	camera.Parent = portret
	portret.CurrentCamera = camera
end

local function numeRobot()
	local robot = RobotClient.Asteapta()
	local eticheta = robot.PrimaryPart and robot.PrimaryPart:FindFirstChild("Eticheta")
	local nume = eticheta and eticheta:FindFirstChild("Nume") and eticheta.Nume.Text
	return if nume and nume ~= "" then nume else "Robotul tău"
end

-- O replică: textul se scrie literă cu literă; prima atingere îl arată tot,
-- a doua trece mai departe
local function replica(pas)
	local text = pas.Replica:gsub("{robot}", numeRobot())
	dialog.Nume.Text = pas.Nume or (if pas.Vorbitor == "Robot" then numeRobot():upper() else "DOT")
	puneInPortret(pas.Vorbitor)
	dialog.Text.Text = text
	dialog.Text.MaxVisibleGraphemes = 0
	dialog.Continua.Visible = false
	dialog.Visible = true

	local total = utf8.len(text) or #text
	local gata = false
	local legatura = semnalAtingere.Event:Connect(function()
		gata = true
	end)
	local start = os.clock()
	local ultimaSilaba = -1
	while not gata and not sarit do
		local vizibile = math.floor((os.clock() - start) * VITEZA_TEXT)
		dialog.Text.MaxVisibleGraphemes = math.min(vizibile, total)
		-- un bip la fiecare 3 litere: sună ca o voce de robot
		local s = math.floor(vizibile / 3)
		if s ~= ultimaSilaba then
			ultimaSilaba = s
			silaba(pas.Vorbitor)
		end
		if vizibile >= total then
			break
		end
		task.wait()
	end
	legatura:Disconnect()
	dialog.Text.MaxVisibleGraphemes = -1
	-- Doar în Studio, pentru verificările automate: cu atributul „TestAvansAutomat” (secunde)
	-- pe Workspace, toate replicile trec singure mai departe (din cod nu se pot simula atingeri).
	local avansTest = RunService:IsStudio() and Workspace:GetAttribute("TestAvansAutomat")
	if pas.Auto or avansTest then
		-- replica merge singură mai departe (de ex. mesajele radio de la începutul intro-ului)
		asteapta(pas.Auto or avansTest)
	else
		dialog.Continua.Visible = true
		if not sarit then
			semnalAtingere.Event:Wait()
		end
	end
	dialog.Visible = false
end

-- Titlul mare: fundalul se estompează spre margini, iar două linii subțiri de lumină
-- (LinieSus / LinieJos, în culoarea sălii dacă pasul are Culoare) cresc din centru.
-- Titlul apare cu un mic zoom (UIScale „Zoom”).
local CYAN_TITLU = Color3.fromRGB(80, 220, 255)
local function titluMare(pas)
	titlu.Text.Text = pas.Titlu
	titlu.Sub.Text = pas.Sub or ""
	local culoare = pas.Culoare or CYAN_TITLU
	titlu.Sub.TextColor3 = Color3.new(1, 1, 1):Lerp(culoare, 0.55)
	titlu.Text.TextTransparency, titlu.Sub.TextTransparency = 1, 1
	titlu.Text.TextStrokeTransparency, titlu.Sub.TextStrokeTransparency = 1, 1
	-- fundalul întunecat din spatele textului: un CanvasGroup care se estompează în toate părțile
	local fundal = titlu:FindFirstChild("Fundal")
	if fundal then
		fundal.GroupTransparency = 1
		tween(fundal, 0.5, { GroupTransparency = 0 })
	end
	local linii = { titlu:FindFirstChild("LinieSus"), titlu:FindFirstChild("LinieJos") }
	for _, l in linii do
		l.BackgroundColor3 = culoare
		l.Size = UDim2.new(0, 0, 0, 3)
		tween(l, 0.7, { Size = UDim2.new(0.42, 0, 0, 3) }, Enum.EasingStyle.Quart)
	end
	local zoom = titlu:FindFirstChild("Zoom")
	if zoom then
		zoom.Scale = 0.92
		tween(zoom, 0.8, { Scale = 1 }, Enum.EasingStyle.Quart)
	end
	titlu.Visible = true
	tween(titlu.Text, 0.6, { TextTransparency = 0, TextStrokeTransparency = 0.6 })
	tween(titlu.Sub, 0.8, { TextTransparency = 0, TextStrokeTransparency = 0.7 })
	asteapta(pas.Durata or 3)
	tween(titlu.Text, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	tween(titlu.Sub, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	for _, l in linii do
		tween(l, 0.5, { Size = UDim2.new(0, 0, 0, 3) })
	end
	if fundal then
		tween(fundal, 0.5, { GroupTransparency = 1 })
	end
	asteapta(0.5)
	titlu.Visible = false
end

-- ---------------- camera lină ----------------
-- Pașii nu mută camera direct: spun doar unde ar trebui să fie („cadrul dorit”), iar un
-- strat care rulează la fiecare cadru, chiar înainte de desenare, duce camera acolo ca un
-- arc amortizat (ajunge din urmă fără să treacă de țintă). Așa camera pornește și se
-- oprește lin, iar când o mișcare nouă o întrerupe pe cea veche viteza nu sare: drumul se
-- curbează. Rulând odată cu desenarea, camera nu mai tremură față de Dot și de particule.
-- Tăieturile (Durata = 0) și zborul ca de dronă mută camera direct, fără arc.
local RIGIDITATE = 4.5 -- cât de strâns urmează camera cadrul dorit (mai mare = mai strâns)
local NUME_STRAT = "CameraCutscene"
local miscare = nil -- mișcarea în curs: { De, Spre, Start, Durata, Stil, Directie, Orbita }
local dorit = nil -- CFrame-ul unde ar trebui să fie camera acum (nil = stratul stă)
local strat = nil -- { Poz, VPoz, Dir, VDir }: unde e camera reală și cât de repede se mișcă
local ultimCadru = nil -- unde trebuie să stea camera acum (ca s-o readucem dacă o mută altcineva)

-- Un pas de arc amortizat critic (stabil la orice dt): x se apropie de țintă fără să o
-- depășească; v e viteza. Merge pentru Vector3.
local function arc(x, v, tinta, dt)
	local w = RIGIDITATE
	local f = 1 + 2 * dt * w
	local dtw2 = dt * w * w
	local det = f + dt * dtw2
	return (x * f + v * dt + tinta * (dt * dtw2)) / det, (v + (tinta - x) * dtw2) / det
end

-- Un cadru între „de” și „spre” (a de la 0 la 1). Cu un centru, poziția merge pe un arc
-- în jurul lui (unghi, rază și înălțime se schimbă treptat), pe drumul cel mai scurt.
local function intre(de, spre, a, centru)
	local poz
	if centru then
		local d0, d1 = de.Position - centru, spre.Position - centru
		local u0, u1 = math.atan2(d0.Z, d0.X), math.atan2(d1.Z, d1.X)
		local du = (u1 - u0 + math.pi) % (2 * math.pi) - math.pi
		local r0, r1 = Vector2.new(d0.X, d0.Z).Magnitude, Vector2.new(d1.X, d1.Z).Magnitude
		local u, r = u0 + du * a, r0 + (r1 - r0) * a
		poz = centru + Vector3.new(math.cos(u) * r, d0.Y + (d1.Y - d0.Y) * a, math.sin(u) * r)
	else
		poz = de.Position:Lerp(spre.Position, a)
	end
	return de.Rotation:Lerp(spre.Rotation, a) + poz
end

-- Tăietură: camera sare direct în cadru, fără arc
local function taie(cadru)
	miscare = nil
	dorit = cadru
	strat = nil
	Workspace.CurrentCamera.CFrame = cadru
	ultimCadru = cadru
end

local function actualizeazaStrat(dt)
	if miscare then
		local a = math.clamp((os.clock() - miscare.Start) / miscare.Durata, 0, 1)
		dorit = intre(miscare.De, miscare.Spre, TweenService:GetValue(a, miscare.Stil, miscare.Directie), miscare.Orbita)
		if a >= 1 then
			miscare = nil
		end
	end
	if not dorit then
		return
	end
	if not strat then
		strat = { Poz = dorit.Position, VPoz = Vector3.zero, Dir = dorit.LookVector, VDir = Vector3.zero }
	else
		strat.Poz, strat.VPoz = arc(strat.Poz, strat.VPoz, dorit.Position, dt)
		strat.Dir, strat.VDir = arc(strat.Dir, strat.VDir, dorit.LookVector, dt)
	end
	local dir = if strat.Dir.Magnitude > 1e-3 then strat.Dir else dorit.LookVector
	local cadru = CFrame.lookAt(strat.Poz, strat.Poz + dir)
	Workspace.CurrentCamera.CFrame = cadru
	ultimCadru = cadru
end

local function pornesteStrat()
	miscare, dorit, strat = nil, nil, nil
	pcall(RunService.UnbindFromRenderStep, RunService, NUME_STRAT)
	RunService:BindToRenderStep(NUME_STRAT, Enum.RenderPriority.Camera.Value + 1, actualizeazaStrat)
end

local function opresteStrat()
	miscare, dorit, strat = nil, nil, nil
	pcall(RunService.UnbindFromRenderStep, RunService, NUME_STRAT)
end

local function camera(pas)
	local tinta = if typeof(pas.Camera) == "function" then pas.Camera() else pas.Camera
	ultimCadru = tinta
	if not pas.Durata or pas.Durata <= 0 then
		taie(tinta)
		return
	end
	miscare = {
		De = dorit or Workspace.CurrentCamera.CFrame, Spre = tinta, Start = os.clock(), Durata = pas.Durata,
		Stil = pas.Stil or Enum.EasingStyle.Sine, Directie = pas.Directie or Enum.EasingDirection.InOut,
		Orbita = pas.Orbita,
	}
	-- mișcările mari de cameră au un whoosh (nu și derivele lente, de fundal)
	if pas.Durata >= 1.5 and pas.Durata <= 4 and sunete:FindFirstChild("Whoosh") then
		sunete.Whoosh:Play()
	end
	if pas.Asteapta ~= false then
		asteapta(pas.Durata)
	end
end

-- Un punct pe curba Catmull-Rom care trece prin p1 și p2 (u de la 0 la 1)
local function catmullRom(p0, p1, p2, p3, u)
	return 0.5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
		+ (3 * p1 - p0 - 3 * p2 + p3) * u * u * u)
end

-- Curba lină prin toate punctele, împărțită în bucăți egale ca lungime, ca drona să
-- zboare cu viteză constantă (altfel ar accelera pe segmentele lungi, ca tunelurile)
local function curba(puncte)
	local n = #puncte
	local mostre, distante = {}, { 0 }
	local MOSTRE = 200
	for k = 0, MOSTRE do
		local seg = (n - 1) * k / MOSTRE
		local i = math.clamp(math.floor(seg) + 1, 1, n - 1)
		local u = seg - (i - 1)
		local p = catmullRom(puncte[math.max(i - 1, 1)], puncte[i], puncte[i + 1], puncte[math.min(i + 2, n)], u)
		table.insert(mostre, p)
		if k > 0 then
			table.insert(distante, distante[k] + (p - mostre[k]).Magnitude)
		end
	end
	local total = distante[#distante]
	-- punctul aflat la „s” studs de la început
	local function la(s)
		s = math.clamp(s, 0, total)
		for k = 2, #distante do
			if distante[k] >= s then
				local bucata = distante[k] - distante[k - 1]
				local f = if bucata > 0 then (s - distante[k - 1]) / bucata else 0
				return mostre[k - 1]:Lerp(mostre[k], f)
			end
		end
		return mostre[#mostre]
	end
	return la, total
end

local DRONA_IN_SPATE = 12 -- cât de departe în spatele lui Dot zboară camera
local DRONA_SUS = 2.5

-- Zborul ca de dronă (vezi pasul Drona sus, în descriere)
local function drona(pas)
	local date = pas.Drona()
	local la, total = curba(date.Puncte)
	miscare = nil
	local function directia(s)
		local d = la(s + 1.5) - la(s - 1.5)
		d = Vector3.new(d.X, 0, d.Z)
		return if d.Magnitude > 1e-3 then d.Unit else nil
	end
	local fata = directia(0) or Vector3.zAxis
	local pozCam = la(0) - fata * DRONA_IN_SPATE + Vector3.yAxis * DRONA_SUS
	local start = os.clock()
	local durata = pas.Durata or 5
	while not sarit do
		local a = math.clamp((os.clock() - start) / durata, 0, 1)
		local s = total * (1 - math.cos(a * math.pi)) / 2 -- pornește și oprește lin
		local p = la(s)
		fata = directia(s) or fata
		if date.CuDot then
			local plutire = Vector3.yAxis * math.sin(os.clock() * 3) * 0.25
			Dot.Muta(CFrame.lookAt(p + plutire, p + plutire + fata))
			-- camera vine din urmă cu o mică întârziere, ca o dronă care îl urmărește
			local tinta = p - fata * DRONA_IN_SPATE + Vector3.yAxis * DRONA_SUS
			pozCam = pozCam:Lerp(tinta, math.min(1, RunService.RenderStepped:Wait() * 4))
			taie(CFrame.lookAt(pozCam, p + Vector3.yAxis * 0.5))
		else
			taie(CFrame.lookAt(p, p + fata))
			RunService.RenderStepped:Wait()
		end
		if a >= 1 then
			break
		end
	end
end

-- Dot zboară lin până la un cadru (vezi pasul DotLa sus, în descriere)
local function dotLa(pas)
	local tinta = if typeof(pas.DotLa) == "function" then pas.DotLa() else pas.DotLa
	local durata = pas.Durata or 0.6
	local inceput = Dot.Pivot()
	if not inceput or durata <= 0 then
		Dot.Muta(tinta)
		return
	end
	local start = os.clock()
	while not sarit do
		local a = math.clamp((os.clock() - start) / durata, 0, 1)
		Dot.Muta(inceput:Lerp(tinta, (1 - math.cos(a * math.pi)) / 2))
		if a >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
end

-- Joacă un scenariu. Întoarce true dacă s-a terminat, false dacă a fost sărit.
-- „laSarit” (opțional) rulează doar dacă se apasă SARI (de ex. deschide Atelierul).
function Cutscene.Joaca(pasi, laSarit)
	sarit = false
	ascundeInterfata()
	titlu.Visible, dialog.Visible = false, false
	baraSus.Size, baraJos.Size = marimeBara(0), marimeBara(0)
	gui.Enabled = true
	ultimCadru = Workspace.CurrentCamera.CFrame
	pornesteStrat()
	-- FixeazaCamera ascunde acoperișurile; pasul Acoperisuri le poate pune la loc
	local acoperisuri = false
	local function fixeaza(cadru)
		Comun.FixeazaCamera(cadru, true)
		if acoperisuri then
			Comun.AcoperisuriVizibile(true)
		end
	end
	fixeaza(ultimCadru)
	muzica(true)
	pornestePraful()

	-- La intrarea în joc personajul apare uneori după ce a pornit cutscene-ul, iar
	-- Roblox mută atunci camera înapoi pe el. Cât rulează cutscene-ul, o readucem
	-- (și ascundem din nou personajul). În timpul unui pas Functie camera e liberă.
	opresteaPazele()
	local paza = { Activ = true, Legaturi = {} }
	pazeCamera = paza
	local pazit = true
	local function readuce()
		task.defer(function()
			if paza.Activ and pazit and Workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
				fixeaza(ultimCadru)
			end
		end)
	end
	paza.Legaturi = {
		Workspace.CurrentCamera:GetPropertyChangedSignal("CameraType"):Connect(readuce),
		jucator.CharacterAdded:Connect(function()
			task.wait(0.1)
			if paza.Activ and pazit then
				fixeaza(ultimCadru)
			end
		end),
	}

	for _, pas in pasi do
		if sarit then
			break
		end
		if pas.Camera then
			camera(pas)
		elseif pas.Titlu then
			titluMare(pas)
		elseif pas.Replica then
			replica(pas)
		elseif pas.Fade then
			tween(fade, pas.Durata or 0.6, { BackgroundTransparency = if pas.Fade == "negru" then 0 else 1 })
			asteapta(pas.Durata or 0.6)
		elseif pas.Pauza then
			asteapta(pas.Pauza)
		elseif pas.Benzi ~= nil then
			benzi(pas.Benzi)
		elseif pas.Evidentiaza ~= nil then
			evidentiaza(pas.Evidentiaza or nil)
		elseif pas.DotLa then
			dotLa(pas)
		elseif pas.Drona then
			drona(pas)
		elseif pas.Acoperisuri ~= nil then
			acoperisuri = pas.Acoperisuri
			Comun.AcoperisuriVizibile(acoperisuri)
		elseif pas.Executa then
			pas.Executa()
		elseif pas.Functie then
			-- codul propriu are nevoie de interfața și camera normale (de ex. Atelierul)
			gui.Enabled = false
			pazit = false
			miscare, dorit, strat = nil, nil, nil -- camera e a codului propriu
			if not pas.PastreazaCamera then
				Comun.ElibereazaCamera()
			end
			pas.Functie()
			ultimCadru = Workspace.CurrentCamera.CFrame
			fixeaza(ultimCadru)
			pazit = true
			gui.Enabled = true
		end
	end

	pazit = false
	if pazeCamera == paza then
		opresteaPazele()
	end
	local terminat = not sarit
	opresteStrat()
	evidentiaza(nil)
	Dot.Revino()
	opresteaPraful()
	muzica(false)
	fade.BackgroundTransparency = 1
	titlu.Visible, dialog.Visible = false, false
	gui.Enabled = false
	Comun.ElibereazaCamera()
	aratInterfata()
	if not terminat and laSarit then
		laSarit()
	end
	return terminat
end

-- Doar replici, peste ce se vede acum (de ex. Dot explică în mijlocul unei lecții):
-- fără benzi, muzică, cameră sau buton SARI, iar restul interfeței rămâne pe ecran.
-- „replici” e o listă de { Replica = "text", Vorbitor = "Dot" | "Robot" }.
function Cutscene.Dialog(replici)
	sarit = false
	titlu.Visible, dialog.Visible = false, false
	baraSus.Size, baraJos.Size = marimeBara(0), marimeBara(0)
	butonSari.Visible = false
	fade.BackgroundTransparency = 1
	gui.Enabled = true
	for _, pas in replici do
		replica(pas)
	end
	gui.Enabled = false
	butonSari.Visible = sariPermis
end

-- Pentru butonul SARI TUTORIALUL (Mecanici/Etape.CuSari): cât e el pe ecran, SARI-ul
-- cutscene-ului e ascuns, ca să nu fie două butoane de sărit.
function Cutscene.ButonSari(vizibil)
	sariPermis = vizibil
	butonSari.Visible = vizibil
end

-- Oprește ce rulează acum (ca la SARI): pașii rămași se sar, replicile se închid.
function Cutscene.Opreste()
	sarit = true
	semnalAtingere:Fire()
end

-- Strânge tot ce a rămas pe ecran dacă un cutscene a fost întrerupt din afară
-- (firul lui a fost oprit): interfața, muzica, camera, Dot.
function Cutscene.Curata()
	opresteaPazele()
	opresteStrat()
	evidentiaza(nil)
	Dot.Revino()
	opresteaPraful()
	muzica(false)
	fade.BackgroundTransparency = 1
	titlu.Visible, dialog.Visible = false, false
	baraSus.Size, baraJos.Size = marimeBara(0), marimeBara(0)
	gui.Enabled = false
	butonSari.Visible = sariPermis
	Comun.ElibereazaCamera()
	aratInterfata()
end

atingere.Activated:Connect(function()
	semnalAtingere:Fire()
end)
UserInputService.InputBegan:Connect(function(input, procesat)
	if gui.Enabled and not procesat and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return) then
		semnalAtingere:Fire()
	end
end)
butonSari.Activated:Connect(function()
	sarit = true
	semnalAtingere:Fire()
end)

return Cutscene
