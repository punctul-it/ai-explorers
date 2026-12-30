-- Punctul de pornire al clientului.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
-- Modulele de UI ascund la încărcare ecranele construite în Studio, deci se încarcă primele
require(script.Parent:WaitForChild("UI"):WaitForChild("Atelier")) -- se deschide din meniu și din intro
local Oferta = require(script.Parent:WaitForChild("UI"):WaitForChild("Oferta"))
require(script.Parent:WaitForChild("UI"):WaitForChild("Statistici")) -- se leagă singur de butonul din meniu
require(script.Parent:WaitForChild("UI"):WaitForChild("Dex")) -- AI Dex, tot din meniu
require(script.Parent:WaitForChild("UI"):WaitForChild("Feedback")) -- feedback-ul de la workshopuri
require(script.Parent:WaitForChild("UI"):WaitForChild("Scalare")) -- mărește interfața pe PC
require(script.Parent:WaitForChild("UI"):WaitForChild("TexteFixe")).Porneste() -- textele nu ies din butoane când copilul are textul mare în Roblox
require(script.Parent:WaitForChild("UI"):WaitForChild("SunetMeniu")) -- butonul SUNET (muzică / fără sunet)
require(script.Parent:WaitForChild("UI"):WaitForChild("MeniuMai")) -- „⋯”: lista cu PĂRERI și SUNET
require(script.Parent:WaitForChild("UI"):WaitForChild("TestStudio")) -- doar în Studio: deschide ecranele pentru verificări
local Principal = require(script.Parent:WaitForChild("UI"):WaitForChild("Principal")) -- meniul principal (se deschide la final, mai jos)
local RobotClient = require(script.Parent:WaitForChild("RobotClient"))
local Mecanici = script.Parent:WaitForChild("Mecanici")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Mecanica fiecărei lecții, după câmpul „Mecanica” din lecție
local mecanici = {
	SaculDeExemple = require(Mecanici:WaitForChild("SaculDeExemple")),
	GasesteMa = require(Mecanici:WaitForChild("GasesteMa")),
	CursaPeComenzi = require(Mecanici:WaitForChild("CursaPeComenzi")),
	ZidulDeSpam = require(Mecanici:WaitForChild("ZidulDeSpam")),
	TurnulDezechilibrat = require(Mecanici:WaitForChild("TurnulDezechilibrat")),
}

print(("[StartONG AI] client pornit, versiunea %s"):format(Config.Versiune))

-- Săgețile de pe benzile rulante din tunelurile stației, animația lui Dot și hologramele nucleului
task.spawn(require(script.Parent:WaitForChild("Harta"):WaitForChild("Benzi")).Porneste)
require(script.Parent.Harta:WaitForChild("Dot")).Porneste()
task.spawn(require(script.Parent.Harta:WaitForChild("Nucleu")).Porneste)
task.spawn(require(script.Parent.Harta:WaitForChild("EcranScan")).Porneste)
task.spawn(require(script.Parent.Harta:WaitForChild("Atmosfera")).Porneste)
-- Săgețile de pe podeaua nucleului și hologramele cu simbolul fiecărei săli
task.spawn(require(script.Parent.Harta:WaitForChild("Indicatoare")).Porneste)
-- Bannerele cu numele sălilor: luciul care trece peste ecran
task.spawn(require(script.Parent.Harta:WaitForChild("PanouriSali")).Porneste)
-- panourile lecției nu se acoperă între ele (pe telefon editorul se strânge lângă panoul din stânga)
task.spawn(require(script.Parent:WaitForChild("UI"):WaitForChild("AsezarePanouri")).Porneste)
-- Fiecare sală cu lumina ei (tenta, luminozitatea și bloom-ul se schimbă lin la intrare)
task.spawn(require(script.Parent.Harta:WaitForChild("LuminaSali")).Porneste)
-- Stația văzută din afară: miezul care pulsează și impulsurile pe tuneluri
task.spawn(require(script.Parent.Harta:WaitForChild("NeuronExterior")).Porneste)
-- Lobby-ul: etichetele roboților cu OVR, emote-urile și tabla „Azi în stație”
task.spawn(require(script.Parent.Harta:WaitForChild("Lobby")).Porneste)
require(script.Parent:WaitForChild("Mecanici"):WaitForChild("Sunete")).LeagaButoane(
	game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
-- Marginile ecranului clipesc la răspunsuri, „COMBO x3!” la răspunsuri corecte la rând
require(script.Parent:WaitForChild("UI"):WaitForChild("Reactie"))
-- Butoanele se strâng puțin la apăsare și sar înapoi (pe PC cresc sub mouse)
require(script.Parent:WaitForChild("UI"):WaitForChild("Viu")).Porneste(
	game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
-- Zumzetul stației, în centrul nucleului (se aude doar în nucleu)
task.spawn(function()
	local statia = workspace:WaitForChild("StatiaNeuron", 30)
	local nucleu = statia and statia:WaitForChild("Nucleu", 30)
	if nucleu then
		local cadru = nucleu:GetBoundingBox()
		require(script.Parent.Mecanici.Sunete).PornesteZumzetul(cadru.Position)
	end
end)
-- Recepția lui Dot, masa-hartă, dronele și robotul de curățenie din centru
task.spawn(require(script.Parent.Harta:WaitForChild("Centru")).Porneste)

RobotClient.PornestePlutirea()
RobotClient.PornesteClipitul()
RobotClient.PornesteMersul()

Remotes.OfertaLectie.OnClientEvent:Connect(Oferta.Arata)

-- Paza ușii: în unele etape copilul umblă liber prin sală (adună exemple, se ascunde).
-- Dacă iese pe ușa modulului în tunel cât lecția e pornită, lecția se oprește ca la X;
-- altfel ar rămâne pornită în fundal (cu ceilalți jucători ascunși) cât se plimbă prin stație.
-- Modulele din Workspace.StatiaNeuron au atributele Usa (ușa dinspre tunel), Directie
-- (dinspre nucleu spre modul) și Centru; intrarea stației e la ~5 studs în interiorul ușii.
local PRAG_IESIRE = -3 -- studs în tunel, dincolo de ușă

local function modulul(numeMecanica)
	local statie = workspace:FindFirstChild("Statii") and workspace.Statii:FindFirstChild(numeMecanica)
	local intrare = statie and statie:FindFirstChild("Intrare")
	local statia = workspace:FindFirstChild("StatiaNeuron")
	if not (intrare and statia) then
		return nil
	end
	local ales, distMin = nil, math.huge
	for _, m in statia:GetChildren() do
		local centru = m:GetAttribute("Centru")
		if centru and m:GetAttribute("Usa") then
			local d = (Vector3.new(centru.X, 0, centru.Z) - Vector3.new(intrare.Position.X, 0, intrare.Position.Z)).Magnitude
			if d < distMin then
				ales, distMin = m, d
			end
		end
	end
	return ales
end

local pazaCurenta = 0 -- crește la fiecare lecție nouă, ca paza veche să se oprească
local function pazesteUsa(lectie, mecanica)
	pazaCurenta += 1
	local eu = pazaCurenta
	local modul = modulul(lectie.Mecanica)
	if not modul then
		return
	end
	local usa, directie = modul:GetAttribute("Usa"), modul:GetAttribute("Directie")
	local jucator = game:GetService("Players").LocalPlayer
	task.spawn(function()
		task.wait(1) -- serverul pune atributul InLectie odată cu lecția
		while eu == pazaCurenta and jucator:GetAttribute("InLectie") do
			local personaj = jucator.Character
			local radacina = personaj and personaj:FindFirstChild("HumanoidRootPart")
			if radacina and (radacina.Position - usa):Dot(directie) < PRAG_IESIRE then
				mecanica.Opreste()
				RobotClient.Spune("Am ieșit din sală, așa că lecția s-a oprit. O reluăm oricând!")
				return
			end
			task.wait(0.3)
		end
	end)
end

Remotes.LectieNoua.OnClientEvent:Connect(function(lectie)
	Oferta.Ascunde()
	local mecanica = mecanici[lectie.Mecanica]
	if not mecanica then
		warn("[StartONG AI] mecanică necunoscută:", lectie.Mecanica)
		return
	end
	-- O singură lecție odată, oricare ar fi stația
	for _, m in mecanici do
		m.Curata()
	end
	mecanica.Porneste(lectie)
	pazesteUsa(lectie, mecanica)
end)

-- Dacă serverul n-a putut încărca profilul (DataStore căzut), progresul de azi nu se
-- salvează (ca să nu-l șteargă pe cel vechi). Copilul trebuie să afle: notificarea Roblox
-- din colț. SetCore poate să nu fie gata imediat după intrare, de aceea încercările.
local function anuntaProfilNesalvat()
	for _ = 1, 10 do
		local ok = pcall(game:GetService("StarterGui").SetCore, game:GetService("StarterGui"), "SendNotification", {
			Title = "Progresul nu se salvează",
			Text = "Nu-ți găsim progresul acum. Ieși și intră din nou în joc.",
			Duration = 15,
		})
		if ok then
			return
		end
		task.wait(1)
	end
end
local jucatorLocal = game:GetService("Players").LocalPlayer
if jucatorLocal:GetAttribute("ProfilNesalvat") then
	task.spawn(anuntaProfilNesalvat)
end
jucatorLocal:GetAttributeChangedSignal("ProfilNesalvat"):Connect(function()
	if jucatorLocal:GetAttribute("ProfilNesalvat") then
		task.spawn(anuntaProfilNesalvat)
	end
end)

-- Ce se întâmplă cu teleportul spre Arenă (Services/ArenaService): îl spune robotul
jucatorLocal:GetAttributeChangedSignal("ArenaStareNr"):Connect(function()
	local text = jucatorLocal:GetAttribute("ArenaStare")
	-- cât stă meniul principal (sau Atelierul deschis din el), textul apare în meniu: camera e
	-- atât de aproape de robot, încât balonul lui ar ieși din ecran
	if type(text) == "string" and text ~= "" and not Principal.Deschis() then
		RobotClient.Spune(text)
	end
end)

RobotClient.Asteapta()
-- Cât copilul e în meniu, intro sau Atelier, ceilalți nu-i văd robotul
task.spawn(require(script.Parent.Mecanici:WaitForChild("Comun")).AnuntaPregatirea)
-- La prima intrare: cutscene-ul de deschidere, cu Atelierul în el (copilul își
-- construiește și își numește robotul). Fără intro, doar Atelierul, dacă e nevoie.
require(script.Parent:WaitForChild("Cutscene"):WaitForChild("Intro")).Porneste()

-- Apoi meniul principal (UI/Principal): la fiecare intrare în joc, după intro sau după
-- Atelierul unui robot fără nume. Cine se întoarce din Arenă intră direct în stație.
local atelierGui = jucatorLocal:WaitForChild("PlayerGui"):WaitForChild("Atelier")
while atelierGui.Enabled do
	atelierGui:GetPropertyChangedSignal("Enabled"):Wait()
end
if not jucatorLocal:GetAttribute("DinArena") then
	Principal.Arata()
end
