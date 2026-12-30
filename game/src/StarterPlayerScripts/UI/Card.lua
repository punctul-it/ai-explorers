-- Cardul de concept („Ce ai învățat”): apare la finalul unui nivel trecut prima dată,
-- cu numele conceptului, o frază și un exemplu din viața reală (Shared/Carduri).
-- E construit în Studio: StarterGui.Card, cu
--   Panou (UIScale „Intrare”), Panou.Sus (eticheta „CARD NOU · zona”),
--   Panou.Nume, Panou.Fraza, Panou.Exemplu.Text (caseta „În viața reală”),
--   Panou.Continua (buton din kit, cu textul în Eticheta)
-- E cea mai importantă recompensă din joc, deci se simte ca una: câteva note vesele
-- (Sunete.Card), raze care se rotesc încet în spatele cardului și confetti. Razele și
-- stratul de confetti se fac aici, din cod (sunt doar decor); bucata de confetti e cea din
-- StarterGui.Rezultat.Confetti. La „Mai departe”, cardul se micșorează și dispare.
-- Ca la un pachet de cărți, cardul apare întâi cu spatele (logo AI DEX și „?”); spatele se
-- rabate spre mijloc și abia atunci se vede conceptul, cu raze, note și confetti. Conceptele
-- de bază (Baza) au spatele și razele aurii și o fanfară mai lungă (Sunete.CardAuriu).
-- Spatele e pus în Panou.Sus, întins peste tot cardul: Panou își așază copiii cu un
-- UIListLayout, iar copiii unui copil nu sunt așezați de listă.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Carduri = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Carduri"))
local Scalare = require(script.Parent:WaitForChild("Scalare"))
local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))
local RunService = game:GetService("RunService")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Card")
local panou = gui:WaitForChild("Panou")
local intrare = panou:WaitForChild("Intrare")
local butonContinua = panou:WaitForChild("Continua")

gui.Enabled = false

-- Razele: 6 bare prin centru (12 raze), cu capetele stinse, într-un cadru care se rotește
local raze = Instance.new("Frame")
raze.Name = "Raze"
raze.AnchorPoint = Vector2.new(0.5, 0.5)
raze.Position = UDim2.fromScale(0.5, 0.5)
raze.Size = UDim2.fromOffset(900, 900)
raze.BackgroundTransparency = 1
raze.ZIndex = 2 -- peste fundalul întunecat (Fundal, 1), sub card (Panou, 3)
for i = 0, 5 do
	local bara = Instance.new("Frame")
	bara.AnchorPoint = Vector2.new(0.5, 0.5)
	bara.Position = UDim2.fromScale(0.5, 0.5)
	bara.Size = UDim2.new(0, 70, 1, 0)
	bara.Rotation = i * 30
	bara.BorderSizePixel = 0
	bara.BackgroundColor3 = Color3.fromRGB(120, 230, 255)
	bara.ZIndex = 2
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = bara
	bara.Parent = raze
end
raze.Parent = gui

-- Stratul de confetti, peste card
local sablonConfetti = Players.LocalPlayer.PlayerGui:WaitForChild("Rezultat"):WaitForChild("Confetti"):WaitForChild("Bucata")
local stratConfetti = Instance.new("Frame")
stratConfetti.Name = "Confetti"
stratConfetti.Size = UDim2.fromScale(1, 1)
stratConfetti.BackgroundTransparency = 1
stratConfetti.ZIndex = 50
stratConfetti.Parent = gui
local CULORI_CONFETTI = {
	Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 211, 77), Color3.fromRGB(61, 220, 132),
	Color3.fromRGB(255, 95, 160), Color3.fromRGB(150, 110, 220),
}
local function confetti(cate)
	for _ = 1, cate do
		local b = sablonConfetti:Clone()
		b.BackgroundColor3 = CULORI_CONFETTI[math.random(#CULORI_CONFETTI)]
		b.Size = UDim2.fromOffset(math.random(7, 12), math.random(12, 18))
		b.Position = UDim2.new(math.random(), 0, -0.05 - math.random() * 0.25, 0)
		b.Rotation = math.random(0, 360)
		b.Visible = true
		b.ZIndex = 50
		b.Parent = stratConfetti
		local durata = 1.6 + math.random() * 1.2
		TweenService:Create(b, TweenInfo.new(durata, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(b.Position.X.Scale + (math.random() - 0.5) * 0.25, 0, 1.08, 0),
			Rotation = b.Rotation + math.random(-540, 540),
		}):Play()
		task.delay(durata, function()
			b:Destroy()
		end)
	end
end

-- Spatele cardului (decor, ca razele)
local CULOARE_CYAN = Color3.fromRGB(120, 230, 255)
local CULOARE_AUR = Color3.fromRGB(255, 205, 80)
local spate = Instance.new("Frame")
spate.Name = "Spate"
spate.AnchorPoint = Vector2.new(0.5, 0)
spate.BackgroundColor3 = Color3.fromRGB(22, 32, 60)
spate.ZIndex = 20
spate.Visible = false
Instance.new("UICorner", spate).CornerRadius = UDim.new(0, 18)
local conturSpate = Instance.new("UIStroke", spate)
conturSpate.Thickness = 4
local gradientSpate = Instance.new("UIGradient", spate)
gradientSpate.Rotation = 90
gradientSpate.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 160, 190))
local semnSpate = Instance.new("TextLabel")
semnSpate.Name = "Semn"
semnSpate.AnchorPoint = Vector2.new(0.5, 0.5)
semnSpate.Position = UDim2.fromScale(0.5, 0.52)
semnSpate.Size = UDim2.fromScale(0.8, 0.5)
semnSpate.BackgroundTransparency = 1
semnSpate.Text = "?"
semnSpate.TextScaled = true
semnSpate.Font = Enum.Font.GothamBlack
semnSpate.ZIndex = 21
semnSpate.Parent = spate
local titluSpate = semnSpate:Clone()
titluSpate.Name = "Titlu"
titluSpate.Position = UDim2.fromScale(0.5, 0.16)
titluSpate.Size = UDim2.fromScale(0.7, 0.12)
titluSpate.Text = "AI DEX"
titluSpate.Font = Enum.Font.GothamBold
titluSpate.Parent = spate
spate.Parent = panou:WaitForChild("Sus")
-- Sus se desenează după frații lui (Nume, Fraza...), altfel textele ar ieși peste spate
panou.Sus.ZIndex = math.max(panou.Sus.ZIndex, 5)

-- Întinde spatele peste tot cardul (în coordonatele cardului, fără UIScale)
local function potrivesteSpatele()
	local scara = math.max(intrare.Scale, 0.01)
	local sus = panou.Sus
	local latime = panou.AbsoluteSize.X / scara
	local inaltime = panou.AbsoluteSize.Y / scara
	local dx = (sus.AbsolutePosition.X - panou.AbsolutePosition.X) / scara
	local dy = (sus.AbsolutePosition.Y - panou.AbsolutePosition.Y) / scara
	spate.Position = UDim2.fromOffset(latime / 2 - dx, -dy)
	spate.Size = UDim2.fromOffset(latime, inaltime)
end

local marimePanou = panou.Size -- din Studio (înălțimea vine din AutomaticSize)

local Card = {}

local apasat = Instance.new("BindableEvent")
-- Card.Ascunde poate veni cât cardul încă se întoarce (nu așteaptă nimeni pe „apasat”):
-- atunci ține minte cererea, iar Arata nu mai așteaptă apăsarea
local inchidereCeruta = false
butonContinua.Activated:Connect(function()
	if gui.Enabled then
		apasat:Fire()
	end
end)

-- Arată cardul și așteaptă „Mai departe”
function Card.Arata(id)
	local card = Carduri[id]
	if not card then
		return
	end
	inchidereCeruta = false
	panou.Sus.Text = ("%s  ·  %s"):format(if card.Algoritm then "ALGORITM NOU" else "CARD NOU", card.Zona:upper())
	panou.Nume.Text = card.Nume
	panou.Fraza.Text = card.Fraza
	panou.Exemplu.Text.Text = card.Exemplu

	-- Cardul apare cu spatele, cu un mic „pop” (mai mare pe PC)
	local auriu = card.Baza == true
	local culoare = if auriu then CULOARE_AUR else CULOARE_CYAN
	conturSpate.Color = culoare
	semnSpate.TextColor3 = culoare
	titluSpate.TextColor3 = culoare
	-- doar barele: în cadru mai stă UIScale-ul pus de Scalare (cu el, cardul nu mai apărea)
	for _, bara in raze:GetChildren() do
		if bara:IsA("GuiObject") then
			bara.BackgroundColor3 = culoare
			bara.BackgroundTransparency = 1
		end
	end
	spate.Visible = false
	panou.AutomaticSize, panou.Size = Enum.AutomaticSize.Y, marimePanou
	gui.Enabled = true
	local scara, inaltime = Scalare.Incape(panou, intrare)
	-- cardul își ține mărimea cât e cu spatele: spatele, întins peste el, îl făcea aproape de
	-- două ori mai înalt, iar la întoarcere sărea brusc la mărimea normală
	panou.AutomaticSize = Enum.AutomaticSize.None
	panou.Size = UDim2.new(marimePanou.X.Scale, marimePanou.X.Offset, 0, inaltime)
	potrivesteSpatele()
	spate.Visible = true
	intrare.Scale = 0.6 * scara
	TweenService:Create(intrare, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = scara }):Play()
	task.wait(0.55)
	-- spatele se rabate spre mijloc și se vede conceptul
	Sunete.Whoosh()
	local latime = spate.Size.X.Offset
	local rabatare = TweenService:Create(spate, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, spate.Size.Y.Offset) })
	rabatare:Play()
	rabatare.Completed:Wait()
	spate.Visible = false
	spate.Size = UDim2.fromOffset(latime, spate.Size.Y.Offset)
	if auriu then
		Sunete.CardAuriu()
	else
		Sunete.Card()
	end
	confetti(if auriu then 70 else 45)
	-- razele apar lin și se rotesc cât e cardul deschis
	for _, bara in raze:GetChildren() do
		if bara:IsA("GuiObject") then
			TweenService:Create(bara, TweenInfo.new(0.6), { BackgroundTransparency = 0 }):Play()
		end
	end
	local rotire = RunService.RenderStepped:Connect(function(dt)
		raze.Rotation = (raze.Rotation + dt * 12) % 360
	end)
	if not inchidereCeruta then
		apasat.Event:Wait()
	end
	rotire:Disconnect()
	-- iese cu o micșorare scurtă, nu dispare dintr-odată
	local iesire = TweenService:Create(intrare, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.7 * scara })
	iesire:Play()
	iesire.Completed:Wait()
	gui.Enabled = false
end

function Card.Ascunde()
	if gui.Enabled then
		inchidereCeruta = true
		apasat:Fire()
	end
end

return Card
