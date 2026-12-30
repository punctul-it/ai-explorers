-- Stația Neuron văzută din afară (doar pe client): ca un neuron adevărat, nucleul are un
-- miez care pulsează, iar pe tuneluri („dendritele”) aleargă impulsuri de lumină spre săli,
-- fiecare în culoarea sălii. Acoperișurile sălilor au contur de neon și un inel în mijloc.
-- Se animă doar când camera e deasupra acoperișurilor (în intro), ca să nu încarce telefonul.
-- Intro-ul poate „stinge” stația și s-o aprindă sală cu sală (NeuronExterior.Stinge / Aprinde).
-- Construit în Studio: piesele cu atributul NeonExterior (și Sala = Modul_* sau „Nucleu”) din
-- Modul_*.Acoperis și StatiaNeuron.Acoperis (MiezNeuron, InelMiez) și dungile din
-- StatiaNeuron.NeuronExterior (Dendrita, cu atributele Start și Final).

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local NeuronExterior = {}

local DEASUPRA = 316 -- de la ce înălțime a camerei animăm (acoperișurile sunt la ~318)
local PERIOADA_IMPULS = 1.6 -- secunde între două impulsuri pe același tunel
local DURATA_IMPULS = 1.3
local STINS = Color3.fromRGB(28, 36, 52)

-- Piesele vin pe rând (StreamingEnabled: sălile îndepărtate se încarcă mai târziu), așa că
-- le adunăm și pe cele care apar după pornire. O sală încă stinsă în intro rămâne stinsă
-- și dacă piesele ei apar abia acum.
local piese = {} -- [Parte] = { Parte, Culoare, Sala }
local dendrite = {} -- [Parte] = true
local miez, inelMiez = nil, nil
local aprinse = nil -- nil = tot aprins; altfel { [sala] = true } pentru sălile aprinse

local function stingePiesa(p)
	p.Parte.Material = Enum.Material.SmoothPlastic
	p.Parte.Color = STINS
end

local function adauga(d)
	if not (d:IsA("BasePart") and d:GetAttribute("NeonExterior")) or piese[d] then
		return
	end
	local p = { Parte = d, Culoare = d.Color, Sala = d:GetAttribute("Sala") }
	piese[d] = p
	if d.Name == "Dendrita" then
		dendrite[d] = true
	elseif d.Name == "MiezNeuron" then
		miez = d
	elseif d.Name == "InelMiez" then
		inelMiez = d
	end
	if aprinse and not aprinse[p.Sala] then
		stingePiesa(p)
	end
	d.AncestryChanged:Connect(function(_, parinte)
		if not parinte then
			piese[d], dendrite[d] = nil, nil
		end
	end)
end

local function colecteaza()
	local statia = Workspace:WaitForChild("StatiaNeuron")
	for _, d in statia:GetDescendants() do
		adauga(d)
	end
	statia.DescendantAdded:Connect(adauga)
end

-- Stinge toată stația (neonul devine gri închis)
function NeuronExterior.Stinge()
	aprinse = {}
	for _, p in piese do
		stingePiesa(p)
	end
end

-- Aprinde o sală (sau „Nucleu”), cu o mică explozie de lumină; nil = tot
function NeuronExterior.Aprinde(sala)
	if sala == nil then
		aprinse = nil
	elseif aprinse then
		aprinse[sala] = true
	end
	for _, p in piese do
		if sala == nil or p.Sala == sala then
			p.Parte.Material = Enum.Material.Neon
			p.Parte.Color = Color3.new(1, 1, 1)
			TweenService:Create(p.Parte, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Color = p.Culoare }):Play()
		end
	end
end

-- Un impuls care aleargă de la nucleu spre sală, pe acoperișul tunelului
local function impuls(dendrita, folder)
	if dendrita.Material ~= Enum.Material.Neon then
		return -- sala e încă stinsă
	end
	local a, b = dendrita:GetAttribute("Start"), dendrita:GetAttribute("Final")
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(1.6, 1.6, 1.6)
	p.Material = Enum.Material.Neon
	p.Color = Color3.new(1, 1, 1):Lerp(dendrita.Color, 0.4)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Position = a
	p.Parent = folder
	TweenService:Create(p, TweenInfo.new(DURATA_IMPULS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ Position = b }):Play()
	TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, DURATA_IMPULS - 0.3),
		{ Transparency = 1, Size = Vector3.new(0.4, 0.4, 0.4) }):Play()
	task.delay(DURATA_IMPULS, function()
		p:Destroy()
	end)
end

function NeuronExterior.Porneste()
	colecteaza()
	local folder = Instance.new("Folder")
	folder.Name = "ImpulsuriNeuron"
	folder.Parent = Workspace
	local miezBaza, inelBaza = nil, nil
	local urmatorul = {}
	RunService.Heartbeat:Connect(function()
		if Workspace.CurrentCamera.CFrame.Position.Y < DEASUPRA then
			return
		end
		local t = os.clock()
		if miez then
			miezBaza = miezBaza or miez.Size
			miez.Size = miezBaza * (1 + math.sin(t * 2.2) * 0.08)
		end
		if inelMiez then
			inelBaza = inelBaza or inelMiez.CFrame
			inelMiez.CFrame = inelBaza * CFrame.Angles(t * 0.8, 0, 0) * CFrame.Angles(0, math.sin(t * 0.7) * 0.4, 0)
		end
		for d in dendrite do
			-- tunelurile pornesc decalat
			urmatorul[d] = urmatorul[d] or (t + math.random() * PERIOADA_IMPULS)
			if t >= urmatorul[d] then
				urmatorul[d] = t + PERIOADA_IMPULS
				impuls(d, folder)
			end
		end
	end)
end

return NeuronExterior
