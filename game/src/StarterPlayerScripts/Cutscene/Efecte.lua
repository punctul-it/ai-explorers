-- Efecte speciale pentru variantele de intro (Cutscene/Intro), doar pe client:
--   Salt(nivel, durata): saltul în hiperspațiu, pe trepte. Nivelul merge lin spre:
--     0.1 = croaziera (nava merge înainte: luminițele trec pe lângă cameră, cu dâre scurte),
--     0.25 = încărcarea (stelele se întind mai tare, unghiul camerei se strânge),
--     1 = hiperspațiul (dâre lungi, inele de lumină ca un tunel, unghi foarte larg),
--     0 = frâna (dârele se strâng la loc). SaltGata() strânge tot.
--   HUD(arata), Incarca(durata), Distanta(de, durata): panoul de bord peste imagine
--     (destinația, distanța care scade, bara motorului care se umple).
--   Radio(text) / RadioInchide(): mesajele radio ale lui Dot, într-un panou de transmisie
--     (portret holografic cu linii de scanare, unda vocii, text scris literă cu literă),
--     care merg singure, fără atingere. Radio întoarce cât durează scrisul.
--   Aprindere(k): sunetul când se aprinde stația: k = 0 miezul (un „bum” de energie),
--     1..6 sălile (câte o notă, tot mai sus, ca o melodie), „gata” = acordul de final.
--   LobbyStins(centru) / LobbyAprinde(inel): luminile din tavanul lobby-ului (nucleul) se
--     sting și se aprind apoi în valuri, din centru spre margini (inel 1..5; nil = toate).
--   Scanare(centru): o rază de scanare coboară prin lobby, iar panoul de bord scrie
--     „SCANARE...”, apoi „ANTRENOR NOU DETECTAT”.
--   Flash(durata): ecranul se face alb și se stinge (ieșirea din hiperspațiu).
--   Alarma(pornita): lumina scenei devine roșie și pulsează, ca la o pană de curent;
--     cu false, lumina revine la ce era.
--   Tremur(forta, durata): camera tremură (motoarele, sosirea bruscă).
--   Sunet(nume, viteza, volum): un sunet din SoundService.Cutscene, cu alt ton.
-- Toate lucrează peste camera pe care o mută motorul de cutscene, în ordine, la fiecare
-- cadru: întâi motorul (Camera + 1), apoi tremurul (+ 2), apoi stelele (+ 3), care stau
-- „lipite” de cameră.
-- Construit în Studio: StarterGui.Cutscene.HUD (CanvasGroup) cu Destinatie, Distanta,
-- Colturi, Motor (Eticheta, Procent, Bara.Umplere) și Radio (Portret = ViewportFrame,
-- Linii.Scan, Led, Antet, Unda.B1..B10, Text, Bruiaj, UIScale „Scala”);
-- StarterGui.Tranzitie.Alb; SoundService.Cutscene: Salt și Radio (din biblioteca
-- licențiată Roblox, Pro Sound Effects) și Voce (bipul vocii).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))
local Ochi3D = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Ochi3D"))
local Scalare = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Scalare"))

local Efecte = {}

local PRIORITATE = Enum.RenderPriority.Camera.Value

local function tween(obiect, durata, proprietati, stil, directie)
	local t = TweenService:Create(obiect, TweenInfo.new(durata, stil or Enum.EasingStyle.Quad,
		directie or Enum.EasingDirection.Out), proprietati)
	t:Play()
	return t
end

-- ---------------- sunete ----------------
function Efecte.Sunet(nume, viteza, volum)
	local sursa = SoundService:FindFirstChild("Cutscene")
	sursa = sursa and sursa:FindFirstChild(nume)
	if not sursa then
		return
	end
	local s = sursa:Clone()
	s.PlaybackSpeed = viteza or 1
	s.Volume = volum or s.Volume
	s.Parent = SoundService
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

-- ---------------- saltul în hiperspațiu ----------------
local NUMAR_STELE = 170
local VITEZA = 1500 -- studs pe secundă, spre cameră, în hiperspațiu
local ADANCIME = 600 -- cât de departe în fața camerei apar stelele
local CULORI_STELE = {
	Color3.fromRGB(235, 245, 255), Color3.fromRGB(235, 245, 255), Color3.fromRGB(150, 205, 255),
	Color3.fromRGB(110, 230, 255), Color3.fromRGB(200, 160, 255),
}
local CULORI_INELE = { Color3.fromRGB(80, 220, 255), Color3.fromRGB(170, 120, 255) }
local SEGMENTE_INEL = 14

local salt = nil -- { Folder, Stele, Inele, Nivel (NumberValue), FovBaza, UrmInel }

-- O stea nouă, undeva în tubul din fața camerei (nu chiar în centru, ca să nu treacă prin cameră)
local function puneStea(s, departe)
	local unghi = math.random() * math.pi * 2
	local raza = 13 + math.random() ^ 0.7 * 80
	s.X, s.Y = math.cos(unghi) * raza, math.sin(unghi) * raza
	s.Z = if departe then -ADANCIME * (0.75 + math.random() * 0.25) else -math.random() * ADANCIME
	s.L = 0.6 + math.random() * 0.8
end

-- Un inel de lumină (din segmente scurte), ca o poartă prin care trece camera
local function inelNou()
	local raza = 30 + math.random() * 12
	local culoare = CULORI_INELE[#salt.Inele % 2 + 1]
	local piese = {}
	for k = 1, SEGMENTE_INEL do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = culoare
		p.Size = Vector3.new(2 * math.pi * raza / SEGMENTE_INEL * 0.7, 0.5, 0.5)
		p.Parent = salt.Folder
		piese[k] = p
	end
	table.insert(salt.Inele, { Piese = piese, Raza = raza, Z = -ADANCIME, Rotire = math.random() * math.pi })
end

local function pasSalt(dt)
	local cam = Workspace.CurrentCamera
	local f = salt.Nivel.Value
	-- până la 0.1 (croaziera) viteza crește repede, ca luminițele să treacă vizibil pe
	-- lângă cameră; de acolo în sus accelerează spre hiperspațiu
	local v = VITEZA * f ^ 1.3 + 40 * math.min(f / 0.1, 1) + 4
	local cf = cam.CFrame
	local lungime = 0.3 + 75 * f ^ 1.5
	for _, s in salt.Stele do
		s.Z += v * dt
		if s.Z > 5 then
			puneStea(s, true)
		end
		local l = lungime * s.L
		s.Parte.Size = Vector3.new(0.16, 0.16, l)
		s.Parte.CFrame = cf * CFrame.new(s.X, s.Y, s.Z - l / 2)
		-- apar treptat în depărtare, nu dintr-odată
		s.Parte.Transparency = math.clamp((-s.Z - ADANCIME * 0.75) / (ADANCIME * 0.25), 0, 1)
	end

	-- inelele: doar în hiperspațiu
	if f > 0.75 and os.clock() >= salt.UrmInel then
		inelNou()
		salt.UrmInel = os.clock() + 0.12
	end
	for i = #salt.Inele, 1, -1 do
		local inel = salt.Inele[i]
		inel.Z += v * 0.85 * dt
		if inel.Z > 3 or f < 0.4 then
			for _, p in inel.Piese do
				p:Destroy()
			end
			table.remove(salt.Inele, i)
		else
			local transparenta = 0.35 + 0.6 * math.clamp((-inel.Z - ADANCIME * 0.7) / (ADANCIME * 0.3), 0, 1)
			for k, p in inel.Piese do
				local u = inel.Rotire + (k - 1) / SEGMENTE_INEL * math.pi * 2
				p.CFrame = cf * CFrame.new(math.cos(u) * inel.Raza, math.sin(u) * inel.Raza, inel.Z)
					* CFrame.Angles(0, 0, u + math.pi / 2)
				p.Transparency = transparenta
			end
		end
	end

	-- unghiul camerei: se strânge la încărcare, se lărgește mult în hiperspațiu
	local incarcare = math.clamp((f - 0.12) / 0.13, 0, 1) -- croaziera nu strânge imaginea
	local zbor = math.clamp((f - 0.3) / 0.7, 0, 1)
	cam.FieldOfView = salt.FovBaza - 14 * incarcare * (1 - zbor) + 38 * zbor
end

function Efecte.Salt(nivel, durata)
	if not salt then
		local cam = Workspace.CurrentCamera
		local folder = Instance.new("Folder")
		folder.Name = "Hiperspatiu"
		folder.Parent = cam
		local stele = {}
		for i = 1, NUMAR_STELE do
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.Neon
			p.Color = CULORI_STELE[i % #CULORI_STELE + 1]
			p.Size = Vector3.new(0.16, 0.16, 0.3)
			p.Parent = folder
			local s = { Parte = p }
			puneStea(s, false)
			stele[i] = s
		end
		local valoare = Instance.new("NumberValue")
		salt = { Folder = folder, Stele = stele, Inele = {}, Nivel = valoare, FovBaza = cam.FieldOfView, UrmInel = 0 }
		RunService:BindToRenderStep("SaltCutscene", PRIORITATE + 3, pasSalt)
	end
	tween(salt.Nivel, durata, { Value = nivel }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

function Efecte.SaltGata()
	if not salt then
		return
	end
	pcall(RunService.UnbindFromRenderStep, RunService, "SaltCutscene")
	Workspace.CurrentCamera.FieldOfView = salt.FovBaza
	salt.Folder:Destroy()
	salt.Nivel:Destroy()
	salt = nil
end

-- ---------------- panoul de bord ----------------
local CYAN = Color3.fromRGB(80, 220, 255)

local function hud()
	local gui = Players.LocalPlayer.PlayerGui:FindFirstChild("Cutscene")
	return gui and gui:FindFirstChild("HUD")
end

local function virgula(x)
	return (string.format("%.1f", x):gsub("%.", ","))
end

function Efecte.HUD(arata)
	local h = hud()
	if not h then
		return
	end
	if arata then
		h.Motor.Visible = false
		h.Motor.Bara.Umplere.Size = UDim2.fromScale(0, 1)
		h.Motor.Procent.Text = "0%"
		h.Distanta.Text = "DISTANȚĂ: 4,2 ani-lumină"
		h.GroupTransparency = 1
		h.Visible = true
		tween(h, 0.6, { GroupTransparency = 0 })
	elseif h.Visible then
		tween(h, 0.4, { GroupTransparency = 1 })
		task.delay(0.4, function()
			if h.GroupTransparency > 0.99 then
				h.Visible = false
			end
		end)
	end
end

-- Bara motorului se umple în „durata” secunde, cu un tic care urcă în ton la fiecare 10%
function Efecte.Incarca(durata)
	local h = hud()
	if not h then
		return
	end
	local motor = h.Motor
	motor.Visible = true
	motor.Bara.Umplere.BackgroundColor3 = CYAN
	task.spawn(function()
		local t0, ultim = os.clock(), -1
		while h.Visible do
			local f = math.clamp((os.clock() - t0) / durata, 0, 1)
			motor.Bara.Umplere.Size = UDim2.fromScale(f, 1)
			motor.Procent.Text = math.floor(f * 100) .. "%"
			local zece = math.floor(f * 10)
			if zece ~= ultim then
				ultim = zece
				Sunete.Tic(0.8 + f * 1.4)
			end
			if f >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		motor.Procent.Text = "SALT!"
		motor.Bara.Umplere.BackgroundColor3 = Color3.new(1, 1, 1)
		tween(motor.Bara.Umplere, 0.4, { BackgroundColor3 = CYAN })
	end)
end

-- Distanța scade până la zero în „durata” secunde (cât ține hiperspațiul)
function Efecte.Distanta(de, durata)
	local h = hud()
	if not h then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while h.Visible do
			local f = math.clamp((os.clock() - t0) / durata, 0, 1)
			h.Distanta.Text = "DISTANȚĂ: " .. virgula(de * (1 - f) ^ 2) .. " ani-lumină"
			if f >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		h.Distanta.Text = "AI AJUNS!"
	end)
end

-- ---------------- radioul lui Dot ----------------
local LATIME_RADIO = 400
local LITERE_PE_SECUNDA = 40
local radio = nil -- { Panou, Legatura, Text, Start, Total }

local function panouRadio()
	local h = hud()
	return h and h:FindFirstChild("Radio")
end

-- Dot în portret, ca o hologramă (aceeași copie ca în dialogul obișnuit)
local function puneDot(portret)
	portret:ClearAllChildren()
	local miez = Workspace:FindFirstChild("StatiaNeuron") and Workspace.StatiaNeuron:FindFirstChild("Miez")
	local sursa = miez and miez:FindFirstChild("Dot")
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
	Ochi3D.Pune(copie)
	copie.Parent = portret
	local centru, marime = copie:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distanta = marime.Magnitude / 2 / math.tan(math.rad(15)) * 0.62
	camera.CFrame = CFrame.lookAt(centru.Position + Vector3.new(0.3, 0.12, -1).Unit * distanta, centru.Position)
	camera.Parent = portret
	portret.CurrentCamera = camera
end

local function bip()
	Sunete.Voce("Dot")
end

-- Animația panoului, la fiecare cadru: scrisul, unda vocii, linia de scanare, pâlpâitul
local function animaRadio()
	local panou = radio.Panou
	local t = os.clock()
	local vizibile = math.floor((t - radio.Start) * LITERE_PE_SECUNDA)
	local vorbeste = vizibile < radio.Total
	panou.Text.MaxVisibleGraphemes = if vorbeste then vizibile else -1
	local silaba = math.floor(vizibile / 3)
	if vorbeste and silaba ~= radio.Silaba then
		radio.Silaba = silaba
		bip()
	end
	for k = 1, 10 do
		local b = panou.Unda:FindFirstChild("B" .. k)
		if b then
			local inaltime = if vorbeste then 4 + math.abs(math.noise(t * 11, k * 0.37)) * 34 else 3
			b.Size = UDim2.fromOffset(4, math.min(inaltime, 20))
		end
	end
	local scan = panou.Linii.Scan
	scan.Position = UDim2.new(0, 0, (t * 0.6) % 1, -3)
	panou.Led.BackgroundTransparency = if math.floor(t * 2.5) % 2 == 0 then 0 else 0.7
	-- hologramă: pâlpâie din când în când
	panou.Portret.ImageTransparency = if math.noise(t * 6, 4.2) > 0.32 then 0.45 else 0.05
end

function Efecte.Radio(text)
	local panou = panouRadio()
	if not panou then
		return 0
	end
	local nou = radio == nil
	if nou then
		radio = { Panou = panou }
		panou.Scala.Scale = Scalare.Factor()
		puneDot(panou.Portret)
		panou.Size = UDim2.fromOffset(0, panou.Size.Y.Offset)
		panou.Visible = true
		tween(panou, 0.35, { Size = UDim2.fromOffset(LATIME_RADIO, panou.Size.Y.Offset) }, Enum.EasingStyle.Quart)
		panou.Bruiaj.BackgroundTransparency = 0.2
		tween(panou.Bruiaj, 0.5, { BackgroundTransparency = 1 })
		Efecte.Sunet("Radio", 1, 0.5)
		radio.Legatura = RunService.RenderStepped:Connect(animaRadio)
	else
		-- replica următoare: un mic bruiaj, ca o schimbare de frecvență
		panou.Bruiaj.BackgroundTransparency = 0.6
		tween(panou.Bruiaj, 0.25, { BackgroundTransparency = 1 })
	end
	panou.Text.Text = text
	panou.Text.MaxVisibleGraphemes = 0
	radio.Total = utf8.len(text) or #text
	radio.Start = os.clock() + (if nou then 0.35 else 0)
	radio.Silaba = -1
	return radio.Total / LITERE_PE_SECUNDA + (if nou then 0.35 else 0)
end

function Efecte.RadioInchide()
	if not radio then
		return
	end
	local r = radio
	radio = nil
	r.Legatura:Disconnect()
	Efecte.Sunet("Radio", 1.15, 0.35)
	local inchidere = tween(r.Panou, 0.25, { Size = UDim2.fromOffset(0, r.Panou.Size.Y.Offset) }, Enum.EasingStyle.Quart,
		Enum.EasingDirection.In)
	inchidere.Completed:Once(function()
		if not radio then
			r.Panou.Visible = false
		end
	end)
end

-- ---------------- sunetele aprinderii ----------------
-- Notele sălilor urcă pe o gamă pentatonică (sună bine orice ordine), iar la final
-- trei note împreună fac un acord, ca un „gata!”.
local NOTE = { 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2 }
local TON_BAZA = 0.9

function Efecte.Aprindere(k)
	if k == 0 then
		Efecte.Sunet("Salt", 0.5, 0.7)
		Efecte.Sunet("Voce", 0.5, 0.6)
	elseif k == "gata" then
		for _, n in { 1, 5 / 4, 3 / 2, 2 } do
			Efecte.Sunet("Voce", TON_BAZA * 1.5 * n, 0.35)
		end
	else
		local ton = TON_BAZA * NOTE[math.clamp(k, 1, #NOTE)]
		Efecte.Sunet("Voce", ton, 0.55)
		Efecte.Sunet("Voce", ton / 2, 0.3)
	end
end

-- ---------------- luminile din lobby ----------------
-- Panourile de lumină din tavanul nucleului (Tavan_Cyan, cu SurfaceLight) și lumina
-- luminatorului din centru (Luminator_Cyan), grupate pe inele după distanța de centru.
local lobby = nil -- { [Parte] = { Culoare, Material, Inel } }
local STINS_LOBBY = Color3.fromRGB(38, 46, 60)

local function panouriLobby(centru)
	local acoperis = Workspace:FindFirstChild("StatiaNeuron") and Workspace.StatiaNeuron:FindFirstChild("Acoperis")
	local panouri = {}
	for _, d in (acoperis and acoperis:GetDescendants() or {}) do
		if d:IsA("BasePart") and (d.Name == "Tavan_Cyan" or d.Name == "Luminator_Cyan") then
			local r = Vector2.new(d.Position.X - centru.X, d.Position.Z - centru.Z).Magnitude
			local inel = if r < 8 then 0 elseif r < 20 then 1 elseif r < 30 then 2 elseif r < 40 then 3 elseif r < 52 then 4 else 5
			panouri[d] = { Culoare = d.Color, Material = d.Material, Inel = inel }
		end
	end
	return panouri
end

local function lumineazaPanou(parte, aprins)
	for _, l in parte:GetChildren() do
		if l:IsA("Light") then
			l.Enabled = aprins
		end
	end
end

function Efecte.LobbyStins(centru)
	if lobby then
		return
	end
	lobby = panouriLobby(centru)
	for parte in lobby do
		parte.Material = Enum.Material.SmoothPlastic
		parte.Color = STINS_LOBBY
		lumineazaPanou(parte, false)
	end
end

function Efecte.LobbyAprinde(inel)
	if not lobby then
		return
	end
	for parte, info in lobby do
		if inel == nil or info.Inel == inel then
			parte.Material = info.Material
			parte.Color = Color3.new(1, 1, 1)
			tween(parte, 0.6, { Color = info.Culoare })
			lumineazaPanou(parte, true)
			if inel == nil then
				parte.Color = info.Culoare
			end
		end
	end
	if inel == nil then
		lobby = nil
	end
end

-- ---------------- scanarea la intrare ----------------
local VERDE = Color3.fromRGB(110, 255, 160)

function Efecte.Scanare(centru)
	local h = hud()
	-- raza: o placă subțire de lumină cât lobby-ul, care coboară din tavan până în podea
	local raza = Instance.new("Part")
	raza.Name = "RazaScanare"
	raza.Anchored, raza.CanCollide, raza.CanQuery, raza.CanTouch, raza.CastShadow = true, false, false, false, false
	raza.Material = Enum.Material.Neon
	raza.Color = CYAN
	raza.Transparency = 0.75
	raza.Size = Vector3.new(108, 0.2, 76)
	raza.CFrame = CFrame.new(centru + Vector3.new(0, 16, 0))
	raza.Parent = Workspace.CurrentCamera
	tween(raza, 1.6, { CFrame = CFrame.new(centru + Vector3.new(0, 0.3, 0)) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	Efecte.Sunet("Radio", 0.8, 0.35)
	task.delay(1.6, function()
		tween(raza, 0.3, { Transparency = 1 }).Completed:Once(function()
			raza:Destroy()
		end)
	end)
	if not h then
		return
	end
	-- panoul de bord, doar cu textul de sus și colțurile
	h.Motor.Visible = false
	if h:FindFirstChild("Radio") then
		h.Radio.Visible = false
	end
	h.Destinatie.TextColor3 = CYAN
	h.Distanta.Text = ""
	h.GroupTransparency = 1
	h.Visible = true
	tween(h, 0.3, { GroupTransparency = 0 })
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 1.7 do
			h.Destinatie.Text = "SCANARE" .. string.rep(".", math.floor((os.clock() - t0) * 4) % 4)
			task.wait(0.05)
		end
		h.Destinatie.Text = "ANTRENOR NOU DETECTAT"
		h.Destinatie.TextColor3 = VERDE
		h.Distanta.Text = "Bine ai venit pe Stația Neuron!"
		Efecte.Aprindere("gata")
		task.wait(1.8)
		Efecte.HUD(false)
		task.delay(0.5, function()
			h.Destinatie.Text = "DESTINAȚIE: STAȚIA NEURON"
			h.Destinatie.TextColor3 = CYAN
		end)
	end)
end

-- ---------------- flash-ul alb ----------------
function Efecte.Flash(durata)
	local alb = Players.LocalPlayer.PlayerGui:FindFirstChild("Tranzitie")
	alb = alb and alb:FindFirstChild("Alb")
	if not alb then
		return
	end
	alb.BackgroundTransparency = 0
	tween(alb, durata or 0.8, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- ---------------- alarma ----------------
local alarma = nil -- { Legatura, Salvat = { proprietăți } }

function Efecte.Alarma(pornita)
	local corectie = Lighting:FindFirstChild("CorectieCuloare")
	if pornita and not alarma and corectie then
		alarma = {
			Salvat = { Tint = corectie.TintColor, Brightness = corectie.Brightness, Saturation = corectie.Saturation,
				Ambient = Lighting.Ambient },
		}
		local t0 = os.clock()
		alarma.Legatura = RunService.RenderStepped:Connect(function()
			-- lumina roșie pulsează ca un girofar
			local puls = (math.sin((os.clock() - t0) * 5) + 1) / 2
			corectie.TintColor = Color3.fromRGB(255, 120, 110):Lerp(Color3.fromRGB(255, 60, 60), puls)
			corectie.Brightness = -0.12 + puls * 0.08
			corectie.Saturation = -0.1
			Lighting.Ambient = Color3.fromRGB(70, 20, 25):Lerp(Color3.fromRGB(120, 30, 35), puls)
		end)
	elseif not pornita and alarma then
		alarma.Legatura:Disconnect()
		local s = alarma.Salvat
		alarma = nil
		if corectie then
			tween(corectie, 1.2, { TintColor = s.Tint, Brightness = s.Brightness, Saturation = s.Saturation })
		end
		tween(Lighting, 1.2, { Ambient = s.Ambient })
	end
end

-- ---------------- tremurul camerei ----------------
local tremurPornit = false

function Efecte.Tremur(forta, durata)
	if tremurPornit then
		pcall(RunService.UnbindFromRenderStep, RunService, "TremurCutscene")
		tremurPornit = false
	end
	if not forta or forta <= 0 then
		return
	end
	local cam = Workspace.CurrentCamera
	-- baza = unde ar sta camera fără tremur. Motorul de cutscene pune camera la loc la
	-- fiecare cadru, înaintea tremurului; dacă n-a mutat-o (stă pe loc), păstrăm baza veche,
	-- ca tremurul să nu se adune de la un cadru la altul.
	local baza, pusDeNoi = cam.CFrame, nil
	local t0 = os.clock()
	tremurPornit = true
	RunService:BindToRenderStep("TremurCutscene", PRIORITATE + 2, function()
		local t = os.clock() - t0
		if cam.CFrame ~= pusDeNoi then
			baza = cam.CFrame
		end
		if durata and t >= durata then
			cam.CFrame = baza
			pcall(RunService.UnbindFromRenderStep, RunService, "TremurCutscene")
			tremurPornit = false
			return
		end
		local a = forta * (if durata then 1 - t / durata else 1)
		pusDeNoi = baza * CFrame.new(math.noise(t * 9, 0.3) * a, math.noise(0.7, t * 9) * a, 0)
			* CFrame.Angles(0, 0, math.noise(t * 7, 2.1) * a * 0.02)
		cam.CFrame = pusDeNoi
	end)
end

-- Oprește tot (de ex. la SARI)
function Efecte.Opreste()
	Efecte.Alarma(false)
	Efecte.Tremur(0)
	Efecte.SaltGata()
	Efecte.RadioInchide()
	Efecte.HUD(false)
	Efecte.LobbyAprinde(nil)
end

return Efecte
