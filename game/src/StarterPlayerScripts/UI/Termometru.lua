-- Panoul „AI Director” din modul „Supraviețuire” al Balance Park (fișa ALG-BAL-DIRECTOR):
-- valul, viețile bazei și termometrul Directorului, adică media care uită încet cât din
-- val a scăpat. Bara are trei zone: albastru = prea ușor (vine o culoare nouă), verde =
-- zona bună, roșu = prea greu (pauză cu locuri în plus). Sub bară, ce a hotărât Directorul.
--
-- Construit în Studio: StarterGui.Termometru (ScreenGui), cu Panou.Titlu și Panou.Text
-- (TextLabel cu RichText), în stilul panoului RegulaRobot.

local Players = game:GetService("Players")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Termometru")
local text = gui:WaitForChild("Panou"):WaitForChild("Text")

local CELULE = 14 -- bara acoperă 0–42% (3% pe celulă), ca să încapă pe un rând
local MAXIM = 0.42
local CULORI = { PreaUsor = "#4aa8ff", Buna = "#3ddc84", PreaGreu = "#ff5a5a" }
local STINS = "#2a3d5c"
local GRI = "#8fa3c0"
local ZONE = { PreaUsor = "prea ușor", Buna = "zona bună", PreaGreu = "prea greu" }
local DECIZII = { MaiTare = "MAI TARE", Pauza = "PAUZĂ", Tine = "ȚINE-O AȘA" }

local Termometru = {}

-- stare = { Val, Valuri, Vieti, VietiMax, Intensitate, ZonaBuna = { jos, sus }, Decizie? }
function Termometru.Arata(stare)
	local jos, sus = stare.ZonaBuna[1], stare.ZonaBuna[2]
	local function zona(x)
		return if x < jos then "PreaUsor" elseif x > sus then "PreaGreu" else "Buna"
	end
	local bara = {}
	for k = 1, CELULE do
		local x = (k - 0.5) / CELULE * MAXIM
		local plin = x <= stare.Intensitate
		table.insert(bara, ('<font color="%s">■</font>'):format(if plin then CULORI[zona(x)] else STINS))
	end
	local z = zona(stare.Intensitate)
	local linii = {
		('Valul <b>%d/%d</b>   <font color="%s">·</font>   Vieți: <b>%d/%d</b>'):format(
			stare.Val, stare.Valuri, GRI, stare.Vieti, stare.VietiMax),
		table.concat(bara),
		('<font color="%s"><b>%d%%</b> · %s</font>'):format(CULORI[z], math.floor(stare.Intensitate * 100 + 0.5), ZONE[z]),
	}
	if stare.Decizie then
		table.insert(linii, ('<font color="%s">Decizia:</font> <b>%s</b>'):format(GRI, DECIZII[stare.Decizie]))
	end
	text.Text = table.concat(linii, "\n")
	gui.Enabled = true
end

function Termometru.Ascunde()
	gui.Enabled = false
end

return Termometru
