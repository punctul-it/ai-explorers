-- Cardurile de concept ale unui jucător (Shared/Carduri): le acordă și le trimite clientului.
-- În profil, profil.Carduri[id] = { Memorie = "ce a făcut copilul când l-a primit", Data }.
-- Clientul le primește ca atribut pe jucător („Carduri”, JSON), ca să le arate în AI Dex.

local HttpService = game:GetService("HttpService")

local CarduriService = {}

-- Trimite clientului cardurile din profil
function CarduriService.Publica(player, profil)
	profil.Carduri = profil.Carduri or {}
	local carduri = {}
	for id, valoare in profil.Carduri do
		-- profilurile vechi aveau doar „true” (fără memorie)
		carduri[id] = if type(valoare) == "table" then valoare else {}
	end
	player:SetAttribute("Carduri", HttpService:JSONEncode(carduri))
end

-- Acordă un card, dacă nu îl are deja. „memorie” = o frază despre ce a făcut copilul.
-- Întoarce true dacă e un card nou.
function CarduriService.Acorda(player, profil, id, memorie)
	profil.Carduri = profil.Carduri or {}
	if profil.Carduri[id] then
		return false
	end
	profil.Carduri[id] = { Memorie = memorie, Data = os.time() }
	CarduriService.Publica(player, profil)
	return true
end

return CarduriService
