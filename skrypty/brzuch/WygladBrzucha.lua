-- Wyglad brzucha jak na zdjeciu anatomicznym. Uruchamiane w Studio (Edit) po BudowaBrzucha. Zmienia tylko wyglad, mozna powtarzac.
local V, rgb = Vector3.new, Color3.fromRGB
local los = Random.new(11)
local brzuch = workspace.Brzuch
local TEKSTURA = "rbxassetid://12032335024"
-- s: srodek, r: promien, sc: sciana, fa: falda, po: podloga, sw: swiatlo, moc: jasnosc
local POKOJE = {
	["01 wpust"] = { s = V(10, -308, 88), r = 27, sc = rgb(214, 150, 134), fa = rgb(238, 186, 170), po = rgb(206, 140, 126), sw = rgb(255, 236, 222), moc = 0.8 },
	["02 dno zoladka"] = { s = V(0, -310, 168), r = 47, sc = rgb(186, 92, 96), fa = rgb(226, 146, 142), po = rgb(196, 112, 110), sw = rgb(255, 232, 224), moc = 0.9 },
	["03 gruczoly"] = { s = V(0, -316, 8), r = 42, sc = rgb(204, 142, 108), fa = rgb(232, 180, 146), po = rgb(196, 134, 106), sw = rgb(255, 234, 208), moc = 0.8 },
	["04 trzon"] = { s = V(120, -326, 88), r = 56, sc = rgb(172, 72, 74), fa = rgb(222, 134, 126), po = rgb(190, 104, 98), sw = rgb(255, 232, 220), moc = 0.9 },
	["05 jezioro kwasu"] = { s = V(120, -330, 193), r = 42, sc = rgb(198, 150, 98), fa = rgb(228, 190, 138), po = rgb(202, 156, 112), sw = rgb(250, 240, 200), moc = 0.75 },
	["06 labirynt fald"] = { s = V(120, -330, -17), r = 42, sc = rgb(150, 52, 60), fa = rgb(212, 112, 112), po = rgb(168, 78, 80), sw = rgb(255, 230, 222), moc = 0.85 },
	["07 przedodzwiernik"] = { s = V(235, -342, 88), r = 42, sc = rgb(196, 110, 92), fa = rgb(230, 160, 136), po = rgb(200, 124, 104), sw = rgb(255, 234, 216), moc = 0.8 },
	["08 dolki"] = { s = V(235, -346, 183), r = 32, sc = rgb(214, 138, 122), fa = rgb(238, 176, 158), po = rgb(208, 134, 120), sw = rgb(255, 236, 226), moc = 0.7 },
	["09 wrzod"] = { s = V(235, -344, -7), r = 37, sc = rgb(112, 46, 44), fa = rgb(160, 80, 72), po = rgb(132, 62, 56), sw = rgb(255, 216, 196), moc = 0.9 },
	["10 odzwiernik"] = { s = V(310, -347, 88), r = 26, sc = rgb(206, 146, 116), fa = rgb(232, 180, 150), po = rgb(200, 138, 114), sw = rgb(255, 234, 216), moc = 0.75 },
}
local PRZEJSCIA = { -- srodek, os, spadek, dlugosc
	{ V(50, -314, 88), Vector3.xAxis, 26, 58 }, { V(10, -314, 118), Vector3.zAxis, 13, 28 }, { V(10, -314, 58), -Vector3.zAxis, 13, 28 },
	{ V(50, -327, 190), Vector3.xAxis, 13, 28 }, { V(50, -327, -12), Vector3.xAxis, 13, 28 },
	{ V(120, -340, 148), Vector3.zAxis, 0, 0 }, { V(120, -340, 28), -Vector3.zAxis, 0, 0 },
	{ V(190, -340, 88), Vector3.xAxis, 12, 28 }, { V(190, -340, 188), Vector3.xAxis, 12, 28 }, { V(190, -340, -12), Vector3.xAxis, 12, 28 },
	{ V(240, -352, 138), Vector3.zAxis, 0, 0 }, { V(240, -352, 38), -Vector3.zAxis, 0, 0 }, { V(280, -352, 88), Vector3.xAxis, 0, 0 },
	{ V(-24, -314.5, 88), Vector3.xAxis, 0, 0 },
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
local function gladka(p, kolor) -- mokra, gladka tkanka
	p.Material, p.MaterialVariant, p.Color, p.Reflectance = Enum.Material.SmoothPlastic, "", kolor, 0.02
end
local function rysunek(p, przezr, kafel) -- tekstura ciala jako delikatny rysunek naczyn
	for _, c in p:GetChildren() do if c:IsA("Texture") then c:Destroy() end end
	for _, f in Enum.NormalId:GetEnumItems() do
		local t = Instance.new("Texture")
		t.Texture, t.Face, t.Transparency, t.StudsPerTileU, t.StudsPerTileV = TEKSTURA, f, przezr, kafel, kafel
		t.Parent = p
	end
end
local function walek(a, b, ra, kolor, rodzic) -- kawalek miekkiego walka: walec i kulka na zgieciu
	local function cz(ksztalt, rozmiar, cf)
		local p = Instance.new("Part")
		p.Shape, p.Size, p.CFrame, p.Anchored = ksztalt, rozmiar, cf, true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		gladka(p, kolor)
		p.Name = "falda"
		p.Parent = rodzic
	end
	if (b - a).Magnitude > 0.2 then
		cz(Enum.PartType.Cylinder, V((b - a).Magnitude, ra * 2, ra * 2), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0))
	end
	cz(Enum.PartType.Ball, Vector3.one * ra * 2, CFrame.new(b))
end

local ile = 0
for nazwa, P in POKOJE do
	local m = brzuch[nazwa]
	gladka(m.sciana, P.sc) rysunek(m.sciana, 0.72, 12)
	gladka(m.podloga, P.po) rysunek(m.podloga, 0.72, 12)
	for _, k in m.kulki:GetChildren() do
		if k.Name == "Kulka" or k.Name == "wyspa" or k.Name == "brzeg" or k.Name == "Sciana w nosie" then gladka(k, P.po:Lerp(P.fa, los:NextNumber(0.3, 0.8))) end
	end
	for _, l in m.swiatlo:GetDescendants() do if l:IsA("PointLight") then l.Color, l.Brightness = P.sw, P.moc end end
	m.faldy:Destroy()
	local faldy = Instance.new("Model")
	faldy.Name = "faldy"
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { m.sciana }
	local dol = m.podloga.Position.Y + m.podloga.Size.Y / 2
	local od = -math.asin(math.clamp((P.s.Y - dol) / P.r, 0, 1)) * 0.95
	local paski = math.floor(P.r * 0.42)
	local KROKI = 9
	for i = 1, paski do
		local faza, czest, ampl = los:NextNumber(0, 6.28), los:NextNumber(3.5, 5.5), los:NextNumber(0.25, 0.5) * 6.28 / paski
		local gruby = (P.r * 0.045 + 0.9) * los:NextNumber(0.75, 1.2)
		local kolor = P.fa:Lerp(P.sc, los:NextNumber(0, 0.4))
		local koniec = if i % 2 == 0 then los:NextNumber(0.5, 0.8) else los:NextNumber(1.15, 1.35)
		local poprz
		for k = 0, KROKI do
			local el = od + (koniec - od) * k / KROKI
			local az = i / paski * 6.28 + math.sin(el * czest + faza) * ampl
			local h = workspace:Raycast(P.s, V(math.cos(az) * math.cos(el), math.sin(el), math.sin(az) * math.cos(el)) * 200, rp)
			local ra = gruby * (0.55 + 0.45 * math.sin(math.pi * math.clamp(k / KROKI, 0.12, 0.88)))
			local p = h and h.Position + (P.s - h.Position).Unit * ra * 0.1
			if p and luz(p) > 11 + ra then
				if poprz and (p - poprz).Magnitude < P.r * 0.6 then walek(poprz, p, ra, kolor, faldy) else walek(p, p, ra, kolor, faldy) end
				poprz = p
			else
				poprz = nil
			end
		end
	end
	-- niskie waleczki na podlodze, wystaja ok. 0,5 studa
	if nazwa ~= "05 jezioro kwasu" and nazwa ~= "09 wrzod" then
		for i = 1, math.floor(P.r / 4) do
			local kat, x, z = los:NextNumber(0, 6.28), los:NextNumber(-0.8, 0.8) * P.r, los:NextNumber(-0.8, 0.8) * P.r
			local poprz
			for k = 0, 7 do
				kat += los:NextNumber(-0.5, 0.5)
				x += math.cos(kat) * 4 z += math.sin(kat) * 4
				local p = V(P.s.X + x, dol - 1.7, P.s.Z + z)
				local wolne = luz(p + V(0, 6, 0)) > 11 and not workspace:Raycast(p + V(0, 3, 0), P.s - p - V(0, 3, 0), rp)
				if wolne then walek(poprz or p, p, 2.2, P.po:Lerp(P.fa, 0.45), faldy) end
				poprz = if wolne then p else nil
			end
		end
	end
	faldy.Parent = m
	ile += #faldy:GetChildren()
	task.wait()
end

-- wience: z koralikow robi sie gladka warga
local pr = brzuch.przejscia
local stare = pr:FindFirstChild("wargi")
if stare then stare:Destroy() end
local wargi = Instance.new("Model")
wargi.Name = "wargi"
local WARGA = rgb(224, 142, 128)
local poprz
for _, k in pr:GetChildren() do
	if k.Name == "wieniec" then
		k.Transparency = 1 -- zostaje jako znacznik
		if poprz and (k.Position - poprz.Position).Magnitude < 7 then walek(poprz.Position, k.Position, 1.7, WARGA, wargi) end
		poprz = k
	elseif k.Name == "rampa" or k.Name == "prog" then
		gladka(k, rgb(206, 128, 116)) rysunek(k, 0.72, 12)
	end
end
wargi.Parent = pr
ile += #wargi:GetChildren()
for _, k in brzuch["10 odzwiernik"].kulki:GetChildren() do if k.Name == "zwieracz" then gladka(k, rgb(206, 104, 96):Lerp(rgb(230, 156, 136), los:NextNumber())) end end
for _, k in brzuch["03 gruczoly"].kulki:GetChildren() do if k.Name == "gruczol" then gladka(k, rgb(232, 196, 140):Lerp(rgb(226, 160, 130), los:NextNumber())) end end
for _, k in brzuch["09 wrzod"].kulki:GetChildren() do
	if k.Name == "Kulka" then gladka(k, rgb(206, 160, 116):Lerp(rgb(170, 84, 72), los:NextNumber())) end
	if k.Name == "zar" then k.Material, k.Color, k.Transparency = Enum.Material.Glass, rgb(120, 14, 14), 0.1 end
end
for _, k in brzuch["05 jezioro kwasu"].kulki:GetChildren() do if k.Name == "kwas" then k.Material, k.Color, k.Transparency = Enum.Material.Glass, rgb(186, 190, 70), 0.25 end end
return ile
