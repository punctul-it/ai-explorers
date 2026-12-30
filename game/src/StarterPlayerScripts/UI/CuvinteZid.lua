-- Panoul „Zidul învață” din „Zidul care învață” (Shield Base, nivelul 7, fișa
-- ALG-SHIELD-NB): câte mesaje a marcat copilul, curba testelor (după 10, 20 și 40 de
-- mesaje) și cuvintele învățate până acum: roșii cele care trag spre păcăleală, verzi cele
-- care trag spre bun, mai mari când trag mai tare. Așa se vede că zidul nu înțelege
-- mesajele: printre cuvintele „tari” apar și „la”, „de” sau „ai”.
--
-- Construit în Studio: StarterGui.CuvinteZid (ScreenGui), clonat din Termometru: Panou.Titlu
-- și Panou.Text (TextLabel cu RichText).

local Players = game:GetService("Players")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("CuvinteZid")
local text = gui:WaitForChild("Panou"):WaitForChild("Text")

local ROSU = "#ff6b6b"
local VERDE = "#3ddc84"
local GRI = "#8fa3c0"
local STINS = "#2a3d5c"

local CuvinteZid = {}

local function escape(t)
	return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Mai mare când trage mai tare (factorul e de câte ori mai des apare într-o parte)
local function marime(factor)
	local tarie = math.abs(math.log(factor))
	return math.floor(14 + math.min(tarie, 2) * 4 + 0.5)
end

local function cuvinte(lista, culoare)
	local parti = {}
	for _, c in lista do
		table.insert(parti, ('<font color="%s" size="%d"><b>%s</b></font>'):format(culoare, marime(c.Factor), escape(c.Cuvant)))
	end
	return if #parti > 0 then table.concat(parti, "  ") else ('<font color="%s">încă nimic</font>'):format(GRI)
end

-- stare = { Marcate, Total, TestDupa = { 10, 20, 40 }, Scoruri = { 7, 9 }, Cuvinte = { Pacaleli, Bune }? }
function CuvinteZid.Arata(stare)
	local linii = {
		('Mesaje marcate: <b>%d/%d</b>'):format(stare.Marcate, stare.Total),
		('<font color="%s">Testul zidului (10 mesaje noi):</font>'):format(GRI),
	}
	for i, dupa in stare.TestDupa do
		local scor = stare.Scoruri[i]
		if scor then
			table.insert(linii, ('după %d: <font color="%s">%s</font><font color="%s">%s</font> <b>%d/10</b>'):format(
				dupa, VERDE, string.rep("■", scor), STINS, string.rep("■", 10 - scor), scor))
		else
			table.insert(linii, ('<font color="%s">după %d: încă nu</font>'):format(GRI, dupa))
		end
	end
	if stare.Cuvinte then
		table.insert(linii, ('<font color="%s">Trag spre păcăleală:</font>'):format(GRI))
		table.insert(linii, cuvinte(stare.Cuvinte.Pacaleli, ROSU))
		table.insert(linii, ('<font color="%s">Trag spre bun:</font>'):format(GRI))
		table.insert(linii, cuvinte(stare.Cuvinte.Bune, VERDE))
	end
	text.Text = table.concat(linii, "\n")
	gui.Enabled = true
end

function CuvinteZid.Ascunde()
	gui.Enabled = false
end

return CuvinteZid
