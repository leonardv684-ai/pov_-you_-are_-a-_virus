-- Kwasy zoladkowe: sam model, bez dzialania. Uruchamiane w Studio (Edit) raz, po WygladBrzucha. Wycina niecki w podlogach.
local V, rgb = Vector3.new, Color3.fromRGB
local los = Random.new(5)
local brzuch = workspace.Brzuch
assert(not brzuch:FindFirstChild("kwasy"), "Kwasy juz sa. Najpierw zbuduj brzuch od nowa.")
local ZOLTY, BURSZTYN, ZIELONY, MLECZNY = rgb(196, 198, 62), rgb(206, 140, 40), rgb(120, 150, 48), rgb(222, 212, 150)
local KWASY = { -- pokoj, x, z, promien, kolor, srodek sciany do struzki (kat w stopniach) albo nil
	{ "02 dno zoladka", -18, 180, 12, MLECZNY, 150 }, { "03 gruczoly", -17, 2, 11, BURSZTYN, 190 },
	{ "04 trzon", 88, 122, 13, ZOLTY, 130 }, { "04 trzon", 152, 58, 13, ZIELONY, 315 }, { "04 trzon", 156, 119, 9, BURSZTYN, 42 },
	{ "06 labirynt fald", 74, -36, 6, ZIELONY, nil }, { "07 przedodzwiernik", 211, 114, 8, ZOLTY, 132 },
	{ "07 przedodzwiernik", 260, 63, 9, MLECZNY, 315 }, { "08 dolki", 247, 186, 7, BURSZTYN, nil }, { "10 odzwiernik", 311, 104, 6, ZOLTY, nil },
}
local model = Instance.new("Model")
model.Name = "kwasy"
model.Parent = brzuch
local function cz(ksztalt, rozmiar, cf, kolor, nazwa)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Anchored, p.Color, p.Name = ksztalt, rozmiar, cf, true, kolor, nazwa
	p.Material, p.Reflectance = Enum.Material.SmoothPlastic, 0.02
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	return p
end
local LEZY = CFrame.Angles(0, 0, math.pi / 2)
local function babelki(rodzic, x, y, z, r, kolor)
	for _ = 1, math.floor(r * 0.9) do
		local k, o = los:NextNumber(0, 6.28), math.sqrt(los:NextNumber()) * r * 0.75
		local b = cz(Enum.PartType.Ball, Vector3.one * los:NextNumber(0.5, 1.7), CFrame.new(x + math.cos(k) * o, y, z + math.sin(k) * o), kolor:Lerp(Color3.new(1, 1, 1), 0.35), "babel")
		b.Material, b.Transparency = Enum.Material.Glass, 0.35
		b.Parent = rodzic
	end
	-- powolne babelki i lekka para
	local zrodlo = cz(Enum.PartType.Block, V(r * 1.1, 0.2, r * 1.1), CFrame.new(x, y, z), kolor, "para")
	zrodlo.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Color, e.LightEmission, e.LightInfluence = ColorSequence.new(kolor:Lerp(Color3.new(1, 1, 1), 0.5)), 0, 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.45) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.8, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(8, 8)
	e.Speed, e.Lifetime, e.Rate = NumberRange.new(0.8, 2), NumberRange.new(1.5, 3), r * 0.6
	e.Parent = zrodlo
	zrodlo.Parent = rodzic
end
local SRODKI = { ["02 dno zoladka"] = V(0, -310, 168), ["03 gruczoly"] = V(0, -316, 8), ["04 trzon"] = V(120, -326, 88), ["05 jezioro kwasu"] = V(120, -330, 193), ["07 przedodzwiernik"] = V(235, -342, 88) }
local function struzka(rodzic, pokoj, kat, cel, y, kolor)
	local s, rp = SRODKI[pokoj], RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { brzuch[pokoj].sciana }
	local punkty, faza = {}, los:NextNumber(0, 6)
	for k = 0, 10 do
		local el = 0.55 + (-math.asin(math.min((s.Y - y) / 45, 0.9)) - 0.55) * k / 10
		local az = math.rad(kat) + math.sin(k * 0.9 + faza) * 0.05
		local h = workspace:Raycast(s, V(math.cos(az) * math.cos(el), math.sin(el), math.sin(az) * math.cos(el)) * 200, rp)
		if h and h.Position.Y > y then table.insert(punkty, h.Position + (s - h.Position).Unit * 2.2) end -- przed faldami
	end
	if #punkty < 2 then return end
	local ost = punkty[#punkty]
	for k = 1, 5 do
		local p = V(ost.X, y + 0.05, ost.Z):Lerp(V(cel.X, y + 0.05, cel.Z), k / 5)
		table.insert(punkty, p + V(los:NextNumber(-0.8, 0.8), 0, los:NextNumber(-0.8, 0.8)))
	end
	for i = 2, #punkty do
		local a, b = punkty[i - 1], punkty[i]
		local ra = 0.45 + 0.5 * i / #punkty
		if (b - a).Magnitude > 0.1 then
			cz(Enum.PartType.Cylinder, V((b - a).Magnitude, ra * 2, ra * 2), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0), kolor, "struzka").Parent = rodzic
		end
		cz(Enum.PartType.Ball, Vector3.one * ra * (if i == 2 then 3 else 2), CFrame.new(b), kolor, "struzka").Parent = rodzic
	end
end

local noze, kaluze = {}, {}
for nr, K in KWASY do
	local pokoj, x, z, r, kolor, kat = table.unpack(K, 1, 6)
	local pod = brzuch[pokoj].podloga
	local dol = pod.Position.Y + pod.Size.Y / 2
	local m = Instance.new("Model")
	m.Name = ("kwas %02d (%s)"):format(nr, pokoj)
	-- nieregularny brzeg: jedna duza niecka i dwie mniejsze z boku
	local kola, kier = { { x, z, r } }, los:NextNumber(0, 6.28)
	for i = 0, 1 do
		local k = kier + i * 2.4
		table.insert(kola, { x + math.cos(k) * r * 0.55, z + math.sin(k) * r * 0.55, r * 0.62 })
	end
	noze[pokoj] = noze[pokoj] or {}
	local krazki = {}
	for i, k in kola do
		local g = k[3] * 0.28
		local R = (k[3] ^ 2 + g ^ 2) / (2 * g)
		table.insert(noze[pokoj], cz(Enum.PartType.Ball, Vector3.one * R * 2, CFrame.new(k[1], dol - g + R, k[2]), kolor, "noz"))
		local d = cz(Enum.PartType.Cylinder, V(0.4, k[3] * 2, k[3] * 2), CFrame.new(k[1], dol - 0.7, k[2]) * LEZY, kolor, "kwas")
		d.Parent = workspace
		table.insert(krazki, d)
	end
	local pierwszy = table.remove(krazki, 1)
	local tafla = pierwszy:UnionAsync(krazki)
	pierwszy:Destroy()
	for _, d in krazki do d:Destroy() end
	tafla.Name, tafla.UsePartColor, tafla.Color, tafla.Anchored = "kwas", true, kolor, true
	tafla.Material, tafla.Transparency = Enum.Material.Glass, 0.2
	tafla.CanCollide, tafla.CanTouch, tafla.CanQuery, tafla.CastShadow = false, false, false, false
	tafla.Parent = m
	-- sprzata garby i waleczki, ktore weszlyby w kwas
	for _, g in { brzuch[pokoj].kulki, brzuch[pokoj].faldy } do
		for _, c in g:GetChildren() do
			if (c.Name == "Kulka" or c.Name == "falda") and c.Position.Y < dol + 0.5 and V(c.Position.X - x, 0, c.Position.Z - z).Magnitude < r * 1.2 + 6 then c:Destroy() end
		end
	end
	-- miekki brzeg z kulek
	for i = 1, math.floor(r * 2.6) do
		local a = i / math.floor(r * 2.6) * 6.28
		local kr = V(math.cos(a), 0, math.sin(a))
		local o = 0
		for _, k in kola do -- najdalszy punkt brzegu w tym kierunku
			local c = V(k[1] - x, 0, k[2] - z)
			local t = c:Dot(kr)
			local w = k[3] ^ 2 - (c - kr * t).Magnitude ^ 2
			if w > 0 then o = math.max(o, t + math.sqrt(w)) end
		end
		local rk = los:NextNumber(2, 3)
		local b = cz(Enum.PartType.Ball, Vector3.one * rk * 2, CFrame.new(x + kr.X * o, dol - rk + los:NextNumber(0.35, 0.7), z + kr.Z * o), pod.Color:Lerp(kolor, los:NextNumber(0.1, 0.35)), "brzeg")
		b.CanCollide, b.CanQuery = true, true
		b.Parent = m
	end
	babelki(m, x, dol - 0.5, z, r, kolor)
	if kat then struzka(m, pokoj, kat, V(x, 0, z), dol, kolor) end
	m.Parent = model
	task.wait()
end
for pokoj, lista in noze do
	local pod = brzuch[pokoj].podloga
	for _, n in lista do n.Parent = workspace end
	local u = pod:SubtractAsync(lista, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise)
	for _, n in lista do n:Destroy() end
	u.Name, u.UsePartColor, u.Color, u.Anchored = "podloga", true, pod.Color, true
	u.Material, u.Reflectance, u.CustomPhysicalProperties = Enum.Material.SmoothPlastic, 0.02, pod.CustomPhysicalProperties
	for _, c in u:GetChildren() do c:Destroy() end
	for _, t in pod:GetChildren() do if t:IsA("Texture") then t:Clone().Parent = u end end
	u.Parent = pod.Parent
	pod:Destroy()
	task.wait()
end
-- glowne jezioro: babelki i trzy struzki. Krater we wrzodzie: ciemny kwas
local jez = Instance.new("Model")
jez.Name = "kwas glowne jezioro"
babelki(jez, 135, -346.6, 193, 24, ZOLTY)
for _, k in { 35, 90, 140 } do struzka(jez, "05 jezioro kwasu", k, V(135 + math.cos(math.rad(k)) * 20, 0, 193 + math.sin(math.rad(k)) * 20), -346, ZOLTY) end
jez.Parent = model
local zar = brzuch["09 wrzod"].kulki.zar
zar.Color, zar.Material, zar.Transparency = rgb(140, 84, 24), Enum.Material.Glass, 0.15
local wr = Instance.new("Model")
wr.Name = "kwas we wrzodzie"
babelki(wr, 240, -360.2, -7, 7, BURSZTYN)
wr.Parent = model
-- sprawdzenie: podloga bez dziur, brzeg jest nad kwasem
local rp = RaycastParams.new()
rp.FilterType, rp.FilterDescendantsInstances, rp.RespectCanCollide = Enum.RaycastFilterType.Include, { brzuch }, true
local dziury = 0
for _, K in KWASY do
	local p = brzuch[K[1]].podloga
	for i = 1, 60 do
		local a, o = los:NextNumber(0, 6.28), los:NextNumber(0, K[4] * 1.3)
		if not workspace:Raycast(V(K[2] + math.cos(a) * o, p.Position.Y + 12, K[3] + math.sin(a) * o), V(0, -30, 0), rp) then dziury += 1 end
	end
end
return #model:GetDescendants() .. " obiektow, dziury " .. dziury
