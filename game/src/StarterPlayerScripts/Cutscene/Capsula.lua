-- Capsula robotului din intro (doar pe client): robotul copilului așteaptă în lobby,
-- într-o capsulă de sticlă, și e „dezvelit” înainte de Atelier.
--   Capsula.Pune(cadru): pune o copie a capsulei în lobby (cadru = unde stă baza; fața
--     capsulei, -Z, spre cameră) și trimite robotul înăuntru (RobotClient.Trimite). Se
--     cheamă la începutul intro-ului: robotul ajunge acolo cât copilul e încă în spațiu.
--   Capsula.Deschide(): capsula pornește: conturul și platforma se aprind, un disc de
--     scanare urcă peste robot, iese abur, iar tubul de sticlă se ridică și dispare.
--   Capsula.Elibereaza(): robotul nu mai e ținut în capsulă (poate ieși).
--   Capsula.Strange(): scoate capsula (la finalul intro-ului sau la SARI).
-- Cât capsula îl ține, robotul e trimis înapoi înăuntru dacă pleacă: serverul poate
-- reconstrui robotul după ce se încarcă profilul (robotul nou pleacă după copil), iar
-- capsula ar rămâne goală.
-- Robotul iese singur din capsulă: Atelierul îl cheamă în fața copilului, iar la final
-- RobotClient.Cheama() îl aduce lângă copil.
-- Construit în Studio: ReplicatedStorage.Modele.Capsula (Baza cu Abur, ConturJos,
-- Platforma cu Lumina, Carcasa, ConturSus, Capac, Stalp x3, Scan, Centru cu Attachment
-- „Loc”), pivotul la mijlocul bazei, pe podea.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local Efecte = require(script.Parent:WaitForChild("Efecte"))

local Capsula = {}

-- Culori domoale (Vlad: prea mult neon): contururile se aprind într-un cyan stins, iar
-- platforma doar se luminează, fără neon
local CYAN_STINS = Color3.fromRGB(40, 150, 185)
local PLATFORMA_APRINSA = Color3.fromRGB(120, 190, 215)
local VERTICAL = CFrame.Angles(0, 0, math.pi / 2)

local copie = nil
local tine = false -- robotul trebuie să stea în capsulă

local function tween(obiect, durata, proprietati, stil, directie)
	local t = TweenService:Create(obiect, TweenInfo.new(durata, stil or Enum.EasingStyle.Quad,
		directie or Enum.EasingDirection.Out), proprietati)
	t:Play()
	return t
end

function Capsula.Pune(cadru)
	Capsula.Strange()
	local sursa = ReplicatedStorage:FindFirstChild("Modele") and ReplicatedStorage.Modele:FindFirstChild("Capsula")
	if not sursa then
		return
	end
	copie = sursa:Clone()
	copie:PivotTo(cadru)
	copie.Parent = Workspace
	tine = true
	local aceasta = copie
	task.spawn(function()
		while tine and copie == aceasta do
			local robot = RobotClient.Asteapta()
			local loc = aceasta.Centru.Loc
			local urmarire = robot:FindFirstChild("Urmarire")
			if tine and urmarire and urmarire.Attachment1 ~= loc then
				RobotClient.Trimite(loc)
			end
			task.wait(0.25)
		end
	end)
end

-- O piesă de contur se aprinde: devine neon, într-un cyan stins
local function aprinde(parte)
	parte.Material = Enum.Material.Neon
	tween(parte, 0.6, { Color = CYAN_STINS })
end

function Capsula.Deschide()
	if not copie then
		return
	end
	local c = copie
	local baza = c:GetPivot()
	-- 1. pornește: conturul de jos, platforma și lumina
	aprinde(c.ConturJos)
	tween(c.Platforma, 0.6, { Color = PLATFORMA_APRINSA })
	tween(c.Platforma.Lumina, 0.6, { Brightness = 1.2 })
	Efecte.Aprindere(1)
	task.delay(0.25, function()
		aprinde(c.ConturSus)
		Efecte.Aprindere(3)
	end)
	-- 2. scanarea: un disc de lumină urcă peste robot și coboară la loc
	task.delay(0.5, function()
		c.Scan.Transparency = 0.65
		c.Scan.CFrame = baza * CFrame.new(0, 1.2, 0) * VERTICAL
		tween(c.Scan, 0.8, { CFrame = baza * CFrame.new(0, 7.6, 0) * VERTICAL }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			.Completed:Once(function()
				tween(c.Scan, 0.6, { CFrame = baza * CFrame.new(0, 1.2, 0) * VERTICAL, Transparency = 1 }, Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut)
			end)
		Efecte.Aprindere(5)
	end)
	-- 3. abur și tubul de sticlă care se ridică și dispare
	task.delay(1.6, function()
		c.Baza.Abur.Abur:Emit(45)
		Efecte.Sunet("Whoosh", 0.75, 0.6)
		local carcasa = c.Carcasa
		tween(carcasa, 1.3, { CFrame = carcasa.CFrame + Vector3.new(0, 7.5, 0), Transparency = 1 }, Enum.EasingStyle.Quart,
			Enum.EasingDirection.InOut)
		tween(c.Platforma.Lumina, 1.3, { Brightness = 2, Range = 12 })
	end)
	task.delay(2.6, function()
		Efecte.Aprindere("gata")
	end)
end

function Capsula.Elibereaza()
	tine = false
end

function Capsula.Strange()
	tine = false
	if copie then
		copie:Destroy()
		copie = nil
	end
end

return Capsula
