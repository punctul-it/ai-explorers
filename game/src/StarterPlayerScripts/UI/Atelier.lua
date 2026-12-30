-- Atelierul robotului: copilul își construiește robotul (cap, față, corp, mers, antenă,
-- extra, sticker, culoare) și îi dă un nume. Se deschide singur la prima intrare în joc și oricând
-- din butonul rotund „Robot” (StarterGui.Meniu.Butoane.Robot, dreapta sus) sau cu tasta R.
-- Robotul adevărat vine în fața copilului, iar camera se uită la el: fiecare piesă
-- aleasă se vede imediat (serverul reconstruiește robotul, vezi AsamblareRobot).
-- E construit în Studio: StarterGui.Atelier, cu elementele
--   Panou (cadrul din kitul de UI), Panou.Titlu, Panou.RandNume.Camp (TextBox),
--   Panou.RandNume.Aleator, Panou.Eroare,
--   Panou.File.<categorie> (câte o filă pentru fiecare categorie din Config.Robot.Piese,
--   cu Iconita randată în Blender, art/ui/iconite/Fila*.png, și numele în Eticheta),
--   Panou.Optiuni (ScrollingFrame cu UIGridLayout) cu Sablon (butonul copiat pentru fiecare opțiune:
--   Previzualizare = ViewportFrame cu piesa, Ecran = ochii pentru fețe, Gem (+ Gem.GemAles)
--   pentru culori, Nume, UIStroke „Ales” pentru piesa selectată și Lacat, cu Iconita și
--   Cerinta, peste piesele-recompensă încă blocate: Config.Robot.Deblocat),
--   Panou.Gata (buton din kit, cu textul în Eticheta)
-- Pe telefon (ecran scund), GATA iese din panou și stă jos, sub robot: altfel rândurile fixe
-- ale panoului ocupau toată înălțimea și lista de piese rămânea cu 0 px (vezi aseazaPentruEcran).
-- Piesele pentru previzualizări vin din ReplicatedStorage.Modele.PieseRobot.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Comun = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Comun"))
local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))
local Viu = require(script.Parent:WaitForChild("Viu")) -- opțiunile apar pe rând, pulsul la alegere
local Scalare = require(script.Parent:WaitForChild("Scalare")) -- Scalare.Telefon(): ecranul e scund

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local jucator = Players.LocalPlayer
local playerGui = jucator:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("Atelier")
local panou = gui:WaitForChild("Panou")
local titlu = panou:WaitForChild("Titlu")
local camp = panou:WaitForChild("RandNume"):WaitForChild("Camp")
local butonAleator = panou.RandNume:WaitForChild("Aleator")
local eroare = panou:WaitForChild("Eroare")
local file = panou:WaitForChild("File")
local optiuni = panou:WaitForChild("Optiuni")
local sablon = optiuni:WaitForChild("Sablon")
local butonGata = panou:WaitForChild("Gata")
local butonRobot = playerGui:WaitForChild("Meniu"):WaitForChild("Butoane"):WaitForChild("Robot")
local lectieGui = playerGui:WaitForChild("Lectie") -- deschis cât e o lecție în curs

local DISTANTA = 7 -- cât de departe de copil stă robotul în Atelier, în studs
local DISTANTA_CAMERA = 5.5 -- cât de departe de robot e camera
local DEPLASARE_CAMERA = 2.4 -- camera se mută la stânga, ca robotul să apară în dreapta, lângă panou
local ROTIRE = math.rad(30) -- cât se rotește robotul stânga-dreapta, ca să se vadă din toate părțile
-- Previzualizările de pe butoane: piesa văzută din față (fața robotului e spre -Z),
-- puțin din lateral și de sus
local DIRECTIE_PREVIZUALIZARE = Vector3.new(0.6, 0.4, -1).Unit
local UNGHI_PREVIZUALIZARE = 30 -- câmpul vizual al camerei, în grade
local APROPIERE_PREVIZUALIZARE = 0.72 -- sub 1: piesa umple mai mult din buton

local pieseRobot = ReplicatedStorage:WaitForChild("Modele"):WaitForChild("PieseRobot")

-- Fila aleasă se aprinde în cyan, cu textul închis; celelalte rămân bleumarin
local FUNDAL_FILA = Color3.fromRGB(30, 42, 64)
local FUNDAL_FILA_ALEASA = Color3.fromRGB(80, 220, 255)
local TEXT_FILA = Color3.fromRGB(80, 220, 255)
local TEXT_FILA_ALEASA = Color3.fromRGB(18, 24, 38)

-- Grila opțiunilor: piesele au căsuțe mari cu previzualizare, culorile sunt buline rotunde
local grila = optiuni:WaitForChild("UIGridLayout")
local CELULA_PIESE = grila.CellSize
-- Pe telefon căsuțele sunt mai scunde: pe iPhone încap două rânduri întregi
local CELULA_PIESE_TELEFON = UDim2.new(CELULA_PIESE.X.Scale, CELULA_PIESE.X.Offset, 0, 62)
local CELULA_CULORI = UDim2.new(0.2, -4, 0, 92) -- 5 gemuri pe rând

local pozitie = panou.Position
local textGata = butonGata:WaitForChild("Eticheta").Text
local TITLU_PRIMA_DATA = titlu.Text
local TITLU_DIN_NOU = "Atelierul robotului"

gui.Enabled = false
sablon.Visible = false

local Atelier = {}

local deschis = false
local ocupat = false
local categorieCurenta = Config.Robot.Piese[1].Id
local tinta = nil -- Attachment-ul din fața copilului, la care vine robotul
local conexiune = nil -- mișcarea robotului și a camerei cât e deschis Atelierul

local function robot()
	return RobotClient.Asteapta()
end

local function arataEroare(mesaj)
	eroare.Text = mesaj
	eroare.Visible = true
end

-- Numele de afișat pe butoane și în titlu
local function categorie(id)
	for _, c in Config.Robot.Piese do
		if c.Id == id then
			return c
		end
	end
	return nil
end

-- Butoanele fără imagine (antena „Fără”) au numele pe tot butonul
local function numeleCentrat(buton)
	local nume = buton.Nume
	nume.AnchorPoint = Vector2.new(0.5, 0.5)
	nume.Position = UDim2.fromScale(0.5, 0.5)
end

-- Arată pe buton cum arată piesa, înainte s-o alegi: piesa în 3D (în culoarea
-- robotului), ochii pentru fețe, culoarea pentru culori.
local function previzualizeaza(buton, idCategorie, optiune)
	local vizor, ecran = buton.Previzualizare, buton.Ecran
	vizor.Visible, ecran.Visible = false, false
	if optiune.Culoare then
		-- Un gem colorat (art/ui/kit/gem.svg), cu numele culorii dedesubt; fără fundal
		buton.BackgroundTransparency = 1
		buton.Gem.ImageColor3 = optiune.Culoare
		buton.Gem.Visible = true
		return
	end

	local folder = pieseRobot:FindFirstChild(idCategorie)
	local piesa = folder and folder:FindFirstChild(optiune.Id)
	if piesa and piesa:IsA("SurfaceGui") then
		for _, ochi in piesa:GetChildren() do
			ochi:Clone().Parent = ecran
		end
		ecran.Visible = true
		return
	end
	-- Stickerele: sigla din SurfaceGui-ul piesei (un ViewportFrame nu arată SurfaceGui-uri)
	local sigla = piesa and piesa:FindFirstChildWhichIsA("SurfaceGui", true)
	if sigla then
		for _, imagine in sigla:GetChildren() do
			imagine:Clone().Parent = ecran
		end
		ecran.Visible = true
		return
	end
	if not (piesa and piesa:FindFirstChildWhichIsA("BasePart")) then
		numeleCentrat(buton)
		return
	end

	local model = piesa:Clone()
	local culoare = Config.Robot.Optiune("Culoare", robot():GetAttribute("AspectCuloare") or "Alb")
	for _, parte in model:GetDescendants() do
		if parte:IsA("BasePart") and parte:GetAttribute("Vopsea") and culoare then
			parte.Color = culoare.Culoare
		end
	end
	model.Parent = vizor
	local centru, marime = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = UNGHI_PREVIZUALIZARE
	local distanta = marime.Magnitude / 2 / math.tan(math.rad(UNGHI_PREVIZUALIZARE / 2)) * APROPIERE_PREVIZUALIZARE
	camera.CFrame = CFrame.lookAt(centru.Position + DIRECTIE_PREVIZUALIZARE * distanta, centru.Position)
	camera.Parent = vizor
	vizor.CurrentCamera = camera
	vizor.Visible = true
end

-- Marchează opțiunea aleasă: conturul „Ales” la piese, inelul GemAles la culori
local function marcheazaPe(idAles)
	for _, buton in optiuni:GetChildren() do
		if buton:IsA("GuiButton") and buton ~= sablon then
			local aleasa = buton.Name == idAles
			if buton.Gem.Visible then
				buton.Gem.GemAles.Visible = aleasa
				buton.Ales.Enabled = false
				buton.Nume.TextColor3 = if aleasa then Color3.fromRGB(238, 243, 248) else Color3.fromRGB(150, 165, 185)
			else
				buton.Ales.Enabled = aleasa
			end
		end
	end
end

-- După atributele robotului, puse de server
local function marcheaza()
	marcheazaPe(robot():GetAttribute("Aspect" .. categorieCurenta))
end

-- Robotul „se construiește” sub ochii copilului: piesele categoriei alese apar pe rând, de jos
-- în sus, fiecare cu un contur holografic care se stinge, iar din robot sar câteva scântei.
-- La Culoare (și la deschiderea Atelierului) unda holografică trece prin tot robotul, fără să
-- ascundă nimic. Totul e doar pe client (LocalTransparencyModifier și Highlight-uri): robotul
-- de pe server rămâne neatins.
local CULOARE_HOLO = Color3.fromRGB(90, 230, 255)
local MAX_CONTURURI = 24 -- Roblox afișează cel mult 31 de Highlight-uri deodată

local function piesaCategoriei(p, idCategorie)
	if idCategorie == "Culoare" then
		return true
	elseif idCategorie == "Fata" then
		return p.Name == "Ecran" -- fața e desenată pe ecranul capului
	end
	return p:GetAttribute("Piesa") == idCategorie
end

local function construieste(idCategorie)
	local r = robot()
	local piese = {}
	for _, p in r:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 and piesaCategoriei(p, idCategorie) then
			table.insert(piese, p)
		end
	end
	if #piese == 0 then
		return
	end
	table.sort(piese, function(a, b)
		return a.Position.Y < b.Position.Y
	end)
	local doarUnda = idCategorie == "Culoare"
	local pas = math.min(0.06, 0.5 / #piese)
	local centru = Vector3.zero
	for i, p in piese do
		centru += p.Position
		if not doarUnda then
			p.LocalTransparencyModifier = 1 -- piesa nouă apare abia când îi vine rândul
		end
		task.delay((i - 1) * pas, function()
			if not p.Parent then
				return
			end
			p.LocalTransparencyModifier = 0
			if i > MAX_CONTURURI then
				return
			end
			local contur = Instance.new("Highlight")
			contur.Adornee = p
			contur.FillColor = CULOARE_HOLO
			contur.OutlineColor = Color3.new(1, 1, 1)
			contur.FillTransparency = 0.15
			contur.OutlineTransparency = 0
			contur.DepthMode = Enum.HighlightDepthMode.Occluded
			contur.Parent = p
			TweenService:Create(contur, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FillTransparency = 1,
				OutlineTransparency = 1,
			}):Play()
			task.delay(0.55, contur.Destroy, contur)
		end)
	end
	-- scântei din mijlocul pieselor noi
	local radacina = r.PrimaryPart
	if radacina and not doarUnda then
		local punct = Instance.new("Attachment")
		punct.WorldPosition = centru / #piese
		punct.Parent = radacina
		local scantei = Instance.new("ParticleEmitter")
		scantei.Color = ColorSequence.new(CULOARE_HOLO, Color3.new(1, 1, 1))
		scantei.LightEmission = 1
		scantei.Size = NumberSequence.new(0.35, 0)
		scantei.Lifetime = NumberRange.new(0.35, 0.65)
		scantei.Speed = NumberRange.new(5, 10)
		scantei.SpreadAngle = Vector2.new(180, 180)
		scantei.Drag = 4
		scantei.Rate = 0
		scantei.Parent = punct
		scantei:Emit(22)
		task.delay(1, punct.Destroy, punct)
		Sunete.Ia()
	end
end

local function alege(idCategorie, idOptiune)
	-- Se vede imediat pe buton; robotul se schimbă când răspunde serverul
	marcheazaPe(idOptiune)
	local buton = optiuni:FindFirstChild(idOptiune)
	if buton then
		Viu.Puls(buton)
	end
	local ok = pcall(Remotes.SchimbaAspect.InvokeServer, Remotes.SchimbaAspect, idCategorie, idOptiune)
	if not ok then
		marcheaza()
		return
	end
	-- piesele noi au ajuns odată cu răspunsul; un cadru de răgaz, apoi le „construim”
	task.wait()
	construieste(idCategorie)
end

-- Ce-i spunem copilului când apasă o piesă încă blocată (piesă-recompensă)
local function mesajBlocat(optiune, progres)
	return Config.Robot.MesajBlocat(optiune, progres)
end

-- Umple grila cu opțiunile categoriei alese
local function arataCategoria(id)
	categorieCurenta = id
	for _, fila in file:GetChildren() do
		if fila:IsA("GuiButton") then
			local aleasa = fila.Name == id
			fila.BackgroundColor3 = if aleasa then FUNDAL_FILA_ALEASA else FUNDAL_FILA
			fila.Eticheta.TextColor3 = if aleasa then TEXT_FILA_ALEASA else TEXT_FILA
		end
	end
	local culori = id == "Culoare"
	grila.CellSize = if culori then CELULA_CULORI
		elseif Scalare.Telefon() then CELULA_PIESE_TELEFON else CELULA_PIESE
	-- Bulinele stau centrate pe rând; căsuțele pieselor umplu rândul oricum
	grila.HorizontalAlignment = if culori then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
	grila.CellPadding = if culori then UDim2.fromOffset(4, 6) else UDim2.fromOffset(6, 6)
	for _, buton in optiuni:GetChildren() do
		if buton:IsA("GuiButton") and buton ~= sablon then
			buton:Destroy()
		end
	end
	-- progresul copilului (pus pe robot de server, Services/Statistici): ce piese-recompensă are
	local r = robot()
	-- (Niveluri: cel mai mare nivel trecut în fiecare sală, ca JSON)
	local okNiveluri, niveluri = pcall(HttpService.JSONDecode, HttpService, r:GetAttribute("Niveluri") or "{}")
	local progres = { Stele = r:GetAttribute("Stele") or 0, Carduri = r:GetAttribute("Carduri") or 0,
		Niveluri = if okNiveluri and type(niveluri) == "table" then niveluri else {} }
	for i, optiune in categorie(id).Optiuni do
		local buton = sablon:Clone()
		buton.Name = optiune.Id
		buton.Nume.Text = optiune.Nume
		buton.LayoutOrder = i
		previzualizeaza(buton, id, optiune)
		local blocat = not Config.Robot.Deblocat(optiune, progres)
		local lacat = buton:FindFirstChild("Lacat")
		if lacat then
			lacat.Visible = blocat
			lacat.Cerinta.Text = Config.Robot.TextDeblocare(optiune) or ""
		end
		buton.Visible = true
		buton.Activated:Connect(function()
			if blocat then
				arataEroare(mesajBlocat(optiune, progres))
				return
			end
			eroare.Visible = false
			alege(id, optiune.Id)
		end)
		buton.Parent = optiuni
	end
	optiuni.CanvasPosition = Vector2.zero
	marcheaza()
	-- opțiunile noi apar pe rând, cu un mic pop
	local noi = {}
	for _, buton in optiuni:GetChildren() do
		if buton:IsA("GuiButton") and buton ~= sablon then
			table.insert(noi, buton)
		end
	end
	table.sort(noi, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	Viu.Apar(noi, 0, 0.03)
end

local function numeLaIntamplare(actual)
	local sugestii = Config.Robot.SugestiiNume
	local nume
	repeat
		nume = sugestii[math.random(#sugestii)]
	until nume ~= actual or #sugestii < 2
	return nume
end

-- Robotul vine în fața copilului și se rotește încet; camera stă pe el.
local function pornestePrezentarea()
	local personaj = jucator.Character or jucator.CharacterAdded:Wait()
	local radacina = personaj:WaitForChild("HumanoidRootPart")
	tinta = Instance.new("Attachment")
	tinta.Name = "TintaAtelier"
	tinta.Parent = radacina
	RobotClient.Trimite(tinta)
	RobotClient.Spune(nil) -- o replică rămasă de dinainte ar ieși din ecran, atât de aproape

	local camera = Workspace.CurrentCamera
	local function cadru()
		local centruRobot = radacina.CFrame * Vector3.new(0, RobotClient.Inaltime(), -DISTANTA)
		local deUitat = centruRobot + Vector3.new(0, (robot():GetAttribute("Sus") or 2) / 3, 0)
		local dinFata = radacina.CFrame * Vector3.new(0, 0.8, -DISTANTA + DISTANTA_CAMERA)
		return CFrame.lookAt(dinFata, deUitat) * CFrame.new(-DEPLASARE_CAMERA, 0, 0)
	end
	Comun.FixeazaCamera(cadru(), nil, true) -- Atelierul își are cadrul lui, și pe telefon
	conexiune = RunService.RenderStepped:Connect(function()
		local unghi = math.pi + math.sin(os.clock() * 0.8) * ROTIRE
		tinta.CFrame = CFrame.new(0, RobotClient.Inaltime(), -DISTANTA) * CFrame.Angles(0, unghi, 0)
		camera.CFrame = cadru()
	end)
end

local function oprestePrezentarea()
	if conexiune then
		conexiune:Disconnect()
		conexiune = nil
	end
	RobotClient.Cheama()
	if tinta then
		tinta:Destroy()
		tinta = nil
	end
	Comun.ElibereazaCamera()
end

-- Butonul „Robot” se vede doar când nu e deschis nici Atelierul, nici o lecție
local function actualizeazaButonul()
	butonRobot.Visible = not deschis and not lectieGui.Enabled
end
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)

local function inchide()
	deschis = false
	oprestePrezentarea()
	if butonGata.Parent == gui then
		butonGata.Visible = false -- pe telefon GATA nu pleacă odată cu panoul
	end
	local iesire = TweenService:Create(panou, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.new(0, -panou.AbsoluteSize.X - 24, pozitie.Y.Scale, pozitie.Y.Offset),
	})
	iesire.Completed:Connect(function()
		if not deschis then
			gui.Enabled = false
			actualizeazaButonul()
		end
	end)
	iesire:Play()
end

-- „Gata!”: numele trece prin server (filtru + salvare, împreună cu piesele alese)
local function trimite()
	if ocupat then
		return
	end
	if (utf8.len(camp.Text) or 0) < Config.Robot.NumeMin then
		arataEroare("Dă-i un nume robotului sau apasă „Alt nume”!")
		return
	end

	ocupat = true
	butonGata.Eticheta.Text = "..."
	local ok, reusit, rezultat = pcall(Remotes.NumesteRobot.InvokeServer, Remotes.NumesteRobot, camp.Text)
	butonGata.Eticheta.Text = textGata
	ocupat = false

	if ok and reusit then
		inchide()
	else
		arataEroare(if ok then rezultat else "Ceva n-a mers. Mai încearcă o dată.")
	end
end

camp:GetPropertyChangedSignal("Text"):Connect(function()
	local lungime = utf8.len(camp.Text)
	if lungime and lungime > Config.Robot.NumeMax then
		camp.Text = camp.Text:sub(1, utf8.offset(camp.Text, Config.Robot.NumeMax + 1) - 1)
	end
	eroare.Visible = false
end)
butonAleator.Activated:Connect(function()
	camp.Text = numeLaIntamplare(camp.Text)
end)
butonGata.Activated:Connect(trimite)
camp.FocusLost:Connect(function(enter)
	if enter then
		trimite()
	end
end)
for _, fila in file:GetChildren() do
	if fila:IsA("GuiButton") then
		fila.Visible = #categorie(fila.Name).Optiuni > 1 -- o categorie cu o singură opțiune n-are ce alege
		fila.Activated:Connect(function()
			arataCategoria(fila.Name)
		end)
	end
end

-- Deschide Atelierul. Nu se deschide peste o lecție sau cât camera e fixă, în afară de
-- cazul în care îl deschide chiar intro-ul (dinIntro = true): acolo camera e deja pe
-- robot, iar Atelierul o preia de unde e, fără clipire.
-- Așezarea pentru telefon. Panoul are înălțimea ecranului, iar titlul, numele, filele și GATA
-- au înălțimi fixe; pe un telefon scund (Galaxy A06, 338 px) lista de piese rămânea cu 0 px,
-- pe iPhone 17 Pro cu 30 px (verificat pe 10 dec 2026). Pe telefon:
--   - panoul începe sub butoanele Roblox din stânga sus (logo, meniu, chat), care altfel
--     acopereau titlul; titlul nu mai apare (câmpul de nume spune deja „Cum îl cheamă?”);
--   - GATA iese din panou și stă jos, în dreptul robotului (nu în colț, unde e săritura);
--   - filele sunt mai scunde, cu iconița mai mică (altfel stătea peste nume);
--   - desenul panoului are jos o margine transparentă de ~31 px: panoul coboară cu ea sub
--     ecranul util, iar lista se oprește deasupra liniei albastre, nu peste ea;
--   - filele au cel puțin 48 px lățime (degetul le nimerește) și se derulează în lateral.
-- Pe PC rămâne așezarea din Studio.
local listaFile = file:WaitForChild("UIListLayout")
local spatiere = panou:WaitForChild("UIPadding")
local GuiService = game:GetService("GuiService")
local studio = {
	Marime = panou.Size,
	Pozitie = panou.Position,
	Gata = { Parent = butonGata.Parent, Size = butonGata.Size, Position = butonGata.Position, AnchorPoint = butonGata.AnchorPoint },
	Jos = spatiere.PaddingBottom,
	File = file.Size,
	Flex = listaFile.HorizontalFlex,
}
local LATIME_FILA_TELEFON = 48
local ICONITA_FILA_TELEFON = UDim2.fromOffset(34, 34)
local COBORARE_TELEFON = 14 -- cât trece marginea transparentă a panoului sub ecranul util
local JOS_TELEFON = UDim.new(0, 42) -- marginea transparentă (~31 px) + spațiu până la listă
local function aseazaPentruEcran()
	local telefon = Scalare.Telefon()
	butonGata.Visible = true
	titlu.Visible = not telefon
	if telefon then
		-- de la sub bara Roblox (+4 px) până jos, cu marginea transparentă în afara ecranului util
		local sus = GuiService.TopbarInset.Max.Y + 4
		panou.Size = UDim2.new(studio.Marime.X.Scale, studio.Marime.X.Offset, 1, COBORARE_TELEFON - sus)
		pozitie = UDim2.new(studio.Pozitie.X.Scale, studio.Pozitie.X.Offset, 0.5, (sus + COBORARE_TELEFON) / 2)
	else
		panou.Size = studio.Marime
		pozitie = studio.Pozitie
	end
	if telefon then
		butonGata.Parent = gui
		butonGata.AnchorPoint = Vector2.new(0.5, 1)
		butonGata.Position = UDim2.new(0.72, 0, 1, -10)
		butonGata.Size = UDim2.fromOffset(220, 60)
	else
		butonGata.Parent = studio.Gata.Parent
		butonGata.AnchorPoint = studio.Gata.AnchorPoint
		butonGata.Position = studio.Gata.Position
		butonGata.Size = studio.Gata.Size
	end
	spatiere.PaddingBottom = if telefon then JOS_TELEFON else studio.Jos
	file.Size = if telefon then UDim2.new(studio.File.X.Scale, studio.File.X.Offset, 0, 62) else studio.File
	listaFile.HorizontalFlex = if telefon then Enum.UIFlexAlignment.None else studio.Flex
	for _, fila in file:GetChildren() do
		if fila:IsA("GuiButton") then
			local latime = fila:GetAttribute("LatimeStudio") or fila.Size.X.Offset
			fila:SetAttribute("LatimeStudio", latime)
			local iconita = fila:FindFirstChild("Iconita")
			if iconita then
				local marime = iconita:GetAttribute("MarimeStudio") or iconita.Size
				iconita:SetAttribute("MarimeStudio", marime)
				iconita.Size = if telefon then ICONITA_FILA_TELEFON else marime
			end
			fila.Size = UDim2.new(0, if telefon then LATIME_FILA_TELEFON else latime, fila.Size.Y.Scale, fila.Size.Y.Offset)
		end
	end
end

-- Închide Atelierul fără să trimită numele (o folosește UI/TestStudio la verificări)
function Atelier.Ascunde()
	if deschis then
		inchide()
	end
end

function Atelier.Arata(dinIntro)
	if deschis or lectieGui.Enabled or (Workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable and dinIntro ~= true) then
		return
	end
	deschis = true
	aseazaPentruEcran()
	local r = robot()
	local numit = r:GetAttribute("Numit") == true
	titlu.Text = if numit then TITLU_DIN_NOU else TITLU_PRIMA_DATA
	camp.Text = if numit then r.PrimaryPart.Eticheta.Nume.Text else ""
	eroare.Visible = false
	butonRobot.Visible = false
	arataCategoria(Config.Robot.Piese[1].Id)

	panou.Position = UDim2.new(0, -panou.AbsoluteSize.X - 24, pozitie.Y.Scale, pozitie.Y.Offset)
	gui.Enabled = true
	TweenService:Create(panou, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = pozitie }):Play()
	pornestePrezentarea()
	-- o undă holografică trece prin robot cât vine în fața copilului
	task.delay(0.4, construieste, "Culoare")
end

butonRobot.Activated:Connect(Atelier.Arata)
-- Pe PC, tasta R deschide Atelierul (litera apare pe buton doar când există tastatură)
butonRobot.Tasta.Visible = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
UserInputService.InputBegan:Connect(function(input, procesat)
	if not procesat and input.KeyCode == Enum.KeyCode.R and butonRobot.Visible then
		Atelier.Arata()
	end
end)

-- Când serverul termină de reconstruit robotul, marcajul urmează ce s-a ales de fapt
task.spawn(function()
	local r = robot()
	r.AttributeChanged:Connect(function(nume)
		if deschis and nume == "Aspect" .. categorieCurenta then
			marcheaza()
		end
	end)
end)

return Atelier
