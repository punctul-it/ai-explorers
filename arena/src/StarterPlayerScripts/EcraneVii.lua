-- Ecranele din spatele Arenei, animate: o rețea neuronală în care neuronii plutesc ușor, iar
-- semnale de lumină aleargă pe legături. La răspuns și la final trece prin toate ecranele un
-- val de culoare (Unda), ca și cum sala ar reacționa la ce se întâmplă în joc.
--
-- Doar decor, pe client. Ecranele sunt construite în Studio: Workspace.Arena.Ecrane, câte o
-- piesă cu SurfaceGui.Imagine (fundalul, randat în Blender cu art/harta/arena_sala.py).
-- Neuronii și legăturile sunt Frame-uri create aici. Pentru telefoane slabe, rețeaua se
-- mișcă de CADRE ori pe secundă, nu la fiecare cadru.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local EcraneVii = {}

local CADRE = 30
local NEURONI = 12 -- pe un ecran lateral; cel din mijloc are dublu, pe margini
local LEGATURI = 2 -- câte legături pleacă din fiecare neuron (spre cei mai apropiați)
local SEMNALE = 4 -- puncte de lumină care aleargă pe legăturile unui ecran
local PLUTIRE = 0.045 -- cât se depărtează un neuron de locul lui (din înălțimea ecranului)
local CYAN = Color3.fromRGB(120, 235, 255)
local PORTOCALIU = Color3.fromRGB(255, 180, 80)
local LINIE = Color3.fromRGB(70, 190, 230)
local DURATA_UNDEI = 1.6

local ecrane = {}
local unda = nil -- { Culoare, Start }

local function punct(parinte, marime, culoare, transparenta, strat)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(marime, marime)
	f.BackgroundColor3 = culoare
	f.BackgroundTransparency = transparenta
	f.BorderSizePixel = 0
	f.ZIndex = strat
	local colt = Instance.new("UICorner")
	colt.CornerRadius = UDim.new(0.5, 0)
	colt.Parent = f
	f.Parent = parinte
	return f
end

local function construieste(piesa, zaruri)
	local gui = piesa:WaitForChild("SurfaceGui", 10)
	if not gui then
		return
	end
	local centru = piesa.Name == "Centru"
	local L, H = piesa.Size.X * gui.PixelsPerStud, piesa.Size.Y * gui.PixelsPerStud
	local imagine = gui:FindFirstChild("Imagine")
	if imagine then
		-- rețeaua din imagine rămâne în fund, ștearsă, și se mișcă încet: dă adâncime
		imagine.ImageTransparency = 0.5
		imagine.BackgroundColor3 = Color3.fromRGB(10, 62, 92)
		imagine.AnchorPoint = Vector2.new(0.5, 0.5)
		imagine.Size = UDim2.fromScale(1.12, 1.12)
	end
	local strat = Instance.new("Frame")
	strat.Name = "Retea"
	strat.BackgroundTransparency = 1
	strat.Size = UDim2.fromScale(1, 1)
	strat.ZIndex = 2
	strat.Parent = gui

	-- locurile neuronilor: la întâmplare, dar nu unul peste altul
	local e = { Imagine = imagine, Neuroni = {}, Legaturi = {}, Semnale = {}, L = L, H = H, X = piesa.Position.X }
	local cate = if centru then NEURONI * 2 else NEURONI
	for _ = 1, cate * 12 do
		if #e.Neuroni >= cate then
			break
		end
		local x, y = zaruri:NextNumber(0.06, 0.94) * L, zaruri:NextNumber(0.05, 0.95) * H
		local liber = not (centru and math.abs(x / L - 0.5) < 0.27) -- mijlocul e al titlului
		for _, n in e.Neuroni do
			if (Vector2.new(x, y) - n.Acasa).Magnitude < H * 0.15 then
				liber = false
			end
		end
		if liber then
			local portocaliu = zaruri:NextInteger(1, 6) == 1
			local culoare = if portocaliu then PORTOCALIU else CYAN
			local marime = zaruri:NextInteger(9, 17)
			table.insert(e.Neuroni, {
				Acasa = Vector2.new(x, y), Pozitie = Vector2.new(x, y), Culoare = culoare,
				Halou = punct(strat, marime * 2.8, culoare, 0.8, 2),
				Miez = punct(strat, marime, culoare, 0.05, 4),
				Faza = zaruri:NextNumber(0, 6.28), Viteza = zaruri:NextNumber(0.35, 0.8),
			})
		end
	end

	-- legăturile: fiecare neuron cu cei mai apropiați
	local facute = {}
	for i, n in e.Neuroni do
		local altii = {}
		for j, m in e.Neuroni do
			if j ~= i then
				table.insert(altii, { J = j, D = (m.Acasa - n.Acasa).Magnitude })
			end
		end
		table.sort(altii, function(a, b) return a.D < b.D end)
		for k = 1, math.min(LEGATURI, #altii) do
			local j = altii[k].J
			local cheie = math.min(i, j) * 100 + math.max(i, j)
			if not facute[cheie] and altii[k].D < H * 0.6 then
				facute[cheie] = true
				local linie = Instance.new("Frame")
				linie.AnchorPoint = Vector2.new(0.5, 0.5)
				linie.BackgroundColor3 = LINIE
				linie.BackgroundTransparency = 0.4
				linie.BorderSizePixel = 0
				linie.ZIndex = 3
				linie.Parent = strat
				table.insert(e.Legaturi, { A = n, B = e.Neuroni[j], Linie = linie })
			end
		end
	end

	for _ = 1, if #e.Legaturi > 0 then SEMNALE else 0 do
		table.insert(e.Semnale, {
			Punct = punct(strat, 8, Color3.new(1, 1, 1), 0, 5),
			Legatura = e.Legaturi[zaruri:NextInteger(1, #e.Legaturi)],
			T = zaruri:NextNumber(), Viteza = zaruri:NextNumber(0.5, 1.1), Invers = false,
		})
	end
	table.insert(ecrane, e)
end

-- Semnalul a ajuns la capăt: pleacă mai departe pe altă legătură a aceluiași neuron
local function maiDeparte(e, s)
	local capat = if s.Invers then s.Legatura.A else s.Legatura.B
	local posibile = {}
	for _, l in e.Legaturi do
		if l ~= s.Legatura and (l.A == capat or l.B == capat) then
			table.insert(posibile, l)
		end
	end
	local noua = if #posibile > 0 then posibile[math.random(#posibile)] else e.Legaturi[math.random(#e.Legaturi)]
	s.Legatura, s.Invers, s.T = noua, noua.B == capat, 0
	capat.Aprins = os.clock() -- neuronul clipește când ajunge semnalul la el
end

local function misca(e, acum, dt)
	if e.Imagine then
		e.Imagine.Position = UDim2.fromScale(0.5 + 0.04 * math.sin(acum * 0.11 + e.X), 0.5 + 0.03 * math.cos(acum * 0.09))
	end
	-- valul pornește din mijlocul sălii și se duce spre margini
	local val = 0
	if unda then
		local t = acum - unda.Start - math.abs(e.X) * 0.012
		val = if t < 0 then 0 else math.max(0, 1 - t / DURATA_UNDEI)
	end
	local valSchimbat = val ~= e.Val
	e.Val = val
	for _, n in e.Neuroni do
		local r = PLUTIRE * e.H
		n.Pozitie = n.Acasa + Vector2.new(math.sin(acum * n.Viteza + n.Faza), math.cos(acum * n.Viteza * 0.8 + n.Faza * 2)) * r
		local loc = UDim2.fromOffset(n.Pozitie.X, n.Pozitie.Y)
		n.Miez.Position, n.Halou.Position = loc, loc
		local aprins = if n.Aprins then math.max(0, 1 - (acum - n.Aprins) / 0.5) else 0
		n.Halou.BackgroundTransparency = 0.82 - 0.35 * math.max(aprins, val)
		if valSchimbat then
			local culoare = if unda then n.Culoare:Lerp(unda.Culoare, val) else n.Culoare
			n.Miez.BackgroundColor3, n.Halou.BackgroundColor3 = culoare, culoare
		end
	end
	for _, l in e.Legaturi do
		local a, b = l.A.Pozitie, l.B.Pozitie
		local d = b - a
		l.Linie.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
		l.Linie.Size = UDim2.fromOffset(d.Magnitude, 3)
		l.Linie.Rotation = math.deg(math.atan2(d.Y, d.X))
		if valSchimbat then
			l.Linie.BackgroundColor3 = if unda then LINIE:Lerp(unda.Culoare, val) else LINIE
			l.Linie.BackgroundTransparency = 0.4 - 0.3 * val
		end
	end
	for _, s in e.Semnale do
		s.T += dt * s.Viteza * (1 + 2 * val)
		if s.T >= 1 then
			maiDeparte(e, s)
		end
		local t = if s.Invers then 1 - s.T else s.T
		local p = s.Legatura.A.Pozitie:Lerp(s.Legatura.B.Pozitie, t)
		s.Punct.Position = UDim2.fromOffset(p.X, p.Y)
	end
end

-- Un val de culoare prin toate ecranele
function EcraneVii.Unda(culoare)
	unda = { Culoare = culoare, Start = os.clock() }
end

function EcraneVii.Porneste()
	local folder = Workspace:WaitForChild("Arena"):WaitForChild("Ecrane", 15)
	if not folder then
		return
	end
	-- piesele pot ajunge la client după folder (streaming), deci le luăm și pe cele care vin
	-- mai târziu. Zarurile pornesc din nume: fiecare ecran are mereu aceeași rețea.
	local vazute = {}
	local function ia(piesa)
		if piesa:IsA("BasePart") and not vazute[piesa] then
			vazute[piesa] = true
			local samanta = 0
			for i = 1, #piesa.Name do
				samanta = samanta * 31 % 100003 + piesa.Name:byte(i)
			end
			construieste(piesa, Random.new(samanta))
		end
	end
	folder.ChildAdded:Connect(ia)
	for _, piesa in folder:GetChildren() do
		task.spawn(ia, piesa)
	end
	local strans = 0
	RunService.Heartbeat:Connect(function(dt)
		strans += dt
		if strans < 1 / CADRE then
			return
		end
		local acum = os.clock()
		for _, e in ecrane do
			misca(e, acum, math.min(strans, 0.1))
		end
		if unda and acum - unda.Start > DURATA_UNDEI + 1 then
			unda = nil
		end
		strans = 0
	end)
end

return EcraneVii
