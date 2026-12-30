-- Lecțiile în curs: una pe jucător. Serverul păstrează lecția completă (cu
-- etichete și răspunsuri); clientul primește doar ce trebuie să afișeze.
-- Fiecare stație din Workspace.Statii poartă numele mecanicii ei. Lecția pornește
-- când copilul trece prin ușa modulului: stația are o piesă invizibilă „Intrare”
-- (chiar după ușă, cu fața spre interiorul modulului) și una „Iesire” (în modul,
-- lângă ușă, cu fața spre tunel), unde copilul e adus când închide lecția.
-- Intrarea reacționează doar la cine intră, nu și la cine iese din modul.
-- O mecanică cu niveluri își alege singură lecția (funcția Alege); celelalte iau
-- o lecție de rezervă.
--
-- Interfața comună a mecanicilor (modulele din ServerScriptService/Mecanici):
--   Vizualizare(lectie) -> ce primește clientul la început (fără răspunsuri)
--   Actiuni[nume](sesiune, profil, ...) -> răspunsul pentru client; la final setează
--     sesiune.Terminata și sesiune.Final = { Corecte, Total, Acuratete, Explicatie, ... }
--   Alege(profil, nivel) (opțional) -> lecția nivelului cerut, pentru mecanicile cu niveluri
--   Progres(profil) (opțional) -> text scurt („Nivelul 2 din 6”) pentru „Vrei să începi?”
--   ListaNiveluri (opțional) -> tabelul nivelurilor (cu Titlu); cu el, „Vrei să începi?”
--     arată butoanele nivelurilor, ca un copil să poată relua orice nivel deblocat

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local RobotService = require(script.Parent.RobotService)
local FeedbackService = require(script.Parent.FeedbackService)
local Statistici = require(script.Parent.Statistici)
local Config = require(ReplicatedStorage.Shared.Config)
local Rezerva = require(script.Parent.Parent.Lectii.Rezerva)

local Mecanici = {}
for _, modul in script.Parent.Parent.Mecanici:GetChildren() do
	local mecanica = require(modul)
	if mecanica.Actiuni then
		Mecanici[modul.Name] = mecanica
	end
end

local XP_LECTIE = 10
local XP_REUSITA = 15 -- în plus, proporțional cu cât de bine a mers (la fel la toate mecanicile)
local PAUZA_START = 1 -- secunde între două porniri de lecție

local Remotes = ReplicatedStorage.Remotes

local LessonService = {}

local sesiuni = {} -- [Player] = { Lectie, Mecanica, Terminata, Final, Jucator, ...starea mecanicii }
local ultimulStart = {} -- [Player] = os.clock()

-- Deocamdată doar lecțiile de rezervă; aici va intra alegerea adaptivă (cap. 6).
local function alegeLectie(numeMecanica, _profil)
	local potrivite = {}
	for _, lectie in Rezerva do
		if lectie.Mecanica == numeMecanica then
			table.insert(potrivite, lectie)
		end
	end
	if #potrivite == 0 then
		return nil
	end
	return potrivite[math.random(#potrivite)]
end

-- Recordul copilului pe nivelul lecției (cele mai bune puncte, 1–3), sau nil dacă nu l-a
-- mai jucat. Toate mecanicile cu niveluri îl țin în profil.Progres[mecanică].Puncte[nivel].
local function recordul(profil, lectie)
	local p = lectie.Nivel and profil.Progres and profil.Progres[lectie.Mecanica]
	return p and p.Puncte and p.Puncte[lectie.Nivel]
end

-- Ce piese și culori din Atelier s-au deblocat chiar acum (după stele sau după nivelul
-- trecut)? Progresul de dinainte e cel de acum, cu recordul vechi pus la loc pe nivelul
-- jucat. Întoarce o frază pentru ecranul de final, sau nil.
local function deblocariNoi(profil, lectie, recordInainte)
	local p = lectie.Nivel and profil.Progres and profil.Progres[lectie.Mecanica]
	if not (p and p.Puncte) then
		return nil
	end
	local acum = p.Puncte[lectie.Nivel]
	if acum == recordInainte then
		return nil -- recordul nu s-a schimbat, deci nici deblocările
	end
	local dupa = Statistici.Progres(profil)
	p.Puncte[lectie.Nivel] = recordInainte
	local inainte = Statistici.Progres(profil)
	p.Puncte[lectie.Nivel] = acum
	local piese, culori = {}, {}
	for _, categorie in Config.Robot.Piese do
		for _, optiune in categorie.Optiuni do
			if optiune.Deblocare and Config.Robot.Deblocat(optiune, dupa)
				and not Config.Robot.Deblocat(optiune, inainte) then
				table.insert(if categorie.Id == "Culoare" then culori else piese, optiune.Nume)
			end
		end
	end
	local fraze = {}
	if #piese > 0 then
		table.insert(fraze, (if #piese == 1 then "Piesă nouă" else "Piese noi") .. " în Atelier: " .. table.concat(piese, ", ") .. "!")
	end
	if #culori > 0 then
		table.insert(fraze, (if #culori == 1 then "Culoare nouă" else "Culori noi") .. " în Atelier: " .. table.concat(culori, ", ") .. "!")
	end
	return if #fraze > 0 then table.concat(fraze, " ") else nil
end

-- XP doar pentru progres real: la prima încercare a unui nivel sau când îți bați recordul.
-- (La ateliere, copiii reluau același nivel doar pentru XP: „la final poți lua XP infinit”.)
-- recordInainte = recordul citit înainte ca mecanica să-l actualizeze.
local function recompenseaza(player, profil, lectie, final, recordInainte)
	local concept = profil.Concepte[lectie.Concept] or { Scor = 0, Incercari = 0 }
	concept.Scor = concept.Scor * 0.5 + final.Acuratete * 0.5
	concept.Incercari += 1
	profil.Concepte[lectie.Concept] = concept

	local progres = recordInainte == nil or (final.Puncte ~= nil and final.Puncte > recordInainte)
	if progres then
		final.XP = XP_LECTIE + math.floor(XP_REUSITA * final.Acuratete + 0.5)
	else
		final.XP = 0
		final.Explicatie = (final.Explicatie or "") .. " (XP primești când îți bați recordul la nivelul ăsta.)"
	end
	profil.XP += final.XP
	local deblocat = deblocariNoi(profil, lectie, recordInainte)
	if deblocat then
		final.Deblocat = deblocat -- ecranul de final îl scrie sub explicație, auriu
	end
	RobotService.ActualizeazaStatistici(player)
	task.spawn(DataService.Salveaza, player)
	FeedbackService.Activitate(player, lectie, final) -- în tabelul workshopului
end

-- nivel (opțional): nivelul cerut de client, pentru mecanicile cu niveluri
function LessonService.Porneste(player, numeMecanica, nivel)
	local profil = DataService.Obtine(player)
	if not profil or type(numeMecanica) ~= "string" or not Mecanici[numeMecanica] then
		return
	end
	local acum = os.clock()
	if ultimulStart[player] and acum - ultimulStart[player] < PAUZA_START then
		return
	end
	ultimulStart[player] = acum

	local mecanica = Mecanici[numeMecanica]
	local lectie = if mecanica.Alege then mecanica.Alege(profil, if type(nivel) == "number" then nivel else nil)
		else alegeLectie(numeMecanica, profil)
	if not lectie then
		warn("[LessonService] nicio lecție pentru mecanica", numeMecanica)
		return
	end
	sesiuni[player] = { Lectie = lectie, Mecanica = mecanica, Terminata = false, Jucator = player }
	-- cât are o lecție pornită, clientul îi ascunde pe ceilalți jucători (Mecanici/Comun)
	player:SetAttribute("InLectie", true)
	Remotes.LectieNoua:FireClient(player, mecanica.Vizualizare(lectie))
end

-- Limita de acțiuni: toate acțiunile vin din apăsări de butoane, deci un copil nu ajunge
-- nici pe departe la ea. Ține în frâu un client modificat care ar cere în buclă simulări
-- grele (evoluția din Precision Track, antrenamentul cu 400 de episoade...) și ar încetini
-- serverul pentru toți. „Găleată cu jetoane”: maxim ACTIUNI_RAFALA deodată, apoi
-- ACTIUNI_PE_SECUNDA.
local ACTIUNI_RAFALA = 15
local ACTIUNI_PE_SECUNDA = 6
local jetoane = {} -- [Player] = { Numar, Ultima }
local function arVoie(player)
	local acum = os.clock()
	local j = jetoane[player]
	if not j then
		j = { Numar = ACTIUNI_RAFALA, Ultima = acum }
		jetoane[player] = j
	end
	j.Numar = math.min(ACTIUNI_RAFALA, j.Numar + (acum - j.Ultima) * ACTIUNI_PE_SECUNDA)
	j.Ultima = acum
	if j.Numar < 1 then
		return false
	end
	j.Numar -= 1
	return true
end

local function laActiune(player, actiune, ...)
	if not arVoie(player) then
		return nil
	end
	local s = sesiuni[player]
	local profil = DataService.Obtine(player)
	if not (s and profil) or s.Terminata or type(actiune) ~= "string" then
		return nil
	end
	local handler = s.Mecanica.Actiuni[actiune]
	if not handler then
		return nil
	end
	local recordInainte = recordul(profil, s.Lectie) -- mecanica îl actualizează la final
	local raspuns = handler(s, profil, ...)
	if s.Terminata and s.Final then
		recompenseaza(player, profil, s.Lectie, s.Final, recordInainte)
	end
	return raspuns
end

-- Nivelurile unei mecanici, pentru butoanele din „Vrei să începi?”:
--   { Curent = nivelul la care a ajuns, Lista = { { Titlu, Puncte?, Deschis }, ... } }
-- Toate mecanicile cu niveluri țin progresul la fel: profil.Progres[mecanică] =
-- { Deblocat, Puncte = { [nivel] = 1–3 } }. Atributul de test „ToateNivelurile” le deschide pe toate.
local function niveluriPentru(numeMecanica, profil)
	local mecanica = Mecanici[numeMecanica]
	local niveluri = mecanica and mecanica.ListaNiveluri
	if not niveluri then
		return nil
	end
	local p = profil.Progres[numeMecanica] or { Deblocat = 1, Puncte = {} }
	local puncte = p.Puncte or {}
	local toate = game:GetService("RunService"):IsStudio() and Workspace:GetAttribute("ToateNivelurile") == true -- doar în Studio
	local lista = {}
	for i, nivel in niveluri do
		table.insert(lista, {
			Titlu = nivel.Titlu or ("Nivelul %d"):format(i),
			Puncte = puncte[i] or puncte[tostring(i)], -- după salvare, cheile pot fi text
			Deschis = toate or i <= (p.Deblocat or 1),
		})
	end
	return { Curent = math.min(p.Deblocat or 1, #niveluri), Lista = lista }
end

-- La trecerea prin poartă, copilul primește întrebarea „Vrei să începi?” (UI/Oferta);
-- lecția pornește abia când apasă „Începe” (Remotes.CereLectie).
local ultimaOferta = {} -- [Player] = os.clock(), ca să nu apară de mai multe ori la o trecere
local function legaStatia(statie)
	local intrare = statie:WaitForChild("Intrare")
	intrare.Touched:Connect(function(atins)
		if atins.Name ~= "HumanoidRootPart" then
			return
		end
		-- cine iese din modul (merge împotriva feței Intrării) nu primește întrebarea
		if atins.AssemblyLinearVelocity:Dot(intrare.CFrame.LookVector) < -1 then
			return
		end
		local player = Players:GetPlayerFromCharacter(atins.Parent)
		local profil = player and DataService.Obtine(player)
		-- o singură lecție odată; în timpul ei, copilul se poate plimba prin zonă
		if not profil or sesiuni[player] then
			return
		end
		local acum = os.clock()
		if ultimaOferta[player] and acum - ultimaOferta[player] < 3 then
			return
		end
		ultimaOferta[player] = acum
		local mecanica = Mecanici[statie.Name]
		local panou = statie:FindFirstChild("Panou")
		local ecran = panou and panou:FindFirstChild("Ecran")
		Remotes.OfertaLectie:FireClient(player, statie.Name, {
			Titlu = if ecran and ecran:FindFirstChild("Titlu") then ecran.Titlu.Text else statie.Name,
			Text = if ecran and ecran:FindFirstChild("Subtitlu") then ecran.Subtitlu.Text else "",
			Progres = if mecanica and mecanica.Progres then mecanica.Progres(profil) else nil,
			Niveluri = niveluriPentru(statie.Name, profil),
		})
	end)
end

-- Locul din nucleu din fața benzii rulante care duce la modulul stației: modulul are în
-- Workspace.StatiaNeuron atributele Usa (ușa dinspre tunel) și Directie (dinspre nucleu
-- spre modul); tunelul are ~49 de studs, deci nucleul începe la Usa − Directie × 49.
local DIN_USA_IN_NUCLEU = 56
local function inFataBenzii(statie)
	local statia = Workspace:FindFirstChild("StatiaNeuron")
	local intrare = statie:FindFirstChild("Intrare")
	if not (statia and intrare) then
		return nil
	end
	-- modulul cel mai apropiat de intrarea stației
	local modul, distMin = nil, math.huge
	for _, m in statia:GetChildren() do
		local centru = m:GetAttribute("Centru")
		if centru and m:GetAttribute("Usa") then
			local d = (Vector3.new(centru.X, 0, centru.Z) - Vector3.new(intrare.Position.X, 0, intrare.Position.Z)).Magnitude
			if d < distMin then
				modul, distMin = m, d
			end
		end
	end
	if not modul then
		return nil
	end
	local usa, dir = modul:GetAttribute("Usa"), modul:GetAttribute("Directie")
	local loc = usa - dir * DIN_USA_IN_NUCLEU + Vector3.new(0, 3, 0)
	-- cu fața spre bandă, ca să poată intra din nou
	return CFrame.lookAt(loc, loc + dir)
end

-- Copilul a închis lecția: îl aducem în nucleu, în fața benzii spre modul, cu fața spre ea.
-- Întrebarea „Vrei să începi?” apare doar când intră în modul pe bandă (vezi legaStatia),
-- așa că din fața benzii poate porni din nou nivelul.
local function laOprire(player)
	local s = sesiuni[player]
	sesiuni[player] = nil
	player:SetAttribute("InLectie", nil)
	if not s then
		return
	end
	local statie = Workspace.Statii:FindFirstChild(s.Lectie.Mecanica)
	local personaj = player.Character
	if not (statie and personaj) then
		return
	end
	local loc = inFataBenzii(statie)
	if loc then
		personaj:PivotTo(loc)
	elseif statie:FindFirstChild("Iesire") then
		personaj:PivotTo(statie.Iesire.CFrame + Vector3.new(0, 3, 0))
	end
end

function LessonService.Init()
	Remotes.ActiuneLectie.OnServerInvoke = laActiune
	Remotes.CereLectie.OnServerEvent:Connect(LessonService.Porneste)
	Remotes.OpresteLectia.OnServerEvent:Connect(laOprire)
	-- „Nu acum” la întrebarea de la intrare: înapoi în nucleu, în fața benzii spre modul
	Remotes.RefuzaOferta.OnServerEvent:Connect(function(player, numeMecanica)
		if sesiuni[player] or type(numeMecanica) ~= "string" then
			return
		end
		local statie = Workspace.Statii:FindFirstChild(numeMecanica)
		local loc = statie and inFataBenzii(statie)
		if loc and player.Character then
			player.Character:PivotTo(loc)
		end
	end)

	-- Stațiile sunt construite în Studio
	task.spawn(function()
		local statii = Workspace:WaitForChild("Statii")
		for _, statie in statii:GetChildren() do
			task.spawn(legaStatia, statie)
		end
		statii.ChildAdded:Connect(legaStatia)
	end)
end

function LessonService.Scoate(player)
	sesiuni[player] = nil
	ultimulStart[player] = nil
	ultimaOferta[player] = nil
	jetoane[player] = nil
end

return LessonService
