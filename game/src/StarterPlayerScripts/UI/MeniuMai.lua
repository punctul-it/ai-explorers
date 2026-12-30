-- Butonul „⋯” din meniul din dreapta sus. Sus rămân doar butoanele folosite des
-- (Robot, Stats, Dex), ca meniul să aibă loc să respire pe telefon; restul (PĂRERI și SUNET)
-- stau într-o listă care se deschide sub „⋯” la apăsare.
--   - PĂRERI închide lista (se deschide panoul de feedback);
--   - SUNET o lasă deschisă, ca să poți apăsa de mai multe ori până ajungi la starea dorită;
--   - dacă n-o mai atingi, se închide singură după câteva secunde.
-- Cât lista e deschisă, bula de emote-uri (care stă tot pe marginea din dreapta) se ascunde,
-- ca să nu se suprapună. Ca celelalte butoane din meniu, „⋯” se ascunde în lecții și în Atelier.
-- Construit în Studio: StarterGui.Meniu.Butoane.Mai (Iconita = cele trei puncte; Eticheta
-- e ascunsă: cele trei puncte spun singure ce face butonul),
-- cu Mai.Lista (UIListLayout vertical) în care stau Feedback și Sunet.

local Players = game:GetService("Players")

local Viu = require(script.Parent:WaitForChild("Viu")) -- butoanele listei apar pe rând

local jucator = Players.LocalPlayer
local playerGui = jucator:WaitForChild("PlayerGui")
local buton = playerGui:WaitForChild("Meniu"):WaitForChild("Butoane"):WaitForChild("Mai")
local lista = buton:WaitForChild("Lista")
local emote = playerGui:WaitForChild("Emote"):WaitForChild("Butoane")
local lectieGui = playerGui:WaitForChild("Lectie")
local atelierGui = playerGui:WaitForChild("Atelier")

local MeniuMai = {}

local INCHIDE_DUPA = 6 -- secunde fără nicio apăsare în listă
local generatie = 0 -- fiecare deschidere / apăsare amână închiderea automată

local function seteaza(deschis)
	if deschis and not lista.Visible then
		Viu.Apar({ lista.Feedback, lista.Sunet }, 0, 0.06)
	end
	lista.Visible = deschis
	emote.Visible = not deschis
	buton.UIStroke.Thickness = if deschis then 3 else 2
	generatie += 1
	if deschis then
		local aceasta = generatie
		task.delay(INCHIDE_DUPA, function()
			if generatie == aceasta then
				seteaza(false)
			end
		end)
	end
end

function MeniuMai.Inchide()
	seteaza(false)
end

-- Deschide lista (o folosește UI/TestStudio la verificările din Studio)
function MeniuMai.Deschide()
	seteaza(true)
end

buton.Activated:Connect(function()
	seteaza(not lista.Visible)
end)
lista:WaitForChild("Feedback").Activated:Connect(MeniuMai.Inchide)
-- SUNET lasă lista deschisă, dar amână închiderea automată
lista:WaitForChild("Sunet").Activated:Connect(function()
	seteaza(true)
end)

local function actualizeazaButonul()
	local liber = not lectieGui.Enabled and not atelierGui.Enabled
	buton.Visible = liber
	if not liber then
		MeniuMai.Inchide()
	end
end
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)
atelierGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)
actualizeazaButonul()
seteaza(false)

return MeniuMai
