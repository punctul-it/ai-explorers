-- Construiește robotul din piesele alese de copil (profil.Robot.Aspect).
-- Piesele sunt construite în Studio, în ReplicatedStorage.Modele.PieseRobot (le vede
-- și clientul, pentru previzualizările din Atelier):
--   Corp/<id>, Cap/<id>, Mers/<id>, Antena/<id>, Accesoriu/<id>  (modele, lângă origine)
--   Fata/<id>                                     (SurfaceGui-uri cu ochii)
-- Piesele se stivuiesc după cutiile lor: Mers sub Corp, Cap pe Corp, Antena pe Cap.
-- Accesoriul se prinde după atributul „Ancora” al modelului:
--   SusCap     pe creștetul capului (șapcă, joben, coroană, aură); antena trece peste el.
--              Capul poate avea atributul „Afundare” (cât intră accesoriul în el), iar
--              accesoriul „Jos” (la ce înălțime atinge capul)
--   FataCap    în fața ecranului capului (ochelari)
--   LateralCap în jurul capului (căști): piesele cu atributul „Latura” (-1 / 1) se mută
--              în dreptul urechilor, după lățimea capului, iar piesa cu „Banda” se
--              lungește peste creștet
--   Gat        la gât, în față (papion)
--   SpateCorp  pe spatele corpului (jetpack, pelerină)
-- Stickerul (Sticker/<id>) e o piesă subțire, centrată în origine, cu sigla într-un
-- SurfaceGui pe fața din față (-Z); piesa e invizibilă, așa că sigla pare imprimată.
-- Se lipește pe pieptul corpului, în punctul dat de atributul „Sticker” al modelului de
-- Corp (Vector3, în coordonatele șablonului, pe suprafața din față); fără atribut, în
-- mijlocul feței din față a corpului.
-- Robotul are o rădăcină invizibilă (PrimaryPart, „Radacina”) care nu se schimbă
-- niciodată: pe ea stau urmărirea și etichetele, iar piesele se sudează de ea.
-- Atribute folosite pe piese:
--   Vopsea  = true: piesa ia culoarea aleasă
--   Lumina  = true: piesa se aprinde când robotul are nume (becuri, flacăra)
--   PeSol   = true (pe modelul de Mers): robotul merge pe sol, nu plutește
--   Articulatie = „Picior1”, „Picior2” sau „Roata”: piesa se mișcă (o animă RobotClient),
--     rotindu-se în jurul punctului „Pivot” (Vector3, în coordonatele șablonului)
-- Nume de piese pe care se bazează restul codului: Cap, Ecran (fața stă pe el).
-- Atribute puse pe robot, pentru client: Sol, Sus și Aspect<categorie> (vezi RobotClient).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local SUPRAPUNERE = 0.1 -- cât intră o piesă în cea de sub ea, ca să pară lipite
local DEASUPRA_ETICHETA = 0.7 -- cât de sus peste robot stă numele, în studs
local DEASUPRA_BALON = 1.9 -- și balonul de vorbă

local AsamblareRobot = {}

local function piese()
	return ReplicatedStorage:WaitForChild("Modele"):WaitForChild("PieseRobot")
end

-- Aspectul complet și valid: orice categorie lipsă, necunoscută sau (cu „progres” dat)
-- încă blocată ia valoarea implicită
function AsamblareRobot.Valideaza(aspect, progres)
	local rezultat = {}
	for categorie, implicit in Config.Robot.AspectImplicit do
		local ales = type(aspect) == "table" and aspect[categorie]
		local optiune = type(ales) == "string" and Config.Robot.Optiune(categorie, ales)
		local bun = optiune and (progres == nil or Config.Robot.Deblocat(optiune, progres))
		rezultat[categorie] = if bun then ales else implicit
	end
	return rezultat
end

-- Cutia unui model-șablon: centrul și mărimea, aliniate cu axele lumii (nil pentru un model
-- gol, ca antena „Fara”). Se calculează din colțurile pieselor vizibile, nu cu
-- GetBoundingBox: acela folosește orientarea pivotului modelului, care poate fi rotită (de
-- ex. după primul cilindru culcat), și atunci marginile ieșeau greșite (ochelari plutind în
-- fața ecranului, joben deasupra capului).
local COLTURI = {
	Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1),
	Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(1, -1, -1), Vector3.new(-1, -1, -1),
}
local function cutie(model)
	local mn, mx = nil, nil
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local jumatate = p.Size / 2
			for _, c in COLTURI do
				local punct = p.CFrame:PointToWorldSpace(jumatate * c)
				mn = if mn then mn:Min(punct) else punct
				mx = if mx then mx:Max(punct) else punct
			end
		end
	end
	if not mn then
		return nil
	end
	return (mn + mx) / 2, mx - mn
end

-- Clonează piesele unui șablon pe robot, deplasate cu „deplasare” față de rădăcină
local function pune(robot, sablon, categorie, deplasare, culoare)
	local radacina = robot.PrimaryPart
	for _, original in sablon:GetChildren() do
		if original:IsA("BasePart") then
			local p = original:Clone()
			p.CFrame = radacina.CFrame * CFrame.new(deplasare) * original.CFrame
			p.Anchored = false
			p.Massless = true
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			if p:GetAttribute("Vopsea") then
				p.Color = culoare
			end
			p:SetAttribute("Piesa", categorie)
			if p:GetAttribute("Articulatie") then
				-- Piesă care se mișcă: sudură cu C0, pe care clientul o rotește în jurul pivotului
				local sudura = Instance.new("Weld")
				sudura.Name = "Articulatie"
				sudura.Part0 = radacina
				sudura.Part1 = p
				sudura.C0 = CFrame.new(deplasare) * original.CFrame
				sudura.Parent = p
				p:SetAttribute("Baza", sudura.C0)
				p:SetAttribute("Pivot", deplasare + (p:GetAttribute("Pivot") or Vector3.zero))
			else
				local sudura = Instance.new("WeldConstraint")
				sudura.Part0 = radacina
				sudura.Part1 = p
				sudura.Parent = p
			end
			p.Parent = robot
		end
	end
end

-- Pregătește accesoriile „LateralCap” pentru un cap de mărimea dată: o copie a șablonului
-- (făcut în jurul originii = centrul capului) cu căștile mutate în dreptul urechilor și
-- banda lungită cât capul, pe creștet
local function pentruCap(sablon, marimeCap)
	local latimeCap = marimeCap.X
	local copie = sablon:Clone()
	for _, p in copie:GetChildren() do
		if p:IsA("BasePart") then
			local latura = p:GetAttribute("Latura")
			if latura then
				p.CFrame = CFrame.new(latura * (latimeCap / 2 + p.Size.X / 2 - 0.05), 0, 0) * p.CFrame
			elseif p:GetAttribute("Banda") then
				p.Size = Vector3.new(latimeCap + 0.3, p.Size.Y, p.Size.Z)
				p.CFrame = CFrame.new(0, marimeCap.Y / 2 + p.Size.Y / 2 - 0.04, 0) * p.CFrame
			end
		end
	end
	return copie
end

-- Scoate piesele vechi și pune piesele din „aspect”. Întoarce aspectul validat.
-- „progres” (opțional) = { Stele, Carduri }: piesele încă blocate nu se pun.
function AsamblareRobot.Asambleaza(robot, aspect, progres)
	aspect = AsamblareRobot.Valideaza(aspect, progres)
	local folder = piese()
	local culoare = Config.Robot.Optiune("Culoare", aspect.Culoare).Culoare

	for _, copil in robot:GetChildren() do
		if copil:GetAttribute("Piesa") then
			copil:Destroy()
		end
	end

	-- Corpul stă centrat pe rădăcină; celelalte se mută doar pe verticală
	local corp = folder.Corp[aspect.Corp]
	local centruCorp, marimeCorp = cutie(corp)
	pune(robot, corp, "Corp", -centruCorp, culoare)
	local susCorp, josCorp = marimeCorp.Y / 2, -marimeCorp.Y / 2

	local jos = josCorp
	local mers = folder.Mers[aspect.Mers]
	local centru, marime = cutie(mers)
	if centru then
		local dy = josCorp + SUPRAPUNERE - (centru.Y + marime.Y / 2)
		pune(robot, mers, "Mers", Vector3.new(0, dy, 0), culoare)
		jos = centru.Y - marime.Y / 2 + dy
	end

	local cap = folder.Cap[aspect.Cap]
	centru, marime = cutie(cap)
	local dyCap = susCorp - SUPRAPUNERE - (centru.Y - marime.Y / 2)
	pune(robot, cap, "Cap", Vector3.new(0, dyCap, 0), culoare)
	local sus = centru.Y + marime.Y / 2 + dyCap
	local centruCap, marimeCap = centru + Vector3.new(0, dyCap, 0), marime

	-- Accesoriul (vezi „Ancora” sus)
	local accesoriu = folder.Accesoriu[aspect.Accesoriu]
	local ancora = accesoriu:GetAttribute("Ancora")
	if ancora == "LateralCap" then
		accesoriu = pentruCap(accesoriu, marimeCap)
	end
	centru, marime = cutie(accesoriu)
	if centru then
		local deplasare
		if ancora == "SusCap" then
			-- capetele ascuțite sau rotunde (atributul „Afundare” al capului, în studs) lasă
			-- accesoriul să intre mai mult în ele, altfel ar părea că plutește pe vârf
			-- „Jos” (pe accesoriu) = înălțimea la care atinge capul, dacă are părți care intră în
			-- cap (de ex. calota rotundă a șepcii); altfel, marginea lui de jos
			local afundare = cap:GetAttribute("Afundare") or SUPRAPUNERE
			local jos = accesoriu:GetAttribute("Jos") or (centru.Y - marime.Y / 2)
			local dy = sus - afundare - jos
			deplasare = Vector3.new(0, dy, 0)
			sus = centru.Y + marime.Y / 2 + dy
		elseif ancora == "FataCap" then
			local ecranSablon = cap:FindFirstChild("Ecran")
			local yEcran = if ecranSablon then ecranSablon.Position.Y + dyCap else centruCap.Y
			-- în fața a ce e mai în față: ecranul sau capul (la Dom, ecranul e sub sticlă)
			local zFata = centruCap.Z - marimeCap.Z / 2
			if ecranSablon then
				zFata = math.min(zFata, ecranSablon.Position.Z - ecranSablon.Size.Z / 2)
			end
			deplasare = Vector3.new(-centru.X, yEcran - centru.Y, zFata - (centru.Z + marime.Z / 2) - 0.02)
		elseif ancora == "LateralCap" then
			deplasare = Vector3.new(0, centruCap.Y, centruCap.Z)
		elseif ancora == "Gat" then
			-- sub bărbie, puțin în fața corpului (altfel îl ascunde capul)
			deplasare = Vector3.new(-centru.X, susCorp - 0.24 - centru.Y, -marimeCorp.Z / 2 - (centru.Z + marime.Z / 2) - 0.03)
		elseif ancora == "SpateCorp" then
			deplasare = Vector3.new(-centru.X, 0.05 - centru.Y, marimeCorp.Z / 2 - (centru.Z - marime.Z / 2) - 0.05)
		end
		if deplasare then
			pune(robot, accesoriu, "Accesoriu", deplasare, culoare)
		end
	end
	if accesoriu.Parent == nil then
		accesoriu:Destroy() -- copia făcută pentru căști
	end

	-- Stickerul, pe piept (vezi „Sticker” sus). Fața lui din spate atinge corpul.
	local sticker = folder.Sticker[aspect.Sticker]
	local placuta = sticker:FindFirstChildWhichIsA("BasePart")
	if placuta then
		local punct = corp:GetAttribute("Sticker")
			or Vector3.new(centruCorp.X, centruCorp.Y, centruCorp.Z - marimeCorp.Z / 2)
		local grosime = placuta.Size.Z / 2 + 0.005
		pune(robot, sticker, "Sticker", punct - centruCorp - Vector3.new(0, 0, grosime), culoare)
	end

	local antena = folder.Antena[aspect.Antena]
	centru, marime = cutie(antena)
	if centru then
		local dy = sus - SUPRAPUNERE / 2 - (centru.Y - marime.Y / 2)
		pune(robot, antena, "Antena", Vector3.new(0, dy, 0), culoare)
		sus = centru.Y + marime.Y / 2 + dy
	end

	-- Fața: pe piesa „Ecran” a capului
	local ecran = robot:FindFirstChild("Ecran")
	if ecran then
		local fata = folder.Fata[aspect.Fata]:Clone()
		fata.Name = "Fata"
		fata.Parent = ecran
	end

	-- Etichetele stau deasupra robotului, oricât de înalt ar fi
	local radacina = robot.PrimaryPart
	radacina.Eticheta.StudsOffset = Vector3.new(0, sus + DEASUPRA_ETICHETA, 0)
	radacina.Balon.StudsOffset = Vector3.new(0, sus + DEASUPRA_BALON, 0)

	-- Pentru client: cât de jos ajunge robotul (dacă merge pe sol) și cât de sus
	robot:SetAttribute("Sol", if mers:GetAttribute("PeSol") then -jos else nil)
	robot:SetAttribute("Sus", sus)
	-- Și piesele alese (AspectCap, AspectFata...), ca Atelierul să arate ce e selectat
	for categorie, id in aspect do
		robot:SetAttribute("Aspect" .. categorie, id)
	end
	return aspect
end

return AsamblareRobot
