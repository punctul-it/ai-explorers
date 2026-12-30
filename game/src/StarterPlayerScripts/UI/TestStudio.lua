-- Ajutor pentru verificările automate, DOAR în Studio (în jocul publicat nu face nimic).
--
-- Interfața se verifică pe mai multe telefoane cu Device Simulator. Acolo clicurile nu
-- ajung la butoane, iar din cod nu se pot simula atingeri, deci ecranele care se deschid
-- dintr-un buton (Atelier, Stats, AI Dex, Păreri) nu pot fi măsurate. Modulul ăsta le
-- deschide când testul pune pe Workspace (pe client) atributul „TestDeschide”:
--   "Atelier", "Dex", "Statistici", "Feedback", "MeniuMai" → ecranul respectiv;
--   "Card:<Id>" → cardul de concept cu Id-ul din Shared/Carduri;
--   "Rezultat" → ecranul de final de nivel, cu un text de probă;
--   "Principal" → meniul principal (UI/Principal);
--   "Inchide" → le închide pe toate.
-- Răspunsul („ok” sau eroarea) apare în atributul „TestRaspuns”.
-- Perechea lui e „TestAvansAutomat” din Cutscene (replicile lui Dot trec singure).

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TestStudio = {}

if not RunService:IsStudio() then
	return TestStudio
end

local UI = script.Parent
local ECRANE = { "Atelier", "Dex", "Statistici", "Feedback", "Card", "Rezultat", "Principal" }

local function deschide(cerere)
	local nume, argument = cerere:match("^(%a+):?(.*)$")
	if nume == "Inchide" then
		for _, ecran in ECRANE do
			local modul = require(UI:WaitForChild(ecran))
			if modul.Ascunde then
				modul.Ascunde()
			end
		end
		require(UI:WaitForChild("MeniuMai")).Inchide()
	elseif nume == "Rezultat" then
		require(UI:WaitForChild("Rezultat")).Arata(
			"Nivel trecut!",
			"Robotul a recunoscut 4 din 5 mere. A văzut doar mere roșii, deci pe cel verde l-a ratat.",
			30, {}, 0.8)
	elseif nume == "MeniuMai" then
		require(UI:WaitForChild("MeniuMai")).Deschide()
	else
		-- Card.Arata așteaptă „Mai departe”, deci rulează separat
		task.spawn(require(UI:WaitForChild(nume)).Arata, if argument ~= "" then argument else nil)
	end
end

Workspace:GetAttributeChangedSignal("TestDeschide"):Connect(function()
	local cerere = Workspace:GetAttribute("TestDeschide")
	if typeof(cerere) ~= "string" or cerere == "" then
		return
	end
	Workspace:SetAttribute("TestDeschide", nil)
	local ok, eroare = pcall(deschide, cerere)
	Workspace:SetAttribute("TestRaspuns", if ok then "ok" else tostring(eroare))
end)

return TestStudio
