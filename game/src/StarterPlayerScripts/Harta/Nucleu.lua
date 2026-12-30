-- Hologramele din mijlocul stației prind viață: inelele din jurul nucleului se rotesc,
-- fiecare cu viteza lui, iar aura respiră încet (crește și scade puțin).
-- Animația e doar pe client (fiecare copil o vede la el), deci nu încarcă serverul.
-- Construit în Studio: Workspace.StatiaNeuron.Miez.Hologram, cu
--   Inel1..Inel3 (modele din segmente de neon; PrimaryPart = Centru, înclinat cum trebuie)
--   și Aura (sferă cu material ForceField, în jurul nucleului).
-- Harta vine pe bucăți (StreamingEnabled): un model poate exista înainte să-i sosească piesele,
-- iar atunci GetPivot() dă (0, 0, 0) și inelele ar ajunge acolo. De aceea modelele sunt
-- Persistent în Studio (vin întregi) și aici așteptăm întâi piesa din centru (PrimaryPart).

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Nucleu = {}

-- grade pe secundă, pe axa proprie a fiecărui inel (semnul = sensul)
local VITEZE = { Inel1 = 25, Inel2 = -18, Inel3 = 12 }
local PULS = 0.06 -- cât de mult crește aura (6%)
local PERIOADA = 3 -- secunde pentru o respirație
-- Când camera e departe (copilul e într-o sală), animația stă pe loc: pe telefon fiecare
-- cadru contează, iar holograma nu se vede de acolo.
-- (sălile sunt la ~100 de studs de mijloc; în lecție copilul e mereu într-o sală)
local DISTANTA_MAXIMA = 150
local jucator = game:GetService("Players").LocalPlayer

function Nucleu.Porneste()
	local hologram = Workspace:WaitForChild("StatiaNeuron"):WaitForChild("Miez"):WaitForChild("Hologram")
	local inele = {}
	for nume, viteza in VITEZE do
		local inel = hologram:WaitForChild(nume)
		while not inel.PrimaryPart do
			task.wait(0.1)
		end
		table.insert(inele, { Model = inel, Start = inel:GetPivot(), Viteza = math.rad(viteza) })
	end
	local aura = hologram:WaitForChild("Aura")
	local marimeAura = aura.Size

	local t = 0
	local centru = aura.Position
	RunService.RenderStepped:Connect(function(dt)
		if jucator:GetAttribute("InLectie") == true
			or (Workspace.CurrentCamera.CFrame.Position - centru).Magnitude > DISTANTA_MAXIMA then
			return
		end
		t += dt
		for _, inel in inele do
			inel.Model:PivotTo(inel.Start * CFrame.Angles(0, t * inel.Viteza, 0))
		end
		aura.Size = marimeAura * (1 + PULS * math.sin(t * 2 * math.pi / PERIOADA))
	end)
end

return Nucleu
