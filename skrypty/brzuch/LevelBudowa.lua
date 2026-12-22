-- Level "The Gum": to, co stoi na mapie. Uruchamiane w Studio (Edit) po WykonczenieBrzucha. Mozna powtarzac.
-- Kolory basenikow, guma, wyjscie do jelit, wzory jedzenia i wirusa zoladkowego, zdarzenie i stan.
local V, rgb = Vector3.new, Color3.fromRGB
local RS = game:GetService("ReplicatedStorage")
local brzuch = workspace.Brzuch
local los = Random.new(12)
local BIALY = Color3.new(1, 1, 1)

----------------------------------------------------------------- kazdy basenik ma inny kolor
local KOLORY = {
	["01"] = rgb(70, 165, 255), ["02"] = rgb(255, 135, 25), ["03"] = rgb(240, 222, 45), ["04"] = rgb(35, 205, 180), ["05"] = rgb(222, 45, 45),
	["06"] = rgb(85, 215, 40), ["07"] = rgb(242, 238, 225), ["08"] = rgb(145, 65, 230), ["09"] = rgb(255, 105, 195), ["10"] = rgb(45, 70, 190),
}
for _, m in brzuch.kwasy:GetChildren() do
	local kolor = KOLORY[m.Name:match("^kwas (%d%d)") or ""]
	if not kolor then continue end
	for _, d in m:GetChildren() do
		if d.Name == "kwas" then d.Color = kolor
		elseif d.Name == "babel" then d.Color = kolor:Lerp(BIALY, 0.45)
		elseif d.Name == "struzka" then d.Color = kolor:Lerp(Color3.new(0, 0, 0), 0.12)
		elseif d.Name == "brzeg" then d.Color = rgb(170, 90, 74):Lerp(kolor, los:NextNumber(0.1, 0.3))
		elseif d.Name == "para" then d:FindFirstChildOfClass("ParticleEmitter").Color = ColorSequence.new(kolor:Lerp(BIALY, 0.4)) end
	end
end

----------------------------------------------------------------- pomocnicze
local function cz(rodzic, ksztalt, rozmiar, cf, kolor, nazwa)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Name = ksztalt, rozmiar, cf, kolor, nazwa or "czesc"
	p.Material, p.Anchored = Enum.Material.SmoothPlastic, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = rodzic
	return p
end
local STOI = CFrame.Angles(0, 0, math.pi / 2)
local function kula(r, d, poz, kolor) return cz(r, Enum.PartType.Ball, Vector3.one * d, CFrame.new(poz), kolor) end
local function krazek(r, h, d, y, kolor) return cz(r, Enum.PartType.Cylinder, V(h, d, d), CFrame.new(0, y, 0) * STOI, kolor) end
local function pret(r, d, a, b, kolor)
	local gora = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	return cz(r, Enum.PartType.Cylinder, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, gora) * CFrame.Angles(0, math.pi / 2, 0), kolor)
end
local function jajo(r, rozmiar, cf, kolor)
	local p = cz(r, Enum.PartType.Block, rozmiar, cf, kolor)
	local s = Instance.new("SpecialMesh")
	s.MeshType = Enum.MeshType.Sphere
	s.Parent = p
	return p
end

----------------------------------------------------------------- wzory jedzenia i skladnikow (srodek w 0,0,0)
if RS:FindFirstChild("BrzuchWzory") then RS.BrzuchWzory:Destroy() end
local wzory = Instance.new("Folder")
wzory.Name = "BrzuchWzory"
local function model(nazwa)
	local m = Instance.new("Model")
	m.Name, m.WorldPivot = nazwa, CFrame.new()
	m.Parent = wzory
	return m
end

local BULKA, MIESO, SALATA, SER = rgb(214, 146, 72), rgb(94, 52, 32), rgb(112, 186, 62), rgb(255, 196, 46)
local m = model("burger")
krazek(m, 1, 7, -2.6, BULKA)
krazek(m, 0.8, 7.3, -1.7, MIESO)
cz(m, Enum.PartType.Block, V(6.3, 0.2, 6.3), CFrame.new(0, -1.2, 0) * CFrame.Angles(0, 0.5, 0), SER)
krazek(m, 0.35, 7.7, -0.95, SALATA)
krazek(m, 0.7, 7, -0.45, BULKA)
krazek(m, 0.8, 7.3, 0.3, MIESO)
cz(m, Enum.PartType.Block, V(6.3, 0.2, 6.3), CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 1.1, 0), SER)
krazek(m, 0.35, 7.7, 1.05, SALATA)
jajo(m, V(7.2, 4.2, 7.2), CFrame.new(0, 1.2, 0), BULKA)
for i = 1, 9 do
	local a, o = i * 2.4, 0.6 + i * 0.22
	local x, z = math.cos(a) * o, math.sin(a) * o
	kula(m, 0.32, V(x, 1.2 + 2.1 * math.sqrt(1 - (x * x + z * z) / 12.96), z), rgb(250, 232, 190))
end

m = model("winogrono")
kula(m, 5, Vector3.zero, rgb(120, 50, 150))
pret(m, 0.4, V(0, 2.3, 0), V(0.4, 3.4, 0), rgb(110, 80, 40))

m = model("paczek")
for i = 1, 14 do
	local a, b = i / 14 * math.pi * 2, (i + 1) / 14 * math.pi * 2
	local p, q = V(math.cos(a), 0, math.sin(a)) * 2.4, V(math.cos(b), 0, math.sin(b)) * 2.4
	kula(m, 2.2, p, BULKA)
	pret(m, 2.2, p, q, BULKA)
	pret(m, 2, p + V(0, 0.35, 0), q + V(0, 0.35, 0), rgb(255, 130, 180))
	kula(m, 2, p + V(0, 0.35, 0), rgb(255, 130, 180))
end

m = model("pizza")
for i = 0, 5 do
	local w = 6 - i
	cz(m, Enum.PartType.Block, V(w, 0.6, 1.05), CFrame.new(0, 0, -2.6 + i), rgb(250, 200, 85))
end
pret(m, 1.3, V(-3.1, 0.1, -3.2), V(3.1, 0.1, -3.2), BULKA)
for _, p in { V(-1.3, 0.3, -1.6), V(1.4, 0.3, -1.2), V(0, 0.3, 0.6) } do
	cz(m, Enum.PartType.Cylinder, V(0.25, 1.4, 1.4), CFrame.new(p) * STOI, rgb(190, 45, 35))
end

m = model("jablko")
kula(m, 4.6, Vector3.zero, rgb(210, 35, 40))
pret(m, 0.35, V(0, 2.1, 0), V(0.3, 3.2, 0), rgb(95, 60, 30))
jajo(m, V(1.5, 0.25, 0.8), CFrame.new(1, 3, 0) * CFrame.Angles(0, 0, 0.4), rgb(90, 180, 60))

m = model("cytryna")
jajo(m, V(3.2, 2.5, 2.5), CFrame.new(), rgb(255, 232, 60))
jajo(m, V(0.9, 0.7, 0.7), CFrame.new(1.6, 0, 0), rgb(255, 226, 50))
jajo(m, V(0.9, 0.7, 0.7), CFrame.new(-1.6, 0, 0), rgb(255, 226, 50))

m = model("papryczka")
for i = 0, 6 do
	local t = i / 6
	local p = V(-1.6 + 3.4 * t, 0.7 * math.sin(t * 2.6), 0)
	if i > 0 then
		local t0 = (i - 1) / 6
		pret(m, 1.3 * (1 - t0 * 0.85), V(-1.6 + 3.4 * t0, 0.7 * math.sin(t0 * 2.6), 0), p, rgb(225, 30, 20))
	end
	kula(m, 1.3 * (1 - t * 0.85), p, rgb(225, 30, 20))
end
pret(m, 0.35, V(-1.9, 0, 0), V(-2.8, 0.5, 0), rgb(70, 150, 50))

m = model("cola")
krazek(m, 3, 1.8, 0, rgb(120, 40, 25))
krazek(m, 0.2, 1.5, 1.6, rgb(205, 205, 210))
krazek(m, 0.2, 1.5, -1.6, rgb(205, 205, 210))
krazek(m, 0.7, 1.84, 0.1, BIALY)

m = model("kwas") -- porcja kwasu, kolor daje serwer
local kropla = kula(m, 2.2, Vector3.zero, BIALY)
kropla.Name, kropla.Transparency = "plyn", 0.15
for i = 1, 5 do
	local a = i * 1.7
	kula(m, 0.45, V(math.cos(a) * 0.9, math.sin(i) * 0.7, math.sin(a) * 0.9), BIALY).Name = "plyn"
end
wzory.Parent = RS

----------------------------------------------------------------- dobra bakteria brzucha: ksztalt nr 6 w BudowaWirusow
if RS.NosWzory:FindFirstChild("zoladkowy") then RS.NosWzory.zoladkowy:Destroy() end
require(game.ServerStorage.BudowaWirusow:Clone()).zbuduj(6).Parent = RS.NosWzory

----------------------------------------------------------------- zdarzenie i stan
if not RS:FindFirstChild("BrzuchZdarzenie") then
	local z = Instance.new("RemoteEvent")
	z.Name = "BrzuchZdarzenie"
	z.Parent = RS
end
if not RS:FindFirstChild("BrzuchStan") then
	local s = Instance.new("Folder")
	s.Name = "BrzuchStan"
	s.Parent = RS
end

----------------------------------------------------------------- guma na wyjsciu
if workspace:FindFirstChild("BrzuchLevel") then workspace.BrzuchLevel:Destroy() end
local level = Instance.new("Folder")
level.Name = "BrzuchLevel"
level.Parent = workspace
local ROZ, ROZ2 = rgb(255, 120, 185), rgb(238, 88, 160)
local guma = Instance.new("Model")
guma.Name = "Guma"
local SR = V(324, -349.5, 88)
local srodek = cz(guma, Enum.PartType.Ball, Vector3.one * 17, CFrame.new(SR), ROZ, "Srodek")
srodek.CanCollide, srodek.CanQuery, srodek.Reflectance = true, true, 0.04
guma.PrimaryPart = srodek
for i = 1, 16 do -- grudy
	local a, e = i * 2.39996, los:NextNumber(-0.7, 0.9)
	local d = V(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
	local r = los:NextNumber(5, 8)
	local g = kula(guma, r, SR + d * (9.6 - r / 3), ROZ:Lerp(ROZ2, los:NextNumber()))
	g.CanCollide, g.Name = true, "gruda"
end
for i = 1, 11 do -- ciagnace sie nitki do scian
	local a = i / 11 * math.pi * 2
	local kon = V(332, -349 + math.sin(a) * 15, 88 + math.cos(a) * 17)
	if kon.Y > -357 then
		pret(guma, los:NextNumber(0.7, 1.6), SR + V(2, math.sin(a) * 6, math.cos(a) * 6), kon, ROZ2)
		kula(guma, los:NextNumber(2.2, 3.4), kon, ROZ2)
	end
end
for i = 1, 7 do -- kaluze na podlodze
	local a = math.pi / 2 + i / 7 * math.pi
	cz(guma, Enum.PartType.Cylinder, V(0.5, los:NextNumber(3, 6), los:NextNumber(3, 6)), CFrame.new(SR.X + math.cos(a) * 9, -357.9, 88 + math.sin(a) * 9) * STOI, ROZ2)
end
local hum = Instance.new("Humanoid") -- dzieki niemu trafia ja przycisk ATTACK
hum.EvaluateStateMachine, hum.RequiresNeck, hum.BreakJointsOnDeath = false, false, false
hum.HealthDisplayType, hum.DisplayDistanceType = Enum.HumanoidHealthDisplayType.AlwaysOff, Enum.HumanoidDisplayDistanceType.None
hum.Parent = guma
guma:SetAttribute("TylkoSuper", true) -- zwykle plucie nic nie robi (NosWalkaSerwer)
guma.Parent = level

----------------------------------------------------------------- wyjscie do jelit: dziura w scianie i krotki tunel
local pokoj = brzuch["10 odzwiernik"]
if brzuch:FindFirstChild("jelita wejscie") then brzuch["jelita wejscie"]:Destroy() end
local tunel = Instance.new("Model")
tunel.Name = "jelita wejscie"
tunel.Parent = brzuch
local PRECYZJA = Enum.CollisionFidelity.PreciseConvexDecomposition
local function otwor(x0, x1) return cz(workspace, Enum.PartType.Cylinder, V(x1 - x0, 17, 17), CFrame.new((x0 + x1) / 2, -352, 88), BIALY) end
if not pokoj.sciana:GetAttribute("OtworDoJelit") then
	local stara, noz = pokoj.sciana, otwor(328, 341)
	local nowa = stara:SubtractAsync({ noz }, PRECYZJA, Enum.RenderFidelity.Precise)
	noz:Destroy()
	nowa.Name, nowa.UsePartColor, nowa.Color, nowa.Anchored = "sciana", true, stara.Color, true
	nowa.Material, nowa.MaterialVariant, nowa.Reflectance = stara.Material, stara.MaterialVariant, stara.Reflectance
	nowa.CustomPhysicalProperties, nowa.CastShadow = stara.CustomPhysicalProperties, stara.CastShadow
	for _, t in stara:GetChildren() do
		if not nowa:FindFirstChild(t.Name) or t:IsA("Texture") then t:Clone().Parent = nowa end
	end
	nowa:SetAttribute("OtworDoJelit", true)
	stara:Destroy()
	nowa.Parent = pokoj
end
local JELITO = rgb(214, 138, 118)
local blok = cz(workspace, Enum.PartType.Block, V(52, 30, 30), CFrame.new(366, -352, 88), JELITO)
local noz = otwor(338, 394) -- na koncu otwarte, dalej jest Workspace.Jelita
local rura = blok:SubtractAsync({ noz }, PRECYZJA, Enum.RenderFidelity.Precise)
blok:Destroy()
noz:Destroy()
rura.Name, rura.UsePartColor, rura.Color, rura.Material = "sciana", true, JELITO, Enum.Material.SmoothPlastic
rura.Anchored, rura.CanCollide, rura.CanQuery = true, true, true
for _, t in pokoj.sciana:GetChildren() do if t:IsA("Texture") then t:Clone().Parent = rura end end
rura:SetAttribute("Otwarty", true)
rura.Parent = tunel
local pod = cz(tunel, Enum.PartType.Block, V(52, 4, 16), CFrame.new(366, -360, 88), rgb(204, 124, 108), "podloga")
pod.CanCollide, pod.CanQuery = true, true
for _, t in pokoj.podloga:GetChildren() do if t:IsA("Texture") then t:Clone().Parent = pod end end
for k = 0, 4 do -- pierscienie fald
	local x = 345 + k * 9
	for i = 1, 16 do
		local a, b = i / 16 * math.pi * 2, (i + 1) / 16 * math.pi * 2
		local f = pret(tunel, 2.2, V(x, -352 + math.sin(a) * 8.4, 88 + math.cos(a) * 8.4), V(x, -352 + math.sin(b) * 8.4, 88 + math.cos(b) * 8.4), rgb(226, 150, 128))
		f.Material, f.Name = Enum.Material.Leather, "falda"
	end
end
for _, x in { 350, 374 } do
	local l = cz(tunel, Enum.PartType.Block, Vector3.one, CFrame.new(x, -346, 88), BIALY, "lampa")
	l.Transparency = 1
	local s = Instance.new("PointLight")
	s.Color, s.Range, s.Brightness = rgb(255, 226, 205), 26, 0.6
	s.Parent = l
end
do -- sciana na koncu korytarza: droga do jelit jest zamknieta, dopoki gracz nie przejdzie oczu (BrzuchDane.JELITA_OTWARTE)
	if brzuch:FindFirstChild("zapora do jelit") then brzuch["zapora do jelit"]:Destroy() end
	local wzor = rura
	local zapora = cz(brzuch, Enum.PartType.Cylinder, V(8, 17.6, 17.6), CFrame.new(386, -352, 88), wzor.Color, "zapora do jelit")
	zapora.Material = wzor.Material
	zapora.CanCollide, zapora.CanQuery, zapora.Reflectance, zapora.CastShadow = true, true, wzor.Reflectance, wzor.CastShadow
	for _, t in wzor:GetChildren() do if t:IsA("Texture") then t:Clone().Parent = zapora end end
end
do -- ulepszenie wirusa na koncu korytarza: maly fioletowy wirus z korona (Wirus po brzuchu) w swiecacej bance (kreci nim BrzuchKlient, daje BrzuchSerwer)
	local level = workspace.BrzuchLevel
	if level:FindFirstChild("Ulepszenie") then level.Ulepszenie:Destroy() end
	local m, P = game.ReplicatedStorage["Wirus po brzuchu"]:Clone(), V(376, -353, 88)
	m.Name = "Ulepszenie"
	m:ScaleTo(0.9)
	for _, c in m:GetDescendants() do
		if c:IsA("BasePart") then c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery, c.CastShadow = true, false, false, false, false end
	end
	m:PivotTo(CFrame.new(P) * CFrame.Angles(0, math.rad(90), 0))
	local banka = cz(m, Enum.PartType.Ball, Vector3.one * 5.6, CFrame.new(P), rgb(150, 255, 120), "Banka")
	banka.Material, banka.Transparency = Enum.Material.Neon, 0.85
	local swiatlo = Instance.new("PointLight")
	swiatlo.Color, swiatlo.Range, swiatlo.Brightness = rgb(170, 255, 130), 18, 0.8
	swiatlo.Parent = banka
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffsetWorldSpace, g.MaxDistance, g.LightInfluence = UDim2.fromScale(9, 2.4), V(0, 4.2, 0), 60, 0
	local n = Instance.new("TextLabel")
	n.Size, n.BackgroundTransparency, n.TextScaled, n.Font = UDim2.fromScale(1, 1), 1, true, Enum.Font.FredokaOne
	n.Text, n.TextColor3 = "VIRUS KING UPGRADE\n+15% damage, +15% health", rgb(200, 255, 150)
	local o = Instance.new("UIStroke")
	o.Thickness, o.Color = 2, rgb(20, 60, 15)
	o.Parent = n
	n.Parent = g
	g.Parent = banka
	m.PrimaryPart = banka
	m:SetAttribute("Miejsce", P)
	m.Parent = level
end
do -- nitki gumy do scian i grudy przy podlodze
	local guma, los = workspace.BrzuchLevel.Guma, Random.new(3)
	local SR, ROZ, ROZ2 = Vector3.new(324, -349.5, 88), Color3.fromRGB(255, 120, 185), Color3.fromRGB(238, 88, 160)
	for _, p in guma:GetChildren() do if p.Name == "czesc" and p.Position.Y > -357.5 then p:Destroy() end end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Brzuch["10 odzwiernik"].sciana }
	local function cz(ksztalt, rozmiar, cf, kolor, nazwa, twarda)
		local p = Instance.new("Part")
		p.Shape, p.Size, p.CFrame, p.Color, p.Name = ksztalt, rozmiar, cf, kolor, nazwa
		p.Material, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = Enum.Material.SmoothPlastic, true, twarda, false, false, false
		p.Parent = guma
	end
	for i = 1, 13 do
		local a = i / 13 * math.pi * 2
		local h = workspace:Raycast(SR, Vector3.new(0.15, math.sin(a), math.cos(a)) * 60, rp)
		if h and h.Position.Y > -356 then
			local d = los:NextNumber(0.9, 1.9)
			local od = SR + (h.Position - SR).Unit * 6
			cz(Enum.PartType.Cylinder, Vector3.new((h.Position - od).Magnitude, d, d), CFrame.lookAt((od + h.Position) / 2, h.Position, Vector3.xAxis) * CFrame.Angles(0, math.pi / 2, 0), ROZ2, "nitka", false)
			cz(Enum.PartType.Ball, Vector3.one * d * 2, CFrame.new(h.Position), ROZ2, "nitka", false)
		end
	end
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		cz(Enum.PartType.Ball, Vector3.one * los:NextNumber(5, 7.5), CFrame.new(SR.X + math.cos(a) * 6, -356, 88 + math.sin(a) * 6), ROZ:Lerp(ROZ2, los:NextNumber()), "gruda", true)
	end
end
return "ok, wzory " .. #wzory:GetChildren() .. ", guma " .. #guma:GetChildren()
