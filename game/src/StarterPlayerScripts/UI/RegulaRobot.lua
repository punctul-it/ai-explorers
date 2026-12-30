-- Panoul „Robotul crede” din Brain Gym: arată pe loc ce a reținut robotul din ascunzătorile
-- copilului (algoritmul Find-S, fișa ALG-BRAIN-FINDS). Trei căsuțe: formă, culoare, mărime.
-- La fiecare ascundere nouă, o trăsătură care s-a schimbat e tăiată cu o linie și devine
-- ORICE: copilul vede cum robotul „uită” ce nu contează. Bifa verde = căsuța e deja ca în
-- regula copilului; semnul portocaliu = robotul crede că asta contează, dar nu e în regulă.
-- La ateliere, copiii nu vedeau ce învață robotul până la final, de asta panoul.
--
-- Construit în Studio: StarterGui.RegulaRobot (ScreenGui), cu Panou.Titlu, Panou.Regula
-- și Panou.Casuta1..3, fiecare cu Nume, Valoare (cu UIScale „Pop” și linia „Taiat”),
-- Stare (bulina cu ✓ sau !) și conturul UIStroke „Contur”.
-- Datele căsuțelor vin de la server (Mecanici/GasesteMa.Casute).
-- La nivelul „Harta de căldură” (creierul Bayes, fișa ALG-BRAIN-BAYES) același panou arată
-- „ROBOTUL BĂNUIEȘTE”: primele 3 reguli, fiecare cu procentul ei (RegulaRobot.ArataReguli).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("RegulaRobot")
local panou = gui:WaitForChild("Panou")
local regula = panou:WaitForChild("Regula")

local ALB = Color3.fromHex("f0f4fa")
local STINS = Color3.fromHex("8fa3c0") -- ORICE și „?”
local VERDE = Color3.fromHex("3ddc84")
local PORTOCALIU = Color3.fromHex("ffa53d")
local CONTUR = Color3.fromHex("2a3d5c")

local TAIE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)

local RegulaRobot = {}

local afisate = {} -- [i] = valoarea arătată acum în căsuța i, ca să știm ce s-a schimbat
local versiune = 0 -- o actualizare nouă oprește animațiile celei vechi

local function casuta(i)
	return panou:WaitForChild("Casuta" .. i)
end

-- Bulina și conturul căsuței, după cât de aproape e de regula copilului
local function stare(c, date)
	local bulina, contur = c.Stare, c.Contur
	if date.Bine == nil or date.Valoare == "?" then
		bulina.Visible = false
		contur.Color = CONTUR
		return
	end
	bulina.Visible = true
	bulina.Text = if date.Bine then "✓" else "!"
	bulina.BackgroundColor3 = if date.Bine then VERDE else PORTOCALIU
	contur.Color = if date.Bine then VERDE else PORTOCALIU
end

local function scrie(c, date)
	c.Valoare.Text = date.Valoare
	c.Valoare.TextColor3 = if date.Orice or date.Valoare == "?" then STINS else ALB
	c.Valoare.Taiat.Visible = false
	stare(c, date)
end

-- Arată panoul cu căsuțele date, fără animație. textRegula: „butoaie” (nil = fără rând)
local titlu = panou:WaitForChild("Titlu")
local NUME_CASUTE = { "FORMĂ", "CULOARE", "MĂRIME" }
-- fontul etichetelor din Studio (Michroma) și cel pentru procente (Titillium)
local FONT_NUME = casuta(1).Nume.FontFace
local MARIME_NUME = casuta(1).Nume.TextSize
local FONT_PROCENT = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)

function RegulaRobot.Arata(casute, textRegula)
	versiune += 1
	titlu.Text = "ROBOTUL CREDE"
	for i = 1, 3 do
		casuta(i).Nume.Text = NUME_CASUTE[i]
		casuta(i).Nume.FontFace = FONT_NUME
		casuta(i).Nume.TextSize = MARIME_NUME
		casuta(i).Valoare.TextWrapped = false
	end
	for i, date in casute do
		scrie(casuta(i), date)
		afisate[i] = date.Valoare
	end
	regula.Visible = textRegula ~= nil
	regula.Text = if textRegula then ("Regula ta: %s"):format(textRegula) else ""
	gui.Enabled = true
end

-- Schimbă căsuțele: ce devine ORICE e tăiat întâi cu o linie roșie; o valoare nouă „sare”.
function RegulaRobot.Actualizeaza(casute)
	versiune += 1
	local acum = versiune
	for i, date in casute do
		local c = casuta(i)
		local inainte = afisate[i]
		afisate[i] = date.Valoare
		if date.Orice and inainte and inainte ~= "?" and inainte ~= "ORICE" then
			-- tăiat, apoi ORICE
			local linie = c.Valoare.Taiat
			linie.Size = UDim2.new(0, 0, 0, 3)
			linie.Visible = true
			TweenService:Create(linie, TAIE, { Size = UDim2.new(0, c.Valoare.TextBounds.X, 0, 3) }):Play()
			task.delay(0.6, function()
				if versiune == acum then
					scrie(c, date)
					TweenService:Create(c.Valoare.Pop, POP, { Scale = 1.25 }):Play()
				end
			end)
		elseif date.Valoare ~= inainte then
			scrie(c, date)
			TweenService:Create(c.Valoare.Pop, POP, { Scale = 1.25 }):Play()
		else
			scrie(c, date)
		end
	end
	gui.Enabled = true
end

-- Bayes: top = { { Text = "butoaie verzi mari", P = 0.31 }, ... } (cel mult 3); textRegula
-- = regula copilului. Procentul stă în locul numelui căsuței, regula în locul valorii.
function RegulaRobot.ArataReguli(top, textRegula)
	versiune += 1
	titlu.Text = "ROBOTUL BĂNUIEȘTE"
	for i = 1, 3 do
		local c = casuta(i)
		local r = top[i]
		c.Nume.Text = if r then ("%d%%"):format(math.floor(r.P * 100 + 0.5)) else ""
		c.Nume.FontFace = FONT_PROCENT -- în Michroma „%” arată ca „°/o”
		c.Nume.TextSize = 15
		c.Valoare.TextWrapped = true
		c.Valoare.Text = if r then r.Text else "?"
		c.Valoare.TextColor3 = if r then ALB else STINS
		c.Stare.Visible = false
		c.Contur.Color = if i == 1 and r then Color3.fromHex("ffa53d") else CONTUR
	end
	regula.Visible = textRegula ~= nil
	regula.Text = if textRegula then ("Regula ta: %s"):format(textRegula) else ""
	gui.Enabled = true
end

function RegulaRobot.Ascunde()
	versiune += 1
	gui.Enabled = false
	table.clear(afisate)
end

return RegulaRobot
