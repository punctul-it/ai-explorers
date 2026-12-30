-- Animația lui Dot, mascota din nucleul stației (Workspace.StatiaNeuron.Miez.Dot).
-- Dot are rig (schelet): RootPart ancorat, piesele legate prin Motor6D (Corp, Bila,
-- Umar_D/S...) și oase (Bone) în brațe, ca să se îndoaie la cot și la încheietură.
-- Sursa e art/dot/Dot.blend; animațiile sunt KeyframeSequence-uri în
-- ReplicatedStorage.AnimatiiDot, făcute cu tools/dot/AnimatiiDot.lua:
--   - Plutire: merge mereu, în buclă (plutește și își leagănă puțin brațele).
-- (Salutul cu mâna a fost scos: nu arăta bine.)
-- În jocul publicat, o animație merge doar după ce e urcată pe Roblox; id-ul ei se pune
-- în atributul „AnimationId” al KeyframeSequence-ului. În Studio merg și neurcate.
-- Rezervă: dacă Plutire nu se poate încărca (nu e urcată), Dot plutește din cod (tot
-- modelul urcă și coboară încet), ca să nu stea înghețat în jocul publicat.
-- Fața lui Dot (ochii) stă pe piesa invizibilă EcranFata, lipită de ecran.
-- Mâinile sunt piese separate (Motor6D pe umeri): animațiile le mișcă singure, cadru
-- cu cadru, la capătul brațului (vezi tools/dot/AnimatiiDot.lua).

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Dot = {}

local model = nil
local piste = {} -- [nume animație] = AnimationTrack

local PLUTIRE_INALTIME = 0.25 -- studs, cât urcă și coboară în plutirea de rezervă
local PLUTIRE_PERIOADA = 3 -- secunde pentru un drum sus-jos
local baza = nil -- locul lui Dot fără plutire; folosit doar de plutirea de rezervă
local legaturaPlutire = nil

-- Animation-ul pentru un KeyframeSequence: id-ul publicat sau, în Studio, unul temporar
local function animatie(kfs)
	local id = kfs:GetAttribute("AnimationId")
	if (not id or id == "") and RunService:IsStudio() then
		id = KeyframeSequenceProvider:RegisterKeyframeSequence(kfs)
	end
	if not id or id == "" then
		warn(("Animația lui Dot „%s” nu e urcată pe Roblox (lipsește AnimationId)"):format(kfs.Name))
		return nil
	end
	local a = Instance.new("Animation")
	a.Name = kfs.Name
	a.AnimationId = id
	return a
end

local function pregateste(m)
	model = m
	local animator = m:WaitForChild("AnimationController"):WaitForChild("Animator")
	local folder = ReplicatedStorage:WaitForChild("AnimatiiDot", 10)
	if not folder then
		return
	end
	for _, kfs in folder:GetChildren() do
		local a = kfs:IsA("KeyframeSequence") and animatie(kfs)
		if a then
			piste[kfs.Name] = animator:LoadAnimation(a)
		end
	end
	if piste.Plutire then
		piste.Plutire:Play(0)
	else
		-- plutirea de rezervă: modelul întreg, după un sinus, pornind de la „baza”
		baza = m:GetPivot()
		legaturaPlutire = RunService.RenderStepped:Connect(function()
			if not model or not model.Parent then
				legaturaPlutire:Disconnect()
				return
			end
			local y = math.sin(os.clock() * 2 * math.pi / PLUTIRE_PERIOADA) * PLUTIRE_INALTIME
			model:PivotTo(baza * CFrame.new(0, y, 0))
		end)
	end
end

-- Unde stă Dot acum, fără plutirea de rezervă
local function pivotFaraPlutire()
	return baza or (model and model:GetPivot())
end

-- Mută Dot (cu plutirea de rezervă, ținem minte locul și o lăsăm să-l legene acolo)
local function pune(cadru)
	if baza then
		baza = cadru
	end
	model:PivotTo(cadru)
end

-- Modelul lui Dot (pentru cadre și portrete)
function Dot.Model()
	return model
end

-- În cutscene-uri, Dot zboară prin stație (doar pentru copilul care se uită: mutarea
-- e locală). Prima mutare ține minte locul lui de la recepție, ca Revino să-l aducă înapoi.
local acasa = nil

function Dot.Muta(cadru)
	if not model then
		return
	end
	acasa = acasa or pivotFaraPlutire()
	pune(cadru)
end

function Dot.Pivot()
	return model and pivotFaraPlutire()
end

function Dot.Revino()
	if model and acasa then
		pune(acasa)
	end
	acasa = nil
end

function Dot.Porneste()
	task.spawn(function()
		local statie = Workspace:WaitForChild("StatiaNeuron", 30)
		local miez = statie and statie:WaitForChild("Miez", 10)
		local m = miez and miez:WaitForChild("Dot", 10)
		if m then
			pregateste(m)
		end
	end)
end

return Dot
