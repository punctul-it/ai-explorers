-- Puțină viață în stație, doar pe client (fiecare copil o vede la el, serverul nu face nimic):
--   - în tuneluri, lumina „curge” spre sală: dungile de neon ale fiecărui segment se aprind
--     pe rând, de la nucleu spre modul, ca să arate încotro te duce tunelul;
--   - în Precision Track, semaforul de pe poarta de start își schimbă culorile;
--   - în Shield Base, un scanner roșu trece în sus și în jos prin poarta zidului de filtre.
-- Se animă doar ce e aproape de cameră, ca să nu încarce telefoanele.
-- Construit în Studio: Workspace.StatiaNeuron.Modul_* (atributele Usa și Directie, Tunel cu
-- piesele *_Cyan), Modul_PrecisionTrack.Decor.PoartaStart (piesele *_LumRosu / _LumGalben /
-- _LumVerde) și Workspace.Statii.ZidulDeSpam.Scena.Zid.Poarta.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Atmosfera = {}

local RAZA = 140 -- ce e mai departe de cameră nu se animă
local PERIOADA_TUNEL = 2.2 -- secunde pentru o trecere a luminii prin tunel
local SEGMENT = 16 -- lungimea unui segment de tunel, în studs
local PERIOADA_SEMAFOR = 1.2 -- secunde cât stă aprinsă fiecare culoare
local PERIOADA_SCANNER = 3 -- secunde pentru o trecere a scannerului

local function mai(c, f)
	return Color3.new(math.min(1, c.R * f), math.min(1, c.G * f), math.min(1, c.B * f))
end

-- Tunelurile: piesele de neon, împărțite pe segmente (0 = lângă nucleu)
local tuneluri = {} -- { Centru, Piese = { { Parte, Baza, Segment } } }
local function pregatesteTuneluri(statie)
	for _, m in statie:GetChildren() do
		local usa, d = m:GetAttribute("Usa"), m:GetAttribute("Directie")
		local tunel = m:FindFirstChild("Tunel")
		if usa and d and tunel then
			local t = { Centru = usa - d * 24, Piese = {} }
			for _, p in tunel:GetDescendants() do
				if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
					local departe = (p.Position - usa):Dot(-d) -- cât de departe e de ușa modulului
					local segment = math.clamp(2 - math.floor(departe / SEGMENT), 0, 2)
					table.insert(t.Piese, { Parte = p, Baza = p.Color, Segment = segment })
				end
			end
			if #t.Piese > 0 then
				table.insert(tuneluri, t)
			end
		end
	end
end

-- Semaforul de pe poarta de start
local semafor = nil -- { { Parte, Baza } x3 } în ordinea roșu, galben, verde
local function pregatesteSemafor(statie)
	local m = statie:FindFirstChild("Modul_PrecisionTrack")
	local poarta = m and m:FindFirstChild("Decor") and m.Decor:FindFirstChild("PoartaStart", true)
	if not poarta then
		return
	end
	semafor = {}
	for _, culoare in { "LumRosu", "LumGalben", "LumVerde" } do
		local p = poarta:FindFirstChild("PoartaStart_" .. culoare, true)
		if p then
			table.insert(semafor, { Parte = p, Baza = p.Color })
		end
	end
end

-- Scannerul de pe zidul din Shield Base: o bandă subțire de lumină roșie
local scanner = nil -- { Parte, Jos, Sus }
local function pregatesteScanner()
	local statii = Workspace:FindFirstChild("Statii")
	local zid = statii and statii:FindFirstChild("ZidulDeSpam") and statii.ZidulDeSpam:FindFirstChild("Scena")
	local poarta = zid and zid:FindFirstChild("Zid") and zid.Zid:FindFirstChild("Poarta")
	if not poarta then
		return
	end
	-- scannerul trece doar prin deschiderea porții (pe unde intră mesajele), nu peste zid
	local p = Instance.new("Part")
	p.Name = "ScannerZid"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 80, 95)
	p.Transparency = 0.35
	local marime = poarta.Size
	p.Size = Vector3.new(marime.X + 0.3, 0.1, marime.Z)
	p.Parent = Workspace.CurrentCamera
	local jos = poarta.Position.Y - marime.Y / 2 + 0.2
	scanner = { Parte = p, Baza = poarta.Position, Jos = jos, Sus = jos + marime.Y - 0.4, Rotatie = poarta.CFrame.Rotation }
end

function Atmosfera.Porneste()
	local statie = Workspace:WaitForChild("StatiaNeuron", 30)
	if not statie then
		return
	end
	task.wait(1) -- lasă stația să se încarce
	pregatesteTuneluri(statie)
	pregatesteSemafor(statie)
	pregatesteScanner()

	RunService.Heartbeat:Connect(function()
		local camera = Workspace.CurrentCamera.CFrame.Position
		local timp = os.clock()

		-- lumina din tuneluri: un val care trece de la nucleu spre modul
		local faza = (timp / PERIOADA_TUNEL) % 1 * 4 - 0.5 -- de la -0.5 la 3.5, în segmente
		for _, t in tuneluri do
			if (t.Centru - camera).Magnitude < RAZA then
				for _, piesa in t.Piese do
					local aprindere = math.exp(-((faza - piesa.Segment) ^ 2) * 2)
					piesa.Parte.Color = piesa.Baza:Lerp(mai(piesa.Baza, 1.9), aprindere)
				end
			end
		end

		-- semaforul: roșu, galben, verde, pe rând
		if semafor and #semafor > 0 and (semafor[1].Parte.Position - camera).Magnitude < RAZA then
			local activ = math.floor(timp / PERIOADA_SEMAFOR) % #semafor + 1
			for i, s in semafor do
				s.Parte.Color = if i == activ then s.Baza else mai(s.Baza, 0.18)
			end
		end

		-- scannerul: urcă și coboară lin peste zid
		if scanner and (scanner.Baza - camera).Magnitude < RAZA then
			local f = (1 - math.cos(timp / PERIOADA_SCANNER * math.pi * 2)) / 2
			local y = scanner.Jos + (scanner.Sus - scanner.Jos) * f
			scanner.Parte.CFrame = CFrame.new(scanner.Baza.X, y, scanner.Baza.Z) * scanner.Rotatie
		end
	end)
end

return Atmosfera
