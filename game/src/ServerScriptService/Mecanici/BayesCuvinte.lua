-- Filtrul Bayes pe cuvinte (fișa ALG-SHIELD-NB, Shield Base nivelul 7 „Zidul care învață”).
-- Zidul nu primește nicio regulă: copilul îi arată mesaje marcate „păcăleală” sau „bun”,
-- iar zidul numără de câte ori apare fiecare cuvânt în păcăleli și în mesajele bune.
-- La un mesaj nou pornește de la câte păcăleli și câte mesaje bune a văzut și, pentru
-- fiecare cuvânt cunoscut, înmulțește cu cât de des apare în păcăleli față de mesajele
-- bune. „Naiv” = ia fiecare cuvânt separat, fără ordine și fără sens.
-- E Naive Bayes multinomial cu +1 al lui Laplace (ca MultinomialNB(alpha=1) din fișă):
-- un cuvânt nevăzut pe o parte nu dă 0, iar cuvintele nevăzute deloc nu schimbă nimic.
-- În calcul se adună logaritmi în loc să se înmulțească multe numere mici.
-- Verificat cu o simulare a aceluiași calcul pe mesajele din Lectii/Zid (Zid.Invatare):
-- testul iese 7/10 după 10 mesaje, 9/10 după 20, 10/10 după 40; după 10, chatbotul cinstit
-- e blocat (83%) din cauza cuvântului „sigur” (×2,67).

local BayesCuvinte = {}

-- string.lower din Luau lucrează pe octeți și nu știe literele cu diacritice
local MICI = { ["Ă"] = "ă", ["Â"] = "â", ["Î"] = "î", ["Ș"] = "ș", ["Ş"] = "ș", ["Ț"] = "ț", ["Ţ"] = "ț",
	["ş"] = "ș", ["ţ"] = "ț" }

-- O literă sau o cifră: ASCII sau o literă latină cu diacritice (ă, â, î, ș, ț...), dar nu
-- ghilimelele „ ” sau liniuța lungă, care au și ele mai mulți octeți
local function eLitera(c, cod)
	return c:match("^[%w]$") ~= nil or (cod >= 0xC0 and cod <= 0x24F and cod ~= 0xD7 and cod ~= 0xF7)
end

-- În interiorul unui cuvânt pot fi și . - / @ (așa linkurile rămân întregi), dar nu la capete
local function eLegatura(c)
	return c == "." or c == "-" or c == "/" or c == "@"
end

-- Textul în cuvinte mici: „Contul tău a fost ȘTERS!” -> { "contul", "tău", "a", "fost", "șters" }
function BayesCuvinte.Imparte(text)
	local litere, coduri = {}, {}
	for _, cod in utf8.codes(text) do
		local c = utf8.char(cod)
		table.insert(litere, MICI[c] or c:lower())
		table.insert(coduri, cod)
	end
	local cuvinte, curent = {}, {}
	local function inchide()
		-- legăturile de la capăt nu fac parte din cuvânt („parola.” -> „parola”)
		while #curent > 0 and eLegatura(curent[#curent]) do
			table.remove(curent)
		end
		if #curent > 0 then
			table.insert(cuvinte, table.concat(curent))
		end
		curent = {}
	end
	for i, c in litere do
		if eLitera(c, coduri[i]) then
			table.insert(curent, c)
		elseif eLegatura(c) and #curent > 0 then
			table.insert(curent, c)
		else
			inchide()
		end
	end
	inchide()
	return cuvinte
end

-- mesaje = { { Text, Pacaleala }, ... } -> modelul: câte mesaje și câte cuvinte pe fiecare parte
function BayesCuvinte.Invata(mesaje)
	local model = {
		Mesaje = { P = 0, B = 0 },
		Cuvinte = { P = {}, B = {} },
		Total = { P = 0, B = 0 },
		Vocabular = {},
		Marime = 0,
	}
	for _, m in mesaje do
		local parte = if m.Pacaleala then "P" else "B"
		model.Mesaje[parte] += 1
		for _, cuvant in BayesCuvinte.Imparte(m.Text) do
			model.Cuvinte[parte][cuvant] = (model.Cuvinte[parte][cuvant] or 0) + 1
			model.Total[parte] += 1
			if not model.Vocabular[cuvant] then
				model.Vocabular[cuvant] = true
				model.Marime += 1
			end
		end
	end
	return model
end

-- Cât de des apare cuvântul în păcăleli față de mesajele bune (peste 1: trage spre păcăleală)
function BayesCuvinte.Factor(model, cuvant)
	local p = ((model.Cuvinte.P[cuvant] or 0) + 1) / (model.Total.P + model.Marime)
	local b = ((model.Cuvinte.B[cuvant] or 0) + 1) / (model.Total.B + model.Marime)
	return p / b
end

-- Probabilitatea (0–1) ca textul să fie păcăleală și cuvintele cunoscute, cu factorul lor:
-- { Cuvant, Factor }, în ordinea din text
function BayesCuvinte.Probabilitate(model, text)
	local total = model.Mesaje.P + model.Mesaje.B
	if total == 0 then
		return 0.5, {}
	end
	-- fără mesaje pe o parte, pornim de la jumătate de mesaj, ca logaritmul să existe
	local lp = math.log(math.max(model.Mesaje.P, 0.5) / total)
	local lb = math.log(math.max(model.Mesaje.B, 0.5) / total)
	local detalii = {}
	for _, cuvant in BayesCuvinte.Imparte(text) do
		if model.Vocabular[cuvant] then
			local factor = BayesCuvinte.Factor(model, cuvant)
			lp += math.log(((model.Cuvinte.P[cuvant] or 0) + 1) / (model.Total.P + model.Marime))
			lb += math.log(((model.Cuvinte.B[cuvant] or 0) + 1) / (model.Total.B + model.Marime))
			table.insert(detalii, { Cuvant = cuvant, Factor = factor })
		end
	end
	return 1 / (1 + math.exp(lb - lp)), detalii
end

-- Cuvântul care a tras cel mai tare spre păcăleală în text (sau nil)
function BayesCuvinte.Vinovat(model, text)
	local _, detalii = BayesCuvinte.Probabilitate(model, text)
	local cel = nil
	for _, d in detalii do
		if d.Factor > 1 and (not cel or d.Factor > cel.Factor) then
			cel = d
		end
	end
	return cel
end

-- Cuvintele care trag cel mai tare, pentru panoul de lângă zid: cel mult „cate” pe fiecare
-- parte, văzute de cel puțin 2 ori. { Cuvant, Factor } cu factor > 1 (păcăleală) sau < 1 (bun)
function BayesCuvinte.CeleMaiTari(model, cate)
	local pacaleli, bune = {}, {}
	for cuvant in model.Vocabular do
		local vazut = (model.Cuvinte.P[cuvant] or 0) + (model.Cuvinte.B[cuvant] or 0)
		if vazut >= 2 then
			local factor = BayesCuvinte.Factor(model, cuvant)
			if factor > 1.4 then
				table.insert(pacaleli, { Cuvant = cuvant, Factor = factor })
			elseif factor < 1 / 1.4 then
				table.insert(bune, { Cuvant = cuvant, Factor = factor })
			end
		end
	end
	table.sort(pacaleli, function(a, b)
		return a.Factor > b.Factor or (a.Factor == b.Factor and a.Cuvant < b.Cuvant)
	end)
	table.sort(bune, function(a, b)
		return a.Factor < b.Factor or (a.Factor == b.Factor and a.Cuvant < b.Cuvant)
	end)
	local function primele(lista)
		local r = {}
		for i = 1, math.min(cate, #lista) do
			r[i] = lista[i]
		end
		return r
	end
	return primele(pacaleli), primele(bune)
end

return BayesCuvinte
