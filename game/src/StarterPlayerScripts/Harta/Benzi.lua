-- Săgețile luminoase de pe benzile rulante din tunelurile Stației Neuron: arată încotro
-- te duce fiecare bandă. Pe banda spre modul, săgețile au culoarea zonei; pe cea spre
-- nucleu sunt albe. Săgețile curg în sensul benzii, mai încet decât ea (VITEZA_SAGETI).
-- Benzile sunt construite în Studio (tools/statia): fiecare bandă are un „Covor”, o
-- piesă ancorată cu AssemblyLinearVelocity (asta mișcă personajele de pe ea). Modulul
-- din care face parte (Workspace.StatiaNeuron.Modul_*) are atributele Directie (spre
-- modul) și Culoare (culoarea zonei).
-- Săgețile sunt doar pe client și se mișcă doar pe benzile din apropierea camerei,
-- ca să nu încarce telefoanele.
-- O bandă din tunel e făcută din mai multe bucăți de „Covor” una după alta; le unim într-o
-- singură pistă, ca săgețile să curgă continuu (pe bucăți separate săreau la fiecare
-- îmbinare). La capetele pistei săgețile apar și dispar treptat.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SPATIU = 4 -- distanța dintre săgeți, în studs
local LUNGIME_BRAT = 1.9
local MARGINE = LUNGIME_BRAT * 0.75 -- cât iese săgeata în spate față de vârf
local RAZA = 150 -- benzile mai departe de cameră nu se animă
-- Săgețile curg mai încet decât banda (la viteza ei reală pâlpâiau prea repede); arată
-- doar direcția, nu viteza
local VITEZA_SAGETI = 0.3
local ESTOMPARE = 3 -- pe câți studs de la capătul pistei apar / dispar săgețile
local ALB = Color3.fromRGB(235, 245, 255)

local Benzi = {}

local benzi = {} -- { Start, Dir, Lateral, Lungime, Viteza, Brate = { Part } }
local folder = Instance.new("Folder")
folder.Name = "SagetiBenzi"
folder.Parent = Workspace

-- Jumătatea mărimii unei piese pe o direcție din lume (ține cont de rotația ei)
local function jumatate(piesa, directie)
	local cf, s = piesa.CFrame, piesa.Size / 2
	return math.abs(cf.XVector:Dot(directie)) * s.X
		+ math.abs(cf.YVector:Dot(directie)) * s.Y
		+ math.abs(cf.ZVector:Dot(directie)) * s.Z
end

local function brat(culoare)
	local p = Instance.new("Part")
	p.Name = "Brat"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = culoare
	p.Size = Vector3.new(0.35, 0.06, LUNGIME_BRAT)
	p.Parent = folder
	return p
end

local function modulul(piesa)
	local m = piesa:FindFirstAncestorWhichIsA("Model")
	while m and not m.Name:match("^Modul_") do
		m = m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model")
	end
	return m
end

-- Pune săgețile pe o pistă: una sau mai multe bucăți de covor una după alta, în același sens
local function adaugaPista(covoare)
	local primul = covoare[1]
	local viteza = primul.AssemblyLinearVelocity
	local dir = viteza.Unit
	local modul = modulul(primul)
	local spreModul = modul and modul:GetAttribute("Directie") and dir:Dot(modul:GetAttribute("Directie")) > 0
	local culoare = if spreModul then modul:GetAttribute("Culoare") or ALB else ALB
	-- de unde până unde merge pista, de-a lungul benzii
	local minim, maxim = math.huge, -math.huge
	for _, c in covoare do
		local mijloc = c.Position:Dot(dir)
		local j = jumatate(c, dir)
		minim, maxim = math.min(minim, mijloc - j), math.max(maxim, mijloc + j)
	end
	local lungime = maxim - minim
	local sus = primul.Position.Y + jumatate(primul, Vector3.yAxis) + 0.04
	-- punctul de start: pe linia primului covor, la începutul pistei
	local pe = primul.Position - dir * (primul.Position:Dot(dir) - minim)
	local banda = {
		Start = Vector3.new(pe.X, sus, pe.Z),
		Dir = dir,
		Lateral = dir:Cross(Vector3.yAxis),
		Lungime = lungime,
		Viteza = viteza.Magnitude,
		Brate = {},
	}
	for _ = 1, math.floor(lungime / SPATIU) * 2 do
		table.insert(banda.Brate, brat(culoare))
	end
	table.insert(benzi, banda)
end

-- Grupează covoarele pe piste: același sens și aceeași linie (lateral), lipite cap la cap
local function adaugaToate(covoare)
	local piste = {}
	for _, c in covoare do
		local v = c.AssemblyLinearVelocity
		if v.Magnitude >= 0.1 then
			local dir = v.Unit
			local lateral = dir:Cross(Vector3.yAxis)
			local cheie = ("%d,%d,%d,%d"):format(math.round(dir.X * 10), math.round(dir.Z * 10),
				math.round(c.Position:Dot(lateral) * 2), math.round(c.Position.Y))
			piste[cheie] = piste[cheie] or {}
			table.insert(piste[cheie], c)
		end
	end
	for _, grup in piste do
		-- bucățile lipite cap la cap formează o pistă; dacă există un gol, pista se rupe
		local dir = grup[1].AssemblyLinearVelocity.Unit
		table.sort(grup, function(a, b) return a.Position:Dot(dir) < b.Position:Dot(dir) end)
		local curenta = { grup[1] }
		for i = 2, #grup do
			local a, b = grup[i - 1], grup[i]
			local gol = (b.Position:Dot(dir) - jumatate(b, dir)) - (a.Position:Dot(dir) + jumatate(a, dir))
			if gol > 1 then
				adaugaPista(curenta)
				curenta = {}
			end
			table.insert(curenta, b)
		end
		adaugaPista(curenta)
	end
end

-- Unde stau cele două brațe ale săgeții cu vârful în „varf”
local function sageata(banda, varf, cframe)
	for semn = -1, 1, 2 do
		local spate = (-banda.Dir + banda.Lateral * semn).Unit
		local mijloc = varf + spate * (LUNGIME_BRAT / 2)
		table.insert(cframe, CFrame.lookAt(mijloc, mijloc + spate))
	end
end

function Benzi.Porneste()
	local statie = Workspace:WaitForChild("StatiaNeuron", 30)
	if not statie then
		return
	end
	local covoare = {}
	for _, d in statie:GetDescendants() do
		if d.Name == "Covor" and d:IsA("BasePart") then
			table.insert(covoare, d)
		end
	end
	adaugaToate(covoare)
	statie.DescendantAdded:Connect(function(d)
		if d.Name == "Covor" and d:IsA("BasePart") then
			task.defer(adaugaToate, { d })
		end
	end)

	RunService.Heartbeat:Connect(function()
		local camera = Workspace.CurrentCamera.CFrame.Position
		local timp = os.clock()
		local piese, pozitii = {}, {}
		for _, banda in benzi do
			if (banda.Start - camera).Magnitude < RAZA + banda.Lungime then
				local deplasare = (timp * banda.Viteza * VITEZA_SAGETI) % SPATIU
				local n = #banda.Brate / 2
				-- brațele pleacă înapoi din vârf cam cât MARGINE; vârful stă între MARGINE și
				-- capătul benzii, ca săgeata să nu iasă de pe bandă
				local util = banda.Lungime - MARGINE
				for k = 0, n - 1 do
					local d = MARGINE + (deplasare + k * SPATIU) * util / banda.Lungime
					sageata(banda, banda.Start + banda.Dir * d, pozitii)
					-- la capetele pistei săgeata apare și dispare treptat
					local margine = math.min(d - MARGINE, banda.Lungime - d)
					local transparenta = 1 - math.clamp(margine / ESTOMPARE, 0, 1)
					for b = 1, 2 do
						local p = banda.Brate[k * 2 + b]
						if math.abs(p.Transparency - transparenta) > 0.02 then
							p.Transparency = transparenta
						end
						table.insert(piese, p)
					end
				end
			end
		end
		if #piese > 0 then
			Workspace:BulkMoveTo(piese, pozitii, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Benzi
