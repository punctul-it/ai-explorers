-- Ce folosesc toate mecanicile pe client: obiectele din lecții, trimiterea robotului
-- la o stație, camera fixă, acțiunile către server și ecranul de rezultat.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Rezultat = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Rezultat"))
local Card = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Card"))
local Tranzitie = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Tranzitie"))
local Scalare = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Scalare"))
local Sunete = require(script.Parent:WaitForChild("Sunete"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local modele = ReplicatedStorage:WaitForChild("Modele"):WaitForChild("Obiecte")

local Comun = {}

local UNGHI_NORMAL = 70 -- unghiul de vedere implicit al camerei Roblox, în grade

local miscare = nil -- { Humanoid, WalkSpeed, JumpPower, JumpHeight } cât camera e fixă

-- Etichetele zonelor și acoperișurile (vezi mai jos) se strâng o singură dată într-o
-- listă, plus ce apare după (harta vine pe bucăți, cu StreamingEnabled), în loc să
-- parcurgem toată harta la fiecare fixare a camerei (pe telefoanele slabe se simțea).
local etichete = {} -- [BillboardGui] = true
local acoperisuri = {} -- [Model] = true
local function inregistreaza(d)
	if d.Name == "EtichetaZona" and d:IsA("BillboardGui") then
		etichete[d] = true
	elseif d:GetAttribute("AscunsCuCameraFixa") then
		acoperisuri[d] = true
	end
end
for _, d in Workspace:GetDescendants() do
	inregistreaza(d)
end
Workspace.DescendantAdded:Connect(inregistreaza)
Workspace.DescendantRemoving:Connect(function(d)
	etichete[d] = nil
	acoperisuri[d] = nil
end)

-- Etichetele mari ale zonelor (BillboardGui-uri numite „EtichetaZona”, puse în Studio)
-- se ascund cât camera e fixă pe o stație, ca să nu acopere lecția.
local function eticheteZone(vizibile)
	for e in etichete do
		e.Enabled = vizibile
	end
end

-- Acoperișurile stației (modele cu atributul „AscunsCuCameraFixa”, puse în Studio, de ex.
-- Workspace.StatiaNeuron.Acoperis) dispar pentru copil cât camera e fixă: camerele lecțiilor
-- și ale cutscene-urilor filmează de sus, iar acoperișul le-ar sta în cale.
local function acoperisuriVizibile(vizibile)
	for m in acoperisuri do
		do
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = if vizibile then 0 else 1
				elseif p:IsA("Light") then
					p.Enabled = vizibile
				end
			end
		end
	end
end

-- Cutscene-urile filmate din interior (de ex. intro-ul) pun acoperișurile la loc
Comun.AcoperisuriVizibile = acoperisuriVizibile

-- Personajul copilului devine invizibil pentru el cât camera e fixă, ca să nu acopere
-- scena (ceilalți jucători îl văd în continuare: e doar o setare locală)
-- Personajul copilului e ascuns cât camera e fixă. O singură ascundere nu ajunge:
-- accesoriile (părul, pălăria) se încarcă adesea după personaj, iar scripturile de cameră
-- ale Roblox schimbă și ele transparența. Așa că, cât e ascuns, îl ascundem la fiecare
-- cadru, după camera Roblox (altfel, de ex. în Atelier, unde camera stă chiar în fața
-- copilului, i s-ar vedea părul în cadru).
local NUME_ASCUNDERE = "AscundePersonajul"

local function seteazaTransparenta(personaj, valoare)
	for _, parte in personaj:GetDescendants() do
		if parte:IsA("BasePart") or parte:IsA("Decal") then
			parte.LocalTransparencyModifier = valoare
		end
	end
end

local function personajVizibil(vizibil)
	pcall(RunService.UnbindFromRenderStep, RunService, NUME_ASCUNDERE)
	local personaj = Players.LocalPlayer.Character
	if vizibil then
		if personaj then
			seteazaTransparenta(personaj, 0)
		end
		return
	end
	RunService:BindToRenderStep(NUME_ASCUNDERE, Enum.RenderPriority.Camera.Value + 2, function()
		local p = Players.LocalPlayer.Character
		if p then
			seteazaTransparenta(p, 1)
		end
	end)
end

-- Cât are o lecție pornită (atributul „InLectie” pus de LessonService pe jucător) sau cât
-- camera e fixă (cutscene-uri, Atelier), copilul e „singur” în stație: ceilalți
-- jucători și roboții lor (Workspace.Roboti.Robot_<UserId>) devin invizibili doar pentru el,
-- cu tot cu etichetele lor. Pe un server încap mai mulți copii (în nucleu se văd între ei),
-- iar doi copii pot face aceeași lecție în aceeași sală fără să se încurce: obiectele
-- lecțiilor sunt oricum create doar la fiecare copil (vezi Mecanici/*).
--
-- Invers: cât un alt copil e în meniul principal, în intro sau în Atelier, robotul LUI stă în
-- locul fix din fața camerei lui (același pentru toți) și își schimbă piesele. Serverul pune
-- atunci pe robot atributul „InPregatire” (vezi AnuntaPregatirea), iar la ceilalți robotul
-- nu se vede. Altfel, cu 6 copii intrați deodată, stăteau 6 roboți unul în altul în nucleu.
-- Bucla reaplică la jumătate de secundă, ca să prindă jucătorii care intră între timp și
-- piesele noi ale unui robot care tocmai se construiește.
local ASCUNS = "AscunsInLectie" -- atribut local pe ce am ascuns noi, ca să știm ce punem la loc
local singur = false
local cameraFixa = false

local function modelVizibil(model, vizibil)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = if vizibil then 0 else 1
		elseif d:IsA("LayerCollector") or d:IsA("Light") then -- numele, balonul, fața (SurfaceGui), luminile
			if not vizibil and d.Enabled then
				d.Enabled = false
				d:SetAttribute(ASCUNS, true)
			elseif vizibil and d:GetAttribute(ASCUNS) then
				d.Enabled = true
				d:SetAttribute(ASCUNS, nil)
			end
		elseif d:IsA("Humanoid") then -- numele de deasupra capului
			if not vizibil and d.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
				d:SetAttribute(ASCUNS, d.DisplayDistanceType.Name)
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			elseif vizibil and d:GetAttribute(ASCUNS) then
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType[d:GetAttribute(ASCUNS)]
				d:SetAttribute(ASCUNS, nil)
			end
		end
	end
end

local function robotulAltuia(robot)
	return robot.Name ~= "Robot_" .. Players.LocalPlayer.UserId
end

local function ceilaltiVizibili(vizibili)
	for _, jucator in Players:GetPlayers() do
		if jucator ~= Players.LocalPlayer and jucator.Character then
			modelVizibil(jucator.Character, vizibili)
		end
	end
	local roboti = Workspace:FindFirstChild("Roboti")
	for _, robot in if roboti then roboti:GetChildren() else {} do
		if robotulAltuia(robot) then
			modelVizibil(robot, vizibili and robot:GetAttribute("InPregatire") ~= true)
		end
	end
end

local function actualizeazaSingur()
	local da = cameraFixa or Players.LocalPlayer:GetAttribute("InLectie") == true
	if da == singur then
		return
	end
	singur = da
	ceilaltiVizibili(not da)
end

task.spawn(function()
	local roboti = Workspace:WaitForChild("Roboti")
	local function urmareste(robot)
		if robotulAltuia(robot) then
			robot:GetAttributeChangedSignal("InPregatire"):Connect(function()
				modelVizibil(robot, not singur and robot:GetAttribute("InPregatire") ~= true)
			end)
		end
	end
	roboti.ChildAdded:Connect(urmareste)
	for _, robot in roboti:GetChildren() do
		urmareste(robot)
	end
	while true do
		if singur then
			ceilaltiVizibili(false)
		else
			for _, robot in roboti:GetChildren() do
				if robotulAltuia(robot) and robot:GetAttribute("InPregatire") == true then
					modelVizibil(robot, false)
				end
			end
		end
		task.wait(0.5)
	end
end)

-- Îi spune serverului când copilul ăsta e „în pregătire”: camera e fixă, dar nu dintr-o lecție
-- (deci meniul principal, intro-ul sau Atelierul). Robotul pornește ascuns pe server; îl
-- arătăm abia după o secundă întreagă de mers liber, ca să nu clipească între meniu și Atelier.
function Comun.AnuntaPregatirea()
	local trimis, liberDin = nil, nil
	while true do
		local acum = cameraFixa and Players.LocalPlayer:GetAttribute("InLectie") ~= true
		liberDin = if acum then nil else liberDin or os.clock()
		local stare = acum or os.clock() - liberDin < 1
		if stare ~= trimis and (acum or not stare) then
			trimis = stare
			Remotes.Pregatire:FireServer(stare)
		end
		task.wait(0.25)
	end
end

Players.LocalPlayer:GetAttributeChangedSignal("InLectie"):Connect(actualizeazaSingur)

-- Camera stă fixă pe stație (o piesă din Studio, orientată cum trebuie să privească),
-- personajul nu se mișcă, iar butoanele de mers de pe telefon sunt ascunse, ca să
-- rămână loc pe ecran pentru interfața lecției. „tinta” e piesa sau direct un CFrame.
-- Piesa poate avea atributul UnghiVedere (în grade): o cameră pusă mai departe, cu unghi
-- mai mic, arată scena mai „plată”, ca într-un joc din lateral.
local SARITURA = 8 -- de la câți studs o mutare de cameră e o „săritură” (cu clipire)

-- Personajul stă pe loc cât camera e fixă. Dacă între timp copilul a dat Reset (merge
-- în intro și în Atelier), personajul nou e înghețat și el, iar la eliberare primește
-- vitezele lui (nu pe ale celui vechi).
local function ingheata(personaj)
	local humanoid = personaj and personaj:FindFirstChildOfClass("Humanoid")
	if not humanoid or (miscare and miscare[1] == humanoid) then
		return
	end
	miscare = { humanoid, humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight }
	humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = 0, 0, 0
end

Players.LocalPlayer.CharacterAdded:Connect(function(personaj)
	if cameraFixa then
		personaj:WaitForChild("Humanoid", 5)
		ingheata(personaj)
	end
end)

-- Paza camerei: cât e fixă, nimic nu o poate elibera în afară de ElibereazaCamera. Roblox o
-- pune înapoi pe personaj când acesta reapare, iar atunci copilul putea da zoom și roti camera
-- în mijlocul lecției (văzut de Vlad, 12 dec 2026). Rulează imediat după scripturile de cameră
-- ale Roblox, deci nu se vede nicio săritură. Cutscene-urile mișcă și ele camera: ținem minte
-- ultimul cadru bun.
local ultimulCadru, ultimulUnghi = nil, nil
RunService:BindToRenderStep("PazaCamereiLectiei", Enum.RenderPriority.Camera.Value + 1, function()
	if not cameraFixa then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable and ultimulCadru then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame, camera.FieldOfView = ultimulCadru, ultimulUnghi
	else
		ultimulCadru, ultimulUnghi = camera.CFrame, camera.FieldOfView
	end
end)

-- În părțile în care copilul merge prin sală (Scan Lab, Brain Gym) camera îl urmează și se
-- poate roti, ca să vadă în jur, dar fără zoom (rotița sau ciupitul pe telefon): de departe se
-- pierdea din logica jocului, de ex. se vedeau toate ascunzătorile deodată.
local ZOOM_LECTIE = 14 -- studs de la cameră la personaj (aproape cât zoom-ul de la intrarea în joc)
local zoomVechi = nil -- { minim, maxim } de dinainte de lecție
local function actualizeazaZoom()
	local eu = Players.LocalPlayer
	if eu:GetAttribute("InLectie") == true then
		if not zoomVechi then
			zoomVechi = { eu.CameraMinZoomDistance, eu.CameraMaxZoomDistance }
			eu.CameraMaxZoomDistance = ZOOM_LECTIE
			eu.CameraMinZoomDistance = ZOOM_LECTIE
		end
	elseif zoomVechi then
		eu.CameraMinZoomDistance, eu.CameraMaxZoomDistance = zoomVechi[1], zoomVechi[2]
		zoomVechi = nil
	end
end
Players.LocalPlayer:GetAttributeChangedSignal("InLectie"):Connect(actualizeazaZoom)
actualizeazaZoom()

-- Un butoi sau o cutie în spatele copilului împingea camera în ceafa lui (Brain Gym). Camera
-- Roblox ignoră piesele pe jumătate transparente, deci obiectele lecției aflate între copil
-- și locul camerei devin transparente cât stau acolo. Doar pe ecranul copilului; regulile
-- jocului (ce vede robotul) se calculează pe server și nu se schimbă.
local TRANSPARENTA = 0.65
local GROSIME = 1.5 -- studs: raza verificată în jurul liniei cap–cameră
local transparente = {} -- [model] = true

local function facTransparent(model, valoare)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = valoare
		end
	end
end

local function obiecteleDinSpate()
	local gasite = {}
	local eu = Players.LocalPlayer
	local cap = eu.Character and eu.Character:FindFirstChild("Head")
	local obiecte = Workspace:FindFirstChild("ObiecteLectie")
	local camera = Workspace.CurrentCamera
	if eu:GetAttribute("InLectie") ~= true or not cap or not obiecte
		or camera.CameraType == Enum.CameraType.Scriptable then
		return gasite
	end
	local filtru = OverlapParams.new()
	filtru.FilterType = Enum.RaycastFilterType.Include
	filtru.FilterDescendantsInstances = { obiecte }
	local mijloc = cap.Position - camera.CFrame.LookVector * (ZOOM_LECTIE / 2)
	local cutie = CFrame.lookAt(mijloc, cap.Position)
	for _, parte in Workspace:GetPartBoundsInBox(cutie, Vector3.new(GROSIME, GROSIME, ZOOM_LECTIE), filtru) do
		local model = parte
		while model.Parent ~= obiecte do
			model = model.Parent
		end
		gasite[model] = true
	end
	return gasite
end

task.spawn(function()
	while true do
		task.wait(0.1)
		local gasite = obiecteleDinSpate()
		for model in transparente do
			if not gasite[model] then
				facTransparent(model, 0)
				transparente[model] = nil
			end
		end
		for model in gasite do
			if not transparente[model] then
				facTransparent(model, TRANSPARENTA)
				transparente[model] = true
			end
		end
	end
end)

-- Pe telefon, panoul de sus și editorul de jos iau mult din înălțimea ecranului, iar
-- terenul lecției rămânea sub ele (grila din Precision Track, banda din Shield Base).
-- Camera vede mai larg (terenul apare mai mic, dar întreg) și privește puțin mai jos, ca
-- terenul să urce în banda liberă dintre panouri. Unghiul se lărgește, nu se mută camera
-- înapoi: unele camere stau lângă un perete și ar intra în el.
-- Camera unei săli poate avea atributul „DepartareTelefon”; Workspace îl poate avea pentru
-- toate (de reglat în Play); altfel DEPARTARE_TELEFON. 1.25 = terenul încape cu un sfert mai mult.
local DEPARTARE_TELEFON = 1.25
local COBORARE_TELEFON = 5 -- grade
local UNGHI_MAXIM_TELEFON = 95 -- grade; mai larg de atât, marginile se deformează

local function cadruTelefon(cadru, unghi, tinta)
	local factor = (typeof(tinta) == "Instance" and tinta:GetAttribute("DepartareTelefon"))
		or Workspace:GetAttribute("DepartareTelefon") or DEPARTARE_TELEFON
	local coborare = Workspace:GetAttribute("CoborareTelefon") or COBORARE_TELEFON
	local unghiNou = math.deg(2 * math.atan(math.tan(math.rad(unghi) / 2) * factor))
	return cadru * CFrame.Angles(math.rad(-coborare), 0, 0), math.min(unghiNou, UNGHI_MAXIM_TELEFON)
end

-- faraClipire = true: fără tranziția neagră (cutscene-urile își fac singure tăieturile;
-- camera lor se mișcă singură, deci rămâne neschimbată și pe telefon)
-- cadruIntreg: camera rămâne exact cum e dată, și pe telefon (de ex. Atelierul)
function Comun.FixeazaCamera(tinta, faraClipire, cadruIntreg)
	local camera = Workspace.CurrentCamera
	local nou = if typeof(tinta) == "CFrame" then tinta else tinta.CFrame
	local unghi = if typeof(tinta) == "Instance" then tinta:GetAttribute("UnghiVedere") or UNGHI_NORMAL else UNGHI_NORMAL
	if not faraClipire and not cadruIntreg and Scalare.Telefon() then
		nou, unghi = cadruTelefon(nou, unghi, tinta)
	end
	-- clipire doar când camera chiar sare (din nucleu în sală sau în alt loc din sală),
	-- nu când o lecție fixează din nou camera în același loc
	local sare = camera.CameraType ~= Enum.CameraType.Scriptable or (camera.CFrame.Position - nou.Position).Magnitude > SARITURA
	if sare and not faraClipire then
		Tranzitie.Clipire(0.45)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = nou
	camera.FieldOfView = unghi
	ultimulCadru, ultimulUnghi = nou, unghi
	GuiService.TouchControlsEnabled = false
	eticheteZone(false)
	acoperisuriVizibile(false)
	personajVizibil(false)
	cameraFixa = true
	actualizeazaSingur()
	ingheata(Players.LocalPlayer.Character)
end

-- Readuce camera și mersul la normal (nu face nimic dacă nu erau fixate)
function Comun.ElibereazaCamera()
	if not miscare and Workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	Tranzitie.Clipire(0.4) -- camera se întoarce la copil: fără săritură bruscă
	cameraFixa = false -- înainte de schimbarea tipului, altfel paza ar fixa-o la loc
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Workspace.CurrentCamera.FieldOfView = UNGHI_NORMAL
	GuiService.TouchControlsEnabled = true
	eticheteZone(true)
	acoperisuriVizibile(true)
	personajVizibil(true)
	actualizeazaSingur()
	if miscare then
		local humanoid = miscare[1]
		humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = miscare[2], miscare[3], miscare[4]
		miscare = nil
	end
end

-- Un obiect din lecție, colorat după lecție (piesele numite „Culoare”)
function Comun.Obiect(tip, culoare)
	local model = modele[tip]:Clone()
	for _, parte in model:GetDescendants() do
		if parte:IsA("BasePart") and parte.Name == "Culoare" then
			parte.Color = Config.Culori[culoare]
		end
	end
	return model
end

-- Așază modelul pe fața de sus a unei plăci-marcaj
function Comun.PePlaca(model, placa)
	model:PivotTo(placa.CFrame * CFrame.new(0, placa.Size.Y / 2, 0))
end

-- Evidențiază un obiect cu verde (corect) sau roșu (greșit). Cu „durata” (secunde),
-- evidențierea se stinge singură după atât timp; fără ea, rămâne.
-- Pe lângă culoare, deasupra obiectului sare un semn ✓ sau ✗: cine nu deosebește
-- verdele de roșu (daltonism) vede tot ce a fost corect.
local function semn(model, corect)
	local gui = Instance.new("BillboardGui")
	gui.Name = "SemnCorect"
	gui.Size = UDim2.fromOffset(44, 44)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local cerc = Instance.new("TextLabel")
	cerc.Size = UDim2.fromScale(1, 1)
	cerc.AnchorPoint = Vector2.new(0.5, 0.5)
	cerc.Position = UDim2.fromScale(0.5, 0.5)
	cerc.BackgroundColor3 = if corect then Color3.fromRGB(40, 170, 90) else Color3.fromRGB(210, 60, 60)
	cerc.Text = if corect then "✓" else "✗"
	cerc.TextColor3 = Color3.new(1, 1, 1)
	cerc.TextScaled = true
	cerc.Font = Enum.Font.GothamBold
	Instance.new("UICorner", cerc).CornerRadius = UDim.new(1, 0)
	local contur = Instance.new("UIStroke", cerc)
	contur.Color = Color3.new(1, 1, 1)
	contur.Thickness = 2
	local scara = Instance.new("UIScale", cerc)
	scara.Scale = 0.3
	cerc.Parent = gui
	-- deasupra modelului (sau a piesei), fără să depindă de PrimaryPart
	local inaltime = 1
	if model:IsA("Model") then
		local _, marime = model:GetBoundingBox()
		inaltime = marime.Y
		gui.Adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	elseif model:IsA("BasePart") then
		inaltime = model.Size.Y
		gui.Adornee = model
	end
	gui.StudsOffsetWorldSpace = Vector3.new(0, inaltime / 2 + 1, 0)
	gui.Parent = model
	TweenService:Create(scara, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	return gui
end

function Comun.Evidentiaza(model, corect, durata)
	if corect then Sunete.Corect() else Sunete.Gresit() end
	local evidentiere = Instance.new("Highlight")
	evidentiere.FillColor = if corect then Color3.fromRGB(80, 220, 120) else Color3.fromRGB(255, 90, 90)
	evidentiere.OutlineColor = evidentiere.FillColor
	evidentiere.FillTransparency = 0.4
	evidentiere.Parent = model
	local bifa = semn(model, corect)
	if durata then
		task.delay(durata, function()
			if evidentiere.Parent then
				local stingere = TweenService:Create(evidentiere, TweenInfo.new(0.4), { FillTransparency = 1, OutlineTransparency = 1 })
				stingere.Completed:Connect(function()
					evidentiere:Destroy()
				end)
				stingere:Play()
			end
			if bifa.Parent then
				bifa:Destroy()
			end
		end)
	end
end

-- Trimite robotul lângă o piesă din stație; întoarce Attachment-ul, de distrus la final
function Comun.TrimiteRobotul(piesa, pozitieRelativa)
	local tinta = Instance.new("Attachment")
	tinta.Name = "TintaRobot"
	tinta.CFrame = pozitieRelativa
	tinta.Parent = piesa
	RobotClient.Trimite(tinta)
	return tinta
end

-- Trimite o acțiune a lecției curente la server; întoarce nil la orice eroare
function Comun.Actiune(nume, ...)
	local ok, raspuns = pcall(Remotes.ActiuneLectie.InvokeServer, Remotes.ActiuneLectie, nume, ...)
	return if ok then raspuns else nil
end

-- Ecranul de final: „Încearcă din nou” cere o lecție nouă de la aceeași mecanică.
-- Mecanica poate da propriul titlu (final.Titlu); altfel se afișează scorul.
-- La mecanicile cu niveluri: final.NivelUrmator transformă primul buton în
-- „Nivelul următor”, iar final.Puncte (1–3) dă direct nota.
-- Cu final.Card (un card de concept nou), întâi apare cardul („Ce ai învățat”).
function Comun.ArataRezultat(lectie, final, laIesire)
	if (final.Puncte or 0) >= 2 or (not final.Puncte and final.Corecte == final.Total) then
		Sunete.Reusita()
	else
		Sunete.Aproape() -- rezultat slab: un sunet blând, nu tăcere
	end
	if final.Card then
		Card.Arata(final.Card)
	end
	if final.CardAlgoritm and Players.LocalPlayer:GetAttribute("InLectie") then -- al doilea card: numele algoritmului (de ex. Find-S)
		Card.Arata(final.CardAlgoritm)
	end
	-- copilul a închis lecția cât era cardul pe ecran (X, ieșit din sală): fără rezultat în
	-- lobby (butonul „Din nou” de acolo ar fi pornit o lecție de oriunde)
	if (final.Card or final.CardAlgoritm) and not Players.LocalPlayer:GetAttribute("InLectie") then
		return
	end
	local titlu = if final.Titlu then final.Titlu
		elseif final.Corecte == final.Total
		then ("Perfect! %d din %d"):format(final.Corecte, final.Total)
		else ("%d din %d corecte"):format(final.Corecte, final.Total)
	local urmator = final.NivelUrmator
	Rezultat.Arata(titlu, final.Explicatie, final.XP or 0, {
		DinNou = function()
			laIesire(false)
			Remotes.CereLectie:FireServer(lectie.Mecanica, urmator or lectie.Nivel)
		end,
		Gata = function()
			laIesire(true)
		end,
	}, final.Acuratete, {
		Puncte = final.Puncte,
		TextDinNou = if urmator then "NIVELUL URMĂTOR" else nil,
		Deblocat = final.Deblocat, -- piesă sau culoare nouă în Atelier
	})
end

return Comun
