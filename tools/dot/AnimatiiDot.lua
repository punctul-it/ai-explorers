-- Animațiile lui Dot, scrise ca date. Rulează scriptul ăsta în Studio (Command Bar
-- sau un plugin care execută Luau), cu Dot-ul cu rig la Workspace.StatiaNeuron.Miez.Dot.
-- Creează (sau înlocuiește) KeyframeSequence-urile din ReplicatedStorage.AnimatiiDot.
-- Ca să meargă în jocul publicat, fiecare trebuie urcată pe Roblox (clic dreapta pe ea >
-- Save to Roblox), iar id-ul primit se pune în atributul „AnimationId” al
-- KeyframeSequence-ului (vezi Harta/Dot.lua).
--
-- Cum se scrie o animație: o listă de chei { timp, poză }. Poza spune, pentru fiecare
-- articulație, rotația r = { x, y, z } în grade și deplasarea p = { x, y, z } în studs, pe
-- axele lui Dot: fața e spre -Z, sus e +Y, brațul _D e pe -X (în dreapta privitorului).
-- Rotația e în jurul articulației și se adună de-a lungul brațului.
-- Articulațiile: Corp (tot corpul, cu ecranul), Bila, Umar_D/S (umerii), apoi oasele
-- brațelor Brat1/2/3_D/S și Palma_D/S. Ce lipsește dintr-o cheie stă în poziția de repaus.
--
-- Deplasările p se înmulțesc la rulare cu scara lui Dot (e micșorat cu Model:ScaleTo, ~0,42).
--
-- Mâinile: Mana_D / Mana_S sunt piese separate, prinse cu Motor6D de umeri (Umar_D/S,
-- cu pivotul chiar în mână, ca să se miște mai mult prin rotație), iar brațul e
-- o plasă deformată de oase. Dacă animația ar mișca doar oasele, mâna ar rămâne jos, lângă
-- corp, cât brațul se ridică (ar „ieși din braț”). De aceea animația e „coaptă” cadru cu
-- cadru (CADRE_PE_SECUNDA): pentru fiecare cadru calculăm unde ajunge capătul brațului
-- (osul Palma) și punem mâna exact acolo, cu aceeași legătură palmă–mână ca în repaus.
-- Între chei, mișcarea e lină (cubic, ca o animație obișnuită).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CADRE_PE_SECUNDA = 30

local ANIMATII = {
	-- Plutirea: corpul urcă și coboară, brațele se leagănă puțin. Merge mereu, în buclă.
	Plutire = {
		Bucla = true,
		Prioritate = Enum.AnimationPriority.Idle,
		Chei = {
			{ 0, {
				Corp = { p = { 0, -0.25, 0 } },
			} },
			{ 1.8, {
				Corp = { p = { 0, 0.25, 0 } },
				Umar_D = { r = { 0, 0, -5 } },
				Umar_S = { r = { 0, 0, 5 } },
				Brat2_D = { r = { 0, 0, -6 } },
				Brat2_S = { r = { 0, 0, 6 } },
			} },
			{ 3.6, {
				Corp = { p = { 0, -0.25, 0 } },
			} },
		},
	},

	-- (Salutul cu mâna a fost scos: nu arăta bine. O animație nouă se adaugă aici, ca
	-- Plutire, și se coace la fel, cadru cu cadru.)
}

local dot = workspace.StatiaNeuron.Miez.Dot
local root = dot.RootPart
local SCARA = dot:GetScale()

-- Scheletul: pentru fiecare articulație, rotația de repaus (față de RootPart), părintele în
-- ierarhia de Pose-uri și ce e ea (Motor6D sau Bone)
local repaus, parinte, motoare, oase = {}, {}, {}, {}
for _, m in dot:GetDescendants() do
	if m:IsA("Motor6D") then
		repaus[m.Part1.Name] = root.CFrame:ToObjectSpace(m.Part0.CFrame * m.C0).Rotation
		parinte[m.Part1.Name] = m.Part0.Name
		motoare[m.Part1.Name] = m
	elseif m:IsA("Bone") and m.Name ~= "Radacina" then
		repaus[m.Name] = root.CFrame:ToObjectSpace(m.WorldCFrame * m.Transform:Inverse()).Rotation
		parinte[m.Name] = m.Parent.Name
		oase[m.Name] = m
	end
end

-- Din „rotește atâtea grade pe axele lui Dot” în CFrame-ul local al articulației
local function transform(nume, r, p)
	local W = repaus[nume]
	local R = CFrame.fromOrientation(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	return CFrame.new(W:VectorToObjectSpace(p)) * (W:Inverse() * R * W)
end

-- Unde ajunge fiecare piesă / os (față de RootPart), dat fiind Transform-ul fiecărei articulații
local function lume(transformuri)
	local cache = { RootPart = CFrame.identity }
	local function piesa(nume)
		if cache[nume] then
			return cache[nume]
		end
		local cf
		local m = motoare[nume]
		local o = oase[nume]
		if m then
			cf = piesa(m.Part0.Name) * m.C0 * (transformuri[nume] or CFrame.identity) * m.C1:Inverse()
		elseif o then
			cf = piesa(o.Parent.Name) * o.CFrame * (transformuri[nume] or CFrame.identity)
		end
		cache[nume] = cf
		return cf
	end
	return piesa
end

-- Legătura palmă–mână din repaus
local legaturaMana = {}
do
	local piesa = lume({})
	for _, latura in { "D", "S" } do
		local mana, palma = "Mana_" .. latura, "Palma_" .. latura
		if motoare[mana] and oase[palma] then
			legaturaMana[latura] = piesa(palma):Inverse() * piesa(mana)
		end
	end
end

-- Mișcarea lină dintre chei (cubic, în ambele capete)
local function lin(a)
	return if a < 0.5 then 4 * a * a * a else 1 - (-2 * a + 2) ^ 3 / 2
end

local ZERO = { 0, 0, 0 }

-- Valorile (r, p) ale unei articulații la momentul t
local function valoare(chei, nume, t)
	local i = 1
	while i < #chei and chei[i + 1][1] <= t do
		i += 1
	end
	local a, b = chei[i], chei[math.min(i + 1, #chei)]
	local va, vb = a[2][nume] or {}, b[2][nume] or {}
	local f = if b[1] > a[1] then lin(math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)) else 0
	local r, p = {}, {}
	for k = 1, 3 do
		r[k] = (va.r or ZERO)[k] + ((vb.r or ZERO)[k] - (va.r or ZERO)[k]) * f
		p[k] = (va.p or ZERO)[k] + ((vb.p or ZERO)[k] - (va.p or ZERO)[k]) * f
	end
	return r, Vector3.new(p[1], p[2], p[3])
end

local function construieste(nume, spec)
	local kfs = Instance.new("KeyframeSequence")
	kfs.Name = nume
	kfs.Loop = spec.Bucla or false
	kfs.Priority = spec.Prioritate or Enum.AnimationPriority.Action
	local folosite = {}
	for _, cheie in spec.Chei do
		for n in cheie[2] do
			folosite[n] = true
		end
	end
	-- corpul, ambele brațe și mâinile sunt mereu în animație: așa o animație le stăpânește
	-- de tot (nu se amestecă cu plutirea de dedesubt) și mâna rămâne exact pe braț
	folosite.Corp = true
	for latura in legaturaMana do
		for _, articulatie in { "Umar_", "Brat1_", "Brat2_", "Brat3_", "Palma_", "Mana_" } do
			folosite[articulatie .. latura] = true
		end
	end
	local durata = spec.Chei[#spec.Chei][1]
	local cadre = math.max(1, math.round(durata * CADRE_PE_SECUNDA))
	for c = 0, cadre do
		local t = durata * c / cadre
		local transformuri = {}
		for n in folosite do
			if not n:match("^Mana_") then
				local r, p = valoare(spec.Chei, n, t)
				transformuri[n] = transform(n, r, p)
			end
		end
		-- mâna, exact la capătul brațului din cadrul ăsta. Dot e micșorat (Model:ScaleTo), iar
		-- Roblox înmulțește deplasările din animație cu scara modelului, deci o împărțim aici.
		local piesa = lume(transformuri)
		for latura, legatura in legaturaMana do
			local m = motoare["Mana_" .. latura]
			local dorit = piesa("Palma_" .. latura) * legatura
			local t = (piesa(m.Part0.Name) * m.C0):Inverse() * dorit * m.C1
			transformuri["Mana_" .. latura] = CFrame.new(t.Position / SCARA) * t.Rotation
		end
		local kf = Instance.new("Keyframe")
		kf.Time = t
		local poze = {}
		local function poza(n)
			if poze[n] then
				return poze[n]
			end
			local p = Instance.new("Pose")
			p.Name = n
			p.EasingStyle = Enum.PoseEasingStyle.Linear
			p.EasingDirection = Enum.PoseEasingDirection.In
			if n == "RootPart" then
				p.Weight = 0
				p.Parent = kf
			else
				p.CFrame = transformuri[n] or CFrame.identity
				p.Weight = if folosite[n] then 1 else 0
				p.Parent = poza(parinte[n])
			end
			poze[n] = p
			return p
		end
		for n in folosite do
			poza(n)
		end
		kf.Parent = kfs
	end
	return kfs
end

local folder = ReplicatedStorage:FindFirstChild("AnimatiiDot") or Instance.new("Folder")
folder.Name = "AnimatiiDot"
folder.Parent = ReplicatedStorage
for nume, spec in ANIMATII do
	local vechi = folder:FindFirstChild(nume)
	local kfs = construieste(nume, spec)
	-- păstrează id-ul publicat, dacă există (dar animația s-a schimbat: trebuie urcată din nou)
	if vechi then
		kfs:SetAttribute("AnimationId", vechi:GetAttribute("AnimationId"))
		vechi:Destroy()
	end
	kfs.Parent = folder
end
print("Animațiile lui Dot sunt în ReplicatedStorage.AnimatiiDot")
