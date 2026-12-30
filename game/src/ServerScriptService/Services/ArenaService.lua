-- Portalul din sala Arenei: când copilul intră în el, primește întrebarea „Vrei să
-- începi?” (aceeași fereastră ca la săli, UI/Oferta), iar la „Începe” e teleportat în
-- place-ul Arena, unde joacă până la 10 copii odată, ca la Kahoot (arena/src în repo).
-- Arena are scena și întrebările ei, de aceea e într-un place separat al
-- aceleiași experiențe, cu servere de câte 10.
-- În Studio teleportul nu merge (doar în jocul publicat): atunci doar scriem un avertisment.
--
-- Construit în Studio: Workspace.StatiaNeuron.Modul_Arena.Decor.PortalArena, cu piesa
-- PoartaPortal_Camp (câmpul luminos din poartă) pe care o atinge copilul.
-- placeId-ul Arenei e în Shared/Config (Config.ArenaPlaceId).
--
-- Copilul vede ce se întâmplă: atributul „ArenaStare” al jucătorului primește un text
-- („Te ducem în Arenă...”, „Arena nu răspunde...”), pe care clientul îl spune prin robot
-- (Main.client). Teleportul se încearcă de 3 ori, ca la întoarcerea din Arenă (Duel.server).
-- „Nu acum” îl scoate pe copil din poartă, cu fața spre ea.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local Remotes = ReplicatedStorage.Remotes
local NUME = "Arena" -- „mecanica” trimisă prin OfertaLectie / CereLectie

local ArenaService = {}

local ultimaOferta = {} -- [Player] = os.clock(), ca întrebarea să nu apară de mai multe ori
local pleaca = {} -- [Player] = true cât încercăm teleportul
local camp = nil -- câmpul luminos din poartă (PoartaPortal_Camp)

-- ArenaStareNr crește la fiecare anunț, ca și un text repetat să fie spus din nou
local function anunta(player, text)
	player:SetAttribute("ArenaStare", text)
	player:SetAttribute("ArenaStareNr", (player:GetAttribute("ArenaStareNr") or 0) + 1)
end

local function teleporteaza(player)
	if not Config.ArenaPlaceId then
		warn("[Arena] lipsește Config.ArenaPlaceId")
		return
	end
	if pleaca[player] then
		return
	end
	if RunService:IsStudio() then
		warn("[Arena] teleportul în Arenă merge doar în jocul publicat")
		anunta(player, "Arena merge doar în jocul publicat (aici suntem în Studio).")
		return
	end
	pleaca[player] = true
	anunta(player, "Te ducem în Arenă...")
	for incercare = 1, 3 do
		local ok, eroare = pcall(TeleportService.TeleportAsync, TeleportService, Config.ArenaPlaceId, { player })
		if ok then
			return
		end
		warn(("[Arena] teleport eșuat (încercarea %d): %s"):format(incercare, tostring(eroare)))
		task.wait(2)
		if not player.Parent then
			return
		end
	end
	pleaca[player] = nil
	anunta(player, "Arena nu răspunde acum. Mai încearcă peste un minut!")
end

-- „Nu acum”: copilul iese din poartă, spre sală (fața câmpului e spre centrul sălii)
local function scoateDinPoarta(player)
	local personaj = player.Character
	if not (camp and personaj) then
		return
	end
	local loc = camp.Position + camp.CFrame.LookVector * 7
	loc = Vector3.new(loc.X, camp.Position.Y - camp.Size.Y / 2 + 3, loc.Z)
	personaj:PivotTo(CFrame.lookAt(loc, Vector3.new(camp.Position.X, loc.Y, camp.Position.Z)))
end

function ArenaService.Init()
	task.spawn(function()
		local statia = Workspace:WaitForChild("StatiaNeuron")
		local portal = statia:WaitForChild("Modul_Arena"):WaitForChild("Decor"):WaitForChild("PortalArena")
		camp = portal:WaitForChild("PoartaPortal_Camp")
		camp.CanTouch = true
		camp.Touched:Connect(function(atins)
			if atins.Name ~= "HumanoidRootPart" then
				return
			end
			local player = Players:GetPlayerFromCharacter(atins.Parent)
			if not player then
				return
			end
			local acum = os.clock()
			if ultimaOferta[player] and acum - ultimaOferta[player] < 4 then
				return
			end
			ultimaOferta[player] = acum
			Remotes.OfertaLectie:FireClient(player, NUME, {
				Titlu = "ARENA",
				Text = "Până la 10 copii, aceleași întrebări, ca la Kahoot! Cine răspunde corect și repede urcă pe podium.",
			})
		end)
	end)

	-- „Începe” din fereastra Oferta (LessonService ignoră „Arena”: nu e o mecanică)
	Remotes.CereLectie.OnServerEvent:Connect(function(player, numeMecanica)
		if numeMecanica == NUME then
			teleporteaza(player)
		end
	end)

	Remotes.RefuzaOferta.OnServerEvent:Connect(function(player, numeMecanica)
		if numeMecanica == NUME then
			scoateDinPoarta(player)
		end
	end)

	-- Teleportul pornit, dar picat pe drum: copilul află și poate încerca din nou din poartă
	TeleportService.TeleportInitFailed:Connect(function(player, rezultat, mesaj)
		if not pleaca[player] then
			return
		end
		warn("[Arena] teleport picat:", rezultat, mesaj)
		pleaca[player] = nil
		if player.Parent then
			anunta(player, "Arena nu răspunde acum. Mai încearcă peste un minut!")
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		ultimaOferta[player] = nil
		pleaca[player] = nil
	end)
end

return ArenaService
