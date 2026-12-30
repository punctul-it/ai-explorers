-- Tabla curbelor din Balance Park (fișa ALG-BAL-CURVE, curba de învățare): pentru fiecare
-- culoare de inamici, câți opresc turnurile cu 1, 2, 3… exemple. Coloanele se umplu până
-- la câte exemple a pus copilul, iar „+N” spune cât mai aduce următorul exemplu. Așa se
-- vede că primele exemple ajută mult, iar unul pus unde curba s-a oprit aduce „+0”.
-- Curbele le calculează serverul (TurnulDezechilibrat, Vizualizare.Curbe); aici doar desenăm.
--
-- Construit în Studio: StarterGui.TablaCurbe (ScreenGui), cu Panou.Titlu, Panou.Legenda și
-- Panou.SablonRand (Nume, Stare, Contur, Grafic cu SablonColoana.Umplere), copiat pe culoare.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TablaCurbe")
local panou = gui:WaitForChild("Panou")
local sablonRand = panou:WaitForChild("SablonRand")

local STINS = Color3.fromHex("1b2740")
local PORTOCALIU = Color3.fromHex("ffa53d") -- „+0”: exemplul n-ar mai ajuta
local VERDE = Color3.fromHex("3ddc84") -- mai aduce ceva

local TablaCurbe = {}

local randuri = {} -- [Id culoare] = { Rand, Curba, Coloane }

local function culoare(id)
	return Config.Culori[id] or Color3.new(1, 1, 1)
end

-- Câte coloane arătăm: până unde curba ajunge sus, plus una (ca să se vadă că se oprește)
local function coloaneUtile(curba)
	local maxim = #curba.Opriti - 1
	for n = 1, maxim do
		if curba.Opriti[n + 1] >= curba.Total then
			return math.min(n + 1, maxim)
		end
	end
	return maxim
end

-- curbe = { { Id, Nume, Total, Opriti = { cu 0 exemple, cu 1, ... } } }
function TablaCurbe.Arata(curbe)
	panou.Titlu.Text = "CURBA DE ÎNVĂȚARE"
	local legenda = panou:FindFirstChild("Legenda")
	if legenda then
		legenda.Text = "+N = câți mai oprește următorul exemplu"
	end
	for _, r in randuri do
		r.Rand:Destroy()
	end
	table.clear(randuri)
	for ordine, curba in curbe do
		local rand = sablonRand:Clone()
		rand.Name = "Rand" .. curba.Id
		rand.LayoutOrder = 5 + ordine
		rand.Visible = true
		-- doar prima literă mare: string.upper nu știe de ș, ț, ă („ROșII”)
		rand.Nume.Text = curba.Nume:sub(1, 1):upper() .. curba.Nume:sub(2)
		rand.Nume.TextColor3 = culoare(curba.Id)
		local coloane = {}
		local sablon = rand.Grafic.SablonColoana
		for n = 1, coloaneUtile(curba) do
			local c = sablon:Clone()
			c.Name = "Coloana" .. n
			c.LayoutOrder = n
			c.Visible = true
			c.Umplere.Size = UDim2.fromScale(1, if curba.Total > 0 then curba.Opriti[n + 1] / curba.Total else 0)
			c.Parent = rand.Grafic
			coloane[n] = c
		end
		sablon:Destroy()
		rand.Parent = panou
		randuri[curba.Id] = { Rand = rand, Curba = curba, Coloane = coloane }
	end
	gui.Enabled = true
end

-- numere = { [Id culoare] = câte exemple din culoarea asta a pus copilul acum }
function TablaCurbe.Actualizeaza(numere)
	for id, r in randuri do
		local n = numere[id] or 0
		local curba = r.Curba
		for k, c in r.Coloane do
			c.Umplere.BackgroundColor3 = if k <= n then culoare(id) else culoare(id):Lerp(STINS, 0.7)
		end
		local opriti = curba.Opriti[math.min(n, #curba.Opriti - 1) + 1]
		-- următorul câștig: de obicei chiar la următorul exemplu; la tipurile rare (un singur
		-- inamic) abia la al doilea, așa că arătăm câte exemple îți trebuie: „+1 (cu 2)”
		local castig, cate = 0, 0
		for k = n + 1, #curba.Opriti - 1 do
			if curba.Opriti[k + 1] > opriti then
				castig, cate = curba.Opriti[k + 1] - opriti, k - n
				break
			end
		end
		local toti = curba.Total > 0 and opriti >= curba.Total
		r.Rand.Stare.Text = if toti then ("%d/%d ✓"):format(opriti, curba.Total)
			elseif castig == 0 then ("%d/%d · +0"):format(opriti, curba.Total)
			elseif cate == 1 then ("%d/%d · +%d"):format(opriti, curba.Total, castig)
			else ("%d/%d · +%d (cu %d)"):format(opriti, curba.Total, castig, cate)
		r.Rand.Stare.TextColor3 = if toti or castig > 0 then VERDE else PORTOCALIU
	end
end

-- După val: recall pe fiecare culoare (fișa ALG-BAL-RECALL), „opriți din câți au venit”.
-- Coloanele devin o singură bară plină cât procentul; culoarea la 0% clipește roșu.
-- peCulori = { { Id, Nume, Opriti, Total } } (de la server, Final.PeCulori)
local ROSU = Color3.fromHex("ff5f5f")
function TablaCurbe.ArataRecall(peCulori)
	panou.Titlu.Text = "PE FIECARE CULOARE"
	local legenda = panou:FindFirstChild("Legenda")
	if legenda then
		legenda.Text = "Nota totală poate ascunde o culoare uitată."
	end
	for _, c in peCulori do
		local r = randuri[c.Id]
		if r then
			local procent = if c.Total > 0 then c.Opriti / c.Total else 0
			for k, col in r.Coloane do
				-- coloanele se umplu pe rând, cât e procentul
				local prag = k / #r.Coloane
				col.Umplere.Size = UDim2.fromScale(1, 1)
				col.Umplere.BackgroundColor3 = if procent >= prag - 1e-6 then culoare(c.Id) else culoare(c.Id):Lerp(STINS, 0.8)
			end
			r.Rand.Stare.Text = ("%d/%d · %d%%"):format(c.Opriti, c.Total, math.floor(procent * 100 + 0.5))
			r.Rand.Stare.TextColor3 = if c.Opriti == 0 then ROSU elseif c.Opriti == c.Total then VERDE else PORTOCALIU
			if c.Opriti == 0 then
				task.spawn(function()
					for i = 1, 8 do
						r.Rand.Contur.Color = if i % 2 == 1 then ROSU else Color3.fromHex("2a3d5c")
						r.Rand.Contur.Thickness = if i % 2 == 1 then 3 else 1.5
						task.wait(0.35)
					end
					r.Rand.Contur.Color = ROSU
				end)
			end
		end
	end
	gui.Enabled = true
end

function TablaCurbe.Ascunde()
	gui.Enabled = false
end

return TablaCurbe
