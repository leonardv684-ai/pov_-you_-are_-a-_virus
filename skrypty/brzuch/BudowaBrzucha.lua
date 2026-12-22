-- Budowa wnetrza zoladka (Workspace.Brzuch). Uruchamiane raz w Studio, w trybie Edit. To nie jest skrypt gry.
-- UWAGA: ponowne uruchomienie kasuje caly Workspace.Brzuch i buduje go od nowa, razem z tym, co ktos tam dolozyl.
-- Kazdy pokoj to prostopadloscian z wycietym srodkiem. Pokoje stykaja sie scianami, wiec nie ma dziur na zewnatrz.
local V = Vector3.new
local GORA, SRODEK, POL, DOL = -320, -346, -333, -358 -- wysokosci podlog
local TARCIE = PhysicalProperties.new(1, 2, 0, 100, 1)
local los = Random.new(7)
local wzorSciany = workspace.Nos.sciany:FindFirstChild("Sciana w nosie")

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
-- box: x0, x1, z0, z1, sufit; kule: srodek i promien wycinanych kul
local POKOJE = {
	{ id = "01 wpust", box = { -30, 50, 58, 118, -276 }, dol = GORA, kolor = rgb(214, 120, 112), fald = rgb(236, 142, 130),
		kule = { { 0, -308, 88, 27 }, { 20, -308, 88, 27 } }, swiatlo = rgb(255, 190, 150) },
	{ id = "02 dno zoladka", box = { -50, 50, 118, 218, -255 }, dol = POL, kolor = rgb(205, 105, 118), fald = rgb(232, 135, 145),
		kule = { { 0, -310, 168, 47 } }, swiatlo = rgb(255, 170, 170) },
	{ id = "03 gruczoly", box = { -50, 50, -42, 58, -268 }, dol = POL, kolor = rgb(200, 120, 95), fald = rgb(235, 160, 120),
		kule = { { 0, -316, 8, 42 } }, swiatlo = rgb(255, 205, 130), moc = 1.4 },
	{ id = "04 trzon", box = { 50, 190, 28, 148, -264 }, dol = SRODEK, kolor = rgb(196, 88, 88), fald = rgb(228, 118, 112),
		kule = { { 110, -326, 88, 56 }, { 130, -326, 88, 56 } }, swiatlo = rgb(255, 175, 140) },
	{ id = "05 jezioro kwasu", box = { 50, 190, 148, 238, -282 }, dol = SRODEK, kolor = rgb(176, 112, 78), fald = rgb(212, 146, 96),
		kule = { { 95, -330, 193, 42 }, { 120, -330, 193, 42 }, { 145, -330, 193, 42 } }, swiatlo = rgb(205, 235, 90) },
	{ id = "06 labirynt fald", box = { 50, 190, -62, 28, -282 }, dol = SRODEK, kolor = rgb(188, 78, 96), fald = rgb(230, 112, 124),
		kule = { { 95, -330, -17, 42 }, { 120, -330, -17, 42 }, { 145, -330, -17, 42 } }, swiatlo = rgb(255, 150, 160) },
	{ id = "07 przedodzwiernik", box = { 190, 280, 38, 138, -294 }, dol = DOL, kolor = rgb(190, 96, 80), fald = rgb(226, 130, 104),
		kule = { { 235, -342, 88, 42 } }, swiatlo = rgb(255, 180, 130) },
	{ id = "08 dolki", box = { 190, 280, 138, 228, -306 }, dol = DOL, kolor = rgb(196, 110, 128), fald = rgb(234, 146, 156),
		kule = { { 235, -346, 183, 32 }, { 268, -352, 183, 10 }, { 258, -352, 206, 10 }, { 235, -352, 216, 10 }, { 212, -352, 208, 10 }, { 259, -352, 161, 10 } },
		swiatlo = rgb(255, 185, 200), moc = 1.1 },
	{ id = "09 wrzod", box = { 190, 280, -52, 38, -302 }, dol = DOL, kolor = rgb(150, 58, 62), fald = rgb(190, 78, 74),
		kule = { { 235, -344, -7, 37 } }, swiatlo = rgb(255, 95, 70), moc = 1 },
	{ id = "10 odzwiernik", box = { 280, 340, 58, 118, -316 }, dol = DOL, kolor = rgb(200, 100, 92), fald = rgb(238, 136, 120),
		kule = { { 310, -347, 88, 26 } }, swiatlo = rgb(255, 170, 120), moc = 1.1 },
}
-- przejscia: srodek na granicy pokoi, os, wysokosc wyzszej podlogi, spadek (rampa w strone osi)
local PRZEJSCIA = {
	{ V(50, GORA, 88), Vector3.xAxis, 26, 58 }, -- wpust -> trzon
	{ V(10, GORA, 118), Vector3.zAxis, 13, 28 }, -- wpust -> dno
	{ V(10, GORA, 58), -Vector3.zAxis, 13, 28 }, -- wpust -> gruczoly
	{ V(50, POL, 190), Vector3.xAxis, 13, 28 }, -- dno -> jezioro
	{ V(50, POL, -12), Vector3.xAxis, 13, 28 }, -- gruczoly -> labirynt
	{ V(120, SRODEK, 148), Vector3.zAxis, 0, 0 }, -- trzon -> jezioro
	{ V(120, SRODEK, 28), -Vector3.zAxis, 0, 0 }, -- trzon -> labirynt
	{ V(190, SRODEK, 88), Vector3.xAxis, 12, 28 }, -- trzon -> przedodzwiernik
	{ V(190, SRODEK, 188), Vector3.xAxis, 12, 28 }, -- jezioro -> dolki
	{ V(190, SRODEK, -12), Vector3.xAxis, 12, 28 }, -- labirynt -> wrzod
	{ V(240, DOL, 138), Vector3.zAxis, 0, 0 }, -- przedodzwiernik -> dolki
	{ V(240, DOL, 38), -Vector3.zAxis, 0, 0 }, -- przedodzwiernik -> wrzod
	{ V(280, DOL, 88), Vector3.xAxis, 0, 0 }, -- przedodzwiernik -> odzwiernik
}
local R, NAD = 8, 6 -- promien przejscia i wysokosc jego srodka nad podloga

local function czesc(klasa, rozmiar, cf, kolor)
	local p = Instance.new(klasa)
	p.Size, p.CFrame, p.Anchored = rozmiar, cf, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.MaterialVariant = Enum.Material.SmoothPlastic, "Sciana naczynia"
	p.Color = kolor or Color3.new(1, 1, 1)
	p.CustomPhysicalProperties = TARCIE
	return p
end
local function kula(srodek, r, kolor)
	local p = czesc("Part", Vector3.one * r * 2, CFrame.new(srodek), kolor)
	p.Shape = Enum.PartType.Ball
	p.Name = "Kulka"
	return p
end
local function walec(a, b, r)
	local p = czesc("Part", V((b - a).Magnitude, r * 2, r * 2), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0))
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function ozdoba(p)
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	return p
end
local function wytnij(z, noze)
	for _, n in noze do n.Parent = workspace end
	z.Parent = workspace
	local u = z:SubtractAsync(noze, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise)
	for _, n in noze do n:Destroy() end
	u.UsePartColor, u.Color, u.Anchored = true, z.Color, true
	u.Material, u.MaterialVariant = Enum.Material.SmoothPlastic, "Sciana naczynia"
	u.CustomPhysicalProperties = TARCIE
	z:Destroy()
	return u
end

-- odleglosc od przejsc i ramp: tam nie stawiamy ozdob ani przeszkod
local function luz(p)
	local naj = math.huge
	for _, t in PRZEJSCIA do
		local a = t[1] - t[2] * 14 + V(0, NAD, 0)
		local b = t[1] + t[2] * (t[4] + 14) + V(0, NAD - t[3], 0)
		local d = b - a
		local k = math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1)
		naj = math.min(naj, (p - a - d * k).Magnitude)
	end
	local a, b = V(-34, -314.5, 88), V(-14, -314.5, 88)
	return math.min(naj, (p - a - (b - a) * math.clamp((p.X - a.X) / 20, 0, 1)).Magnitude)
end

if workspace:FindFirstChild("Brzuch") then workspace.Brzuch:Destroy() end
local brzuch = Instance.new("Model")
brzuch.Name = "Brzuch"
brzuch.Parent = workspace

for _, P in POKOJE do
	local x0, x1, z0, z1, sufit = table.unpack(P.box)
	local m = Instance.new("Model")
	m.Name = P.id
	m.Parent = brzuch
	local function grupa(nazwa)
		local g = Instance.new("Model")
		g.Name = nazwa
		g.Parent = m
		return g
	end

	------------------------------------------------------------- sciana i podloga
	local noze = {}
	for _, k in P.kule do table.insert(noze, kula(V(k[1], k[2], k[3]), k[4])) end
	for _, t in PRZEJSCIA do
		local s, os = t[1] + V(0, NAD, 0), t[2]
		local styka = s.X >= x0 - 1 and s.X <= x1 + 1 and s.Z >= z0 - 1 and s.Z <= z1 + 1
		if not styka then continue end
		table.insert(noze, walec(s - os * 26, s + os * 26, R))
		if t[3] > 0 then table.insert(noze, walec(s - os * 2, s + os * t[4] - V(0, t[3], 0), R)) end
	end
	if P.id == "01 wpust" then table.insert(noze, walec(V(-31, -314.5, 88), V(-10, -314.5, 88), 5.5)) end
	local sciana = wytnij(czesc("Part", V(x1 - x0, sufit - P.dol, z1 - z0), CFrame.new((x0 + x1) / 2, (sufit + P.dol) / 2, (z0 + z1) / 2), P.kolor), noze)
	sciana.Name = "sciana"
	sciana.Parent = m

	local podloga = czesc("Part", V(x1 - x0, 12, z1 - z0), CFrame.new((x0 + x1) / 2, P.dol - 6, (z0 + z1) / 2), P.kolor:Lerp(Color3.new(1, 1, 1), 0.08))
	if P.id == "05 jezioro kwasu" then podloga = wytnij(podloga, { kula(V(135, SRODEK + 74, 193), 80) }) end
	if P.id == "09 wrzod" then podloga = wytnij(podloga, { kula(V(240, DOL + 26, -7), 31) }) end
	podloga.Name = "podloga"
	podloga.Parent = m
	task.wait()

	------------------------------------------------------------- faldy z elementu "Sciana w nosie"
	local faldy = grupa("faldy")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { sciana }
	local s = Vector3.zero
	local r = 0
	for i, k in P.kule do
		if i > 1 and k[4] < P.kule[1][4] then break end
		s += V(k[1], k[2], k[3])
		r = i
	end
	s /= r
	local promien = P.kule[1][4]
	local ile = math.floor(promien * 0.52) -- ile pasow dookola
	local function trafienie(az, el)
		local kier = V(math.cos(az) * math.cos(el), math.sin(el), math.sin(az) * math.cos(el))
		local h = workspace:Raycast(s, kier * 200, rp)
		return h and h.Position, h and h.Normal
	end
	local od = -math.asin(math.clamp((s.Y - P.dol) / promien, 0, 1)) * 0.8
	local KROKI = 5
	for i = 1, ile do
		local az = i / ile * math.pi * 2
		local faza = los:NextNumber(-0.3, 0.3)
		for k = 1, KROKI do
			-- pas faluje w bok, a kawalki zachodza na siebie
			local e1, e2 = od + (k - 1) * (1.2 - od) / KROKI, od + k * (1.2 - od) / KROKI
			if k >= 4 and i % 2 == 0 then continue end -- przy suficie pasy sa blizej siebie
			local fala = 0.35 * math.pi * 2 / ile
			local a = trafienie(az + math.sin(e1 * 5 + faza) * fala, e1)
			local b, n = trafienie(az + math.sin(e2 * 5 + faza) * fala, e2)
			if not (a and b) or (a - b).Magnitude > promien * 0.8 or (a - b).Magnitude < 1 then continue end
			local sr = (a + b) / 2
			if math.min(luz(a), luz(b), luz(sr)) < R + 5 then continue end
			local wzdluz = (b - a).Unit
			local wGore = (sr - s) - wzdluz * (sr - s):Dot(wzdluz) -- lokalne +Y w sciane, wypukla strona do srodka
			local f = ozdoba(wzorSciany:Clone())
			f:ClearAllChildren()
			local szer = promien * math.cos(sr.Y > s.Y and (e1 + e2) / 2 or 0) * 0.15 + 2.5
			f.Size = V(szer, 3.4, (b - a).Magnitude * 1.22)
			f.CFrame = CFrame.fromMatrix(sr - wGore.Unit * 0.5, wGore.Unit:Cross(-wzdluz), wGore.Unit, -wzdluz)
			f.Color = P.fald:Lerp(P.kolor, los:NextNumber(0, 0.45))
			f.Parent = faldy
		end
	end

	------------------------------------------------------------- garby na podlodze (Kulka), wystaja najwyzej 1,6
	local kulki = grupa("kulki")
	if P.id ~= "05 jezioro kwasu" and P.id ~= "09 wrzod" then
		for _ = 1, 60 do
			if #kulki:GetChildren() >= promien / 4 then break end
			local p = V(los:NextNumber(x0 + 8, x1 - 8), P.dol, los:NextNumber(z0 + 8, z1 - 8))
			local rg = los:NextNumber(8, 14)
			if luz(p + V(0, 4, 0)) > R + 9 and not workspace:Raycast(p + V(0, 3, 0), (s - p - V(0, 3, 0)), rp) then
				local g = kula(p - V(0, rg - los:NextNumber(0.8, 1.6), 0), rg, P.fald:Lerp(P.kolor, 0.5))
				g.Parent = kulki
			end
		end
	end

	------------------------------------------------------------- swiatla
	local swiatla = grupa("swiatlo")
	local punkty = if promien > 50 then { V(75, -300, 88), V(120, -300, 88), V(165, -300, 88), V(120, -325, 50), V(120, -325, 126) }
		elseif #P.kule == 3 then { V(80, -322, s.Z), V(120, -318, s.Z), V(160, -322, s.Z) }
		else { s + V(0, promien * 0.25, 0), s + V(-promien * 0.5, -promien * 0.1, 0) }
	for _, p in punkty do
		local c = ozdoba(czesc("Part", Vector3.one, CFrame.new(p)))
		c.Name, c.Transparency = "swiatlo", 1
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Shadows = 60, P.moc or 1.7, P.swiatlo, false
		l.Parent = c
		c.Parent = swiatla
	end
	task.wait()
end

----------------------------------------------------------------- rampy i wience przejsc
local przejscia = Instance.new("Model")
przejscia.Name = "przejscia"
przejscia.Parent = brzuch
for _, t in PRZEJSCIA do
	local s, os, spadek, dlug = t[1], t[2], t[3], t[4]
	if spadek > 0 then
		local w = czesc("WedgePart", V(18, spadek, dlug), CFrame.lookAlong(s + os * dlug / 2 - V(0, spadek / 2, 0), os), rgb(222, 128, 116))
		w.Name = "rampa"
		w.Parent = przejscia
	end
	-- wieniec tam, gdzie przejscie wychodzi ze sciany, po obu stronach
	local bok = os:Cross(Vector3.yAxis)
	for _, strona in { -1, 1 } do
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		local lista = {}
		for _, m in brzuch:GetChildren() do if m:FindFirstChild("sciana") then table.insert(lista, m.sciana) end end
		rp.FilterDescendantsInstances = lista
		for i = 0, 10 do
			local kat = math.rad(-10 + i * 20)
			local prom = bok * math.cos(kat) + Vector3.yAxis * math.sin(kat)
			-- od srodka pokoju do sciany tuz obok otworu
			local start = s + V(0, NAD, 0) + prom * (R + 1.6) + os * strona * 34
			local h = workspace:Raycast(start, -os * strona * 34, rp)
			if h then
				local k = ozdoba(kula(h.Position, 1.9, rgb(240, 120, 112)))
				k.Name = "wieniec"
				k.Parent = przejscia
			end
		end
	end
end

-- maly klin wyrownuje prog miedzy przelykiem a zoladkiem
local prog = czesc("WedgePart", V(6, 1.1, 5), CFrame.lookAlong(V(-28, -319.45, 88), Vector3.xAxis), brzuch["01 wpust"].podloga.Color)
prog.Name = "prog"
prog.Parent = przejscia

----------------------------------------------------------------- wnetrza pokoi
local function dodaj(pokoj, p, nazwa)
	p.Name = nazwa or p.Name
	p.Parent = brzuch[pokoj].kulki
	return p
end

-- 02: babel gazu pod sufitem
for i = 1, 9 do
	local b = ozdoba(kula(V(los:NextNumber(-20, 20), los:NextNumber(-284, -270), 168 + los:NextNumber(-20, 20)), los:NextNumber(2, 5), rgb(255, 225, 200)))
	b.Material, b.MaterialVariant, b.Transparency = Enum.Material.Glass, "", 0.55
	dodaj("02 dno zoladka", b, "babel")
end
-- 03: gruczoly wisza z sufitu i stoja przy scianach
for i = 1, 16 do
	local kat = i / 16 * math.pi * 2
	local od = if i % 2 == 0 then 14 else 25
	local x, z = math.cos(kat) * od, 8 + math.sin(kat) * od
	local y = -316 + math.sqrt(42 ^ 2 - od ^ 2)
	local r = los:NextNumber(3, 5)
	dodaj("03 gruczoly", ozdoba(kula(V(x, y - 1, z), r, rgb(240, 175, 110))), "gruczol")
	dodaj("03 gruczoly", ozdoba(kula(V(x, y - r - 2, z), r * 0.6, rgb(250, 205, 120))), "gruczol")
end
-- 05: kwas, wyspy z kulek
local kwas = czesc("Part", V(1, 60, 60), CFrame.new(135, SRODEK - 1.3, 193) * CFrame.Angles(0, 0, math.pi / 2), rgb(190, 230, 50))
kwas.Shape = Enum.PartType.Cylinder
ozdoba(kwas)
kwas.Material, kwas.MaterialVariant, kwas.Transparency = Enum.Material.Neon, "", 0.35
dodaj("05 jezioro kwasu", kwas, "kwas")
for i = 1, 6 do
	local kat = i / 6 * math.pi * 2
	local p = V(135 + math.cos(kat) * 15, 0, 193 + math.sin(kat) * 15)
	dodaj("05 jezioro kwasu", kula(V(p.X, SRODEK - 6.4, p.Z), 7, rgb(205, 135, 95)), "wyspa")
end
dodaj("05 jezioro kwasu", kula(V(135, SRODEK - 9, 193), 10, rgb(205, 135, 95)), "wyspa")
for i = 1, 30 do -- brzeg jeziora
	local kat = i / 30 * math.pi * 2
	local r = los:NextNumber(3.2, 4.4)
	dodaj("05 jezioro kwasu", kula(V(135 + math.cos(kat) * 26, SRODEK - r + 0.9, 193 + math.sin(kat) * 26), r, rgb(212, 146, 96)), "brzeg")
end
-- 06: labirynt z plat "Sciana w nosie", z przejsciami na przemian
local function plat(x, z, kat, dlug)
	local f = wzorSciany:Clone()
	f:ClearAllChildren()
	f.Size = V(14, 5, dlug)
	-- plat stoi: lokalne Z w gore
	f.CFrame = CFrame.new(x, SRODEK + dlug / 2 - 1, z) * CFrame.Angles(0, kat, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	f.CanCollide, f.CanQuery = true, true
	f.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
	f.Color = rgb(235, 118, 130):Lerp(rgb(200, 84, 100), los:NextNumber())
	f.CustomPhysicalProperties = TARCIE
	dodaj("06 labirynt fald", f, "Sciana w nosie")
end
for i, x in { 88, 102, 138, 152, 166 } do
	for k = 0, 5 do
		local z = -50 + k * 12.5
		local przerwa = if i % 2 == 0 then k == 4 or k == 1 else k == 0 or k == 3
		if not przerwa and luz(V(x, SRODEK + 6, z)) > R + 2 then plat(x, z, math.pi / 2 + los:NextNumber(-0.15, 0.15), los:NextNumber(17, 21)) end
	end
end
plat(114, -30, 0, 19)
plat(126, -42, 0, 19)
-- 08: kulka w glebi kazdego dolka
for i = 2, 6 do
	local k = POKOJE[8].kule[i]
	local bok = (V(k[1], 0, k[3]) - V(235, 0, 183)).Unit
	dodaj("08 dolki", kula(V(k[1], DOL - 1.6, k[3]) + bok * 5, 3, rgb(245, 170, 175)), "Kulka")
end
-- 09: brzeg krateru i jego swiatlo
for i = 1, 20 do
	local kat = i / 20 * math.pi * 2
	local r = los:NextNumber(3, 4.5)
	dodaj("09 wrzod", kula(V(240 + math.cos(kat) * 18, DOL - r + 1, -7 + math.sin(kat) * 18), r, rgb(225, 120, 90)), "Kulka")
end
local zar = ozdoba(czesc("Part", V(2.4, 14, 14), CFrame.new(240, DOL - 3.6, -7) * CFrame.Angles(0, 0, math.pi / 2), rgb(215, 30, 25)))
zar.Shape = Enum.PartType.Cylinder
zar.Material, zar.MaterialVariant, zar.Transparency = Enum.Material.Neon, "", 0.35
dodaj("09 wrzod", zar, "zar")
-- 10: zacisniety zwieracz, tedy kiedys do jelit
for pier, dane in { { 9, 14, 3 }, { 5.2, 10, 2.8 }, { 1.8, 5, 2.4 } } do
	for i = 1, dane[2] do
		local kat = i / dane[2] * math.pi * 2 + pier * 0.3
		dodaj("10 odzwiernik", kula(V(332 + pier * 0.8, DOL + 9 + math.sin(kat) * dane[1], 88 + math.cos(kat) * dane[1]), dane[3], rgb(240, 125 - pier * 12, 112 - pier * 12)), "zwieracz")
	end
end

----------------------------------------------------------------- stary boks odklada sie do kopii
local przelyk = workspace.Przelyk
if przelyk:FindFirstChild("zoladek") then
	local kopia = Instance.new("Model")
	kopia.Name = "Stary zoladek (kopia)"
	kopia.Parent = game:GetService("ServerStorage")
	for _, n in { "zoladek", "podloga zoladka", "swiatlo zoladka" } do przelyk[n].Parent = kopia end
end
local n, u = 0, 0
for _, d in brzuch:GetDescendants() do
	if d:IsA("BasePart") then n += 1 end
	if d:IsA("UnionOperation") and d.CanCollide then u += 1 end
end
return n .. " czesci, " .. u .. " unii z kolizja"
