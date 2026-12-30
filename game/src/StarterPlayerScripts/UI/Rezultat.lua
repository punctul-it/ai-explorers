-- Ecranul de final al unei lecții, în stilul Punctul IT: fața robotului reacționează,
-- nota apare ca 1–3 „puncte” (punctul din logo) care se aprind pe rând, iar XP-ul numără.
-- E construit în Studio: StarterGui.Rezultat, cu elementele
--   Panou (imagine 9-slice din kitul de UI, cu UIScale „Intrare”),
--   Panou.Interior.Fata (Ochi1, Ochi2, Gura.Arc, GuraO, UIScale „Clipire”),
--   Panou.Interior.Continut.Titlu / Puncte.Punct1..3 (UIScale „Pop”) / Explicatie / XP,
--   Panou.Interior.Continut.Butoane.DinNou / Gata (butoane din kit, cu textul în Eticheta
--   și UIScale „Apasare”)
-- Parantezele din colțuri fac parte din imaginea panoului (art/ui/kit/panou.svg).
-- Fiecare punct are un contur „Lumina” (UIStroke) care se aprinde odată cu el. La 2 sau 3
-- puncte cad confetti în culorile stației (Rezultat.Confetti, cu bucata-șablon „Bucata”).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Scalare = require(script.Parent:WaitForChild("Scalare"))
local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Rezultat")
local panou = gui:WaitForChild("Panou")
local intrare = panou:WaitForChild("Intrare")
local interior = panou:WaitForChild("Interior")
local fata = interior:WaitForChild("Fata")
local continut = interior:WaitForChild("Continut")
local titlu = continut:WaitForChild("Titlu")
local explicatie = continut:WaitForChild("Explicatie")
local xp = continut:WaitForChild("XP")
local puncte = continut:WaitForChild("Puncte")
local butoane = continut:WaitForChild("Butoane")
local TEXT_DIN_NOU = butoane:WaitForChild("DinNou"):WaitForChild("Eticheta").Text

-- Culoarea unui punct aprins și a unuia stins se iau din Studio (primul e aprins, ultimul stins)
local CULOARE_APRINS = puncte:WaitForChild("Punct1").BackgroundColor3
local CULOARE_STINS = puncte:WaitForChild("Punct3").BackgroundColor3
local OCHI = fata:WaitForChild("Ochi1").Size
local stratConfetti = gui:WaitForChild("Confetti")
local bucata = stratConfetti:WaitForChild("Bucata")

-- culorile stației: cyan, galben, verde, roz, mov (ca neonul din săli)
local CULORI_CONFETTI = {
	Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 211, 77), Color3.fromRGB(61, 220, 132),
	Color3.fromRGB(255, 95, 160), Color3.fromRGB(150, 110, 220),
}

gui.Enabled = false

local Rezultat = {}

local actiuni = {} -- { DinNou = function, Gata = function }
local afisare = 0 -- crește la fiecare afișare, ca animațiile vechi să se oprească singure

local function tween(obiect, durata, proprietati, stil)
	local t = TweenService:Create(obiect, TweenInfo.new(durata, stil or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), proprietati)
	t:Play()
	return t
end

-- Confetti: „cate” bucăți pornesc de sus, la întâmplare, și cad rotindu-se; se șterg singure
local function confetti(cate)
	for _ = 1, cate do
		local b = bucata:Clone()
		b.BackgroundColor3 = CULORI_CONFETTI[math.random(#CULORI_CONFETTI)]
		b.Size = UDim2.fromOffset(math.random(7, 12), math.random(12, 18))
		b.Position = UDim2.new(math.random(), 0, -0.05 - math.random() * 0.25, 0)
		b.Rotation = math.random(0, 360)
		b.Visible = true
		b.Parent = stratConfetti
		local durata = 1.6 + math.random() * 1.2
		local x = b.Position.X.Scale + (math.random() - 0.5) * 0.25
		TweenService:Create(b, TweenInfo.new(durata, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(x, 0, 1.08, 0),
			Rotation = b.Rotation + math.random(-540, 540),
		}):Play()
		task.delay(durata, function()
			b:Destroy()
		end)
	end
end

-- Expresiile feței, ca în desenele Punctul IT: zâmbet, „o” de surpriză, tristețe
local function expresie(nume)
	local gura, arc, o = fata.Gura, fata.Gura.Arc, fata.GuraO
	gura.Visible = nume ~= "Surprins"
	o.Visible = nume == "Surprins"
	-- Arcul e o elipsă tăiată: jumătatea de jos = zâmbet, jumătatea de sus = gură tristă
	arc.Position = if nume == "Trist" then UDim2.fromOffset(0, 2) else UDim2.fromOffset(0, -arc.Size.Y.Offset + gura.Size.Y.Offset - 2)
	for i, ochi in { fata.Ochi1, fata.Ochi2 } do
		ochi.Size = if nume == "Trist" then UDim2.fromOffset(OCHI.X.Offset, OCHI.Y.Offset * 0.7) else OCHI
		ochi.Rotation = if nume == "Trist" then (if i == 1 then -12 else 12) else 0
	end
end

local function clipeste(id)
	task.spawn(function()
		while afisare == id and gui.Enabled do
			task.wait(2 + math.random() * 2)
			if afisare ~= id then
				return
			end
			for _, ochi in { fata.Ochi1, fata.Ochi2 } do
				tween(ochi, 0.08, { Size = UDim2.fromOffset(ochi.Size.X.Offset, 3) })
			end
			task.wait(0.1)
			for _, ochi in { fata.Ochi1, fata.Ochi2 } do
				tween(ochi, 0.08, { Size = UDim2.fromOffset(ochi.Size.X.Offset, OCHI.Y.Offset * (if ochi.Rotation ~= 0 then 0.7 else 1)) })
			end
		end
	end)
end

for _, nume in { "DinNou", "Gata" } do
	local buton = butoane:WaitForChild(nume)
	local scala = buton:WaitForChild("Apasare")
	buton.MouseButton1Down:Connect(function()
		tween(scala, 0.08, { Scale = 0.94 })
	end)
	buton.MouseButton1Up:Connect(function()
		tween(scala, 0.12, { Scale = 1 })
	end)
	buton.MouseLeave:Connect(function()
		tween(scala, 0.12, { Scale = 1 })
	end)
	buton.Activated:Connect(function()
		local actiune = actiuni[nume]
		if actiune then
			Rezultat.Ascunde()
			actiune()
		end
	end)
end

-- acuratete (0–1) alege expresia și câte puncte se aprind; minimum unul, fără penalizări
-- optiuni (opțional): { Puncte = 1..3 dat direct de mecanică, TextDinNou = alt text pe primul buton,
--   Deblocat = „Piesă nouă în Atelier: …” (rând auriu sub explicație) }
function Rezultat.Arata(textTitlu, textExplicatie, puncteXP, noiActiuni, acuratete, optiuni)
	acuratete = acuratete or 1
	optiuni = optiuni or {}
	afisare += 1
	local id = afisare
	titlu.Text = textTitlu
	if optiuni.Deblocat then
		-- RichText doar când e nevoie de culoare; textul de la server e „scăpat”, ca un
		-- „<” dintr-o explicație să nu strice formatarea
		local function scapa(t)
			return (tostring(t):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
		end
		explicatie.RichText = true
		explicatie.Text = ('%s\n<font color="#FFD34D"><b>%s</b></font>'):format(
			scapa(textExplicatie or ""), scapa(optiuni.Deblocat))
	else
		explicatie.RichText = false
		explicatie.Text = textExplicatie
	end
	actiuni = noiActiuni
	butoane.DinNou.Eticheta.Text = optiuni.TextDinNou or TEXT_DIN_NOU

	local aprinse = optiuni.Puncte or (if acuratete >= 0.99 then 3 elseif acuratete >= 0.5 then 2 else 1)
	expresie(if optiuni.Puncte then (if aprinse >= 2 then "Fericit" else "Trist")
		elseif acuratete >= 0.99 then "Fericit" elseif acuratete >= 0.5 then "Surprins" else "Trist")
	for i = 1, 3 do
		local p = puncte["Punct" .. i]
		p.BackgroundColor3 = CULOARE_STINS
		p.Pop.Scale = 1
		p.Lumina.Transparency = 1
	end
	xp.Text = "+0 XP"

	-- Panoul apare cu un mic „pop” (până la scara ecranului, mai mare pe PC).
	-- Panoul se lungește după text; pe un telefon mic, o explicație lungă l-ar împinge
	-- afară din ecran, cu tot cu butoane. Așa că după ce își calculează înălțimea, dacă nu
	-- încape, îl micșorăm cât să încapă (cu 16 px loc sus și jos).
	gui.Enabled = true
	local scara = Scalare.Incape(panou, intrare)
	if afisare ~= id then
		return
	end
	intrare.Scale = 0.85 * scara
	tween(intrare, 0.35, { Scale = scara }, Enum.EasingStyle.Back)

	task.spawn(function()
		task.wait(0.3)
		-- Punctele se aprind pe rând
		for i = 1, aprinse do
			if afisare ~= id then
				return
			end
			local p = puncte["Punct" .. i]
			p.BackgroundColor3 = CULOARE_APRINS
			p.Lumina.Color = CULOARE_APRINS
			p.Lumina.Transparency = 0.1
			tween(p.Lumina, 0.6, { Transparency = 0.55 })
			p.Pop.Scale = 1.6
			tween(p.Pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			Sunete.Nota(({ 1, 1.26, 1.5 })[i]) -- fiecare punct, o notă mai sus (do-mi-sol)
			task.wait(0.24)
		end
		-- la 3 puncte, o ploaie de confetti; la 2, câteva
		if afisare == id and aprinse >= 2 then
			confetti(if aprinse == 3 then 70 else 25)
		end
		-- XP-ul numără până la valoarea finală, cu un „prrrr” care urcă
		local t0 = os.clock()
		local ultimulTic = 0
		while afisare == id and os.clock() - t0 < 0.6 do
			local f = (os.clock() - t0) / 0.6
			xp.Text = ("+%d XP"):format(math.floor(puncteXP * f))
			if os.clock() - ultimulTic > 0.035 then
				ultimulTic = os.clock()
				Sunete.Tic(1.1 + f * 0.9)
			end
			task.wait()
		end
		if afisare == id then
			xp.Text = ("+%d XP"):format(puncteXP)
			-- XP-ul face un mic „pop” când ajunge la valoarea finală
			local popXP = xp:FindFirstChild("PopXP") or Instance.new("UIScale")
			if not popXP.Parent and not xp:FindFirstChildOfClass("UIScale") then
				popXP.Name = "PopXP"
				popXP.Parent = xp
			end
			if popXP.Parent then
				popXP.Scale = 1.25
				tween(popXP, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end
	end)
	clipeste(id)
end

function Rezultat.Ascunde()
	afisare += 1
	local id = afisare
	actiuni = {}
	if not gui.Enabled then
		return
	end
	-- iese cu o micșorare scurtă (0,15 s), nu dispare dintr-odată
	local iesire = tween(intrare, 0.15, { Scale = intrare.Scale * 0.85 }, Enum.EasingStyle.Quad)
	iesire.Completed:Once(function()
		if afisare == id then -- între timp nu s-a deschis din nou
			gui.Enabled = false
		end
	end)
end

return Rezultat
