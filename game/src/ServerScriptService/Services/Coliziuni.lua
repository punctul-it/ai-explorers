-- Pe un server sunt mai mulți copii odată: în nucleu se văd și se plimbă împreună.
-- Ca să nu se poată împinge, bloca pe benzi sau în ușile modulelor (și nici roboții
-- lor să nu le stea în cale), personajele și roboții sunt în grupul de coliziune
-- „Jucatori”, care nu se ciocnește cu el însuși. Cu harta se ciocnesc normal.
-- Roboții stau în Workspace.Roboti (vezi RobotService).

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")

local GRUP = "Jucatori"

local Coliziuni = {}

local function puneInGrup(obiect)
	if obiect:IsA("BasePart") then
		obiect.CollisionGroup = GRUP
	end
end

local function urmareste(model)
	for _, d in model:GetDescendants() do
		puneInGrup(d)
	end
	model.DescendantAdded:Connect(puneInGrup)
end

function Coliziuni.Init()
	PhysicsService:RegisterCollisionGroup(GRUP)
	PhysicsService:CollisionGroupSetCollidable(GRUP, GRUP, false)

	local function laJucator(player)
		if player.Character then
			urmareste(player.Character)
		end
		player.CharacterAdded:Connect(urmareste)
	end
	Players.PlayerAdded:Connect(laJucator)
	for _, player in Players:GetPlayers() do
		laJucator(player)
	end

	task.spawn(function()
		urmareste(Workspace:WaitForChild("Roboti"))
	end)
end

return Coliziuni
