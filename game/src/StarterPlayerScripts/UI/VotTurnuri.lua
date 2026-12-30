-- Panoul „Turnurile votează” din Balance Park (AdaBoost, fișa ALG-BAL-ADA, nivelurile 8 și
-- 9): pentru fiecare turn pus, semnul lui, cât greșește (pe greutăți) și bara votului; jos,
-- câți roboți sunt tratați corect de toate turnurile împreună. Un vot 0 sau negativ apare
-- roșu: turnul repetă greșelile celor dinainte.
--
-- Construit în Studio: StarterGui.VotTurnuri (ScreenGui), clonat din Termometru: Panou.Titlu
-- și Panou.Text (TextLabel cu RichText).

local Players = game:GetService("Players")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("VotTurnuri")
local text = gui:WaitForChild("Panou"):WaitForChild("Text")

local VERDE = "#3ddc84"
local ROSU = "#ff5a5a"
local GRI = "#8fa3c0"
local STINS = "#2a3d5c"
local GALBEN = "#ffd34d"
local CELULE = 10

local NUME = { Coif = "Coif", Ochi = "Ochi roșii", Antena = "Antenă", Armura = "Armură" }

local VotTurnuri = {}

local function virgula(x)
	return (("%.2f"):format(x):gsub("%.", ","))
end

-- r = { Runde = { { Semn, Eroare, Vot } }, Corecte } de la server, sau nil (niciun turn);
-- total = câți roboți sunt
function VotTurnuri.Arata(r, total)
	local linii = {}
	if not r or #r.Runde == 0 then
		table.insert(linii, ('<font color="%s">Pune un turn: alege un semn de jos.</font>'):format(GRI))
	else
		for k, runda in r.Runde do
			table.insert(linii, ("<b>Turnul %d · %s</b>"):format(k, NUME[runda.Semn] or runda.Semn))
			local procent = math.floor(runda.Eroare * 100 + 0.5)
			if runda.Vot <= 1e-9 then
				table.insert(linii, ('<font color="%s">greșește %d%% · vot 0: repetă greșelile!</font>'):format(ROSU, procent))
			else
				local pline = math.clamp(math.floor(runda.Vot * 3 + 0.5), 1, CELULE)
				table.insert(linii, ('<font color="%s">greșește %d%% · vot </font><font color="%s">%s</font><font color="%s">%s</font> <b>%s</b>'):format(
					GRI, procent, GALBEN, string.rep("■", pline), STINS, string.rep("■", CELULE - pline), virgula(runda.Vot)))
			end
		end
		table.insert(linii, ('Împreună: <font color="%s"><b>%d din %d</b></font> tratați corect'):format(
			if r.Corecte == total then VERDE else ROSU, r.Corecte, total))
	end
	text.Text = table.concat(linii, "\n")
	gui.Enabled = true
end

function VotTurnuri.Ascunde()
	gui.Enabled = false
end

return VotTurnuri
