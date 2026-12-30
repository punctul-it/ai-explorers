-- Un ViewportFrame (portretele de pe cardul de statistici și din cutscene-uri) nu
-- desenează SurfaceGui-uri, deci ochii robotului sau ai lui Dot (cadre pe ecranul feței)
-- n-ar apărea. Ochi3D.Pune(copie) transformă, într-o COPIE a modelului, fiecare cadru
-- colorat de pe o față Front într-o piesă 3D subțire, neon, pusă exact unde era cadrul.
-- Modelul din joc rămâne neschimbat.

local Ochi3D = {}

function Ochi3D.Pune(copie)
	for _, ecran in copie:GetDescendants() do
		if not ecran:IsA("SurfaceGui") then
			continue
		end
		local piesa = ecran.Adornee or ecran.Parent
		if piesa:IsA("BasePart") and ecran.Face == Enum.NormalId.Front then
			local marime = piesa.Size
			for _, cadru in ecran:GetChildren() do
				if cadru:IsA("Frame") and cadru.Visible and cadru.BackgroundTransparency < 1 then
					-- Centrul cadrului, pe fața din față (-Z); privit din față, x-ul GUI merge spre -X
					local cx = cadru.Position.X.Scale + (0.5 - cadru.AnchorPoint.X) * cadru.Size.X.Scale
					local cy = cadru.Position.Y.Scale + (0.5 - cadru.AnchorPoint.Y) * cadru.Size.Y.Scale
					local ochi = Instance.new("Part")
					ochi.Name = cadru.Name
					ochi.Anchored = true
					ochi.CanCollide = false
					ochi.Material = Enum.Material.Neon
					ochi.Color = cadru.BackgroundColor3
					ochi.Size = Vector3.new(cadru.Size.X.Scale * marime.X, cadru.Size.Y.Scale * marime.Y, 0.05)
					ochi.CFrame = piesa.CFrame * CFrame.new((0.5 - cx) * marime.X, (0.5 - cy) * marime.Y, -marime.Z / 2 - 0.02)
					-- Colțurile foarte rotunjite devin ovale (o sferă turtită)
					local colt = cadru:FindFirstChildOfClass("UICorner")
					if colt and colt.CornerRadius.Scale >= 0.3 then
						local forma = Instance.new("SpecialMesh")
						forma.MeshType = Enum.MeshType.Sphere
						forma.Parent = ochi
					end
					ochi.Parent = copie
				end
			end
		end
		ecran:Destroy()
	end
end

return Ochi3D
