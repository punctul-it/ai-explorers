-- Editorul de „program”: o bară jos, ca o bară de joc. Sus e programul (pașii aleși, apoi
-- locurile goale numerotate) și butonul de pornire; jos sunt blocurile disponibile.
-- Atingi un bloc ca să-l adaugi, atingi un pas ca să-l scoți; următorul bloc atins intră
-- în locul lui. Fără drag & drop, ca să meargă ușor pe telefon.
-- Cu texte.Selectare = true (programele din „Cursa pe comenzi”), o atingere nu scoate pasul,
-- ci îl alege: se face auriu, iar rândul de jos devine „Pasul 3 devine:”. Blocul atins îi ia
-- locul; ȘTERGE îl scoate. (Până în 12 dec 2026 erau SCOATE și ADAUGĂ deasupra barei: Vlad a
-- zis că sunt confuze, așa că înlocuirea se face dintr-un singur loc, rândul de comenzi.)
-- Programul se vede mereu ÎNTREG, fără derulare: copiii nu-și dădeau seama că se poate trage
-- de listă. Când pașii nu încap cu text, devin mici (iconița și numărul pasului, sau
-- textul „Scurt” al blocului), iar cei mulți (de ex. 18) stau pe două rânduri (vezi „asezarea”).
-- La fel și comenzile de jos (de ex. cele 8 filtre din Shield Base).
-- Pe PC merg și tastele: 1-9 adaugă blocul cu numărul acela, Backspace scoate ultimul pas,
-- Enter pornește.
-- Îl folosesc mai multe mecanici: „Cursa pe comenzi” (pașii unui program),
-- „Turnul dezechilibrat” (exemplele de antrenament) și „Zidul de spam” (filtrele),
-- fiecare cu textele ei.
-- E construit în Studio: StarterGui.Program.Bara, cadrul din kitul de UI, cu
--   Program.Eticheta, Program.Tava (șanțul rândului), Program.Lista.SablonPas,
--     (SablonPas.Numar = numărul pasului, doar cu Selectare),
--   Program.Lista.SablonLoc (locul gol, cu numărul în Eticheta),
--   Program.Porneste (buton din kit, cu textul în Eticheta),
--   Blocuri.Eticheta, Blocuri.Tava, Blocuri.Lista.SablonBloc (cu Tasta, numărul pentru tastatură),
--   Blocuri.Sterge (buton din kit, în dreapta comenzilor, cât e ales un pas); dacă lipsește
--     din place, atingerea scoate pasul, ca la celelalte mecanici,
--   Gol și Indiciu (textul mic de deasupra barei: Gol cât programul e gol, Indiciu altfel)
-- Pașii și blocurile sunt „cipuri” din kit (art/ui/kit/cip.svg): o imagine albă colorată
-- prin ImageColor3, cu Contur, și Fata.Iconita + Fata.Eticheta pe fața cipului.
-- Șabloanele se copiază pentru fiecare bloc; aspectul lor se reglează în Studio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Scalare = require(script.Parent:WaitForChild("Scalare"))

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Program")
local bara = gui:WaitForChild("Bara")
local randBlocuri = bara:WaitForChild("Blocuri")
local etichetaBlocuri = randBlocuri:WaitForChild("Eticheta")
local listaBlocuri = randBlocuri:WaitForChild("Lista")
local randProgram = bara:WaitForChild("Program")
local eticheta = randProgram:WaitForChild("Eticheta")
local listaPasi = randProgram:WaitForChild("Lista")
local sablonBloc = listaBlocuri:WaitForChild("SablonBloc")
local sablonPas = listaPasi:WaitForChild("SablonPas")
local sablonLoc = listaPasi:WaitForChild("SablonLoc")
local gol = bara:WaitForChild("Gol")
local indiciu = bara:WaitForChild("Indiciu")
local butonPorneste = randProgram:WaitForChild("Porneste")
local butonSterge = randBlocuri:FindFirstChild("Sterge")

-- Textele puse în Studio sunt cele implicite (pentru „Cursa pe comenzi”)
local IMPLICIT = {
	Blocuri = etichetaBlocuri.Text,
	Program = eticheta.Text,
	Gol = gol.Text,
	Indiciu = indiciu.Text,
	Porneste = butonPorneste:WaitForChild("Eticheta").Text,
}

-- Butoanele din kitul de UI au textul cu majuscule; string.upper nu știe diacriticele
local DIACRITICE = { ["ă"] = "Ă", ["â"] = "Â", ["î"] = "Î", ["ș"] = "Ș", ["ț"] = "Ț" }
local function majuscule(text)
	return (text:upper():gsub("[\195-\201][\128-\191]", function(litera)
		return DIACRITICE[litera] or litera
	end))
end

-- Tastele 1-9, în ordinea blocurilor
local TASTE_CIFRE = {
	Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
	Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine,
}

-- Pasul ales: auriu, cu scrisul închis
-- Cât e ales, comenzile din care alegi devin auriu închis (conturul din kit e turcoaz în imagine,
-- deci nu poate fi colorat auriu)
local CULOARE_ALES = Color3.fromRGB(255, 205, 70)
local SCRIS_ALES = Color3.fromRGB(24, 32, 48)
local CULOARE_DE_ALES = Color3.fromRGB(122, 92, 24)

gui.Enabled = false
if butonSterge then
	butonSterge.Visible = false
end
sablonBloc.Visible = false
sablonPas.Visible = false
sablonLoc.Visible = false

local Program = {}

local blocuri = {} -- blocurile lecției: { { Text, Culoare? } }
local butoaneBlocuri = {} -- id -> butonul blocului
local maxim = 0
local program = {} -- id-urile blocurilor, în ordine
local inserare = nil -- unde intră următorul bloc; după ce scoți un pas, intră în locul lui
local cuSelectare = false -- atingerea alege pasul în loc să-l scoată (texte.Selectare)
local selectat = nil -- pasul ales, în modul cu selectare
local laPorneste = nil
local laSchimbare = nil -- vezi Program.CandSeSchimba
local texte = IMPLICIT
local unicBloc = false

-- Mărimile din Studio, de la care pleacă așezarea pașilor
local ordonarePasi = listaPasi:FindFirstChildOfClass("UIListLayout")
local ordonareBlocuri = listaBlocuri:FindFirstChildOfClass("UIListLayout")
local INALTIME_BARA = bara.Size.Y.Offset
local INALTIME_RAND = randProgram.Size.Y.Offset
local LATIME_BLOCURI = listaBlocuri.Size
local CULOARE_ETICHETA = etichetaBlocuri.TextColor3
local CULOARE_BLOC = sablonBloc.ImageColor3
local CULOARE_INDICIU = indiciu.TextColor3

local SPATIU_PASI = ordonarePasi.Padding.Offset
local INALTIME_PAS_DUBLU = 52 -- înălțimea unui pas când sunt două rânduri (44 px pe telefon)
local PAS_ATINS = 42 -- cel mai îngust pas, în pixeli pe ecran, ca să fie ușor de atins
local PAS_CU_TEXT = 95 -- cel mai îngust pas cu text lung (filtrele), pe două rânduri de text
local PAS_CU_ICONITA_SI_TEXT = 92 -- de la lățimea asta în sus, pasul mic își păstrează și textul
local BLOC_NORMAL = 148 -- cea mai mică lățime a unei comenzi, când au loc toate (120 + marginile)
local LOC_STERGE = 116 -- cât din rândul comenzilor îi rămâne lui ȘTERGE

local function stergeCopii(lista, nume)
	for _, copil in lista:GetChildren() do
		if copil.Name:match("^" .. nume .. "%d+$") then
			copil:Destroy()
		end
	end
end

-- Pune pe cip textul și iconița blocului. Un bloc cu „Culoare” (de ex. un exemplu roșu)
-- colorează tot cipul; textul devine închis pe culorile deschise.
-- Textele lungi (de ex. filtrul „Prea bun să fie adevărat”) ieșeau din cip în rândul
-- programului, așa că primesc o literă mai mică.
local LITERE_LUNG = 21 -- „Cere parola sau date” (20) încape la mărimea normală
local MARIME_LUNG = 12

local function imbraca(cip, bloc, latime, inaltime)
	cip.Fata.Eticheta.Text = bloc.Text
	if (utf8.len(bloc.Text) or #bloc.Text) > LITERE_LUNG then
		cip.Fata.Eticheta.TextSize = MARIME_LUNG
	end
	cip.Fata.Iconita.Image = bloc.Iconita or ""
	cip.Fata.Iconita.Visible = bloc.Iconita ~= nil
	local culoare = bloc.Culoare and Config.Culori[bloc.Culoare]
	if culoare then
		cip.ImageColor3 = culoare
		cip.Fata.Eticheta.TextColor3 = if culoare.R * 0.3 + culoare.G * 0.59 + culoare.B * 0.11 > 0.6
			then Color3.fromRGB(24, 32, 48) else Color3.new(1, 1, 1)
	end
	-- Pas mic: lățime fixă; rămâne iconița sau textul scurt, altfel textul pe două rânduri
	if latime then
		cip.AutomaticSize = Enum.AutomaticSize.None
		cip.Size = UDim2.fromOffset(latime, inaltime)
		cip:FindFirstChildOfClass("UISizeConstraint").MinSize = Vector2.zero
		if bloc.Iconita then
			cip.Fata.Eticheta.Visible = latime >= PAS_CU_ICONITA_SI_TEXT
		else
			local text = cip.Fata.Eticheta
			cip.Fata.AutomaticSize = Enum.AutomaticSize.None
			cip.Fata.Size = UDim2.new(0, latime - 10, cip.Fata.Size.Y.Scale, cip.Fata.Size.Y.Offset)
			text.AutomaticSize = Enum.AutomaticSize.None
			text.Size = UDim2.fromScale(1, 1)
			text.Text = if latime < PAS_CU_TEXT then bloc.Scurt or bloc.Text else bloc.Text
			text.TextSize = MARIME_LUNG
			text.TextWrapped = true
		end
	end
end

-- Cum încap toate cele „cate” cipuri în lățimea unei liste: nil = cu text, pe un rând; altfel
-- lățimea și înălțimea unui cip mic și numărul de rânduri (1 sau 2).
-- cuScurt = cipurile se pot îngusta până la iconiță sau textul scurt (pașii, nu și comenzile)
local function asezarea(lista, cate, celPutin, cuScurt)
	local uiScale = bara:FindFirstChild("Scalare")
	local scara = if uiScale then uiScale.Scale else 1
	local latime = lista.AbsoluteSize.X / scara - 6
	if latime <= 0 then
		return nil
	end
	local normal, minim = celPutin, PAS_ATINS / scara
	for _, bloc in blocuri do
		local litere = utf8.len(bloc.Text) or #bloc.Text
		-- cât ocupă un cip cu text: litera din Studio are cam 8 px, plus marginile și iconița
		normal = math.max(normal, litere * (if litere > LITERE_LUNG then 6.5 else 8) + 28 + (if bloc.Iconita then 25 else 0))
		if not cuScurt or (not bloc.Iconita and not bloc.Scurt) then
			minim = math.max(minim, if bloc.Iconita then PAS_CU_ICONITA_SI_TEXT else PAS_CU_TEXT)
		end
	end
	if cate * (normal + SPATIU_PASI) <= latime then
		return nil
	end
	local function incape(peRand)
		return math.min(math.floor((latime - (peRand - 1) * SPATIU_PASI) / peRand), math.ceil(normal))
	end
	if incape(cate) >= minim then
		return incape(cate), INALTIME_RAND, 1
	end
	return incape(math.ceil(cate / 2)), INALTIME_PAS_DUBLU, 2
end

-- Pregătește lista pentru așezarea aleasă; întoarce cu cât crește rândul ei în înălțime
local function pregatesteLista(lista, ordonare, latime, randuri)
	ordonare.Wraps = latime ~= nil
	lista.ScrollingEnabled = latime == nil
	lista.AutomaticCanvasSize = if latime then Enum.AutomaticSize.None else Enum.AutomaticSize.X
	lista.CanvasPosition = Vector2.zero
	return if randuri == 2 then 2 * INALTIME_PAS_DUBLU + SPATIU_PASI - INALTIME_RAND else 0
end

local redeseneaza

local function scoate(pozitie)
	table.remove(program, pozitie)
	-- cu selectare, următorul bloc intră la coadă: înlocuirea se face cu pasul ales
	inserare = if cuSelectare then nil else pozitie
	selectat = nil
	redeseneaza()
end

-- Alege pasul (sau renunță, la a doua atingere)
local function alegePasul(pozitie)
	selectat = if selectat == pozitie then nil else pozitie
	inserare = nil
	redeseneaza()
end

local function adauga(id)
	if cuSelectare and selectat and blocuri[id] then
		-- blocul atins ia locul pasului ales
		local pozitie = selectat
		program[pozitie] = id
		selectat = nil
		redeseneaza()
		return
	end
	if blocuri[id] and #program < maxim and not (unicBloc and table.find(program, id)) then
		local pozitie = math.min(inserare or math.huge, #program + 1)
		table.insert(program, pozitie, id)
		inserare = nil
		redeseneaza()
	end
end

local function porneste()
	if #program > 0 and laPorneste then
		gui.Enabled = false
		laPorneste(table.clone(program))
	end
end

-- Desenează pașii, locurile goale și rândul comenzilor după starea de acum
local function deseneaza()
	stergeCopii(listaPasi, "Pas")
	stergeCopii(listaPasi, "Loc")
	local latime, inaltime, randuri = asezarea(listaPasi, maxim, 84, true)
	-- La programe, al doilea rând apare abia când primul e plin: până atunci bara rămâne
	-- scundă și se vede mai mult din hartă (cât mai e loc se vede oricum la „6/18”)
	local locuri = maxim
	if cuSelectare and randuri == 2 and #program < math.ceil(maxim / 2) then
		locuri, inaltime, randuri = math.ceil(maxim / 2), INALTIME_RAND, 1
	end
	-- două rânduri: bara crește în sus cu al doilea
	local inPlus = pregatesteLista(listaPasi, ordonarePasi, latime, randuri)
	randProgram.Size = UDim2.new(1, 0, 0, INALTIME_RAND + inPlus)
	bara.Size = UDim2.new(bara.Size.X.Scale, bara.Size.X.Offset, 0,
		INALTIME_BARA + inPlus + randBlocuri.Size.Y.Offset - INALTIME_RAND)
	for pozitie = 1, locuri do
		local id = program[pozitie]
		if id then
			local pas = sablonPas:Clone()
			pas.Name = "Pas" .. pozitie
			pas.LayoutOrder = pozitie * 2
			pas.Visible = true
			imbraca(pas, blocuri[id], latime, inaltime)
			local numar = pas:FindFirstChild("Numar")
			if numar then
				numar.Visible = cuSelectare
				numar.Text = tostring(pozitie)
			end
			pas.Parent = listaPasi
			if cuSelectare and selectat == pozitie then
				pas.ImageColor3 = CULOARE_ALES
				pas.Contur.ImageTransparency = 0
				pas.Fata.Eticheta.TextColor3 = SCRIS_ALES
				pas.Fata.Iconita.ImageColor3 = SCRIS_ALES
				if numar then
					numar.TextColor3 = SCRIS_ALES
				end
			end
			pas.Activated:Connect(function()
				if cuSelectare then
					alegePasul(pozitie)
				else
					scoate(pozitie)
				end
			end)
		else
			-- Loc gol: arată câți pași mai încap
			local loc = sablonLoc:Clone()
			loc.Name = "Loc" .. pozitie
			loc.Eticheta.Text = tostring(pozitie)
			if latime then
				loc.Size = UDim2.fromOffset(latime, inaltime)
			end
			loc.LayoutOrder = pozitie * 2
			loc.Visible = true
			loc.Parent = listaPasi
		end
	end
	-- Blocurile deja folosite (când pot apărea o singură dată) se sting
	for id, buton in butoaneBlocuri do
		local folosit = unicBloc and table.find(program, id) ~= nil
		buton.ImageTransparency = if folosit then 0.65 else 0
		buton.Contur.ImageTransparency = if folosit then 0.8 elseif selectat then 1 else 0.25
		if cuSelectare then
			buton.ImageColor3 = if selectat then CULOARE_DE_ALES else CULOARE_BLOC
		end
		buton.Fata.Eticheta.TextTransparency = if folosit then 0.6 else 0
		buton.Fata.Iconita.ImageTransparency = if folosit then 0.6 else 0
	end
	gol.Visible = #program == 0
	indiciu.Visible = #program > 0
	-- Cât e ales un pas, rândul de jos spune ce urmează: alegi comanda care îi ia locul
	indiciu.Text = if selectat then ("Alege de jos ce pui în locul pasului %d."):format(selectat) else texte.Indiciu
	indiciu.TextColor3 = if selectat then CULOARE_ALES else CULOARE_INDICIU
	etichetaBlocuri.Text = if selectat then ("Pasul %d\ndevine:"):format(selectat) else texte.Blocuri
	etichetaBlocuri.TextColor3 = if selectat then CULOARE_ALES else CULOARE_ETICHETA
	if butonSterge then
		butonSterge.Visible = selectat ~= nil
	end
	eticheta.Text = ("%s %d/%d"):format(texte.Program, #program, maxim)
	-- Butonul „Pornește” e stins cât lista e goală
	butonPorneste.Active = #program > 0
	butonPorneste.AutoButtonColor = #program > 0
	butonPorneste.ImageTransparency = if #program > 0 then 0 else 0.6
	butonPorneste.Eticheta.TextTransparency = if #program > 0 then 0 else 0.5
end

-- Comenzile de jos, din care alege copilul
local function deseneazaBlocuri()
	stergeCopii(listaBlocuri, "Bloc")
	table.clear(butoaneBlocuri)
	-- Numerele tastelor apar doar când există tastatură și nu e ecran tactil
	local cuTaste = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
	local latime, inaltime, randuri = asezarea(listaBlocuri, #blocuri, BLOC_NORMAL, false)
	local inPlus = pregatesteLista(listaBlocuri, ordonareBlocuri, latime, randuri)
	randBlocuri.Size = UDim2.new(1, 0, 0, INALTIME_RAND + inPlus)
	for id, bloc in blocuri do
		local buton = sablonBloc:Clone()
		buton.Name = "Bloc" .. id
		buton.LayoutOrder = id
		buton.Visible = true
		buton.Tasta.Text = tostring(id)
		buton.Tasta.Visible = cuTaste and id <= #TASTE_CIFRE
		imbraca(buton, bloc, latime, inaltime)
		buton.Parent = listaBlocuri
		butoaneBlocuri[id] = buton
		buton.Activated:Connect(function()
			adauga(id)
		end)
	end
end

function redeseneaza()
	deseneaza()
	if laSchimbare then
		laSchimbare(table.clone(program), selectat)
	end
end

-- Lățimea barei se schimbă după ce apare un panou în stânga sau se rotește telefonul
-- (UI/AsezarePanouri): pașii se așază din nou
local latimeVeche = 0
listaPasi:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	local latime = listaPasi.AbsoluteSize.X
	if gui.Enabled and math.abs(latime - latimeVeche) > 1 then
		latimeVeche = latime
		task.defer(function()
			deseneazaBlocuri()
			deseneaza()
		end)
	end
end)

butonPorneste.Activated:Connect(porneste)

if butonSterge then
	butonSterge.Activated:Connect(function()
		if selectat then
			scoate(selectat)
		end
	end)
end

-- Tastatura (PC): cifrele adaugă blocuri, Backspace scoate ultimul pas, Enter pornește.
-- Nu reacționează cât copilul scrie în chat (procesat = true).
UserInputService.InputBegan:Connect(function(input, procesat)
	if procesat or not gui.Enabled then
		return
	end
	local cifra = table.find(TASTE_CIFRE, input.KeyCode)
	if cifra then
		adauga(cifra)
	elseif input.KeyCode == Enum.KeyCode.Backspace and #program > 0 then
		scoate(selectat or #program)
	elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
		porneste()
	end
end)

-- programInitial: lista de data trecută, ca la „Încearcă din nou” copilul doar s-o corecteze.
-- noiBlocuri: { { Text, Culoare?, Iconita?, Scurt? } } (Iconita = id de imagine albă, pusă lângă
-- text; Scurt = textul pentru pașii mici, când programul nu încape altfel)
-- noiTexte (opțional): { Blocuri, Program, Gol, Indiciu, Porneste, Selectare }; lipsă = textele din
-- Studio. Selectare = true: atingerea alege pasul (vezi începutul fișierului).
-- unic = true: un bloc poate apărea o singură dată în listă (de ex. filtrele de pe zid)
function Program.Arata(noiBlocuri, maximPasi, programInitial, noulLaPorneste, noiTexte, unic)
	blocuri, maxim, laPorneste = noiBlocuri, maximPasi, noulLaPorneste
	laSchimbare = nil -- fiecare mecanică își pune din nou ascultătorul (Program.CandSeSchimba)
	unicBloc = unic == true
	program = if programInitial then table.clone(programInitial) else {}
	inserare, selectat = nil, nil
	texte = setmetatable(noiTexte or {}, { __index = IMPLICIT })
	cuSelectare = texte.Selectare == true and butonSterge ~= nil
	gol.Text = texte.Gol
	butonPorneste.Eticheta.Text = majuscule(texte.Porneste)
	-- locul lui ȘTERGE e liber tot timpul, ca să nu se miște comenzile când alegi un pas
	listaBlocuri.Size = if cuSelectare
		then LATIME_BLOCURI - UDim2.fromOffset(LOC_STERGE, 0) else LATIME_BLOCURI
	gui.Enabled = true
	deseneazaBlocuri()
	redeseneaza()
end

function Program.Ascunde()
	gui.Enabled = false
	laPorneste = nil
	laSchimbare = nil
end

-- „functie(program, pasulAles)” e chemată la fiecare schimbare a listei (și imediat, o dată), de ex.
-- ca tabla curbelor din Balance Park să arate pe loc ce aduce fiecare exemplu
function Program.CandSeSchimba(functie)
	laSchimbare = functie
	if functie then
		functie(table.clone(program), selectat)
	end
end

return Program
