-- Clientul Arenei: arată runda de întrebări (2–10 copii, ca la Kahoot) și trimite răspunsurile.
-- Tot calculul e pe server (ServerScriptService/Duel); aici doar ecranele și sunetele.
-- Mobile-first: în Arenă nu te miști, așa că joystick-ul e oprit și cele 4 butoane de
-- răspuns ocupă partea de jos a ecranului (mari, ușor de atins pe telefon).
--
-- Ecranele sunt construite în Studio: StarterGui.Duel, cu
--   Asteptare (Titlu, Text, Robotel, Inapoi; butoanele au textul în Eticheta)
--   Numaratoare (Text: „5 jucători”, apoi 3, 2, 1; la final, numele câștigătorului)
--   Joc.Cadru: Sus.Eu (Nume, Scor), Sus.El (Nume = „LOCUL”, Scor = „2 / 8”), Sus.Nr.Text,
--        Intrebare (Zona, Text), Timp.Umplere.Bara, Raspunsuri.R1..R4 (ImageButton
--        colorat prin ImageColor3, cu Forma, Text și Semn), Mesaj (Titlu, DeCe)
-- Toate imaginile sunt din kitul de UI al Stației (ramele, butoanele, plăcuțele din
-- Precision Track, tava, bara din Statistici), ca Arena să arate ca restul jocului.
--   Clasament (Titlu, Lista cu SablonRand: Loc, Nume, Scor)
--   Final (Titlu, Lista, IncaOData, Inapoi; rândurile se copiază tot din Clasament)
-- Camera stă la Workspace.Arena.Camera și privește pupitrele (atributul Unghi = cât de larg).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local EcraneVii = require(script.Parent:WaitForChild("EcraneVii")) -- fundalul animat
task.spawn(EcraneVii.Porneste)
local jucator = Players.LocalPlayer
local gui = jucator:WaitForChild("PlayerGui"):WaitForChild("Duel")
local asteptare = gui:WaitForChild("Asteptare")
local numaratoare = gui:WaitForChild("Numaratoare")
local joc = gui:WaitForChild("Joc")
local final = gui:WaitForChild("Final")
local clasament = gui:WaitForChild("Clasament")
local sablonRand = clasament:WaitForChild("Lista"):WaitForChild("SablonRand")
sablonRand.Visible = false
local cadru = joc:WaitForChild("Cadru")
local sus = cadru:WaitForChild("Sus")
local intrebare = cadru:WaitForChild("Intrebare")
local timp = cadru:WaitForChild("Timp")
local raspunsuri = cadru:WaitForChild("Raspunsuri")
local mesaj = cadru:WaitForChild("Mesaj")

-- Culorile butoanelor (ca la Kahoot: fiecare răspuns are culoarea lui)
local CULORI = {
	Color3.fromHex("e5484d"), Color3.fromHex("3a7bf0"), Color3.fromHex("e9b23c"), Color3.fromHex("2fb872"),
}
local VERDE = Color3.fromHex("3ddc84")
local ROSU = Color3.fromHex("ff5f5f")
local STINS = Color3.fromHex("34405a")

-- ---------------- Sunete (aceleași ca în Stație: Mecanici/Sunete) ----------------
local SUNETE = {
	Corect = "rbxasset://sounds/electronicpingshort.wav",
	Gresit = "rbxassetid://87519554692663",
	Buton = "rbxasset://sounds/button.wav",
	Tic = "rbxasset://sounds/clickfast.wav",
	Muzica = "rbxassetid://75094043560596",
}
local function sunet(nume, volum, ton)
	local s = Instance.new("Sound")
	s.SoundId = SUNETE[nume]
	s.Volume = volum or 0.6
	s.PlaybackSpeed = ton or 1
	s.Parent = SoundService
	s:Play()
	s.Ended:Once(function() s:Destroy() end)
end
local muzica = Instance.new("Sound")
muzica.SoundId = SUNETE.Muzica
muzica.Looped = true
muzica.Volume = 0.15
muzica.Parent = SoundService
muzica:Play()

-- ---------------- Fără „Reset” în Arenă ----------------
-- Personajul nu are ce reseta (stă pe podium), iar un reset în mijlocul rundei îl
-- scotea de pe podium. SetCore merge doar după ce s-a încărcat interfața Roblox: reîncercăm.
task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false) then
			return
		end
		task.wait(0.5)
	end
end)

-- ---------------- Camera fixă și fără joystick ----------------
-- Place-ul Arenei n-are PlayerModule în PlayerScripts, deci joystick-ul și săritura se opresc
-- din GuiService; mersul de la tastatură îl oprește serverul (opresteMersul).
GuiService.TouchControlsEnabled = false
task.spawn(function()
	local arena = Workspace:WaitForChild("Arena")
	local pozitie = arena:WaitForChild("Camera")
	local camera = Workspace.CurrentCamera
	while true do
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = pozitie.CFrame
		camera.FieldOfView = pozitie:GetAttribute("Unghi") or 70
		task.wait(0.5) -- Roblox pune uneori camera la loc după respawn
	end
end)

-- ---------------- Ecrane ----------------
local ecranNr = 0 -- crește la fiecare schimbare, ca o animație lungă să știe dacă mai e a ei
local function arata(ecran)
	ecranNr += 1
	for _, e in { asteptare, numaratoare, joc, clasament, final } do
		e.Visible = e == ecran
	end
	-- titlul de pe ecranul mare s-ar vedea printre panouri: rămâne doar cât aștepți
	local ecrane = Workspace:FindFirstChild("Arena") and Workspace.Arena:FindFirstChild("Ecrane")
	local titlu = ecrane and ecrane:FindFirstChild("Titlu", true)
	if titlu then
		titlu.Visible = ecran == nil or ecran == asteptare
	end
end
arata(nil)

-- Ecranele sunt desenate în pixeli pentru un telefon în landscape: jocul stă într-un cadru
-- de 780x340 (Joc.Cadru). Cadrul și panourile se măresc sau se micșorează întregi
-- (UIScale), cât să încapă pe ecran: pe PC sunt mai mari, pe un telefon mic puțin mai mici.
local scalari = {}
for _, e in { asteptare, numaratoare, joc:WaitForChild("Cadru"), clasament, final } do
	local s = Instance.new("UIScale")
	s.Name = "Scalare"
	s.Parent = e
	table.insert(scalari, s)
end

-- Butoanele Roblox din stânga sus (logo, meniu, chat, voce) stau peste interfața noastră. Zona
-- liberă din dreapta lor e GuiService.TopbarInset. Unde ne-am atinge de ele (pe telefon):
--   Joc: bara de sus se strânge în dreapta lor, la aceeași înălțime;
--   Clasament, Final: panoul coboară sub ele (și se micșorează, dacă nu mai încape).
-- Pe PC, unde e loc, totul rămâne cum e în Studio. Coordonatele: de la marginea de sus a gui-ului.
local SPATIU = 8
local INALT_CASTIGATOR = 48 -- un singur rând: pe două, numele ar acoperi câștigătorul
local yCastigator = 0.16 -- unde apare „X A CÂȘTIGAT!” (din înălțimea ecranului)
local function ocolesteBara(f)
	local ecran, bara = gui.AbsoluteSize, GuiService.TopbarInset
	local jos = bara.Max.Y
	local stanga = bara.Min.X + SPATIU
	yCastigator = math.max(0.16, (jos + 6 + INALT_CASTIGATOR / 2 * f) / ecran.Y)

	-- bara de sus din joc (lățimile din Studio: 236, 210, 236 într-un rând de 770)
	local l, h = sus.Size.X.Offset, sus.Size.Y.Offset
	local xSus, ySus = (ecran.X - l * f) / 2, (ecran.Y - cadru.Size.Y.Offset * f) / 2
	if xSus < stanga and ySus < jos then
		local liber = l - (stanga - xSus) / f
		local nr = 150
		local parte = math.min(236, (liber - nr - 2 * SPATIU) / 2)
		local y = ((bara.Min.Y + jos) / 2 - ySus) / f - h / 2
		sus.Eu.Size, sus.Nr.Size, sus.El.Size = UDim2.fromOffset(parte, h), UDim2.fromOffset(nr, h), UDim2.fromOffset(parte, h)
		sus.Eu.Position = UDim2.fromOffset(l - liber, y)
		sus.El.Position = UDim2.new(1, 0, 0, y)
		sus.Nr.Position = UDim2.fromOffset(l - liber / 2, y)
	else
		sus.Eu.Size, sus.Nr.Size, sus.El.Size = UDim2.fromOffset(236, h), UDim2.fromOffset(210, h), UDim2.fromOffset(236, h)
		sus.Eu.Position, sus.El.Position, sus.Nr.Position = UDim2.new(), UDim2.fromScale(1, 0), UDim2.fromScale(0.5, 0)
	end

	for _, panou in { clasament, final } do
		local w, inalt, scara, y = panou.Size.X.Offset, panou.Size.Y.Offset, f, ecran.Y / 2
		if (ecran.X - w * f) / 2 < stanga and (ecran.Y - inalt * f) / 2 < jos then
			scara = math.min(f, (ecran.Y - jos - SPATIU) / inalt)
			y = jos + SPATIU / 2 + inalt * scara / 2
		end
		panou.Scalare.Scale = scara
		panou.Position = UDim2.new(0.5, 0, 0, y)
	end
end

local function aplicaScara()
	local ecran = gui.AbsoluteSize
	local f = math.clamp(math.min(ecran.X / 800, ecran.Y / 350), 0.75, 1.6)
	for _, s in scalari do
		s.Scale = f
	end
	-- UITextSizeConstraint limitează textul în pixeli reali (după UIScale): limita din
	-- Studio e păstrată în atributul „MaximOriginal” și înmulțită cu scara
	for _, c in gui:GetDescendants() do
		if c:IsA("UITextSizeConstraint") then
			local original = c:GetAttribute("MaximOriginal") or c.MaxTextSize
			c:SetAttribute("MaximOriginal", original)
			c.MaxTextSize = math.floor(original * f + 0.5)
		end
	end
	ocolesteBara(f)
end
aplicaScara()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(aplicaScara)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(aplicaScara)

local curenta = nil -- numărul întrebării la care se poate răspunde acum
local ales = nil

for i = 1, 4 do
	local b = raspunsuri:WaitForChild("R" .. i)
	b.Activated:Connect(function()
		if curenta and not ales then
			ales = i
			Remotes.Raspunde:FireServer(curenta, i)
			sunet("Buton", 0.5)
			-- celelalte se sting: ai ales
			for j = 1, 4 do
				raspunsuri["R" .. j].ImageColor3 = if j == i then CULORI[j] else STINS
			end
			mesaj.Visible = true
			mesaj.Titlu.Text = "Ai răspuns! Așteptăm..."
			mesaj.Titlu.TextColor3 = Color3.new(1, 1, 1)
			mesaj.DeCe.Text = ""
		end
	end)
end

local function legaButon(buton, cerere)
	buton.Activated:Connect(function()
		sunet("Buton", 0.5)
		Remotes.Cere:FireServer(cerere)
	end)
end
legaButon(asteptare:WaitForChild("Robotel"), "Robotel")
legaButon(asteptare:WaitForChild("Inapoi"), "Inapoi")
legaButon(final:WaitForChild("IncaOData"), "IncaOData")
legaButon(final:WaitForChild("Inapoi"), "Inapoi")

local tweenTimp = nil

-- ---------------- Animații (doar decor, făcute din cod) ----------------
-- „Pop”: textul apare mare și se așază (UIScale „Pop”, creat aici)
local function pop(obiect, dela)
	local scara = obiect:FindFirstChild("Pop")
	if not scara then
		scara = Instance.new("UIScale")
		scara.Name = "Pop"
		scara.Parent = obiect
	end
	scara.Scale = dela or 1.6
	TweenService:Create(scara, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Confetti peste tot ecranul, la victorie (bucăți create aici, care cad și dispar)
local CULORI_CONFETTI = { Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 211, 77), Color3.fromRGB(61, 220, 132), Color3.fromRGB(255, 95, 160), Color3.fromRGB(150, 110, 220) }
local function confetti(cate)
	for _ = 1, cate do
		local b = Instance.new("Frame")
		b.BorderSizePixel = 0
		b.BackgroundColor3 = CULORI_CONFETTI[math.random(#CULORI_CONFETTI)]
		b.Size = UDim2.fromOffset(math.random(7, 12), math.random(12, 18))
		b.Position = UDim2.new(math.random(), 0, -0.05 - math.random() * 0.25, 0)
		b.Rotation = math.random(0, 360)
		b.ZIndex = 50
		b.Parent = gui
		local durata = 1.6 + math.random() * 1.2
		TweenService:Create(b, TweenInfo.new(durata, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(b.Position.X.Scale + (math.random() - 0.5) * 0.25, 0, 1.08, 0),
			Rotation = b.Rotation + math.random(-540, 540),
		}):Play()
		task.delay(durata, function()
			b:Destroy()
		end)
	end
end

-- Câștigătorul sare de bucurie pe podium (de câteva ori). Serverul pune JumpHeight = 0 în
-- Arenă (ca să nu se miște nimeni); personajul e al clientului, deci aici îl ridicăm doar cât
-- sare, apoi îl punem la loc.
local function sariDeBucurie()
	local personaj = jucator.Character
	local humanoid = personaj and personaj:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local inainte = humanoid.JumpHeight
	humanoid.JumpHeight = 5
	for _ = 1, 3 do
		humanoid.Jump = true
		task.wait(0.7)
	end
	humanoid.JumpHeight = inainte
end

-- string.upper nu știe diacriticele („ÎNVAță”), așa că le schimbăm noi
local DIACRITICE = { ["ă"] = "Ă", ["â"] = "Â", ["î"] = "Î", ["ș"] = "Ș", ["ț"] = "Ț" }
local function majuscule(text)
	for mica, mare in DIACRITICE do
		text = text:gsub(mica, mare)
	end
	return text:upper()
end

local function scoruri(date)
	sus.Eu.Scor.Text = tostring(date.Scor)
	sus.El.Scor.Text = ("%d / %d"):format(date.Loc, date.Cati)
end

-- Primii „cate” din clasament. Dacă ești mai jos, ultimul rând e al tău, ca să-ți vezi locul.
local CULORI_LOC = { Color3.fromHex("ffd34d"), Color3.fromHex("cfd8e6"), Color3.fromHex("e09a5b") }
local function umpleLista(lista, randuri, cate)
	for _, copil in lista:GetChildren() do
		if copil.Name == "Rand" then
			copil:Destroy()
		end
	end
	local alesi = {}
	for i, rand in randuri do
		if i <= cate then
			table.insert(alesi, rand)
		elseif rand.Eu then
			alesi[cate] = rand
		end
	end
	for i, date in alesi do
		local rand = sablonRand:Clone()
		rand.Name = "Rand"
		rand.LayoutOrder = i
		rand.Loc.Text = tostring(date.Loc)
		rand.Loc.TextColor3 = CULORI_LOC[date.Loc] or Color3.new(1, 1, 1)
		rand.Nume.Text = date.Nume
		rand.Scor.Text = tostring(date.Scor)
		rand.BackgroundTransparency = if date.Eu then 0.15 else 0.75
		rand.Visible = true
		rand.Parent = lista
	end
end

-- ---------------- Mesajele de la server ----------------
local handlers = {}

function handlers.Asteptare(date)
	arata(asteptare)
	asteptare.Text.Text = date.Text
	asteptare.Robotel.Visible = date.Robotel == true
end

function handlers.Start(date)
	curenta = nil
	arata(numaratoare)
	numaratoare.Position = UDim2.fromScale(0.5, 0.42)
	numaratoare.Size = UDim2.fromOffset(640, 120)
	numaratoare.Text.Text = ("%d JUCĂTORI"):format(date.Cati)
	pop(numaratoare.Text, 0.4)
	sunet("Buton", 0.6, 0.8)
	task.wait(1.4)
	for n = 3, 1, -1 do
		numaratoare.Text.Text = tostring(n)
		pop(numaratoare.Text, 1.8)
		sunet("Tic", 0.7, 1 + (3 - n) * 0.25) -- fiecare număr sună mai sus
		task.wait(0.7)
	end
	numaratoare.Text.Text = "START!"
	pop(numaratoare.Text, 2)
	sunet("Corect", 0.6)
	task.wait(0.5)
end

function handlers.Intrebare(date)
	arata(joc)
	curenta, ales = date.Nr, nil
	sus.Eu.Nume.Text = jucator.DisplayName
	sus.El.Nume.Text = "LOCUL"
	scoruri(date)
	sus.Nr.Text.Text = ("ÎNTREBAREA %d / %d"):format(date.Nr, date.Total)
	intrebare.Zona.Text = majuscule(date.Zona)
	intrebare.Text.Text = date.Text
	mesaj.Visible = false
	for i = 1, 4 do
		local b = raspunsuri["R" .. i]
		b.Text.Text = date.Raspunsuri[i]
		b.ImageColor3 = CULORI[i]
		b.Text.TextTransparency = 0
		b.Forma.TextTransparency = 0
		b.Semn.Visible = false
	end
	-- bara de timp se golește în Timp secunde
	if tweenTimp then
		tweenTimp:Cancel()
	end
	timp.Umplere.Bara.Size = UDim2.fromScale(1, 1)
	timp.Umplere.Bara.BackgroundColor3 = VERDE
	tweenTimp = TweenService:Create(timp.Umplere.Bara, TweenInfo.new(date.Timp, Enum.EasingStyle.Linear),
		{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = ROSU })
	tweenTimp:Play()
end

-- Câți au răspuns: se vede doar după ce ai ales tu
function handlers.Numar(date)
	if curenta and ales then
		mesaj.Titlu.Text = "Ai răspuns!"
		mesaj.DeCe.Text = ("Au răspuns %d din %d."):format(date.Cati, date.Din)
	end
end

function handlers.Raspuns(date)
	curenta = nil
	if tweenTimp then
		tweenTimp:Pause()
	end
	for i = 1, 4 do
		local b = raspunsuri["R" .. i]
		local corect = i == date.Corect
		b.ImageColor3 = if corect then VERDE else STINS
		b.Text.TextTransparency = if corect then 0 else 0.45
		b.Forma.TextTransparency = if corect then 0 else 0.45
		-- câți au ales răspunsul: „TU”, „TU + 3” sau „3”
		local altii = date.Alegeri[i] - (if date.Ales == i then 1 else 0)
		b.Semn.Visible = date.Alegeri[i] > 0
		b.Semn.Text = if date.Ales ~= i then tostring(altii) elseif altii > 0 then ("TU + %d"):format(altii) else "TU"
	end
	mesaj.Visible = true
	if date.Ales == nil then
		mesaj.Titlu.Text = "Timpul a expirat!"
		mesaj.Titlu.TextColor3 = ROSU
		sunet("Gresit")
	elseif date.Ales == date.Corect then
		mesaj.Titlu.Text = ("Corect! +%d"):format(date.Puncte)
		mesaj.Titlu.TextColor3 = VERDE
		sunet("Corect")
		pop(mesaj.Titlu, 1.4)
		pop(sus.Eu.Scor, 1.6)
		EcraneVii.Unda(VERDE)
	else
		mesaj.Titlu.Text = "Nu chiar!"
		mesaj.Titlu.TextColor3 = ROSU
		sunet("Gresit")
	end
	mesaj.DeCe.Text = date.DeCe
	scoruri(date)
end

function handlers.Clasament(date)
	curenta = nil
	arata(clasament)
	umpleLista(clasament.Lista, date.Lista, 5)
	pop(clasament.Titlu, 1.3)
	sunet("Tic", 0.6)
end

-- Finalul: întâi podiumul din scenă, cu numele câștigătorului sus, apoi panoul cu locurile
function handlers.Final(date)
	curenta = nil
	arata(numaratoare)
	local acum = ecranNr
	numaratoare.Position = UDim2.fromScale(0.5, yCastigator)
	numaratoare.Size = UDim2.fromOffset(640, INALT_CASTIGATOR)
	numaratoare.Text.Text = ("%s A CÂȘTIGAT!"):format(date.Lista[1].Nume)
	pop(numaratoare.Text, 0.3)
	sunet("Corect")
	confetti(if date.Loc == 1 then 80 else 40)
	EcraneVii.Unda(Color3.fromHex("ffd34d"))
	if date.Loc <= 3 then
		task.spawn(sariDeBucurie)
	end
	task.wait(4.5)
	if ecranNr ~= acum then
		return
	end
	arata(final)
	final.Titlu.Text = if date.Loc == 1 then "LOCUL 1! BRAVO!"
		elseif date.Loc <= 3 and date.Cati > 3 then ("LOCUL %d, PE PODIUM!"):format(date.Loc)
		else ("LOCUL %d DIN %d"):format(date.Loc, date.Cati)
	umpleLista(final.Lista, date.Lista, 4)
	pop(final.Titlu, 0.3)
end

-- Plecarea înapoi în Stație: ecranul de așteptare cu mesajul; dacă serverul n-a reușit
-- teleportul (date.Client), îl încercăm de aici.
local STATIA = 97100512878899
function handlers.Plecare(date)
	curenta = nil
	arata(asteptare)
	asteptare.Text.Text = date.Text
	asteptare.Robotel.Visible = false
	if date.Client then
		local ok, eroare = pcall(TeleportService.Teleport, TeleportService, STATIA, jucator)
		if not ok then
			warn("[Arena] teleport din client eșuat:", eroare)
			asteptare.Text.Text = "Nu merge acum. Apasă din nou „Înapoi în stație”."
		end
	end
end

Remotes.Stare.OnClientEvent:Connect(function(tip, date)
	local h = handlers[tip]
	if h then
		task.spawn(h, date)
	end
end)
