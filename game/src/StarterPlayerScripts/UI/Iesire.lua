-- Ieșirea ferestrelor (Dex, Statistici, Feedback): în loc să dispară dintr-odată,
-- fereastra se micșorează puțin în 0,15 s și abia apoi se ascunde. Pereche cu „pop”-ul
-- de la deschidere, pe care fiecare fereastră îl face singură (UIScale „Intrare”).
-- Dacă fereastra e deschisă din nou cât încă iese, Deschis() anulează ascunderea.
-- Cât e deschisă cel puțin o fereastră, fundalul (lumea 3D) se estompează puțin, ca atenția
-- să stea pe fereastră: un BlurEffect pus pe camera jucătorului, deci doar la el.
-- Tot atunci se ascund joystick-ul și săritura de pe telefon: Roblox le desenează peste
-- interfața jocului, iar pe un ecran scund ele stau peste marginile ferestrei (verificat pe
-- Galaxy A06, 10 dec 2026), deci o atingere acolo mișca personajul în loc să apese butonul.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Workspace = game:GetService("Workspace")

local Iesire = {}

local generatie = {} -- [ScreenGui] = număr care crește la fiecare deschidere / închidere
local deschise = {} -- [ScreenGui] = true cât fereastra e deschisă
local urmarite = {} -- ferestrele la care ascultăm Enabled (o singură dată fiecare)

local ESTOMPARE = 10 -- cât de tare se estompează fundalul
local comenziAscunse = false -- noi am ascuns joystick-ul (le punem la loc doar pe acestea)

-- Estomparea fundalului urmează ferestrele deschise
local function actualizeazaFundalul()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local blur = camera:FindFirstChild("EstompareFereastra")
	if not blur then
		blur = Instance.new("BlurEffect")
		blur.Name = "EstompareFereastra"
		blur.Size = 0
		blur.Parent = camera
	end
	local oricare = next(deschise) ~= nil
	-- comenzile de pe telefon: ascunse cât e deschisă o fereastră. Le punem la loc doar dacă
	-- noi le-am ascuns (o lecție cu cameră fixă le ascunde și ea, vezi Comun.FixeazaCamera)
	if oricare and GuiService.TouchControlsEnabled then
		GuiService.TouchControlsEnabled = false
		comenziAscunse = true
	elseif not oricare and comenziAscunse then
		GuiService.TouchControlsEnabled = true
		comenziAscunse = false
	end
	TweenService:Create(blur, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = if oricare then ESTOMPARE else 0 }):Play()
end

-- De apelat la deschiderea ferestrei
function Iesire.Deschis(gui)
	generatie[gui] = (generatie[gui] or 0) + 1
	deschise[gui] = true
	if not urmarite[gui] then
		-- o fereastră ascunsă altfel decât prin Inchide (de ex. de o lecție) nu lasă fundalul estompat
		urmarite[gui] = true
		gui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if not gui.Enabled and deschise[gui] then
				deschise[gui] = nil
				actualizeazaFundalul()
			end
		end)
	end
	actualizeazaFundalul()
end

-- Închide fereastra cu animație. „intrare” = UIScale-ul panoului.
function Iesire.Inchide(gui, intrare)
	generatie[gui] = (generatie[gui] or 0) + 1
	local eu = generatie[gui]
	if deschise[gui] then
		deschise[gui] = nil
		actualizeazaFundalul()
	end
	if not gui.Enabled then
		return
	end
	local t = TweenService:Create(intrare, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Scale = intrare.Scale * 0.85 })
	t.Completed:Once(function()
		if generatie[gui] == eu then
			gui.Enabled = false
		end
	end)
	t:Play()
end

return Iesire
