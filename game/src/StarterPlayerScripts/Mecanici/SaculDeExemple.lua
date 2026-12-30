-- Partea de client a mecanicii „Sacul de exemple”: obiectele apar prin zonă, copilul
-- aleargă peste ele ca să le bage în sac (robotul le „înghite”), iar la final vine
-- valul: obiecte noi cad pe bandă, robotul spune ce crede că e fiecare și le pune în
-- coșul „e țintă” (dreapta) sau „nu e țintă” (stânga). Ce a greșit se vede pe loc.
-- Răspunsurile robotului vin de la server abia la val; aici doar se animă.
-- Obiectele sunt locale: fiecare copil își vede doar lecția lui.
-- Stația e construită în Studio: Workspace.Statii.SaculDeExemple, cu
--   Teren (piesă invizibilă: zona în care apar obiectele, fața de sus = solul),
--   Test.Scanare (unde se oprește fiecare obiect din val), Test.LocRobot (unde stă
--   robotul la val, cu fața spre cameră), Test.Camera, Test.CosDa / Test.CosNu
--   (coșurile, cu Interior și Eticheta.Text)
-- Bara sacului e construită în Studio: StarterGui.Sac.Bara, cu Slot (copiat de câte
-- ori încap obiecte în sac; are Obiect = ViewportFrame și Scoate = semnul „×”).
--
-- Lecția are etapele din designul educațional (docs, „Structura unei lecții”):
--   1. Misiune: un mini-cutscene cu titlul conceptului (Date de antrenament);
--   2. Învață: o demonstrație fără punctaj. Dot pune în sac doar mere roșii, iar robotul
--      ia o minge roșie drept măr; Dot explică de ce. Apoi copilul adaugă, ghidat, un
--      măr verde și o minge, iar robotul nu mai greșește;
--   3. Test: nivelul propriu-zis, cu punctaj;
--   4. Ce ai învățat: cardul de concept, la prima trecere a nivelului (UI/Card).
-- La val, creierul robotului (k-Nearest Neighbors, fișa ALG-SCAN-KNN) se vede: în bara
-- sacului se aprind vecinii obiectului (exemplele cele mai asemănătoare), iar robotul
-- spune votul lor („Vecinii mei: 2 mere și un alt lucru. E un măr!”).
-- Misiunea și Învață apar doar înainte de primul nivel, până când copilul le termină o
-- dată. Atributul „InvataMereu” pe Workspace le joacă la prima intrare din fiecare sesiune,
-- la orice nivel (pentru demonstrații).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Comun = require(script.Parent:WaitForChild("Comun"))
local Sunete = require(script.Parent:WaitForChild("Sunete"))
local RobotClient = require(script.Parent.Parent:WaitForChild("RobotClient"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Lectie = require(UI:WaitForChild("Lectie"))
local Rezultat = require(UI:WaitForChild("Rezultat"))
local Card = require(UI:WaitForChild("Card"))
local ArboreRobot = require(UI:WaitForChild("ArboreRobot"))
local IndiciiBayes = require(UI:WaitForChild("IndiciiBayes"))
local Cutscene = require(script.Parent.Parent:WaitForChild("Cutscene"):WaitForChild("Cutscene"))
local Etape = require(script.Parent:WaitForChild("Etape"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local jucator = Players.LocalPlayer
local statie = Workspace:WaitForChild("Statii"):WaitForChild("SaculDeExemple")
local teren = statie:WaitForChild("Teren")
local test = statie:WaitForChild("Test")
local scanare = test:WaitForChild("Scanare")
local locRobot = test:WaitForChild("LocRobot")
local pozitieCamera = test:WaitForChild("Camera")
local cosDa = test:WaitForChild("CosDa")
local cosNu = test:WaitForChild("CosNu")

local guiSac = jucator:WaitForChild("PlayerGui"):WaitForChild("Sac")
local bara = guiSac:WaitForChild("Bara")
local sablonSlot = bara:WaitForChild("Slot")
guiSac.Enabled = false
sablonSlot.Visible = false

local MARIME = 2 -- de câte ori mai mari sunt obiectele decât modelele, ca să se vadă de departe
local RAZA_ATINGERE = 3.5 -- de la ce distanță (în studs) un obiect intră în sac
local DISTANTA_INTRE = 4.5 -- cât de departe stau obiectele unul de altul pe teren
local MARGINE_TEREN = 2
local PLUTIRE = 0.3 -- cât urcă și coboară obiectele de pe teren
local PAUZA_PLIN = 2.5 -- cât de des spune robotul că sacul e plin
local PAUZA_GANDIRE = 0.9 -- cât „se gândește” robotul la fiecare obiect din val
local PAUZA_DUPA = 0.9 -- cât rămâne obiectul în coș înainte de următorul
local INALTIME_CADERE = 7
local PLUTIRE_ROBOT = 2.4 -- la val, cât de sus stă robotul care plutește

local CAMERA_SLOT = Vector3.new(0.6, 0.5, -1).Unit -- din ce direcție se văd obiectele în sloturi
local CULOARE_GHID = Color3.fromRGB(255, 214, 64) -- coloana de lumină pe obiectele de luat, la Învață

-- Demonstrația din etapa Învață (aceeași mereu: e scrisă, nu calculată)
local DEMO
-- Locurile din sac în demonstrație: cel puțin cât are nevoie Dot (la „Sac mic”, de 3,
-- obiectul adus de copil nu mai încăpea și nu se vedea în bară)
local function locuriDemo(lectie)
	return math.max(lectie.Capacitate, #DEMO.Sac + #DEMO.DeAdaugat)
end
DEMO = {
	-- ce pune Dot în sac: doar mere roșii (cu DeAdaugat trebuie să încapă în sacul nivelului 1, de 4)
	Sac = { { Tip = "Mar", Culoare = "Rosu" }, { Tip = "Mar", Culoare = "Rosu" } },
	-- obiectul care îl păcălește pe robot
	Pacaleala = { Tip = "Minge", Culoare = "Rosu", Raspuns = "Da", Corect = false },
	-- ce adaugă copilul: un măr de altă culoare și ceva care nu e măr
	DeAdaugat = { { Tip = "Mar", Culoare = "Verde" }, { Tip = "Minge", Culoare = "Albastru" } },
	-- al doilea test: aceeași minge roșie și un măr galben, pe care robotul nu l-a văzut
	Verificare = {
		{ Tip = "Minge", Culoare = "Rosu", Raspuns = "Nu", Corect = true },
		{ Tip = "Mar", Culoare = "Galben", Raspuns = "Da", Corect = true },
	},
}

local MISIUNE = {
	Titlu = "DATE DE ANTRENAMENT",
	Sub = "Misiunea: învață-l pe robot ce e un măr",
	Replici = {
		{ Replica = "Ăăă... ce e un măr? Nu știu ce e un măr!", Vorbitor = "Robot" },
		{ Replica = "Normal, încă nu i-a arătat nimeni! Tot ce știe un AI vine din exemplele pe care i le dai.", Vorbitor = "Dot" },
		{ Replica = "Exemplele astea se numesc date de antrenament. Hai să vezi de ce contează ce pui în ele.", Vorbitor = "Dot" },
	},
}

local SaculDeExemple = {}

local curenta = nil -- lecția în curs; o lecție nouă sau închiderea o înlocuiesc
local folder = nil
local obiecte = {} -- [id] = { Model, Loc (CFrame), InSac, Asteapta (nu se ia până nu pleci de lângă el) }
local sac = {} -- id-urile din sac, în ordinea de la server
local faza = nil -- „Adunare” sau „Val”
local plusUnu = false -- Naive Bayes: regula +1 (la „Zero e periculos” o pornește copilul)
local conexiune = nil
local ocupat = {} -- [id] = true cât așteptăm răspunsul serverului
local ultimulPlin = 0
local tinta = nil -- Attachment-ul la care stă robotul la val

-- „un măr” / „o minge”
local function cuArticol(lectie)
	return ("%s %s"):format(if lectie.Feminin then "o" else "un", lectie.NumeTinta)
end

local function majuscula(text)
	return text:sub(1, 1):upper() .. text:sub(2)
end

local function radacinaJucator()
	local personaj = jucator.Character
	return personaj and personaj:FindFirstChild("HumanoidRootPart")
end

-- Locuri la întâmplare pe teren, nu prea aproape unul de altul
local function locuriPeTeren(numar)
	local locuri = {}
	local jumX, jumZ = teren.Size.X / 2 - MARGINE_TEREN, teren.Size.Z / 2 - MARGINE_TEREN
	local incercari = 0
	while #locuri < numar and incercari < 500 do
		incercari += 1
		local cf = teren.CFrame * CFrame.new(math.random() * 2 * jumX - jumX, teren.Size.Y / 2,
			math.random() * 2 * jumZ - jumZ) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
		local liber = true
		for _, alt in locuri do
			if (alt.Position - cf.Position).Magnitude < DISTANTA_INTRE then
				liber = false
				break
			end
		end
		if liber or incercari > 400 then
			table.insert(locuri, cf)
		end
	end
	return locuri
end

local function puneInSlot(slot, tip, culoare)
	local vizor = slot.Obiect
	vizor:ClearAllChildren()
	if not tip then
		slot.Scoate.Visible = false
		return
	end
	local model = Comun.Obiect(tip, culoare)
	model.Parent = vizor
	local centru, marime = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distanta = marime.Magnitude / 2 / math.tan(math.rad(15)) * 0.8
	camera.CFrame = CFrame.lookAt(centru.Position + CAMERA_SLOT * distanta, centru.Position)
	camera.Parent = vizor
	vizor.CurrentCamera = camera
	slot.Scoate.Visible = true
end

-- Redesenează sloturile după conținutul sacului
local function actualizeazaSacul(lectie)
	for i = 1, lectie.Capacitate do
		local slot = bara:FindFirstChild("Slot" .. i)
		local id = sac[i]
		local o = id and lectie.Teren[id]
		puneInSlot(slot, o and o.Tip, o and o.Culoare)
		slot:SetAttribute("Id", id)
	end
end

local function textProgres(lectie, secunde)
	return ("%d s rămase  ·  Sac: %d/%d"):format(math.max(math.ceil(secunde), 0), #sac, lectie.Capacitate)
end

-- Obiectul zboară spre robot și se micșorează, ca și cum robotul l-ar „înghiți”
local function inghite(model)
	Sunete.Ia()
	local robot = RobotClient.Asteapta()
	local start = model:GetPivot()
	local t0 = os.clock()
	local durata = 0.4
	while model.Parent do
		local a = math.min((os.clock() - t0) / durata, 1)
		local gura = robot.PrimaryPart.Position + Vector3.new(0, (robot:GetAttribute("Sus") or 2) * 0.5, 0)
		model:PivotTo(start:Lerp(CFrame.new(gura), a * a))
		model:ScaleTo(math.max(MARIME * (1 - a), 0.05))
		if a >= 1 then
			break
		end
		task.wait()
	end
	model.Parent = nil
end

local function pune(lectie, id)
	local o = obiecte[id]
	if ocupat[id] or o.InSac then
		return
	end
	if #sac >= lectie.Capacitate then
		if os.clock() - ultimulPlin > PAUZA_PLIN then
			ultimulPlin = os.clock()
			RobotClient.Spune("Sacul e plin! Scoate ceva din el dacă vrei altceva.")
		end
		return
	end
	ocupat[id] = true
	task.spawn(function()
		local raspuns = Comun.Actiune("Pune", id)
		ocupat[id] = nil
		if curenta ~= lectie or not raspuns then
			return
		end
		sac = raspuns.Sac
		o.InSac = true
		actualizeazaSacul(lectie)
		RobotClient.Spune(nil)
		inghite(o.Model)
	end)
end

local function scoate(lectie, id)
	local o = id and obiecte[id]
	if not o or ocupat[id] or faza ~= "Adunare" then
		return
	end
	ocupat[id] = true
	local raspuns = Comun.Actiune("Scoate", id)
	ocupat[id] = nil
	if curenta ~= lectie or not raspuns then
		return
	end
	sac = raspuns.Sac
	-- Obiectul se întoarce la locul lui; nu intră iar în sac până nu pleci de lângă el
	o.InSac = false
	o.Asteapta = true
	o.Model:ScaleTo(MARIME)
	o.Model:PivotTo(o.Loc)
	o.Model.Parent = folder
	actualizeazaSacul(lectie)
end

-- Obiectul cade din cer pe un loc (la val)
local function cade(model, spre)
	local start = spre + Vector3.new(0, INALTIME_CADERE, 0)
	local t0 = os.clock()
	local durata = 0.45
	while model.Parent do
		local a = math.min((os.clock() - t0) / durata, 1)
		model:PivotTo(start:Lerp(spre, a * a))
		if a >= 1 then
			break
		end
		task.wait()
	end
end

-- Obiectul alunecă de pe bandă spre un loc (coș sau în spatele benzii)
local function aluneca(model, spre, durata)
	local start = model:GetPivot()
	local t0 = os.clock()
	while model.Parent do
		local a = math.min((os.clock() - t0) / durata, 1)
		local arc = math.sin(a * math.pi) * 1.5
		model:PivotTo(start:Lerp(spre, a) + Vector3.new(0, arc, 0))
		if a >= 1 then
			break
		end
		task.wait()
	end
end

-- Votul vecinilor (k-Nearest Neighbors, fișa ALG-SCAN-KNN), spus de robot: „Vecinii mei:
-- 2 mere și un alt lucru. E un măr!”. Vecinii sunt exemplele din sac cele mai asemănătoare.
local function textVot(lectie, r)
	local da, nu = r.VoturiDa or 0, r.VoturiNu or 0
	if da + nu == 0 then
		return nil
	end
	local parti = {}
	if da > 0 then
		table.insert(parti, if da == 1 then cuArticol(lectie) else ("%d %s"):format(da, lectie.PluralTinta))
	end
	if nu > 0 then
		table.insert(parti, if nu == 1 then "un alt lucru" else ("%d alte lucruri"):format(nu))
	end
	return ("Vecinii mei: %s."):format(table.concat(parti, " și "))
end

local function textRaspuns(lectie, raspuns)
	if raspuns == "Da" then
		return ("E %s!"):format(cuArticol(lectie))
	elseif raspuns == "Nu" then
		return ("Nu e %s."):format(cuArticol(lectie))
	end
	return "Hmm, nu știu..."
end

-- Naive Bayes (fișa ALG-SCAN-NB): denumirea obiectului pentru panou și ce spune robotul
-- când un indiciu n-a apărut niciodată în sac („Verde? N-am văzut niciodată verde!”)
local NUME_BAYES = { Mar = { "un măr", false }, Minge = { "o minge", true }, Para = { "o pară", true }, Banana = { "o banană", true } }
local CULORI_BAYES = { Rosu = { "roșu", "roșie" }, Verde = { "verde", "verde" }, Galben = { "galben", "galbenă" }, Albastru = { "albastru", "albastră" } }
local INDICIU_NOU = {
	Rosu = "Roșu", Verde = "Verde", Galben = "Galben", Albastru = "Albastru",
	rotund = "Rotund", para = "În formă de pară", lung = "Lung",
}

local function denumireBayes(tip, culoare)
	local t = NUME_BAYES[tip] or { tip, false }
	local c = CULORI_BAYES[culoare] or { culoare, culoare }
	return ("%s %s"):format(t[1], if t[2] then c[2] else c[1])
end

local function replicaBayes(lectie, r)
	if r.Raspuns == "NuStiu" and r.Zero then
		local z = r.Zero
		local nou = if z.Trasatura == "Codita" then (if z.Valoare then "Cu codiță" else "Fără codiță") else INDICIU_NOU[z.Valoare] or "Asta"
		return ("%s? N-am văzut niciodată așa ceva la %s! Pentru mine e zero, așa că nu știu."):format(nou, lectie.PluralTinta)
	elseif r.Procent then
		return ("%d%% %s. %s"):format(r.Procent, lectie.NumeTinta, textRaspuns(lectie, r.Raspuns))
	end
	return textRaspuns(lectie, r.Raspuns)
end

-- Robotul stă în spatele benzii: pe sol (cu roată sau picioare) sau plutind
local function trimiteLaBanda()
	if tinta then
		tinta:Destroy() -- cel de data trecută (altfel se adunau sub LocRobot)
	end
	local sol = RobotClient.Asteapta():GetAttribute("Sol")
	tinta = Comun.TrimiteRobotul(locRobot, CFrame.new(0, sol or PLUTIRE_ROBOT, 0))
end

-- Un obiect din val: cade pe bandă, robotul „se gândește”, spune ce crede și îl pune
-- în coșul ales; apoi se vede dacă a nimerit. r = { Tip, Culoare, Raspuns, Corect }.
-- Întoarce false dacă lecția s-a închis între timp.
local aplicaCodita -- definită mai jos, la „Păcălește-l!”
local function scaneaza(lectie, r)
	local model = Comun.Obiect(r.Tip, r.Culoare)
	aplicaCodita(model, r.Tip, r.Codita) -- doar la „Păcălește-l!”: codiță lipită sau acoperită
	model:ScaleTo(MARIME)
	model.Parent = folder
	cade(model, scanare.CFrame)
	-- dacă lecția s-a închis cât cădea obiectul, robotul nu mai vorbește (altfel balonul
	-- „Hmm...” rămânea deasupra lui și după lecție)
	if curenta ~= lectie then
		return false
	end
	RobotClient.Spune(if r.Bayes then "Hmm... înmulțesc indiciile."
		elseif r.Drum then "Hmm... îmi pun întrebările." else "Hmm... caut în sac ce seamănă cel mai mult.")
	-- vecinii (exemplele cele mai asemănătoare) se aprind în bara sacului: contur galben,
	-- până la obiectul următor
	for _, slot in bara:GetChildren() do
		local vechi = slot:FindFirstChild("Vecin")
		if vechi then
			vechi:Destroy()
		end
	end
	for _, loc in r.Vecini or {} do
		local slot = bara:FindFirstChild("Slot" .. loc)
		if slot then
			local contur = Instance.new("UIStroke")
			contur.Name = "Vecin"
			contur.Color = Color3.fromRGB(255, 211, 77)
			contur.Thickness = 4
			contur.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			contur.Parent = slot
		end
	end
	task.wait(PAUZA_GANDIRE)
	if curenta ~= lectie then
		return false
	end
	if r.Bayes then
		-- Naive Bayes: barele indiciilor în panou, apoi procentul
		IndiciiBayes.Arata(r, denumireBayes(r.Tip, r.Culoare), lectie.NumeTinta, plusUnu)
		RobotClient.Spune(replicaBayes(lectie, r))
	elseif r.Drum then
		-- arborele de decizie: drumul prin întrebări se aprinde în panou, iar robotul îl spune
		ArboreRobot.Drum(r.Drum)
		local pasi = {}
		for _, pas in r.Drum do
			table.insert(pasi, ("%s %s."):format(pas.Text, if pas.Raspuns then "Da" else "Nu"))
		end
		table.insert(pasi, "Deci: " .. (textRaspuns(lectie, r.Raspuns):gsub("^%a", string.lower)))
		RobotClient.Spune(table.concat(pasi, " "))
	else
		local vot = textVot(lectie, r)
		RobotClient.Spune(if vot then vot .. " " .. textRaspuns(lectie, r.Raspuns) else textRaspuns(lectie, r.Raspuns))
	end
	-- Un loc puțin diferit în coș pentru fiecare obiect, ca să nu stea unul în altul
	local imprastiere = CFrame.new((math.random() - 0.5) * 2, 0, (math.random() - 0.5) * 2)
	local spre = if r.Raspuns == "Da" then cosDa.Interior.CFrame * imprastiere
		elseif r.Raspuns == "Nu" then cosNu.Interior.CFrame * imprastiere
		else scanare.CFrame * CFrame.new(0, -1, -4) -- „nu știu”: cade în spatele benzii
	aluneca(model, spre, 0.6)
	Comun.Evidentiaza(model, r.Corect)
	return curenta == lectie
end

-- Sloturile sacului din bara de jos, câte încap în sac
-- cate (opțional): câte locuri; implicit cât încape în sacul nivelului
local function facSloturi(lectie, cate)
	for i = 1, cate or lectie.Capacitate do
		local slot = sablonSlot:Clone()
		slot.Name = "Slot" .. i
		slot.LayoutOrder = i
		slot.Visible = true
		slot.Activated:Connect(function()
			scoate(lectie, slot:GetAttribute("Id"))
		end)
		slot.Parent = bara
	end
end

local function stergeSloturi()
	for _, slot in bara:GetChildren() do
		if slot:IsA("GuiButton") and slot ~= sablonSlot then
			slot:Destroy()
		end
	end
end

-- La Învață, sacul e doar de privit: obiectele din listă, fără butonul de scos
local function arataSaculDemo(lectie, lista, cate)
	for i = 1, cate or lectie.Capacitate do
		local slot = bara:FindFirstChild("Slot" .. i)
		local o = lista[i]
		puneInSlot(slot, o and o.Tip, o and o.Culoare)
		slot.Scoate.Visible = false
	end
end

local function iesire(definitiv)
	if definitiv then
		SaculDeExemple.Opreste()
	else
		SaculDeExemple.Curata()
	end
end

local function valul(lectie)
	if faza ~= "Adunare" or curenta ~= lectie then
		return
	end
	faza = "Val"
	Lectie.ArataTest(false)
	-- sacul rămâne pe ecran (doar de privit), ca vecinii să se aprindă în el
	for _, slot in bara:GetChildren() do
		if slot:IsA("GuiButton") and slot ~= sablonSlot then
			slot.Scoate.Visible = false
		end
	end
	for _, o in obiecte do
		o.Model.Parent = nil
	end

	trimiteLaBanda()
	Comun.FixeazaCamera(pozitieCamera)
	-- Obiectele valului sunt altele decât cele din sac, intenționat: așa vedem dacă robotul
	-- a prins regula, nu doar a ținut minte exemplele. Copiii credeau că e o greșeală.
	RobotClient.Spune("Obiecte NOI! Nu le-am văzut niciodată...")
	Lectie.Text(("Obiecte noi! Le recunoaște? Dreapta = %s, stânga = restul."):format(lectie.PluralTinta))
	Lectie.Progres("")

	local raspuns = Comun.Actiune("Testeaza")
	if curenta ~= lectie then
		return
	end
	if not raspuns then
		Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
		return
	end
	task.wait(1)
	if lectie.Creier == "NaiveBayes" then
		plusUnu = lectie.Laplace == true
		IndiciiBayes.Arata(nil, nil, lectie.NumeTinta, plusUnu)
		RobotClient.Spune("Eu dau procente: pentru fiecare obiect înmulțesc indiciile din sac!")
		task.wait(2.5)
		if curenta ~= lectie then
			return
		end
	end
	if lectie.Creier == "Arbore" then
		-- arborele de decizie (fișa ALG-SCAN-TREE): întâi arătăm întrebările crescute din sac
		ArboreRobot.Arata(raspuns.Arbore, lectie.NumeTinta)
		RobotClient.Spune("Din sacul tău mi-am făcut întrebările astea. Hai să le încerc!")
		task.wait(3)
		if curenta ~= lectie then
			return
		end
	end

	local corecte = 0
	for i, r in raspuns.Rezultate do
		if curenta ~= lectie then
			return
		end
		if not scaneaza(lectie, r) then
			return
		end
		if r.Corect then
			corecte += 1
		end
		Lectie.Progres(("Corecte: %d/%d"):format(corecte, i))
		task.wait(PAUZA_DUPA)
	end

	task.wait(0.5)
	if curenta ~= lectie then
		return
	end
	RobotClient.Spune(nil)
	guiSac.Enabled = false
	IndiciiBayes.Ascunde()
	Comun.ArataRezultat(lectie, raspuns.Final, iesire)
end

-- ---------------- „Păcălește-l!”: exemple adversariale (fișa ALG-SCAN-ADV) ----------------
-- Robotul vine antrenat (lectie.SacFix, arătat în bara sacului). Copilul schimbă câte un
-- singur lucru la fiecare obiect din val: VOPSEA (altă culoare) sau CODIȚĂ (lipită pe ce
-- n-are, acoperită cu un abțibild pe ce are). Obiectul rămâne același lucru pentru un om.
-- Panoul e construit în Studio: StarterGui.Pacaleste.Panou, cu SablonRand (Bulina, Nume,
-- Stare, Vopsea, Codita, Contur) copiat pentru fiecare obiect din val.
local guiPacaleste = jucator:WaitForChild("PlayerGui"):WaitForChild("Pacaleste")
local panouPacaleste = guiPacaleste:WaitForChild("Panou")
local CU_CODITA = { Mar = true, Para = true, Banana = true, Minge = false }
local NUME_TIP = { Mar = { "Măr", false }, Minge = { "Minge", true }, Para = { "Pară", true }, Banana = { "Banană", true } }
local NUME_CULOARE = { Rosu = { "roșu", "roșie" }, Verde = { "verde", "verde" }, Galben = { "galben", "galbenă" }, Albastru = { "albastru", "albastră" } }

local function denumire(tip, culoare)
	local t = NUME_TIP[tip] or { tip, false }
	local c = NUME_CULOARE[culoare] or { culoare, culoare }
	return ("%s %s"):format(t[1], if t[2] then c[2] else c[1])
end

-- Codița lipită (copiată de pe măr, în același loc față de corp) sau acoperită cu un
-- abțibild alb. Se face înainte de ScaleTo, ca să se micșoreze odată cu obiectul.
function aplicaCodita(model, tip, codita)
	if codita == nil or codita == CU_CODITA[tip] then
		return
	end
	local corp = model:FindFirstChild("Culoare")
	if not corp then
		return
	end
	if codita then
		local mar = ReplicatedStorage.Modele.Obiecte.Mar
		local fata = mar.Culoare.CFrame:ToObjectSpace(mar.Codita.CFrame)
		local c = mar.Codita:Clone()
		c.Name = "CoditaLipita"
		c.CFrame = corp.CFrame * fata
		c.Parent = model
	else
		local c = model:FindFirstChild("Codita")
		if c then
			local abtibild = Instance.new("Part")
			abtibild.Name = "Abtibild"
			abtibild.Size = Vector3.new(0.45, 0.06, 0.45)
			abtibild.CFrame = c.CFrame
			abtibild.Color = Color3.new(1, 1, 1)
			abtibild.Material = Enum.Material.SmoothPlastic
			abtibild.Anchored, abtibild.CanCollide = c.Anchored, false
			abtibild.Parent = model
			c.Transparency = 1
		end
	end
end

local schimbari = {} -- [i] = { Culoare = ... } sau { Codita = true/false } pentru obiectul i din val

local function redeseneazaPacaleste(lectie)
	for i, obiect in lectie.Val do
		local rand = panouPacaleste:FindFirstChild("Rand" .. i)
		local s = schimbari[i]
		local culoare = (s and s.Culoare) or obiect.Culoare
		rand.Bulina.BackgroundColor3 = Config.Culori[culoare] or Color3.new(1, 1, 1)
		local fem = (NUME_TIP[obiect.Tip] or { "", false })[2]
		rand.Stare.Text = if s and s.Culoare then ("vopsit%s %s"):format(if fem then "ă" else "", (NUME_CULOARE[s.Culoare] or { s.Culoare, s.Culoare })[if fem then 2 else 1])
			elseif s and s.Codita ~= nil then (if s.Codita then "cu codiță lipită" else "cu codița acoperită")
			else (if fem then "neschimbată" else "neschimbat")
		rand.Contur.Color = if s then Color3.fromRGB(255, 211, 77) else Color3.fromHex("2a3d5c")
	end
end

local function construiestePanouPacaleste(lectie)
	for _, c in panouPacaleste:GetChildren() do
		if c.Name:match("^Rand%d") then
			c:Destroy()
		end
	end
	table.clear(schimbari)
	local sablon = panouPacaleste:WaitForChild("SablonRand")
	for i, obiect in lectie.Val do
		local rand = sablon:Clone()
		rand.Name = "Rand" .. i
		rand.LayoutOrder = 5 + i
		rand.Visible = true
		rand.Nume.Text = denumire(obiect.Tip, obiect.Culoare)
		rand.Parent = panouPacaleste
		-- VOPSEA: următoarea culoare din listă; înapoi la culoarea lui = nicio schimbare
		rand.Vopsea.Activated:Connect(function()
			local acum = (schimbari[i] and schimbari[i].Culoare) or obiect.Culoare
			local poz = table.find(lectie.Culori, acum) or 0
			local urmatoarea = lectie.Culori[poz % #lectie.Culori + 1]
			schimbari[i] = if urmatoarea == obiect.Culoare then nil else { Culoare = urmatoarea }
			Sunete.Ia()
			redeseneazaPacaleste(lectie)
		end)
		-- CODIȚĂ: lipește una (dacă n-are) sau o acoperă (dacă are); încă o atingere o anulează
		rand.Codita.Activated:Connect(function()
			schimbari[i] = if schimbari[i] and schimbari[i].Codita ~= nil then nil else { Codita = not CU_CODITA[obiect.Tip] }
			Sunete.Ia()
			redeseneazaPacaleste(lectie)
		end)
	end
	redeseneazaPacaleste(lectie)
	guiPacaleste.Enabled = true
end

-- Valul cu schimbările copilului: aceleași animații ca la test, dar aici „corect” înseamnă
-- că robotul a fost păcălit (reușita copilului)
local function pacaleste(lectie)
	if faza ~= "Pacaleste" or curenta ~= lectie then
		return
	end
	faza = "Val"
	Lectie.ArataTest(false)
	guiPacaleste.Enabled = false
	local trimise = {}
	for i in lectie.Val do
		trimise[i] = schimbari[i] or false
	end
	trimiteLaBanda()
	Comun.FixeazaCamera(pozitieCamera)
	RobotClient.Spune("Arată-mi obiectele! Eu văd culoarea, forma și codița.")
	local raspuns = Comun.Actiune("Pacaleste", trimise)
	if curenta ~= lectie then
		return
	end
	if not raspuns then
		Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
		return
	end
	task.wait(1)
	local pacaliri = 0
	for i, r in raspuns.Rezultate do
		if not scaneaza(lectie, r) or curenta ~= lectie then
			return
		end
		if r.Corect then
			pacaliri += 1
		end
		Lectie.Progres(("Păcăleli: %d · obiecte: %d/%d"):format(pacaliri, i, #raspuns.Rezultate))
		task.wait(PAUZA_DUPA)
	end
	task.wait(0.5)
	if curenta ~= lectie then
		return
	end
	RobotClient.Spune(nil)
	guiSac.Enabled = false
	Comun.ArataRezultat(lectie, raspuns.Final, iesire)
end

local function incepePacaleste(lectie)
	faza = "Pacaleste"
	-- copilul nu merge aici, doar alege schimbările din panou: camera stă fixă pe scenă (ca la
	-- val), iar pe telefon dispare joystick-ul, care altfel stătea sub panoul din stânga
	Comun.FixeazaCamera(pozitieCamera)
	facSloturi(lectie)
	arataSaculDemo(lectie, lectie.SacFix)
	guiSac.Enabled = true
	construiestePanouPacaleste(lectie)
	Lectie.Arata(("Nivelul %d/%d: %s %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = SaculDeExemple.Opreste, Test = function()
			pacaleste(lectie)
		end })
	Lectie.Etapa("Test")
	Lectie.Progres(("Sacul robotului e jos. Fă-l să greșească de %d ori!"):format(lectie.Pacaliri or 2))
	Lectie.ArataTest(true)
	RobotClient.Spune("Am învățat din sacul de jos. Crezi că mă poți păcăli?")
end

-- ---------------- „Zero e periculos”: regula +1 (fișa ALG-SCAN-NB) ----------------
-- Sacul e dat (lectie.SacFix, în bara de jos), iar +1 pornește oprit. Copilul testează de
-- câte ori vrea; fără +1, culorile nevăzute dau „nu știu”. Comutatorul „+1” stă în panoul
-- Naive Bayes. Nivelul se termină când robotul recunoaște tot valul.
local function testeazaZero(lectie)
	if faza ~= "Zero" or curenta ~= lectie then
		return
	end
	faza = "Val"
	Lectie.ArataTest(false)
	IndiciiBayes.Comutator(true, plusUnu, nil) -- cât trece valul, comutatorul nu se apasă
	for _, copil in folder:GetChildren() do
		copil:Destroy()
	end
	trimiteLaBanda()
	Comun.FixeazaCamera(pozitieCamera)
	RobotClient.Spune(if plusUnu then "Cu +1 pornit! Hai să vedem." else "Am învățat din sacul de jos. Hai să vedem!")
	local raspuns = Comun.Actiune("Zero", plusUnu)
	if curenta ~= lectie then
		return
	end
	if not raspuns then
		Lectie.Progres("Ceva n-a mers. Închide și mai încearcă o dată.")
		return
	end
	task.wait(1)
	local corecte = 0
	for i, r in raspuns.Rezultate do
		if not scaneaza(lectie, r) or curenta ~= lectie then
			return
		end
		if r.Corect then
			corecte += 1
		end
		Lectie.Progres(("Corecte: %d/%d"):format(corecte, i))
		task.wait(PAUZA_DUPA)
	end
	task.wait(0.5)
	if curenta ~= lectie then
		return
	end
	RobotClient.Spune(nil)
	if raspuns.Final then
		guiSac.Enabled = false
		IndiciiBayes.Ascunde()
		Comun.ArataRezultat(lectie, raspuns.Final, iesire)
		return
	end
	Etape.Dialog({
		{ Replica = raspuns.Explicatie, Vorbitor = "Dot" },
		{ Replica = if plusUnu then "Mai încearcă o dată!"
			else "Vezi butonul „+1” din panou? Adaugă +1 la fiecare numărătoare, ca nimic să nu mai fie zero. Pornește-l și testează din nou!",
			Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return
	end
	faza = "Zero"
	Comun.ElibereazaCamera()
	Lectie.ArataTest(true)
	IndiciiBayes.Comutator(true, plusUnu, function(pornit)
		plusUnu = pornit
		IndiciiBayes.Arata(nil, nil, lectie.NumeTinta, plusUnu)
	end)
	Lectie.Progres(("Corecte: %d/%d. Schimbă ce crezi și testează din nou!"):format(raspuns.Corecte, raspuns.Total))
end

local function incepeZero(lectie)
	faza = "Zero"
	plusUnu = lectie.Laplace == true
	facSloturi(lectie)
	arataSaculDemo(lectie, lectie.SacFix)
	guiSac.Enabled = true
	Lectie.Arata(("Nivelul %d/%d: %s. %s"):format(lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = SaculDeExemple.Opreste, Test = function()
			testeazaZero(lectie)
		end })
	Lectie.Etapa("Test")
	Lectie.ArataTest(true)
	Lectie.Progres("Sacul robotului e jos. Testează-l!")
	IndiciiBayes.Arata(nil, nil, lectie.NumeTinta, plusUnu)
	IndiciiBayes.Comutator(true, plusUnu, function(pornit)
		plusUnu = pornit
		IndiciiBayes.Arata(nil, nil, lectie.NumeTinta, plusUnu)
	end)
	RobotClient.Spune("Am învățat din sacul de jos. Testează-mă!")
end

function SaculDeExemple.Curata()
	curenta = nil
	Etape.Intrerupe() -- un tutorial pornit se oprește odată cu lecția (dialogul lui Dot, SARI TUTORIALUL)
	faza = nil
	if conexiune then
		conexiune:Disconnect()
		conexiune = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	for _, o in obiecte do
		o.Model:Destroy()
	end
	table.clear(obiecte)
	table.clear(ocupat)
	sac = {}
	if tinta then
		tinta:Destroy()
		tinta = nil
	end
	stergeSloturi()
	guiSac.Enabled = false
	guiPacaleste.Enabled = false
	ArboreRobot.Ascunde()
	IndiciiBayes.Ascunde()
	RobotClient.Spune(nil)
	RobotClient.Cheama()
	Lectie.Ascunde()
	Rezultat.Ascunde()
	Card.Ascunde()
	Comun.ElibereazaCamera()
end

function SaculDeExemple.Opreste()
	SaculDeExemple.Curata()
	Remotes.OpresteLectia:FireServer()
end

-- O coloană de lumină pe un obiect de luat (la Învață), ca să se vadă de departe
local function coloanaGhid(model)
	local coloana = Instance.new("Part")
	coloana.Name = "Ghid"
	coloana.Shape = Enum.PartType.Cylinder
	coloana.Size = Vector3.new(14, 3, 3)
	coloana.CFrame = CFrame.new(model:GetPivot().Position + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(90))
	coloana.Material = Enum.Material.Neon
	coloana.Color = CULOARE_GHID
	coloana.Transparency = 0.7
	coloana.Anchored = true
	coloana.CanCollide = false
	coloana.CanQuery = false
	coloana.CanTouch = false
	coloana.CastShadow = false
	coloana.Parent = model
	local evidentiere = Instance.new("Highlight")
	evidentiere.FillColor = CULOARE_GHID
	evidentiere.OutlineColor = CULOARE_GHID
	evidentiere.FillTransparency = 0.5
	evidentiere.Parent = model
end

-- Partea ghidată din Învață: pe teren apar doar obiectele de adăugat, cu lumină pe ele;
-- copilul calcă pe ele, iar ele intră în sacul demonstrației. Întoarce când le-a luat pe toate.
local function adunaGhidat(lectie, sacDemo)
	local locuri = locuriPeTeren(#DEMO.DeAdaugat)
	local ramase = {}
	for i, o in DEMO.DeAdaugat do
		local model = Comun.Obiect(o.Tip, o.Culoare)
		model:ScaleTo(MARIME)
		model:PivotTo(locuri[i])
		coloanaGhid(model)
		model.Parent = folder
		ramase[i] = { Obiect = o, Model = model, Loc = locuri[i] }
	end
	local total = #DEMO.DeAdaugat
	Lectie.Progres(("În sac: 0/%d"):format(total))
	local gata = Instance.new("BindableEvent")
	local legatura
	legatura = RunService.Heartbeat:Connect(function()
		if curenta ~= lectie then
			legatura:Disconnect()
			gata:Fire()
			return
		end
		local radacina = radacinaJucator()
		local t = os.clock()
		for i, r in ramase do
			r.Model:PivotTo(r.Loc * CFrame.new(0, (math.sin(t * 2 + i) + 1) * PLUTIRE, 0) * CFrame.Angles(0, t * 0.8, 0))
			local d = radacina and radacina.Position - r.Loc.Position
			if d and Vector3.new(d.X, 0, d.Z).Magnitude < RAZA_ATINGERE then
				ramase[i] = nil
				table.insert(sacDemo, r.Obiect)
				arataSaculDemo(lectie, sacDemo, locuriDemo(lectie))
				local ghid = r.Model:FindFirstChild("Ghid")
				if ghid then
					ghid:Destroy()
				end
				task.spawn(inghite, r.Model)
				Lectie.Progres(("În sac: %d/%d"):format(#sacDemo - #DEMO.Sac, total))
			end
		end
		if next(ramase) == nil then
			legatura:Disconnect()
			gata:Fire()
		end
	end)
	gata.Event:Wait()
	gata:Destroy()
end

-- Etapele Misiune și Învață, înainte de primul nivel. Întoarce false dacă lecția s-a
-- închis între timp.
local function etichetaCosuri(lectie)
	cosDa.Eticheta.Text.Text = majuscula(lectie.PluralTinta)
	cosNu.Eticheta.Text.Text = ("Nu sunt %s"):format(lectie.PluralTinta)
end

-- Demonstrația e mereu despre mere, oricare ar fi ținta nivelului (cu InvataMereu apare
-- și la nivelurile cu mingi, pere sau banane). Cât durează, lecția „poartă” ținta mărului,
-- ca să se potrivească coșurile și replicile robotului; apoi revine la ținta nivelului.
local TINTA_DEMO = { Tinta = "Mar", NumeTinta = "măr", PluralTinta = "mere", Feminin = false }
local function cuTintaDemo(lectie, activ)
	if activ then
		lectie._TintaNivel = lectie._TintaNivel or { Tinta = lectie.Tinta, NumeTinta = lectie.NumeTinta,
			PluralTinta = lectie.PluralTinta, Feminin = lectie.Feminin }
		for k, v in TINTA_DEMO do lectie[k] = v end
	elseif lectie._TintaNivel then
		for k, v in lectie._TintaNivel do lectie[k] = v end
		lectie._TintaNivel = nil
	end
	etichetaCosuri(lectie)
end

local function misiuneSiInvata(lectie)
	cuTintaDemo(lectie, true)
	faza = "Invata"
	trimiteLaBanda()

	-- 1. Misiunea: titlul conceptului și problema robotului
	local pasi = {
		{ Fade = "negru", Durata = 0.4 },
		{ Camera = pozitieCamera.CFrame, Durata = 0 },
		{ Fade = "imagine", Durata = 0.6 },
		{ Titlu = MISIUNE.Titlu, Sub = MISIUNE.Sub, Durata = 2.5 },
	}
	for _, r in MISIUNE.Replici do
		table.insert(pasi, r)
	end
	Cutscene.Joaca(pasi)
	if curenta ~= lectie then
		return false
	end

	-- 2. Învață, partea întâi: Dot arată ce se întâmplă cu un sac doar cu mere roșii
	-- Explicațiile vin în dialogul lui Dot (jos, cu „atinge ca să continui”), ca să fie
	-- citite; sus rămâne doar ce ai de făcut acum, în câteva cuvinte.
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Arata("Privește robotul!", { Inchide = SaculDeExemple.Opreste })
	Lectie.Etapa("Invata")
	local sacDemo = table.clone(DEMO.Sac)
	facSloturi(lectie, locuriDemo(lectie))
	arataSaculDemo(lectie, sacDemo, locuriDemo(lectie))
	guiSac.Enabled = true
	Cutscene.Dialog({
		{ Replica = "Uite sacul: are doar mere ROȘII. Din ele învață robotul ce e un măr.", Vorbitor = "Dot" },
		{ Replica = "Acum vine o minge roșie. Crezi că robotul se păcălește?", Vorbitor = "Dot" },
	})
	if curenta ~= lectie or not scaneaza(lectie, DEMO.Pacaleala) then
		return false
	end
	task.wait(PAUZA_DUPA)
	Cutscene.Dialog({
		{ Replica = "E roșie și rotundă, ca merele din sac. Deci e un măr!", Vorbitor = "Robot" },
		{ Replica = "N-a greșit din prostie. A văzut doar lucruri roșii și rotunde.", Vorbitor = "Dot" },
		{ Replica = "Așa că pentru el, „măr” înseamnă „roșu și rotund”. Un AI știe doar ce e în datele lui!", Vorbitor = "Dot" },
		{ Replica = "Hai să-i dăm date mai bune: un măr VERDE și o minge, care NU e măr. Mergi la lumină!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end

	-- Învață, partea a doua: copilul adaugă exemplele care lipseau
	folder:ClearAllChildren()
	RobotClient.Spune(nil)
	RobotClient.Cheama()
	Comun.ElibereazaCamera()
	Lectie.Text("Calcă pe ele ca să le bagi în sac!")
	adunaGhidat(lectie, sacDemo)
	if curenta ~= lectie then
		return false
	end

	-- Același test, cu sacul cel nou: acum robotul nimerește
	trimiteLaBanda()
	Comun.FixeazaCamera(pozitieCamera)
	Lectie.Text("Ce zice robotul acum?")
	Lectie.Progres("")
	Cutscene.Dialog({
		{ Replica = "Gata, sacul are exemple noi. Hai să facem același test!", Vorbitor = "Dot" },
		{ Replica = "Atenție: îi arătăm obiecte care NU sunt în sac, ca mingea roșie sau un măr galben. Așa vedem dacă a înțeles regula, nu doar a ținut minte.", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end
	for _, r in DEMO.Verificare do
		if not scaneaza(lectie, r) then
			return false
		end
		task.wait(PAUZA_DUPA)
	end
	Cutscene.Dialog({
		{ Replica = "A prins! Mingea l-a învățat că nu tot ce e roșu și rotund e măr.", Vorbitor = "Dot" },
		{ Replica = "Iar mărul verde l-a ajutat să recunoască și un măr galben, pe care nu-l văzuse!", Vorbitor = "Dot" },
		{ Replica = "Date bune = exemple variate + exemple cu ce NU e ținta.", Vorbitor = "Dot" },
		{ Replica = "Acum e rândul tău, fără ajutor!", Vorbitor = "Dot" },
	})
	if curenta ~= lectie then
		return false
	end

	-- Gata: serverul ține minte, iar scena se curăță pentru test
	cuTintaDemo(lectie, false)
	Comun.Actiune("Invatat")
	folder:ClearAllChildren()
	stergeSloturi()
	guiSac.Enabled = false
	guiPacaleste.Enabled = false
	RobotClient.Spune(nil)
	RobotClient.Cheama()
	Comun.ElibereazaCamera()
	return true
end

-- Ținta nivelului, ca să n-o scape copilul din vedere. La atelier, copiii n-au observat
-- că la nivelul 2 ținta se schimbă din măr în minge și au crezut că robotul e stricat.
local ultimaTinta = nil -- ținta ultimului nivel jucat în sesiunea asta

-- Când ținta e alta decât la nivelul de dinainte, Dot o spune înainte să pornească timpul
local function anuntaTinta(lectie)
	local schimbata = (ultimaTinta or "Mar") ~= lectie.Tinta
	ultimaTinta = lectie.Tinta
	if not schimbata then
		return
	end
	local articol = if lectie.Feminin then "o" else "un"
	local replici = {
		{ Replica = ("Atenție, s-a schimbat ținta! Acum robotul învață ce e %s %s."):format(articol, lectie.NumeTinta), Vorbitor = "Dot" },
	}
	-- la nivelurile cu sacul gata făcut (Păcălește-l, Zero) copilul nu pune nimic în sac
	if not lectie.SacFix then
		table.insert(replici, { Replica = ("Pune în sac %s, dar și lucruri care NU sunt %s. Ținta plutește deasupra coșului ei!"):format(lectie.PluralTinta, lectie.PluralTinta), Vorbitor = "Dot" })
	end
	-- prin Etape, ca dialogul să se oprească dacă lecția se închide între timp
	Etape.Dialog(replici)
end

-- Un model mare al țintei, care se rotește deasupra coșului ei cât durează nivelul
local insigna = nil -- { Model, Loc }
local function puneInsigna(lectie)
	local culoare
	for _, o in lectie.Teren do
		if o.Tip == lectie.Tinta then
			culoare = o.Culoare
			break
		end
	end
	local model = Comun.Obiect(lectie.Tinta, culoare)
	model:ScaleTo(MARIME * 1.4)
	-- nu prea sus: panoul lecției acoperă partea de sus a ecranului
	local loc = cosDa.Interior.Position + Vector3.new(0, 4.5, 0)
	model:PivotTo(CFrame.new(loc))
	local contur = Instance.new("Highlight")
	contur.FillTransparency = 1
	contur.OutlineColor = CULOARE_GHID
	contur.Parent = model
	local eticheta = Instance.new("BillboardGui")
	eticheta.Size = UDim2.fromScale(7, 1.4)
	eticheta.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	eticheta.AlwaysOnTop = true
	eticheta.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
	text.Text = "ȚINTA: " .. lectie.PluralTinta:upper()
	text.TextColor3 = CULOARE_GHID
	text.TextStrokeTransparency = 0.3
	text.TextScaled = true
	text.Parent = eticheta
	eticheta.Adornee = model:FindFirstChildWhichIsA("BasePart", true)
	eticheta.Parent = model
	model.Parent = folder
	insigna = { Model = model, Loc = loc }
end

-- 3. Testul: nivelul propriu-zis, cu punctaj
local function incepeTestul(lectie)
	faza = "Adunare"
	sac = {}
	puneInsigna(lectie)

	-- Obiectele de pe teren, fiecare cu un contur alb ca să se vadă ușor
	local locuri = locuriPeTeren(#lectie.Teren)
	for i, o in lectie.Teren do
		local model = Comun.Obiect(o.Tip, o.Culoare)
		model:ScaleTo(MARIME)
		model:PivotTo(locuri[i])
		local contur = Instance.new("Highlight")
		contur.FillTransparency = 1
		contur.OutlineColor = Color3.fromRGB(255, 255, 255)
		contur.Parent = model
		model.Parent = folder
		obiecte[o.Id] = { Model = model, Loc = locuri[i], InSac = false }
	end

	facSloturi(lectie)
	actualizeazaSacul(lectie)
	guiSac.Enabled = true

	Lectie.Arata(("Nivelul %d/%d: %s. %s Calcă pe obiecte ca să le bagi în sac."):format(
		lectie.Nivel, lectie.TotalNiveluri, lectie.Titlu, lectie.Situatie),
		{ Inchide = SaculDeExemple.Opreste, Test = function()
			valul(lectie)
		end })
	Lectie.Etapa("Test")
	Lectie.ArataTest(true)
	RobotClient.Spune(("Umple-mi sacul! Vreau %s și alte chestii!"):format(lectie.PluralTinta))

	-- Cronometrul, plutirea obiectelor și adunatul lor
	local sfarsit = os.clock() + lectie.Timp
	conexiune = RunService.Heartbeat:Connect(function()
		if faza ~= "Adunare" then
			return
		end
		local ramas = sfarsit - os.clock()
		Lectie.Progres(textProgres(lectie, ramas))
		if ramas <= 0 then
			task.spawn(valul, lectie)
			return
		end
		local radacina = radacinaJucator()
		local t = os.clock()
		if insigna and insigna.Model.Parent then
			insigna.Model:PivotTo(CFrame.new(insigna.Loc + Vector3.new(0, math.sin(t * 2) * 0.3, 0)) * CFrame.Angles(0, t * 1.2, 0))
		end
		for id, o in obiecte do
			if not o.InSac and o.Model.Parent then
				o.Model:PivotTo(o.Loc * CFrame.new(0, (math.sin(t * 2 + id) + 1) * PLUTIRE, 0) * CFrame.Angles(0, t * 0.8, 0))
				if radacina then
					local d = radacina.Position - o.Loc.Position
					local aproape = Vector3.new(d.X, 0, d.Z).Magnitude < RAZA_ATINGERE
					if o.Asteapta then
						o.Asteapta = aproape
					elseif aproape then
						pune(lectie, id)
					end
				end
			end
		end
	end)
end

function SaculDeExemple.Porneste(lectie)
	curenta = lectie
	folder = Instance.new("Folder")
	folder.Name = "ObiecteLectie"
	folder.Parent = Workspace

	-- Coșurile arată ținta nivelului
	cosDa.Eticheta.Text.Text = majuscula(lectie.PluralTinta)
	cosNu.Eticheta.Text.Text = ("Nu sunt %s"):format(lectie.PluralTinta)

	-- cu InvataMereu, tutorialul apare la prima intrare din sesiune, la orice nivel;
	-- butonul SARI TUTORIALUL (Etape.CuSari) trece direct la test
	task.spawn(function()
		if Etape.TrebuieInvata(lectie) then
			local r = Etape.CuSari(lectie, misiuneSiInvata)
			if r == "sarit" then
				-- demonstrația a lăsat obiecte și camera: strângem și pornim din nou, direct cu testul
				-- și ținta: demonstrația o schimbă pe „măr” și o pune la loc doar la final, iar
				-- firul ei a fost oprit la jumătate (altfel testul ar arăta mere la orice nivel,
				-- deși serverul verifică ținta nivelului: bug găsit la nivelul 5, cu banane)
				cuTintaDemo(lectie, false)
				if curenta == lectie then
					SaculDeExemple.Curata()
					-- o copie: firele rămase din tutorial verifică „curenta == lectie” și altfel
					-- ar trece verificarea și ar scrie peste test (bug găsit la verificarea din 10 dec)
					SaculDeExemple.Porneste(table.clone(lectie))
				end
				return
			elseif not r or curenta ~= lectie then
				return
			end
			Etape.Gata(lectie) -- ține minte în sesiune (Învață din Scan Lab anunță serverul singur)
		end
		anuntaTinta(lectie)
		if curenta == lectie then
			if lectie.Mod == "Pacaleste" then
				incepePacaleste(lectie) -- exemple adversariale: robotul vine antrenat
			elseif lectie.Mod == "Zero" then
				incepeZero(lectie) -- regula +1: sacul e dat, copilul pornește comutatorul
			else
				incepeTestul(lectie)
			end
		end
	end)
end

return SaculDeExemple
