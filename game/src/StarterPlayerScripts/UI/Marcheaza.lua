-- Butoanele „PĂCĂLEALĂ” și „BUN” din „Zidul care învață” (Shield Base, nivelul 7, fișa
-- ALG-SHIELD-NB): copilul spune ce e mesajul de pe bandă, iar zidul învață din eticheta lui.
-- Jos la mijloc, mari (78 px), ca să se apese ușor pe telefon.
--
-- Construit în Studio: StarterGui.Marcheaza (ScreenGui), cu Butoane (Frame cu UIListLayout
-- și UIScale „Scara”) și în el Pacaleala și Bun (butoanele din kit, cu textul în Eticheta).

local Players = game:GetService("Players")

local Scalare = require(script.Parent:WaitForChild("Scalare"))

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Marcheaza")
local butoane = gui:WaitForChild("Butoane")
local scara = butoane:WaitForChild("Scara")

gui.Enabled = false

local Marcheaza = {}

local laAlegere = nil -- function(pacaleala), pusă de Arata; se cheamă o singură dată

local function alege(pacaleala)
	local f = laAlegere
	if f then
		laAlegere = nil
		gui.Enabled = false
		f(pacaleala)
	end
end

butoane:WaitForChild("Pacaleala").Activated:Connect(function()
	alege(true)
end)
butoane:WaitForChild("Bun").Activated:Connect(function()
	alege(false)
end)

-- functie(pacaleala) primește true (PĂCĂLEALĂ) sau false (BUN)
function Marcheaza.Arata(functie)
	laAlegere = functie
	scara.Scale = Scalare.Factor() -- mai mare pe PC
	gui.Enabled = true
end

function Marcheaza.Ascunde()
	laAlegere = nil
	gui.Enabled = false
end

return Marcheaza
