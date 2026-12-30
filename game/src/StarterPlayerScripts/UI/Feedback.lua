-- Ecranul de feedback pentru workshopuri: copilul notează jocurile de la 1 la 5, bifează
-- ce nu i-a plăcut și, dacă vrea, scrie un mesaj scurt. Nu cerem nume: serverul trimite
-- doar contul Roblox, iar mesajul e filtrat de Roblox și nu apare nicăieri în joc
-- (vezi Services/FeedbackService). Variantele sunt în Shared/FeedbackOptiuni.
-- Se deschide din butonul „PĂRERI” (Meniu.Butoane.Mai.Lista.Feedback, sub „⋯”) sau cu tasta F.
-- E construit în Studio: StarterGui.Feedback, cu
--   Panou (UIScale „Intrare”), Panou.Inchide, Panou.Continut (ScrollingFrame) cu
--   Note.SablonJoc (Nume, Butoane.Nota1..Nota5), Variante.SablonVarianta (buton cu
--   UIStroke „Contur”), Mesaj (TextBox), Contor, Stare, Trimite (buton din kit, cu Eticheta)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Optiuni = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FeedbackOptiuni"))
local Scalare = require(script.Parent:WaitForChild("Scalare"))
local Iesire = require(script.Parent:WaitForChild("Iesire")) -- închiderea cu animație

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("Feedback")
local panou = gui:WaitForChild("Panou")
local intrare = panou:WaitForChild("Intrare")
local continut = panou:WaitForChild("Continut")
local note = continut:WaitForChild("Note")
local sablonJoc = note:WaitForChild("SablonJoc")
local variante = continut:WaitForChild("Variante")
local sablonVarianta = variante:WaitForChild("SablonVarianta")
local cutieMesaj = continut:WaitForChild("Mesaj")
local contor = continut:WaitForChild("Contor")
local stare = continut:WaitForChild("Stare")
local butonTrimite = continut:WaitForChild("Trimite")
local butonInchide = panou:WaitForChild("Inchide")
local meniu = playerGui:WaitForChild("Meniu")
local butonMeniu = meniu:WaitForChild("Butoane"):WaitForChild("Mai"):WaitForChild("Lista"):WaitForChild("Feedback") -- sub „⋯” (UI/MeniuMai)
local lectieGui = playerGui:WaitForChild("Lectie")
local atelierGui = playerGui:WaitForChild("Atelier")

-- Culorile notelor, de la roșu (1) la verde (5), și ale butoanelor neapăsate
local CULORI_NOTE = {
	Color3.fromRGB(235, 87, 87), Color3.fromRGB(242, 153, 74), Color3.fromRGB(242, 201, 76),
	Color3.fromRGB(150, 210, 90), Color3.fromRGB(80, 200, 120),
}
local CULOARE_STINS = sablonJoc.Butoane.Nota1.BackgroundColor3
local CULOARE_ALES = Color3.fromRGB(80, 220, 255)
local CULOARE_EROARE = Color3.fromRGB(255, 120, 120)
local CULOARE_OK = Color3.fromRGB(110, 220, 140)

gui.Enabled = false
sablonJoc.Visible = false
sablonVarianta.Visible = false

local Feedback = {}

local alegeri = { Note = {}, NuAPlacut = {} }
local trimite = false -- o trimitere e în curs

local function actualizeazaContor()
	local n = utf8.len(cutieMesaj.Text) or #cutieMesaj.Text
	contor.Text = ("%d / %d"):format(n, Optiuni.MaxCaractere)
end

-- Nu lasă textul să treacă de limită (serverul taie oricum)
cutieMesaj:GetPropertyChangedSignal("Text"):Connect(function()
	local text = cutieMesaj.Text
	if (utf8.len(text) or 0) > Optiuni.MaxCaractere then
		cutieMesaj.Text = text:sub(1, utf8.offset(text, Optiuni.MaxCaractere + 1) - 1)
	end
	actualizeazaContor()
end)

-- Rândurile cu notele, câte unul pe joc
for i, joc in Optiuni.Jocuri do
	local rand = sablonJoc:Clone()
	rand.Name = joc.Id
	rand.LayoutOrder = i
	rand.Nume.Text = joc.Nume
	rand.Visible = true
	for n = 1, 5 do
		local buton = rand.Butoane["Nota" .. n]
		buton.Activated:Connect(function()
			-- încă o apăsare pe aceeași notă o șterge (n-a jucat jocul ăsta)
			alegeri.Note[joc.Id] = if alegeri.Note[joc.Id] == n then nil else n
			for k = 1, 5 do
				local b = rand.Butoane["Nota" .. k]
				b.BackgroundColor3 = if alegeri.Note[joc.Id] == k then CULORI_NOTE[k] else CULOARE_STINS
			end
		end)
	end
	rand.Parent = note
end

-- Variantele de la „Ce nu ți-a plăcut?”, care se bifează și se debifează
for i, varianta in Optiuni.NuAPlacut do
	local buton = sablonVarianta:Clone()
	buton.Name = varianta.Id
	buton.LayoutOrder = i
	buton.Text = varianta.Text
	buton.Visible = true
	buton.Activated:Connect(function()
		local ales = not alegeri.NuAPlacut[varianta.Id]
		alegeri.NuAPlacut[varianta.Id] = ales or nil
		buton.Contur.Color = if ales then CULOARE_ALES else Color3.fromRGB(70, 82, 104)
		buton.BackgroundTransparency = if ales then 0 else 0.4
	end)
	buton.Parent = variante
end

local function golesteFormularul()
	alegeri = { Note = {}, NuAPlacut = {} }
	for _, rand in note:GetChildren() do
		if rand:IsA("Frame") and rand ~= sablonJoc then
			for k = 1, 5 do
				rand.Butoane["Nota" .. k].BackgroundColor3 = CULOARE_STINS
			end
		end
	end
	for _, buton in variante:GetChildren() do
		if buton:IsA("TextButton") and buton ~= sablonVarianta then
			buton.Contur.Color = Color3.fromRGB(70, 82, 104)
			buton.BackgroundTransparency = 0.4
		end
	end
	cutieMesaj.Text = ""
end

local function arataStare(text, culoare)
	stare.Text = text
	stare.TextColor3 = culoare
	stare.Visible = text ~= ""
end

butonTrimite.Activated:Connect(function()
	if trimite then
		return
	end
	if next(alegeri.Note) == nil and next(alegeri.NuAPlacut) == nil and cutieMesaj.Text:match("%S") == nil then
		arataStare("Alege măcar o notă sau o variantă.", CULOARE_EROARE)
		return
	end
	trimite = true
	butonTrimite.Eticheta.Text = "SE TRIMITE..."
	local ok, raspuns = pcall(Remotes.TrimiteFeedback.InvokeServer, Remotes.TrimiteFeedback, {
		Note = alegeri.Note,
		NuAPlacut = alegeri.NuAPlacut,
		Mesaj = cutieMesaj.Text,
	})
	trimite = false
	butonTrimite.Eticheta.Text = "TRIMITE"
	if ok and raspuns and raspuns.Ok then
		golesteFormularul()
		arataStare("Mulțumim! Părerea ta ne ajută să facem jocul mai bun.", CULOARE_OK)
	else
		arataStare(if ok and raspuns and raspuns.Mesaj then raspuns.Mesaj else "Ceva n-a mers. Mai încearcă o dată.", CULOARE_EROARE)
	end
end)

-- Butonul din meniu se vede doar când nu e deschisă o lecție sau Atelierul
local function actualizeazaButonul()
	butonMeniu.Visible = not lectieGui.Enabled and not atelierGui.Enabled
end
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)
atelierGui:GetPropertyChangedSignal("Enabled"):Connect(actualizeazaButonul)

function Feedback.Ascunde()
	Iesire.Inchide(gui, intrare)
	meniu.Enabled = true
end

function Feedback.Arata()
	if lectieGui.Enabled or atelierGui.Enabled then
		return
	end
	Scalare.SubBaraRoblox(panou) -- pe telefon, sub butoanele Roblox (conținutul se derulează)
	arataStare("", CULOARE_OK)
	actualizeazaContor()
	continut.CanvasPosition = Vector2.zero
	local scara = Scalare.FactorFereastra() -- mai mare pe PC
	intrare:SetAttribute("Final", scara) -- pentru TexteFixe
	intrare.Scale = 0.85 * scara
	Iesire.Deschis(gui)
	gui.Enabled = true
	meniu.Enabled = false
	TweenService:Create(intrare, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = scara }):Play()
end

local function comuta()
	if gui.Enabled then
		Feedback.Ascunde()
	else
		Feedback.Arata()
	end
end
butonMeniu.Activated:Connect(comuta)
butonInchide.Activated:Connect(Feedback.Ascunde)
-- Pe PC, tasta F face același lucru (nu cât copilul scrie în cutia de mesaj)
butonMeniu.Tasta.Visible = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
UserInputService.InputBegan:Connect(function(input, procesat)
	if not procesat and input.KeyCode == Enum.KeyCode.F and ((meniu.Enabled and butonMeniu.Visible) or gui.Enabled) then
		comuta()
	end
end)
-- O lecție nouă închide ecranul
lectieGui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if lectieGui.Enabled then
		Feedback.Ascunde()
	end
end)

return Feedback
