-- Interfața ocupă cam același procent din ecran pe orice dispozitiv.
-- Ecranele sunt gândite în pixeli pentru un telefon în landscape (iPhone 17 Pro, 749x381 px
-- utili); acolo scara e 1. Pe un monitor 1920x1080 scara crește până la MAXIM, iar pe
-- telefoanele mai mici scade proporțional, până la MINIM: până în 12 dec 2026 nu scădea, și pe
-- un telefon de 700x353 butoanele și panourile ocupau mai mult din ecran decât la reglaj.
-- Fiecare element de pe primul nivel al unui ScreenGui primește un UIScale numit „Scalare”,
-- care îl mărește în jurul punctului lui de ancorare (AnchorPoint), deci rămâne lipit de
-- aceeași margine a ecranului. Panourile mari au UISizeConstraint în Studio: cu scara
-- calculată după înălțime, încap mereu pe ecran.
-- Pe telefon (ecran scund, landscape) unele panouri sunt prea mari: acoperă terenul din
-- lecții. Elementul de pe primul nivel poate avea în Studio atributul „ScaraTelefon”
-- (de ex. 0.72): pe telefon scara lui e înmulțită cu el. Pe PC nu schimbă nimic.
-- Valorile au fost reglate pe iPhone 17 Pro; pe telefoanele mai mici se adaugă micșorarea
-- generală de mai sus, dar în total nu mai puțin decât atributul „ScaraMinima” (ca butoanele
-- din el să rămână de cel puțin 44 px).
-- Alte atribute, tot din Studio:
--   „PastreazaLatimea” (pe elementul de pe primul nivel): micșorat pe telefon, ține aceeași
--     lățime pe ecran, ca textul să aibă loc pe mai puține rânduri (panoul de sus);
--   „FaraMicsorare” (pe un buton din el): butonul rămâne la mărimea lui, ca să fie ușor de
--     atins (X-ul panoului de sus).
-- Un element poate avea un singur UIScale. Panourile care au deja unul pentru animația
-- de intrare („Intrare”) sunt sărite aici: modulul lor înmulțește animația cu Scalare.Factor().

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- Ecranul „de referință” pe care scara e 1 și scara cea mai mare
local REFERINTA = Vector2.new(1120, 560)
local MAXIM = 1.6

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local scara = 1

-- Telefon în landscape: înălțimea ecranului sub atâția pixeli (telefoanele au 340–440,
-- tabletele și monitoarele peste 700)
local INALTIME_TELEFON = 500
local function eTelefon()
	return Workspace.CurrentCamera.ViewportSize.Y < INALTIME_TELEFON
end

-- Ecranul util al telefonului pe care a fost reglată interfața (iPhone 17 Pro) și cât de mult
-- se poate micșora totul pe un telefon mai mic
local TELEFON_REGLAJ = Vector2.new(749, 381)
local MINIM = 0.8
local function factorTelefon(element)
	local factor = element:GetAttribute("ScaraTelefon")
	if not factor or not eTelefon() then
		return 1
	end
	return math.max(factor, (element:GetAttribute("ScaraMinima") or 0) / scara)
end

local function calculeaza()
	local ecran = Workspace.CurrentCamera.ViewportSize
	if eTelefon() then
		return math.clamp(math.min(ecran.X / TELEFON_REGLAJ.X, ecran.Y / TELEFON_REGLAJ.Y), MINIM, 1)
	end
	return math.clamp(math.min(ecran.X / REFERINTA.X, ecran.Y / REFERINTA.Y), 1, MAXIM)
end

-- UITextSizeConstraint limitează textul în pixeli reali, după UIScale: fără asta, textul
-- cu TextScaled ar rămâne mic pe PC. Limita din Studio e păstrată în atributul
-- „MaximOriginal”, ca scara să se poată aplica de mai multe ori (și pe copiile șabloanelor).
local function scaleazaText(limita)
	if not limita:IsA("UITextSizeConstraint") then
		return
	end
	local original = limita:GetAttribute("MaximOriginal")
	if not original then
		original = limita.MaxTextSize
		limita:SetAttribute("MaximOriginal", original)
	end
	limita.MaxTextSize = math.round(original * scara)
end

local legate = {} -- elementele la care ascultăm deja descendenții noi
local latimiOriginale = {} -- lățimea din Studio a elementelor cu „PastreazaLatimea”

-- Butonul cu „FaraMicsorare” primește un UIScale care anulează micșorarea de telefon
local function compenseaza(buton, factor)
	if not buton:IsA("GuiObject") or not buton:GetAttribute("FaraMicsorare") then
		return
	end
	local compensare = buton:FindFirstChild("Compensare")
	if not compensare then
		compensare = Instance.new("UIScale")
		compensare.Name = "Compensare"
		compensare.Parent = buton
	end
	compensare.Scale = 1 / factor
end

local function scaleaza(element)
	if not element:IsA("GuiObject") then
		return
	end
	for _, d in element:GetDescendants() do
		scaleazaText(d)
	end
	if not legate[element] then
		legate[element] = true
		element.DescendantAdded:Connect(scaleazaText)
		element.Destroying:Connect(function()
			legate[element] = nil
			latimiOriginale[element] = nil
		end)
	end
	local uiScale = element:FindFirstChild("Scalare")
	local altul = element:FindFirstChildOfClass("UIScale")
	if altul and altul ~= uiScale then
		return
	end
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Name = "Scalare"
		uiScale.Parent = element
	end
	local telefon = factorTelefon(element)
	-- Fundalurile și elementele pe toată lățimea (Fade, benzile negre, dialogul lui Dot) nu se
	-- micșorează pe telefoanele mici: ar lăsa margini neacoperite
	local general = scara
	if scara < 1 and element.Size.X.Scale >= 1 and not element:GetAttribute("ScaraTelefon") then
		general = 1
	end
	uiScale.Scale = general * telefon
	local total = if eTelefon() then general * telefon else telefon
	for _, d in element:GetDescendants() do
		compenseaza(d, total)
	end
	if element:GetAttribute("PastreazaLatimea") then
		local latime = latimiOriginale[element] or element.Size.X
		latimiOriginale[element] = latime
		element.Size = UDim2.new(latime.Scale / total, latime.Offset / total, element.Size.Y.Scale, element.Size.Y.Offset)
	end
end

local function legaEcranul(ecran)
	if not ecran:IsA("ScreenGui") then
		return
	end
	for _, element in ecran:GetChildren() do
		scaleaza(element)
	end
	ecran.ChildAdded:Connect(scaleaza)
end

local function actualizeaza()
	scara = calculeaza()
	for _, ecran in playerGui:GetChildren() do
		if ecran:IsA("ScreenGui") then
			for _, element in ecran:GetChildren() do
				scaleaza(element)
			end
		end
	end
end

scara = calculeaza()
for _, ecran in playerGui:GetChildren() do
	legaEcranul(ecran)
end
playerGui.ChildAdded:Connect(legaEcranul)
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(actualizeaza)

local Scalare = {}

-- Scara curentă (MINIM–1 pe telefon, până la MAXIM pe monitoare mari)
-- Pentru ferestrele mari (Dex, Stats, Păreri): pe telefon rămân la mărimea din Studio, unde
-- încap pe toate telefoanele verificate, ca butoanele din ele să nu scadă sub 44 px
function Scalare.FactorFereastra()
	return math.max(1, scara)
end

function Scalare.Factor()
	return scara
end

-- Pregătește o fereastră care se lungește după text (cardul, rezultatul, întrebarea „Începe?”):
-- întoarce scara la care încape pe ecran și înălțimea ei fără scară. Măsurarea durează două
-- cadre (AutomaticSize) și se face în afara ecranului: altfel fereastra clipea o dată la
-- mărimea întreagă, înainte de animația de apariție (văzut de Vlad, 12 dec 2026).
local MARGINE_FEREASTRA = 16 -- pixeli liberi în total, sus și jos
local pozitiiFerestre = {}
function Scalare.Incape(panou, intrare)
	local pozitie = pozitiiFerestre[panou] or panou.Position
	pozitiiFerestre[panou] = pozitie
	intrare.Scale = scara
	panou.Position = UDim2.fromOffset(-5000, -5000)
	task.wait()
	task.wait()
	local inaltime = panou.AbsoluteSize.Y / math.max(intrare.Scale, 0.01)
	panou.Position = pozitie
	local loc = Workspace.CurrentCamera.ViewportSize.Y - MARGINE_FEREASTRA
	local final = math.min(scara, loc / math.max(inaltime, 1))
	intrare:SetAttribute("Final", final) -- pentru TexteFixe
	return final, inaltime
end

-- Ecran de telefon în landscape (scund): acolo panourile și camera lecțiilor se așază altfel
function Scalare.Telefon()
	return eTelefon()
end

-- Cât e micșorat pe telefon un element de pe primul nivel (1 pe PC sau fără ScaraTelefon)
function Scalare.FactorTelefon(element)
	return factorTelefon(element) * (if eTelefon() then scara else 1)
end

-- Pe telefon, butoanele Roblox din stânga sus (logo, meniu, chat, voce; zona lor e în
-- GuiService.TopbarInset) stau peste colțul panourilor mari centrate (AI Dex, Păreri, Stats).
-- Verificat pe Galaxy A06 (10 dec 2026): semnul SCAN LAB din Dex era chiar sub meniul Roblox.
-- Panoul (centrat, într-un ScreenGui cu IgnoreGuiInset) se așază:
--   - implicit sub butoane: aceeași lățime, mai scund, de la bară până jos;
--   - cu spreDreapta, în dreapta lor: pe toată înălțimea, mai îngust (pentru panourile care nu
--     se derulează, ca Stats).
-- Pe PC pune la loc mărimea și poziția din Studio. Întoarce true dacă a schimbat ceva.
local originale = {}
function Scalare.SubBaraRoblox(panou, spreDreapta)
	local o = originale[panou] or { Size = panou.Size, Position = panou.Position }
	originale[panou] = o
	panou.Size, panou.Position = o.Size, o.Position
	if not eTelefon() then
		return false
	end
	local bara = GuiService.TopbarInset
	local SPATIU = 8
	if spreDreapta then
		local latime = Workspace.CurrentCamera.ViewportSize.X - bara.Min.X - 2 * SPATIU
		panou.Size = UDim2.new(0, latime, 1, -2 * SPATIU) -- panourile astea au scara 1 (FactorFereastra)
		panou.Position = UDim2.new(0, bara.Min.X + SPATIU + latime * panou.AnchorPoint.X, 0.5, 0)
	else
		local sus = bara.Max.Y + 4
		panou.Size = UDim2.new(o.Size.X.Scale, o.Size.X.Offset, 1, -(sus + SPATIU))
		panou.Position = UDim2.new(o.Position.X.Scale, o.Position.X.Offset, 0.5, (sus - SPATIU) / 2)
	end
	return true
end

return Scalare
