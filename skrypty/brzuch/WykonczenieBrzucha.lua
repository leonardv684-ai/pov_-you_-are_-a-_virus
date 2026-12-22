-- CZESC 1: kolory i struzki. CZESC 2: garby i krater. Uruchamiane raz, po FaldyBrzucha.
do
-- Poprawki kolorow i struzek, uruchamiane po FaldyBrzucha (raz po kazdym jego uruchomieniu)
local rgb = Color3.fromRGB
local los = Random.new(4)
local brzuch = workspace.Brzuch
local KOLORY = { -- falda jasna, falda ciemna
	["01 wpust"] = { rgb(208, 108, 98), rgb(186, 88, 82) }, ["03 gruczoly"] = { rgb(210, 112, 88), rgb(186, 86, 70) },
	["05 jezioro kwasu"] = { rgb(206, 106, 84), rgb(176, 80, 64) }, ["10 odzwiernik"] = { rgb(208, 108, 90), rgb(180, 82, 70) },
}
for nazwa, k in KOLORY do
	for _, f in brzuch[nazwa].faldy:GetChildren() do f.Color = k[1]:Lerp(k[2], los:NextNumber(0, 0.35)) end
end
for _, k in brzuch["05 jezioro kwasu"].kulki:GetChildren() do
	if k.Name == "brzeg" or k.Name == "wyspa" then k.Color = rgb(198, 112, 82):Lerp(rgb(178, 104, 62), los:NextNumber()) end
	if k.Name == "kwas" then k.Transparency = 0.04 end
end
for _, m in brzuch.kwasy:GetChildren() do
	for _, d in m:GetChildren() do
		if d.Name == "struzka" then
			local pod, naj = nil, 9
			for _, p in brzuch:GetChildren() do
				local f = p:FindFirstChild("podloga")
				if f then
					local w = f.CFrame:PointToObjectSpace(d.Position)
					if math.abs(w.X) < f.Size.X / 2 and math.abs(w.Z) < f.Size.Z / 2 then pod = f end
				end
			end
			local dol = pod.Position.Y + pod.Size.Y / 2
			local ra = d.Size.Z / 2
			d.Color = d.Color:Lerp(rgb(150, 110, 30), 0.25)
			d.Transparency = 0.05
			if d.Position.Y < dol + 0.1 then d.Position = Vector3.new(d.Position.X, dol - ra + 0.18, d.Position.Z) end -- na podlodze plaska struga
		elseif d.Name == "kwas" then d.Transparency = 0.06 end
	end
end
end

-- Wykonczenie brzucha: garby w kolorze podlogi, bez kulek na koncu struzek, kwas wypelnia krater. Uruchamiane jako ostatnie.
local brzuch = workspace.Brzuch
local los = Random.new(8)
local garby, kulki = 0, 0
for _, m in brzuch:GetChildren() do
	local pod, k = m:FindFirstChild("podloga"), m:FindFirstChild("kulki")
	if pod and k then
		local dol = pod.Position.Y + pod.Size.Y / 2
		for _, g in k:GetChildren() do
			-- tylko plaskie garby zatopione w podlodze
			if g:IsA("BasePart") and g.Name == "Kulka" and g.Position.Y < dol and g.Position.Y + g.Size.Y / 2 < dol + 2.5 and m.Name ~= "05 jezioro kwasu" and m.Name ~= "09 wrzod" then
				g.Material = Enum.Material.Leather
				g.Color = pod.Color:Lerp(Color3.fromRGB(170, 70, 66), los:NextNumber(0.45, 0.7))
				garby += 1
			end
		end
	end
end
for _, m in brzuch.kwasy:GetChildren() do
	for _, d in m:GetChildren() do
		if d.Name == "struzka" and d.Shape == Enum.PartType.Ball then
			for _, p in m:GetChildren() do
				if p.Name == "kwas" and (Vector3.new(p.Position.X, 0, p.Position.Z) - Vector3.new(d.Position.X, 0, d.Position.Z)).Magnitude < p.Size.Z / 2 then d:Destroy() kulki += 1 break end
			end
		end
	end
end
local zar = brzuch["09 wrzod"].kulki.zar
zar.Size = Vector3.new(zar.Size.X, 24, 24)
zar.Color = Color3.fromRGB(150, 92, 34)

-- kontrola: miejsca odrodzenia i dziury w podlogach
local Dane = require(game.ReplicatedStorage.PlucaDane:Clone())
local o = { garby .. " garbow, " .. kulki .. " kulek, zar " .. tostring(zar.Position) }
local rp = RaycastParams.new()
rp.RespectCanCollide = true
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { brzuch }
for i, P in Dane.BRZUCH do
	local h = workspace:Raycast(P.odrodzenie, Vector3.new(0, -20, 0), rp)
	local op = OverlapParams.new()
	op.RespectCanCollide = true
	local zaj = 0
	for _, p in workspace:GetPartBoundsInRadius(P.odrodzenie, 2, op) do if p.Name ~= "sciana" then zaj += 1 end end
	table.insert(o, i .. ": podloga " .. (h and math.round(h.Distance * 10) / 10 .. " " .. h.Instance.Name or "BRAK") .. " zajete " .. zaj)
end
local n = 0
for _, d in brzuch:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
table.insert(o, "czesci " .. n)
return table.concat(o, "\n")
