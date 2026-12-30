-- Ecranul de perete din Scan Lab arată cum recunoaște un AI un obiect: mărul încadrat de
-- chenarul de detecție, eticheta „MĂR 98%” și, în dreapta, exemplele din care a învățat.
-- Aici doar îl animăm: linia de scanare urcă și coboară încet peste măr, iar eticheta
-- pulsează puțin. Animația e doar pe client (fiecare copil o vede la el).
-- Construit în Studio: Workspace.StatiaNeuron.Modul_ScanLab.Decor.EcranUI (SurfaceGui), cu
--   Ecran.Scanare.LiniaScan și Ecran.Scanare.Eticheta

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local EcranScan = {}

local SUS, JOS = 0.24, 0.94 -- între ce înălțimi (din zona de scanare) se plimbă linia
local DURATA = 2.4 -- secunde pentru o trecere

function EcranScan.Porneste()
	local decor = Workspace:WaitForChild("StatiaNeuron"):WaitForChild("Modul_ScanLab"):WaitForChild("Decor")
	local scanare = decor:WaitForChild("EcranUI"):WaitForChild("SurfaceGui"):WaitForChild("Ecran"):WaitForChild("Scanare")
	local linie = scanare:WaitForChild("LiniaScan")
	linie.Position = UDim2.new(linie.Position.X.Scale, 0, SUS, 0)
	TweenService:Create(linie, TweenInfo.new(DURATA, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.new(linie.Position.X.Scale, 0, JOS, 0) }):Play()

	local eticheta = scanare:WaitForChild("Eticheta")
	TweenService:Create(eticheta, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundTransparency = 0.25 }):Play()
end

return EcranScan
