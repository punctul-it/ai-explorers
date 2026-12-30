-- Centrul nucleului prinde viață (doar pe client, fiecare copil vede la el):
--   1. Recepția lui Dot: lângă pupitru apare „Vorbește cu Dot”. Dot salută și spune unde
--      să mergi mai departe: prima zonă din care copilul n-are încă niciun card (atributul
--      „Carduri” al jucătorului) și ce învață acolo (cardul de bază al zonei).
--   2. Masa-hartă: macheta stației; modulul recomandat de Dot pâlpâie în culoarea zonei.
--   3. Dronele zboară în cercuri sub tavan, iar robotul de curățenie face ture pe podea.
-- Construit în Studio (din art/harta/DecorKit.blend), în Workspace.StatiaNeuron.Miez:
--   Receptie (modelul pupitrului), MasaHarta (cu piesele Masa_<Zona>, de ex. Masa_ScanLab),
--   Viata (Drona..., RobotCuratenie). Textele urmează docs/ton-texte.md.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Animațiile din nucleu merg doar cât camera e în nucleu (sau aproape): în săli nu se
-- văd, iar pe telefon fiecare cadru contează. Mijlocul nucleului e același ca la drone.
local MIJLOC_NUCLEU = Vector3.new(0, 300, 400)
-- Sălile sunt la ~100 de studs de mijloc, deci „departe” = într-o lecție (copilul e în sală)
-- sau cu camera la peste 150 de studs.
local jucator = game:GetService("Players").LocalPlayer
local function departe()
	return jucator:GetAttribute("InLectie") == true
		or (Workspace.CurrentCamera.CFrame.Position - MIJLOC_NUCLEU).Magnitude > 150
end

local Carduri = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Carduri"))
local Cutscene = require(script.Parent.Parent:WaitForChild("Cutscene"):WaitForChild("Cutscene"))
local Dot = require(script.Parent:WaitForChild("Dot"))

local jucator = Players.LocalPlayer

local Centru = {}

-- Culoarea luminilor de pe drumul fiecărei zone, cum o spune Dot
local CULORI_ZONE = {
	["Scan Lab"] = "albastre", ["Brain Gym"] = "verzi", ["Balance Park"] = "galbene",
	["Precision Track"] = "mov", ["Shield Base"] = "roșii",
}

-- Cardurile jucătorului: { [id] = { Memorie, Data } }
local function carduri()
	local ok, date = pcall(HttpService.JSONDecode, HttpService, jucator:GetAttribute("Carduri") or "{}")
	return if ok and type(date) == "table" then date else {}
end

-- Prima zonă (în ordinea din Dex) din care copilul n-are niciun card; nil dacă le are pe toate
local function urmatoareaZona()
	local are = {}
	for id in carduri() do
		local card = Carduri[id]
		if card then
			are[card.Zona] = true
		end
	end
	for _, z in Carduri.Zone do
		if not are[z.Nume] then
			return z
		end
	end
	return nil
end

-- Cardul de bază al unei zone (conceptul principal pe care îl predă)
local function conceptul(numeZona)
	for _, card in Carduri.Lista do
		if card.Zona == numeZona and card.Baza then
			return card.Nume
		end
	end
	return nil
end

-- ---------------- 1. Dot vorbește ----------------
-- Copilul alege o întrebare din fereastra StarterGui.DotIntrebari (Panou.Titlu și
-- Panou.Lista.SablonIntrebare, butonul copiat pentru fiecare întrebare), iar Dot răspunde în
-- dialogul de jos. După răspuns, întrebările apar din nou, până la „Gata, mersi!”.
local vorbeste = false
local panouIntrebari = jucator:WaitForChild("PlayerGui"):WaitForChild("DotIntrebari")

local function D(text) return { Replica = text, Vorbitor = "Dot" } end

-- Răspunsul la „Unde merg acum?”: prima zonă din care copilul n-are încă niciun card
local function undeMerg()
	local z = urmatoareaZona()
	if not z then
		return { D("Ai fost în toate modulele! Bravo!"), D("Acum treci nivelurile următoare și adună toate cardurile din AI Dex.") }
	end
	local concept = conceptul(z.Nume)
	return {
		D(("Următoarea oprire: %s! Acolo înveți %s."):format(z.Nume, if concept then "despre " .. concept:lower() else "ceva nou despre AI")),
		D(("Caută poarta cu panoul %s și ia banda rulantă. Hai!"):format(CULORI_ZONE[z.Nume] or "colorat")),
	}
end

local INTREBARI = {
	{ "Unde merg acum?", undeMerg },
	{ "Ce e un AI?", function() return {
		D("Un AI e un program care învață din exemple, nu din reguli scrise de cineva."),
		D("Îi arăți o grămadă de exemple, iar el găsește singur ce au în comun. Exact asta faci tu cu robotul tău!"),
	} end },
	{ "Cum devine robotul meu mai bun?", function() return {
		D("Fiecare modul te învață ceva adevărat despre AI. Cu cât înțelegi mai mult, cu atât crește robotul."),
		D("Uită-te la STATS: Scan, Brain, Balance, Precision și Shield. Fiecare crește în modulul ei."),
	} end },
	{ "Ce sunt cardurile?", function() return {
		D("Când treci prima dată un nivel, primești un card cu ce ai învățat și un exemplu din viața reală."),
		D("Le găsești pe toate în AI Dex. Le aduni pe toate?"),
	} end },
	{ "Ce e în Arena?", function() return {
		D("În Arenă joci cu până la 10 copii, ca la Kahoot! Intri prin portalul din sala Arenei."),
		D("Întrebările vin din cardurile din AI Dex. Câștigă cine răspunde corect și mai repede!"),
	} end },
	{ "Gata, mersi!", nil },
}

-- Arată întrebările și așteaptă alegerea; întoarce indicele întrebării (sau nil dacă
-- fereastra s-a închis altfel, de ex. copilul a plecat de lângă Dot)
local function alegeIntrebarea(titlu)
	local panou = panouIntrebari:WaitForChild("Panou")
	local lista = panou:WaitForChild("Lista")
	local sablon = lista:WaitForChild("SablonIntrebare")
	panou:WaitForChild("Titlu").Text = titlu
	for _, c in lista:GetChildren() do
		if c.Name == "Intrebare" then c:Destroy() end
	end
	local ales = Instance.new("BindableEvent")
	for i, q in INTREBARI do
		local b = sablon:Clone()
		b.Name = "Intrebare"
		b.Text = q[1]
		b.LayoutOrder = i
		b.Visible = true
		b.Parent = lista
		b.Activated:Connect(function() ales:Fire(i) end)
	end
	panouIntrebari.Enabled = true
	local raspuns = ales.Event:Wait()
	panouIntrebari.Enabled = false
	ales:Destroy()
	return raspuns
end

local function conversatie()
	Cutscene.Dialog({ D("Salut! Eu sunt Dot. Ce vrei să afli?") })
	local titlu = "Întreabă-l pe Dot"
	while true do
		local i = alegeIntrebarea(titlu)
		local q = i and INTREBARI[i]
		if not q or not q[2] then
			Cutscene.Dialog({ D("Oricând! Sunt aici dacă mai ai nevoie.") })
			return
		end
		Cutscene.Dialog(q[2]())
		titlu = "Mai vrei să afli ceva?"
	end
end

local function pornesteDialogul(receptie)
	local cf, marime = receptie:GetBoundingBox()
	-- un punct invizibil în mijlocul pupitrului, de care se agață îndemnul
	local ancora = Instance.new("Part")
	ancora.Name = "AncoraDot"
	ancora.Size = Vector3.new(1, 1, 1)
	ancora.CFrame = cf
	ancora.Transparency = 1
	ancora.Anchored, ancora.CanCollide, ancora.CanQuery, ancora.CanTouch = true, false, false, false
	ancora.Parent = receptie

	local indemn = Instance.new("ProximityPrompt")
	indemn.ActionText = "Vorbește cu Dot"
	indemn.ObjectText = "Dot"
	indemn.HoldDuration = 0
	indemn.MaxActivationDistance = math.max(marime.X, marime.Z) / 2 + 8
	indemn.RequiresLineOfSight = false
	indemn.Parent = ancora

	indemn.Triggered:Connect(function()
		-- nu în timpul unei lecții sau al altui cutscene
		if vorbeste or Workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable then
			return
		end
		vorbeste = true
		indemn.Enabled = false
		conversatie()
		indemn.Enabled = true
		vorbeste = false
	end)
end

-- ---------------- 2. Masa-hartă ----------------
-- Macheta (MasaHarta.Macheta): câte un model Masa_<Zona> pe modul, cu ramele luminoase
-- numite „Rama”. Ramele modulului recomandat pulsează (se aprind și se sting încet).
local function pornesteMasa(masa)
	local macheta = masa:WaitForChild("Macheta", 10)
	if not macheta then
		return
	end
	local rame = {} -- [numele zonei] = { { Parte, Culoare }, ... }
	for _, z in Carduri.Zone do
		local m = macheta:FindFirstChild("Masa_" .. z.Modul:gsub("^Modul_", ""))
		if m then
			rame[z.Nume] = {}
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "Rama" then
					table.insert(rame[z.Nume], { Parte = p, Culoare = p.Color })
				end
			end
		end
	end
	RunService.RenderStepped:Connect(function()
		if departe() then
			return -- copilul e într-o sală: masa nu se vede, nu o mai animăm
		end
		local z = urmatoareaZona()
		local a = (math.sin(os.clock() * 4) + 1) / 2
		for nume, lista in rame do
			local aleasa = z ~= nil and nume == z.Nume
			for _, r in lista do
				-- modulul recomandat pulsează spre alb; celelalte rămân în culoarea lor
				r.Parte.Color = if aleasa then r.Culoare:Lerp(Color3.new(1, 1, 1), a * 0.55) else r.Culoare
			end
		end
	end)
end

-- ---------------- 3. Drone și robotul de curățenie ----------------
local CENTRU = Vector3.new(0, 300, 400) -- mijlocul nucleului (holograma)

local function pornesteViata(viata)
	local drone, roboti = {}, {}
	for _, m in viata:GetChildren() do
		if m:IsA("Model") then
			if m.Name:find("Drona") then
				table.insert(drone, m)
			elseif m.Name:find("RobotCuratenie") then
				table.insert(roboti, m)
			end
		end
	end
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		if departe() then
			return -- dronele stau pe loc cât copilul e într-o sală
		end
		t += dt
		-- dronele: cercuri de raze diferite sub tavan, cu o mică legănare pe verticală
		for i, d in drone do
			local raza = 22 + i * 7
			local viteza = (0.18 + i * 0.04) * (if i % 2 == 0 then -1 else 1)
			local a = t * viteza + i * 2.1
			local poz = CENTRU + Vector3.new(math.cos(a) * raza, 12.5 + i * 0.6 + math.sin(t * 1.7 + i) * 0.35, math.sin(a) * raza)
			local tangenta = Vector3.new(-math.sin(a), 0, math.cos(a)) * math.sign(viteza)
			d:PivotTo(CFrame.lookAt(poz, poz + tangenta) * CFrame.Angles(math.rad(-8), 0, 0))
		end
		-- robotul de curățenie: un cerc larg pe podea, în jurul platformei, încet
		for i, r in roboti do
			local a = -t * 0.12 + i * math.pi
			local raza = 17 + i * 3
			local poz = CENTRU + Vector3.new(math.cos(a) * raza, 0.06, math.sin(a) * raza)
			local tangenta = Vector3.new(math.sin(a), 0, -math.cos(a))
			r:PivotTo(CFrame.lookAt(poz, poz + tangenta))
		end
	end)
end

function Centru.Porneste()
	local miez = Workspace:WaitForChild("StatiaNeuron"):WaitForChild("Miez")
	local receptie = miez:WaitForChild("Receptie", 30)
	if receptie then
		pornesteDialogul(receptie)
	end
	local masa = miez:WaitForChild("MasaHarta", 30)
	if masa then
		pornesteMasa(masa)
	end
	local viata = miez:WaitForChild("Viata", 30)
	if viata then
		pornesteViata(viata)
	end
end

return Centru
