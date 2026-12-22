-- Wyglad jelit: kolory, tekstury, faldy, kosmki i ozdoby. Uruchamiane w Studio (Edit) po BudowaJelit, mozna powtarzac (kasuje tylko modele "ozdoby").
local V, rgb = Vector3.new, Color3.fromRGB
local Dane = loadstring(game.ReplicatedStorage.JelitaDane.Source)()
local jelita = workspace.Jelita
local los = Random.new(15)
local M = Enum.Material
local BIALY = Color3.new(1, 1, 1)
local NACZYNIA = "Sciana naczynia" -- SmoothPlastic z tekstura naczyn
-- sc: sciana, fa: faldy, po: podloga, ms / mp: material sciany i podlogi (NACZYNIA = tekstura), sw: swiatlo, moc
local WYGLAD = {
	{ sc = rgb(232, 172, 104), fa = rgb(248, 208, 150), po = rgb(212, 146, 92), ms = M.Leather, mp = NACZYNIA },
	{ sc = rgb(170, 160, 74), fa = rgb(206, 196, 104), po = rgb(142, 130, 62), ms = NACZYNIA, mp = M.Mud, sw = rgb(245, 250, 200) },
	{ sc = rgb(226, 98, 84), fa = rgb(250, 150, 126), po = rgb(204, 88, 78), ms = M.Fabric, mp = M.Leather },
	{ sc = rgb(134, 66, 120), fa = rgb(184, 104, 166), po = rgb(112, 54, 100), ms = M.Rubber, mp = NACZYNIA, sw = rgb(245, 225, 255) },
	{ sc = rgb(212, 86, 130), fa = rgb(252, 154, 184), po = rgb(178, 72, 108), ms = M.Carpet, mp = M.Fabric },
	{ sc = rgb(214, 94, 54), fa = rgb(246, 150, 96), po = rgb(190, 82, 52), ms = NACZYNIA, mp = M.Leather },
	{ sc = rgb(150, 58, 132), fa = rgb(204, 108, 184), po = rgb(128, 52, 112), ms = M.Leather, mp = M.Rubber },
	{ sc = rgb(128, 120, 192), fa = rgb(184, 176, 232), po = rgb(110, 102, 168), ms = M.Pebble, mp = NACZYNIA, sw = rgb(235, 235, 255) },
	{ sc = rgb(204, 134, 64), fa = rgb(236, 176, 104), po = rgb(168, 104, 54), ms = M.Leather, mp = M.Mud },
	{ sc = rgb(214, 152, 196), fa = rgb(244, 192, 226), po = rgb(186, 126, 170), ms = NACZYNIA, mp = M.Fabric },
	{ sc = rgb(166, 106, 60), fa = rgb(204, 146, 92), po = rgb(130, 82, 48), ms = M.Leather, mp = M.Mud },
	{ sc = rgb(122, 150, 76), fa = rgb(164, 192, 108), po = rgb(100, 122, 64), ms = M.Pebble, mp = M.Mud, sw = rgb(235, 255, 215) },
	{ sc = rgb(236, 134, 104), fa = rgb(255, 176, 146), po = rgb(214, 118, 94), ms = M.Rubber, mp = NACZYNIA },
	{ sc = rgb(240, 188, 116), fa = rgb(255, 218, 160), po = rgb(218, 162, 98), ms = NACZYNIA, mp = M.Sandstone },
	{ sc = rgb(116, 96, 168), fa = rgb(162, 140, 212), po = rgb(96, 82, 142), ms = M.Fabric, mp = M.Carpet, sw = rgb(240, 232, 255) },
	{ sc = rgb(200, 62, 68), fa = rgb(240, 116, 112), po = rgb(172, 56, 62), ms = M.Leather, mp = NACZYNIA },
	{ sc = rgb(112, 156, 152), fa = rgb(160, 200, 194), po = rgb(94, 132, 130), ms = M.Rubber, mp = M.Leather, sw = rgb(225, 250, 250) },
	{ sc = rgb(222, 118, 146), fa = rgb(248, 166, 188), po = rgb(196, 100, 128), ms = NACZYNIA, mp = M.Leather },
	{ sc = rgb(122, 62, 102), fa = rgb(170, 98, 146), po = rgb(102, 52, 86), ms = M.Leather, mp = M.Rubber },
	{ sc = rgb(204, 160, 112), fa = rgb(230, 192, 146), po = rgb(180, 134, 90), ms = M.Sandstone, mp = M.Ground },
	{ sc = rgb(150, 44, 62), fa = rgb(202, 84, 98), po = rgb(126, 40, 54), ms = M.Rubber, mp = NACZYNIA },
	{ sc = rgb(84, 104, 150), fa = rgb(128, 150, 198), po = rgb(72, 88, 128), ms = M.Pebble, mp = M.Leather, sw = rgb(232, 240, 255) },
	{ sc = rgb(118, 34, 48), fa = rgb(174, 66, 78), po = rgb(98, 32, 42), ms = NACZYNIA, mp = M.Leather },
}
-- rury zwojow (x, z -> x, z) i kule okreznicy (x, z, promien), te same co w BudowaJelit
local RURY = {
	[4] = { { 602, 88, 672, 88 } },
	[6] = { { 689, 153, 766, 153 }, { 689, 153, 689, 220 }, { 689, 220, 722, 220 }, { 722, 220, 722, 187 }, { 722, 187, 782, 187 }, { 754, 187, 754, 219 } },
	[7] = { { 689, 23, 766, 23 }, { 689, 23, 689, -44 }, { 689, -44, 722, -44 }, { 722, -44, 722, -11 }, { 722, -11, 782, -11 }, { 754, -11, 754, -43 } },
	[10] = { { 782, -11, 872, -11 }, { 837, 22, 806, 22 }, { 806, 22, 806, -44 }, { 872, -11, 872, -42 }, { 872, -42, 837, -42 }, { 837, -42, 837, -60 } },
	[12] = { { 892, -100, 915, -100 }, { 915, -100, 915, -118 }, { 915, -118, 945, -118 }, { 945, -118, 945, -84 }, { 945, -84, 960, -84 } },
}
local SRODKI = {
	{ { 422, 88, 27, 12 } }, { { 492, 88, 38, 10 } }, { { 567, 88, 32, 14 } }, nil, { { 727, 88, 42, 6 } }, nil, nil,
	{ { 820, 187, 36, 8 }, { 854, 187, 36, 8 } }, { { 820, 88, 36, 8 }, { 854, 88, 36, 8 } }, nil, { { 852, -100, 36, 12 } }, nil,
	{ { 704, -100, 29, 12 }, { 727, -100, 29, 12 }, { 750, -100, 29, 12 } }, { { 637, -109, 29, 12 }, { 637, -76.33, 29, 12 }, { 637, -43.67, 29, 12 } },
	{ { 637, -43.67, 29, 12 }, { 637, -11, 29, 12 }, { 637, 21.67, 29, 12 }, { 637, 54.67, 29, 12 } },
	{ { 637, 54.67, 29, 12 }, { 637, 88, 29, 12 }, { 637, 121.33, 29, 12 }, { 637, 154.33, 29, 12 } },
	{ { 637, 154.33, 29, 12 }, { 637, 187, 29, 12 }, { 637, 219.67, 29, 12 }, { 637, 252.33, 29, 12 } },
	{ { 637, 252.33, 29, 12 }, { 637, 285, 29, 12 } },
	{ { 704, 276, 29, 12 }, { 727, 276, 29, 12 }, { 750, 276, 29, 12 } }, { { 814, 276, 29, 12 }, { 837, 276, 29, 12 }, { 860, 276, 29, 12 } },
	{ { 932, 282, 30, 12 }, { 932, 250, 30, 12 } }, { { 932, 186, 28, 12 }, { 932, 156, 28, 12 } }, { { 932, 84, 36, 10 }, { 954, 78, 34, 10 } },
}
SRODKI[4], SRODKI[6], SRODKI[7], SRODKI[10], SRODKI[12] = nil, nil, nil, nil, nil
-- drogi, ktorych nie wolno zastawic: punkty przejsc i koncow ramp
local DROGI = {
	{ 392, 88, 672, 88 }, { 672, 88, 700, 88 }, { 727, 38, 727, 60 }, { 727, 116, 727, 138 }, { 782, 187, 892, 187 }, { 837, 138, 837, 187 }, { 837, 38, 837, 138 },
	{ 837, -60, 837, -100 }, { 672, -100, 892, -100 }, { 637, -100, 672, -100 }, { 637, -100, 637, 276 }, { 637, 276, 932, 276 }, { 932, 276, 932, 78 }, { 700, 88, 727, 60 }, { 700, 88, 727, 116 },
}
local function luz(q)
	local naj = math.huge
	for _, d in DROGI do
		local a, b = V(d[1], 0, d[2]), V(d[3], 0, d[4])
		local ab, p = b - a, V(q.X, 0, q.Z)
		naj = math.min(naj, (p - a - ab * math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)).Magnitude)
	end
	return naj
end

local function cz(rodzic, ksztalt, rozmiar, cf, kolor, mat, nazwa)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Material, p.Name, p.Anchored = ksztalt, rozmiar, cf, kolor, mat or M.SmoothPlastic, nazwa or "ozdoba", true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = rodzic
	return p
end
local function kula(r, d, poz, kolor, mat, nazwa) return cz(r, Enum.PartType.Ball, Vector3.one * d, CFrame.new(poz), kolor, mat, nazwa) end
local function pret(r, d, a, b, kolor, mat, nazwa)
	local gora = if math.abs((b - a).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	return cz(r, Enum.PartType.Cylinder, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, gora) * CFrame.Angles(0, math.pi / 2, 0), kolor, mat, nazwa)
end
local LEZY = CFrame.Angles(0, 0, math.pi / 2)
local function krag(r, prom, gr, poz, kolor, mat, nazwa) return cz(r, Enum.PartType.Cylinder, V(gr, prom * 2, prom * 2), CFrame.new(poz) * LEZY, kolor, mat, nazwa) end
local function jajo(r, rozmiar, cf, kolor, mat, nazwa) -- splaszczona kula
	local p = cz(r, Enum.PartType.Ball, Vector3.one * math.min(rozmiar.X, rozmiar.Y, rozmiar.Z), cf, kolor, mat, nazwa)
	local s = Instance.new("SpecialMesh")
	s.MeshType, s.Scale = Enum.MeshType.Sphere, rozmiar / p.Size
	s.Parent = p
	return p
end
local function twarda(p)
	p.CanCollide, p.CanQuery = true, true
	return p
end
local function unia(a, reszta, odejmij)
	a.Parent = workspace
	local u = if odejmij then a:SubtractAsync(reszta, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic) else a:UnionAsync(reszta, Enum.CollisionFidelity.Hull, Enum.RenderFidelity.Automatic)
	a:Destroy()
	for _, r in reszta do r:Destroy() end
	u.UsePartColor, u.Anchored, u.SmoothingAngle = true, true, 50
	u.CanCollide, u.CanTouch, u.CanQuery, u.CastShadow = false, false, false, false
	return u
end
-- wzory: pierscien (os X, promien 13) i kosmek (lezy, os X, wysokosc 5, grubosc 2). Kopie tej samej unii sa tanie.
local function walecX(d, gr) return cz(workspace, Enum.PartType.Cylinder, V(gr, d, d), CFrame.new(), BIALY) end
local pierscien = unia(unia(walecX(26, 2.2), { walecX(22, 5) }, true), { unia(walecX(24, 1), { walecX(20.4, 5) }, true) })
pierscien.Name = "falda"
local PR = pierscien.Size
local kosmek = unia(cz(workspace, Enum.PartType.Cylinder, V(4, 2, 2), CFrame.new() * LEZY, BIALY), { kula(workspace, 2, V(0, 2, 0), BIALY) })
kosmek.Name = "kosmek"
local PK = kosmek.Size

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local function pokoloruj(p, kolor, mat)
	for _, t in p:GetChildren() do if t:IsA("Texture") then t:Destroy() end end
	p.Color = kolor
	if mat == NACZYNIA then
		p.Material = M.SmoothPlastic
		for _, f in Enum.NormalId:GetEnumItems() do -- przezroczyste naczynia, zeby bylo widac kolor pokoju
			local t = Instance.new("Texture")
			t.Texture, t.Face, t.Transparency, t.StudsPerTileU, t.StudsPerTileV = "rbxassetid://12032335024", f, 0.6, 14, 14
			t.Parent = p
		end
	else
		p.Material = mat
	end
	p.CastShadow = true -- slonce nie wpada do srodka
end

local ozdoby = {} -- [nr] = model
local function dodajPierscien(nr, poz, os, r, kolor, mat)
	local f = pierscien:Clone()
	f.Size = V(PR.X * math.clamp(r / 13, 1, 1.6), PR.Y * r / 13, PR.Z * r / 13)
	f.CFrame = CFrame.lookAlong(poz, os) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(los:NextNumber(-0.05, 0.05), los:NextNumber(-0.06, 0.06), los:NextNumber(-0.06, 0.06))
	f.Color, f.Material = kolor, mat or M.Leather
	f.Parent = ozdoby[nr]
end
local function dodajKosmek(nr, poz, kier, wys, gr, kolor)
	local k = kosmek:Clone()
	k.Size = V(wys, gr, gr)
	local bok = if math.abs(kier.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	k.CFrame = CFrame.fromMatrix(poz + kier * (wys / 2 - 0.4), kier, kier:Cross(bok).Unit)
	k.Color, k.Material = kolor, M.SmoothPlastic
	k.Parent = ozdoby[nr]
	return k
end

for nr, P in Dane.POKOJE do
	local m, W = jelita[P.id], WYGLAD[nr]
	if m:FindFirstChild("ozdoby") then m.ozdoby:Destroy() end
	local oz = Instance.new("Model")
	oz.Name = "ozdoby"
	oz.Parent = m
	ozdoby[nr] = oz
	pokoloruj(m.sciana, W.sc, W.ms)
	pokoloruj(m.podloga, W.po, W.mp)
	local rampa = jelita.przejscia:FindFirstChild("rampa " .. nr)
	if rampa then pokoloruj(rampa, W.po, W.mp) end
	rp.FilterDescendantsInstances = { m.sciana }

	-- swiatla
	local punkty = {}
	for _, s in SRODKI[nr] or {} do
		if s[1] >= P.x0 and s[1] <= P.x1 and s[2] >= P.z0 and s[2] <= P.z1 then table.insert(punkty, V(s[1], P.dol + s[4] + s[3] * 0.35, s[2])) end
	end
	for _, r in RURY[nr] or {} do table.insert(punkty, V((r[1] + r[3]) / 2, P.dol + 13, (r[2] + r[4]) / 2)) end
	for _, p in punkty do
		local c = cz(oz, Enum.PartType.Block, Vector3.one, CFrame.new(p), BIALY, nil, "swiatlo")
		c.Transparency = 1
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Shadows = if RURY[nr] then 30 else 48, if RURY[nr] then 0.8 elseif #punkty > 2 then 0.65 else 0.95, W.sw or rgb(255, 240, 228), false
		l.Parent = c
	end

	-- okrezne faldy w zwojach
	for _, r in RURY[nr] or {} do
		local a, b = V(r[1], P.dol + 6, r[2]), V(r[3], P.dol + 6, r[4])
		local prom = if nr == 12 then 9 else 12
		local d, n = (b - a).Unit, (b - a).Magnitude
		for t = 12, n - 11, 7.5 do dodajPierscien(nr, a + d * t, d, prom, W.fa:Lerp(W.sc, los:NextNumber(0, 0.5))) end
	end
	-- polksiezycowate faldy miedzy workami okreznicy
	local S = SRODKI[nr]
	if S and nr >= 13 and nr <= 22 then
		for i = 2, #S do
			local a, b = V(S[i - 1][1], P.dol + 12, S[i - 1][2]), V(S[i][1], P.dol + 12, S[i][2])
			local sr, polowa = (a + b) / 2, (b - a).Magnitude / 2
			local wPokoju = sr.X > P.x0 + 1 and sr.X < P.x1 and sr.Z > P.z0 + 1 and sr.Z < P.z1 + 1
			if wPokoju then dodajPierscien(nr, sr, (b - a).Unit, math.sqrt(S[i][3] ^ 2 - polowa ^ 2) + 1.2, W.fa) end
		end
		-- tasmy: dlugie pasma miesni wzdluz sufitu
		for _, kat in { 0.75, 1.57, 2.4 } do
			local poprz
			for i = 1, #S do
				local d = if #S > 1 then (V(S[#S][1], 0, S[#S][2]) - V(S[1][1], 0, S[1][2])).Unit else Vector3.xAxis
				local bok = d:Cross(Vector3.yAxis)
				local s = V(S[i][1], P.dol + 12, S[i][2])
				for _, dx in { -9, 0, 9 } do
					local h = workspace:Raycast(s + d * dx, (bok * math.cos(kat) + Vector3.yAxis * math.sin(kat)) * 60, rp)
					local p = h and h.Position
					if p and poprz and (p - poprz).Magnitude < 22 then
						pret(oz, 2.4, poprz, p, W.fa, M.Leather, "tasma")
						kula(oz, 2.4, p, W.fa, M.Leather, "tasma")
					end
					poprz = p
				end
			end
		end
	end
	task.wait()
end

----------------------------------------------------------------- kosmki na scianach jelita cienkiego
local GESTO = { [1] = 70, [2] = 60, [3] = 150, [4] = 60, [5] = 200, [6] = 170, [7] = 170, [8] = 60, [9] = 90, [10] = 150 }
for nr, ile in GESTO do
	local P, W = Dane.POKOJE[nr], WYGLAD[nr]
	rp.FilterDescendantsInstances = { jelita[P.id].sciana }
	for _ = 1, ile do
		local s
		if SRODKI[nr] then
			local k = SRODKI[nr][los:NextInteger(1, #SRODKI[nr])]
			s = V(k[1], P.dol + 6, k[2])
		else
			local r = RURY[nr][los:NextInteger(1, #RURY[nr])]
			s = V(r[1], P.dol + 5, r[2]):Lerp(V(r[3], P.dol + 5, r[4]), los:NextNumber(0.1, 0.9))
		end
		local kat = los:NextNumber(0, 6.283)
		local h = workspace:Raycast(s, V(math.cos(kat), los:NextNumber(-0.25, 0.9), math.sin(kat)).Unit * 60, rp)
		if h and h.Position.Y > P.dol then
			for _ = 1, 3 do -- rosna kepkami
				local bok = V(los:NextNumber(-1, 1), los:NextNumber(-1, 1), los:NextNumber(-1, 1)) * 1.1
				bok -= h.Normal * bok:Dot(h.Normal)
				dodajKosmek(nr, h.Position + bok, (h.Normal + bok * 0.15).Unit, los:NextNumber(1.8, 3.6), los:NextNumber(0.8, 1.3), W.fa:Lerp(BIALY, los:NextNumber(0, 0.25)))
			end
		end
	end
	task.wait()
end

local function wPokoju(nr, luzOd, luzSciany) -- losowe miejsce na podlodze, z dala od drog i scian
	local P = Dane.POKOJE[nr]
	rp.FilterDescendantsInstances = { jelita[P.id].sciana }
	for _ = 1, 200 do
		local q = V(los:NextNumber(P.x0, P.x1), P.dol, los:NextNumber(P.z0, P.z1))
		local k = SRODKI[nr][1]
		for _, s in SRODKI[nr] do if (V(s[1], 0, s[2]) - V(q.X, 0, q.Z)).Magnitude < (V(k[1], 0, k[2]) - V(q.X, 0, q.Z)).Magnitude then k = s end end
		local r = math.sqrt(k[3] ^ 2 - k[4] ^ 2) - luzSciany
		if (V(k[1], 0, k[2]) - V(q.X, 0, q.Z)).Magnitude < r and luz(q) > luzOd then return q end
	end
	return nil
end
local function kaluza(nr, x, z, r, kolor, brzeg)
	local P, oz = Dane.POKOJE[nr], ozdoby[nr]
	local k = krag(oz, r, 0.5, V(x, P.dol + 0.12, z), kolor, M.SmoothPlastic, "plyn")
	k.Reflectance = 0.08
	local n = math.floor(r * 3)
	for i = 1, n do
		local a = i / n * 6.283
		jajo(oz, V(3, 1.3, 2.2) * los:NextNumber(0.8, 1.15), CFrame.new(x + math.cos(a) * r, P.dol + 0.2, z + math.sin(a) * r) * CFrame.Angles(0, -a + 1.57, 0), brzeg, M.Leather, "brzeg")
	end
	for _ = 1, math.floor(r) do
		local a, d = los:NextNumber(0, 6.283), los:NextNumber(0, r * 0.8)
		kula(oz, los:NextNumber(0.6, 1.6), V(x + math.cos(a) * d, P.dol + 0.3, z + math.sin(a) * d), kolor:Lerp(BIALY, 0.35), nil, "babel").Transparency = 0.25
	end
end

----------------------------------------------------------------- 02: zolc i sok trzustkowy cieknie z dwoch otworow
do
	local nr, dol, oz = 2, -376, ozdoby[2]
	kaluza(nr, 500, 111, 9, rgb(110, 170, 30), rgb(120, 112, 44))
	kaluza(nr, 500, 65, 9, rgb(236, 206, 70), rgb(150, 128, 56))
	rp.FilterDescendantsInstances = { jelita["02 sala zolci"].sciana }
	for s, kolor in { [1] = rgb(110, 170, 30), [-1] = rgb(236, 206, 70) } do
		local h = workspace:Raycast(V(500, dol + 17, 88), V(0, 0, s * 60), rp)
		local p = h.Position
		for i = 1, 14 do -- wargi otworu
			local a = i / 14 * 6.283
			kula(oz, 2.6, p + V(math.cos(a) * 4.2, math.sin(a) * 4.2, -s * 0.4), rgb(226, 150, 120), M.Leather, "warga")
		end
		cz(oz, Enum.PartType.Cylinder, V(0.6, 8, 8), CFrame.new(p - V(0, 0, s * 0.2)) * CFrame.Angles(0, math.pi / 2, 0), rgb(70, 40, 24), nil, "otwor")
		local poprz = p - V(0, 1.5, s * 0.6)
		for k = 1, 6 do -- struga
			local q = V(500 + los:NextNumber(-0.5, 0.5), poprz.Y - 2.2, 88 + s * math.max(23, math.abs(poprz.Z - 88) - k * 0.55))
			q = V(q.X, math.max(q.Y, dol + 0.3), q.Z)
			pret(oz, 2.2, poprz, q, kolor, nil, "struga")
			kula(oz, 2.2, q, kolor, nil, "struga")
			poprz = q
		end
	end
end
-- 05: las: wielkie kosmki, miedzy ktorymi sie chodzi
for i = 1, 60 do
	local q = wPokoju(5, 5.5, 2)
	if not q then break end
	local wolne = true
	for _, k in ozdoby[5]:GetChildren() do if k:GetAttribute("Pien") and ((k.Position - q) * V(1, 0, 1)).Magnitude < 7 then wolne = false end end
	if wolne then
		local wys = los:NextNumber(9, 22)
		local k = dodajKosmek(5, q - V(0, 0.6, 0), V(los:NextNumber(-0.12, 0.12), 1, los:NextNumber(-0.12, 0.12)).Unit, wys, los:NextNumber(3, 4.6), rgb(250, 140, 176):Lerp(rgb(214, 84, 150), los:NextNumber()))
		k:SetAttribute("Pien", true)
		twarda(k).Material = M.Fabric
	end
end
-- 08: kopuly odpornosci (kepki Peyera)
for i = 1, 40 do
	local q = wPokoju(8, 8, 4)
	if not q then break end
	local r, wolne = los:NextNumber(5, 8), true
	for _, k in ozdoby[8]:GetChildren() do if k.Name == "kopula" and ((k.Position - q) * V(1, 0, 1)).Magnitude < 12 then wolne = false end end
	if wolne then
		twarda(kula(ozdoby[8], r * 2, q - V(0, r * 0.45, 0), rgb(246, 232, 190):Lerp(rgb(222, 208, 240), los:NextNumber(0, 0.6)), M.Pebble, "kopula"))
		for j = 1, 6 do
			local a = j / 6 * 6.283
			kula(ozdoby[8], 1.6, q + V(math.cos(a) * r * 0.62, r * 0.3, math.sin(a) * r * 0.62), rgb(150, 210, 240), nil, "komorka")
		end
	end
end
-- 09: papka z kawalkami jedzenia
kaluza(9, 860, 108, 9, rgb(186, 120, 50), rgb(140, 84, 44))
kaluza(9, 814, 70, 9, rgb(206, 150, 70), rgb(140, 84, 44))
for i = 1, 26 do
	local q = wPokoju(9, 6, 2)
	if q then
		local rodzaj = i % 3
		if rodzaj == 0 then jajo(ozdoby[9], V(2, 1.6, 2.6), CFrame.new(q + V(0, 0.6, 0)) * CFrame.Angles(0, los:NextNumber(0, 6), 0.3), rgb(250, 204, 50), nil, "kukurydza")
		elseif rodzaj == 1 then kula(ozdoby[9], 2, q + V(0, 0.7, 0), rgb(110, 180, 60), nil, "groszek")
		else jajo(ozdoby[9], V(2.4, 1.6, 3.4), CFrame.new(q + V(0, 0.5, 0)) * CFrame.Angles(0, los:NextNumber(0, 6), 0), rgb(150, 50, 40), nil, "fasola") end
	end
end
-- 11: katnica: blotnista kaluza, zastawka na wejsciu z jelita cienkiego
kaluza(11, 868, -118, 9, rgb(112, 70, 34), rgb(142, 94, 56))
kaluza(11, 866, -80, 7, rgb(112, 70, 34), rgb(142, 94, 56))
for i = 0, 9 do
	local a = math.rad(-25 + i * 25.5)
	kula(ozdoby[11], 4.4, V(837 + math.cos(a) * 9.6, -396 + math.sin(a) * 9.6, -67), rgb(226, 120, 110), M.Leather, "zastawka")
end
-- 12: wyrostek: zielony sluz i utkniete pestki na koncu
for i = 1, 9 do jajo(ozdoby[12], V(1.8, 1.3, 2.8), CFrame.new(956 + los:NextNumber(-4, 5), -401.4, -84 + los:NextNumber(-5, 5)) * CFrame.Angles(0, los:NextNumber(0, 6), 0), rgb(70, 46, 30), nil, "pestka") end
krag(ozdoby[12], 4, 0.5, V(945, -401.9, -100), rgb(150, 200, 60), nil, "plyn")
-- 15: ogrod dobrych bakterii: kolorowe kepki przy scianach
do
	local KOL = { rgb(80, 220, 190), rgb(255, 196, 70), rgb(255, 110, 150), rgb(120, 170, 255), rgb(170, 235, 90) }
	for i = 1, 34 do
		local q = wPokoju(15, 9, 0.5)
		if not q then break end
		local kol = KOL[i % #KOL + 1]
		for _ = 1, 5 do
			local s = q + V(los:NextNumber(-2.4, 2.4), 0.8, los:NextNumber(-2.4, 2.4))
			local d = V(los:NextNumber(-1, 1), los:NextNumber(0.4, 1.6), los:NextNumber(-1, 1)).Unit
			dodajKosmek(15, s, d, los:NextNumber(2.4, 4.4), los:NextNumber(1, 1.6), kol:Lerp(BIALY, los:NextNumber(0, 0.25)))
		end
	end
end
-- 17: banki gazu pod sufitem i przy scianach
for i = 1, 26 do
	local r = los:NextNumber(1.5, 4.5)
	local b = kula(ozdoby[17], r * 2, V(637 + los:NextNumber(-15, 15), -352 + los:NextNumber(24, 34), los:NextNumber(146, 230)), rgb(200, 245, 235), M.Glass, "babel")
	b.Transparency = 0.55
end
-- 20: suche, popekane grudki
for i = 1, 16 do
	local q = wPokoju(20, 9, 2)
	if q then
		local r = los:NextNumber(2, 4)
		twarda(kula(ozdoby[20], r * 2, q - V(0, r * 0.3, 0), rgb(134, 92, 56):Lerp(rgb(168, 122, 78), los:NextNumber()), M.Sandstone, "grudka"))
	end
end
-- 22: polipy: grzybki na nozkach
for i = 1, 22 do
	local q = wPokoju(22, 9, 1)
	if q then
		local w, r = los:NextNumber(3, 9), los:NextNumber(2, 3.6)
		local kol = rgb(255, 140, 110):Lerp(rgb(255, 196, 120), los:NextNumber())
		twarda(pret(ozdoby[22], r * 0.9, q - V(0, 0.5, 0), q + V(0, w, 0), kol:Lerp(rgb(120, 60, 90), 0.35), M.Leather, "nozka"))
		twarda(kula(ozdoby[22], r * 2, q + V(0, w, 0), kol, M.Pebble, "polip"))
	end
end
-- 23: sine zyly na scianach i zacisniety zwieracz na koncu
do
	local oz, dol = ozdoby[23], -414
	rp.FilterDescendantsInstances = { jelita["23 odbytnica"].sciana }
	for i = 1, 12 do
		local az, poprz = i / 12 * 6.283 + 0.2, nil
		for k = 0, 8 do
			local el = -0.2 + k * 0.15
			local a = az + math.sin(k * 0.9 + i) * 0.1
			local h = workspace:Raycast(V(940, dol + 10, 81), V(math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el)) * 80, rp)
			local p = h and h.Position
			if p and poprz and (p - poprz).Magnitude < 14 then
				pret(oz, 1.5, poprz, p, rgb(84, 70, 150), M.SmoothPlastic, "zyla")
				kula(oz, 1.5, p, rgb(84, 70, 150), M.SmoothPlastic, "zyla")
			end
			poprz = p
		end
	end
	for pier, d in { { 10, 16, 2.9 }, { 6, 11, 2.7 }, { 2.2, 5, 2.4 } } do
		for i = 1, d[2] do
			local a = i / d[2] * 6.283 + pier * 0.3
			twarda(kula(oz, d[3] * 2, V(982 + pier * 0.8, dol + 11 + math.sin(a) * d[1], 78 + math.cos(a) * d[1]), rgb(206, 92 - pier * 8, 96 - pier * 8), M.Leather, "zwieracz"))
		end
	end
end
----------------------------------------------------------------- wience przejsc: zakrywaja kanty miedzy pokojami w roznych kolorach
local WIENCE = {
	{ 1, V(392, -352, 88), "X", 8.5 }, { 2, V(452, -352, 88), "X", 9 }, { 3, V(532, -370, 88), "X", 9 }, { 4, V(602, -396, 88), "X", 12 }, { 5, V(672, -396, 88), "X", 12 },
	{ 6, V(727, -396, 138), "Z", 11.5 }, { 7, V(727, -396, 38), "Z", 11.5 }, { 8, V(782, -396, 187), "X", 11.5 }, { 10, V(782, -396, -11), "X", 11.5 },
	{ 9, V(837, -396, 138), "Z", 11 }, { 10, V(837, -396, 38), "Z", 11.5 }, { 10, V(837, -396, -60), "Z", 9 }, { 12, V(892, -397, -100), "X", 8 },
	{ 13, V(782, -369, -100), "X", 13 }, { 14, V(672, -344, -100), "X", 13 }, { 18, V(672, -344, 276), "X", 13 }, { 19, V(782, -369, 276), "X", 13 },
	{ 20, V(892, -394, 276), "X", 14 }, { 21, V(932, -394, 216), "Z", 14 }, { 22, V(932, -394, 126), "Z", 13 },
}
for _, w in WIENCE do dodajPierscien(w[1], w[2], if w[3] == "X" then Vector3.xAxis else Vector3.zAxis, w[4] + 0.8, WYGLAD[w[1]].fa) end
pierscien:Destroy()
kosmek:Destroy()
local n = 0
for _, d in jelita:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return n .. " czesci"