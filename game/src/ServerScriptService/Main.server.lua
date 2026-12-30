-- Punctul de pornire al serverului de joc.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(ServerScriptService.Services.DataService)
local RobotService = require(ServerScriptService.Services.RobotService)
local LessonService = require(ServerScriptService.Services.LessonService)
local CarduriService = require(ServerScriptService.Services.CarduriService)
local FeedbackService = require(ServerScriptService.Services.FeedbackService)
local ArenaService = require(ServerScriptService.Services.ArenaService)
local Coliziuni = require(ServerScriptService.Services.Coliziuni)

-- Fiecare serviciu pornește separat, în pcall: dacă unul crapă (de ex. lipsește o instanță
-- făcută doar în Studio), restul jocului merge mai departe și eroarea apare în Output,
-- în loc să rămână toți copiii de pe server blocați fără intro.
local function porneste(nume, serviciu)
	local ok, eroare = pcall(serviciu.Init)
	if not ok then
		warn(("[StartONG AI] %s nu a pornit: %s"):format(nume, tostring(eroare)))
	end
end

porneste("DataService", DataService)
porneste("FeedbackService", FeedbackService)
porneste("RobotService", RobotService)
porneste("LessonService", LessonService)
porneste("ArenaService", ArenaService) -- portalul spre Arenă
porneste("Coliziuni", Coliziuni) -- copiii (și roboții lor) nu se împing între ei

local function laIntrare(player)
	local profil = DataService.Incarca(player)
	if profil then
		-- clientul joacă intro-ul doar dacă nu l-a văzut (vezi Cutscene/Intro)
		player:SetAttribute("IntroVazut", profil.IntroVazut == true)
		-- întors din Arenă: nu mai vede meniul principal (vezi UI/Principal)
		local _, venit = pcall(player.GetJoinData, player)
		player:SetAttribute("DinArena", type(venit) == "table" and venit.SourcePlaceId == Config.ArenaPlaceId)
		CarduriService.Publica(player, profil) -- cardurile de concept, pentru AI Dex
		RobotService.Adauga(player, profil)
	end
end

-- Copilul a terminat (sau a sărit) intro-ul: nu i se mai arată
ReplicatedStorage.Remotes.IntroVazut.OnServerEvent:Connect(function(player)
	local profil = DataService.Obtine(player)
	if profil then
		profil.IntroVazut = true
		player:SetAttribute("IntroVazut", true)
	end
end)

local function laIesire(player)
	LessonService.Scoate(player)
	RobotService.Scoate(player)
	DataService.Descarca(player)
end

Players.PlayerAdded:Connect(laIntrare)
Players.PlayerRemoving:Connect(laIesire)
for _, player in Players:GetPlayers() do
	task.spawn(laIntrare, player)
end

print(("[StartONG AI] server pornit, versiunea %s"):format(Config.Versiune))
