-- Feedback-ul copiilor (din UI/Feedback) și activitatea lor în joc, pentru workshopuri.
-- Totul ajunge în tabelul Google „StartONG AI – feedback workshop” printr-un script
-- Google (tools/feedback/Feedback.gs), iar feedback-ul se păstrează și într-un DataStore,
-- ca rezervă dacă tabelul nu răspunde.
--
-- Jocul e public, dar tabelul e pentru ateliere. De aceea:
--   - activitatea (fiecare nivel jucat) se trimite doar pentru conturile de atelier
--     (PunctulITuser1–12, vezi PREFIX_ATELIER); copiii din jocul public nu apar acolo;
--   - la feedback, numele contului apare doar pentru conturile de atelier; pentru restul
--     trimitem un cod anonim („J-3f9a1c”), același pentru același jucător, ca să vedem
--     dacă mai multe păreri vin de la același copil, fără să aflăm cine e;
--   - cel mult MAX_PE_MINUT rânduri pe minut de pe un server, ca tabelul să nu fie inundat.
--
-- Siguranță (textul scris de copii):
--   - nu cerem nume sau alte date personale;
--   - mesajul liber trece obligatoriu prin filtrul Roblox (TextService) înainte de orice;
--     dacă filtrarea eșuează, mesajul nu se salvează deloc;
--   - mesajul nu apare niciodată în joc, nici altor jucători, nici înapoi copilului;
--   - totul e verificat aici, pe server: note 1–5, variante doar din lista de mai jos,
--     maximum 200 de caractere, cel mult un feedback pe minut și 5 pe sesiune.
--
-- Linkul scriptului Google (aplicația web, se termină în /exec) și cheia lui NU stau nici
-- în cod, nici în place: place-ul poate fi descărcat de oricine (open source). Stau în
-- DataStore-ul „Configurare", cheia „Feedback" = { Url = "...", Cheie = "..." }, pe care îl
-- vede doar jocul nostru (o copie a place-ului e alt joc, cu DataStore-urile lui goale).
-- Se pun o singură dată, din Studio (Command Bar, cu acces la API pornit):
--   game:GetService("DataStoreService"):GetDataStore("Configurare")
--     :SetAsync("Feedback", { Url = "<linkul /exec>", Cheie = "<cheia>" })
-- Rezervă veche: un StringValue ServerStorage.FeedbackUrl (cu atributul „Cheie"), dacă
-- există. Fără link, feedback-ul se salvează doar în DataStore-ul de feedback.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TextService = game:GetService("TextService")

local FeedbackService = {}

-- Ce se poate alege: jocurile notate și variantele de la „Ce nu ți-a plăcut?”
local Optiuni = require(ReplicatedStorage.Shared.FeedbackOptiuni)

local NUME_LINK = "FeedbackUrl" -- rezerva veche: StringValue în ServerStorage cu linkul
local MAX_CARACTERE = Optiuni.MaxCaractere
local PAUZA = 60 -- secunde între două feedback-uri ale aceluiași jucător
local MAX_PE_SESIUNE = 5
local PREFIX_ATELIER = "PunctulITuser" -- conturile de la ateliere (rolul Tester din grup)
local MAX_PE_MINUT = 20 -- rânduri trimise în tabel de pe un server, pe minut

local ultimul = {} -- [Player] = os.clock() la ultimul feedback
local numar = {} -- [Player] = câte feedback-uri a trimis în sesiunea asta
local store = nil
local avertizat = false -- lipsa linkului se spune o singură dată în Output
local trimise = { Minut = 0, Numar = 0 } -- câte rânduri au plecat în minutul curent
local configurare = nil -- { Url, Cheie }, citită o singură dată pe server (vezi linkTabel)

-- Linkul complet spre tabel (cu cheia), sau "" dacă nu e pus nicăieri
local function linkTabel()
	if configurare == nil then
		local ok, date = pcall(function()
			return DataStoreService:GetDataStore("Configurare"):GetAsync("Feedback")
		end)
		if ok and type(date) == "table" and type(date.Url) == "string" then
			configurare = { Url = date.Url, Cheie = date.Cheie }
		else
			local valoare = ServerStorage:FindFirstChild(NUME_LINK)
			configurare = {
				Url = if valoare and valoare:IsA("StringValue") then valoare.Value else "",
				Cheie = valoare and valoare:GetAttribute("Cheie"),
			}
			if not ok then
				configurare = nil -- DataStore-ul n-a răspuns: mai încercăm la următorul rând
				return ""
			end
		end
	end
	local url = configurare.Url
	local cheie = configurare.Cheie
	if type(cheie) == "string" and cheie ~= "" and not url:find("?cheie=", 1, true) then
		url ..= "?cheie=" .. cheie
	end
	return url
end

-- Contul e de la atelier? (acolo Vlad trece de mână ce copil a stat pe ce cont)
local function eDeAtelier(player)
	return player.Name:sub(1, #PREFIX_ATELIER) == PREFIX_ATELIER
end

-- Ce scriem în coloana „Cont”: numele la ateliere, altfel un cod anonim stabil
local function contPentruTabel(player)
	if eDeAtelier(player) then
		return player.Name
	end
	-- amestecăm UserId-ul (înmulțire cu un număr mare, modulo 2^32): același copil are
	-- mereu același cod, dar din cod nu se vede contul
	return ("J-%06x"):format((player.UserId * 2654435761) % 4294967296 // 256)
end

-- Trimite un rând în tabelul Google (în fundal; o eroare doar se scrie în Output)
local function catreTabel(date)
	local minut = os.time() // 60
	if trimise.Minut ~= minut then
		trimise.Minut, trimise.Numar = minut, 0
	end
	if trimise.Numar >= MAX_PE_MINUT then
		return -- prea multe deodată; feedback-ul rămâne oricum în DataStore
	end
	trimise.Numar += 1
	task.spawn(function()
		local url = linkTabel()
		if not url:match("^https://script%.google%.com/") then
			-- fără link: rămâne doar copia din DataStore
			if not avertizat then
				avertizat = true
				warn("[FeedbackService] lipsește linkul tabelului (DataStore Configurare/Feedback); feedback-ul rămâne doar în DataStore")
			end
			return
		end
		local ok, rezultat = pcall(HttpService.PostAsync, HttpService, url, HttpService:JSONEncode(date),
			Enum.HttpContentType.ApplicationJson)
		if not ok then
			-- Apps Script răspunde cu o redirecționare, pe care Roblox o urmează tot cu POST și
			-- primește 405. Rândul e deja scris până atunci, deci 405 înseamnă „trimis”.
			if not tostring(rezultat):find("405", 1, true) then
				warn("[FeedbackService] tabelul nu a răspuns:", rezultat)
			end
		elseif not tostring(rezultat):find('"ok":true', 1, true) then
			warn("[FeedbackService] tabelul a refuzat rândul:", tostring(rezultat):sub(1, 200))
		end
	end)
end

-- Filtrul Roblox pentru textul copilului. Întoarce nil dacă nu s-a putut filtra.
local function filtreaza(player, text)
	local ok, rezultat = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
			:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		warn("[FeedbackService] filtrarea a eșuat:", rezultat)
		return nil
	end
	return rezultat
end

-- Verifică și curăță ce a trimis clientul. Întoarce datele pentru tabel sau nil + motivul.
local function valideaza(player, primit)
	if type(primit) ~= "table" then
		return nil, "Ceva n-a mers. Mai încearcă o dată."
	end
	local note = {}
	local areCeva = false
	if type(primit.Note) == "table" then
		for _, joc in Optiuni.Jocuri do
			local n = primit.Note[joc.Id]
			if type(n) == "number" and n == math.floor(n) and n >= 1 and n <= 5 then
				note[joc.Id] = n
				areCeva = true
			end
		end
	end
	local alese = {}
	if type(primit.NuAPlacut) == "table" then
		for _, varianta in Optiuni.NuAPlacut do
			if primit.NuAPlacut[varianta.Id] == true then
				table.insert(alese, varianta.Text)
				areCeva = true
			end
		end
	end
	local mesaj = ""
	if type(primit.Mesaj) == "string" then
		mesaj = primit.Mesaj:gsub("[%c]", " "):gsub("^%s+", ""):gsub("%s+$", "")
		if utf8.len(mesaj) == nil then
			return nil, "Mesajul are caractere ciudate. Scrie-l din nou."
		end
		if utf8.len(mesaj) > MAX_CARACTERE then
			mesaj = mesaj:sub(1, utf8.offset(mesaj, MAX_CARACTERE + 1) - 1)
		end
		if mesaj ~= "" then
			local filtrat = filtreaza(player, mesaj)
			if not filtrat then
				return nil, "Nu am putut trimite mesajul acum. Mai încearcă peste un minut."
			end
			mesaj = filtrat
			areCeva = true
		end
	end
	if not areCeva then
		return nil, "Alege măcar o notă sau o variantă."
	end
	return {
		Tip = "Feedback",
		Cont = contPentruTabel(player),
		Note = note,
		NuAPlacut = table.concat(alese, "; "),
		Mesaj = mesaj,
	}
end

local function laFeedback(player, primit)
	local acum = os.clock()
	if ultimul[player] and acum - ultimul[player] < PAUZA then
		return { Ok = false, Mesaj = "Ai trimis deja. Mai poți trimite peste un minut." }
	end
	if (numar[player] or 0) >= MAX_PE_SESIUNE then
		return { Ok = false, Mesaj = "Mulțumim! Ai trimis deja destule păreri azi." }
	end
	local date, motiv = valideaza(player, primit)
	if not date then
		return { Ok = false, Mesaj = motiv }
	end
	ultimul[player] = acum
	numar[player] = (numar[player] or 0) + 1

	-- Rezerva în DataStore (o cheie nouă pentru fiecare feedback)
	if store then
		task.spawn(function()
			local cheie = ("%d_%d_%d"):format(player.UserId, os.time(), numar[player])
			local copie = table.clone(date)
			copie.Data = os.time()
			local ok, eroare = pcall(store.SetAsync, store, cheie, copie, { player.UserId })
			if not ok then
				warn("[FeedbackService] DataStore:", eroare)
			end
		end)
	end
	catreTabel(date)
	return { Ok = true }
end

-- Activitatea: rezultatul unui nivel (din LessonService), pentru tabul Activitate.
-- Doar pentru conturile de atelier (vezi sus).
function FeedbackService.Activitate(player, lectie, final)
	if not eDeAtelier(player) then
		return
	end
	catreTabel({
		Tip = "Activitate",
		Cont = player.Name,
		Joc = lectie.Mecanica,
		Nivel = lectie.Nivel,
		Puncte = final.Puncte,
		Corecte = final.Corecte,
		Total = final.Total,
		Card = if final.Card and final.CardAlgoritm then final.Card .. ", " .. final.CardAlgoritm
			else final.Card or final.CardAlgoritm,
	})
end

function FeedbackService.Init()
	local ok, rezultat = pcall(DataStoreService.GetDataStore, DataStoreService, "Feedback")
	if ok then
		store = rezultat
	else
		warn("[FeedbackService] fără DataStore (în Studio, activează API Services):", rezultat)
	end
	ReplicatedStorage.Remotes.TrimiteFeedback.OnServerInvoke = laFeedback
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		ultimul[player] = nil
		numar[player] = nil
	end)
end

return FeedbackService
