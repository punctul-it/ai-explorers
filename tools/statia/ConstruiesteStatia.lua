-- Construiește harta „Stația Neuron” în Workspace.StatiaNeuron din kitul modular
-- (ServerStorage.KitStatie, importat din art/harta/StatiaKit.fbx).
-- Se rulează în Studio, în modul Edit (Command Bar sau un plugin); refacerea șterge
-- și reconstruiește tot, în afară de Spatiu (planeta, luna) și Miez (nucleul de energie).
--
-- Stația: un nucleu (sală de 112 x 80, cu 6 uși), din fiecare ușă un tunel de sticlă
-- cu benzi rulante, iar la capăt câte un modul (o cameră pentru o zonă). Stațiile de
-- lecții (Workspace.Statii) se mută în module doar prin translație: unele mecanici
-- (de ex. Cursa pe comenzi) se bazează pe direcțiile lumii, deci nu se rotesc.
-- Pentru aceeași regulă, modulele sunt camere drepte, pe axe.
--
-- Convenția pieselor din kit: pivotul e colțul piesei; XVector = lungimea piesei,
-- YVector = sus, -ZVector = spre interior (fața peretelui, direcția tunelului).
-- Grila e de 16 studs.

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local KIT = ServerStorage:WaitForChild("KitStatie")
local G = 16
local SUS = Vector3.yAxis
local C = Vector3.new(0, 300, 400) -- centrul nucleului, la nivelul podelei
local PODEA_VECHE = 1 -- înălțimea podelei hărții vechi (fața de sus a plăcii)
local VITEZA_BANDA = 26 -- studs pe secundă (mersul normal e 16)

local CULORI = {
	Date = Color3.fromRGB(80, 220, 255), -- Scan Lab
	Antrenare = Color3.fromRGB(110, 200, 90), -- Brain Gym
	Bias = Color3.fromRGB(245, 205, 60), -- Balance Park
	Prompt = Color3.fromRGB(192, 124, 255), -- Precision Track
	Siguranta = Color3.fromRGB(255, 90, 110), -- Shield Base
	Arena = Color3.fromRGB(255, 154, 60),
}

-- Modulele: poziția ușii nucleului, direcția tunelului, mărimea (în plăci) și stația
local MODULE = {
	{ Nume = "Scan Lab", Zona = "Date", Statie = "SaculDeExemple", Usa = Vector3.new(-32, 0, -40), Dir = Vector3.new(0, 0, -1), Placi = 4 },
	{ Nume = "Brain Gym", Zona = "Antrenare", Statie = "GasesteMa", Usa = Vector3.new(32, 0, -40), Dir = Vector3.new(0, 0, -1), Placi = 4 },
	{ Nume = "Precision Track", Zona = "Prompt", Statie = "CursaPeComenzi", Usa = Vector3.new(56, 0, 0), Dir = Vector3.new(1, 0, 0), Placi = 4 },
	{ Nume = "Shield Base", Zona = "Siguranta", Statie = "ZidulDeSpam", Usa = Vector3.new(-56, 0, 0), Dir = Vector3.new(-1, 0, 0), Placi = 4 },
	{ Nume = "Balance Park", Zona = "Bias", Statie = "TurnulDezechilibrat", Usa = Vector3.new(-32, 0, 40), Dir = Vector3.new(0, 0, 1), Placi = 5 },
	{ Nume = "Arena", Zona = "Arena", Usa = Vector3.new(32, 0, 40), Dir = Vector3.new(0, 0, 1), Placi = 4, Incuiat = true },
}
local LUNGIME_TUNEL = 3 -- bucăți de 16

local statie = Workspace:FindFirstChild("StatiaNeuron") or Instance.new("Model")
statie.Name = "StatiaNeuron"
statie.Parent = Workspace
for _, c in statie:GetChildren() do
	if c.Name ~= "Spatiu" and c.Name ~= "Miez" then
		c:Destroy()
	end
end

local function folder(nume, parinte)
	local f = Instance.new("Model")
	f.Name = nume
	f.Parent = parinte or statie
	return f
end

-- Pune o piesă din kit: colțul la „pozitie”, lungimea pe „dirX” (orizontal).
-- Interiorul piesei (fața peretelui, direcția tunelului) iese spre SUS x dirX.
local function pune(nume, pozitie, dirX, parinte)
	local p = KIT[nume]:Clone()
	p:PivotTo(CFrame.fromMatrix(pozitie, dirX, SUS))
	p.Parent = parinte
	return p
end

-- Un perete de 16 pe segmentul a -> b, cu fața spre „interior” (vector orizontal)
local function perete(nume, a, b, interior, parinte)
	local dir = (b - a).Unit
	if SUS:Cross(dir):Dot(interior) < 0 then
		a, b = b, a
		dir = -dir
	end
	return pune(nume, a, dir, parinte)
end

-- O cameră dreptunghiulară: x0..x1, z0..z1 (relativ la lume), cu podea, colțuri și
-- pereți. „usi” = { [indexul peretelui] = true } pe fiecare latură (N, S, E, V).
local function camera(nume, x0, z0, latX, latZ, usi, parinte)
	local cam = folder(nume, parinte)
	local y = C.Y
	for i = 0, latX - 1 do
		for j = 0, latZ - 1 do
			-- podeaua: colțul în (x, z+16), lungimea pe +X, „interiorul” spre -Z
			pune("Podea", Vector3.new(x0 + i * G, y, z0 + (j + 1) * G), Vector3.xAxis, cam)
		end
	end
	local x1, z1 = x0 + latX * G, z0 + latZ * G
	local centru = Vector3.new((x0 + x1) / 2, y, (z0 + z1) / 2)
	local function latura(cheie, puncte)
		for k, seg in puncte do
			local a, b = seg[1], seg[2]
			local mijloc = (a + b) / 2
			local interior = (centru - mijloc) * Vector3.new(1, 0, 1)
			interior = if math.abs(interior.X) > math.abs(interior.Z)
				then Vector3.new(math.sign(interior.X), 0, 0)
				else Vector3.new(0, 0, math.sign(interior.Z))
			local tip = if usi[cheie] and usi[cheie][k] then "PereteTunel" elseif k % 2 == 0 then "Perete" else "PereteGeam"
			perete(tip, a, b, interior, cam)
		end
	end
	local function segmente(a, pas, n)
		local s = {}
		for k = 1, n do
			table.insert(s, { a + pas * (k - 1), a + pas * k })
		end
		return s
	end
	latura("N", segmente(Vector3.new(x0, y, z0), Vector3.new(G, 0, 0), latX))
	latura("S", segmente(Vector3.new(x0, y, z1), Vector3.new(G, 0, 0), latX))
	latura("V", segmente(Vector3.new(x0, y, z0), Vector3.new(0, 0, G), latZ))
	latura("E", segmente(Vector3.new(x1, y, z0), Vector3.new(0, 0, G), latZ))
	for _, colt in { { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } } do
		pune("Colt", Vector3.new(colt[1], y, colt[2]), Vector3.xAxis, cam)
	end
	return cam, centru
end

-- Lumină caldă-rece în tavanul unei camere deschise (stâlpi cu PointLight)
local function lumina(pozitie, culoare, raza, parinte)
	local p = Instance.new("Part")
	p.Name = "Lumina"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = pozitie
	local l = Instance.new("PointLight")
	l.Color = culoare
	l.Range = math.min(raza, 36)
	l.Brightness = 0.5
	l.Shadows = false
	l.Parent = p
	p.Parent = parinte
end

-- Colorează lumina de stare (Accent) a pereților cu ușă dintr-un model
local function coloreazaAccent(model, culoare)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name:match("_Accent$") then
			d.Color = culoare
		end
	end
end

-- Un panou cu numele zonei, deasupra unei uși, cu fața spre „fata”
local function panou(text, culoare, pozitie, fata, parinte)
	local p = Instance.new("Part")
	p.Name = "PanouZona"
	p.Anchored, p.CanCollide = true, false
	p.Size = Vector3.new(12, 2.6, 0.3)
	p.Color = Color3.fromRGB(18, 24, 38)
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = CFrame.lookAt(pozitie, pozitie + fata)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text:upper()
	t.TextColor3 = culoare
	t.TextScaled = true
	t.FontFace = Font.new("rbxasset://fonts/families/Michroma.json")
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.18, 0), UDim.new(0.18, 0)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	pad.Parent = t
	t.Parent = sg
	sg.Parent = p
	p.Parent = parinte
end

-- 1. Nucleul: 7 x 5 plăci, cu ușile modulelor
local usiNucleu = { N = {}, S = {}, E = {}, V = {} }
for _, m in MODULE do
	local u = m.Usa
	if m.Dir.Z < 0 then usiNucleu.N[(u.X + 56) / G + 0.5] = true end
	if m.Dir.Z > 0 then usiNucleu.S[(u.X + 56) / G + 0.5] = true end
	if m.Dir.X > 0 then usiNucleu.E[(u.Z + 40) / G + 0.5] = true end
	if m.Dir.X < 0 then usiNucleu.V[(u.Z + 40) / G + 0.5] = true end
end
local nucleu = camera("Nucleu", C.X - 56, C.Z - 40, 7, 5, usiNucleu)
for _, x in { -32, 32 } do
	for _, z in { -16, 16 } do
		lumina(C + Vector3.new(x, 14, z), Color3.fromRGB(200, 235, 255), 45, nucleu)
	end
end

-- 2. Tunelurile și modulele
for _, m in MODULE do
	local culoare = CULORI[m.Zona]
	local grup = folder("Modul_" .. m.Nume:gsub(" ", ""))
	local usa = C + m.Usa
	local d = m.Dir
	local lateral = d:Cross(SUS) -- „X”-ul tunelului
	local tunel = folder("Tunel", grup)
	for k = 0, LUNGIME_TUNEL - 1 do
		local start = usa + d * (k * G)
		pune("Tunel", start - lateral * 8, lateral, tunel)
		-- banda spre modul (pe o parte) și banda spre nucleu (pe cealaltă)
		local dus = pune("Banda", start - lateral * 5.8, lateral, tunel)
		local intors = pune("Banda", start + d * G + lateral * 5.8, -lateral, tunel)
		dus.Banda_Bleumarin.AssemblyLinearVelocity = d * VITEZA_BANDA
		intors.Banda_Bleumarin.AssemblyLinearVelocity = -d * VITEZA_BANDA
		for _, b in { dus, intors } do
			b.Banda_Bleumarin.Name = "Covor"
		end
	end
	lumina(usa + d * (LUNGIME_TUNEL * G / 2) + SUS * 9, culoare, 30, tunel)

	-- modulul: ușa pe latura dinspre nucleu, aliniată cu tunelul
	local capat = usa + d * (LUNGIME_TUNEL * G)
	local n = m.Placi
	local indexUsa = if n % 2 == 1 then (n + 1) / 2 else n / 2 -- a câta placă are ușa (de la 1)
	local x0, z0, laturaUsa
	if d.Z ~= 0 then
		x0 = capat.X - (indexUsa - 0.5) * G
		z0 = if d.Z < 0 then capat.Z - n * G else capat.Z
		laturaUsa = if d.Z < 0 then "S" else "N"
	else
		z0 = capat.Z - (indexUsa - 0.5) * G
		x0 = if d.X > 0 then capat.X else capat.X - n * G
		laturaUsa = if d.X > 0 then "V" else "E"
	end
	local usiModul = { N = {}, S = {}, E = {}, V = {} }
	usiModul[laturaUsa][indexUsa] = true
	local cam, centru = camera("Camera", x0, z0, n, n, usiModul, grup)
	coloreazaAccent(cam, culoare)
	coloreazaAccent(nucleu, Color3.fromRGB(80, 220, 255))
	lumina(centru + SUS * 14, Color3.fromRGB(215, 235, 255), 60, cam)

	-- panouri cu numele zonei: în nucleu, deasupra ușii, și la intrarea în modul
	panou(m.Nume, culoare, usa - d * 2 + SUS * 11.2, -d, grup)
	panou(m.Nume, culoare, capat + d * 2 + SUS * 11.2, d, grup)

	-- sasul e deschis pentru zonele gata; la Arena, un câmp de forță roșu cu „În curând”
	if m.Incuiat then
		coloreazaAccent(cam, Color3.fromRGB(255, 70, 70))
		local camp = Instance.new("Part")
		camp.Name = "CampIncuiat"
		camp.Anchored = true
		camp.Size = Vector3.new(13.4, 10.6, 0.4)
		camp.CFrame = CFrame.lookAt(capat + d * 0.5 + SUS * 5.3, capat + d * 2 + SUS * 5.3)
		camp.Material = Enum.Material.ForceField
		camp.Color = Color3.fromRGB(255, 70, 70)
		camp.Parent = grup
		for _, fata in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local sg = Instance.new("SurfaceGui")
			sg.Face = fata
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 30
			sg.LightInfluence = 0
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, 0, 0.3, 0)
			t.Position = UDim2.fromScale(0, 0.35)
			t.BackgroundTransparency = 1
			t.Text = "ÎN CURÂND"
			t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(255, 120, 120)
			t.FontFace = Font.new("rbxasset://fonts/families/Michroma.json")
			t.Parent = sg
			sg.Parent = camp
		end
	end

	grup:SetAttribute("Zona", m.Zona)
	grup:SetAttribute("Centru", centru)
	grup:SetAttribute("Usa", capat)
	grup:SetAttribute("Directie", d)
end

return statie
