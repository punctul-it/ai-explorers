-- Fiecare sală are lumina ei: când camera intră într-un modul al stației, culorile scenei
-- trec lin spre tenta sălii (Lighting.CorectieCuloare, Bloom și lumina ambientală), iar în
-- nucleu revin la cele de bază. Așa fiecare sală are o „stare”: Balance Park cald, galben;
-- Precision Track mov; Shield Base roșu, de alarmă; Scan Lab rece, albastru; Brain Gym
-- verde; Arena aurie. Sălile mai întunecate (Shield, Precision) primesc puțină lumină în plus.
-- Odată cu lumina se schimbă și ambianța sonoră a sălii (Sunete.Ambianta), iar perdeaua de
-- energie de la intrarea sălii (Modul_*.PerdeaEnergie, cu Beam-ul „Film”, făcută în Studio)
-- se aprinde scurt cât treci prin ea, cu un „whoosh” încet.
-- Doar pe client și ieftin pentru telefoane: fără lumini noi, doar efecte care există deja.
-- Construit în Studio: Lighting.CorectieCuloare (ColorCorrectionEffect), Lighting.Bloom și
-- Workspace.StatiaNeuron.Modul_* (atributele Centru și Usa).

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))

local LuminaSali = {}

local PERIOADA = 0.3 -- cât de des verificăm unde e camera, în secunde
local DURATA = 1.2 -- cât durează trecerea la lumina sălii

-- Tenta fiecărei săli (față de valorile de bază din Studio). Lumina = cât crește
-- luminozitatea; Ambient = lumina ambientală (în săli mai întunecate, puțin mai mare).
local SALI = {
	Modul_BalancePark = { Tenta = Color3.fromRGB(255, 244, 222), Lumina = 0.02, Saturatie = 0.24, Bloom = 0.6 },
	Modul_PrecisionTrack = { Tenta = Color3.fromRGB(242, 232, 255), Lumina = 0.06, Saturatie = 0.26, Bloom = 0.75,
		Ambient = Color3.fromRGB(80, 72, 105) },
	Modul_ShieldBase = { Tenta = Color3.fromRGB(255, 232, 232), Lumina = 0.06, Saturatie = 0.22, Bloom = 0.7,
		Ambient = Color3.fromRGB(92, 70, 80) },
	Modul_ScanLab = { Tenta = Color3.fromRGB(230, 244, 255), Lumina = 0.03, Saturatie = 0.2, Bloom = 0.55 },
	Modul_BrainGym = { Tenta = Color3.fromRGB(232, 255, 240), Lumina = 0.03, Saturatie = 0.24, Bloom = 0.55 },
	Modul_Arena = { Tenta = Color3.fromRGB(255, 246, 225), Lumina = 0.03, Saturatie = 0.28, Bloom = 0.7 },
}

function LuminaSali.Porneste()
	local corectie = Lighting:WaitForChild("CorectieCuloare")
	local bloom = Lighting:WaitForChild("Bloom")
	local statia = Workspace:WaitForChild("StatiaNeuron")
	-- valorile de bază, din Studio (nucleul și tunelurile)
	local baza = {
		Tenta = corectie.TintColor,
		Lumina = corectie.Brightness,
		Saturatie = corectie.Saturation,
		Bloom = bloom.Intensity,
		Ambient = Lighting.Ambient,
	}
	-- fiecare modul: centrul și raza (de la centru până la ușă, plus puțin)
	local module = {}
	for _, m in statia:GetChildren() do
		local centru, usa = m:GetAttribute("Centru"), m:GetAttribute("Usa")
		if centru and usa and SALI[m.Name] then
			local raza = (Vector3.new(centru.X, 0, centru.Z) - Vector3.new(usa.X, 0, usa.Z)).Magnitude + 6
			table.insert(module, { Nume = m.Name, Centru = centru, Raza = raza })
		end
	end

	local curenta = nil

	-- Perdeaua se aprinde și se stinge înapoi în ~0,6 s (Transparency e o secvență, deci pas cu pas)
	local function aprindePerdeaua(numeModul)
		local modul = statia:FindFirstChild(numeModul or "")
		local perdea = modul and modul:FindFirstChild("PerdeaEnergie")
		local film = perdea and perdea:FindFirstChild("Film")
		if not film then
			return
		end
		local original = film:GetAttribute("TransparentaVeche") or film.Transparency
		film:SetAttribute("TransparentaVeche", original)
		Sunete.Whoosh()
		task.spawn(function()
			for i = 0, 12 do
				local f = i / 12 -- 0 = aprins, 1 = înapoi la normal
				local puncte = {}
				for _, k in original.Keypoints do
					table.insert(puncte, NumberSequenceKeypoint.new(k.Time, 0.3 + (k.Value - 0.3) * f))
				end
				film.Transparency = NumberSequence.new(puncte)
				task.wait(0.05)
			end
			film.Transparency = original
		end)
	end
	local function treci(nume)
		-- intrarea într-o sală sau ieșirea din ea: perdeaua prin care ai trecut
		aprindePerdeaua(if nume ~= "Nucleu" then nume else curenta)
		curenta = nume
		Sunete.Ambianta(nume) -- și sunetul de fundal al sălii
		local s = SALI[nume]
		local info = TweenInfo.new(DURATA, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(corectie, info, {
			TintColor = if s then s.Tenta else baza.Tenta,
			Brightness = if s then baza.Lumina + s.Lumina else baza.Lumina,
			Saturation = if s then s.Saturatie else baza.Saturatie,
		}):Play()
		TweenService:Create(bloom, info, { Intensity = if s then s.Bloom else baza.Bloom }):Play()
		TweenService:Create(Lighting, info, { Ambient = if s and s.Ambient then s.Ambient else baza.Ambient }):Play()
	end

	task.spawn(function()
		while true do
			task.wait(PERIOADA)
			local p = Workspace.CurrentCamera.CFrame.Position
			local aici = "Nucleu"
			for _, m in module do
				local d = Vector3.new(p.X - m.Centru.X, 0, p.Z - m.Centru.Z).Magnitude
				if d <= m.Raza then
					aici = m.Nume
					break
				end
			end
			if aici ~= curenta then
				treci(aici)
			end
		end
	end)
end

return LuminaSali
