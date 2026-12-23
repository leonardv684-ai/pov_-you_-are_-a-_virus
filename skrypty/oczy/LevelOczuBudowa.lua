-- Uruchamiane w Edit. Mozna powtarzac: stare elementy levelu sa najpierw usuwane.
----------------------------------------------------------------- LEVEL W OCZACH: ekrany, swiatlo, wzor czopka i bakteria oka
local RS = game:GetService("ReplicatedStorage")
local Oczy = require(RS.OczyDane:Clone())
local rgb, V = Color3.fromRGB, Vector3.new
local E = Enum.Material
for _, x in { workspace:FindFirstChild("OczyLevel"), RS:FindFirstChild("OczyWzory"), RS:FindFirstChild("OczyStan"), RS:FindFirstChild("OczyZdarzenie"), RS.NosWzory:FindFirstChild("oczowa") } do x:Destroy() end
Instance.new("Folder", RS).Name = "OczyWzory"
Instance.new("Folder", RS).Name = "OczyStan"
Instance.new("RemoteEvent", RS).Name = "OczyZdarzenie"

local function part(m, nazwa, ksztalt, rozmiar, cf, kolor, material)
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size, p.CFrame, p.Color, p.Material = nazwa, ksztalt, rozmiar, cf, kolor, material or E.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local KULA, WALEC, BLOK = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block
local PION = CFrame.Angles(0, 0, math.pi / 2)

-- Persistent: ten model jest u kazdego gracza zawsze, wiec nic sie nie "nie pojawi"
local level = Instance.new("Model")
level.Name = "OczyLevel"
level.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
for i, s in { 1, -1 } do
	local srodek = Oczy.punkt(131, s * 150, 45)
	-- przod ekranu patrzy na zrenice, a caly jest obrocony do gory nogami
	local cf = CFrame.lookAlong(srodek, V(-1, 0, 0)) * CFrame.Angles(0, 0, math.pi)
	part(level, "rama " .. i, BLOK, V(62, 42, 1), cf * CFrame.new(0, 0, 0.8), rgb(120, 30, 40), E.Fabric)
	local ekran = part(level, "ekran " .. i, BLOK, V(58, 38, 0.6), cf, rgb(20, 20, 30))
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.CanvasSize, g.LightInfluence, g.Brightness, g.MaxDistance = "Widok", Enum.NormalId.Front, Vector2.new(232, 152), 0, 1.3, 400 -- maly obraz, bo rysunki (emotki) maja najwyzej 100 px
	g.Parent = ekran
	local function ramka(nazwa, y, h, kolor)
		local f = Instance.new("Frame")
		f.Name, f.Position, f.Size, f.BackgroundColor3, f.BorderSizePixel = nazwa, UDim2.fromScale(0, y), UDim2.fromScale(1, h), kolor, 0
		f.Parent = g
	end
	ramka("niebo", 0, 0.62, rgb(130, 205, 255))
	ramka("ziemia", 0.62, 0.38, rgb(95, 190, 75))
	for n, r in { { "\u{2600}\u{FE0F}", 0.85, 0.16, 0.24 }, { "\u{1F3E0}", 0.28, 0.5, 0.42 }, { "\u{1F333}", 0.6, 0.5, 0.4 }, { "\u{1F415}", 0.78, 0.78, 0.24 }, { "", 0.5, 0.5, 0.95 } } do
		local l = Instance.new("TextLabel")
		l.Name, l.Text, l.AnchorPoint, l.Position, l.Size = "rzecz" .. n, r[1], Vector2.new(0.5, 0.5), UDim2.fromScale(r[2], r[3]), UDim2.fromScale(r[4], r[4])
		l.BackgroundTransparency, l.TextScaled, l.Font, l.ZIndex = 1, true, Enum.Font.FredokaOne, 1 + n
		l.Parent = g
	end
	-- krag swiatla na podlodze i smuga ze zrenicy, widoczne dopiero przy straszeniu
	local dol = Oczy.punkt(186, s * 150, 0.25)
	local krag = part(level, "swiatlo " .. i, WALEC, V(0.3, 18, 18), CFrame.new(dol) * PION, rgb(255, 244, 200), E.Neon)
	krag.Transparency = 1
	local zr = Oczy.punkt(224, s * 150, 40)
	local smuga = part(level, "smuga " .. i, WALEC, V((zr - dol).Magnitude, 14, 14), CFrame.lookAt((zr + dol) / 2, zr) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 246, 214), E.Neon)
	smuga.Transparency = 1
end
level.Parent = workspace

-- czopek: lodyga i coraz wezszy stozek w swoim kolorze (czesci "kolor" barwi serwer)
local cz = Instance.new("Model")
cz.Name = "Czopek"
local pien = part(cz, "podstawa", KULA, V(3.4, 3.4, 3.4), CFrame.new(0, 0, 0), rgb(255, 214, 190), E.Leather)
part(cz, "lodyga", WALEC, V(2.4, 1.5, 1.5), CFrame.new(0, 1.8, 0) * PION, rgb(255, 224, 204))
for i = 0, 6 do
	local d = 2.7 - i * 0.33
	part(cz, "kolor", WALEC, V(0.42, d, d), CFrame.new(0, 3.1 + i * 0.56, 0) * PION, rgb(255, 60, 50), E.Neon)
	part(cz, "krazek", WALEC, V(0.2, d * 0.86, d * 0.86), CFrame.new(0, 3.38 + i * 0.56, 0) * PION, rgb(255, 244, 236))
end
part(cz, "kolor", KULA, V(0.9, 0.9, 0.9), CFrame.new(0, 7, 0), rgb(255, 60, 50), E.Neon)
local lampa = Instance.new("PointLight")
lampa.Range, lampa.Brightness, lampa.Shadows = 18, 2.5, false
lampa.Parent = pien
cz.PrimaryPart = pien
cz.Parent = RS.OczyWzory

-- bakteria oka: przezroczysta kulka z jednym wielkim okiem, rzeskami i ogonkami. Przod to -Z, srednica ok. 8.
local g = {}
for _, n in { "Cialo", "Wnetrze", "Rzeski", "Blask", "Oko" } do g[n] = Instance.new("Model") g[n].Name = n end
local function kula(m, d, p, k) return part(m, "x", KULA, V(d, d, d), CFrame.new(p), k) end
local function pret(m, d, a, b, k)
	local gora = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	return part(m, "x", WALEC, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, gora) * CFrame.Angles(0, math.pi / 2, 0), k)
end
local los = Random.new(12)
kula(g.Cialo, 6.4, Vector3.zero, rgb(120, 200, 235))
kula(g.Cialo, 4.6, V(0, 0, 2.2), rgb(120, 200, 235))
local bialko = V(0, 0.35, -1.5)
kula(g.Oko, 4.4, bialko, rgb(250, 246, 240))
local function naOku(x, y, e) return bialko + V(x, y, -math.sqrt(2.2 ^ 2 - x * x - y * y)).Unit * (2.2 + e) end
for i = 0, 8 do -- czerwone zylki
	local a = i / 9 * math.pi * 2
	local p1, p2 = naOku(math.cos(a) * 1.9, math.sin(a) * 1.9, 0.02), naOku(math.cos(a + 0.25) * 1.35, math.sin(a + 0.25) * 1.35, 0.02)
	pret(g.Oko, 0.1, p1, p2, rgb(225, 60, 60))
end
part(g.Oko, "x", WALEC, V(0.5, 2.3, 2.3), CFrame.new(bialko + V(0, 0, -1.98)) * CFrame.Angles(0, math.pi / 2, 0), rgb(30, 80, 150))
part(g.Oko, "x", WALEC, V(0.5, 0.95, 0.95), CFrame.new(bialko + V(0, 0, -2.12)) * CFrame.Angles(0, math.pi / 2, 0), rgb(12, 10, 20))
part(g.Blask, "x", WALEC, V(0.5, 1.85, 1.85), CFrame.new(bialko + V(0, 0, -2.04)) * CFrame.Angles(0, math.pi / 2, 0), rgb(60, 190, 255))
kula(g.Oko, 0.42, bialko + V(0.42, 0.42, -2.3), rgb(255, 255, 255))
for i = -5, 5 do -- zla powieka
	local t = i / 5
	kula(g.Rzeski, 0.75, naOku(t * 1.75, 1.15 - (1 - t * t) * 0.15, 0.12), rgb(40, 110, 160))
end
for _ = 1, 16 do kula(g.Wnetrze, los:NextNumber(0.3, 0.7), V(los:NextNumber(-1.6, 1.6), los:NextNumber(-1.8, 1.8), los:NextNumber(1.4, 3.4)), rgb(30, 90, 140)) end
for i = 0, 43 do -- rzeski
	local y = 1 - 2 * (i + 0.5) / 44
	local r, a = math.sqrt(1 - y * y), i * 2.39996
	local d = V(math.cos(a) * r, y, math.sin(a) * r)
	if d.Z > -0.45 then
		local dl = los:NextNumber(0.8, 1.2)
		pret(g.Rzeski, 0.18, d * 3.1, d * (3.2 + dl * 0.6), rgb(170, 225, 245))
		pret(g.Rzeski, 0.13, d * (3.2 + dl * 0.6), d * (3.2 + dl) + V(0, -0.25, 0.2), rgb(170, 225, 245))
	end
end
for n = -1, 1 do -- ogonki
	local prev = V(n * 1.1, -0.4, 4)
	for j = 1, 8 do
		local t = j / 8
		local q = V(n * (1.1 + t), -0.4 + math.sin(t * 8 + n) * 0.5 * t, 4 + t * 2.6)
		pret(g.Rzeski, 0.36 - 0.2 * t, prev, q, rgb(170, 225, 245))
		prev = q
	end
end
local model = Instance.new("Model")
model.Name = "oczowa"
for nazwa, grupa in g do
	grupa.Parent = workspace
	local c = grupa:GetChildren()
	local pierwsza = table.remove(c, 1)
	local u = if #c > 0 then pierwsza:UnionAsync(c, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic) else pierwsza:Clone()
	grupa:Destroy()
	u.Name = nazwa
	if u:IsA("PartOperation") then u.UsePartColor = false u.SmoothingAngle = 40 end
	u.Material = if nazwa == "Blask" then E.Neon else E.SmoothPlastic
	if nazwa == "Cialo" then u.Transparency = 0.45 end
	u.Anchored, u.CanCollide, u.CanTouch, u.CanQuery = true, false, false, false
	u.PivotOffset = u.CFrame:Inverse()
	u.Parent = model
	if nazwa == "Cialo" then model.PrimaryPart = u end
end
model.Parent = RS.NosWzory
return "bakteria " .. tostring(model:GetExtentsSize())