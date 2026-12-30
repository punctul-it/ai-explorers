-- Cutscene-ul de deschidere: răspunde la „de ce joc asta?” înainte de primul minijoc.
-- Zborul spre Stația Neuron, Dot care îl primește pe copil, Atelierul (dacă robotul
-- nu are încă nume), robotul care „nu știe încă nimic”, turul modulelor și drumul
-- spre primul modul. Se joacă o singură dată: serverul ține minte în profil
-- (IntroVazut). Atributul „IntroMereu” pe Workspace îl joacă la fiecare intrare
-- (util la demonstrații și cât lucrăm la el).
-- Textele urmează docs/ton-texte.md: scurte, cu energie.
-- Începutul are mai multe variante, alese cu atributul „VariantaIntro” pe Workspace:
-- „Hiperspatiu” (implicită, aleasă de Vlad: Dot cheamă prin radio, motorul se încarcă,
-- salt prin hiperspațiu, stația se aprinde la sosire; până în stație totul merge singur,
-- fără atingeri), „Neuron” (stația se aprinde sală cu sală), „Alarma” (stația a rămas
-- fără AI, Dot cere ajutor, sălile revin una câte una) și „Trailer” (tăieturi rapide prin
-- săli, cu cuvinte mari).
-- Efectele speciale sunt în Cutscene/Efecte.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Cutscene = require(script.Parent:WaitForChild("Cutscene"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Atelier = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Atelier"))
local NeuronExterior = require(script.Parent.Parent:WaitForChild("Harta"):WaitForChild("NeuronExterior"))
local Efecte = require(script.Parent:WaitForChild("Efecte"))
local Dot = require(script.Parent.Parent:WaitForChild("Harta"):WaitForChild("Dot"))
local Capsula = require(script.Parent:WaitForChild("Capsula"))
local RunService = game:GetService("RunService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local jucator = Players.LocalPlayer

local C = Vector3.new(0, 300, 400) -- centrul nucleului (vezi tools/statia)
local SUS = Vector3.yAxis

local Intro = {}

local function statia()
	return Workspace:WaitForChild("StatiaNeuron")
end

-- Cadru pe Dot, din fața lui (Dot privește în direcția pivotului)
local function cadruDot()
	local dot = statia():WaitForChild("Miez"):WaitForChild("Dot")
	local cf, marime = dot:GetBoundingBox()
	local fata = dot:GetPivot().LookVector * Vector3.new(1, 0, 1)
	return CFrame.lookAt(cf.Position + fata.Unit * 13 + SUS * 1.5, cf.Position + SUS * (marime.Y * 0.15))
end

-- Cadru pe robotul copilului, din față
local function cadruRobot()
	local robot = RobotClient.Asteapta()
	local pivot = robot:GetPivot()
	local fata = pivot.LookVector * Vector3.new(1, 0, 1)
	return CFrame.lookAt(pivot.Position + fata.Unit * 9 + SUS * 1.5, pivot.Position + SUS * 0.5)
end

-- Turul modulelor e filmat din interior, ca de o dronă: Dot zboară din nucleu prin
-- tunel până în modul, camera îl urmărește, apoi Dot se întoarce și prezintă.
-- Fiecare modul are în Workspace.StatiaNeuron atributele Usa (ușa dinspre tunel) și
-- Directie (dinspre nucleu spre modul); tunelul are ~48 de studs.
-- Culoarea fiecărei săli (aceeași ca neonul din sală), pentru liniile titlului
local CULORI_SALI = {
	Modul_ScanLab = Color3.fromHex("5aa6ff"), Modul_BrainGym = Color3.fromHex("78d6a0"),
	Modul_BalancePark = Color3.fromHex("ffc560"), Modul_PrecisionTrack = Color3.fromHex("c9a2ff"),
	Modul_ShieldBase = Color3.fromHex("ff7584"), Modul_Arena = Color3.fromHex("ff9a3c"),
}

local INALTIME_DOT = 7 -- la ce înălțime de podea zboară Dot (cât un om, sub panourile tunelului)
local IN_SPATE, CAMERA_SUS = 12, 2.5 -- unde stă camera față de Dot (ca drona din Cutscene)

local function geometrie(nume)
	local m = statia():WaitForChild(nume)
	return m:GetAttribute("Usa"), m:GetAttribute("Directie")
end

-- După intro, copilul începe în fața benzii spre Scan Lab, cu fața spre ea, cum îi
-- spune Dot (același loc ca la „Nu acum”, vezi LessonService)
local function laBandaScanLab()
	local personaj = jucator.Character
	if not personaj then
		return
	end
	local usa, d = geometrie("Modul_ScanLab")
	local loc = usa - d * 56 + SUS * 3
	personaj:PivotTo(CFrame.lookAt(loc, loc + d))
end

-- De unde pleacă Dot: din nucleu, în fața tunelului spre modul
local function plecare(nume)
	local usa, d = geometrie(nume)
	return usa - d * 56 + SUS * INALTIME_DOT, d
end

-- Unde se oprește Dot: puțin în modul sau, la Arena (încă închisă), în tunel
local function oprire(nume, inTunel)
	local usa, d = geometrie(nume)
	return (if inTunel then usa - d * 10 else usa + d * 16) + SUS * INALTIME_DOT, d
end

local function traseu(nume, inTunel)
	return function()
		local usa, d = geometrie(nume)
		local puncte = { usa - d * 56, usa - d * 40, usa - d * 20 }
		if not inTunel then
			table.insert(puncte, usa - d * 4)
			table.insert(puncte, usa + d * 8)
		end
		for i, p in puncte do
			puncte[i] = p + SUS * INALTIME_DOT
		end
		table.insert(puncte, (oprire(nume, inTunel)))
		return { Puncte = puncte, CuDot = true }
	end
end

-- Camera cât vorbește Dot: în fața lui, puțin în stânga, privind spre dreapta lui, ca
-- Dot să stea într-o parte a cadrului și să se vadă modulul. „deriva” o mută încet,
-- ca să nu stea imaginea pe loc.
local function pozitiePrezentare(nume, inTunel, deriva)
	local p, d = oprire(nume, inTunel)
	local k = deriva or 0
	return p - d * (14 - k * 0.25) - d:Cross(SUS) * (2 + k * 0.25) + SUS * (2 - k * 0.04)
end

local function cadruPrezentare(nume, inTunel, deriva)
	return function()
		local p, d = oprire(nume, inTunel)
		return CFrame.lookAt(pozitiePrezentare(nume, inTunel, deriva), p + d * 5 + d:Cross(SUS) * 4 + SUS * 0.5)
	end
end

-- Prezentarea unui modul: Dot zboară până acolo, se întoarce spre cameră, apare
-- numele cu conceptul, apoi Dot spune ce faci acolo și ce înveți
local function prezinta(nume, titlu, sub, replici, inTunel)
	local pasi = {
		{ Fade = "negru", Durata = 0.4 },
		{ DotLa = function()
			local p, d = plecare(nume)
			return CFrame.lookAt(p, p + d)
		end, Durata = 0 },
		{ Camera = function()
			local p, d = plecare(nume)
			return CFrame.lookAt(p - d * IN_SPATE + SUS * CAMERA_SUS, p + SUS * 0.5)
		end, Durata = 0 },
		{ Fade = "imagine", Durata = 0.4 },
		{ Drona = traseu(nume, inTunel), Durata = if inTunel then 3.5 else 5 },
		{ DotLa = function()
			local p = oprire(nume, inTunel)
			local cam = pozitiePrezentare(nume, inTunel, 6) -- cu fața spre cameră
			return CFrame.lookAt(p, Vector3.new(cam.X, p.Y, cam.Z))
		end, Durata = 0.6 },
		{ Camera = cadruPrezentare(nume, inTunel, 0), Durata = 1.2 },
		{ Camera = cadruPrezentare(nume, inTunel, 12), Durata = 20, Asteapta = false },
		{ Titlu = titlu, Sub = sub, Durata = 2.2, Culoare = CULORI_SALI[nume] },
	}
	for _, r in replici do
		table.insert(pasi, { Replica = r, Vorbitor = "Dot" })
	end
	return pasi
end

local function robotFaraNume()
	return RobotClient.Asteapta():GetAttribute("Numit") ~= true
end

-- Atelierul se deschide și așteptăm până îl închide copilul (cu „Gata!”)
local function atelierul()
	local gui = jucator:WaitForChild("PlayerGui"):WaitForChild("Atelier")
	Atelier.Arata(true) -- din intro: preia camera de unde e (vezi UI/Atelier)
	task.wait(0.5)
	while gui.Enabled do
		gui:GetPropertyChangedSignal("Enabled"):Wait()
	end
end

-- ---------------- variantele de început ----------------
local SALI_IN_ORDINE = { "Modul_ScanLab", "Modul_BrainGym", "Modul_PrecisionTrack", "Modul_Arena", "Modul_BalancePark", "Modul_ShieldBase" }

-- Sălile se aprind una câte una (cu „pauza” între ele), fiecare cu nota ei, tot mai sus,
-- iar la final un acord (Efecte.Aprindere)
local function aprindeSalile(pasi, pauza)
	for k, sala in SALI_IN_ORDINE do
		table.insert(pasi, { Executa = function()
			NeuronExterior.Aprinde(sala)
			Efecte.Aprindere(k)
		end })
		table.insert(pasi, { Pauza = pauza })
	end
	table.insert(pasi, { Executa = function()
		Efecte.Aprindere("gata")
	end })
end

-- Mesajele radio ale lui Dot din drumul spre stație: se scriu singure în panoul de
-- transmisie (Efecte.Radio) și rămân „citire” secunde pe ecran, fără atingere
local LITERE_PE_SECUNDA = 40
local function mesajRadio(text, citire, primul)
	return {
		{ Executa = function()
			Efecte.Radio(text)
		end },
		{ Pauza = (utf8.len(text) or #text) / LITERE_PE_SECUNDA + (if primul then 0.35 else 0) + citire },
	}
end

local function adauga(pasi, altele)
	table.move(altele, 1, #altele, #pasi + 1, pasi)
end

-- Intrarea în stație, fără ecran negru: copilul intră ca un impuls într-un neuron.
-- Camera plonjează în miezul strălucitor de pe acoperiș, lumina lui umple ecranul, iar
-- din ea camera iese prin luminatorul din tavan, în holograma din mijlocul lobby-ului.
-- Coboară în spirală, cât luminile din tavan se aprind în valuri dinspre centru; o rază
-- de scanare trece prin lobby („ANTRENOR NOU DETECTAT”), iar Dot vine în zbor până în
-- fața copilului și face o tumbă. (Comun variantelor care încep afară.)
local CAMERA_LOBBY = C + Vector3.new(14, 9, 16) -- unde se oprește camera în lobby
local PRIVIRE_LOBBY = C + Vector3.new(0, 10, 0)
local CAPSULA = C + Vector3.new(26, 0, -20) -- capsula robotului, pe podeaua lobby-ului
local CAMERA_CAPSULA = C + Vector3.new(12, 6.5, -6)

-- Robotul iese din capsulă și se oprește exact unde îl vrea Atelierul (UI/Atelier: la
-- DISTANTA_ATELIER în fața copilului). Copilul (invizibil în intro) e mutat în fața
-- capsulei, cu fața spre ea, ca robotul să facă doar câțiva pași, nu să zboare prin tot
-- lobby-ul; camera merge lin până la cadrul Atelierului, care se deschide fără săritură.
local DISTANTA_ATELIER, CAMERA_ATELIER, DEPLASARE_ATELIER = 7, 5.5, 2.4 -- ca în UI/Atelier
local tintaIesire = nil -- Attachment-ul spre care iese robotul

local function locuriAtelier()
	local f = Vector3.new(CAMERA_CAPSULA.X - CAPSULA.X, 0, CAMERA_CAPSULA.Z - CAPSULA.Z).Unit
	local poz = CAPSULA + f * (7.5 + DISTANTA_ATELIER) + SUS * 3
	return CFrame.lookAt(poz, poz - f), f
end

local function cadruAtelier()
	local radacina = locuriAtelier()
	local robot = RobotClient.Asteapta()
	local centru = radacina * Vector3.new(0, RobotClient.Inaltime(), -DISTANTA_ATELIER)
	local deUitat = centru + SUS * ((robot:GetAttribute("Sus") or 2) / 3)
	local dinFata = radacina * Vector3.new(0, 0.8, -DISTANTA_ATELIER + CAMERA_ATELIER)
	return CFrame.lookAt(dinFata, deUitat) * CFrame.new(-DEPLASARE_ATELIER, 0, 0)
end

local function stergeTintaIesire()
	if tintaIesire then
		tintaIesire:Destroy()
		tintaIesire = nil
	end
end

local function iesireDinCapsula()
	return {
		{ Executa = function()
			local radacina, f = locuriAtelier()
			local personaj = jucator.Character
			if personaj then
				personaj:PivotTo(radacina)
			end
			stergeTintaIesire()
			Capsula.Elibereaza() -- capsula nu-l mai ține: robotul iese
			tintaIesire = Instance.new("Attachment")
			tintaIesire.Name = "IesireCapsula"
			tintaIesire.Parent = Workspace.Terrain
			local p = radacina * Vector3.new(0, RobotClient.Inaltime(), -DISTANTA_ATELIER)
			tintaIesire.WorldCFrame = CFrame.lookAt(p, p + f)
			RobotClient.Trimite(tintaIesire)
		end },
		{ Camera = cadruAtelier, Durata = 3 },
		{ Pauza = 0.3 },
	}
end

-- Dot zboară pe o curbă (Bezier pătratică prin „control”, ca să ocolească holograma),
-- cu fața în direcția zborului, și se oprește cu fața spre cameră
local function zborDot(control, tinta, durata)
	local start = Dot.Pivot()
	if not start then
		return
	end
	local p0 = start.Position
	local t0 = os.clock()
	local inainte = start.LookVector
	while true do
		local a = math.clamp((os.clock() - t0) / durata, 0, 1)
		local u = (1 - math.cos(a * math.pi)) / 2
		local poz = p0 * (1 - u) ^ 2 + control * (2 * u * (1 - u)) + tinta * u ^ 2
		local viteza = (control - p0) * (2 * (1 - u)) + (tinta - control) * (2 * u)
		local plan = Vector3.new(viteza.X, 0, viteza.Z)
		if plan.Magnitude > 0.5 then
			inainte = plan.Unit
		end
		-- spre final se întoarce spre cameră
		local spreCamera = Vector3.new(CAMERA_LOBBY.X - poz.X, 0, CAMERA_LOBBY.Z - poz.Z).Unit
		local fata = inainte:Lerp(spreCamera, math.clamp((a - 0.6) / 0.4, 0, 1))
		Dot.Muta(CFrame.lookAt(poz, poz + fata))
		if a >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
end

-- O tumbă: Dot se rotește o dată, peste cap, pe loc
local function tumbaDot(durata)
	local start = Dot.Pivot()
	if not start then
		return
	end
	local t0 = os.clock()
	while true do
		local a = math.clamp((os.clock() - t0) / durata, 0, 1)
		local u = (1 - math.cos(a * math.pi)) / 2
		local sus = math.sin(a * math.pi) * 1.5 -- sare puțin cât se rotește
		Dot.Muta(start * CFrame.new(0, sus, 0) * CFrame.Angles(-u * math.pi * 2, 0, 0))
		if a >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
end

local function plonjonSiDot(pasi, replici)
	adauga(pasi, {
		-- luminile din lobby se sting (de afară nu se vede), ca să se aprindă la intrare
		{ Executa = function()
			Efecte.LobbyStins(C)
		end },
		-- deasupra miezului, apoi plonjonul, tot mai repede
		{ Camera = CFrame.lookAt(C + Vector3.new(12, 78, 44), C + SUS * 30), Durata = 2.2 },
		{ Camera = CFrame.lookAt(C + Vector3.new(0, 36, 2), C + SUS * 22), Durata = 1.3,
			Stil = Enum.EasingStyle.Quad, Directie = Enum.EasingDirection.In },
		-- lumina miezului umple ecranul; din ea ieșim în hologramă
		{ Executa = function()
			NeuronExterior.Aprinde() -- dacă intro-ul a fost grăbit, stația rămâne aprinsă
			Efecte.Flash(1.1)
			Efecte.Sunet("Salt", 1.3, 0.6)
		end },
		{ Camera = CFrame.lookAt(C + Vector3.new(-1.5, 15.5, 0.8), C + Vector3.new(4, 4, 6)), Durata = 0 },
		-- coborârea în spirală în jurul hologramei
		{ Camera = CFrame.lookAt(CAMERA_LOBBY, PRIVIRE_LOBBY), Durata = 5, Orbita = C,
			Stil = Enum.EasingStyle.Quart, Directie = Enum.EasingDirection.Out, Asteapta = false },
		{ Pauza = 0.6 },
		{ Executa = function()
			Efecte.LobbyAprinde(0)
			Efecte.Aprindere(1)
		end },
	})
	for inel = 1, 5 do
		table.insert(pasi, { Pauza = 0.28 })
		table.insert(pasi, { Executa = function()
			Efecte.LobbyAprinde(inel)
			Efecte.Aprindere(inel + 1)
		end })
	end
	adauga(pasi, {
		{ Pauza = 0.5 },
		-- scanarea: raza coboară prin lobby și trece prin cameră
		{ Executa = function()
			Efecte.Scanare(C)
		end },
		{ Pauza = 2.2 },
		-- Dot vine în zbor din spatele recepției, ocolind holograma, până în fața camerei
		{ Executa = function()
			local spre = (PRIVIRE_LOBBY - CAMERA_LOBBY).Unit
			local tinta = CAMERA_LOBBY + spre * 11 + Vector3.new(0, 0.3, 0)
			Efecte.Sunet("Whoosh", 1.4, 0.5)
			zborDot(C + Vector3.new(-8, 9, 26), tinta, 1.6)
		end },
		{ Executa = function()
			tumbaDot(0.7)
		end },
		{ Camera = cadruDot, Durata = 1.6 },
	})
	for _, text in replici do
		table.insert(pasi, { Replica = text, Vorbitor = "Dot" })
	end
end

local SALUT = {
	"Salut! Eu sunt Dot, ghidul stației.",
	"Aici, roboții învață să devină AI-uri adevărate. Și tu primești unul!",
}

local function deschidere(varianta)
	local pasi = {
		{ Fade = "negru", Durata = 0 },
		{ Acoperisuri = true },
		{ Benzi = true },
	}

	if varianta == "Hiperspatiu" then
		-- Copilul e într-o navă, departe. Dot îl cheamă prin radio, motorul de salt se
		-- încarcă (bara de pe panou, 3-2-1, stelele încep să se întindă), saltul prin
		-- hiperspațiu (dâre, inele de lumină, distanța care scade), apoi ieșirea: flash,
		-- camera frânează spre stația stinsă, care se aprinde când ajungi, și o rotire în
		-- jurul ei, cu titlul.
		local departe = C + Vector3.new(-2600, 500, 2600)
		local spre = (C - departe).Unit
		adauga(pasi, {
			{ Executa = NeuronExterior.Stinge },
			{ Camera = CFrame.lookAt(departe, C), Durata = 0 },
			{ Executa = function()
				Efecte.HUD(true)
			end },
			-- nava e deja în mers: luminițele trec pe lângă cameră și motorul vibrează ușor
			{ Executa = function()
				Efecte.Salt(0.1, 0.1)
				Efecte.Tremur(0.04)
			end },
			{ Fade = "imagine", Durata = 1.2 },
			-- nava merge înainte spre stație cât vorbește Dot prin radio
			{ Camera = CFrame.lookAt(departe + spre * 420 + SUS * 10, C), Durata = 14, Asteapta = false },
			-- mesajele radio merg singure (fără atingere): până în stație, totul curge
			{ Pauza = 0.6 },
		})
		adauga(pasi, mesajRadio("Alo, mă auzi? Aici Dot, de pe Stația Neuron!", 1.6, true))
		adauga(pasi, mesajRadio("Roboții noștri au nevoie de un antrenor. Adică de tine!", 2))
		adauga(pasi, mesajRadio("Pornesc motorul de salt. Ține-te bine!", 1.1))
		adauga(pasi, {
			{ Executa = Efecte.RadioInchide },
			{ Pauza = 0.3 },
			-- încărcarea: stelele se întind puțin, camera se strânge și tremură tot mai tare
			{ Executa = function()
				Efecte.Salt(0.25, 2.4)
				Efecte.Incarca(2.4)
				Efecte.Tremur(0.12)
			end },
			{ Titlu = "3", Durata = 0.3 },
			{ Titlu = "2", Durata = 0.3 },
			{ Executa = function()
				Efecte.Tremur(0.25)
			end },
			{ Titlu = "1", Durata = 0.3 },
			-- saltul
			{ Executa = function()
				Efecte.Salt(1, 0.7)
				Efecte.Flash(0.35)
				Efecte.Tremur(0.5, 3.6)
				Efecte.Sunet("Salt", 1, 0.8)
				Efecte.Distanta(4.2, 3.4)
			end },
			{ Camera = CFrame.lookAt(departe + spre * 900 + SUS * 30, C), Durata = 3.6,
				Stil = Enum.EasingStyle.Quad, Directie = Enum.EasingDirection.In },
			-- ieșirea: flash, iar camera frânează spre stație
			{ Executa = function()
				Efecte.Salt(0, 0.8)
				Efecte.Flash(1)
				Efecte.Tremur(1.1, 0.8)
				Efecte.Sunet("Whoosh", 0.7, 0.8)
				Efecte.HUD(false)
				task.delay(0.9, Efecte.SaltGata)
			end },
			{ Camera = CFrame.lookAt(C + Vector3.new(-760, 300, 980), C + SUS * 4), Durata = 0 },
			{ Camera = CFrame.lookAt(C + Vector3.new(-230, 115, 290), C + SUS * 4), Durata = 3.2,
				Stil = Enum.EasingStyle.Quint, Directie = Enum.EasingDirection.Out, Asteapta = false },
			{ Pauza = 2.2 },
			-- stația te-a văzut: se aprinde, întâi miezul, apoi sălile
			{ Executa = function()
				NeuronExterior.Aprinde("Nucleu")
				Efecte.Aprindere(0)
			end },
			{ Pauza = 0.5 },
		})
		aprindeSalile(pasi, 0.18)
		adauga(pasi, {
			-- rotirea în jurul stației, pe un arc, cu titlul
			{ Camera = CFrame.lookAt(C + Vector3.new(210, 130, 300), C + SUS * 4), Durata = 8, Orbita = C, Asteapta = false },
			{ Pauza = 0.3 },
			{ Titlu = "STAȚIA NEURON", Sub = "Aici se antrenează roboții AI.", Durata = 3.2 },
			{ Pauza = 0.6 },
		})
		plonjonSiDot(pasi, { "Ai ajuns! Bine ai venit pe stație.", SALUT[2] })

	elseif varianta == "Alarma" then
		-- copilul ajunge într-o stație stinsă, cu alarmă: AI-ul stației s-a oprit, iar
		-- Dot îi cere ajutorul. Apoi sălile revin una câte una.
		adauga(pasi, {
			{ Executa = function()
				NeuronExterior.Stinge()
				Efecte.Alarma(true)
			end },
			{ Camera = CFrame.lookAt(C + Vector3.new(42, 9, 32), C + SUS * 6), Durata = 0 },
			{ Fade = "imagine", Durata = 1.2 },
			{ Executa = function()
				Efecte.Tremur(0.25)
			end },
			{ Camera = CFrame.lookAt(C + Vector3.new(24, 7, 18), C + SUS * 7), Durata = 5, Asteapta = false },
			{ Titlu = "ALERTĂ", Sub = "Sistemul AI al stației s-a oprit!", Durata = 2.6, Culoare = Color3.fromHex("ff5a5a") },
			{ Camera = cadruDot, Durata = 2.5 },
			{ Replica = "Ai venit! Eu sunt Dot, ghidul stației. Avem o problemă mare!", Vorbitor = "Dot" },
			{ Replica = "AI-ul stației s-a oprit, iar roboții au uitat tot ce știau.", Vorbitor = "Dot" },
			{ Replica = "Doar cineva care antrenează roboți îi poate învăța din nou. Adică TU!", Vorbitor = "Dot" },
			{ Replica = "Hai să pornim stația. Fiecare sală pe care o termini o aprinde din nou!", Vorbitor = "Dot" },
			-- repornirea: afară, sălile revin una câte una
			{ Fade = "negru", Durata = 0.4 },
			{ Executa = function()
				Efecte.Tremur(0)
				Efecte.Alarma(false)
			end },
			{ Camera = CFrame.lookAt(C + Vector3.new(-150, 200, 280), C), Durata = 0 },
			{ Fade = "imagine", Durata = 0.6 },
			{ Camera = CFrame.lookAt(C + Vector3.new(-60, 95, 150), C + SUS * 4), Durata = 7, Asteapta = false },
			{ Titlu = "REPORNIRE...", Sub = "Se pornește miezul stației", Durata = 1.4 },
			{ Executa = function()
				NeuronExterior.Aprinde("Nucleu")
				Efecte.Flash(0.5)
			end },
			{ Pauza = 0.7 },
		})
		aprindeSalile(pasi, 0.35)
		adauga(pasi, {
			{ Titlu = "STAȚIA NEURON", Sub = "ONLINE", Durata = 2.6, Culoare = Color3.fromHex("3ddc84") },
		})
		plonjonSiDot(pasi, {
			"Am pornit! Dar roboții tot nu știu nimic. Aici intervii tu.",
		})

	elseif varianta == "Trailer" then
		-- tăieturi rapide prin săli, fiecare cu un cuvânt mare, ca un trailer de joc
		local TAIETURI = {
			{ "Modul_ScanLab", "ANTRENEAZĂ", "roboți care învață din exemple" },
			{ "Modul_BrainGym", "PĂCĂLEȘTE", "un AI care caută regula" },
			{ "Modul_PrecisionTrack", "PROGRAMEAZĂ", "algoritmi, pas cu pas" },
			{ "Modul_BalancePark", "APĂRĂ", "baza, cu date echilibrate" },
			{ "Modul_ShieldBase", "PROTEJEAZĂ", "de păcăleli pe internet" },
			{ "Modul_Arena", "INTRĂ ÎN ARENĂ", "cu până la 10 copii" },
		}
		adauga(pasi, {
			{ Camera = CFrame.lookAt(C + Vector3.new(-90, 120, 220), C), Durata = 0 },
			{ Fade = "imagine", Durata = 0.5 },
		})
		for _, t in TAIETURI do
			local nume = t[1]
			adauga(pasi, {
				{ Executa = function()
					Efecte.Flash(0.35)
				end },
				{ Camera = function()
					local m = statia():WaitForChild(nume)
					local usa, d, centru = m:GetAttribute("Usa"), m:GetAttribute("Directie"), m:GetAttribute("Centru")
					local p = usa + d * 4 + d:Cross(SUS) * 6 + SUS * 9
					return CFrame.lookAt(p, centru + SUS * 7)
				end, Durata = 0 },
				{ Camera = function()
					local m = statia():WaitForChild(nume)
					local usa, d, centru = m:GetAttribute("Usa"), m:GetAttribute("Directie"), m:GetAttribute("Centru")
					local p = usa + d * 14 - d:Cross(SUS) * 3 + SUS * 8
					return CFrame.lookAt(p, centru + SUS * 6)
				end, Durata = 1.6, Asteapta = false },
				{ Titlu = t[2], Sub = t[3], Durata = 0.55, Culoare = CULORI_SALI[nume] },
			})
		end
		adauga(pasi, {
			{ Executa = function()
				Efecte.Flash(0.7)
			end },
			{ Camera = CFrame.lookAt(C + Vector3.new(-140, 110, 210), C + SUS * 4), Durata = 0 },
			{ Camera = CFrame.lookAt(C + Vector3.new(60, 90, 170), C + SUS * 4), Durata = 6, Asteapta = false, Orbita = C },
			{ Titlu = "STAȚIA NEURON", Sub = "Antrenează-ți propriul AI.", Durata = 3 },
			{ Pauza = 0.5 },
		})
		plonjonSiDot(pasi, SALUT)

	else
		-- „Neuron”: stația e stinsă, camera coboară spre ea din spațiu, se aprinde miezul,
		-- apoi sălile una câte una, fiecare în culoarea ei, iar pe tuneluri pornesc impulsurile
		-- ca într-un neuron (Harta/NeuronExterior). Apoi camera plonjează spre miez.
		adauga(pasi, {
			{ Executa = NeuronExterior.Stinge },
			{ Camera = CFrame.lookAt(C + Vector3.new(-150, 260, 330), C), Durata = 0 },
			{ Fade = "imagine", Durata = 1.8 },
			{ Camera = CFrame.lookAt(C + Vector3.new(-40, 95, 150), C + SUS * 4), Durata = 10, Asteapta = false },
			{ Pauza = 1.6 },
			{ Executa = function()
				NeuronExterior.Aprinde("Nucleu")
			end },
			{ Pauza = 0.9 },
		})
		aprindeSalile(pasi, 0.4)
		adauga(pasi, {
			{ Pauza = 0.4 },
			{ Titlu = "STAȚIA NEURON", Sub = "Aici se antrenează roboții AI.", Durata = 3.5 },
			{ Pauza = 0.5 },
		})
		plonjonSiDot(pasi, SALUT)
	end
	return pasi
end

local function scenariu()
	-- 1–2. Începutul, în varianta aleasă, până când Dot îl primește pe copil
	local pasi = deschidere(Workspace:GetAttribute("VariantaIntro") or "Hiperspatiu")
	-- capsula cu robotul se pune în lobby de la început: robotul ajunge în ea cât copilul
	-- e încă afară, în spațiu (vezi Cutscene/Capsula)
	table.insert(pasi, 1, { Executa = function()
		Capsula.Pune(CFrame.lookAt(CAPSULA, Vector3.new(CAMERA_CAPSULA.X, CAPSULA.Y, CAMERA_CAPSULA.Z)))
	end })

	-- 3. Capsula: robotul copilului așteaptă în lobby, într-o capsulă care se deschide
	-- (lumini, scanare, abur, tubul de sticlă se ridică)
	table.insert(pasi, { Replica = "Și acum, surpriza! Uite cine te așteaptă...", Vorbitor = "Dot" })
	table.insert(pasi, { Camera = CFrame.lookAt(CAMERA_CAPSULA, CAPSULA + SUS * 4), Durata = 2.4 })
	table.insert(pasi, { Executa = Capsula.Deschide })
	table.insert(pasi, { Camera = CFrame.lookAt(CAMERA_CAPSULA + (CAPSULA - CAMERA_CAPSULA) * 0.25 + SUS * -0.5, CAPSULA + SUS * 4),
		Durata = 3.4, Asteapta = false })
	table.insert(pasi, { Pauza = 3.2 })
	-- Atelierul: dacă robotul nu are încă nume, sau mereu la demonstrații (IntroMereu),
	-- ca la prezentare să se vadă cum își construiește copilul robotul. Atelierul îl
	-- cheamă singur afară din capsulă, în fața copilului.
	if robotFaraNume() or Workspace:GetAttribute("IntroMereu") == true then
		table.insert(pasi, { Replica = "E robotul TĂU! Deocamdată n-are nici nume, nici față. Hai să-l construim!", Vorbitor = "Dot" })
		adauga(pasi, iesireDinCapsula())
		table.insert(pasi, { Functie = atelierul, PastreazaCamera = true })
	else
		table.insert(pasi, { Replica = "Robotul tău! Te-a așteptat cuminte în capsulă.", Vorbitor = "Dot" })
		adauga(pasi, iesireDinCapsula())
		table.insert(pasi, { Executa = RobotClient.Cheama })
	end
	table.insert(pasi, { Executa = stergeTintaIesire })

	local rest = {
		-- 4. Robotul care nu știe nimic
		{ Camera = cadruRobot, Durata = 0 },
		{ Replica = "Bip-bop... Salut! Eu sunt {robot}.", Vorbitor = "Robot" },
		{ Replica = "Sunt un AI. Dar... nu știu încă nimic.", Vorbitor = "Robot" },
		{ Camera = cadruDot, Durata = 1.2 },
		{ Replica = "Așa e! Un AI nu se naște deștept. Învață doar din ce îi arăți tu.", Vorbitor = "Dot" },
		{ Replica = "Hai să-ți arăt stația. Fiecare modul te învață un lucru adevărat despre AI.", Vorbitor = "Dot" },
		{ Replica = "Vino după mine!", Vorbitor = "Dot" },

		-- 5. Turul modulelor (vine mai jos, din TUR): Dot zboară în fiecare
	}
	-- Pentru fiecare modul: numele, conceptul învățat și ce spune Dot. Prima replică
	-- spune ce faci acolo; a doua, ce înveți despre AI-urile din viața reală.
	local TUR = {
		{ "Modul_ScanLab", "SCAN LAB", "Ce înveți: datele de antrenament", {
			"În Scan Lab îi dai robotului exemple, iar el învață din ele să recunoască lucruri.",
			"Așa a învățat și telefonul tău să-ți recunoască fața: din mii de poze. Un AI știe doar ce i-ai arătat!",
		} },
		{ "Modul_BrainGym", "BRAIN GYM", "Ce înveți: să înțelegi regula", {
			"La Brain Gym te joci de-a v-ați ascunselea cu robotul. Trebuie să înțeleagă regula, nu să tocească locurile.",
			"Tot așa îți găsește Google Photos câinele în poze noi: a învățat cum arată un câine, nu fiecare poză pe de rost.",
		} },
		{ "Modul_PrecisionTrack", "PRECISION TRACK", "Ce înveți: algoritmii", {
			"Pe Precision Track îi dai robotului comenzi, iar el face fix ce-i spui, pas cu pas. Asta e un algoritm.",
			"La fel merge GPS-ul, o rețetă... și ChatGPT: dacă îi ceri ceva vag, primești altceva decât voiai.",
		} },
		{ "Modul_BalancePark", "BALANCE PARK", "Ce înveți: bias-ul", {
			"În Balance Park antrenezi turnurile de pază cu exemple de inamici.",
			"Dacă le arăți doar un fel, pe ceilalți îi scapă. Asta e bias: și aplicațiile reale greșesc cu oamenii pe care i-au văzut rar.",
		} },
		{ "Modul_ShieldBase", "SHIELD BASE", "Ce înveți: siguranța pe internet", {
			"La Shield Base construiești un zid de filtre contra mesajelor păcălitoare.",
			"Înveți semnele unei țepe: cineva îți cere parola, un premiu din senin, un link dubios sau un video făcut cu AI.",
		} },
		{ "Modul_Arena", "ARENA", "Quiz cu toți copiii, ca la Kahoot", {
			"Iar în Arena joci cu alți copii, până la 10 odată. Câștigă cine știe mai multe despre AI!",
		}, true }, -- Dot se oprește în tunel (drumul de zbor e gândit așa)
	}
	-- Turul scurt: doar Scan Lab, primul modul. Cu toate cele 6, intro-ul avea ~20 de
	-- atingeri și copiii obosiseră înainte să joace ceva; celelalte module le-au văzut deja
	-- pe hologramă, iar masa-hartă din nucleu le arată pe rând. TUR_COMPLET = true pune
	-- turul întreg la loc.
	local TUR_COMPLET = false
	for i, m in TUR do
		if i > 1 and not TUR_COMPLET then
			break
		end
		for _, pas in prezinta(m[1], m[2], m[3], m[4], m[5]) do
			table.insert(rest, pas)
		end
	end

	-- La final, Dot așteaptă în nucleu, lângă banda spre Scan Lab
	local camFinal = CFrame.lookAt(C + Vector3.new(-32, 7, -14), C + Vector3.new(-32, 5, -60))
	local final = {
		-- 6. Ce urmează
		{ Fade = "negru", Durata = 0.5 },
		{ Executa = Capsula.Strange },
		{ DotLa = function()
			local usa, d = geometrie("Modul_ScanLab")
			local p = usa - d * 62 + d:Cross(SUS) * 5 + SUS * INALTIME_DOT
			local spre = Vector3.new(camFinal.Position.X, p.Y, camFinal.Position.Z)
			return CFrame.lookAt(p, spre)
		end, Durata = 0 },
		{ Camera = camFinal, Durata = 0 },
		{ Fade = "imagine", Durata = 0.6 },
		{ Replica = "În fiecare modul afli cum funcționează AI-urile pe care le folosești zilnic. Și primești un card cu ce ai învățat.", Vorbitor = "Dot" },
		{ Replica = "Cu cât înțelegi mai mult, cu atât cresc abilitățile robotului tău. Cardurile te ajută și în Arenă!", Vorbitor = "Dot" },
		{ Replica = "Celelalte module le descoperi pe rând. Masa-hartă din nucleu îți arată mereu unde mergi.", Vorbitor = "Dot" },
		{ Replica = "Începe cu Scan Lab. Ia banda rulantă și hai!", Vorbitor = "Dot" },

		-- 7. Ușa spre primul modul
		{ Titlu = "SCAN LAB", Sub = "Primul tău modul", Durata = 2 },
		{ Benzi = false },
		{ Fade = "negru", Durata = 0.6 },
		{ Executa = laBandaScanLab }, -- cât e ecranul negru
	}
	table.move(rest, 1, #rest, #pasi + 1, pasi)
	table.move(final, 1, #final, #pasi + 1, pasi)
	return pasi
end

-- Joacă intro-ul dacă e cazul; altfel deschide doar Atelierul pentru un robot fără nume
function Intro.Porneste()
	local vazut = jucator:GetAttribute("IntroVazut") == true and Workspace:GetAttribute("IntroMereu") ~= true
	if vazut then
		if robotFaraNume() then
			Atelier.Arata()
		end
		return
	end
	-- dacă e sărit, Atelierul tot trebuie să apară pentru un robot fără nume
	local terminat = Cutscene.Joaca(scenariu(), function()
		NeuronExterior.Aprinde() -- sărit cât stația era încă stinsă
		Efecte.Opreste()
		Capsula.Strange()
		stergeTintaIesire()
		RobotClient.Cheama()
		if robotFaraNume() then
			Atelier.Arata()
		end
	end)
	if not terminat then
		laBandaScanLab()
	end
	Remotes.IntroVazut:FireServer()
end

return Intro
