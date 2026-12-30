-- Lobby-ul din nucleu, acum că pe server sunt mai mulți copii (doar pe client):
--   1. Eticheta fiecărui robot arată sub nume OVR-ul, auriu (din atributul OVR
--      pus pe robot de Services/Statistici) și numele copilului, ca ceilalți copii din
--      lobby să vadă al cui e robotul. Eticheta propriului robot se ascunde cât camera e
--      fixă (în intro, în Atelier și în lecții), unde doar ar încărca imaginea.
--   2. Emote-urile: bula „EMOTE” din dreapta (StarterGui.Emote.Butoane.Deschide) deschide
--      butoanele Salut, Dans, Salt, care fac robotul
--      copilului să se miște (RobotClient.Emote) și cer serverului să anunțe emote-ul
--      (Remotes.Emote → atributul „Emote” al robotului), ca toți să vadă iconița deasupra.
--      Butoanele se văd doar în nucleu, nu în lecții, cutscene-uri sau Atelier.
--   3. Tabla „Azi în stație” (Workspace.StatiaNeuron.Miez.TablaStatie, lângă spawn): cine
--      e pe server, cu OVR și câte o bulină pentru fiecare sală încercată (Stat<Id> > 0),
--      în culoarea sălii. Așa apare puțină întrecere bună între copii.
-- Construit în Studio: RobotBaza.Radacina.Eticheta (ServerStorage; BillboardGui cu mărimea
-- în studs, ca să se micșoreze cu distanța: Nume, alb cu contur, și rândul Detalii cu
-- Ovr.Mic = „OVR”, Ovr.Text = numărul și Copil = numele copilului), StarterGui.Emote
-- (Butoane.Salut / Dans / Salt, UIScale „Scara”) și TablaStatie.Ecran.Fata.Fond.Lista.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Scalare = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Scalare"))
local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))
local Viu = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Viu")) -- emote-urile apar pe rând

local jucator = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Lobby = {}

-- Iconițele emote-urilor (randate în Blender ca restul iconițelor, art/ui/iconite_emote.py;
-- aceleași ca pe butoanele din StarterGui.Emote): apar deasupra robotului
local ICONITE = {
	Salut = "rbxassetid://121407093794675",
	Dans = "rbxassetid://80396480775463",
	Salt = "rbxassetid://81433963801048",
}
-- culoarea fiecărei săli pe tablă (ca luminile de pe drumuri)
local CULORI_SALI = { Scan = "#4aa8ff", Brain = "#3ddc84", Balance = "#ffd34d", Precision = "#b98cff", Shield = "#ff5a5a" }
local STINS = "#2a3d5c"
local GRI = "#8fa3c0"
local MAX_RANDURI = 8

local function jucatorulRobotului(robot)
	local id = tonumber(robot.Name:match("^Robot_(%d+)$"))
	return id and Players:GetPlayerByUserId(id)
end

local function escape(t)
	return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- 1. Eticheta: sub nume, „OVR 42” auriu și „Andrei”
local function actualizeazaEticheta(robot)
	local radacina = robot.PrimaryPart
	local eticheta = radacina and radacina:FindFirstChild("Eticheta")
	local detalii = eticheta and eticheta:FindFirstChild("Detalii")
	local ovr = detalii and detalii:FindFirstChild("Ovr")
	local copil = detalii and detalii:FindFirstChild("Copil")
	if not (ovr and copil) then
		return
	end
	local p = jucatorulRobotului(robot)
	ovr.Text.Text = tostring(robot:GetAttribute("OVR") or 0) -- „OVR” e scris lângă, în Ovr.Mic
	copil.Text = p and p.DisplayName or ""
end

-- 2. Iconița unui emote, deasupra robotului, pentru toți copiii: urcă și dispare
local function arataIconita(robot, nume)
	local radacina = robot.PrimaryPart
	if not (radacina and ICONITE[nume]) then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "IconitaEmote"
	gui.Size = UDim2.fromScale(2.2, 2.2) -- în studs: se micșorează cu distanța
	gui.StudsOffset = Vector3.new(0, 4.5, 0)
	gui.LightInfluence = 0
	gui.Adornee = radacina
	local t = Instance.new("ImageLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Image = ICONITE[nume]
	t.Parent = gui
	gui.Parent = radacina
	TweenService:Create(gui, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffset = Vector3.new(0, 7, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.2),
		{ ImageTransparency = 1 }):Play()
	task.delay(1.9, function()
		gui:Destroy()
	end)
end

local function urmaresteRobot(robot)
	task.spawn(function()
		robot:WaitForChild("Radacina", 10)
		actualizeazaEticheta(robot)
	end)
	robot:GetAttributeChangedSignal("OVR"):Connect(function()
		actualizeazaEticheta(robot)
	end)
	robot:GetAttributeChangedSignal("Emote"):Connect(function()
		local valoare = robot:GetAttribute("Emote")
		local nume = type(valoare) == "string" and valoare:match("^(%a+):")
		if nume then
			arataIconita(robot, nume)
		end
	end)
end

-- 3. Tabla „Azi în stație”
local function deseneazaTabla(lista)
	local randuri = {}
	for _, robot in Workspace.Roboti:GetChildren() do
		local p = jucatorulRobotului(robot)
		if p then
			table.insert(randuri, { Nume = p.DisplayName, OVR = robot:GetAttribute("OVR") or 0, Robot = robot, Eu = p == jucator })
		end
	end
	table.sort(randuri, function(a, b)
		return a.OVR > b.OVR or (a.OVR == b.OVR and a.Nume < b.Nume)
	end)
	local linii = {}
	for i = 1, math.min(#randuri, MAX_RANDURI) do
		local r = randuri[i]
		local buline = {}
		for _, stat in Config.Statistici do
			local v = r.Robot:GetAttribute("Stat" .. stat.Id) or 0
			table.insert(buline, ('<font color="%s">●</font>'):format(if v > 0 then CULORI_SALI[stat.Id] or "#ffffff" else STINS))
		end
		local nume = escape(r.Nume)
		if #nume > 16 then
			nume = nume:sub(1, 15) .. "…"
		end
		table.insert(linii, ('<font color="%s">%d.</font> %s%s   <font color="#ffd34d">OVR %d</font>   %s'):format(
			GRI, i, if r.Eu then '<font color="#50dcff">' .. nume .. "</font>" else nume, if r.Eu then " (tu)" else "",
			r.OVR, table.concat(buline, " ")))
	end
	if #randuri > MAX_RANDURI then
		table.insert(linii, ('<font color="%s">și încă %d...</font>'):format(GRI, #randuri - MAX_RANDURI))
	end
	lista.Text = table.concat(linii, "\n")
end

-- Eticheta propriului robot se vede doar cât copilul se plimbă prin stație (camera liberă,
-- fără lecție: în lecțiile în care umbli prin sală, ca în Scan Lab, eticheta mare stătea
-- peste personaj și peste obiecte). Serverul reconstruiește robotul la fiecare schimbare
-- din Atelier, deci verificăm des, nu o dată.
local function etichetaProprie(roboti)
	local camera = Workspace.CurrentCamera
	while true do
		local robot = roboti:FindFirstChild("Robot_" .. jucator.UserId)
		local eticheta = robot and robot.PrimaryPart and robot.PrimaryPart:FindFirstChild("Eticheta")
		if eticheta then
			eticheta.Enabled = camera.CameraType ~= Enum.CameraType.Scriptable
				and jucator:GetAttribute("InLectie") ~= true
		end
		task.wait(0.1)
	end
end

function Lobby.Porneste()
	local roboti = Workspace:WaitForChild("Roboti")
	task.spawn(etichetaProprie, roboti)
	for _, robot in roboti:GetChildren() do
		urmaresteRobot(robot)
	end
	roboti.ChildAdded:Connect(urmaresteRobot)
	-- numele copilului poate apărea după robot
	Players.PlayerAdded:Connect(function()
		task.wait(1)
		for _, robot in roboti:GetChildren() do
			actualizeazaEticheta(robot)
		end
	end)

	-- emote-urile
	local gui = jucator:WaitForChild("PlayerGui"):WaitForChild("Emote")
	local butoane = gui:WaitForChild("Butoane")
	local ultimul = 0
	-- Bula „EMOTE” (Butoane.Deschide) arată sau ascunde cele trei emote-uri, care se deschid
	-- spre stânga; după câteva secunde fără nicio apăsare se strâng singure, ca să nu stea
	-- pe ecran cât copilul se plimbă.
	local deschide = butoane:WaitForChild("Deschide")
	local generatie = 0
	local function arataEmote(deschis)
		generatie += 1
		if deschis and not butoane.Salut.Visible then
			-- emote-urile ies pe rând din bulă, cu un mic pop
			Viu.Apar({ butoane.Salut, butoane.Dans, butoane.Salt }, 0, 0.05)
		end
		for nume in ICONITE do
			butoane[nume].Visible = deschis
		end
		deschide.UIStroke.Thickness = if deschis then 4 else 3
		if deschis then
			local aceasta = generatie
			task.delay(6, function()
				if generatie == aceasta then
					arataEmote(false)
				end
			end)
		end
	end
	deschide.Activated:Connect(function()
		arataEmote(not butoane.Salut.Visible)
	end)
	for nume in ICONITE do
		butoane:WaitForChild(nume).Activated:Connect(function()
			arataEmote(true) -- amână strângerea
			if os.clock() - ultimul < 1.5 then
				return
			end
			ultimul = os.clock()
			RobotClient.Emote(nume)
			Sunete.Emote(nume)
			Remotes.Emote:FireServer(nume)
		end)
	end
	arataEmote(false)

	-- tabla
	local tabla = Workspace:WaitForChild("StatiaNeuron"):WaitForChild("Miez"):WaitForChild("TablaStatie", 20)
	local lista = tabla and tabla:WaitForChild("Ecran"):WaitForChild("Fata"):WaitForChild("Fond"):WaitForChild("Lista")

	task.spawn(function()
		while true do
			-- butoanele doar în nucleu, cu camera liberă (nu în lecții, cutscene-uri, Atelier)
			local liber = Workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable
				and jucator:GetAttribute("InLectie") ~= true
			for _, nume in { "Atelier", "Oferta" } do
				local alte = jucator.PlayerGui:FindFirstChild(nume)
				if alte and alte.Enabled and (nume == "Atelier" or Scalare.Telefon()) then
					liber = false -- pe telefon, întrebarea „Începe?” ocupă și locul emote-urilor
				end
			end
			if liber and not gui.Enabled then
				butoane.Scara.Scale = Scalare.Factor()
			end
			gui.Enabled = liber
			if lista then
				deseneazaTabla(lista)
			end
			task.wait(1)
		end
	end)
end

return Lobby
