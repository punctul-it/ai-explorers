-- Reacția ecranului la un răspuns: la corect, marginile ecranului clipesc scurt în verde,
-- la greșit în roșu. După 3 răspunsuri corecte la rând apare „COMBO x3!” (apoi x4, x5...)
-- cu câteva note de kalimba, tot mai sus; o greșeală sau ieșirea din lecție îl ia de la 0.
-- Pornește singur: se înscrie în Sunete.LaRaspuns, prin care trec toate jocurile (direct
-- sau prin Comun.Evidentiaza), deci nu trebuie schimbat niciun joc.
-- Unele jocuri arată la final mai multe rezultate deodată (de ex. Găsește-mă): apelurile
-- venite la mai puțin de PAUZA secunde unul de altul se numără o singură dată.
-- Construit în Studio: StarterGui.Reactie, cu Margine (Sus, Jos, Stanga, Dreapta: câte un
-- gradient de la marginea ecranului spre interior) și Combo (TextLabel cu UIScale „Pop”).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))

local jucator = Players.LocalPlayer
local gui = jucator:WaitForChild("PlayerGui"):WaitForChild("Reactie")
local margine = gui:WaitForChild("Margine")
local combo = gui:WaitForChild("Combo")
local pop = combo:WaitForChild("Pop")

local VERDE = Color3.fromRGB(80, 220, 120)
local ROSU = Color3.fromRGB(255, 80, 80)
local PAUZA = 0.3 -- apelurile mai apropiate de atât sunt același răspuns
local PRAG_COMBO = 3

local Reactie = {}

local laRand = 0 -- răspunsuri corecte la rând
local ultimul = 0
local generatieCombo = 0

local function tween(obiect, durata, proprietati, stil, directie)
	local t = TweenService:Create(obiect, TweenInfo.new(durata, stil or Enum.EasingStyle.Quad, directie or Enum.EasingDirection.Out), proprietati)
	t:Play()
	return t
end

-- Marginile clipesc o dată (apar repede, se sting încet)
local function clipeste(culoare, intensitate)
	for _, latura in margine:GetChildren() do
		if latura:IsA("Frame") then
			latura.BackgroundColor3 = culoare
			latura.BackgroundTransparency = 1 - intensitate
			tween(latura, 0.5, { BackgroundTransparency = 1 })
		end
	end
end

local function arataCombo(n)
	generatieCombo += 1
	local eu = generatieCombo
	combo.Text = ("COMBO x%d!"):format(n)
	combo.TextTransparency = 0
	combo.Rotation = if n % 2 == 0 then 3 else -3
	combo.Visible = true
	pop.Scale = 0.4
	tween(pop, 0.35, { Scale = 1 + math.min(n - PRAG_COMBO, 4) * 0.06 }, Enum.EasingStyle.Back)
	tween(combo, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
	Sunete.Combo(n)
	task.delay(1.1, function()
		if eu == generatieCombo then
			tween(combo, 0.3, { TextTransparency = 1 }).Completed:Wait()
			if eu == generatieCombo then
				combo.Visible = false
			end
		end
	end)
end

function Reactie.Raspuns(corect)
	local acum = os.clock()
	if acum - ultimul < PAUZA then
		return
	end
	ultimul = acum
	if corect then
		laRand += 1
		clipeste(VERDE, 0.55)
		if laRand >= PRAG_COMBO then
			arataCombo(laRand)
		end
	else
		laRand = 0
		clipeste(ROSU, 0.45)
	end
end

-- O lecție nouă (sau ieșirea din ea) începe combo-ul de la zero
jucator:GetAttributeChangedSignal("InLectie"):Connect(function()
	laRand = 0
end)

combo.Visible = false
for _, latura in margine:GetChildren() do
	if latura:IsA("Frame") then
		latura.BackgroundTransparency = 1
	end
end
Sunete.LaRaspuns = Reactie.Raspuns

return Reactie
