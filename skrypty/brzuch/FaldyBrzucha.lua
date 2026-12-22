-- Faldy i struzki, wersja 2. Uruchamiane w Studio (Edit) po WygladBrzucha i KwasyBrzucha, mozna powtarzac.
-- Szerokie, wtopione w sciane faldy ze skorzastym rysunkiem, ciemniejsze kolory, kwas bez odbic nieba.
local V, rgb = Vector3.new, Color3.fromRGB
local los = Random.new(21)
local brzuch = workspace.Brzuch
local POKOJE = { -- srodek, promien, kolor fald, jasnosc swiatel
	["01 wpust"] = { V(10, -308, 88), 27, rgb(204, 118, 104), 0.45 }, ["02 dno zoladka"] = { V(0, -310, 168), 47, rgb(196, 92, 92), 0.5 },
	["03 gruczoly"] = { V(0, -316, 8), 42, rgb(206, 130, 92), 0.42 }, ["04 trzon"] = { V(120, -326, 88), 56, rgb(192, 82, 80), 0.5 },
	["05 jezioro kwasu"] = { V(120, -330, 193), 42, rgb(200, 138, 82), 0.42 }, ["06 labirynt fald"] = { V(120, -330, -17), 42, rgb(182, 66, 72), 0.5 },
	["07 przedodzwiernik"] = { V(235, -342, 88), 42, rgb(202, 108, 82), 0.45 }, ["08 dolki"] = { V(235, -346, 183), 32, rgb(212, 122, 108), 0.4 },
	["09 wrzod"] = { V(235, -344, -7), 37, rgb(136, 52, 46), 0.55 }, ["10 odzwiernik"] = { V(310, -347, 88), 26, rgb(206, 126, 96), 0.42 },
}
local PRZEJSCIA = {
	{ V(50, -314, 88), Vector3.xAxis, 26, 58 }, { V(10, -314, 118), Vector3.zAxis, 13, 28 }, { V(10, -314, 58), -Vector3.zAxis, 13, 28 },
	{ V(50, -327, 190), Vector3.xAxis, 13, 28 }, { V(50, -327, -12), Vector3.xAxis, 13, 28 },
	{ V(120, -340, 148), Vector3.zAxis, 0, 0 }, { V(120, -340, 28), -Vector3.zAxis, 0, 0 },
	{ V(190, -340, 88), Vector3.xAxis, 12, 28 }, { V(190, -340, 188), Vector3.xAxis, 12, 28 }, { V(190, -340, -12), Vector3.xAxis, 12, 28 },
	{ V(240, -352, 138), Vector3.zAxis, 0, 0 }, { V(240, -352, 38), -Vector3.zAxis, 0, 0 }, { V(280, -352, 88), Vector3.xAxis, 0, 0 }, { V(-24, -314.5, 88), Vector3.xAxis, 0, 0 },
}
local function luz(p)
	local naj = math.huge
	for _, t in PRZEJSCIA do
		local a, b = t[1] - t[2] * 14, t[1] + t[2] * (t[4] + 14) - V(0, t[3], 0)
		local d = b - a
		naj = math.min(naj, (p - a - d * math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1)).Magnitude)
	end
	return naj
end
local function walek(a, b, ra, kolor, mat, nazwa, rodzic)
	local function cz(ksztalt, rozmiar, cf)
		local p = Instance.new("Part")
		p.Shape, p.Size, p.CFrame, p.Anchored, p.Color, p.Material, p.Name = ksztalt, rozmiar, cf, true, kolor, mat, nazwa
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, true, false
		p.Parent = rodzic
	end
	if (b - a).Magnitude > 0.2 then
		cz(Enum.PartType.Cylinder, V((b - a).Magnitude, ra * 2, ra * 2), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0))
	end
	cz(Enum.PartType.Ball, Vector3.one * ra * 2, CFrame.new(b))
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local function promien(s, az, el) return workspace:Raycast(s, V(math.cos(az) * math.cos(el), math.sin(el), math.sin(az) * math.cos(el)) * 200, rp) end

for nazwa, P in POKOJE do
	local s, r, kolor, moc = table.unpack(P)
	local m = brzuch[nazwa]
	m.faldy:Destroy()
	local faldy = Instance.new("Model")
	faldy.Name = "faldy"
	rp.FilterDescendantsInstances = { m.sciana }
	for _, l in m.swiatlo:GetDescendants() do if l:IsA("PointLight") then l.Brightness = moc end end
	for _, c in { m.sciana, m.podloga } do
		for _, t in c:GetChildren() do if t:IsA("Texture") then t.Transparency = 0.5 end end
	end
	local dol = m.podloga.Position.Y + m.podloga.Size.Y / 2
	local od = -math.asin(math.clamp((s.Y - dol) / r, 0, 1)) * 1.02
	local paski, KROKI = math.floor(r * 0.5), 10
	for i = 1, paski do
		local faza, czest, ampl = los:NextNumber(0, 6.28), los:NextNumber(3.5, 6), los:NextNumber(0.3, 0.6) * 6.28 / paski
		local gruby = (r * 0.055 + 1.2) * los:NextNumber(0.8, 1.2)
		local kol = kolor:Lerp(m.sciana.Color, los:NextNumber(0, 0.5))
		local koniec = if i % 2 == 0 then los:NextNumber(0.55, 0.85) else los:NextNumber(1.2, 1.4)
		local poprz
		for k = 0, KROKI do
			local el = od + (koniec - od) * k / KROKI
			local h = promien(s, i / paski * 6.28 + math.sin(el * czest + faza) * ampl, el)
			local gora = math.clamp((KROKI - k) / 3, 0, 1) -- gorny koniec zanurza sie w scianie
			local ra = gruby * (1 - 0.35 * math.max(math.sin(el), 0))
			local p = h and h.Position - (s - h.Position).Unit * ra * (0.95 - 0.55 * gora)
			if p and luz(h.Position) > 10.5 + ra then
				if poprz and (p - poprz).Magnitude < r * 0.6 then walek(poprz, p, ra, kol, Enum.Material.Leather, "falda", faldy) else walek(p, p, ra, kol, Enum.Material.Leather, "falda", faldy) end
				poprz = p
			else
				poprz = nil
			end
		end
	end
	faldy.Parent = m
	task.wait()
end
for _, k in brzuch.przejscia.wargi:GetChildren() do k.Material, k.Color = Enum.Material.Leather, rgb(196, 98, 86) end
for _, d in brzuch.przejscia:GetChildren() do if d:IsA("WedgePart") then for _, t in d:GetChildren() do t.Transparency = 0.5 end end end
for _, n in { "03 gruczoly", "04 trzon", "05 jezioro kwasu", "06 labirynt fald", "09 wrzod", "10 odzwiernik" } do
	for _, k in brzuch[n].kulki:GetChildren() do if k.Name ~= "kwas" and k.Name ~= "zar" and k.Name ~= "babel" then k.Material = Enum.Material.Leather end end
end
for _, k in brzuch["06 labirynt fald"].kulki:GetChildren() do if k.Name == "Sciana w nosie" then k.Color = rgb(186, 72, 76):Lerp(rgb(160, 52, 60), los:NextNumber()) end end

-- kwas: gesty plyn w kolorze, bez odbic nieba
local plyny = { brzuch["05 jezioro kwasu"].kulki.kwas, brzuch["09 wrzod"].kulki.zar }
for _, d in brzuch.kwasy:GetDescendants() do
	if d.Name == "kwas" and d:IsA("BasePart") then table.insert(plyny, d) end
	if d.Name == "babel" then d.Material, d.Transparency = Enum.Material.SmoothPlastic, 0.35 end
	if d.Name == "brzeg" then d.Material = Enum.Material.Leather d.Color = d.Color:Lerp(rgb(150, 70, 50), 0.45) end
	if d.Name == "struzka" then d:Destroy() end
end
for _, p in plyny do p.Material, p.Transparency, p.Reflectance = Enum.Material.SmoothPlastic, 0.12, 0.05 end
plyny[1].Color = rgb(176, 178, 48)

-- struzki splywaja po scianach i faldach
local STRUZKI = { -- pokoj, model kwasu, kat, kolor
	{ "02 dno zoladka", 150, V(-18, 0, 180) }, { "03 gruczoly", 190, V(-17, 0, 2) }, { "04 trzon", 130, V(88, 0, 122) }, { "04 trzon", 315, V(152, 0, 58) }, { "04 trzon", 42, V(156, 0, 119) },
	{ "07 przedodzwiernik", 132, V(211, 0, 114) }, { "07 przedodzwiernik", 315, V(260, 0, 63) },
	{ "05 jezioro kwasu", 35, V(151, 0, 204) }, { "05 jezioro kwasu", 90, V(135, 0, 213) }, { "05 jezioro kwasu", 140, V(120, 0, 206) },
}
for _, S in STRUZKI do
	local P, m = POKOJE[S[1]], brzuch[S[1]]
	local s, r, cel = P[1], P[2], S[3]
	local dol = m.podloga.Position.Y + m.podloga.Size.Y / 2
	local rodzic, tafla, naj = nil, nil, math.huge -- najblizszy kwas
	for _, p in plyny do
		local d = V(p.Position.X - cel.X, (p.Position.Y - dol) * 3, p.Position.Z - cel.Z).Magnitude
		if d < naj then naj, tafla = d, p end
	end
	rodzic = if tafla.Parent.Parent == brzuch.kwasy then tafla.Parent else brzuch.kwasy["kwas glowne jezioro"]
	rp.FilterDescendantsInstances = { m.sciana, m.faldy }
	local punkty, faza = {}, los:NextNumber(0, 6)
	local dno = -math.asin(math.clamp((s.Y - dol) / r, 0, 0.98))
	for k = 0, 16 do
		local h = promien(s, math.rad(S[2]) + math.sin(k * 0.6 + faza) * 0.05, 0.5 + (dno - 0.5) * k / 16)
		if h and h.Position.Y > dol then table.insert(punkty, h.Position) end
	end
	if #punkty < 2 then continue end
	local ost = punkty[#punkty]
	for k = 1, 6 do table.insert(punkty, V(ost.X, dol - 0.35, ost.Z):Lerp(V(cel.X, dol - 0.35, cel.Z), k / 6) + V(los:NextNumber(-0.7, 0.7), 0, los:NextNumber(-0.7, 0.7))) end
	for i = 2, #punkty do walek(punkty[i - 1], punkty[i], 0.55 + 0.6 * i / #punkty, tafla.Color, Enum.Material.SmoothPlastic, "struzka", rodzic) end
end
local n = 0
for _, d in brzuch:GetDescendants() do
	if d.Name == "falda" or d.Name == "struzka" then d.CanQuery = false end
	if d:IsA("BasePart") then n += 1 end
end
local c = workspace.CurrentCamera
c.CFrame = CFrame.lookAt(V(62, -312, 88), V(130, -332, 95))
task.wait(3)
return n
