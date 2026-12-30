-- Butonul SUNET din meniu (StarterGui.Meniu.Butoane.Mai.Lista.Sunet, sub „⋯”, construit în Studio ca
-- celelalte butoane din meniu: Iconita, Eticheta, Tasta). La fiecare apăsare trece prin
-- trei stări, cu iconița și eticheta ei:
--   1. SUNET   totul pornit
--   2. EFECTE  doar efectele; muzica și zumzetul stației tac
--   3. MUT     liniște (etichetele scurte încap sub butonul de 60 px)
-- Volumele le schimbă Mecanici/Sunete (grupurile Muzica și Efecte). Alegerea se ține
-- minte pe dispozitiv cât timp e copilul în joc (atributul „StareSunet” al jucătorului).
-- Pe PC, tasta M face același lucru. Ca celelalte butoane din meniu, se ascunde în lecții
-- și în Atelier.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))

local jucator = Players.LocalPlayer
local playerGui = jucator:WaitForChild("PlayerGui")
local buton = playerGui:WaitForChild("Meniu"):WaitForChild("Butoane"):WaitForChild("Mai"):WaitForChild("Lista"):WaitForChild("Sunet") -- sub „⋯”
local lectieGui = playerGui:WaitForChild("Lectie")
local atelierGui = playerGui:WaitForChild("Atelier")

-- Iconițele randate în Blender (art/ui/iconite_sunet.py)
local STARI = {
	{ Eticheta = "SUNET", Iconita = "rbxassetid://87257067714575" },
	{ Eticheta = "EFECTE", Iconita = "rbxassetid://100372134851021" },
	{ Eticheta = "MUT", Iconita = "rbxassetid://140086136555127" },
}

local SunetMeniu = {}
local butoane = { buton } -- și copia din meniul principal (LeagaCopia)

local function aplica(stare)
	Sunete.SeteazaStarea(stare)
	for _, b in butoane do
		b.Eticheta.Text = STARI[stare].Eticheta
		b.Iconita.Image = STARI[stare].Iconita
	end
	jucator:SetAttribute("StareSunet", stare)
end

local function urmatoarea()
	aplica(Sunete.Stare() % #STARI + 1)
end

local function actualizeazaButonul()
	buton.Visible = not lectieGui.Enabled and not atelierGui.Enabled
end
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)
atelierGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)
actualizeazaButonul()

buton.Activated:Connect(urmatoarea)
buton.Tasta.Visible = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
UserInputService.InputBegan:Connect(function(input, procesat)
	if not procesat and input.KeyCode == Enum.KeyCode.M then
		urmatoarea()
	end
end)

aplica(jucator:GetAttribute("StareSunet") or 1)

-- Încă un buton care face același lucru (cel din UI/Principal)
function SunetMeniu.LeagaCopia(copie)
	table.insert(butoane, copie)
	copie.Activated:Connect(urmatoarea)
	copie.Tasta.Visible = buton.Tasta.Visible
	aplica(Sunete.Stare())
end

return SunetMeniu
