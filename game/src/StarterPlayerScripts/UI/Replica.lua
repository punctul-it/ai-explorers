-- Ce spune robotul în lecții, pe telefon: un mesaj mic, alb, sub panoul de sus, care dispare
-- singur după cât îi ia unui copil să-l citească.
-- Balonul de deasupra robotului (RobotClient.Spune) are 300 x 76 px și stă unde e robotul pe
-- ecran: pe un telefon acoperea harta, turnurile sau intra sub panoul de sus (pozele lui Vlad
-- de pe telefon, 12 dec 2026). Pe PC și în afara lecțiilor rămâne balonul.
-- Construit în Studio: StarterGui.Replica (ScreenGui), cu Mesaj (Frame alb, cu UISizeConstraint)
-- și Mesaj.Text.

local Players = game:GetService("Players")

local jucator = Players.LocalPlayer
local playerGui = jucator:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("Replica", 10)
local mesaj = gui and gui:WaitForChild("Mesaj", 10)

local SPATIU = 6 -- pixeli sub panoul de sus
local DURATA_MINIMA, DURATA_LITERA, DURATA_MAXIMA = 1.8, 0.05, 5 -- secunde

local Replica = {}

local generatie = 0

if gui then
	gui.Enabled = false
end

-- Sub panoul de sus (Lectie.Sarcina) dacă se vede, altfel sus la mijloc
local function aseaza()
	local lectie = playerGui:FindFirstChild("Lectie")
	local sarcina = lectie and lectie:FindFirstChild("Sarcina")
	if lectie and lectie.Enabled and sarcina and sarcina.Visible then
		local origine = gui.AbsolutePosition
		mesaj.Position = UDim2.fromOffset(
			sarcina.AbsolutePosition.X + sarcina.AbsoluteSize.X / 2 - origine.X,
			sarcina.AbsolutePosition.Y + sarcina.AbsoluteSize.Y + SPATIU - origine.Y)
	else
		mesaj.Position = UDim2.new(0.5, 0, 0, 8)
	end
end

-- Întoarce false dacă ecranul lipsește din place (atunci robotul folosește balonul)
function Replica.Arata(text)
	if not mesaj then
		return false
	end
	generatie += 1
	local eu = generatie
	mesaj.Text.Text = text
	aseaza()
	gui.Enabled = true
	local durata = math.clamp((utf8.len(text) or #text) * DURATA_LITERA + DURATA_MINIMA, 0, DURATA_MAXIMA)
	task.spawn(function()
		local start = os.clock()
		while eu == generatie and os.clock() - start < durata do
			task.wait(0.1)
			aseaza() -- panoul de sus își schimbă înălțimea
		end
		if eu == generatie then
			gui.Enabled = false
		end
	end)
	return true
end

function Replica.Ascunde()
	generatie += 1
	if gui then
		gui.Enabled = false
	end
end

return Replica
