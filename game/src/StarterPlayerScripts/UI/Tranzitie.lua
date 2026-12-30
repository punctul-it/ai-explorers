-- Tranziția dintre două unghiuri de cameră: ecranul se face negru pe loc și se luminează
-- repede, ca o clipire. Fără ea, camera sărea brusc din nucleu în sală și înapoi.
-- Nu oprește nimic (nu așteaptă): cine schimbă camera o face imediat, iar negrul acoperă
-- săritura. O cheamă Mecanici/Comun când fixează sau eliberează camera.
--
-- Construit în Studio: StarterGui.Tranzitie (ScreenGui, DisplayOrder 100, IgnoreGuiInset),
-- cu Negru (Frame pe tot ecranul, BackgroundTransparency 1 când nu se vede).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Tranzitie")
local negru = gui:WaitForChild("Negru")

local Tranzitie = {}

local tweenCurent = nil

-- Clipirea: negru pe loc, apoi se luminează în „durata” secunde
function Tranzitie.Clipire(durata)
	if tweenCurent then
		tweenCurent:Cancel()
	end
	negru.BackgroundTransparency = 0
	tweenCurent = TweenService:Create(negru, TweenInfo.new(durata or 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 })
	tweenCurent:Play()
end

return Tranzitie
