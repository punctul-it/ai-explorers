-- Panoul „Întrebările robotului” din Scan Lab (arborele de decizie, fișa ALG-SCAN-TREE):
-- arată arborele crescut din sacul copilului, ca listă de întrebări cu da și nu:
--   E rotund? · desparte 31%
--     da → Are codiță? · desparte 100%
--            da → e măr
--            nu → nu e măr
--     nu → nu e măr
-- „desparte X%” = cât din amestecul de exemple a despărțit întrebarea (câștigul de
-- informație împărțit la entropia grupului). La fiecare obiect din val, drumul lui prin
-- arbore se face galben, iar restul se stinge.
--
-- Construit în Studio: StarterGui.ArboreRobot (ScreenGui), cu Panou.Titlu și Panou.Arbore
-- (TextLabel cu RichText), în stilul panoului RegulaRobot. Arborele vine de la server
-- (Mecanici/Arbore.Pentru): { Text, Curata, Da, Nu } sau { Frunza = "Da"/"Nu"/"NuStiu" }.

local Players = game:GetService("Players")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("ArboreRobot")
local text = gui:WaitForChild("Panou"):WaitForChild("Arbore")

local ALB = "#f0f4fa"
local STINS = "#5f7290"
local GALBEN = "#ffd34d"
local VERDE = "#3ddc84"
local GRI = "#8fa3c0"
local PAS = "\u{2003}\u{2003}" -- indentarea unui nivel (spații late, ca să se vadă și pe telefon)

local ArboreRobot = {}

local arbore, numeTinta = nil, "măr"

-- Rândurile arborelui: { Id = drumul până la nod („”, „D”, „DN”...), Text }
local function randuri(nod, id, adancime, prefix, lista)
	local indent = string.rep(PAS, adancime)
	if nod.Frunza then
		local concluzie = if nod.Frunza == "Da" then ("e %s"):format(numeTinta)
			elseif nod.Frunza == "Nu" then ("nu e %s"):format(numeTinta) else "nu știu"
		table.insert(lista, { Id = id, Indent = indent, Prefix = prefix, Text = concluzie, Frunza = nod.Frunza })
		return
	end
	table.insert(lista, { Id = id, Indent = indent, Prefix = prefix, Text = nod.Text,
		Despre = ("desparte %d%%"):format(math.floor(nod.Curata * 100 + 0.5)) })
	randuri(nod.Da, id .. "D", adancime + 1, "da → ", lista)
	randuri(nod.Nu, id .. "N", adancime + 1, "nu → ", lista)
end

-- Desenează arborele; „pe” = mulțimea Id-urilor de pe drumul obiectului curent (sau nil)
local function deseneaza(pe)
	if not arbore then
		return
	end
	local lista = {}
	randuri(arbore, "", 0, "", lista)
	local linii = {}
	for _, r in lista do
		local culoare = if not pe then ALB elseif pe[r.Id] then GALBEN else STINS
		local corp
		if r.Frunza then
			local cf = if pe then culoare elseif r.Frunza == "Da" then VERDE else GRI
			corp = ('<font color="%s"><b>%s</b></font>'):format(cf, r.Text)
		else
			corp = ('<font color="%s"><b>%s</b></font> <font color="%s" size="13">· %s</font>')
				:format(culoare, r.Text, if pe and not pe[r.Id] then STINS else GRI, r.Despre)
		end
		table.insert(linii, ('%s<font color="%s">%s</font>%s'):format(r.Indent, culoare, r.Prefix, corp))
	end
	text.Text = table.concat(linii, "\n")
end

-- Arată arborele crescut din sac (nil = sacul gol: robotul n-are întrebări)
function ArboreRobot.Arata(nouArbore, nume)
	arbore, numeTinta = nouArbore, nume or numeTinta
	if not arbore then
		text.Text = ('<font color="%s">Niciun exemplu, nicio întrebare.</font>'):format(GRI)
	else
		deseneaza(nil)
	end
	gui.Enabled = true
end

-- Aprinde drumul unui obiect: drum = { { Text, Raspuns = bool } } de la server
function ArboreRobot.Drum(drum)
	local pe, id = { [""] = true }, ""
	for _, pas in drum or {} do
		id ..= if pas.Raspuns then "D" else "N"
		pe[id] = true
	end
	deseneaza(pe)
end

function ArboreRobot.Ascunde()
	gui.Enabled = false
	arbore = nil
end

return ArboreRobot
