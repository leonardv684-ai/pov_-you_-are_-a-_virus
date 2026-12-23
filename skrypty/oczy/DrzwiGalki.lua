-- Uruchamiane w Edit po BudowaOczu.lua i WygladOczu.lua (raz na zbudowane oczy).
----------------------------------------------------------------- WEJSCIE DO GALKI: szeroka kolizja
-- Kolizja calej unii zalewala drzwi (zostawaly 4 study z 20). Kawalek sciany wokol drzwi jest teraz osobny i bez kolizji,
-- a obok drzwi i nad nimi stoja niewidzialne bloki.
local Oczy = require(game.ReplicatedStorage.OczyDane)
local o = {}
local wynik = {}
for _, s in { 1, -1 } do
	local oko = workspace.Oczy[if s == 1 then "oko prawe" else "oko lewe"]
	for _, nazwa in { "twardowka", "siatkowka" } do
		for _, stara in oko:GetChildren() do
			if stara.Name ~= nazwa then continue end
			local ksztalt = Instance.new("Part")
			ksztalt.Anchored = true
			ksztalt.Size = Vector3.new(38, 34, 52)
			ksztalt.CFrame = CFrame.new(Oczy.punkt(123.5, s * 150, 10))
			ksztalt.Parent = workspace
			local reszta = stara:SubtractAsync({ ksztalt }, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Automatic)
			local lata = stara:IntersectAsync({ ksztalt }, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
			ksztalt:Destroy()
			for _, n in { reszta, lata } do
				n.UsePartColor, n.Color, n.Material, n.MaterialVariant = stara.UsePartColor, stara.Color, stara.Material, stara.MaterialVariant
				n.Transparency, n.CastShadow, n.SmoothingAngle, n.Anchored = stara.Transparency, stara.CastShadow, stara.SmoothingAngle, true
				n.CanCollide = stara.CanCollide
			end
			reszta.Name, lata.Name, lata.CanCollide = nazwa, nazwa .. " przy drzwiach", false
			reszta.Parent, lata.Parent = oko, oko
			for _, dz in stara:GetChildren() do table.insert(o, "dziecko " .. dz.ClassName) dz:Clone().Parent = reszta dz:Clone().Parent = lata end
			stara:Destroy()
			table.insert(o, oko.Name .. " " .. nazwa .. " " .. tostring(reszta.Size) .. " lata " .. tostring(lata.Size))
		end
	end
	for _, b in { { 123, -18.7, 13, 14, 28, 16 }, { 123, 18.7, 13, 14, 28, 16 }, { 116, 0, 24, 16, 7, 22 } } do
		local p = Instance.new("Part")
		p.Name, p.Transparency, p.Anchored, p.CastShadow, p.CanTouch = "kolizja drzwi", 1, true, false, false
		p.Size = Vector3.new(b[4], b[5], b[6])
		p.CFrame = CFrame.new(Oczy.punkt(b[1], s * 150 + b[2], b[3]))
		p.Parent = oko
	end
	local ile = 0
	for _, k in oko.ozdoby.tluszcz:GetDescendants() do
		if k:IsA("BasePart") and k.CanCollide then
			local d = k.Position - Oczy.punkt(120, s * 150, 0)
			if math.abs(d.X) < 14 and math.abs(d.Z) < 14 and d.Y < 22 then k.CanCollide = false ile += 1 end
		end
	end
	table.insert(o, "kulki przy drzwiach bez kolizji: " .. ile)
end
return table.concat(o, "\n")
