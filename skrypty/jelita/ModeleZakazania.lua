-- Dodatkowe modele levelu w jelitach: komorka zdrowa i zakazona, nerw, poslaniec i kolonia. Uruchamiane w Studio (Edit) po LevelJelitBudowa. To nie jest skrypt gry.
local V, rgb = Vector3.new, Color3.fromRGB
local W = game.ReplicatedStorage.JelitaWzory
for _, n in { "komorka", "komorkaChora", "nerw", "poslaniec", "kolonia", "laskotka", "zlota" } do
	if W:FindFirstChild(n) then W[n]:Destroy() end
end
local BIALY, CZARNY = rgb(255, 255, 255), rgb(25, 20, 30)
local function cz(m, ksztalt, rozmiar, cf, kolor)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color = ksztalt, rozmiar, cf, kolor
	p.Material, p.Anchored = Enum.Material.SmoothPlastic, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Parent = m
	return p
end
local function kula(m, d, q, kolor) return cz(m, Enum.PartType.Ball, Vector3.one * d, CFrame.new(q), kolor) end
local function pret(m, d, a, b, kolor)
	return cz(m, Enum.PartType.Cylinder, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0), kolor)
end
local function obrys(m, kolor)
	local h = Instance.new("Highlight")
	h.FillTransparency, h.OutlineColor, h.OutlineTransparency, h.DepthMode = 1, kolor, 0.1, Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = m
end
local function gotowy(nazwa, m) -- srodek modelu w (0, 0, 0)
	m.Name = nazwa
	m.PrimaryPart = m:FindFirstChildWhichIsA("BasePart")
	m.PrimaryPart.PivotOffset = m.PrimaryPart.CFrame:Inverse()
	m.Parent = W
end
local function promien(i, n) -- kierunki rowno po kuli
	local y = 1 - 2 * (i - 0.5) / n
	local r = math.sqrt(1 - y * y)
	return V(math.cos(i * 2.4) * r, y, math.sin(i * 2.4) * r)
end

for _, chora in { false, true } do
	local m = Instance.new("Model")
	kula(m, 4.4, V(0, 1.3, 0), if chora then rgb(120, 200, 60) else rgb(255, 140, 185))
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		kula(m, 1.7, V(math.cos(a) * 2, 0.35, math.sin(a) * 2), if chora then rgb(175, 235, 90) else rgb(255, 190, 215))
	end
	for s = -1, 1, 2 do
		kula(m, 1, V(s * 0.75, 2.1, -1.75), BIALY)
		kula(m, 0.5, if chora then V(s * 0.87, 2.3, -2.1) else V(s * 0.72, 2.1, -2.15), CZARNY)
	end
	for i = -3, 3 do
		local k = i / 3
		kula(m, 0.3, V(k * 0.7, if chora then 1.05 - k * k * 0.25 else 0.95 + k * k * 0.25, -2.12 + k * k * 0.12), rgb(110, 25, 60))
	end
	if chora then
		for i = 1, 16 do
			local d = promien(i, 16)
			if d.Y > 0.1 and d.Z > -0.5 then kula(m, 0.9, V(0, 1.3, 0) + d * 2.15, rgb(170, 80, 210)) end
		end
	else
		obrys(m, rgb(255, 120, 190))
	end
	gotowy(if chora then "komorkaChora" else "komorka", m)
end

do -- nerw: swiecacy wezel z rozgaleziona siecia
	local m = Instance.new("Model")
	kula(m, 2.6, Vector3.zero, rgb(255, 215, 60)).Material = Enum.Material.Neon
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local kolano = V(math.cos(a) * 2.1, if i % 2 == 0 then 0.9 else 0.2, math.sin(a) * 2.1)
		local koniec = V(math.cos(a + 0.35) * 3.3, -1.5, math.sin(a + 0.35) * 3.3)
		pret(m, 0.7, kolano * 0.3, kolano, rgb(255, 235, 150))
		kula(m, 0.75, kolano, rgb(255, 235, 150))
		pret(m, 0.45, kolano, koniec, rgb(255, 235, 150))
		kula(m, 0.7, koniec, rgb(255, 170, 60))
	end
	obrys(m, rgb(255, 225, 70))
	gotowy("nerw", m)
end

do -- poslaniec: mala biala komorka, ktora biegnie po pomoc
	local m = Instance.new("Model")
	kula(m, 2.6, V(0, 0.2, 0), rgb(240, 245, 255))
	for i = 1, 14 do kula(m, 0.75, V(0, 0.2, 0) + promien(i, 14) * 1.15, rgb(215, 228, 250)) end
	for s = -1, 1, 2 do
		kula(m, 0.85, V(s * 0.45, 0.6, -1.15), BIALY)
		kula(m, 0.42, V(s * 0.43, 0.6, -1.5), CZARNY)
		pret(m, 0.35, V(s * 0.5, -0.8, 0), V(s * 0.55, -1.7, 0), rgb(170, 190, 230))
		pret(m, 0.3, V(s * 1.1, 0.4, 0), V(s * 1.9, 1.5, 0), rgb(170, 190, 230))
	end
	kula(m, 0.55, V(0, -0.15, -1.3), rgb(110, 25, 60))
	obrys(m, rgb(255, 255, 255))
	gotowy("poslaniec", m)
end

do -- kolonia dobrych bakterii: okragly placek na podlodze, na nim sie stoi
	local m = Instance.new("Model")
	cz(m, Enum.PartType.Cylinder, V(0.5, 10, 10), CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(110, 200, 255)).Name = "skora"
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		kula(m, 1.5, V(math.cos(a) * 5, 0.2, math.sin(a) * 5), rgb(110, 200, 255)).Name = "skora"
	end
	for i = 1, 14 do -- pojedyncze bakterie w srodku
		local r, a = 3.9 * math.sqrt(i / 14), i * 2.4
		local q, k = V(math.cos(a) * r, 0.4, math.sin(a) * r), V(math.cos(a * 3) * 0.4, 0, math.sin(a * 3) * 0.4)
		pret(m, 0.5, q - k, q + k, rgb(225, 245, 255))
		kula(m, 0.5, q - k, rgb(225, 245, 255))
		kula(m, 0.5, q + k, rgb(225, 245, 255))
	end
	local g = Instance.new("BillboardGui")
	g.Name, g.Size, g.StudsOffsetWorldSpace = "napis", UDim2.fromOffset(150, 34), V(0, 5, 0)
	g.AlwaysOnTop, g.MaxDistance = true, 120
	local l = Instance.new("TextLabel")
	l.Name, l.Size, l.BackgroundTransparency, l.Font = "tekst", UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne
	l.TextColor3, l.TextScaled, l.Text = BIALY, true, "STAND HERE"
	local o = Instance.new("UIStroke")
	o.Thickness, o.Color = 2, rgb(20, 50, 80)
	o.Parent = l
	l.Parent = g
	g.Adornee = m:FindFirstChildWhichIsA("BasePart")
	g.Parent = m
	gotowy("kolonia", m)
end
