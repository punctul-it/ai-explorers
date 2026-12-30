-- Bannerele cu numele sălilor (PanouZona, deasupra fiecărui tunel, câte unul spre nucleu și
-- unul spre sală): din când în când trece un luciu peste ecran, iar strălucirea de jos, în
-- culoarea sălii, „respiră” încet. Doar pe client, ca restul decorului animat.
-- Construit în Studio: Modul_*.PanouZona.SurfaceGui.Fundal, cu
--   Luciu (banda deschisă la culoare, care pleacă din stânga ecranului),
--   Stralucire (gradientul de jos, în culoarea sălii; stă la transparența 0,4 și se aprinde),
--   Grup: Insigna (iconița sălii), Texte.Titlu, Texte.Rand.Concept
-- și Modul_*.PanouCarcasa (carcasa de metal și tubul de neon de dedesubt).
-- Ca să nu consume degeaba (mai ales pe telefon): nimic în lecții și nimic pentru bannerele
-- departe de cameră.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PanouriSali = {}

local PAUZA = 6 -- secunde între două treceri ale luciului pe același banner
local DURATA_LUCIU = 1.1
local DISTANTA = 80 -- peste atâția studs de cameră, bannerul stă cuminte

function PanouriSali.Porneste()
	local statia = Workspace:WaitForChild("StatiaNeuron", 30)
	if not statia then
		return
	end
	local jucator = Players.LocalPlayer
	local panouri = {}
	for _, d in statia:GetDescendants() do
		if d.Name == "PanouZona" and d:IsA("BasePart") then
			local fundal = d:FindFirstChild("SurfaceGui") and d.SurfaceGui:FindFirstChild("Fundal")
			if fundal and fundal:FindFirstChild("Luciu") then
				table.insert(panouri, { Piesa = d, Luciu = fundal.Luciu, Stralucire = fundal:FindFirstChild("Stralucire") })
			end
		end
	end

	-- fiecare banner pornește la alt moment, ca să nu lucească toate deodată
	for i, p in panouri do
		task.spawn(function()
			task.wait(i * 0.9)
			while true do
				local camera = Workspace.CurrentCamera
				local aproape = camera and (camera.CFrame.Position - p.Piesa.Position).Magnitude < DISTANTA
				if aproape and jucator:GetAttribute("InLectie") ~= true then
					p.Luciu.Position = UDim2.fromScale(0, 0)
					TweenService:Create(p.Luciu, TweenInfo.new(DURATA_LUCIU, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
						Position = UDim2.new(1, 160, 0, 0),
					}):Play()
					if p.Stralucire then
						-- strălucirea crește puțin cât trece luciul, apoi revine
						local t = TweenService:Create(p.Stralucire, TweenInfo.new(DURATA_LUCIU / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true), {
							BackgroundTransparency = 0,
						})
						t:Play()
					end
				end
				task.wait(PAUZA)
			end
		end)
	end
end

return PanouriSali
