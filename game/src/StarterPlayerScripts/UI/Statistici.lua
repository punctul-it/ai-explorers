-- Panoul cu statisticile robotului: ce știe robotul mai bine să facă. Fiecare
-- statistică vine dintr-o zonă (Config.Statistici) și crește când copilul înțelege
-- mecanica zonei. Valorile sunt pe robot ca atribute, puse de server (Services/Statistici).
-- Se deschide din butonul rotund „Stats” (StarterGui.Meniu.Butoane.Statistici) sau cu tasta T.
-- E construit în Studio: StarterGui.Statistici, cu elementele
--   Panou (UIScale „Intrare”), Panou.Inchide,
--   Panou.Card.Portret (ViewportFrame: o copie a robotului), Panou.Card.OVR, Panou.Card.Nume,
--   Panou.Dreapta.Rand (rândul copiat pentru fiecare statistică: Iconita, Nume, Bara.Umplere,
--   Valoare, UIStroke „Ales”), Panou.Dreapta.Titlu, Panou.Dreapta.Detaliu
-- Pe telefon panoul stă în dreapta butoanelor Roblox, cu rânduri mai scunde (vezi aseazaPentruEcran).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Scalare = require(script.Parent:WaitForChild("Scalare"))
local Iesire = require(script.Parent:WaitForChild("Iesire")) -- închiderea cu animație
local Ochi3D = require(script.Parent:WaitForChild("Ochi3D"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("Statistici")
local panou = gui:WaitForChild("Panou")
local intrare = panou:WaitForChild("Intrare")
local card = panou:WaitForChild("Card")
local portret = card:WaitForChild("Portret")
local ovr = card:WaitForChild("OVR")
local numeRobot = card:WaitForChild("Nume")
local dreapta = panou:WaitForChild("Dreapta")
local sablonRand = dreapta:WaitForChild("Rand")
local detaliu = dreapta:WaitForChild("Detaliu")
local butonInchide = panou:WaitForChild("Inchide")
local meniu = playerGui:WaitForChild("Meniu") -- butoanele rotunde din dreapta sus; se ascund cât e deschis panoul
local butonMeniu = meniu:WaitForChild("Butoane"):WaitForChild("Statistici")
local lectieGui = playerGui:WaitForChild("Lectie")
local atelierGui = playerGui:WaitForChild("Atelier")

local MAXIM = 99
local DIRECTIE_PORTRET = Vector3.new(0.45, 0.2, -1).Unit -- robotul văzut din față, puțin din lateral

gui.Enabled = false
sablonRand.Visible = false

-- Pe un telefon scund (Galaxy A06, 338 px) cele 5 rânduri de 44 px și textul de jos nu
-- încăpeau: rândul Shield și textul ieșeau din panou, iar colțul lui era sub butoanele Roblox.
-- Pe telefon: panoul se mută în dreapta butoanelor (Scalare.SubBaraRoblox) și folosește
-- toată înălțimea, marginile sunt mai mici, iar rândurile au 40 px în loc de 44 (sunt late,
-- se nimeresc ușor). Pe ecranele înguste (iPhone 7) cartonașul robotului e puțin mai îngust,
-- iar numele statisticilor (Precision) se micșorează singure dacă tot nu încap.
local spatiere = panou:WaitForChild("UIPadding")
local listaRanduri = dreapta:WaitForChild("UIListLayout")
local studio = {
	Sus = spatiere.PaddingTop,
	Jos = spatiere.PaddingBottom,
	Pas = listaRanduri.Padding,
	Rand = sablonRand.Size.Y.Offset,
	Card = card.Size,
	DreaptaPozitie = dreapta.Position,
	DreaptaMarime = dreapta.Size,
	TextNume = sablonRand:WaitForChild("Nume").TextSize,
}
local LATIME_CARD_TELEFON = 0.3
local INALTIME_RAND_TELEFON = 40
local function aseazaPentruEcran()
	local telefon = Scalare.SubBaraRoblox(panou, true)
	spatiere.PaddingTop = if telefon then UDim.new(0, 14) else studio.Sus
	spatiere.PaddingBottom = if telefon then UDim.new(0, 36) else studio.Jos
	listaRanduri.Padding = if telefon then UDim.new(0, 2) else studio.Pas
	local mutare = if telefon then studio.Card.X.Scale - LATIME_CARD_TELEFON else 0
	card.Size = UDim2.new(studio.Card.X.Scale - mutare, studio.Card.X.Offset, studio.Card.Y.Scale, studio.Card.Y.Offset)
	dreapta.Position = UDim2.new(studio.DreaptaPozitie.X.Scale - mutare, studio.DreaptaPozitie.X.Offset, studio.DreaptaPozitie.Y.Scale, studio.DreaptaPozitie.Y.Offset)
	dreapta.Size = UDim2.new(studio.DreaptaMarime.X.Scale + mutare, studio.DreaptaMarime.X.Offset, studio.DreaptaMarime.Y.Scale, studio.DreaptaMarime.Y.Offset)
	for _, rand in dreapta:GetChildren() do
		if rand:IsA("GuiButton") then
			rand.Size = UDim2.new(rand.Size.X.Scale, rand.Size.X.Offset, 0, if telefon then INALTIME_RAND_TELEFON else studio.Rand)
			local nume = rand:FindFirstChild("Nume")
			if nume then
				-- pe telefon textul se micșorează cât să încapă, dar nu crește peste mărimea din Studio
				nume.TextScaled = telefon
				local limita = nume:FindFirstChild("Limita") or Instance.new("UITextSizeConstraint")
				limita.Name = "Limita"
				limita.MaxTextSize = studio.TextNume
				limita.Parent = nume
			end
		end
	end
end

local Statistici = {}

local conexiune = nil -- actualizarea cât e deschis panoul
local ales = nil -- Id-ul statisticii selectate

local function valoare(robot, id)
	return robot:GetAttribute("Stat" .. id) or 0
end

-- Textul de jos: pentru statistica aleasă, sau un sfat general
local function arataDetaliu(robot)
	if ales then
		for _, stat in Config.Statistici do
			if stat.Id == ales then
				local acum = if valoare(robot, stat.Id) == 0 then "Încă e la zero!"
					else ("Acum: %s."):format(robot:GetAttribute("Detaliu" .. stat.Id) or "")
				detaliu.Text = ("%s: %s %s Îl crești în %s, la %s."):format(stat.Nume, stat.Descriere, acum, stat.Zona, stat.Unde)
				return
			end
		end
	end
	local cel, slab = nil, nil
	for _, stat in Config.Statistici do
		if not cel or valoare(robot, stat.Id) > valoare(robot, cel.Id) then
			cel = stat
		end
		if not slab or valoare(robot, stat.Id) < valoare(robot, slab.Id) then
			slab = stat
		end
	end
	if valoare(robot, cel.Id) == 0 then
		detaliu.Text = "Robotul tău e la zero. Hai să-l facem legendă! Intră în orice zonă și joacă."
	else
		detaliu.Text = ("Punctul forte: %s %d. Punctul slab: %s. Dă o tură prin %s!"):format(
			cel.Nume, valoare(robot, cel.Id), slab.Nume, slab.Zona)
	end
end

local function actualizeaza()
	local robot = RobotClient.Asteapta()
	ovr.Text = tostring(robot:GetAttribute("OVR") or 0)
	numeRobot.Text = robot.PrimaryPart.Eticheta.Nume.Text
	for i, stat in Config.Statistici do
		local rand = dreapta:FindFirstChild("Rand" .. stat.Id)
		if not rand then
			rand = sablonRand:Clone()
			rand.Name = "Rand" .. stat.Id
			rand.LayoutOrder = i
			rand.Nume.Text = stat.Nume
			rand.Iconita.Image = stat.Iconita or ""
			rand.Visible = true
			rand.Activated:Connect(function()
				ales = if ales == stat.Id then nil else stat.Id
				actualizeaza()
			end)
			rand.Parent = dreapta
		end
		local v = valoare(robot, stat.Id)
		rand.Valoare.Text = tostring(v)
		rand.Bara.Umplere.Size = UDim2.fromScale(v / MAXIM, 1)
		rand.Ales.Enabled = ales == stat.Id
	end
	arataDetaliu(robot)
end

-- O copie a robotului, ca poză pe card (se refac la fiecare deschidere: piesele se pot schimba)
local function portretRobot()
	portret:ClearAllChildren()
	local robot = RobotClient.Asteapta()
	local copie = robot:Clone()
	if not copie then
		return
	end
	copie:PivotTo(CFrame.new())
	Ochi3D.Pune(copie) -- ochii robotului, ca să apară și în portret
	copie.Parent = portret
	local centru, marime = copie:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distanta = marime.Magnitude / 2 / math.tan(math.rad(15)) * 1.05
	camera.CFrame = CFrame.lookAt(centru.Position + DIRECTIE_PORTRET * distanta, centru.Position)
	camera.Parent = portret
	portret.CurrentCamera = camera
end

-- Butonul din meniu se vede doar când nu e deschisă o lecție sau Atelierul
local function actualizeazaButonul()
	butonMeniu.Visible = not lectieGui.Enabled and not atelierGui.Enabled
end
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)
atelierGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)

function Statistici.Ascunde()
	Iesire.Inchide(gui, intrare)
	meniu.Enabled = true
	if conexiune then
		conexiune:Disconnect()
		conexiune = nil
	end
end

function Statistici.Arata()
	if lectieGui.Enabled or atelierGui.Enabled then
		return
	end
	aseazaPentruEcran()
	local robot = RobotClient.Asteapta()
	ales = nil
	portretRobot()
	actualizeaza()
	if not conexiune then
		conexiune = robot.AttributeChanged:Connect(actualizeaza)
	end
	local scara = Scalare.FactorFereastra() -- mai mare pe PC
	intrare:SetAttribute("Final", scara) -- pentru TexteFixe
	intrare.Scale = 0.85 * scara
	Iesire.Deschis(gui)
	gui.Enabled = true
	meniu.Enabled = false
	TweenService:Create(intrare, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = scara }):Play()
end

local function comuta()
	if gui.Enabled then
		Statistici.Ascunde()
	else
		Statistici.Arata()
	end
end
butonMeniu.Activated:Connect(comuta)
-- Pe PC, tasta T face același lucru (litera apare pe buton doar când există tastatură)
butonMeniu.Tasta.Visible = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
UserInputService.InputBegan:Connect(function(input, procesat)
	if not procesat and input.KeyCode == Enum.KeyCode.T and ((meniu.Enabled and butonMeniu.Visible) or gui.Enabled) then
		comuta()
	end
end)
butonInchide.Activated:Connect(Statistici.Ascunde)
-- O lecție nouă închide panoul
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if lectieGui.Enabled then
		Statistici.Ascunde()
	end
end)

return Statistici
