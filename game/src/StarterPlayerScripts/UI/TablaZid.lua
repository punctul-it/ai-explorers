-- Tabla zidului din Shield Base (fișa ALG-SHIELD-PR, precizie și recall): după fiecare val,
-- două bare. PRINDE = recall (câte păcăleli a oprit zidul din toate păcălelile) și
-- NU ÎNCURCĂ = precizie (din tot ce a blocat, cât erau chiar păcăleli). O păcăleală care
-- trece și pozele bunicii blocate sunt greșeli diferite: aici se văd separat.
-- Valorile le calculează serverul (ZidulDeSpam.Tabel); aici doar desenăm.
--
-- Construit în Studio: StarterGui.TablaZid (ScreenGui), cu Panou.Titlu, Panou.Legenda și
-- rândurile Panou.Prinde / Panou.NuIncurca (Nume, Procent, Bara.Umplere, Detaliu, Contur).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TablaZid")
local panou = gui:WaitForChild("Panou")
local prinde = panou:WaitForChild("Prinde")
local nuIncurca = panou:WaitForChild("NuIncurca")

local VERDE = Color3.fromHex("3ddc84")
local PORTOCALIU = Color3.fromHex("ffa53d")
local ROSU = Color3.fromHex("ff5f5f")
local CRESTE = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local TablaZid = {}

local function culoare(valoare)
	return if valoare >= 0.999 then VERDE elseif valoare >= 0.5 then PORTOCALIU else ROSU
end

local function rand(r, valoare, detaliu)
	r.Procent.Text = ("%d%%"):format(math.floor(valoare * 100 + 0.5))
	r.Procent.TextColor3 = culoare(valoare)
	r.Bara.Umplere.BackgroundColor3 = culoare(valoare)
	r.Bara.Umplere.Size = UDim2.fromScale(0, 1)
	TweenService:Create(r.Bara.Umplere, CRESTE, { Size = UDim2.fromScale(valoare, 1) }):Play()
	r.Detaliu.Text = detaliu
end

-- t = { Prinse, Scapari, AlarmeFalse, BuneTrecute, Recall, Precizie } (de la server, raspuns.Tabel)
function TablaZid.Arata(t)
	local pacaleli = t.Prinse + t.Scapari
	rand(prinde, t.Recall, if t.Scapari == 0 then ("toate cele %d păcăleli oprite"):format(pacaleli)
		else ("%d din %d · %d %s"):format(t.Prinse, pacaleli, t.Scapari, if t.Scapari == 1 then "a scăpat" else "au scăpat"))
	local blocate = t.Prinse + t.AlarmeFalse
	rand(nuIncurca, t.Precizie, if t.AlarmeFalse == 0 then "niciun mesaj bun blocat"
		else ("%d din %d blocate erau bune"):format(t.AlarmeFalse, blocate))
	gui.Enabled = true
end

function TablaZid.Ascunde()
	gui.Enabled = false
end

return TablaZid
