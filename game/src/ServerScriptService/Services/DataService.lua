-- Profilul fiecărui jucător: încărcare, salvare și acces.
-- Dacă încărcarea eșuează (de ex. în Studio fără acces la API), profilul
-- rămâne doar în memorie și nu se salvează, ca să nu suprascrie date reale; copilul
-- primește atunci o notificare că progresul de azi nu se salvează.
--
-- Salvarea folosește UpdateAsync și COMBINĂ profilul salvat cu cel din memorie, în loc
-- să-l suprascrie: dacă același cont a fost pe alt server între timp (două dispozitive,
-- sau o salvare întârziată a serverului vechi), progresul nu se pierde. Tot ce ține de
-- progres doar crește (XP, niveluri deblocate, stele, carduri, intro văzut), deci se ia
-- maximul; aspectul robotului, numele și stilul sunt cele din memorie (ultima alegere).
-- Ca să nu consumăm bugetul de scrieri al serverului, un jucător se salvează cel mult o
-- dată la PAUZA_SALVARE secunde; o cerere venită mai devreme se amână. La ieșire și la
-- închiderea serverului se salvează imediat.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local NUME_STORE = "Profiluri_v1"
local INCERCARI = 4
local PAUZA_SALVARE = 30 -- secunde între două salvări ale aceluiași jucător

local DataService = {}

local store = nil
local profiluri = {} -- [Player] = { Date = table, Salvabil = boolean, Ultima = os.clock(), Amanata = bool }

local function profilNou()
	return {
		Versiune = 1,
		-- Aspect = piesele alese în Atelier (Config.Robot.Piese)
		Robot = { Nume = "", Aspect = table.clone(Config.Robot.AspectImplicit) },
		XP = 0,
		Stil = "Simplu", -- sau „Detaliat” (Config.StiluriExplicatie)
		Concepte = {}, -- [concept] = { Scor, Incercari }
		Progres = {}, -- [mecanică cu niveluri] = { Deblocat = nivel, Puncte = { [nivel] = 1..3 } }
		IntroVazut = false, -- cutscene-ul de deschidere se joacă o singură dată
		Carduri = {}, -- [id card din Shared/Carduri] = { Memorie, Data }: cardurile adunate (Services/CarduriService)
	}
end

-- Adaugă câmpurile lipsă dintr-un profil salvat de o versiune mai veche.
local function completeaza(date, implicit)
	for cheie, valoare in implicit do
		if date[cheie] == nil then
			date[cheie] = valoare
		elseif type(valoare) == "table" and type(date[cheie]) == "table" then
			completeaza(date[cheie], valoare)
		end
	end
	return date
end

-- Stelele pe niveluri au chei numerice; după o salvare în DataStore pot reveni ca text
-- („1”, „2”). Le aducem înapoi la numere, ca un tabel să nu aibă chei amestecate.
local function cheiNumerice(puncte)
	local curat = {}
	for nivel, stele in puncte do
		local n = tonumber(nivel)
		if n and type(stele) == "number" then
			curat[n] = math.max(curat[n] or 0, stele)
		end
	end
	return curat
end

local function normalizeaza(date)
	if type(date.Progres) == "table" then
		for _, p in date.Progres do
			if type(p) == "table" and type(p.Puncte) == "table" then
				p.Puncte = cheiNumerice(p.Puncte)
			end
		end
	end
	return date
end

-- Combină profilul salvat (vechi) cu cel din memorie (nou); vezi comentariul de sus.
local function combina(vechi, nou)
	if type(vechi) ~= "table" then
		return nou
	end
	normalizeaza(vechi)
	nou.XP = math.max(nou.XP or 0, vechi.XP or 0)
	nou.IntroVazut = nou.IntroVazut or vechi.IntroVazut == true
	for mecanica, pv in vechi.Progres or {} do
		local pn = nou.Progres[mecanica]
		if type(pv) == "table" then
			if not pn then
				nou.Progres[mecanica] = pv
			else
				pn.Deblocat = math.max(pn.Deblocat or 1, pv.Deblocat or 1)
				pn.Puncte = pn.Puncte or {}
				for nivel, stele in pv.Puncte or {} do
					pn.Puncte[nivel] = math.max(pn.Puncte[nivel] or 0, stele)
				end
			end
		end
	end
	for concept, cv in vechi.Concepte or {} do
		local cn = nou.Concepte[concept]
		if type(cv) == "table" and (not cn or (cv.Incercari or 0) > (cn.Incercari or 0)) then
			nou.Concepte[concept] = cv
		end
	end
	for card, valoare in vechi.Carduri or {} do
		if nou.Carduri[card] == nil then
			nou.Carduri[card] = valoare
		end
	end
	return nou
end

local function cheie(player)
	return "u_" .. player.UserId
end

local function cuReincercari(functie)
	local ok, rezultat
	for incercare = 1, INCERCARI do
		ok, rezultat = pcall(functie)
		if ok then
			return true, rezultat
		end
		if incercare < INCERCARI then
			task.wait(incercare)
		end
	end
	return false, rezultat
end

function DataService.Init()
	local ok, rezultat = pcall(DataStoreService.GetDataStore, DataStoreService, NUME_STORE)
	if ok then
		store = rezultat
	else
		warn("[DataService] DataStore indisponibil, progresul nu se salvează:", rezultat)
	end

	game:BindToClose(function()
		local ramase = 0
		for player in profiluri do
			ramase += 1
			task.spawn(function()
				DataService.Salveaza(player, true)
				ramase -= 1
			end)
		end
		while ramase > 0 do
			task.wait()
		end
	end)
end

-- Încarcă profilul; întoarce nil dacă jucătorul a ieșit între timp.
-- Pentru teste în Studio: atributul „ProfilNou” pe Workspace dă un profil gol, ca al unui
-- copil care intră prima dată, care nu se salvează (profilul real rămâne neatins).
-- În jocul publicat nu are efect.
local function profilDeTest()
	return RunService:IsStudio() and Workspace:GetAttribute("ProfilNou") == true
end

function DataService.Incarca(player)
	local date, salvabil = nil, false
	if profilDeTest() then
		warn("[DataService] ProfilNou: profil gol, nesalvat (doar în Studio)")
	elseif store then
		local ok, rezultat = cuReincercari(function()
			return store:GetAsync(cheie(player))
		end)
		if ok then
			date, salvabil = rezultat, true
		else
			warn("[DataService] nu am putut încărca profilul, nu va fi salvat:", rezultat)
			-- copilul trebuie să afle (altfel crede că și-a pierdut progresul și joacă degeaba)
			player:SetAttribute("ProfilNesalvat", true)
		end
	end

	if player.Parent ~= Players then
		return nil
	end

	profiluri[player] = {
		Date = normalizeaza(completeaza(type(date) == "table" and date or {}, profilNou())),
		Salvabil = salvabil,
		Ultima = os.clock(),
	}
	return profiluri[player].Date
end

function DataService.Obtine(player)
	local profil = profiluri[player]
	return profil and profil.Date
end

local function scrie(player, profil)
	profil.Ultima = os.clock()
	local ok, eroare = cuReincercari(function()
		store:UpdateAsync(cheie(player), function(vechi)
			return combina(vechi, profil.Date), { player.UserId }
		end)
	end)
	if not ok then
		warn("[DataService] salvare eșuată:", eroare)
	end
end

-- Salvează acum (acum = true: la ieșire și la închiderea serverului) sau cel mult o dată
-- la PAUZA_SALVARE secunde (după lecții, la numirea robotului...).
function DataService.Salveaza(player, acum)
	local profil = profiluri[player]
	if not (profil and profil.Salvabil and store) then
		return
	end
	local asteptare = PAUZA_SALVARE - (os.clock() - profil.Ultima)
	if acum or asteptare <= 0 then
		scrie(player, profil)
	elseif not profil.Amanata then
		profil.Amanata = true
		task.delay(asteptare, function()
			profil.Amanata = false
			if profiluri[player] == profil then -- n-a ieșit între timp (la ieșire s-a salvat)
				scrie(player, profil)
			end
		end)
	end
end

function DataService.Descarca(player)
	DataService.Salveaza(player, true)
	profiluri[player] = nil
end

return DataService
