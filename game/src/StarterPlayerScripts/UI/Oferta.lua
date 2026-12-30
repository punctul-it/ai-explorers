-- Întrebarea „Vrei să începi?” care apare când copilul trece prin poarta unei zone.
-- Lecția pornește doar dacă apasă „Începe”; „Nu acum” îl duce înapoi în nucleu, în fața benzii.
-- La mecanicile cu niveluri, copilul poate alege orice nivel deblocat, ca să-l reia sau
-- să-și bată recordul; implicit e ales nivelul la care a ajuns. Nivelurile încă închise
-- au lacăt. Serverul verifică oricum nivelul cerut (Mecanici/*.Alege).
-- E construită în Studio: StarterGui.Oferta, cu elementele
--   Panou (imagine 9-slice din kitul de UI, cu UIScale „Intrare”), Panou.Titlu, Panou.Text,
--   Panou.Nivel (fila din kit, cu textul în Nivel.Eticheta), Panou.Butoane.Incepe, Panou.Butoane.NuAcum,
--   Panou.Niveluri (Frame cu UIGridLayout și butonul ascuns Sablon: Numar, Stele, UIStroke „Ales”),
--   Panou.TitluNivel (TextLabel cu RichText: titlul nivelului ales și recordul lui)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Scalare = require(script.Parent:WaitForChild("Scalare"))
local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Oferta")
local panou = gui:WaitForChild("Panou")
local intrare = panou:WaitForChild("Intrare")
local titlu = panou:WaitForChild("Titlu")
local text = panou:WaitForChild("Text")
local nivel = panou:WaitForChild("Nivel")
local butoane = panou:WaitForChild("Butoane")
local niveluri = panou:WaitForChild("Niveluri")
local sablon = niveluri:WaitForChild("Sablon")
local titluNivel = panou:WaitForChild("TitluNivel")

local FUNDAL = sablon.BackgroundColor3
local FUNDAL_ALES = Color3.fromRGB(40, 70, 105)
local ALB = sablon.Numar.TextColor3
local GALBEN = sablon.Stele.TextColor3
local GRI = Color3.fromRGB(110, 125, 150)

gui.Enabled = false

-- Pe telefon, panoul din Studio era mai înalt decât ecranul (titlul ieșea sus, la lansare).
-- Îl facem mai lat, ca nivelurile să stea pe un singur rând, cu margini mai mici.
local MARGINE = 8 -- pixeli liberi sus și jos
local telefon = Scalare.Telefon()
if telefon then
	local limite = panou:FindFirstChildOfClass("UISizeConstraint")
	limite.MinSize, limite.MaxSize = Vector2.new(590, 0), Vector2.new(590, math.huge)
	local spatiu = panou:FindFirstChildOfClass("UIPadding")
	spatiu.PaddingTop, spatiu.PaddingBottom = UDim.new(0, 24), UDim.new(0, 44)
	panou.Position = UDim2.new(0.5, 0, 1, -MARGINE)
end

local Oferta = {}

local mecanica = nil -- mecanica oferită acum
local ales = nil -- nivelul ales (nil la mecanicile fără niveluri)
local lista = nil -- { { Titlu, Puncte?, Deschis }, ... }, de la server

-- „★★☆” pentru un record de 2 puncte din 3
local function stele(puncte)
	return string.rep("★", puncte) .. string.rep("☆", 3 - puncte)
end

local function butoaneNiveluri()
	local rezultat = {}
	for _, buton in niveluri:GetChildren() do
		if buton:IsA("GuiButton") and buton ~= sablon then
			table.insert(rezultat, buton)
		end
	end
	return rezultat
end

local function alegeNivel(n)
	ales = n
	for _, buton in butoaneNiveluri() do
		local eAles = buton.LayoutOrder == n
		buton.Ales.Enabled = eAles
		buton.BackgroundColor3 = if eAles then FUNDAL_ALES else FUNDAL
	end
	local nivelAles = lista[n]
	titluNivel.Text = if nivelAles.Puncte
		then ('%s  <font color="#ffcd3c">%s</font>'):format(nivelAles.Titlu, stele(nivelAles.Puncte))
		else nivelAles.Titlu
	nivel.Eticheta.Text = ("NIVELUL %d DIN %d"):format(n, #lista)
end

-- info = { Curent, Lista } sau nil (mecanica nu are niveluri)
local function arataNiveluri(info)
	for _, buton in butoaneNiveluri() do
		buton:Destroy()
	end
	lista = info and info.Lista
	ales = nil
	niveluri.Visible = lista ~= nil
	titluNivel.Visible = lista ~= nil
	if not lista then
		return
	end
	for i, n in lista do
		local buton = sablon:Clone()
		buton.Name = "Nivel" .. i
		buton.LayoutOrder = i
		buton.Numar.Text = tostring(i)
		buton.Numar.TextColor3 = if n.Deschis then ALB else GRI
		buton.Stele.Text = if not n.Deschis then "🔒" elseif n.Puncte then stele(n.Puncte) else "NOU"
		buton.Stele.TextColor3 = if n.Puncte then GALBEN else GRI
		buton.Visible = true
		buton.Activated:Connect(function()
			if n.Deschis then
				alegeNivel(i)
			else
				titluNivel.Text = ('<font color="#8fa3c0">Termină nivelul %d ca să-l deschizi pe ăsta.</font>'):format(i - 1)
			end
		end)
		buton.Parent = niveluri
	end
	alegeNivel(info.Curent)
end

-- Pe telefon, butoanele din dreapta (Robot, Stats, Dex, emote-uri) ajungeau sub panou:
-- se ascund cât e deschisă întrebarea
local ascunse = {}
local function arataButoanele(vizibile)
	if vizibile then
		for _, ecran in ascunse do
			ecran.Enabled = true
		end
		table.clear(ascunse)
	elseif Scalare.Telefon() then
		for _, nume in { "Meniu", "Emote" } do
			local ecran = gui.Parent:FindFirstChild(nume)
			if ecran and ecran.Enabled then
				ecran.Enabled = false
				table.insert(ascunse, ecran)
			end
		end
	end
end

function Oferta.Ascunde()
	gui.Enabled = false
	arataButoanele(true)
	mecanica = nil
end

butoane:WaitForChild("Incepe").Activated:Connect(function()
	if mecanica then
		Remotes.CereLectie:FireServer(mecanica, ales)
	end
	Oferta.Ascunde()
end)
-- „Nu acum”: serverul îl duce înapoi în nucleu, în fața benzii, ca să nu rămână în modul
-- fără să știe ce să facă (întrebarea apare din nou când intră iar pe bandă)
butoane:WaitForChild("NuAcum").Activated:Connect(function()
	if mecanica then
		Remotes.RefuzaOferta:FireServer(mecanica)
	end
	Oferta.Ascunde()
end)

-- info = { Titlu, Text, Progres?, Niveluri? } trimis de server (vezi LessonService)
function Oferta.Arata(numeMecanica, info)
	mecanica = numeMecanica
	titlu.Text = info.Titlu
	text.Text = info.Text
	nivel.Eticheta.Text = (info.Progres or ""):upper()
	nivel.Visible = info.Progres ~= nil
	arataNiveluri(info.Niveluri)
	if telefon then
		nivel.Visible = nivel.Visible and not niveluri.Visible -- numărul se vede deja în listă
	end
	gui.Enabled = true
	arataButoanele(false)
	local scara = Scalare.Incape(panou, intrare) -- oricât de scund e ecranul, încape întreg
	if mecanica ~= numeMecanica then
		return
	end
	intrare.Scale = 0.85 * scara
	Sunete.Whoosh()
	TweenService:Create(intrare, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = scara }):Play()
end

return Oferta
