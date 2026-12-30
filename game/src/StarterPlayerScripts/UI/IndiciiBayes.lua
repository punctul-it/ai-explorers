-- Panoul „Naive Bayes” din Scan Lab (fișa ALG-SCAN-NB, nivelurile 8 și 9): pentru obiectul
-- de pe bandă, câte o bară pentru fiecare indiciu (culoare, formă, codiță), care arată cât
-- trage indiciul spre țintă (de ex. „măr”) față de celelalte lucruri, apoi procentul final.
-- Când un indiciu n-a apărut niciodată în sac (fără regula +1), bara se face roșie: „0!”.
-- La „Zero e periculos”, sub indicii stă comutatorul „+1” (regula lui Laplace).
--
-- Construit în Studio: StarterGui.IndiciiBayes (ScreenGui), clonat din Termometru: Panou.Titlu,
-- Panou.Text (TextLabel cu RichText) și Panou.Plus1 (TextButton cu UIStroke „Contur” și
-- textul în Eticheta), ascuns la nivelurile fără comutator.

local Players = game:GetService("Players")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("IndiciiBayes")
local panou = gui:WaitForChild("Panou")
local text = panou:WaitForChild("Text")
local plus1 = panou:WaitForChild("Plus1")

local VERDE = "#3ddc84"
local ROSU = "#ff5a5a"
local GRI = "#8fa3c0"
local STINS = "#2a3d5c"
local CELULE = 10
local ROSU_BUTON = Color3.fromRGB(255, 95, 95)
local VERDE_BUTON = Color3.fromRGB(70, 225, 130)

local NUME_TRASATURI = { Culoare = "Culoare", Forma = "Formă", Codita = "Codiță" }
local NUME_VALORI = {
	Rosu = "roșu", Verde = "verde", Galben = "galben", Albastru = "albastru",
	rotund = "rotund", para = "ca o pară", lung = "lung",
}

local IndiciiBayes = {}

local laSchimbare = nil -- function(pornit), pentru comutatorul „+1”
local pornit = false

local function valoare(indiciu)
	if indiciu.Trasatura == "Codita" then
		return if indiciu.Valoare then "are" else "n-are"
	end
	return NUME_VALORI[indiciu.Valoare] or tostring(indiciu.Valoare)
end

-- O bară: partea verde = cât trage indiciul spre țintă (din cele două probabilități)
local function bara(indiciu, numeTinta)
	if indiciu.PDa == 0 and indiciu.PNu == 0 then
		return ('<font color="%s"><b>0 la amândouă: nu știe!</b></font>'):format(ROSU)
	elseif indiciu.PDa == 0 then
		return ('<font color="%s"><b>0 la %s!</b></font>'):format(ROSU, numeTinta)
	end
	local parte = indiciu.PDa / (indiciu.PDa + indiciu.PNu)
	local pline = math.floor(parte * CELULE + 0.5)
	local spre = if parte > 0.55 then ("spre %s"):format(numeTinta) elseif parte < 0.45 then "spre altceva" else "la fel"
	return ('<font color="%s">%s</font><font color="%s">%s</font> <font color="%s">%s</font>'):format(
		VERDE, string.rep("■", pline), STINS, string.rep("■", CELULE - pline), GRI, spre)
end

-- r = un rezultat al valului ({ Indicii, Procent, Raspuns }) sau nil (încă niciun obiect);
-- denumire = „un măr verde”; numeTinta = „măr”; cuPlus1 = regula +1 pornită
function IndiciiBayes.Arata(r, denumire, numeTinta, cuPlus1)
	local linii = {
		('<font color="%s">Regula +1: </font><b>%s</b>'):format(GRI, if cuPlus1 then "pornită" else "oprită"),
	}
	if r then
		table.insert(linii, ("<b>%s</b>"):format(denumire))
		for _, indiciu in r.Indicii do
			table.insert(linii, ('<font color="%s">%s: %s</font>'):format(GRI, NUME_TRASATURI[indiciu.Trasatura], valoare(indiciu)))
			table.insert(linii, bara(indiciu, numeTinta))
		end
		table.insert(linii, if r.Procent
			then ("= <b>%d%% %s</b>"):format(r.Procent, numeTinta)
			else ('= <font color="%s"><b>nu știe</b></font>'):format(ROSU))
	else
		table.insert(linii, ('<font color="%s">Aici apar indiciile fiecărui obiect.</font>'):format(GRI))
	end
	text.Text = table.concat(linii, "\n")
	gui.Enabled = true
end

local function deseneazaComutator()
	local culoare = if pornit then VERDE_BUTON else ROSU_BUTON
	plus1.Contur.Color = culoare
	plus1.Eticheta.TextColor3 = culoare
	plus1.Eticheta.Text = if pornit then "+1: PORNIT" else "+1: OPRIT"
end

plus1.Activated:Connect(function()
	if not laSchimbare then
		return
	end
	pornit = not pornit
	deseneazaComutator()
	laSchimbare(pornit)
end)

-- Comutatorul „+1”: vizibil, cu starea dată; functie(pornit) la fiecare apăsare.
-- Cu functie = nil, comutatorul se vede, dar nu se poate apăsa (cât trece valul).
function IndiciiBayes.Comutator(vizibil, stare, functie)
	plus1.Visible = vizibil
	if stare ~= nil then
		pornit = stare
	end
	laSchimbare = functie
	plus1.AutoButtonColor = functie ~= nil
	deseneazaComutator()
end

function IndiciiBayes.Ascunde()
	laSchimbare = nil
	plus1.Visible = false
	gui.Enabled = false
end

return IndiciiBayes
