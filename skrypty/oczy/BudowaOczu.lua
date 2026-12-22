-- BUDOWA OCZU. Bryly oczu (Workspace.Oczy): sala nerwow, dwa oczodoly, dwie galki, male pokoje i przejscia. Uruchamiane raz w Studio (Edit), potem WygladOczu. To nie jest skrypt gry.
-- UWAGA: ponowne uruchomienie kasuje caly Workspace.Oczy razem z tym, co ktos tam dolozyl.
local V, rgb = Vector3.new, Color3.fromRGB
local Dane = loadstring(game.ReplicatedStorage.OczyDane.Source)()
local F, S = Dane.PODLOGA, Dane.SKALA
-- kule oczodolu w ukladzie oka (przed skala): x, y, promien. Srodek galki: 95, 20
local OCZODOL = { { 0, 12, 18 }, { 16, 14, 23 }, { 32, 16, 29 }, { 48, 17, 35 }, { 64, 18, 41 }, { 80, 19, 47 }, { 96, 20, 50 } }
local WYS, PROM = 7, 10 -- przejscia miedzy pokojami: wysokosc osi i promien
local PCD, PREC = Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise
local TARCIE = PhysicalProperties.new(1, 2, 0, 100, 1)
local TK = "Sciana naczynia"

local function czesc(ksztalt, rozmiar, cf, kolor)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Anchored, p.Color = ksztalt, rozmiar, cf, true, kolor or Color3.new(1, 1, 1)
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.CustomPhysicalProperties = Enum.Material.SmoothPlastic, TARCIE
	return p
end
local function kula(poz, r) return czesc(Enum.PartType.Ball, Vector3.one * r * 2, CFrame.new(poz)) end
local function walec(a, b, r)
	return czesc(Enum.PartType.Cylinder, V((b - a).Magnitude, r * 2, r * 2), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
end
local function krag(poz, r, gr, kolor, nazwa, rodzic)
	local p = czesc(Enum.PartType.Cylinder, V(gr, r * 2, r * 2), CFrame.new(poz - V(0, gr / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), kolor)
	p.Name, p.MaterialVariant, p.Parent = nazwa, TK, rodzic
	return p
end
local function odejmij(a, noze, nazwa, kolor, wariant, rodzic)
	a.Parent = workspace
	for _, n in noze do n.Parent = workspace end
	local ok, u = pcall(a.SubtractAsync, a, noze, PCD, PREC)
	a:Destroy()
	for _, n in noze do n:Destroy() end
	if not ok then error(nazwa .. ": " .. tostring(u)) end
	u.Name, u.UsePartColor, u.Color, u.Anchored, u.Material = nazwa, true, kolor, true, Enum.Material.SmoothPlastic
	if wariant then u.MaterialVariant = TK end
	u.CustomPhysicalProperties, u.SmoothingAngle = TARCIE, 40
	u.Parent = rodzic
	return u
end

if workspace:FindFirstChild("Oczy") then workspace.Oczy:Destroy() end
local oczy = Instance.new("Model")
oczy.Name, oczy.Parent = "Oczy", workspace
local pokoje, przejscia = Instance.new("Model"), Instance.new("Model")
pokoje.Name, pokoje.Parent, przejscia.Name, przejscia.Parent = "pokoje", oczy, "przejscia", oczy

----------------------------------------------------------------- przejscia
-- odleglosc sciany oczodolu od jego osi, na wysokosci przejscia, w miejscu u
local function scianaOczodolu(u)
	local naj = 0
	for _, k in OCZODOL do
		local x, y, r = k[1] * S, k[2] * S, k[3] * S
		local q = r * r - (u - x) ^ 2 - (WYS - y) ^ 2
		if q > 0 then naj = math.max(naj, math.sqrt(q)) end
	end
	return naj
end
local TUNELE = {} -- a, b: konce osi, r: promien, wys
local P = Dane.POKOJE
local function promien(p) return math.sqrt((p.r - 1) ^ 2 - (p.r * 0.36 - WYS) ^ 2) end
local function miedzy(p, q) -- dwa male pokoje
	local a, b = p.srodek + V(0, WYS, 0), q.srodek + V(0, WYS, 0)
	local d = (b - a).Unit
	table.insert(TUNELE, { a + d * promien(p), b - d * promien(q), PROM })
end
-- sasiedzi w tym samym rzedzie i w sasiednich rzedach po tej samej stronie
for i, p in P do
	for j = i + 1, #P do
		local q = P[j]
		if (p.w == q.w and math.abs(p.u - q.u) < 80) or (p.u == q.u and p.w ~= q.w and math.abs(p.w - q.w) < 80) then miedzy(p, q) end
	end
end
miedzy(P[1], P[2])
for i, p in P do
	if i < 3 or i == 6 or p.u > 230 or math.abs(p.w) > 300 then continue end
	for _, s in if p.w == 0 then { 1, -1 } else { math.sign(p.w) } do
		local doSrodka = if p.w == 0 then s else -s
		local a = p.srodek + V(0, WYS, doSrodka * promien(p))
		local b = Dane.punkt(p.u, s * Dane.BOK - doSrodka * scianaOczodolu(p.u), WYS)
		table.insert(TUNELE, { a, b, PROM })
	end
end
for _, s in { 1, -1 } do -- szerokie korytarze nerwu wzrokowego: z sali do obu oczodolow
	table.insert(TUNELE, { Dane.punkt(0, s * 38, 14), Dane.punkt(0, s * (Dane.BOK - 34), 14), 20 })
end
local function noze(margines)
	local t = {}
	for _, k in TUNELE do
		local d = (k[2] - k[1]).Unit * margines
		table.insert(t, walec(k[1] - d, k[2] + d, k[3]))
	end
	return t
end
local function blisko(lista, srodek, polowa) -- zostawia tylko noze, ktore siegaja bryly
	local t = {}
	for _, n in lista do
		local d = (n.Position - srodek):Abs() - polowa
		local zasieg = n.Size.Magnitude / 2
		if math.max(d.X, d.Y, d.Z) < zasieg then table.insert(t, n) else n:Destroy() end
	end
	return t
end
local rury = Instance.new("Model")
rury.Name, rury.Parent = "rury", przejscia
for i, k in TUNELE do
	local d = (k[2] - k[1]).Unit
	odejmij(walec(k[1] + d * 0.4, k[2] - d * 0.4, k[3] + 1.6), { walec(k[1] - d * 9, k[2] + d * 9, k[3]) }, "rura " .. i, if k[3] > 15 then rgb(232, 160, 130) else rgb(238, 150, 132), true, rury)
	if i % 6 == 0 then task.wait() end
end

----------------------------------------------------------------- male pokoje: kopula i kolorowa podloga
for i, p in P do
	local m = Instance.new("Model")
	m.Name, m.Parent = p.id, pokoje
	local c = p.srodek + V(0, p.r * 0.36, 0)
	local t = { kula(c, p.r - 1) }
	for _, n in blisko(noze(6), c, Vector3.one * p.r) do table.insert(t, n) end
	if i == 1 then table.insert(t, walec(V(-240, F + 5.5, 303), V(-318, F + 5.5, 303), 7)) end
	odejmij(kula(c, p.r + 1), t, "sciana", p.sc, true, m)
	krag(p.srodek + V(0, 0.12, 0), math.sqrt((p.r - 0.2) ^ 2 - (p.r * 0.36) ^ 2), 2, p.po, "podloga", m)
	task.wait()
end

----------------------------------------------------------------- wspolna, rowna podloga
local function plyta(x0, x1, z0, z1, nazwa, kolor)
	local p = czesc(Enum.PartType.Block, V(math.abs(x1 - x0), 8, z1 - z0), CFrame.new((x0 + x1) / 2, F - 4, (z0 + z1) / 2), kolor)
	p.Name, p.MaterialVariant, p.Parent = nazwa, TK, przejscia
end
plyta(-405, -762, 303 - 400, 303 + 400, "podloga", rgb(232, 176, 142))
plyta(-308, -406, 303 - 32, 303 + 32, "podloga", rgb(238, 160, 142))

----------------------------------------------------------------- oczodoly: cztery bloki na oko, w srodku jama z kul
for _, s in { 1, -1 } do
	local m = Instance.new("Model")
	m.Name = if s == 1 then "oko prawe" else "oko lewe"
	m.Parent = oczy
	local function q(x, y, z) return Dane.punkt(x * S, s * (Dane.BOK + (z or 0) * S), y * S) end
	for _, b in { { -45, 130, 0, 104 }, { -45, 130, -104, 0 }, { 130, 300, 0, 104 }, { 130, 300, -104, 0 } } do
		local sr = Dane.punkt((b[1] + b[2]) / 2, s * (Dane.BOK + (b[3] + b[4]) / 2), 67)
		local wym = V(b[2] - b[1], 150, 104)
		local t = blisko(noze(4), sr, wym / 2)
		for _, k in OCZODOL do table.insert(t, kula(q(k[1], k[2]), k[3] * S)) end
		odejmij(czesc(Enum.PartType.Block, wym, CFrame.new(sr)), t, "sciana", rgb(228, 160, 134), true, m)
		task.wait()
	end
	-- galka
	local c = q(95, 20)
	local function w(x0, x1, y, r) return walec(q(x0, y), q(x1, y), r * S) end
	odejmij(kula(c, 39 * S), { kula(c, 37.4 * S), w(45, 75, 4.5, 5), w(113, 142, 20, 26) }, "twardowka", rgb(240, 234, 226), false, m)
	odejmij(kula(c, 37.6 * S), { kula(c, 36 * S), w(45, 75, 4.5, 5), w(113, 142, 20, 26) }, "siatkowka", rgb(255, 128, 74), true, m)
	odejmij(w(106, 112, 20, 52), { kula(c, 37.5 * S) }, "przegroda", rgb(236, 196, 150), true, m)
	odejmij(w(113, 114.4, 20, 32.4), { w(108, 120, 20, 7.5), w(108, 120, 4.5, 5) }, "teczowka", rgb(44, 104, 168), false, m)
	-- kolizja unii z dwoma otworami zatyka przejscie, wiec teczowka ma osobne, niewidzialne bloki
	m.teczowka.CanCollide = false
	for _, b in { { 0, 104, 10, 66 }, { 0, 104, -66, -10 }, { 19, 26, -10, 10 } } do
		local p = czesc(Enum.PartType.Block, V(2.8, b[2] - b[1], b[4] - b[3]), CFrame.new(Dane.punkt(227.4, s * Dane.BOK + (b[3] + b[4]) / 2, (b[1] + b[2]) / 2)))
		p.Name, p.Transparency, p.CanQuery, p.CastShadow, p.Parent = "kolizja teczowki", 1, false, false, m
	end
	local rog = q(105, 20)
	local ro = odejmij(kula(rog, 30.6 * S), { kula(rog, 30 * S), w(60, 119, 20, 34) }, "rogowka", rgb(215, 238, 255), false, m)
	ro.Transparency = 0.8
	local sw = odejmij(kula(rog, 33.4 * S), { kula(rog, 32 * S), w(60, 117, 20, 40) }, "swiatlo z zewnatrz", rgb(176, 214, 250), false, m)
	sw.Material = Enum.Material.Neon
	krag(q(95, 0) + V(0, 0.12, 0), 33 * S, 2, rgb(240, 124, 80), "dno oka", m)
	task.wait()
end

----------------------------------------------------------------- tunel z komory za kamieniem
local function T(x) return V(x, F + 5.5, 303) end
odejmij(walec(T(-251.2), T(-309.5), 9), { walec(T(-240), T(-320), 7) }, "tunel", rgb(235, 125, 112), true, przejscia)
local pt = czesc(Enum.PartType.Block, V(60, 1.6, 9.4), CFrame.new(-280, F - 0.8, 303), rgb(255, 190, 170))
pt.Name, pt.MaterialVariant, pt.Parent = "podloga tunelu", TK, przejscia
-- komora za kamieniem od nowa, z dwoma otworami (wyciecie drugiego otworu w starej psulo jej kolizje)
local wej = workspace.Nos["Wejscie do oczu"]
if not wej.komora:GetAttribute("OtworDoOczu") then
	local stara = wej.komora
	local kopia = stara:Clone()
	kopia.Name, kopia.Parent = "Komora przed otwarciem oczu (kopia)", game.ServerStorage
	local c = V(-236.8, 120.04, 303)
	local nowa = odejmij(kula(c, 17), { kula(c, 15.35), walec(V(-208, 115.64, 303), V(-224, 115.64, 303), 6), walec(T(-246), T(-262), 7) }, "komora", stara.Color, true, wej)
	nowa.CastShadow = stara.CastShadow
	nowa:SetAttribute("OtworDoOczu", true)
	stara:Destroy()
end
-- okno na tunel w niewidzialnej zaporze nosa
for _, z in workspace.Krwiobieg.Zapory:GetChildren() do
	if z.Name == "nos zachod" and math.abs(z.Position.Y - 170.5) < 0.1 and z.Size.Z > 200 then
		for _, w in { { 114, 227, 171, 285 }, { 114, 227, 321, 407 }, { 130, 227, 285, 321 } } do
			local n = z:Clone()
			n.Size, n.CFrame = V(2, w[2] - w[1], w[4] - w[3]), CFrame.new(-273, (w[1] + w[2]) / 2, (w[3] + w[4]) / 2)
			n.Parent = z.Parent
		end
		z:Destroy()
	end
end
return #oczy:GetDescendants() .. " tuneli " .. #TUNELE
