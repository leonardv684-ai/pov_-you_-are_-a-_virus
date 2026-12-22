-- Level w brzuchu "The Gum": normalne modele jedzenia, tabletka i schowane male kaluze z kwasem.
-- Uruchamiane w Studio (Edit) po LevelBudowa. Mozna uruchomic ponownie: stare wersje sa zastepowane.
local V, rgb = Vector3.new, Color3.fromRGB
local RS = game:GetService("ReplicatedStorage")
local wzory = RS.BrzuchWzory
local level = workspace.BrzuchLevel
local brzuch = workspace.Brzuch
local Dane = loadstring(RS.BrzuchDane.Source)()
local los = Random.new(7)
local BIALY = Color3.new(1, 1, 1)
local STOI = CFrame.Angles(0, 0, math.pi / 2)

local function cz(rodzic, ksztalt, rozmiar, cf, kolor, nazwa)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Name = ksztalt, rozmiar, cf, kolor, nazwa or "czesc"
	p.Material, p.Anchored = Enum.Material.SmoothPlastic, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = rodzic
	return p
end
local function blok(r, rozmiar, cf, kolor) return cz(r, Enum.PartType.Block, rozmiar, cf, kolor) end
local function kula(r, d, poz, kolor) return cz(r, Enum.PartType.Ball, Vector3.one * d, CFrame.new(poz), kolor) end
local function krazek(r, h, d, y, kolor) return cz(r, Enum.PartType.Cylinder, V(h, d, d), CFrame.new(0, y, 0) * STOI, kolor) end
local function pret(r, d, a, b, kolor)
	local gora = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	return cz(r, Enum.PartType.Cylinder, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, gora) * CFrame.Angles(0, math.pi / 2, 0), kolor)
end
local function jajo(r, rozmiar, cf, kolor)
	local p = blok(r, rozmiar, cf, kolor)
	local s = Instance.new("SpecialMesh")
	s.MeshType = Enum.MeshType.Sphere
	s.Parent = p
	return p
end

----------------------------------------------------------------- jedzenie, kazde ma okolo 7 studow

for _, n in { "winogrono", "jablko", "cytryna", "cola", "kwas", "hotdog", "frytki", "ser", "marchewka", "brokul", "kurczak", "arbuz", "lod" } do
	if wzory:FindFirstChild(n) then wzory[n]:Destroy() end
end
local function model(nazwa)
	local m = Instance.new("Model")
	m.Name, m.WorldPivot = nazwa, CFrame.new()
	m.Parent = wzory
	return m
end
local BULKA = rgb(214, 146, 72)

local m = model("winogrono") -- cala kisc
local RZEDY = { { 2.2, 6, 2.1 }, { 0.8, 6, 1.9 }, { -0.6, 4, 1.4 }, { -1.9, 3, 0.9 }, { -3.1, 1, 0 } }
for i, w in RZEDY do
	for k = 1, w[2] do
		local a = k / w[2] * math.pi * 2 + i * 0.5
		kula(m, 1.8, V(math.cos(a) * w[3], w[1], math.sin(a) * w[3]), rgb(120, 45, 150):Lerp(rgb(80, 25, 110), los:NextNumber()))
	end
end
kula(m, 2.2, V(0, 1.6, 0), rgb(90, 30, 120))
pret(m, 0.4, V(0, 2.4, 0), V(0.5, 4.4, 0), rgb(110, 80, 40))
jajo(m, V(2.8, 0.25, 2), CFrame.new(1.4, 3.7, 0) * CFrame.Angles(0, 0, 0.3), rgb(90, 170, 60))

m = model("jablko") -- nadgryzione
for _, p in { V(0.7, 0, 0.7), V(-0.7, 0, 0.7), V(0.7, 0, -0.7), V(-0.7, 0, -0.7) } do
	jajo(m, V(4.6, 5, 4.6), CFrame.new(p), rgb(205, 30, 38))
end
jajo(m, V(2.4, 3, 2.6), CFrame.new(2.1, 0.3, 0), rgb(250, 240, 200))
pret(m, 0.35, V(0, 2, 0), V(0.4, 3.7, 0), rgb(95, 60, 30))
jajo(m, V(1.9, 0.25, 1), CFrame.new(1.2, 3.3, 0) * CFrame.Angles(0, 0, 0.4), rgb(90, 180, 60))

m = model("popcorn")
for i, p in { V(0, 0.4, 0), V(1.5, 0.6, 0.3), V(-1.4, 0.7, 0.4), V(0.3, 1.8, 0.5), V(0.2, 0.5, 1.5), V(-0.3, 0.6, -1.5), V(1, 1.5, -0.9), V(-1, 1.6, -0.6) } do
	kula(m, 2.3 - i % 3 * 0.25, p, rgb(255, 244, 205):Lerp(rgb(255, 214, 120), i % 3 * 0.3))
end
kula(m, 1.9, V(0, -0.9, 0), rgb(196, 120, 40)) -- luska ziarna

m = model("cukierek") -- w papierku
kula(m, 3.6, V(0, 0, 0), rgb(255, 70, 120))
for i = -1, 1 do pret(m, 3.62 - math.abs(i) * 0.55, V(i * 1.05 - 0.22, 0, 0), V(i * 1.05 + 0.22, 0, 0), rgb(255, 250, 245)) end
for s = -1, 1, 2 do
	pret(m, 1, V(s * 1.5, 0, 0), V(s * 2.2, 0, 0), rgb(255, 70, 120))
	pret(m, 1.9, V(s * 2.2, 0, 0), V(s * 2.7, 0, 0), rgb(255, 120, 160))
	pret(m, 2.8, V(s * 2.7, 0, 0), V(s * 3.1, 0, 0), rgb(255, 70, 120))
end

m = model("hotdog")
for s = -1, 1, 2 do
	pret(m, 2.2, V(-2.8, -0.3, s * 1), V(2.8, -0.3, s * 1), BULKA)
	kula(m, 2.2, V(-2.8, -0.3, s * 1), BULKA)
	kula(m, 2.2, V(2.8, -0.3, s * 1), BULKA)
end
pret(m, 1.6, V(-3.5, 0.7, 0), V(3.5, 0.7, 0), rgb(176, 62, 38))
kula(m, 1.6, V(-3.5, 0.7, 0), rgb(176, 62, 38))
kula(m, 1.6, V(3.5, 0.7, 0), rgb(176, 62, 38))
for i = 0, 7 do
	local function f(k) return V(-3 + k * 0.75, 1.5, if k % 2 == 0 then 0.4 else -0.4) end
	pret(m, 0.35, f(i), f(i + 1), rgb(255, 205, 30))
end

m = model("frytki")
blok(m, V(4, 3.6, 2), CFrame.new(0, -1.6, 0), rgb(215, 35, 35))
blok(m, V(4.4, 0.5, 2.2), CFrame.new(0, 0.1, 0), BIALY)
for i = 0, 11 do
	blok(m, V(0.6, los:NextNumber(3.5, 5), 0.6), CFrame.new(-1.6 + i % 6 * 0.64, los:NextNumber(0.6, 1.4), if i < 6 then -0.45 else 0.45)
		* CFrame.Angles(los:NextNumber(-0.12, 0.12), 0, los:NextNumber(-0.15, 0.15)), rgb(250, 208, 92))
end

m = model("ser")
local klin = Instance.new("WedgePart")
klin.Size, klin.Color, klin.CFrame = V(3, 5, 7), rgb(255, 200, 50), CFrame.Angles(0, 0, math.pi / 2)
klin.Name, klin.Material, klin.Anchored = "czesc", Enum.Material.SmoothPlastic, true
klin.CanCollide, klin.CanTouch, klin.CanQuery, klin.CastShadow = false, false, false, false
klin.Parent = m
for _, d in { V(-0.6, 1.5, 2), V(1.2, 1.5, 2.5), V(1.4, 1.5, 0.2) } do
	cz(m, Enum.PartType.Cylinder, V(0.1, 1.1, 1.1), CFrame.new(d) * STOI, rgb(214, 150, 30))
end

m = model("marchewka")
for i = 0, 5 do
	local g = 2.2 - i * 0.34
	pret(m, g, V(-3 + i, 0, 0), V(-1.95 + i, 0, 0), rgb(240, 125, 30))
end
kula(m, 2.2, V(-3, 0, 0), rgb(240, 125, 30))
kula(m, 0.5, V(3.05, 0, 0), rgb(240, 125, 30))
for i = -1, 1 do pret(m, 0.45, V(-3.8, 0, 0), V(-6, 0.9 - math.abs(i) * 0.4, i * 1.1), rgb(70, 160, 50)) end

m = model("brokul")
pret(m, 1.8, V(0, -3, 0), V(0, 0.4, 0), rgb(150, 195, 95))
for i = 1, 10 do
	local a, o = i * 2.4, 0.7 + (i % 3) * 0.75
	kula(m, los:NextNumber(2, 2.9), V(math.cos(a) * o, 1.3 + los:NextNumber(0, 1), math.sin(a) * o), rgb(50, 130, 45):Lerp(rgb(80, 165, 60), los:NextNumber()))
end

m = model("kurczak") -- udko
jajo(m, V(5.2, 3.8, 3.8), CFrame.new(-1.2, 0, 0), rgb(186, 104, 44))
jajo(m, V(3.6, 2.2, 2.2), CFrame.new(1.4, 0, 0), rgb(198, 118, 52))
pret(m, 0.8, V(2.4, 0, 0), V(4.4, 0, 0), rgb(245, 235, 215))
kula(m, 1.1, V(4.5, 0.35, 0), rgb(245, 235, 215))
kula(m, 1.1, V(4.5, -0.35, 0), rgb(245, 235, 215))

m = model("arbuz") -- plaster
for i = 0, 5 do
	blok(m, V(6.4 - i * 1.1, 0.95, 1.5), CFrame.new(0, -1.6 + i * 0.9, 0), rgb(235, 60, 70))
end
blok(m, V(7, 0.6, 1.6), CFrame.new(0, -2.35, 0), rgb(235, 245, 200))
blok(m, V(7.2, 0.6, 1.7), CFrame.new(0, -2.9, 0), rgb(50, 135, 55))
for i = 1, 6 do blok(m, V(0.3, 0.5, 1.6), CFrame.new(-2.4 + i * 0.7, -1.5 + i % 3 * 0.9, 0), rgb(40, 20, 20)) end

m = model("lod")
local kostka = blok(m, V(5, 5, 5), CFrame.new(), rgb(170, 225, 255))
kostka.Material, kostka.Transparency = Enum.Material.Ice, 0.2
blok(m, V(3, 3, 3), CFrame.Angles(0.4, 0.5, 0), BIALY).Transparency = 0.6

----------------------------------------------------------------- tabletka: mozna w nia pluc

if wzory:FindFirstChild("Tabletka") then wzory.Tabletka:Destroy() end
local t = Instance.new("Model")
t.Name = "Tabletka"
local CZERWONY = rgb(225, 45, 60)
local srodek = cz(t, Enum.PartType.Ball, Vector3.one * 8, CFrame.new(), BIALY, "Srodek")
srodek.CanCollide, srodek.CanQuery = true, true
t.PrimaryPart = srodek
for s = -1, 1, 2 do
	local kolor = if s < 0 then BIALY else CZERWONY
	local w = cz(t, Enum.PartType.Cylinder, V(4, 8.1, 8.1), CFrame.new(s * 2, 0, 0), kolor)
	local k = cz(t, Enum.PartType.Ball, Vector3.one * 8.1, CFrame.new(s * 4, 0, 0), kolor)
	w.CanCollide, k.CanCollide = true, true
end
local hum = Instance.new("Humanoid")
hum.EvaluateStateMachine, hum.RequiresNeck, hum.BreakJointsOnDeath = false, false, false
hum.HealthDisplayType, hum.DisplayDistanceType = Enum.HumanoidHealthDisplayType.AlwaysOff, Enum.HumanoidDisplayDistanceType.None
hum.Parent = t
t.Parent = wzory

----------------------------------------------------------------- male kaluze z kwasem, zasloniete garbami od strony pokoju

if level:FindFirstChild("Kaluze") then level.Kaluze:Destroy() end
local kaluze = Instance.new("Folder")
kaluze.Name = "Kaluze"
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { brzuch }
rp.RespectCanCollide = true
local garby = 0
for nr, k in Dane.KALUZE do
	local g = Instance.new("Model")
	g.Name = ("%02d"):format(nr)
	local dol = workspace:Raycast(k.p + V(0, 4, 0), V(0, -8, 0), rp).Position
	local podloga = workspace:Raycast(k.p + V(0, 4, 0), V(0, -8, 0), rp).Instance.Color
	local woda = cz(g, Enum.PartType.Cylinder, V(0.25, 5, 5), CFrame.new(dol + V(0, 0.1, 0)) * STOI, rgb(120, 190, 220), "plyn")
	woda.Reflectance = 0.1
	g.PrimaryPart = woda
	for i = 1, 3 do
		local a = i * 2.3 + nr
		kula(g, 0.5 + i * 0.12, dol + V(math.cos(a) * 1.3, 0.2, math.sin(a) * 1.3), BIALY).Name = "babel"
	end
	for i = 1, 11 do
		local a = i / 11 * math.pi * 2
		local b = jajo(g, V(1.7, 0.9, 1.3), CFrame.new(dol + V(math.cos(a) * 2.6, 0.1, math.sin(a) * 2.6)) * CFrame.Angles(0, -a + math.pi / 2, 0), podloga:Lerp(rgb(120, 50, 45), 0.35))
		b.Name, b.Material = "brzeg", Enum.Material.Leather
	end
	for i = -1, 1 do
		local a = math.rad(k.kat + 180 + i * 46)
		local p = dol + V(math.cos(a), 0, math.sin(a)) * 6.4
		local z = workspace:Raycast(p + V(0, 4, 0), V(0, -6, 0), rp)
		local sciana = workspace:Raycast(dol + V(0, 2, 0), (p - dol), rp)
		if z and not sciana and math.abs(z.Position.Y - dol.Y) < 0.6 then
			local d = los:NextNumber(6, 7.2)
			local b = kula(g, d, z.Position + V(0, 4.3 - d / 2, 0), podloga:Lerp(rgb(150, 70, 62), los:NextNumber(0.2, 0.5)))
			b.Name, b.Material, b.CanCollide = "garb", Enum.Material.Leather, true
			garby += 1
		end
	end
	g.Parent = kaluze
end
kaluze.Parent = level
-- z kazdej kaluzy musi dac sie wyjsc bez skakania: gdzie jest za ciasno, znika garb.
-- To nie sprawdza, czy kaluza jest w srodku pokoju. Nowe miejsca trzeba sprawdzic przejsciem od wejscia do brzucha.
local wszystko = RaycastParams.new()
wszystko.RespectCanCollide = true
for nr, k in Dane.KALUZE do
	local g = kaluze[("%02d"):format(nr)]
	local function przejscie()
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2
			if not workspace:Spherecast(k.p + V(0, 2.6, 0), 1.6, V(math.cos(a), 0, math.sin(a)) * 10, wszystko) then return true end
		end
		return false
	end
	while not przejscie() and g:FindFirstChild("garb") do g.garb:Destroy() end
end
-- garb nie moze siedziec w scianie: odsuwa sie, a gdy nie ma miejsca albo zaslonilby kwas, znika
for _, g in kaluze:GetChildren() do
	for _, c in g:GetChildren() do
		if c.Name ~= "garb" then continue end
		local r = c.Size.X / 2
		local function luz()
			local naj, kier = r, nil
			for a = 0, 345, 15 do
				local d = V(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
				for _, wys in { 0, 1.5 } do
					local h = workspace:Raycast(c.Position + V(0, wys, 0), d * r, rp)
					if h and h.Distance < naj then naj, kier = h.Distance, d end
				end
			end
			return naj, kier
		end
		for _ = 1, 12 do
			local n, d = luz()
			if n >= r - 0.2 then break end
			c.Position -= d * (r - n) * 0.6
		end
		if luz() < r - 0.4 or ((c.Position - g.plyn.Position) * V(1, 0, 1)).Magnitude < r + 2 then c:Destroy() end
	end
end
-- faldy na siebie zachodza i migotaly, wiec kazda czesc jest minimalnie innej wielkosci (raz)
local ktora = 0
for _, c in brzuch:GetDescendants() do
	if c:IsA("BasePart") and c.Name == "falda" and not c:GetAttribute("BezMigania") then
		ktora += 1
		c.Size += Vector3.one * (ktora % 7) * 0.035
		c:SetAttribute("BezMigania", true)
	end
end
-- Pelna buzia wirusa: kwas miedzy zebami, wypchane policzki w kolorze skory i struzka z kacika. Srodek modelu to srodek wirusa, przod to -Z.
do
	local V, rgb = Vector3.new, Color3.fromRGB
	local wzory = game:GetService("ReplicatedStorage").BrzuchWzory
	-- R: promien ciala, y0: srodek usmiechu, luk: jak mocno wygiety, plyn: o ile plyn wystaje, pol: policzki { x, y, rozmiar, wystaje }
	local function zrob(nazwa, R, y0, luk, plyn, pol, skora, wargi)
		if wzory:FindFirstChild(nazwa) then wzory[nazwa]:Destroy() end
		local m = Instance.new("Model")
		m.Name, m.WorldPivot = nazwa, CFrame.new()
		local function jajo(co, rozmiar, cf, kolor)
			local p = Instance.new("Part")
			p.Name, p.Size, p.CFrame, p.Color = co, rozmiar, cf, kolor
			p.Material, p.Anchored = Enum.Material.SmoothPlastic, true
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = false, false, false, false, true
			local s = Instance.new("SpecialMesh")
			s.MeshType = Enum.MeshType.Sphere
			s.Parent = p
			p.Parent = m
			return p
		end
		local function naTwarzy(x, y, wystaje) -- punkt na kuli i kierunek na zewnatrz
			local z = math.sqrt(R * R - x * x - y * y)
			local n = V(x, y, -z).Unit
			return CFrame.lookAlong(n * (R + wystaje), n)
		end
		local ZIELONY = rgb(120, 255, 60)
		if wargi then -- zielony nie ma swojej buzi
			for i = -5, 5 do
				local x = i * 0.075
				jajo("warga", V(0.24, 0.36 - math.abs(i) * 0.035, 0.2), naTwarzy(x, y0 + luk * x * x, 0), wargi)
			end
		end
		for i = -9, 9 do -- plyn wypelnia caly usmiech
			local x = i * 0.041
			local p = jajo("plyn", V(0.16, 0.25 - math.abs(i) * 0.016, 0.16), naTwarzy(x, y0 + luk * x * x, plyn), ZIELONY)
			p.Reflectance = 0.12
		end
		for _, x in { -0.29, 0.02, 0.31 } do -- odblask na mokrym plynie
			jajo("blask", V(0.08, 0.03, 0.03), naTwarzy(x, y0 + 0.05 + luk * x * x, plyn + 0.075), rgb(255, 255, 255))
		end
		for s = -1, 1, 2 do -- policzki
			jajo("policzek", pol[3], naTwarzy(s * pol[1], pol[2], pol[4]), skora)
		end
		-- struzka na brodzie, cienka u gory i z kropla na dole
		for _, k in { { 0.24, 0.08, 0.09 }, { 0.24, 0.13, 0.08 }, { 0.25, 0.18, 0.075 }, { 0.25, 0.23, 0.075 }, { 0.26, 0.28, 0.085 }, { 0.26, 0.32, 0.12 }, { -0.1, 0.11, 0.08 }, { -0.1, 0.15, 0.075 }, { -0.1, 0.19, 0.1 } } do
			jajo("plyn", V(k[3], k[3] * 1.5, 0.08), naTwarzy(k[1], y0 - k[2], plyn - k[2] * 0.3), ZIELONY).Reflectance = 0.12
		end
		m.Parent = wzory
		return m
	end
	zrob("BuziaBrazowa", 1.17, -0.38, 0.85, 0.14, { 0.68, -0.24, V(0.78, 0.72, 0.7), -0.13 }, rgb(112, 60, 30))
	zrob("BuziaZielona", 0.95, -0.24, 1.1, 0.05, { 0.57, -0.2, V(0.56, 0.52, 0.5), -0.14 }, rgb(8, 104, 22), rgb(12, 45, 18))
end
return ("wzory %d, kaluze %d, garby %d, czesci %d"):format(#wzory:GetChildren(), #kaluze:GetChildren(), garby, #kaluze:GetDescendants())
