-- Budowa levelu w jelitach "Poop Ride": modele, zatory i tunel na koncu. Uruchamiane w Studio (Edit) po WygladJelit, mozna powtarzac. To nie jest skrypt gry.
-- Tworzy ReplicatedStorage.JelitaWzory, NosWzory.jelitowy, BrzuchWzory.fasola, Workspace.JelitaLevel, Workspace.Jelita."24 wyjscie", JelitaStan i zdarzenia.
local V, rgb, E = Vector3.new, Color3.fromRGB, Enum
local RS = game.ReplicatedStorage
local los = Random.new(23)
local BRAZ, JASNY, CIEMNY = rgb(156, 96, 54), rgb(190, 126, 78), rgb(112, 64, 36)
local KUKURYDZA, GROSZEK, FASOLA, MARCHEW = rgb(255, 214, 60), rgb(120, 205, 70), rgb(190, 60, 50), rgb(255, 140, 40)

local function cz(rodzic, ksztalt, rozmiar, cf, kolor, nazwa)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color = ksztalt, rozmiar, cf, kolor
	p.Material, p.Anchored = E.Material.SmoothPlastic, true
	p.TopSurface, p.BottomSurface = E.SurfaceType.Smooth, E.SurfaceType.Smooth
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Name = nazwa or "czesc"
	p.Parent = rodzic
	return p
end
local function kula(rodzic, d, q, kolor, nazwa) return cz(rodzic, E.PartType.Ball, Vector3.one * d, CFrame.new(q), kolor, nazwa) end
local function pret(rodzic, d, a, b, kolor, nazwa)
	return cz(rodzic, E.PartType.Cylinder, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0), kolor, nazwa)
end
local function sklej(grupa, nazwa, jeden)
	local c = grupa:GetChildren()
	local pierwsza = table.remove(c, 1)
	grupa.Parent = workspace
	local u = pierwsza:UnionAsync(c, E.CollisionFidelity.Box, E.RenderFidelity.Automatic)
	grupa:Destroy()
	u.Name, u.UsePartColor, u.SmoothingAngle = nazwa, jeden ~= nil, 50
	if jeden then u.Color = jeden end
	u.Material, u.Anchored = E.Material.SmoothPlastic, true
	u.CanCollide, u.CanTouch, u.CanQuery, u.CastShadow = false, false, false, false
	return u
end

for _, x in { RS:FindFirstChild("JelitaWzory"), RS.NosWzory:FindFirstChild("jelitowy"), RS.BrzuchWzory:FindFirstChild("fasola"), workspace:FindFirstChild("JelitaLevel"), workspace.Jelita:FindFirstChild("24 wyjscie") } do x:Destroy() end
local wzory = Instance.new("Folder")
wzory.Name = "JelitaWzory"

----------------------------------------------------------------- kupa: smieszna, z kreskowki. Przod to -Z, (0,0,0) = 1 nad podloga
do
	local kupa = Instance.new("Model")
	kupa.Name = "Kupa"
	local baza = cz(kupa, E.PartType.Block, V(7, 1.6, 8), CFrame.new(), BRAZ, "baza")
	baza.Transparency = 1
	kupa.PrimaryPart = baza
	local spod = Instance.new("Model")
	cz(spod, E.PartType.Cylinder, V(1.5, 9, 9), CFrame.Angles(0, 0, math.pi / 2), BRAZ)
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		kula(spod, 2 + 0.25 * math.sin(a * 5), V(math.cos(a) * 4.5, -0.05, math.sin(a) * 4.5), BRAZ)
	end
	sklej(spod, "spod", BRAZ).Parent = kupa
	-- zakrecony czubek jak lody, rosnie razem z kupa (atrybut Rosnie)
	local S = V(0, 0.5, -1.5)
	local zwoj = Instance.new("Model")
	local n = 64
	for i = 0, n do
		local t = i / n
		local a, r = t * math.pi * 2 * 3.1, 1.75 * (1 - t) ^ 0.85
		kula(zwoj, 2 * (1 - t) + 0.45, S + V(math.cos(a) * r, 0.5 + t * 3.7, math.sin(a) * r), JASNY)
	end
	kula(zwoj, 3, S + V(0, 0.6, 0), JASNY)
	kula(zwoj, 2, S + V(0, 2, 0), JASNY)
	local gora = {}
	table.insert(gora, sklej(zwoj, "zwoj", JASNY))
	local function twarz(x, y, z) return S + V(x, y, -z) end
	for s = -1, 1, 2 do
		table.insert(gora, kula(kupa, 1.35, twarz(s * 0.72, 1.75, 2.05), Color3.new(1, 1, 1), "oko"))
		table.insert(gora, kula(kupa, 0.72, twarz(s * 0.66, 1.72, 2.5), rgb(30, 20, 20), "zrenica"))
		table.insert(gora, kula(kupa, 0.24, twarz(s * 0.66 + 0.14, 1.94, 2.8), Color3.new(1, 1, 1), "blysk"))
		table.insert(gora, kula(kupa, 0.8, twarz(s * 1.65, 0.85, 1.9), rgb(255, 150, 150), "policzek"))
	end
	local usta = Instance.new("Model")
	for i = -6, 6 do
		local k = i / 6
		kula(usta, 0.34 + 0.3 * math.sqrt(1 - k * k), twarz(k * 0.95, 0.62 + 0.32 * k * k, 2.62 - 0.35 * k * k), rgb(130, 25, 40))
	end
	table.insert(gora, sklej(usta, "usta", rgb(130, 25, 40)))
	table.insert(gora, kula(kupa, 0.55, twarz(0, 0.5, 2.82), rgb(255, 130, 150), "jezyk"))
	for i = 1, 14 do -- kukurydza i groszek
		local a, y = i * 2.4, 0.4 + (i % 5) * 0.55
		if math.sin(a) > -0.35 then
			table.insert(gora, kula(kupa, 0.55, S + V(math.cos(a) * (2.75 - y * 0.55), y, math.sin(a) * (2.75 - y * 0.55)), if i % 3 == 0 then GROSZEK elseif i % 3 == 1 then KUKURYDZA else MARCHEW, "resztka"))
		end
	end
	for _, c in gora do
		c.Parent = kupa
		c:SetAttribute("Rosnie", true)
	end
	kupa:SetAttribute("Srodek", S)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + 0.2
		kula(kupa, 0.6, V(math.cos(a) * 5.1, 0.45, math.sin(a) * 5.1), if i % 2 == 0 then KUKURYDZA else GROSZEK, "ziarno")
	end
	kupa.Parent = wzory
end

----------------------------------------------------------------- resztki i przeszkody (ok. 2,4 wysokosci, srodek w PrimaryPart)
local function wzor(nazwa, buduj)
	local m = Instance.new("Model")
	m.Name = nazwa
	buduj(m)
	m.PrimaryPart = m:GetChildren()[1]
	m.PrimaryPart.PivotOffset = m.PrimaryPart.CFrame:Inverse()
	m.Parent = wzory
	return m
end
local function ziarno(kolor, bok)
	return function(m)
		kula(m, 1.9, V(0, -0.15, 0), kolor)
		kula(m, 1.4, V(0, 0.65, 0), kolor)
		kula(m, 0.5, V(-0.4, 0.75, -0.55), Color3.new(1, 1, 1):Lerp(kolor, 0.3))
		if bok then kula(m, 0.7, V(0, -0.95, 0), rgb(255, 245, 210)) end
	end
end
wzor("kukurydza", ziarno(KUKURYDZA, true))
wzor("groszek", function(m)
	kula(m, 2.1, V(0, 0, 0), GROSZEK)
	kula(m, 0.55, V(-0.45, 0.6, -0.6), rgb(200, 245, 160))
end)
local function fasola(m)
	for i = -3, 3 do
		local k = i / 3
		kula(m, 1.5 - 0.3 * k * k, V(k * 0.95, -0.35 * k * k + 0.2, 0), FASOLA)
	end
	kula(m, 0.5, V(-0.4, 0.75, -0.45), rgb(245, 150, 135))
end
wzor("fasola", fasola)
wzor("marchew", function(m)
	for i = 0, 5 do cz(m, E.PartType.Cylinder, V(0.45, 1.7 - i * 0.26, 1.7 - i * 0.26), CFrame.new(0, 0.7 - i * 0.38, 0) * CFrame.Angles(0, 0, math.pi / 2), MARCHEW) end
	for i = -1, 1 do pret(m, 0.25, V(0, 0.9, 0), V(i * 0.5, 1.7, 0), GROSZEK) end
end)
wzor("klopsik", function(m)
	kula(m, 2.5, Vector3.zero, rgb(140, 74, 44))
	for i = 1, 9 do kula(m, 0.6, V(math.cos(i * 2.4) * 1, (i - 5) * 0.2, math.sin(i * 2.4) * 1), rgb(170, 96, 58)) end
end)
wzor("kropla", function(m)
	kula(m, 2.1, V(0, -0.3, 0), rgb(90, 180, 255))
	for i = 1, 4 do kula(m, 2 - i * 0.42, V(0, -0.3 + i * 0.45, 0), rgb(90, 180, 255)) end
	kula(m, 0.5, V(-0.4, 0.1, -0.75), Color3.new(1, 1, 1))
end)
wzor("zlota", function(m)
	ziarno(rgb(255, 205, 40), true)(m)
	for s = -1, 1, 2 do
		kula(m, 0.75, V(s * 0.38, 0.45, -0.72), Color3.new(1, 1, 1))
		kula(m, 0.38, V(s * 0.36, 0.45, -1), rgb(20, 15, 15))
		pret(m, 0.25, V(s * 0.4, -0.9, 0), V(s * 0.45, -1.5, 0), rgb(200, 130, 30))
	end
	local b = Instance.new("ParticleEmitter")
	b.Texture, b.Rate, b.Lifetime = "rbxasset://textures/particles/sparkles_main.dds", 14, NumberRange.new(0.6)
	b.Color, b.Size, b.Speed = ColorSequence.new(rgb(255, 230, 120)), NumberSequence.new(0.5, 0), NumberRange.new(2)
	b.Parent = m:GetChildren()[1]
end)
wzor("pestka", function(m) -- przeszkoda na trasie
	kula(m, 4, V(0, 0, 0), rgb(96, 88, 104))
	for i = 1, 14 do
		local y = 1 - 2 * (i - 0.5) / 14
		local r = math.sqrt(1 - y * y)
		local d = V(math.cos(i * 2.4) * r, y, math.sin(i * 2.4) * r)
		pret(m, 0.8, d * 1.7, d * 2.5, rgb(255, 90, 70))
		kula(m, 0.8, d * 2.5, rgb(255, 160, 80))
	end
end)
wzor("babelek", function(m)
	local b = kula(m, 4.4, Vector3.zero, rgb(150, 235, 90))
	b.Material, b.Transparency = E.Material.Glass, 0.35
	kula(m, 1, V(-0.9, 1.1, -1.1), Color3.new(1, 1, 1)).Transparency = 0.2
	for s = -1, 1, 2 do kula(m, 0.55, V(s * 0.6, 0.2, -1.95), rgb(30, 60, 20)) end
end)
wzor("laskotka", function(m)
	kula(m, 3.4, Vector3.zero, rgb(255, 130, 175))
	kula(m, 1.5, V(0, 1.2, 0), rgb(255, 185, 210))
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		pret(m, 0.25, V(math.cos(a) * 1.4, 0.6, math.sin(a) * 1.4), V(math.cos(a) * 2.3, 1.7, math.sin(a) * 2.3), rgb(255, 220, 90))
	end
end)
wzory.Parent = RS
do
	local f = Instance.new("Model")
	f.Name = "fasola"
	fasola(f)
	f:ScaleTo(1.9)
	f.PrimaryPart = f:GetChildren()[1]
	f.PrimaryPart.PivotOffset = f.PrimaryPart.CFrame:Inverse()
	f.Parent = RS.BrzuchWzory
end

----------------------------------------------------------------- wirus jelitowy: rozowo-zielona paleczka z rzeskami i wydetymi policzkami, puszcza gaz
do
	local g = {}
	for _, n in { "Cialo", "Wnetrze", "Rzeski", "Blask" } do g[n] = Instance.new("Model") end
	local BLONA, SRODEK, RZ = rgb(245, 120, 175), rgb(120, 210, 70), rgb(255, 190, 215)
	pret(g.Cialo, 4.4, V(0, -1.5, 0), V(0, 1.4, 0), BLONA)
	kula(g.Cialo, 4.4, V(0, -1.5, 0), BLONA)
	kula(g.Cialo, 4.4, V(0, 1.4, 0), BLONA)
	for i = 1, 22 do kula(g.Wnetrze, los:NextNumber(0.5, 1), V(los:NextNumber(-1.1, 1.1), los:NextNumber(-2.5, 1.6), los:NextNumber(-0.6, 1.2)), SRODEK) end
	for i = 0, 55 do
		local a, y = i * 2.39996, -3 + 5.6 * i / 55
		local r = if y < -1.5 then math.sqrt(math.max(4.84 - (y + 1.5) ^ 2, 0.1)) elseif y > 1.4 then math.sqrt(math.max(4.84 - (y - 1.4) ^ 2, 0.1)) else 2.2
		if not (math.sin(a) < -0.45 and y > -0.6) then
			local p, d = V(math.cos(a) * r, y, math.sin(a) * r), V(math.cos(a), 0.1, math.sin(a))
			pret(g.Rzeski, 0.22, p - d * 0.2, p + d * 0.9, RZ)
		end
	end
	for n = 1, 3 do -- ogonki
		local a = n / 3 * math.pi * 2
		local prev = V(math.cos(a) * 0.8, -3.4, math.sin(a) * 0.8)
		for j = 1, 7 do
			local t = j / 7
			local q = V(math.cos(a) * (0.8 + t), -3.4 - t * 1.6, math.sin(a) * 0.8 + t * 2.2 + math.sin(t * 8 + n) * 0.4)
			pret(g.Rzeski, 0.42 - 0.22 * t, prev, q, RZ)
			prev = q
		end
	end
	for s = -1, 1, 2 do
		kula(g.Wnetrze, 1.35, V(s * 0.85, 1.75, -1.75), Color3.new(1, 1, 1))
		kula(g.Wnetrze, 0.7, V(s * 0.78, 1.7, -2.2), rgb(25, 15, 20))
		pret(g.Wnetrze, 0.34, V(s * 0.3, 2.35, -2.15), V(s * 1.5, 2.85, -1.75), rgb(130, 30, 80))
		kula(g.Cialo, 1.7, V(s * 1.45, 0.45, -1.6), BLONA) -- wydete policzki
	end
	kula(g.Wnetrze, 0.9, V(0, 0.35, -2.05), rgb(90, 20, 45))
	kula(g.Blask, 0.6, V(0, 0.35, -2.35), rgb(170, 255, 80))
	for i = 1, 6 do kula(g.Blask, 0.35, V(math.cos(i * 1.05) * 2.25, -1.6 + (i % 3) * 0.6, math.abs(math.sin(i * 1.05)) * 2.2), rgb(170, 255, 80)) end
	local m = Instance.new("Model")
	m.Name = "jelitowy"
	for nazwa, grupa in g do
		local u = sklej(grupa, nazwa)
		if nazwa == "Blask" then u.Material = E.Material.Neon end
		if nazwa == "Cialo" then u.Transparency = 0.25 end
		u.PivotOffset = u.CFrame:Inverse()
		u.Parent = m
		if nazwa == "Cialo" then m.PrimaryPart = u end
	end
	m.Parent = RS.NosWzory
end

----------------------------------------------------------------- zatory: korki ze starego jedzenia ze spiaca buzia
local level = Instance.new("Model")
level.Name = "JelitaLevel"
local zatory = Instance.new("Folder")
zatory.Name = "Zatory"
zatory.Parent = level
-- srodek, kierunek jazdy, promien (te same miejsca co PRZYSTANKI w JelitaLevelDane)
for nr, z in {
	{ V(533, -370, 88), V(1, 0, 0), 10 }, { V(727, -396, 137), V(0, 0, 1), 12 }, { V(837, -396, 138), V(0, 0, -1), 12 },
	{ V(837, -396, 39), V(0, 0, -1), 12 }, { V(782, -369, -100), V(-1, 0, 0), 14 }, { V(637, -340, 38), V(0, 0, 1), 26 },
	{ V(637, -340, 236), V(0, 0, 1), 26 }, { V(892, -394, 276), V(1, 0, 0), 15 }, { V(932, -394, 126), V(0, 0, -1), 15 },
} do
	local m = Instance.new("Model")
	m.Name = tostring(nr)
	local R = z[3]
	local cf = CFrame.lookAlong(z[1], -z[2]) -- buzia patrzy na nadjezdzajacych
	local d = math.min(R * 0.72, 11)
	local srodek = kula(m, R * 1.1, z[1], BRAZ, "srodek")
	srodek.CanCollide, srodek.CanQuery = true, true
	m.PrimaryPart = srodek
	local krok = d * 0.62
	for r = krok, R, krok do
		local ile = math.ceil(2 * math.pi * r / krok)
		for i = 1, ile do
			local a = i / ile * math.pi * 2 + r
			local k = kula(m, d * los:NextNumber(0.92, 1.12), (cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, los:NextNumber(-1, 1))).Position, ({ BRAZ, JASNY, CIEMNY, rgb(172, 108, 62) })[los:NextInteger(1, 4)], "gruda")
			k.CanCollide, k.CanQuery = true, true
			if los:NextNumber() < 0.45 then
				kula(m, d * 0.24, k.Position + (cf.LookVector + los:NextUnitVector() * 0.45).Unit * d * 0.5, ({ KUKURYDZA, GROSZEK, MARCHEW, FASOLA })[los:NextInteger(1, 4)], "resztka")
			end
		end
	end
	local g = math.min(R, 15)
	local przod = math.max(R * 0.55, d * 0.56)
	local function naTwarzy(x, y, zz) return (cf * CFrame.new(x * g, y * g, -przod - zz * g)).Position end
	for s = -1, 1, 2 do
		kula(m, g * 0.3, naTwarzy(s * 0.2, 0.12, -0.04), Color3.new(1, 1, 1), "oko")
		kula(m, g * 0.15, naTwarzy(s * 0.18, 0.1, 0.07), rgb(30, 20, 20), "zrenica")
		pret(m, g * 0.08, naTwarzy(s * 0.05, 0.27, 0.05), naTwarzy(s * 0.36, 0.33, 0), CIEMNY, "brew")
	end
	for i = -4, 4 do kula(m, g * 0.07, naTwarzy(i * 0.05, -0.17 - 0.05 * math.cos(i * 0.35), 0.05), rgb(110, 25, 35), "usta") end
	m.Parent = zatory
end
level.Parent = workspace

----------------------------------------------------------------- tunel na koncu: "24 wyjscie"
do
	local X0, X1, Z = 992, 1330, 78
	local OSY = -403 -- wysokosc osi, promien 11 -> podloga -414
	local PRECYZJA = E.CollisionFidelity.PreciseConvexDecomposition
	local pokoj = workspace.Jelita["23 odbytnica"]
	if not pokoj.sciana:GetAttribute("Otwarty") then
		local stara = pokoj.sciana
		local noz = pret(workspace, 22, V(972, OSY, Z), V(996, OSY, Z), BRAZ)
		local nowa = stara:SubtractAsync({ noz }, PRECYZJA, E.RenderFidelity.Precise)
		noz:Destroy()
		nowa.Name, nowa.UsePartColor, nowa.Color, nowa.Anchored = "sciana", true, stara.Color, true
		nowa.Material, nowa.MaterialVariant, nowa.Reflectance = stara.Material, stara.MaterialVariant, stara.Reflectance
		nowa.CustomPhysicalProperties, nowa.CastShadow = stara.CustomPhysicalProperties, false
		for _, t in stara:GetChildren() do
			if t:IsA("Texture") or t:IsA("Decal") then t:Clone().Parent = nowa end
		end
		nowa:SetAttribute("Otwarty", true)
		stara:Destroy()
		nowa.Parent = pokoj
	end
	local m = Instance.new("Model")
	m.Name = "24 wyjscie"
	local TARCIE = pokoj.sciana.CustomPhysicalProperties
	local blok = cz(workspace, E.PartType.Block, V(X1 - X0, 60, 70), CFrame.new((X0 + X1) / 2, -392, Z), BRAZ)
	local noze = { pret(workspace, 22, V(X0 - 2, OSY, Z), V(1296, OSY, Z), BRAZ), kula(workspace, 56, V(1294, -396, Z), BRAZ) }
	local rura = blok:SubtractAsync(noze, PRECYZJA, E.RenderFidelity.Precise)
	blok:Destroy()
	for _, n in noze do n:Destroy() end
	rura.Name, rura.UsePartColor, rura.Color, rura.Material = "sciana", true, rgb(236, 128, 150), E.Material.SmoothPlastic
	rura.Anchored, rura.CanCollide, rura.CanQuery, rura.CastShadow, rura.CustomPhysicalProperties = true, true, true, false, TARCIE
	for _, t in pokoj.sciana:GetChildren() do if t:IsA("Texture") then t:Clone().Parent = rura end end
	rura.Parent = m
	local pod = cz(m, E.PartType.Block, V(X1 - X0, 12, 64), CFrame.new((X0 + X1) / 2, -420, Z), rgb(214, 108, 132), "podloga")
	pod.CanCollide, pod.CanQuery, pod.CustomPhysicalProperties = true, true, TARCIE
	local TECZA = { rgb(255, 110, 120), rgb(255, 180, 70), rgb(255, 235, 90), rgb(130, 225, 110), rgb(100, 190, 255), rgb(190, 130, 255) }
	for k = 0, 21 do -- kolorowe obrecze, w ktore wpada sie po wystrzale
		local x = 1004 + k * 12
		for i = 0, 15 do
			local a, b = i / 16 * math.pi * 2, (i + 1) / 16 * math.pi * 2
			pret(m, 1.3, V(x, OSY + math.sin(a) * 10.8, Z + math.cos(a) * 10.8), V(x, OSY + math.sin(b) * 10.8, Z + math.cos(b) * 10.8), TECZA[k % 6 + 1], "obrecz").Material = E.Material.Neon
		end
	end
	for _, x in { 1020, 1070, 1120, 1170, 1220, 1290 } do
		local l = cz(m, E.PartType.Block, Vector3.one, CFrame.new(x, -396, Z), BRAZ, "swiatlo")
		l.Transparency = 1
		local s = Instance.new("PointLight")
		s.Color, s.Range, s.Brightness = rgb(255, 235, 225), if x > 1280 then 50 else 32, 0.8
		s.Parent = l
	end
	local slonce = cz(m, E.PartType.Cylinder, V(1, 34, 34), CFrame.new(1320, -396, Z), rgb(255, 250, 225), "wylot")
	slonce.Material = E.Material.Neon
	m.Parent = workspace.Jelita
end

----------------------------------------------------------------- stan i zdarzenia
for nazwa, klasa in { JelitaStan = "Folder", JelitaZdarzenie = "RemoteEvent", JelitaRuch = "RemoteEvent" } do
	if not RS:FindFirstChild(nazwa) then
		local x = Instance.new(klasa)
		x.Name = nazwa
		x.Parent = RS
	end
end
