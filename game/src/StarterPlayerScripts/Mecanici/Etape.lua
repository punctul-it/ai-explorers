-- Etapele educaționale comune tuturor mecanicilor, partea de client
-- (Misiune → Învață → Test → card; vezi designul educațional și Mecanici/Etape pe server):
--   - Etape.TrebuieInvata(lectie): se joacă Misiunea și Învață înaintea testului?
--   - Etape.Misiune(camera, misiune): mini-cutscene cu titlul conceptului și replicile
--     robotului și ale lui Dot;
--   - Etape.Dialog(replici): Dot (sau robotul) vorbește peste lecție, fără cutscene;
--   - Etape.Gata(lectie): Învață s-a terminat, serverul ține minte;
--   - Etape.CuSari(lectie, functie): rulează Misiunea și Învață cu butonul SARI TUTORIALUL.
-- Atributul „InvataMereu” pe Workspace joacă Învață la prima intrare din fiecare
-- sesiune, la orice nivel. La ateliere copiii intră pe aceleași conturi, deci e pornit:
-- fiecare copil vede tutorialul o dată pe sesiune, iar cine îl știe îl poate sări.
--
-- Butonul e construit în Studio: StarterGui.SariTutorial (ScreenGui cu atributul
-- „RamaneInCutscene”, ca să se vadă și în Misiune), cu butonul Sari (din kit, textul în Eticheta).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Comun = require(script.Parent:WaitForChild("Comun"))
local Cutscene = require(script.Parent.Parent:WaitForChild("Cutscene"):WaitForChild("Cutscene"))

local Etape = {}

local facute = {} -- [mecanică] = true: Învață jucată în sesiunea asta

function Etape.TrebuieInvata(lectie)
	if facute[lectie.Mecanica] then
		return false -- jucată (sau sărită) deja în sesiunea asta
	end
	return lectie.Invata == true or Workspace:GetAttribute("InvataMereu") == true
end

-- Rulează „functie(lectie)” (Misiunea și Învață ale unei mecanici) cu butonul SARI TUTORIALUL.
-- Întoarce ce întoarce funcția (true = gata, false = lecția s-a închis) sau "sarit".
-- La „sarit”, firul demonstrației e oprit și interfața cutscene-ului strânsă; mecanica
-- își curăță scena și pornește direct testul (vezi Porneste în fiecare mecanică).
local guiSari = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("SariTutorial")
local butonSari = guiSari:WaitForChild("Sari")
guiSari.Enabled = false

-- Tutorialul care rulează acum (cel mult unul), ca să poată fi oprit din afară
local opresteCurent = nil
-- Câte dialoguri ale lui Dot rulează acum în afara tutorialului (Etape.Dialog în test)
local dialoguriActive = 0
-- Cât vorbește Dot peste lecție (Etape.Dialog), joystick-ul și săritura de pe telefon se
-- ascund: stăteau peste dialog (Galaxy A06), iar atingerea pe săritură sărea în loc să treacă
-- replica. Le punem la loc doar dacă noi le-am ascuns și camera nu e între timp fixată de
-- lecție (atunci Comun.FixeazaCamera le ține ascunse). Și după un fir oprit (SARI, X), ca
-- să nu rămână ascunse dacă dialogul n-a apucat să se termine.
local comenziAscunse = false
local function reiaComenzile()
	if comenziAscunse then
		comenziAscunse = false
		if Workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
			GuiService.TouchControlsEnabled = true
		end
	end
end
-- Coloanele de lumină ale tutorialului (ColoanaGhid): stau în Workspace, nu în folderul
-- lecției, așa că le ștergem noi la SARI, la X și la ieșirea din sală
local coloane = {}
local function stergeColoanele()
	for coloana in coloane do
		coloana:Destroy()
	end
	table.clear(coloane)
end

-- Copilul a închis lecția (X) sau a ieșit din sală în timpul tutorialului: oprim
-- replicile lui Dot, firul demonstrației și butonul SARI TUTORIALUL, altfel ar rămâne pe
-- ecran în lobby până la două atingeri. Apelat din Curata() al fiecărei mecanici.
-- Oprește și dialogurile lui Dot din test (altfel rămâneau pe ecran în lobby până la
-- două atingeri, de ex. când copilul ieșea din sală în timpul unui dialog).
function Etape.Intrerupe()
	if opresteCurent then
		opresteCurent()
	elseif dialoguriActive > 0 then
		Cutscene.Opreste()
	end
	stergeColoanele()
end

function Etape.CuSari(lectie, functie)
	local rezultat = nil
	local terminat = Instance.new("BindableEvent")
	opresteCurent = function()
		if rezultat == nil then
			rezultat = "oprit"
			terminat:Fire()
		end
	end
	local fir = task.spawn(function()
		local r = functie(lectie)
		if rezultat == nil then
			rezultat = r
			terminat:Fire()
		end
	end)
	local apasare = butonSari.Activated:Connect(function()
		if rezultat == nil then
			rezultat = "sarit"
			terminat:Fire()
		end
	end)
	if rezultat == nil then
		guiSari.Enabled = true
		Cutscene.ButonSari(false)
		terminat.Event:Wait()
	end
	apasare:Disconnect()
	opresteCurent = nil
	guiSari.Enabled = false
	Cutscene.ButonSari(true)
	stergeColoanele()
	if rezultat == "oprit" then
		-- lecția s-a închis: strângem cutscene-ul și oprim demonstrația, fără test
		Cutscene.Opreste()
		pcall(task.cancel, fir)
		-- și după oprirea firului: în cele 0,2 s de la SARI tutorialul mai poate pune o coloană
		stergeColoanele()
		Cutscene.Curata()
		dialoguriActive = 0
		reiaComenzile()
		return false
	end
	if rezultat == "sarit" then
		-- întâi lăsăm cutscene-ul curent să se oprească singur (își strânge camera și
		-- interfața), apoi oprim firul demonstrației și strângem ce a mai rămas
		Cutscene.Opreste()
		task.wait(0.2)
		pcall(task.cancel, fir)
		-- și după oprirea firului: în cele 0,2 s de la SARI tutorialul mai poate pune o coloană
		stergeColoanele()
		Cutscene.Curata()
		dialoguriActive = 0
		reiaComenzile()
		Etape.Gata(lectie)
	end
	return rezultat
end

-- Misiunea: camera pe stație (piesă sau CFrame), titlul conceptului mare pe ecran, apoi replicile.
-- misiune = { Titlu, Sub, Replici = { { Replica, Vorbitor }, ... } }
function Etape.Misiune(camera, misiune)
	local pasi = {
		{ Fade = "negru", Durata = 0.4 },
		{ Camera = if typeof(camera) == "Instance" then camera.CFrame else camera, Durata = 0 },
		{ Fade = "imagine", Durata = 0.6 },
		{ Titlu = misiune.Titlu, Sub = misiune.Sub, Durata = 2.5 },
	}
	for _, r in misiune.Replici do
		table.insert(pasi, r)
	end
	Cutscene.Joaca(pasi)
end

function Etape.Dialog(replici)
	dialoguriActive += 1
	if GuiService.TouchControlsEnabled then
		GuiService.TouchControlsEnabled = false
		comenziAscunse = true
	end
	local ok, eroare = pcall(Cutscene.Dialog, replici)
	dialoguriActive -= 1
	if dialoguriActive == 0 then
		reiaComenzile()
	end
	if not ok then
		warn("[Etape] dialog:", eroare)
	end
end

function Etape.Gata(lectie)
	facute[lectie.Mecanica] = true
	Comun.Actiune("Invatat")
end

-- O coloană de lumină pe o piesă sau un model, ca să arate copilului unde să meargă.
-- Întoarce coloana (de distrus când nu mai trebuie).
function Etape.ColoanaGhid(tinta, culoare)
	local pozitie = if tinta:IsA("Model") then tinta:GetPivot().Position else tinta.Position
	local coloana = Instance.new("Part")
	coloana.Name = "Ghid"
	coloana.Shape = Enum.PartType.Cylinder
	coloana.Size = Vector3.new(16, 3.5, 3.5)
	coloana.CFrame = CFrame.new(pozitie + Vector3.new(0, 8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	coloana.Material = Enum.Material.Neon
	coloana.Color = culoare or Color3.fromRGB(255, 214, 64)
	coloana.Transparency = 0.7
	coloana.Anchored = true
	coloana.CanCollide = false
	coloana.CanQuery = false
	coloana.CanTouch = false
	coloana.CastShadow = false
	coloana.Parent = Workspace
	coloane[coloana] = true
	coloana.Destroying:Once(function()
		coloane[coloana] = nil
	end)
	return coloana
end

return Etape
