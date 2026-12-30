-- Naive Bayes pe trăsături (fișa ALG-SCAN-NB, Scan Lab nivelurile 8 și 9).
-- Robotul numără, pentru fiecare trăsătură (culoare, formă, codiță), cât de des apare
-- fiecare valoare la ținte (de ex. mere) și la celelalte lucruri din sac. La un obiect nou
-- înmulțește probabilitățile ca și cum trăsăturile n-ar avea nicio legătură între ele (de
-- aici „naiv”) și compară cele două produse: iese un procent („69% măr”).
-- Dacă o valoare n-a apărut niciodată în sac, probabilitatea ei e 0 și tot produsul devine 0.
-- Regula lui Laplace adaugă +1 la fiecare numărătoare: P(v | c) = (n + 1) / (n_c + K), unde
-- K = câte valori poate avea trăsătura. Fără +1, dacă ambele produse sunt 0, robotul nu știe.
-- E CategoricalNB(alpha=1) din fișă: șansa de pornire e cât din sac sunt ținte, fără +1.
-- Verificat cu exemplul din fișă (sacul B al nivelului 3: 2 mere roșii, o minge roșie, o pară
-- roșie): cu +1 dă 69%, 43%, 43%, 69%, 43% pe val (5 din 5); fără +1, mărul verde, mărul
-- galben și mingea albastră dau „nu știu”, iar mingea și para roșie 0% (2 din 5).

local NaiveBayes = {}

-- Valorile posibile ale fiecărei trăsături (K din regula lui Laplace), în ordinea din panou
NaiveBayes.Trasaturi = { "Culoare", "Forma", "Codita" }
local VALORI = {
	Culoare = { "Rosu", "Verde", "Galben", "Albastru" },
	Forma = { "rotund", "para", "lung" },
	Codita = { true, false },
}

-- exemple = { { Trasaturi = {...}, Da = bool }, ... }; trasaturi = obiectul nou; laplace = +1.
-- Întoarce { Raspuns = "Da" / "Nu" / "NuStiu", Procent (0–100, nil când nu știe),
--   Indicii = { { Trasatura, Valoare, PDa, PNu }, ... }, Zero = indiciul care a dat 0 la
--   ambele (sau la ținte), dacă există }
function NaiveBayes.Clasifica(exemple, trasaturi, laplace)
	local nDa, nNu = 0, 0
	for _, e in exemple do
		if e.Da then
			nDa += 1
		else
			nNu += 1
		end
	end
	local total = nDa + nNu
	if total == 0 then
		return { Raspuns = "NuStiu", Indicii = {} }
	end
	local pDa, pNu = nDa / total, nNu / total
	local indicii, zero = {}, nil
	for _, nume in NaiveBayes.Trasaturi do
		local valoare = trasaturi[nume]
		local k = #VALORI[nume]
		local la, laNu = 0, 0
		for _, e in exemple do
			if e.Trasaturi[nume] == valoare then
				if e.Da then
					la += 1
				else
					laNu += 1
				end
			end
		end
		local plus = if laplace then 1 else 0
		local cuDa = if nDa + plus * k > 0 then (la + plus) / (nDa + plus * k) else 0
		local cuNu = if nNu + plus * k > 0 then (laNu + plus) / (nNu + plus * k) else 0
		pDa *= cuDa
		pNu *= cuNu
		local indiciu = { Trasatura = nume, Valoare = valoare, PDa = cuDa, PNu = cuNu }
		table.insert(indicii, indiciu)
		-- primul indiciu care face zero la ținte: „n-am văzut niciodată verde”
		if not zero and cuDa == 0 then
			zero = indiciu
		end
	end
	if pDa + pNu == 0 then
		return { Raspuns = "NuStiu", Indicii = indicii, Zero = zero }
	end
	local procent = pDa / (pDa + pNu) * 100
	local rotunjit = math.floor(procent + 0.5)
	return {
		Raspuns = if procent > 50 then "Da" elseif procent < 50 then "Nu" else "NuStiu",
		Procent = rotunjit,
		Indicii = indicii,
		Zero = if pDa == 0 then zero else nil,
	}
end

return NaiveBayes
