-- Ecranul lecției în curs. E construit în Studio: StarterGui.Lectie, cu elementele
--   Sarcina (cadrul din kitul de UI), Sarcina.Continut.Text, Sarcina.Continut.Progres,
--   Sarcina.Inchide, Testeaza, Continua (butoane din kit, cu textul fix în Eticheta),
--   Etapa (eticheta de sus: ÎNVAȚĂ sau TEST, cu Text și culorile în atributele
--   CuloareInvata / CuloareTest)

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))
local Scalare = require(script.Parent:WaitForChild("Scalare"))
local Viu = require(script.Parent:WaitForChild("Viu"))

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Lectie")
local sarcina = gui:WaitForChild("Sarcina")
local continut = sarcina:WaitForChild("Continut")
local text = continut:WaitForChild("Text")
local progres = continut:WaitForChild("Progres")
local butonInchide = sarcina:WaitForChild("Inchide")
local butonTest = gui:WaitForChild("Testeaza")
local butonContinua = gui:WaitForChild("Continua")
local etapa = gui:WaitForChild("Etapa")

gui.Enabled = false
etapa.Visible = false

local Lectie = {}

local actiuni = {} -- { Inchide = function, Test = function } pentru lecția curentă
local laContinua = nil

butonInchide.Activated:Connect(function()
	if actiuni.Inchide then
		actiuni.Inchide()
	end
end)
butonTest.Activated:Connect(function()
	if actiuni.Test and butonTest.Visible then
		butonTest.Visible = false
		actiuni.Test()
	end
end)
butonContinua.Activated:Connect(function()
	local actiune = laContinua
	if actiune and butonContinua.Visible then
		butonContinua.Visible = false
		laContinua = nil
		actiune()
	end
end)

-- „Reset” din meniul Roblox e oprit cât e deschisă o lecție: la atelierul din 14 noiembrie
-- un copil a raportat „bug din cauză că îți poți da reset în minigame” (personajul apare
-- la început, iar lecția rămâne pe jumătate). În afara lecțiilor merge, ca un copil blocat
-- pe hartă să se poată debloca. SetCore poate eșua cât se încarcă interfața Roblox.
local function resetPermis(permis)
	task.spawn(function()
		for _ = 1, 10 do
			if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", permis) then
				return
			end
			task.wait(0.5)
		end
	end)
end

-- Mecanicile scriu „Nivelul n: Titlu. Situație”; la titlurile care se termină cu ? sau !
-- (de ex. „Care măr?”) ieșea „?.”. Scoatem punctul de prisos.
local function curataPunctuatia(mesaj)
	return (mesaj:gsub("([%?!])%. ", "%1 "))
end

-- Pe telefon, marginile panoului sunt mai mici: butonul X (44 px) și spațiile din Studio îl
-- făceau cu o treime mai înalt decât textul din el
if Scalare.Telefon() then
	local spatiu = sarcina:WaitForChild("UIPadding")
	spatiu.PaddingTop, spatiu.PaddingBottom = UDim.new(0, 14), UDim.new(0, 30)
	local paddingVechi = spatiu.PaddingRight.Offset
	spatiu.PaddingRight = UDim.new(0, 52) -- textul se oprește înainte de X, care intră în panou
	local x = sarcina:WaitForChild("Inchide")
	x.Position = UDim2.new(x.Position.X.Scale, x.Position.X.Offset + 52 - paddingVechi, 0, -14)
end

-- Pe telefon, situația nivelului („Nivelul 3/9: Culorile păcălesc. Atenție, multe lucruri...”)
-- are până la patru rânduri și acoperea terenul cât dura nivelul. O lăsăm cât se citește, apoi
-- rămâne doar titlul; o atingere pe panou o arată din nou. Celelalte texte (instrucțiuni
-- scurte, mesajele de pe bandă) nu se strâng.
local CITIRE_MINIMA, CITIRE_LITERA = 3, 0.055 -- secunde
local intreg = "" -- textul întreg, cât panoul e strâns sau se citește
local generatieText = 0

local function scrieText(mesaj)
	generatieText += 1
	local eu = generatieText
	intreg = curataPunctuatia(mesaj)
	text.Text = intreg
	local titlu = intreg:match("^(Nivelul %d+/%d+: [^%.%?!]+[%?!]?)")
	if not titlu or not Scalare.Telefon() then
		return
	end
	task.delay(CITIRE_MINIMA + CITIRE_LITERA * (utf8.len(intreg) or #intreg), function()
		if eu == generatieText then
			text.Text = titlu .. " ▾"
		end
	end)
end

sarcina.InputBegan:Connect(function(intrare)
	if (intrare.UserInputType == Enum.UserInputType.Touch or intrare.UserInputType == Enum.UserInputType.MouseButton1)
		and text.Text ~= intreg then
		scrieText(intreg)
	end
end)

function Lectie.Arata(situatie, noiActiuni)
	resetPermis(false)
	actiuni = noiActiuni
	scrieText(situatie)
	progres.Text = ""
	butonTest.Visible = false
	butonContinua.Visible = false
	laContinua = nil
	gui.Enabled = true
	Sunete.Muzica(true) -- muzica liniștită ține cât e deschisă lecția
end

function Lectie.Progres(mesaj)
	progres.Text = mesaj
end

-- Schimbă textul principal (de ex. afirmația curentă, în locul situației de la început)
function Lectie.Text(mesaj)
	scrieText(mesaj)
end

-- Eticheta de sus spune în ce etapă e copilul: "Invata" (fără punctaj), "Test" (cu
-- punctaj) sau nil (ascunsă). Așa știe mereu când învață și când e testat.
-- Odată cu eticheta se schimbă și ritmul muzicii (Sunete.Ritm), iar eticheta face un „pop”.
function Lectie.Etapa(nume)
	etapa.Visible = nume ~= nil
	if nume then
		etapa.Text.Text = if nume == "Invata" then "ÎNVAȚĂ" else "TEST"
		etapa.BackgroundColor3 = etapa:GetAttribute("Culoare" .. nume) or etapa.BackgroundColor3
		Viu.Puls(etapa)
	end
	Sunete.Ritm(nume)
end

function Lectie.ArataTest(vizibil)
	butonTest.Visible = vizibil
end

-- Arată „Mai departe” și așteaptă să fie apăsat. Întoarce false dacă lecția s-a
-- închis între timp (ecranul a fost ascuns).
function Lectie.AsteaptaContinua()
	local apasat = Instance.new("BindableEvent")
	laContinua = function()
		apasat:Fire(true)
	end
	butonContinua.Visible = true
	local ascuns = gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not gui.Enabled then
			apasat:Fire(false)
		end
	end)
	local rezultat = apasat.Event:Wait()
	ascuns:Disconnect()
	apasat:Destroy()
	return rezultat
end

-- Ascunde doar panoul de sus, cât lecția încă rulează (de ex. cât robotul își spune
-- comenzile): Reset rămâne oprit și muzica merge mai departe. (Lectie.Ascunde, la final,
-- repornește Reset; în mijlocul nivelului, un Reset scotea copilul din sală și oprea lecția.)
function Lectie.AscundePanoul()
	gui.Enabled = false
	etapa.Visible = false
end

function Lectie.Ascunde()
	resetPermis(true)
	gui.Enabled = false
	etapa.Visible = false
	butonContinua.Visible = false
	laContinua = nil
	actiuni = {}
	Sunete.Muzica(false)
end

return Lectie
