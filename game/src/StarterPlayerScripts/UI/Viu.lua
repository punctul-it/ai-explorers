-- Butoane „vii”: ca jocul să se simtă mai viu, fiecare buton din interfață reacționează
-- la atingere. Când îl apeși se strânge puțin, iar când îl lași sare înapoi cu un mic arc;
-- pe PC crește puțin când treci cu mouse-ul peste el.
-- Tot de aici vine „pop”-ul cu care apar pe rând elementele unei liste (Viu.Apar): lista de
-- sub „⋯”, emote-urile, cardurile din Dex.
-- Fiecare buton primește la prima atingere un UIScale numit „Viu”. Un element poate avea un
-- singur UIScale, așa că butoanele care au deja altul (de exemplu „Scalare”, de la UI/Scalare,
-- sau cel al unei ferestre) sunt lăsate cum sunt. Butoanele foarte mari (cum e „Atingere”,
-- care acoperă tot ecranul în cutscene-uri) nu se strâng: ar mișca tot ecranul.
-- Butoanele dintr-un UIListLayout (filele Atelierului, meniul de sus, semnele din Dex) nu se
-- scalează ele însele: lista s-ar reașeza la fiecare schimbare de mărime, iar filele ar tremura
-- sub mouse. La ele se animă doar Iconita din interior; fără iconiță, rămân nemișcate.

local TweenService = game:GetService("TweenService")

local Viu = {}

local APASAT = 0.92 -- cât de mult se strânge un buton apăsat
local DEASUPRA = 1.05 -- cât crește pe PC când e mouse-ul pe el
local LATIME_MAXIMA = 420 -- peste atâția pixeli, butonul nu se strânge

local legate = setmetatable({}, { __mode = "k" }) -- butoanele deja legate

-- UIScale-ul „Viu” al unui element: îl face dacă lipsește, nil dacă elementul are deja altul
local function scara(obiect)
	local existent = obiect:FindFirstChild("Viu")
	if existent and existent:IsA("UIScale") then
		return existent
	end
	if obiect:FindFirstChildOfClass("UIScale") then
		return nil
	end
	local s = Instance.new("UIScale")
	s.Name = "Viu"
	s.Parent = obiect
	return s
end

local function spre(s, valoare, durata, stil)
	TweenService:Create(s, TweenInfo.new(durata, stil or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = valoare }):Play()
end

-- Ce se animă la un buton: el însuși sau, dacă stă într-o listă, iconița lui (nil = nimic)
local function tinta(b)
	local parinte = b.Parent
	if parinte and parinte:FindFirstChildWhichIsA("UIListLayout") then
		local iconita = b:FindFirstChild("Iconita")
		if iconita and iconita:IsA("GuiObject") and not b:FindFirstChildWhichIsA("UIListLayout") then
			return iconita
		end
		return nil
	end
	return b
end

local function leaga(b)
	if not b:IsA("GuiButton") or b.Name == "Atingere" or legate[b] then
		return
	end
	legate[b] = true
	local apasat, deasupra = false, false
	local function potrivit()
		return b.AbsoluteSize.X <= LATIME_MAXIMA and tinta(b) ~= nil
	end
	b.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) and potrivit() then
			local s = scara(tinta(b))
			if s then
				apasat = true
				spre(s, APASAT, 0.07)
			end
		elseif t == Enum.UserInputType.MouseMovement and potrivit() then
			local s = scara(tinta(b))
			if s and not apasat then
				deasupra = true
				spre(s, DEASUPRA, 0.12)
			end
		end
	end)
	b.InputEnded:Connect(function(input)
		local t = input.UserInputType
		local obiect = tinta(b)
		local s = obiect and obiect:FindFirstChild("Viu")
		if not s then
			return
		end
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			apasat = false
			-- arcul de revenire (Back) face apăsarea să pară elastică
			spre(s, if deasupra then DEASUPRA else 1, 0.25, Enum.EasingStyle.Back)
		elseif t == Enum.UserInputType.MouseMovement then
			deasupra = false
			if not apasat then
				spre(s, 1, 0.15)
			end
		end
	end)
end

-- Leagă toate butoanele din PlayerGui, și pe cele care apar mai târziu
function Viu.Porneste(playerGui)
	for _, b in playerGui:GetDescendants() do
		leaga(b)
	end
	playerGui.DescendantAdded:Connect(leaga)
end

-- Elementele apar pe rând, fiecare cu un mic „pop” (de la 60% la 100%, cu arc).
-- intarziere = după cât timp pornește primul; pas = distanța dintre ele.
function Viu.Apar(obiecte, intarziere, pas)
	for i, o in obiecte do
		local obiect = tinta(o) -- într-o listă: doar iconița, ca lista să nu se reașeze
		local s = obiect and scara(obiect)
		if s then
			s.Scale = 0.6
			task.delay((intarziere or 0) + (i - 1) * (pas or 0.04), function()
				spre(s, 1, 0.25, Enum.EasingStyle.Back)
			end)
		end
	end
end

-- Un puls scurt pe un element ales (crește la 112% și revine cu arc), ca alegerea să se simtă
function Viu.Puls(element)
	local obiect = tinta(element)
	local s = obiect and scara(obiect)
	if s then
		s.Scale = 1.12
		spre(s, 1, 0.3, Enum.EasingStyle.Back)
	end
end

return Viu
