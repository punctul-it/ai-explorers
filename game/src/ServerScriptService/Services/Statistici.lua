-- Statisticile robotului: câte una pe zonă (Config.Statistici), de la 0 la 99,
-- calculate din cât de bine a înțeles copilul mecanica zonei. Fiecare mecanică dă
-- funcția Stapanire(profil) -> (0..1, text scurt). OVR = media statisticilor.
-- Rezultatul stă pe robot ca atribute (le văd toți jucătorii, deci și panoul):
--   Stat<Id> = 0..99, Detaliu<Id> = de ex. „7 puncte din 15”, OVR = 0..99
--   Stele = toate stelele strânse la lecții, Carduri = câte carduri are în AI Dex,
--   Niveluri = JSON { [mecanică] = cel mai mare nivel trecut cu cel puțin 2 stele }
--   (după ele se deblochează piesele-recompensă din Atelier, vezi Config.Robot.Deblocat)

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Mecanici = script.Parent.Parent.Mecanici

local MAXIM = 99

local Statistici = {}

-- { [Id] = { Valoare, Detaliu } }, OVR
function Statistici.Calculeaza(profil)
	local rezultat, suma = {}, 0
	for _, stat in Config.Statistici do
		local modul = Mecanici:FindFirstChild(stat.Mecanica)
		local mecanica = modul and require(modul)
		local fractiune, detaliu = 0, "Încă neîncercat"
		if mecanica and mecanica.Stapanire then
			fractiune, detaliu = mecanica.Stapanire(profil)
		end
		local valoare = math.floor(math.clamp(fractiune, 0, 1) * MAXIM + 0.5)
		rezultat[stat.Id] = { Valoare = valoare, Detaliu = detaliu }
		suma += valoare
	end
	return rezultat, math.floor(suma / #Config.Statistici + 0.5)
end

-- Progresul care deblochează piese: { Stele, Carduri }
function Statistici.Progres(profil)
	local stele, carduri = 0, 0
	local niveluri = {} -- [mecanică] = cel mai mare nivel trecut (cu cel puțin 2 stele)
	for nume, mecanica in profil.Progres or {} do
		for nivel, puncte in (type(mecanica) == "table" and mecanica.Puncte) or {} do
			stele += puncte
			local n = tonumber(nivel)
			if n and puncte >= 2 and n > (niveluri[nume] or 0) then
				niveluri[nume] = n
			end
		end
	end
	for _ in profil.Carduri or {} do
		carduri += 1
	end
	return { Stele = stele, Carduri = carduri, Niveluri = niveluri }
end

function Statistici.PunePeRobot(robot, profil)
	local progres = Statistici.Progres(profil)
	robot:SetAttribute("Stele", progres.Stele)
	robot:SetAttribute("Carduri", progres.Carduri)
	robot:SetAttribute("Niveluri", HttpService:JSONEncode(progres.Niveluri))
	local rezultat, ovr = Statistici.Calculeaza(profil)
	for id, s in rezultat do
		robot:SetAttribute("Stat" .. id, s.Valoare)
		robot:SetAttribute("Detaliu" .. id, s.Detaliu)
	end
	robot:SetAttribute("OVR", ovr)
end

return Statistici
