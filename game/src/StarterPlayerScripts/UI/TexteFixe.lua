-- Textele rămân în cutiile lor, orice mărime de text are copilul setată în Roblox.
--
-- În Settings → Text size, Roblox poate mări toate textele (Large, Larger, Largest), dar
-- numai textele: butoanele și panourile rămân cum sunt. La lansare (12 dec 2026), pe telefonul
-- lui Vlad, „ROBOTUL MEU” ieșea din buton, „Programul tău” devenea „Progr”, iar panoul de sus
-- acoperea jumătate de ecran. În Studio setarea e mereu pe normal, deci nu se vedea nimic.
--
-- Textele cu TextScaled nu sunt atinse de setare. Celorlalte le punem un UITextSizeConstraint
-- („PlafonText”) cu mărimea din Studio, pe care Roblox o respectă și cu textul mărit.
-- Cu setarea pe normal, modulul nu schimbă nimic.
-- Limita e în pixeli reali pe ecran, după UIScale, deci se recalculează când se schimbă scara.
--
-- Pentru probe în Studio: atributul „TestTextMare” = true pe Workspace (înainte de Play)
-- umflă textele cum face Roblox pe „Largest”, ca să se vadă că plafonul le ține.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Scalare = require(script.Parent:WaitForChild("Scalare"))

local VERIFICARE = 0.5 -- secunde între recalculări (scara se schimbă rar)
local ADAOS_TEST = 13 -- cu cât mărește Roblox un text pe „Largest” (măsurat din pozele lui Vlad)
-- UIScale-uri care țin de așezare; restul sunt animații („Pop”, „Apasare”...) și se ignoră
local SCARI_FIXE = { Scalare = true, Compensare = true, Scara = true }

local TexteFixe = {}

local urmarite = {} -- [text] = { Marime din design, Plafon }
local pornit = false

local function test()
	return RunService:IsStudio() and Workspace:GetAttribute("TestTextMare") == true
end

-- De câte ori e mărit pe ecran textul față de mărimea din Studio
local function scaraPeEcran(text)
	local scara = 1
	local parinte = text
	while parinte and not parinte:IsA("LayerCollector") do
		for _, copil in parinte:GetChildren() do
			if copil:IsA("UIScale") then
				if SCARI_FIXE[copil.Name] then
					scara *= copil.Scale
				elseif copil.Name == "Intrare" then
					-- la finalul animației de intrare a ferestrei
					scara *= copil:GetAttribute("Final") or Scalare.Factor()
				end
			end
		end
		parinte = parinte.Parent
	end
	return scara
end

local function aplica(text, date)
	if text.TextScaled then
		date.Plafon.Parent = nil -- TextScaled nu e mărit de Roblox; are limita lui din Studio
		return
	end
	local limita = math.max(1, math.floor(date.Marime * scaraPeEcran(text) + 0.01))
	if date.Plafon.MaxTextSize ~= limita then
		date.Plafon.MaxTextSize = limita
	end
	if date.Plafon.Parent ~= text then
		date.Plafon.Parent = text
	end
end

local function urmareste(text)
	if not (text:IsA("TextLabel") or text:IsA("TextButton") or text:IsA("TextBox")) or urmarite[text] then
		return
	end
	-- copiile șabloanelor vin cu plafonul originalului: îl refolosim
	local plafon = text:FindFirstChild("PlafonText")
	if not plafon then
		if text:FindFirstChildOfClass("UITextSizeConstraint") then
			return -- are deja limita lui, pusă în Studio
		end
		plafon = Instance.new("UITextSizeConstraint")
		plafon.Name = "PlafonText"
	end
	local date = { Marime = text:GetAttribute("MarimeDesign") or text.TextSize, Plafon = plafon }
	urmarite[text] = date
	text:SetAttribute("MarimeDesign", date.Marime)
	if test() then
		text.TextSize = date.Marime + ADAOS_TEST
	end
	-- unele module schimbă mărimea din cod (de ex. filtrele cu text lung): asta e noua mărime
	text:GetPropertyChangedSignal("TextSize"):Connect(function()
		if test() and text.TextSize == date.Marime + ADAOS_TEST then
			return
		end
		date.Marime = text.TextSize
		text:SetAttribute("MarimeDesign", date.Marime)
		if test() then
			text.TextSize = date.Marime + ADAOS_TEST
		end
		aplica(text, date)
	end)
	text.Destroying:Once(function()
		urmarite[text] = nil
	end)
	aplica(text, date)
end

local function porneste()
	if pornit then
		return
	end
	pornit = true
	for _, loc in { Players.LocalPlayer:WaitForChild("PlayerGui"), Workspace } do
		loc.DescendantAdded:Connect(urmareste)
		for _, d in loc:GetDescendants() do
			urmareste(d)
		end
	end
	task.spawn(function()
		while true do
			task.wait(VERIFICARE)
			for text, date in urmarite do
				if text.Parent then
					aplica(text, date)
				end
			end
		end
	end)
end

local function verifica()
	if test() or GuiService.PreferredTextSize ~= Enum.PreferredTextSize.Medium then
		porneste()
	end
end

function TexteFixe.Porneste()
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(verifica)
	verifica()
end

return TexteFixe
