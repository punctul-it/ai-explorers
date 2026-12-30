-- Așezarea panourilor lecției, ca să nu se acopere între ele pe niciun ecran.
--
-- În unele lecții, în stânga stă un panou cu ce știe robotul (Curba de învățare, Robotul
-- crede, Păcălește-l...), sus panoul lecției (Lectie.Sarcina), iar jos editorul (Program)
-- sau butoanele de marcat (Marcheaza), sacul din Scan Lab și butonul TESTEAZĂ.
-- Verificarea pe telefoane și tablete (10 dec 2026) a găsit trei suprapuneri:
--   1. pe telefon, panoul din stânga ajungea peste editor (de ex. peste „Exemplu roșu”):
--      editorul, butoanele de marcat, sacul și TESTEAZĂ / CONTINUĂ se mută spre dreapta,
--      lângă panou (doar pe telefon; pe PC încap);
--   2. pe toate ecranele, TESTEAZĂ urca peste marginea de jos a sacului: sacul stă acum
--      mereu deasupra lui (și când interfața e mărită pe PC);
--   3. un panou lat din stânga (Păcălește-l, 330 px) intra sub panoul de sus când acesta
--      avea trei rânduri: panoul de sus se mută spre dreapta cât e nevoie;
--   4. pe PC (interfața mărită de până la 1,6 ori), eticheta TEST / ÎNVAȚĂ crește în jos și
--      intra în panourile din stânga: panourile coboară sub ea;
--   5. pe telefon, butoanele Roblox din stânga sus (logo, meniu, chat, voce) acopereau
--      colțul panoului de sus: panoul se mută spre dreapta până iese de sub ele;
--   6. butonul SARI TUTORIALUL (dreapta sus) intra peste panoul de sus și peste X-ul lui:
--      coboară sub panou când s-ar atinge.
-- Editorul poate fi și micșorat pe telefon (ScaraTelefon, vezi Scalare): aici lățimea lui
-- se împarte la cât e micșorat, ca să umple tot locul rămas pe ecran (doar înălțimea scade).
--
-- Contract de nume (StarterGui): panourile din stânga sunt „Panou” în ScreenGui-urile din
-- PANOURI_STANGA; editorul e Program.Bara, butoanele de marcat Marcheaza.Butoane, sacul
-- Sac.Bara, panoul de sus Lectie.Sarcina (cu X-ul Lectie.Sarcina.Inchide), butoanele de jos
-- Lectie.Testeaza și Lectie.Continua, eticheta etapei Lectie.Etapa, butonul SariTutorial.Sari.
-- Toate pozițiile se compară în AbsolutePosition (aceeași origine în toate ScreenGui-urile,
-- sub bara de sus, și cu IgnoreGuiInset); bara Roblox e în GuiService.TopbarInset. Pozițiile din Studio
-- sunt punctul de plecare.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Scalare = require(script.Parent:WaitForChild("Scalare"))

local PANOURI_STANGA = {
	"RegulaRobot", "TablaCurbe", "Termometru", "VotTurnuri", "CuvinteZid",
	"TablaZid", "ArboreRobot", "IndiciiBayes", "Pacaleste",
}
local FERESTRE = { "Card", "Rezultat", "Dex", "Statistici", "Feedback", "Oferta", "Atelier" }
local SPATIU = 8 -- pixeli între panouri
local MARGINE = 12 -- pixeli de la marginea ecranului
local COMENZI_ROBLOX = 92 -- cât ocupă pe telefon joystick-ul (stânga) și săritura (dreapta)
local VERIFICARE = 0.2 -- secunde între verificări (ieftin: doar câteva proprietăți)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local AsezarePanouri = {}

-- Panoul vizibil din stânga: marginea lui dreaptă și cea de sus, pe ecran (nil dacă nu e)
local function panouStanga()
	local dreapta, sus
	for _, nume in PANOURI_STANGA do
		local ecran = playerGui:FindFirstChild(nume)
		local panou = ecran and ecran.Enabled and ecran:FindFirstChild("Panou")
		if panou and panou.Visible then
			dreapta = math.max(dreapta or 0, panou.AbsolutePosition.X + panou.AbsoluteSize.X)
			sus = math.min(sus or math.huge, panou.AbsolutePosition.Y)
		end
	end
	return dreapta, sus
end

-- Un element: ține minte poziția și mărimea din Studio, ca să le poată pune la loc
local function asezabil(ecranNume, elementNume)
	local ecran = playerGui:WaitForChild(ecranNume, 30)
	local element = ecran and ecran:WaitForChild(elementNume, 30)
	if not element then
		return nil
	end
	return { Element = element, Pozitie = element.Position, Marime = element.Size, Cheie = "" }
end

-- Mută elementul cu dx, dy pixeli față de poziția din Studio; cu „factor”, îi schimbă și
-- lățimea (editorul: lățimea din Studio minus „ingustare”, împărțită la micșorarea lui)
local function muta(e, dx, dy, ingustare, factor)
	if not e then
		return
	end
	local cheie = dx .. "/" .. dy .. "/" .. (ingustare or "") .. "/" .. (factor or "")
	if e.Cheie == cheie then
		return
	end
	e.Cheie = cheie
	local p = e.Pozitie
	e.Element.Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy)
	if factor then
		local m = e.Marime
		e.Element.Size = UDim2.new(m.X.Scale / factor, (m.X.Offset - ingustare) / factor, m.Y.Scale, m.Y.Offset)
	end
end

-- Cât e mărit sau micșorat acum un element (UIScale-ul „Scalare” pus de modulul Scalare)
local function scara(e)
	local s = e and e.Element:FindFirstChild("Scalare")
	return if s then s.Scale else 1
end

function AsezarePanouri.Porneste()
	local editor = asezabil("Program", "Bara")
	local marcat = asezabil("Marcheaza", "Butoane")
	local sac = asezabil("Sac", "Bara")
	local testeaza = asezabil("Lectie", "Testeaza")
	local continua = asezabil("Lectie", "Continua")
	local sarcina = asezabil("Lectie", "Sarcina")
	local etapa = asezabil("Lectie", "Etapa")
	local sari = asezabil("SariTutorial", "Sari")
	local dialog = playerGui:WaitForChild("Cutscene"):WaitForChild("Dialog", 30)
	local panouri = {}
	for _, nume in PANOURI_STANGA do
		table.insert(panouri, asezabil(nume, "Panou"))
	end
	local butoaneMeniu = playerGui:WaitForChild("Meniu"):WaitForChild("Butoane")
	local butoaneEmote = playerGui:WaitForChild("Emote"):WaitForChild("Butoane")
	local listaMai = butoaneMeniu:WaitForChild("Mai"):WaitForChild("Lista")
	while true do
		-- 7. pe telefon, butoanele din dreapta (Robot, Stats, Dex, emote-uri) se ascund cât e
		-- deschisă o fereastră: cardul și rezultatul ajungeau peste ele
		local fereastra = false
		if Scalare.Telefon() then
			for _, nume in FERESTRE do
				local ecran = playerGui:FindFirstChild(nume)
				fereastra = fereastra or (ecran ~= nil and ecran.Enabled)
			end
		end
		butoaneMeniu.Visible = not fereastra
		butoaneEmote.Visible = not fereastra and not listaMai.Visible -- lista „...” (MeniuMai) stă în locul lor

		-- 4. panourile din stânga stau sub eticheta etapei (aceeași origine: ambele ScreenGui-uri
		-- ignoră bara de sus, iar panourile au poziția din Studio în pixeli de la colțul de sus)
		if etapa then
			local jos = etapa.Element.AbsolutePosition.Y + etapa.Element.AbsoluteSize.Y + SPATIU
			for _, panou in panouri do
				local susStudio = panou.Element.AbsolutePosition.Y - (panou.Element.Position.Y.Offset - panou.Pozitie.Y.Offset)
				muta(panou, 0, math.max(0, math.ceil(jos - susStudio)))
			end
		end

		local dreapta, sus = panouStanga()

		-- 1. pe telefon, ce e jos se mută lângă panoul din stânga
		local latime = if dreapta and Scalare.Telefon() then dreapta + SPATIU else 0
		if editor then
			muta(editor, latime / 2, 0, latime, Scalare.FactorTelefon(editor.Element))
		end
		muta(marcat, latime / 2, 0)
		muta(continua, latime / 2, 0)

		-- 2. sacul (ancorat jos) stă deasupra butonului TESTEAZĂ, oricât de mare e butonul
		-- Pe telefon, două rânduri acopereau personajul: sacul și TESTEAZĂ stau pe același rând,
		-- între joystick și butonul de săritură, dacă încap
		local peUnRand = false
		if sac and dialog then
			-- sub dialogul lui Dot, sacul se vedea pe jumătate
			sac.Element.Visible = not (Scalare.Telefon() and dialog.Visible and dialog.Parent.Enabled)
		end
		if sac and testeaza and Scalare.Telefon() and testeaza.Element.Visible and sac.Element.Parent.Enabled then
			local s, t = sac.Element, testeaza.Element
			local latSac, latTest = s.AbsoluteSize.X, t.AbsoluteSize.X
			local tot = latSac + SPATIU + latTest
			if tot <= Workspace.CurrentCamera.ViewportSize.X - 2 * COMENZI_ROBLOX then
				peUnRand = true
				-- pozițiile din Studio sunt față de mijlocul de jos al ecranului
				local josTest = testeaza.Pozitie.Y.Offset
				muta(testeaza, tot / 2 - latTest * (1 - t.AnchorPoint.X) - testeaza.Pozitie.X.Offset, 0)
				muta(sac, -tot / 2 + latSac * s.AnchorPoint.X - sac.Pozitie.X.Offset,
					josTest - (t.AbsoluteSize.Y - s.AbsoluteSize.Y) / 2 - sac.Pozitie.Y.Offset)
			end
		end
		if not peUnRand then
			muta(testeaza, latime / 2, 0)
			if sac and testeaza then
				local t = testeaza.Pozitie.Y.Offset - testeaza.Marime.Y.Offset * scara(testeaza)
				muta(sac, latime / 2, math.min(0, t - SPATIU - sac.Pozitie.Y.Offset))
			end
		end

		-- 3. și 5. panoul de sus se mută spre dreapta dacă panoul din stânga ar intra sub el
		-- sau dacă un colț de-al lui e sub butoanele Roblox
		local sarcinaDreapta, sarcinaJos, sarcinaStanga
		if sarcina then
			local el = sarcina.Element
			local mutat = el.Position.X.Offset - sarcina.Pozitie.X.Offset
			local stanga = el.AbsolutePosition.X - mutat
			local x = el:FindFirstChild("Inchide")
			local margineDreapta = (if x then x.AbsolutePosition.X + x.AbsoluteSize.X else el.AbsolutePosition.X + el.AbsoluteSize.X) - mutat
			local jos = el.AbsolutePosition.Y + el.AbsoluteSize.Y
			if x then
				jos = math.max(jos, x.AbsolutePosition.Y + x.AbsoluteSize.Y)
			end
			local nevoie = 0
			if dreapta and el.AbsolutePosition.Y + el.AbsoluteSize.Y > sus and dreapta + SPATIU > stanga then
				nevoie = dreapta + SPATIU - stanga
			end
			local bara = GuiService.TopbarInset
			if el.AbsolutePosition.Y + GuiService:GetGuiInset().Y < bara.Max.Y then
				nevoie = math.max(nevoie, bara.Min.X + SPATIU - stanga)
			end
			local loc = Workspace.CurrentCamera.ViewportSize.X - MARGINE - margineDreapta
			local dx = math.max(0, math.min(nevoie, loc))
			muta(sarcina, dx, 0)
			if el.Visible and el.Parent.Enabled then
				sarcinaStanga, sarcinaDreapta, sarcinaJos = stanga + dx, margineDreapta + dx, jos
			end
		end

		-- 6. SARI TUTORIALUL coboară sub panoul de sus dacă s-ar atinge
		if sari then
			local el = sari.Element
			local susStudio = el.AbsolutePosition.Y - (el.Position.Y.Offset - sari.Pozitie.Y.Offset)
			local dy = 0
			if sarcinaJos and el.AbsolutePosition.X < sarcinaDreapta + SPATIU
				and el.AbsolutePosition.X + el.AbsoluteSize.X > sarcinaStanga - SPATIU then
				dy = math.max(0, math.ceil(sarcinaJos + SPATIU - susStudio))
			end
			muta(sari, 0, dy)
		end

		task.wait(VERIFICARE)
	end
end

return AsezarePanouri
