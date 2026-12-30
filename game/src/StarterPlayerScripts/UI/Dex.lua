-- AI Dex: colecția de concepte ale copilului (cardurile din Shared/Carduri), ca o carte cu
-- câte un capitol pe sală. Sus are semne de carte în culoarea fiecărei sări; pagina din
-- stânga arată cardurile capitolului (cele descoperite ca abțibilduri colorate, celelalte
-- ca siluete cu „?”), iar pagina din dreapta cardul ales: termenul, explicația, un exemplu
-- din viața reală și ce a făcut copilul în joc când l-a primit. La schimbarea capitolului
-- se întoarce o foaie.
-- La deschidere, cartea apare închisă în mijloc (coperta cu „AI DEX” și un luciu care trece
-- peste ea), coperta se rabate, pagina din stânga se desface dinspre cotor, semnele de carte
-- ies din spatele cărții, iar cardurile „sar” pe rând în pagină.
-- Cardurile primite vin de la server ca atribut pe jucător („Carduri”, JSON; vezi
-- Services/CarduriService). Se deschide din butonul „DEX” (Meniu.Butoane.Dex) sau cu tasta C;
-- pe PC, săgețile stânga/dreapta schimbă capitolul.
-- E construit în Studio: StarterGui.Dex, cu
--   Panou (UIScale „Intrare”), Panou.Inchide,
--   Panou.Semne: SablonSemn (Eticheta) = semnul de carte al unei săli,
--   Panou.CopertaFata: Titlu, Sub, Puncte, Contor, UIGradient „Luciu” (coperta cărții închise),
--   Panou.Carte: CanvasGroup cu UIGradient „Masca”; Coperta stă în el doar cât se deschide
--     cartea (masca ascunde pagina din stânga până se desface),
--   Panou.Coperta: PaginaStanga, PaginaDreapta, Cotor, Umbra (umbra foii pe pagina de dedesubt),
--     Foaie (foaia care se întoarce, cu Linii și UIGradient „Umbrire”),
--   PaginaStanga: Capitol, Progres, Linie, Total, NrPagina și Lista (ScrollingFrame cu
--     UIGridLayout și SablonCelula: Nume, Lacat = „?”, Baza = steluța conceptelor de bază,
--     UIStroke „Contur”),
--   PaginaDreapta: NrPagina și Card (CanvasGroup, ca să apară lin) cu Dreapta:
--     Zona, Nume, Fraza, Exemplu.Text, Memorie.Text, Gol (textul de început)

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Carduri = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Carduri"))
local Scalare = require(script.Parent:WaitForChild("Scalare"))
local Iesire = require(script.Parent:WaitForChild("Iesire")) -- închiderea cu animație
local Viu = require(script.Parent:WaitForChild("Viu")) -- cardurile apar pe rând
local Sunete = require(script.Parent.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete"))

local jucator = Players.LocalPlayer
local playerGui = jucator:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("Dex")
local panou = gui:WaitForChild("Panou")
local intrare = panou:WaitForChild("Intrare")
local semne = panou:WaitForChild("Semne")
local sablonSemn = semne:WaitForChild("SablonSemn")
local coperta = panou:WaitForChild("Coperta")
local foaie = coperta:WaitForChild("Foaie")
local carte = panou:WaitForChild("Carte")
local masca = carte:WaitForChild("Masca")
local copertaFata = panou:WaitForChild("CopertaFata")
local luciu = copertaFata:WaitForChild("Luciu")
local stanga = coperta:WaitForChild("PaginaStanga")
local lista = stanga:WaitForChild("Lista")
local sablonCelula = lista:WaitForChild("SablonCelula")
local paginaDreapta = coperta:WaitForChild("PaginaDreapta")
local grupCard = paginaDreapta:WaitForChild("Card")
local dreapta = grupCard:WaitForChild("Dreapta")
local butonInchide = panou:WaitForChild("Inchide")
local meniu = playerGui:WaitForChild("Meniu")
local butonMeniu = meniu:WaitForChild("Butoane"):WaitForChild("Dex")
local lectieGui = playerGui:WaitForChild("Lectie")
local atelierGui = playerGui:WaitForChild("Atelier")

local CULOARE_IMPLICITA = Color3.fromRGB(80, 220, 255)
local CULOARE_BAZA = Color3.fromRGB(255, 200, 70) -- rama aurie a conceptelor de bază
local CULOARE_ASCUNS = Color3.fromRGB(70, 82, 104)
local CULOARE_PAGINA = Color3.fromRGB(16, 22, 38) -- spre ea se amestecă culorile sălilor
local CULOARE_SILUETA = Color3.fromRGB(22, 30, 48)

-- Cât durează fiecare jumătate a întoarcerii foii
local DURATA_FOAIE = 0.2

gui.Enabled = false
sablonSemn.Visible = false
sablonCelula.Visible = false
foaie.Visible = false
carte.Visible = false
copertaFata.Visible = false

-- Locurile normale (cartea deschisă), ca să se poată pune la loc după animație
local COPERTA_POZ, COPERTA_MARIME = coperta.Position, coperta.Size
local SEMNE_POZ = semne.Position

local Dex = {}

local capitol = 1 -- sala arătată (indice în Carduri.Zone)
local ales = nil -- id-ul cardului arătat în dreapta
local seIntoarce = false -- cât timp se întoarce foaia, alte schimbări de capitol așteaptă
local deschis = false -- Dex-ul e deschis (sau se deschide); fals din clipa în care începe să iasă
local deschidere = 0 -- crește la fiecare deschidere; o deschidere veche se oprește singură

-- Cardurile primite: [id] = { Memorie = "..." }
local function primite()
	local ok, date = pcall(HttpService.JSONDecode, HttpService, jucator:GetAttribute("Carduri") or "{}")
	return if ok and type(date) == "table" then date else {}
end

-- Culoarea unei zone, luată de la modulul ei din stație
local function culoareZona(numeZona)
	for _, z in Carduri.Zone do
		if z.Nume == numeZona then
			local statie = Workspace:FindFirstChild("StatiaNeuron")
			local modul = statie and statie:FindFirstChild(z.Modul)
			return modul and modul:GetAttribute("Culoare") or CULOARE_IMPLICITA
		end
	end
	return CULOARE_IMPLICITA
end

-- Capitolul în care stă un card
local function capitolulCardului(id)
	local card = id and Carduri[id]
	for i, z in Carduri.Zone do
		if card and card.Zona == z.Nume then
			return i
		end
	end
	return 1
end

-- Pagina din dreapta: cardul ales (sau un text de început)
local function arataDetaliu(carti)
	local card = ales and Carduri[ales]
	dreapta.Gol.Visible = card == nil
	for _, nume in { "Zona", "Nume", "Fraza", "Exemplu", "Memorie" } do
		dreapta[nume].Visible = card ~= nil
	end
	if not card then
		return
	end
	local descoperit = carti[card.Id] ~= nil
	dreapta.Zona.Text = card.Zona:upper()
		.. (if card.Baza then "  ·  CONCEPT DE BAZĂ" elseif card.Algoritm then "  ·  ALGORITM" else "")
	dreapta.Zona.TextColor3 = culoareZona(card.Zona)
	if descoperit then
		dreapta.Nume.Text = card.Nume
		dreapta.Fraza.Text = card.Fraza
		dreapta.Exemplu.Text.Text = card.Exemplu
		local memorie = carti[card.Id].Memorie
		dreapta.Memorie.Visible = memorie ~= nil
		dreapta.Memorie.Text.Text = memorie or ""
	else
		dreapta.Nume.Text = "???"
		dreapta.Fraza.Text = if card.InCurand then ("Vine în curând, în %s."):format(card.Unde)
			else ("Îl descoperi în %s."):format(card.Unde)
		dreapta.Exemplu.Visible = false
		dreapta.Memorie.Visible = false
	end
	dreapta.CanvasPosition = Vector2.zero
end

-- Cardul din dreapta apare lin, alunecând puțin dinspre cotor
local function apareCard()
	grupCard.GroupTransparency = 1
	grupCard.Position = UDim2.fromOffset(-14, 0)
	TweenService:Create(grupCard, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
		Position = UDim2.new(),
	}):Play()
end

local alegeCard -- definită mai jos (celulele o folosesc)
local schimbaCapitol

-- Semnele de carte de sus, câte unul pe sală; cel al capitolului deschis iese mai mult
local function deseneazaSemne()
	for _, copil in semne:GetChildren() do
		if copil:IsA("GuiButton") and copil ~= sablonSemn then
			copil:Destroy()
		end
	end
	for i, zona in Carduri.Zone do
		local culoare = culoareZona(zona.Nume)
		local semn = sablonSemn:Clone()
		semn.Name = "Semn" .. i
		semn.LayoutOrder = i
		local activ = i == capitol
		semn.BackgroundColor3 = if activ then culoare else culoare:Lerp(CULOARE_PAGINA, 0.45)
		semn.Size = UDim2.new(sablonSemn.Size.X.Scale, sablonSemn.Size.X.Offset, 0, if activ then 40 else 32)
		semn.Eticheta.Text = zona.Nume:upper()
		-- pe semnul activ (culoare vie) textul e închis la culoare; pe celelalte (stinse), deschis
		semn.Eticheta.TextColor3 = if activ then Color3.fromRGB(14, 18, 30) else Color3.fromRGB(225, 232, 245)
		semn.Eticheta.TextTransparency = if activ then 0 else 0.15
		semn.Visible = true
		semn.Activated:Connect(function()
			schimbaCapitol(i)
		end)
		semn.Parent = semne
	end
end

local function tween(obiect, durata, proprietati, stil, directie)
	local t = TweenService:Create(obiect, TweenInfo.new(durata, stil or Enum.EasingStyle.Quad, directie or Enum.EasingDirection.Out), proprietati)
	t:Play()
	return t
end

-- Conținutul cărții. pagina = "stanga" sau "dreapta" schimbă doar o pagină (cât se întoarce
-- foaia, una dintre ele trebuie să arate încă vechiul capitol); nil = amândouă.
-- Cu animat = true, cardurile din stânga „sar” pe rând în pagină.
local function actualizeaza(animat, intarziere, pagina)
	local carti = primite()
	local zona = Carduri.Zone[capitol]
	local culoare = culoareZona(zona.Nume)

	if pagina ~= "stanga" then
		paginaDreapta.NrPagina.Text = tostring(capitol * 2 + 1)
		arataDetaliu(carti)
	end
	if pagina == "dreapta" then
		return
	end

	deseneazaSemne()
	stanga.Capitol.Text = zona.Nume:upper()
	stanga.Capitol.TextColor3 = culoare
	stanga.Linie.BackgroundColor3 = culoare
	stanga.NrPagina.Text = tostring(capitol * 2)

	for _, copil in lista:GetChildren() do
		if copil:IsA("GuiButton") and copil ~= sablonCelula then
			copil:Destroy()
		end
	end
	local total, inZona, descoperiteZona = 0, 0, 0
	local noi = {}
	for j, card in Carduri.Lista do
		local descoperit = carti[card.Id] ~= nil
		if descoperit then
			total += 1
		end
		if card.Zona ~= zona.Nume then
			continue
		end
		inZona += 1
		if descoperit then
			descoperiteZona += 1
		end
		local celula = sablonCelula:Clone()
		celula.Name = card.Id
		celula.LayoutOrder = j
		celula.Nume.Text = if descoperit then card.Nume else "???"
		celula.Nume.Visible = descoperit
		celula.Lacat.Visible = not descoperit
		celula.Baza.Visible = card.Baza == true
		-- descoperit = abțibild în culoarea sălii; nedescoperit = siluetă închisă
		celula.BackgroundColor3 = if descoperit then culoare:Lerp(CULOARE_PAGINA, 0.55) else CULOARE_SILUETA
		celula.BackgroundTransparency = if descoperit then 0 else 0.2
		celula.Contur.Color = if card.Id == ales then Color3.new(1, 1, 1)
			elseif card.Baza then CULOARE_BAZA
			elseif descoperit then culoare
			else CULOARE_ASCUNS
		celula.Contur.Thickness = if card.Id == ales then 3 else 2
		celula.Visible = true
		celula.Activated:Connect(function()
			alegeCard(card.Id)
		end)
		celula.Parent = lista
		table.insert(noi, celula)
	end
	stanga.Progres.Text = ("%d din %d concepte descoperite"):format(descoperiteZona, inZona)
	if animat then
		Viu.Apar(noi, intarziere or 0, 0.03)
	end
	stanga.Total.Text = ("AI DEX  ·  %d / %d"):format(total, #Carduri.Lista)
	copertaFata.Contor.Text = ("%d / %d descoperite"):format(total, #Carduri.Lista)
end

function alegeCard(id)
	if id == ales then
		return
	end
	ales = id
	actualizeaza(false)
	apareCard()
end

-- Foaia se ridică de pe o pagină și se lasă pe cealaltă, ca într-o carte adevărată:
--   - pe foaie sunt aceleași liniuțe ca pe pagini (Foaie.Linii), deci arată ca o pagină;
--   - se întunecă spre îndoitură (UIGradient „Umbrire”) și cât e ridicată (culoarea);
--   - la mijloc „se apropie” de ochi: crește puțin pe înălțime (perspectivă);
--   - pagina de dedesubt stă în umbra foii (Coperta.Umbra), care se stinge treptat.
local FOAIE_CULOARE = Color3.fromRGB(28, 37, 60)
local FOAIE_RIDICATA = Color3.fromRGB(58, 72, 108) -- foaia prinde lumină când e ridicată
local function intoarceFoaia(inainte)
	local plina, poz = UDim2.new(0.5, -13, 1, -20), 8
	local ingusta = UDim2.new(0, 0, 1, -8) -- îngustă și puțin mai înaltă: e aproape de ochi
	local dreaptaX, stangaX = UDim.new(0.5, 3), UDim.new(0.5, -3)
	local umbrire = foaie:FindFirstChild("Umbrire")
	-- 1. se ridică de pe pagina de plecare și se îngustează spre cotor
	foaie.AnchorPoint = if inainte then Vector2.new(0, 0) else Vector2.new(1, 0)
	foaie.Position = UDim2.new(if inainte then dreaptaX else stangaX, UDim.new(0, poz))
	foaie.Size = plina
	foaie.BackgroundColor3 = FOAIE_CULOARE
	if umbrire then
		umbrire.Rotation = if inainte then 0 else 180 -- deschisă la cotor, închisă la margine
	end
	foaie.Visible = true
	local umbra = coperta:FindFirstChild("Umbra")
	if umbra then
		-- umbra cade pe pagina descoperită (aceeași parte de pe care pleacă foaia)
		umbra.AnchorPoint = foaie.AnchorPoint
		umbra.Position = foaie.Position
		umbra.Size = plina
		umbra.BackgroundTransparency = 0.45
		umbra.Visible = true
		tween(umbra, DURATA_FOAIE * 2, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	end
	local sus = TweenInfo.new(DURATA_FOAIE, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	local t1 = TweenService:Create(foaie, sus, {
		Size = ingusta,
		Position = UDim2.new(foaie.Position.X, UDim.new(0, 2)),
		BackgroundColor3 = FOAIE_RIDICATA,
	})
	t1:Play()
	t1.Completed:Wait()
	-- 2. trece de cotor și se lasă pe cealaltă pagină
	foaie.AnchorPoint = if inainte then Vector2.new(1, 0) else Vector2.new(0, 0)
	foaie.Position = UDim2.new(if inainte then stangaX else dreaptaX, UDim.new(0, 2))
	if umbrire then
		umbrire.Rotation = if inainte then 180 else 0
	end
	local jos = TweenInfo.new(DURATA_FOAIE, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	local t2 = TweenService:Create(foaie, jos, {
		Size = plina,
		Position = UDim2.new(foaie.Position.X, UDim.new(0, poz)),
		BackgroundColor3 = FOAIE_CULOARE,
	})
	t2:Play()
	t2.Completed:Wait()
	foaie.Visible = false
	if umbra then
		umbra.Visible = false
	end
end

function schimbaCapitol(nou)
	if seIntoarce or carte.Visible or nou == capitol or nou < 1 or nou > #Carduri.Zone then
		return
	end
	seIntoarce = true
	local inainte = nou > capitol
	capitol = nou
	if ales and capitolulCardului(ales) ~= capitol then
		ales = nil
	end
	-- Pagina de sub foaie arată deja capitolul nou; cealaltă se schimbă când foaia
	-- se așază peste ea (înainte: întâi dreapta, apoi stânga; înapoi: invers)
	Sunete.Whoosh()
	deseneazaSemne()
	if inainte then
		actualizeaza(false, 0, "dreapta")
		apareCard()
	else
		actualizeaza(true, DURATA_FOAIE * 2, "stanga")
	end
	intoarceFoaia(inainte)
	if inainte then
		actualizeaza(true, 0, "stanga")
	else
		actualizeaza(false, 0, "dreapta")
		apareCard()
	end
	seIntoarce = false
end

-- Cartea deschisă, în starea normală (la sfârșitul animației)
local function carteDeschisa()
	coperta.Parent = panou
	coperta.Position, coperta.Size = COPERTA_POZ, COPERTA_MARIME
	carte.Visible = false
	copertaFata.Visible = false
	panou.AnchorPoint = Vector2.new(0.5, 0.5)
	semne.Position = SEMNE_POZ
	semne.Visible = true
	butonInchide.Visible = true
end

-- Cartea închisă apare în mijloc, apoi se deschide (~0,8 s). Dacă Dex-ul se închide între
-- timp, animația se oprește; următoarea deschidere pornește oricum de la început.
local function deschideCartea()
	deschidere += 1
	local eu = deschidere
	local function oprita()
		return deschidere ~= eu or not deschis
	end
	-- închisă: se vede doar coperta, mutată în mijlocul ecranului (AnchorPoint 0,75)
	coperta.Parent = carte
	coperta.Position, coperta.Size = UDim2.new(), UDim2.fromScale(1, 1)
	carte.Visible = true
	masca.Offset = Vector2.zero
	copertaFata.Size = UDim2.new(0.5, 0, 1, -36)
	copertaFata.Visible = true
	luciu.Offset = Vector2.new(-1, 0)
	panou.AnchorPoint = Vector2.new(0.75, 0.5)
	semne.Visible = false
	butonInchide.Visible = false
	-- luciul trece peste copertă cât se termină pop-ul
	tween(luciu, 0.4, { Offset = Vector2.new(1, 0) })
	task.wait(0.4)
	if oprita() then
		return
	end
	-- coperta se rabate spre cotor, iar cartea alunecă spre mijloc
	Sunete.Whoosh()
	tween(panou, 0.45, { AnchorPoint = Vector2.new(0.5, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	tween(copertaFata, 0.18, { Size = UDim2.new(0, 0, 1, -36) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
	if oprita() then
		return
	end
	copertaFata.Visible = false
	-- pagina din stânga se desface dinspre cotor
	tween(masca, 0.24, { Offset = Vector2.new(-0.52, 0) }).Completed:Wait()
	if oprita() then
		return
	end
	carteDeschisa()
	-- semnele de carte ies din spatele cărții
	semne.Position = SEMNE_POZ + UDim2.fromOffset(0, 40)
	tween(semne, 0.3, { Position = SEMNE_POZ }, Enum.EasingStyle.Back)
end

-- Butonul din meniu se vede doar când nu e deschisă o lecție sau Atelierul
local function actualizeazaButonul()
	butonMeniu.Visible = not lectieGui.Enabled and not atelierGui.Enabled
end
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)
atelierGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)

function Dex.Ascunde()
	deschis = false
	Iesire.Inchide(gui, intrare)
	meniu.Enabled = true
end

-- Deschide Dex-ul; cu un id, arată direct cardul acela (în capitolul lui)
function Dex.Arata(id)
	if lectieGui.Enabled or atelierGui.Enabled then
		return
	end
	if id then
		ales = id
		capitol = capitolulCardului(id)
	end
	if deschis then -- deja deschis: doar arată cardul
		actualizeaza(false)
		apareCard()
		return
	end
	Scalare.SubBaraRoblox(panou) -- pe telefon, semnele de sus nu stau sub butoanele Roblox
	deschis = true
	actualizeaza(true, 0.8) -- cardurile sar în pagină după ce s-a deschis cartea
	grupCard.GroupTransparency = 1
	task.delay(0.8, apareCard)
	local scara = Scalare.FactorFereastra() -- mai mare pe PC
	intrare:SetAttribute("Final", scara) -- pentru TexteFixe
	intrare.Scale = 0.6 * scara -- cartea închisă „sare” în mijloc
	Iesire.Deschis(gui)
	gui.Enabled = true
	meniu.Enabled = false
	TweenService:Create(intrare, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = scara }):Play()
	task.spawn(deschideCartea)
end

local function comuta()
	if deschis then
		Dex.Ascunde()
	else
		Dex.Arata()
	end
end
butonMeniu.Activated:Connect(comuta)
butonInchide.Activated:Connect(Dex.Ascunde)
-- Pe PC, tasta C face același lucru (litera apare pe buton doar când există tastatură)
butonMeniu.Tasta.Visible = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
UserInputService.InputBegan:Connect(function(input, procesat)
	if procesat then
		return
	end
	if input.KeyCode == Enum.KeyCode.C and ((meniu.Enabled and butonMeniu.Visible) or gui.Enabled) then
		comuta()
	elseif gui.Enabled and input.KeyCode == Enum.KeyCode.Right then
		task.spawn(schimbaCapitol, capitol + 1)
	elseif gui.Enabled and input.KeyCode == Enum.KeyCode.Left then
		task.spawn(schimbaCapitol, capitol - 1)
	end
end)
-- Un card nou cât e deschis Dex-ul apare imediat; o lecție nouă închide Dex-ul
jucator:GetAttributeChangedSignal("Carduri"):Connect(function()
	if gui.Enabled then
		actualizeaza(false)
	end
end)
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if lectieGui.Enabled then
		Dex.Ascunde()
	end
end)

return Dex
