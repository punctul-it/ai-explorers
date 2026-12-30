-- Ecranul de încărcare: primul lucru pe care îl vede copilul, înainte să apară stația.
-- Fără el, dacă profilul se încarcă greu, copilul s-ar plimba prin stație fără robot și
-- fără intro, fără să știe de ce. Ecranul stă până când robotul copilului e construit
-- (Workspace.Roboti.Robot_<UserId>, pus de server după ce încarcă profilul), dar cel mult
-- TIMP_MAXIM secunde: dacă ceva întârzie, copilul intră oricum în joc.
--
-- E singurul ecran făcut din cod, nu în Studio: scripturile din ReplicatedFirst rulează
-- înainte să ajungă StarterGui la jucător, deci nu au de unde lua un ecran construit acolo.
-- Culorile și fontul sunt aceleași ca în restul jocului (fundalul ca la StarterGui.Tranzitie).

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local TIMP_MAXIM = 20 -- secunde
local FUNDAL = Color3.fromRGB(6, 10, 20)
local CYAN = Color3.fromRGB(80, 220, 255)
local MICHROMA = Font.new("rbxasset://fonts/families/Michroma.json")
local TITILLIUM = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)

local jucator = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Incarcare"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 100 -- peste tot
gui.ResetOnSpawn = false

local fundal = Instance.new("Frame")
fundal.Size = UDim2.fromScale(1, 1)
fundal.BackgroundColor3 = FUNDAL
fundal.BorderSizePixel = 0
fundal.Parent = gui

local titlu = Instance.new("TextLabel")
titlu.AnchorPoint = Vector2.new(0.5, 0.5)
titlu.Position = UDim2.fromScale(0.5, 0.42)
titlu.Size = UDim2.new(0.9, 0, 0, 40)
titlu.BackgroundTransparency = 1
titlu.FontFace = MICHROMA
titlu.TextSize = 30
titlu.TextColor3 = CYAN
titlu.Text = "AI EXPLORERS"
titlu.Parent = fundal

local mesaj = Instance.new("TextLabel")
mesaj.AnchorPoint = Vector2.new(0.5, 0.5)
mesaj.Position = UDim2.fromScale(0.5, 0.55)
mesaj.Size = UDim2.new(0.9, 0, 0, 30)
mesaj.BackgroundTransparency = 1
mesaj.FontFace = TITILLIUM
mesaj.TextSize = 20
mesaj.TextColor3 = Color3.fromRGB(235, 244, 255)
mesaj.Text = "Robotul tău se trezește"
mesaj.Parent = fundal

-- trei puncte care se aprind pe rând, ca un robot care pornește
local puncte = Instance.new("Frame")
puncte.AnchorPoint = Vector2.new(0.5, 0.5)
puncte.Position = UDim2.fromScale(0.5, 0.65)
puncte.Size = UDim2.fromOffset(84, 16)
puncte.BackgroundTransparency = 1
puncte.Parent = fundal
local lista = Instance.new("UIListLayout")
lista.FillDirection = Enum.FillDirection.Horizontal
lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
lista.Padding = UDim.new(0, 14)
lista.Parent = puncte
local bile = {}
for i = 1, 3 do
	local b = Instance.new("Frame")
	b.Size = UDim2.fromOffset(14, 14)
	b.BackgroundColor3 = CYAN
	b.BackgroundTransparency = 0.8
	b.BorderSizePixel = 0
	b.LayoutOrder = i
	local colt = Instance.new("UICorner")
	colt.CornerRadius = UDim.new(1, 0)
	colt.Parent = b
	b.Parent = puncte
	bile[i] = b
end

gui.Parent = jucator:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local gata = false
task.spawn(function()
	local i = 0
	while not gata do
		i = i % 3 + 1
		local b = bile[i]
		b.BackgroundTransparency = 0
		TweenService:Create(b, TweenInfo.new(0.6), { BackgroundTransparency = 0.8 }):Play()
		task.wait(0.25)
	end
end)

-- Așteptăm jocul și robotul (cu limită de timp)
local start = os.clock()
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local roboti = Workspace:WaitForChild("Roboti", TIMP_MAXIM)
if roboti then
	roboti:WaitForChild("Robot_" .. jucator.UserId, math.max(1, TIMP_MAXIM - (os.clock() - start)))
end

-- Ecranul dispare lin; intro-ul (sau stația) e deja în spate
gata = true
local stingere = TweenInfo.new(0.6)
TweenService:Create(fundal, stingere, { BackgroundTransparency = 1 }):Play()
TweenService:Create(titlu, stingere, { TextTransparency = 1 }):Play()
TweenService:Create(mesaj, stingere, { TextTransparency = 1 }):Play()
for _, b in bile do
	TweenService:Create(b, stingere, { BackgroundTransparency = 1 }):Play()
end
task.wait(0.7)
gui:Destroy()
