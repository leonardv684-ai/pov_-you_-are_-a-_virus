-- ServerStorage.BudowaWirusow (ModuleScript)
-- Buduje modele: wirus gracza po nosie i 5 dobrych bakterii (straznikow ciala). Gra go nie uzywa.
-- Zmiana wygladu: popraw liczby i w Edit uruchom require(...:Clone()).zbuduj("wirus") albo zbuduj(1..5).
-- Srodek modelu to (0,0,0), przod to -Z. Bakterie maja srednice ok. 8, wirus ok. 3,6.
local rgb = Color3.fromRGB
local V = Vector3.new

local function part(m, ksztalt, rozmiar, cf, kolor)
	local p = Instance.new("Part")
	p.Shape = ksztalt
	p.Size = rozmiar
	p.CFrame = cf
	p.Color = kolor
	p.Material = if m.Name == "Blask" then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = m
	return p
end

local function ball(m, d, poz, kolor)
	return part(m, Enum.PartType.Ball, Vector3.one * d, CFrame.new(poz), kolor)
end

local function pret(m, d, a, b, kolor)
	local gora = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local cf = CFrame.lookAt((a + b) / 2, b, gora) * CFrame.Angles(0, math.pi / 2, 0)
	return part(m, Enum.PartType.Cylinder, V((b - a).Magnitude, d, d), cf, kolor)
end

-- rog albo kiel: coraz cienszy, na koncu ostry
local function rog(m, a, b, d, kolor, wygiecie, kroki)
	kroki = kroki or 4
	local prev = a
	for i = 1, kroki do
		local t = i / kroki
		local q = a:Lerp(b, t) + V(0, (wygiecie or 0) * t * t, 0)
		local gr = d * (1 - (i - 1) / kroki * 0.8)
		pret(m, gr, prev, q, kolor)
		ball(m, gr, prev, kolor)
		prev = q
	end
	ball(m, d * 0.3, prev, kolor)
end

local function grupy(nazwy)
	local g = {}
	for _, n in nazwy do
		g[n] = Instance.new("Model")
		g[n].Name = n
	end
	return g
end

local function wirus()
	local g = grupy({ "Cialo", "Korony", "Blask", "Buzia" })
	local R = 1.25
	local BRAZ, CIEMNY, JASNY = rgb(112, 60, 30), rgb(66, 32, 17), rgb(156, 92, 48)
	local ZAR = rgb(255, 95, 15)
	local function kierunek(i, n, fi)
		local y = 1 - 2 * (i + 0.5) / n
		local r = math.sqrt(1 - y * y)
		local a = i * 2.39996 + fi
		return V(math.cos(a) * r, y, math.sin(a) * r)
	end
	local function twarz(d) return d.Z < -0.5 and math.abs(d.Y) < 0.66 end
	ball(g.Cialo, R * 2, Vector3.zero, BRAZ)
	local kolce = {}
	for i = 0, 27 do
		local d = kierunek(i, 28, 0)
		if not twarz(d) then
			table.insert(kolce, d)
			ball(g.Cialo, 0.5, d * 1.12, JASNY)
			ball(g.Cialo, 0.32, d * 1.3, JASNY)
			pret(g.Cialo, 0.17, d * 1.2, d * 1.66, JASNY)
			local bok = (if math.abs(d.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis):Cross(d).Unit
			local bok2 = d:Cross(bok)
			for k = 0, 2 do
				local a = k * math.pi * 2 / 3
				ball(g.Korony, 0.25, d * 1.66 + (bok * math.cos(a) + bok2 * math.sin(a)) * 0.14, rgb(205, 110, 45))
			end
			ball(g.Blask, 0.24, d * 1.74, ZAR)
		end
	end
	-- swiecace pecherzyki miedzy kolcami
	local pecherze = {}
	for i = 0, 119 do
		local d = kierunek(i, 120, 1.3)
		local wolne = not twarz(d)
		for _, k in kolce do if (k - d).Magnitude < 0.31 then wolne = false end end
		for _, k in pecherze do if (k - d).Magnitude < 0.6 then wolne = false end end
		if wolne then
			table.insert(pecherze, d)
			ball(g.Cialo, 0.42, d * 1.12, CIEMNY)
			ball(g.Blask, 0.2, d * 1.27, ZAR)
		end
	end
	local f = g.Buzia
	local function pow(x, y, e) return V(x, y, -math.sqrt((R + e) ^ 2 - x * x - y * y)) end
	local BIEL = rgb(255, 250, 236)
	for s = -1, 1, 2 do
		ball(f, 0.54, pow(s * 0.35, 0.19, -0.15), CIEMNY)
		ball(f, 0.46, pow(s * 0.35, 0.18, -0.07), BIEL)
		ball(f, 0.3, pow(s * 0.33, 0.165, 0.045), rgb(235, 120, 25))
		ball(f, 0.18, pow(s * 0.322, 0.16, 0.12), rgb(20, 10, 8))
		ball(f, 0.075, pow(s * 0.322 + 0.05, 0.215, 0.185), rgb(255, 255, 255))
		local b1, b2 = pow(s * 0.1, 0.32, 0.14), pow(s * 0.62, 0.5, 0.09)
		pret(f, 0.15, b1, b2, CIEMNY)
		ball(f, 0.15, b1, CIEMNY)
		ball(f, 0.15, b2, CIEMNY)
	end
	for i = -7, 7 do
		local t = i / 7
		local x, y = t * 0.46, -0.42 + 0.16 * t * t
		local d = 0.08 + 0.17 * math.sqrt(1 - t * t)
		ball(f, d + 0.07, pow(x, y, -0.03), CIEMNY)
		ball(f, d, pow(x, y, 0.02), rgb(120, 18, 22))
	end
	for s = -1, 1, 2 do rog(f, pow(s * 0.2, -0.33, 0.09), pow(s * 0.2, -0.47, 0.12), 0.13, BIEL, 0, 3) end
	return g
end

local STAL, CSTAL, ZLOTO = rgb(150, 160, 175), rgb(70, 77, 94), rgb(245, 190, 60)
local KOLORY = { -- cialo, ciemny, jasny
	{ rgb(35, 165, 160), rgb(18, 100, 105), rgb(120, 230, 220) },
	{ rgb(235, 170, 30), rgb(150, 95, 15), rgb(255, 215, 110) },
	{ rgb(230, 95, 30), rgb(140, 45, 15), rgb(255, 160, 90) },
	{ rgb(120, 65, 205), rgb(65, 30, 125), rgb(175, 130, 250) },
	{ rgb(200, 30, 55), rgb(105, 12, 30), rgb(255, 105, 115) },
}

local function bakteria(k)
	local g = grupy({ "Cialo", "Buzia", "Sprzet" })
	local m, f, u = g.Cialo, g.Buzia, g.Sprzet
	local a, b, c = table.unpack(KOLORY[k])
	local R, h = 2.2, 1.35
	pret(m, R * 2, V(0, -h, 0), V(0, h, 0), a)
	ball(m, R * 2, V(0, h, 0), a)
	ball(m, R * 2, V(0, -h, 0), a)
	for _, t in { { 0.7, 0.2, 1 }, { 2.3, -0.4, 1.2 }, { 1.4, -1.2, 0.9 }, { 2.9, 0.6, 0.8 }, { 0.1, -1, 0.8 } } do
		local r = R - t[3] * 0.33
		ball(m, t[3], V(math.cos(t[1]) * r, t[2], math.sin(t[1]) * r), b)
	end
	-- ostre kolce na bokach i plecach
	local n = 8 + k * 2
	for i = 0, n - 1 do
		local q = i * 2.39996
		local y = -1.7 + 2.6 * (i + 0.5) / n
		local d = V(math.cos(q), 0, math.sin(q))
		if d.Z > -0.1 then rog(m, V(0, y, 0) + d * (R - 0.15), V(0, y + 0.25, 0) + d * (R + 0.95), 0.5, c, 0, 3) end
	end
	-- piesci w gardzie
	for s = -1, 1, 2 do
		local bark, lokiec, dlon = V(s * 1.9, -0.9, -0.5), V(s * 2.75, -1.5, -1.3), V(s * 2.1, -0.95, -2.4)
		pret(m, 0.75, bark, lokiec, b)
		ball(m, 0.75, lokiec, b)
		pret(m, 0.75, lokiec, dlon, b)
		ball(u, 1.35, dlon, if k >= 4 then STAL else c)
		for j = -1, 1 do ball(u, 0.45, dlon + V(j * 0.36, 0.1, -0.6), if k >= 4 then CSTAL else b) end
	end
	-- twarz: zmruzone oczy, grube brwi, zacisniete zeby
	local function p(x, y, e) return V(x, y, -math.sqrt((R + e) ^ 2 - x * x)) end
	local BIEL, BREW = rgb(255, 250, 240), rgb(40, 22, 30)
	for s = -1, 1, 2 do
		ball(f, 1.2, p(s * 0.82, 0.38, -0.36), b)
		ball(f, 1.05, p(s * 0.82, 0.33, -0.2), BIEL)
		ball(f, 0.62, p(s * 0.74, 0.28, 0.08), if k == 5 then rgb(255, 170, 20) else a:Lerp(rgb(20, 20, 20), 0.35))
		ball(f, 0.36, p(s * 0.72, 0.27, 0.24), rgb(15, 10, 15))
		ball(f, 0.15, p(s * 0.72 + 0.12, 0.4, 0.38), rgb(255, 255, 255))
		local x1, x2 = p(s * 0.2, 0.42, 0.38), p(s * 1.45, 1, 0.2)
		pret(f, 0.42, x1, x2, BREW)
		ball(f, 0.42, x1, BREW)
		ball(f, 0.42, x2, BREW)
	end
	for i = -4, 4 do
		local t = i / 4
		ball(f, 0.72, p(t * 0.85, -0.92 - 0.22 * t * t, -0.12), rgb(45, 10, 18))
	end
	for i = -2, 2 do
		local x = i * 0.36
		local q = p(x, -0.92 - 0.05 * i * i, 0.2)
		for z = -1, 1, 2 do
			part(f, Enum.PartType.Block, V(0.31, 0.25, 0.2), CFrame.lookAlong(q + V(0, z * 0.14, 0), V(x, 0, q.Z)), BIEL)
		end
	end
	for s = -1, 1, 2 do rog(f, p(s * 0.72, -1.28, 0.2), p(s * 0.72, -0.66, 0.34), 0.28, BIEL, 0, 3) end

	-- wyposazenie: kazda faza ma wiecej pancerza
	local function helm(k1, k2)
		ball(u, R * 2 + 0.35, V(0, h + 0.3, 0), k1)
		pret(u, R * 2 + 0.5, V(0, h - 0.45, 0), V(0, h - 0.1, 0), k2)
	end
	local function barki(k1, k2, kolce)
		for s = -1, 1, 2 do
			ball(u, 1.9, V(s * 2.1, 0.1, 0.2), k1)
			for i = 0, kolce - 1 do rog(u, V(s * 2.8, 0.5 - i * 0.5, 0.2), V(s * 3.75, 1.3 - i * 1.2, 0.2), 0.6, k2) end
		end
		pret(u, R * 2 + 0.3, V(0, -h - 0.65, 0), V(0, -h - 0.1, 0), CSTAL)
	end
	if k == 1 then -- opaska wojownika
		local CZERW = rgb(205, 40, 45)
		pret(u, R * 2 + 0.16, V(0, h - 0.25, 0), V(0, h + 0.3, 0), CZERW)
		rog(u, V(0.3, h, R), V(1.1, h - 0.9, R + 0.9), 0.5, CZERW)
		rog(u, V(-0.1, h, R), V(-0.5, h - 1.1, R + 0.9), 0.5, CZERW)
	elseif k == 2 then
		helm(STAL, CSTAL)
		for i = -1, 1 do
			local y = h - 0.5 * math.abs(i)
			rog(u, V(0, y + 2.2, i * 1.1), V(0, y + 3.1, i * 1.5), 0.6, CSTAL)
		end
	elseif k == 3 then
		helm(CSTAL, STAL)
		for s = -1, 1, 2 do rog(u, V(s * 1.8, h + 1, 0), V(s * 3.2, h + 1.5, -0.3), 0.95, BIEL, 1, 5) end
	elseif k == 4 then
		helm(STAL, CSTAL)
		barki(STAL, CSTAL, 1)
		for s = -1, 1, 2 do rog(u, V(s * 1.3, h + 1.7, 0), V(s * 1.9, h + 2.4, 0.1), 0.75, CSTAL, 0.5) end
	else
		helm(CSTAL, ZLOTO)
		barki(CSTAL, ZLOTO, 2)
		for i = 0, 6 do
			local q = i / 7 * math.pi * 2 - math.pi / 2
			rog(u, V(math.cos(q) * 1.8, h + 1.1, math.sin(q) * 1.8), V(math.cos(q) * 2.3, h + 2.6, math.sin(q) * 2.3), 0.7, ZLOTO)
		end
		ball(u, 0.9, V(0, -h - 0.4, -R), ZLOTO)
	end
	return g
end

local M = {}

-- "wirus" albo numer fazy 1-5. Kazda grupa czesci to jedna unia (limit 20 tys. trojkatow).
function M.zbuduj(ktory)
	local g = if ktory == "wirus" then wirus() else bakteria(ktory)
	local model = Instance.new("Model")
	model.Name = if ktory == "wirus" then "Wirus po nosie" else tostring(ktory)
	for nazwa, grupa in g do
		grupa.Parent = workspace
		local czesci = grupa:GetChildren()
		local pierwsza = table.remove(czesci, 1)
		local ok, unia = pcall(pierwsza.UnionAsync, pierwsza, czesci, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
		grupa:Destroy()
		if not ok then
			model:Destroy()
			error(model.Name .. " " .. nazwa .. ": " .. tostring(unia))
		end
		unia.Name = nazwa
		unia.UsePartColor = false
		unia.SmoothingAngle = 40
		unia.Material = if nazwa == "Blask" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		unia.Anchored = true
		unia.CanCollide = false
		unia.CanQuery = false
		unia.CanTouch = false
		unia.PivotOffset = unia.CFrame:Inverse()
		unia.Parent = model
		if nazwa == "Cialo" then model.PrimaryPart = unia end
	end
	return model
end

return M
