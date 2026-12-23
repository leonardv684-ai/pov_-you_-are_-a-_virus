-- WYGLAD OCZU: miesnie, nerwy, tluszcz, naczynia siatkowki, soczewka, ozdoby pokoi, swiatla. Uruchamiane w Studio (Edit) po BudowaOczu, mozna powtarzac (kasuje tylko modele "ozdoby").
-- Uklad oka: x do przodu, y w gore, z na skron, wszystko razy Dane.SKALA; s = 1 albo -1 odbija bok.
local V, rgb = Vector3.new, Color3.fromRGB
local Dane = loadstring(game.ReplicatedStorage.OczyDane.Source)()
local F, S = Dane.PODLOGA, Dane.SKALA
local C, R = V(95, 20, 0), 36 -- srodek i promien wnetrza galki, przed skala
local M, K, TK = Enum.Material, Enum.PartType, "Sciana naczynia"
local oczy = workspace.Oczy
local los = Random.new(11)
local function cz(rodzic, ksztalt, rozmiar, cf, kolor, nazwa, mat)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Name, p.Material, p.Anchored = ksztalt, rozmiar, cf, kolor, nazwa, mat or M.SmoothPlastic, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = rodzic
	return p
end
local function twarda(p) p.CanCollide, p.CanQuery = true, true return p end
-- grubosci podajemy przed skala
local function kula(m, d, poz, kolor, nazwa, mat) return cz(m, K.Ball, Vector3.one * d * S, CFrame.new(poz), kolor, nazwa, mat) end
local function wzdluz(a, b) -- os X od a do b
	local u = (b - a).Unit
	return CFrame.lookAt((a + b) / 2, b, if math.abs(u.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0)
end
local function pret(m, d, a, b, kolor, nazwa, mat) return cz(m, K.Cylinder, V((b - a).Magnitude, d * S, d * S), wzdluz(a, b), kolor, nazwa, mat) end
local function jajo(m, rozmiar, cf, kolor, nazwa, mat) -- splaszczona kula
	rozmiar *= S
	local p = cz(m, K.Ball, Vector3.one * math.min(rozmiar.X, rozmiar.Y, rozmiar.Z), cf, kolor, nazwa, mat)
	local s = Instance.new("SpecialMesh")
	s.MeshType, s.Scale, s.Parent = Enum.MeshType.Sphere, rozmiar / p.Size, p
	return p
end
local function swiatlo(m, poz, zasieg, moc, kolor)
	local c = cz(m, K.Block, Vector3.one, CFrame.new(poz), kolor, "swiatlo")
	c.Transparency = 1
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows, l.Parent = zasieg, moc, kolor, false, c
end
local function luk(a, b, c, t) return a:Lerp(b, t):Lerp(b:Lerp(c, t), t) end
local function zylka(m, p, d, kolor, nazwa, mat)
	for i = 2, #p do
		pret(m, d, p[i - 1], p[i], kolor, nazwa, mat)
		if i < #p then kula(m, d, p[i], kolor, nazwa, mat) end
	end
end
local function nowe(rodzic)
	if rodzic:FindFirstChild("ozdoby") then rodzic.ozdoby:Destroy() end
	local m = Instance.new("Model")
	m.Name, m.Parent = "ozdoby", rodzic
	return m
end
local ZOLTY, ZOLTY2, ZOLTY3 = rgb(255, 218, 70), rgb(236, 184, 40), rgb(255, 234, 130)
local KREMOWY, CIEPLE = rgb(248, 236, 214), rgb(255, 238, 220)
local CZERWONY, ROZOWY = rgb(214, 74, 66), rgb(250, 142, 124)
local TETN, ZYLY = rgb(226, 36, 36), rgb(140, 18, 38)
local CZOPKI = { rgb(255, 92, 84), rgb(110, 214, 110), rgb(92, 150, 255) }
local DRZWI = { 32, 37, 65, 67, 97 } -- x wejsc do bocznych pokoi, przed skala

local function oko(s, m)
	local r = CFrame.fromMatrix(Dane.punkt(0, s * Dane.BOK), -Vector3.xAxis, Vector3.yAxis)
	local function qv(v) return Dane.punkt(v.X * S, s * (Dane.BOK + v.Z * S), v.Y * S) end
	local function q(x, y, z) return qv(V(x, y, z)) end
	local function grupa(nazwa) local g = Instance.new("Model") g.Name, g.Parent = nazwa, m return g end
	local tluszcz, miesnie, nerwy, siatka, przod = grupa("tluszcz"), grupa("miesnie"), grupa("nerwy"), grupa("siatkowka"), grupa("przod oka")

	-- miesnie: peczki dlugich wlokien, jasne sciegno na koncu
	local function miesien(nazwa, a, b, c, bok, szer, ile, grub)
		local N = 8
		for i = 1, ile do
			local u = (i - (ile + 1) / 2) / ile
			local kolor = CZERWONY:Lerp(ROZOWY, (i % 2) * 0.55 + los:NextNumber(0, 0.25))
			local poprz
			for j = 0, N do
				local t = j / N
				local p = qv(luk(a, b, c, t) + bok * u * szer * (0.45 + 0.55 * math.sin(math.pi * math.min(t * 1.15 + 0.08, 1))))
				if poprz then
					local g = grub * (0.6 + 0.4 * math.sin(math.pi * (t - 0.5 / N)))
					jajo(miesnie, V((p - poprz).Magnitude * 1.75 / S, g, g), wzdluz(poprz, p), if j == N then kolor:Lerp(KREMOWY, 0.75) else kolor, nazwa)
				end
				poprz = p
			end
		end
	end
	local Y, Z = Vector3.yAxis, Vector3.zAxis
	miesien("prosty gorny", V(2, 24, 0), V(45, 51, 0), V(90, 59.5, 0), Z, 16, 6, 4)
	miesien("dzwigacz powieki", V(2, 28, 0), V(45, 59, 0), V(98, 67.5, 0), Z, 11, 4, 3)
	miesien("prosty boczny", V(3, 17, 11), V(50, 21, 38), V(90, 20, 39.5), Y, 13, 5, 4)
	miesien("prosty przysrodkowy", V(3, 17, -11), V(50, 21, -38), V(90, 20, -39.5), Y, 13, 5, 4)
	miesien("prosty dolny", V(8, -1, 11), V(40, -1, 18), V(74, 0, 27), Z, 7, 4, 3)
	miesien("skosny gorny", V(4, 25, -7), V(45, 47, -28), V(84, 47, -36), Z, 6, 3, 3)
	miesien("skosny dolny", V(83, 2, 43), V(84, 8, 41), V(79, 13, 34), Vector3.xAxis, 6, 3, 3)
	for i = 0, 9 do -- bloczek: skosny gorny przechodzi przez petelke i zawraca na galke
		local k = i / 10 * math.pi * 2
		kula(miesnie, 2.2, q(85, 47 + math.cos(k) * 3, -36 + math.sin(k) * 3), KREMOWY, "bloczek")
	end
	zylka(miesnie, { q(84, 47, -36), q(86, 52, -27), q(85, 57.5, -13) }, 1.8, KREMOWY, "sciegno")

	-- nerw wzrokowy: z sali korytarzem pod sufitem, potem srodkiem oczodolu do galki
	local TOR = { V(0, 13, -75), V(0, 13, -20), V(3, 14, -8), V(12, 17, -2), V(24, 20, 0), V(58, 20, 0) }
	for i = 2, #TOR do
		local a, b = TOR[i - 1], TOR[i]
		twarda(pret(nerwy, 7, qv(a), qv(b), ZOLTY, "nerw wzrokowy"))
		if i < #TOR then twarda(kula(nerwy, 7, qv(b), ZOLTY, "nerw wzrokowy")) end
	end
	local function wlokna(a, b, cf)
		for i = 1, 8 do
			local k = i / 8 * math.pi * 2
			local o = cf * V(0, math.cos(k) * 3.2, math.sin(k) * 3.2)
			pret(nerwy, 1.4, qv(a + o), qv(b + o), if i % 2 == 0 then ZOLTY2 else ZOLTY3, "wlokno nerwu")
		end
	end
	wlokna(V(24, 20, 0), V(58, 20, 0), CFrame.new())
	wlokna(V(0, 13, -75), V(0, 13, -20), CFrame.Angles(0, math.pi / 2, 0))
	twarda(pret(nerwy, 10, q(46, 20, 0), q(59, 20, 0), rgb(244, 224, 150), "pochewka"))
	kula(nerwy, 10, q(46, 20, 0), rgb(244, 224, 150), "pochewka")
	-- cienkie nerwy do miesni, na koncu rozgalezione
	local function nerwik(a, b, c)
		local p = {}
		for j = 0, 8 do
			local w = luk(a, b, c, j / 8)
			if j > 0 and j < 8 then w += V(0, los:NextNumber(-1, 1), los:NextNumber(-1, 1)) end
			table.insert(p, qv(w))
			if j >= 4 then
				for _ = 1, 2 do pret(nerwy, 0.5, qv(w), qv(w + V(los:NextNumber(4, 9), los:NextNumber(-4, 4), los:NextNumber(-5, 5))), ZOLTY, "nerw") end
			end
		end
		zylka(nerwy, p, 1.1, ZOLTY, "nerw")
	end
	nerwik(V(-6, 24, 3), V(35, 36, 4), V(66, 48, 4))
	nerwik(V(-6, 24, -3), V(30, 34, -14), V(68, 40, -30))
	nerwik(V(-6, 18, 6), V(35, 22, 20), V(66, 25, 32))
	nerwik(V(-6, 18, -6), V(35, 22, -20), V(66, 25, -32))
	-- zwoj rzeskowy: zolty klebek z krotkimi nerwami do galki
	local G = V(36, 19, 9)
	for i = 1, 14 do kula(nerwy, los:NextNumber(2.4, 4), qv(G + V(los:NextNumber(-3, 3), los:NextNumber(-2.4, 2.4), los:NextNumber(-2, 2))), if i % 2 == 0 then ZOLTY else ZOLTY2, "zwoj rzeskowy") end
	for i = 1, 8 do
		local k = i / 8 * math.pi * 2
		local kon = V(60, 20 + math.cos(k) * 11, math.sin(k) * 11 + 2)
		zylka(nerwy, { qv(G), qv(G:Lerp(kon, 0.5) + V(0, math.cos(k) * 3, math.sin(k) * 3)), qv(kon) }, 0.8, ZOLTY, "nerw rzeskowy")
	end
	zylka(nerwy, { qv(G), q(22, 22, 5), q(6, 23, 3) }, 1, ZOLTY, "nerw")

	-- tluszcz oczodolu: kulki zatopione w scianach, z dala od wejsc
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, {}
	local sciany = {}
	for _, p in m.Parent:GetChildren() do if p.Name == "sciana" then table.insert(sciany, p) end end
	rp.FilterDescendantsInstances = sciany
	for _ = 1, 170 do
		local x = los:NextNumber(12, 100)
		local k = los:NextNumber(-0.15, math.pi + 0.15)
		local kier = V(0, math.sin(k), math.cos(k) * s)
		local h = workspace:Raycast(q(x, 20, 0), kier * 60 * S, rp)
		if h then
			local dd = los:NextNumber(5, 12)
			local y = (h.Position.Y - F) / S
			local wolne = true
			for _, dx in DRZWI do if y < 16 and math.abs(dx - x) < 6 + dd / 2 then wolne = false end end
			if wolne then
				local p = kula(tluszcz, dd, h.Position + kier * dd * S * 0.24, rgb(250, 214, 150):Lerp(rgb(238, 178, 140), los:NextNumber()), "Kulka")
				p.MaterialVariant = TK
				if y < 14 then twarda(p) end
			end
		end
	end
	for i = 0, 10 do -- wieniec kulek wokol wejscia do galki
		local k = -0.5 + i / 10 * (math.pi + 1)
		local y, z = 4.5 + math.sin(k) * 6, math.cos(k) * 6
		if y > 0.5 then
			local x = 95 - math.sqrt(39 ^ 2 - (y - 20) ^ 2 - z ^ 2)
			twarda(kula(tluszcz, 3.2, q(x, y, z), rgb(246, 170, 150), "Kulka")).MaterialVariant = TK
		end
	end

	---------------------------------------------------------------- srodek galki
	local function naKuli(th, fi) -- th: kat od tylu galki, fi: wokol osi (0 = gora, pi/2 = skron)
		local k = V(-math.cos(th), math.sin(th) * math.cos(fi), math.sin(th) * math.sin(fi))
		return C + k * R, -k
	end
	local function plaska(th, fi, prom, gr, kolor, nazwa)
		local p, n = naKuli(th, fi)
		return jajo(siatka, V(gr, prom * 2, prom * 2), wzdluz(qv(p), qv(p + n)), kolor, nazwa)
	end
	plaska(0, 0, 6.2, 2, rgb(255, 206, 120), "tarcza nerwu")
	plaska(0, 0, 4.4, 2.8, rgb(255, 238, 186), "tarcza nerwu")
	plaska(0.62, math.pi / 2, 6.5, 1.8, rgb(206, 74, 40), "plamka")
	plaska(0.62, math.pi / 2, 2.4, 2.3, rgb(150, 40, 26), "dolek srodkowy")
	local function wew(p) return qv(C + (p - C) * 0.983) end -- odrobine przed sciana, zeby zylki w niej nie tonely
	local function naczynie(th, fi, dfi, gr, kolor, glebokosc)
		local poprz = naKuli(th, fi)
		while th < 1.95 and gr > 0.28 do
			th += 0.12
			fi += (dfi + los:NextNumber(-0.09, 0.09)) / math.max(math.sin(th), 0.35) * 0.55
			local p = naKuli(th, fi)
			if p.Y < 0.5 or (math.abs(p.Z) < 7 and p.Y < 11 and p.X < 70) then return end -- podloga i wejscie
			pret(siatka, gr, wew(poprz), wew(p), kolor, "naczynie")
			kula(siatka, gr, wew(p), kolor, "naczynie")
			poprz = p
			gr *= 0.93
			if glebokosc < 2 and los:NextNumber() < 0.36 then
				local w = if los:NextNumber() < 0.5 then 1 else -1
				naczynie(th, fi, w * los:NextNumber(0.1, 0.22), gr * 0.68, kolor, glebokosc + 1)
			end
		end
	end
	for i, a in { { 0.35, 0.1 }, { 0.75, 0.05 }, { -0.35, -0.1 }, { -0.8, -0.05 }, { 1.95, -0.02 }, { 2.25, 0.05 }, { -1.5, 0 }, { -2, -0.03 }, { 0.05, 0 } } do
		naczynie(0.12, a[1], a[2], if i % 2 == 0 then 1.3 else 1.05, if i % 2 == 0 then ZYLY else TETN, 0)
	end
	for i = 1, 150 do -- czopki (czerwone, zielone, niebieskie) i preciki przy podlodze
		local w = if i % 2 == 0 then -1 else 1
		local y, th = los:NextNumber(0.3, 6), los:NextNumber(0.95, 1.9)
		local cosfi = (y - 20) / (R * math.sin(th))
		if cosfi > -1 then
			local p, n = naKuli(th, w * math.acos(cosfi))
			local dl = los:NextNumber(1, 2)
			if i % 3 == 0 then
				local kol = CZOPKI[los:NextInteger(1, 3)]
				pret(siatka, 0.7, qv(p), qv(p + n * dl * 0.8), kol, "czopek")
				kula(siatka, 0.95, qv(p + n * dl * 0.8), kol, "czopek")
			else
				pret(siatka, 0.4, qv(p), qv(p + n * dl), rgb(236, 200, 236), "precik")
			end
		end
	end

	-- cialo rzeskowe, wiezadelka, soczewka i wlokna teczowki (z obu stron, bo od przodu jest osobny pokoj)
	for i = 0, 35 do
		local k = i / 36 * math.pi * 2
		local y, z = math.cos(k), math.sin(k)
		if 20 + y * 29 > -1 then
			jajo(przod, V(9, 4, 5.4), CFrame.new(q(108, 20 + y * 30, z * 30)) * r.Rotation * CFrame.Angles(math.atan2(z * s, y), 0, 0), if i % 2 == 0 then rgb(150, 62, 66) else rgb(196, 92, 84), "cialo rzeskowe")
		end
		if y > -0.75 then pret(przod, 0.25, q(104, 20 + y * 10.5, z * 10.5), q(107, 20 + y * 29, z * 29), rgb(255, 246, 224), "wiezadelko") end
	end
	local so = jajo(przod, V(9, 22, 22), CFrame.new(q(104, 21, 0)) * r.Rotation, rgb(214, 240, 255), "soczewka", M.Glass)
	so.Transparency = 0.6
	local ciemny = rgb(24, 40, 66)
	for _, x in { 112.9, 114.5 } do
		for i = 0, 79 do
			local k = i / 80 * math.pi * 2
			local y, z, kon = math.cos(k), math.sin(k), los:NextNumber(21, 30)
			if not (y < 0 and math.abs(z * 20) < 7.5) and 20 + y * 8 > 0 then
				pret(przod, 0.7, q(x, 20 + y * 8, z * 8), q(x, 20 + y * kon, z * kon), rgb(60, 140, 214):Lerp(rgb(170, 226, 250), los:NextNumber()), "wlokno teczowki")
			end
		end
		for i = 0, 31 do
			local k = i / 32 * math.pi * 2
			kula(przod, 1.5, q(x, 20 + math.cos(k) * 7.8, math.sin(k) * 7.8), ciemny, "brzeg zrenicy")
		end
		for i = 0, 12 do -- obrys przejscia pod zrenica
			local k = -0.7 + i / 12 * (math.pi + 1.4)
			if 4.5 + math.sin(k) * 5.2 > 0 then kula(przod, 1.3, q(x, 4.5 + math.sin(k) * 5.2, math.cos(k) * 5.2), ciemny, "brzeg przejscia") end
		end
	end

	for _, p in { { 0, 8, -40, 34, 0.8 }, { 8, 10, 0, 40, 0.9 }, { 34, 10, 0, 56, 0.8 }, { 54, 30, 24, 60, 0.7 }, { 54, 30, -24, 60, 0.7 }, { 88, 12, 44, 44, 0.8 }, { 88, 12, -44, 44, 0.8 } } do
		swiatlo(m, q(p[1], p[2], p[3]), p[4], p[5], CIEPLE)
	end
	for _, p in { { 76, 16, 0 }, { 92, 14, 18 }, { 92, 14, -18 }, { 92, 40, 0 } } do swiatlo(m, q(p[1], p[2], p[3]), 60, 0.6, rgb(255, 240, 226)) end
	swiatlo(m, q(108, 14, 0), 50, 0.6, rgb(236, 244, 255))
	swiatlo(m, q(121, 16, 0), 50, 0.9, rgb(226, 240, 255))
end
oko(1, nowe(oczy["oko prawe"]))
task.wait()
oko(-1, nowe(oczy["oko lewe"]))
task.wait()

----------------------------------------------------------------- male pokoje: ozdoby na kopulach, podloga zostaje pusta i rowna
for _, p in Dane.POKOJE do
	local m = nowe(oczy.pokoje[p.id])
	local c, r = p.srodek + V(0, p.r * 0.36, 0), p.r - 1
	local jasny = p.sc:Lerp(Color3.new(1, 1, 1), 0.45)
	local function na(wys, k) -- punkt na kopule: wys 0..1 (podloga..szczyt), k: kierunek
		local y = -p.r * 0.36 + wys * (r + p.r * 0.36)
		local b = math.sqrt(math.max(r * r - y * y, 0))
		local w = c + V(math.cos(k) * b, y, math.sin(k) * b)
		return w, (c - w).Unit
	end
	local function kat() return los:NextNumber(0, math.pi * 2) end
	local GORA = if p.styl == "sala" then 0.62 else 0.55 -- ponizej sa wejscia
	for _ = 1, 22 do -- Kulki w scianach
		local w, n = na(los:NextNumber(GORA + 0.08, 0.98), kat())
		local d = los:NextNumber(2, 5)
		kula(m, d, w - n * d * S * 0.28, p.sc:Lerp(jasny, los:NextNumber(0, 0.8)), "Kulka").MaterialVariant = TK
	end
	if p.styl == "krople" then
		for _ = 1, 40 do
			local w, n = na(los:NextNumber(GORA, 1), kat())
			local d = los:NextNumber(0.6, 1.8)
			local k = jajo(m, V(d, d * 1.5, d), CFrame.new(w + n * d * 0.7 - V(0, d * 0.6, 0)), rgb(170, 226, 255), "lza", M.Glass)
			k.Transparency = 0.3
		end
	elseif p.styl == "naczynia" or p.styl == "nerwy" then
		for i = 1, 14 do
			local k, wys, t = i / 14 * math.pi * 2, 1, {}
			while wys > GORA - 0.06 do
				table.insert(t, c + (na(wys, k) - c) * 0.965)
				wys -= 0.05
				k += los:NextNumber(-0.16, 0.16)
			end
			zylka(m, t, if i % 2 == 0 then 1.3 else 0.8, if p.styl == "nerwy" then (if i % 2 == 0 then ZOLTY else ZOLTY3) elseif i % 2 == 0 then ZYLY else TETN, if p.styl == "nerwy" then "nerw" else "naczynie")
		end
	elseif p.styl == "wlokna" then
		for i = 0, 27 do
			local k = i / 28 * math.pi * 2
			local kolor = CZERWONY:Lerp(ROZOWY, (i % 2) * 0.6 + los:NextNumber(0, 0.2))
			local poprz = na(0.99, k)
			for j = 1, 5 do
				local w = na(0.99 - j * 0.088, k)
				jajo(m, V((w - poprz).Magnitude * 1.7 / S, 2, 2.6), wzdluz(poprz, w), kolor, "wlokno miesnia")
				poprz = w
			end
		end
	elseif p.styl == "czopki" or p.styl == "preciki" then
		for i = 1, 90 do
			local w, n = na(los:NextNumber(GORA, 0.99), kat())
			local dl = los:NextNumber(2, 4)
			if p.styl == "czopki" then
				local kol = CZOPKI[i % 3 + 1]
				pret(m, 0.7, w, w + n * dl, kol, "czopek")
				kula(m, 1, w + n * dl, kol, "czopek")
			else
				pret(m, 0.45, w, w + n * dl * 1.3, rgb(196, 206, 255):Lerp(rgb(150, 160, 230), los:NextNumber()), "precik")
			end
		end
	elseif p.styl == "sala" then
		-- nerwy obu oczu krzyzuja sie i ida dalej w glab glowy
		local x0 = p.srodek + V(0, 26, 0)
		jajo(m, V(9, 6, 11), CFrame.new(x0), ZOLTY, "skrzyzowanie nerwow")
		for _, s in { 1, -1 } do pret(m, 7, x0, p.srodek + V(28, 38, s * 14), ZOLTY, "nerw wzrokowy") end
	end
	swiatlo(m, p.srodek + V(0, p.r * 0.6, 0), 60, if p.styl == "sala" then 1.2 else 1, p.sc:Lerp(Color3.new(1, 1, 1), 0.8))
end
for _, z in { 303 } do
	local m = nowe(oczy.przejscia)
	swiatlo(m, V(-280, F + 9, z), 24, 0.7, CIEPLE)
	swiatlo(m, V(-385, F + 13, z), 30, 0.7, CIEPLE)
end
----------------------------------------------------------------- MATERIALY OCZU: rozne w kazdym pokoju, stara tekstura naczyn tylko w kilku
do
	local E, rgb = Enum.Material, Color3.fromRGB
	local Dane = loadstring(game.ReplicatedStorage.OczyDane.Source)()
	local oczy = workspace.Oczy
	local STARA = "Sciana naczynia" -- czerwona tekstura ciala
	local function maluj(p, mat, kolor)
		if mat == STARA then
			p.Material, p.MaterialVariant = E.SmoothPlastic, STARA
		else
			p.MaterialVariant, p.Material = "", mat
		end
		if kolor then p.Color = kolor end
	end
	-- sciana, podloga, Kulki w scianach. Bez wpisu: stara tekstura
	local POKOJE = {
		["00 kanal lzowy"] = { E.Glacier, E.Ice, E.Ice },
		["02 sala lez"] = { E.Ice, E.Marble, E.Glacier },
		["04 zatoka"] = { E.Limestone, E.Sandstone, E.Pebble },
		["05 ciemnia"] = { E.Slate, E.Basalt, E.Rock },
		["06 miesnie"] = { E.Fabric, E.Leather, E.Leather },
		["07 tluszcz"] = { E.Sandstone, E.Sand, E.SmoothPlastic },
		["08 kolory"] = { E.Carpet, E.Fabric, E.Leather },
		["09 nerwy"] = { E.Leather, E.Rubber, E.Pebble },
		["10 barwnik"] = { E.Mud, E.Ground, E.Leather },
		["11 noc"] = { E.Rock, E.Slate, E.Basalt },
		["12 miod"] = { E.Pebble, E.Leather, E.SmoothPlastic },
		["14 wezly"] = { E.Rubber, E.Fabric, E.Pebble },
		["15 zielen"] = { E.Grass, E.LeafyGrass, E.Leather },
		["16 perly"] = { E.Marble, E.Marble, E.SmoothPlastic },
		["17 sol"] = { E.Salt, E.Limestone, E.Salt },
		["18 fiolet"] = { E.Leather, E.Carpet, E.Rubber },
		["19 rdza"] = { E.CorrodedMetal, E.Ground, E.Rock },
		["20 teczowka"] = { E.Fabric, E.Rubber, E.Marble },
		["21 cisza"] = { E.Snow, E.Slate, E.Pebble },
	}
	for _, p in Dane.POKOJE do
		local m, t = oczy.pokoje[p.id], POKOJE[p.id] or { STARA, STARA, STARA }
		maluj(m.sciana, t[1], p.sc)
		maluj(m.podloga, t[2], p.po)
		for _, k in m.ozdoby:GetChildren() do if k.Name == "Kulka" then maluj(k, t[3]) end end
	end
	for _, r in oczy.przejscia.rury:GetChildren() do maluj(r, E.Leather, rgb(226, 150, 136)) end
	for _, p in oczy.przejscia:GetChildren() do if p.Name == "podloga" then maluj(p, E.Leather, rgb(214, 150, 128)) end end
	for _, nazwa in { "oko prawe", "oko lewe" } do
		local m = oczy[nazwa]
		for _, p in m:GetChildren() do
			if p.Name == "sciana" then maluj(p, E.Leather, rgb(224, 142, 122))
			elseif p.Name == "przegroda" then maluj(p, E.Leather, rgb(238, 192, 150))
			elseif p.Name == "siatkowka" then maluj(p, E.Fabric, rgb(240, 132, 72))
			elseif p.Name == "dno oka" then maluj(p, E.Rubber, rgb(214, 104, 66)) end
		end
		local i = 0
		for _, k in m.ozdoby.tluszcz:GetChildren() do -- tluszcz: zolte i kremowe kulki
			i += 1
			maluj(k, if i % 3 == 0 then E.Sandstone elseif i % 3 == 1 then E.Leather else E.SmoothPlastic, rgb(255, 222, 134):Lerp(rgb(246, 190, 140), (i % 7) / 6))
		end
	end
end
return #oczy:GetDescendants()
