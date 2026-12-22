-- ServerStorage.BudowaWirusow (ModuleScript)
-- Buduje modele: wirus gracza po nosie i 5 dobrych bakterii (ksztalty jak u prawdziwych bakterii). Gra go nie uzywa.
-- Zmiana wygladu: popraw liczby i w Edit uruchom require(...:Clone()).zbuduj("wirus"), zbuduj("rogaty") (wirus po brzuchu), zbuduj("krol") (na koniec gry) albo zbuduj(1..5).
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

-- Dwa mocniejsze wirusy, oba maja mniej trojkatow niz brazowy:
-- krol(false) = wirus po brzuchu: ciemny braz, zarzace sie rogi i dwa duze rogi na glowie
-- krol(true) = krol wirusow na koniec gry: fiolet, zlota korona i zielony kwas
-- Buzia jest w tym samym miejscu co u brazowego, bo pasuja do niej policzki z kwasem (BrzuchWzory.BuziaBrazowa).
local function krol(korona)
	local g = grupy(if korona then { "Cialo", "Rogi", "Blask", "Korona", "Buzia", "Oczy" } else { "Cialo", "Rogi", "Blask", "Buzia", "Oczy" })
	local R = 1.25
	local FIOLET, CIEMNY, JASNY = rgb(74, 34, 122), rgb(34, 14, 60), rgb(132, 72, 196)
	local KWAS, ZLOTO = rgb(120, 255, 60), rgb(255, 196, 50)
	local USTA = rgb(60, 140, 25)
	if not korona then
		FIOLET, CIEMNY, JASNY = rgb(96, 30, 22), rgb(42, 12, 10), rgb(158, 62, 36)
		KWAS, ZLOTO, USTA = rgb(255, 120, 20), rgb(240, 205, 160), rgb(150, 20, 20)
	end
	local function kierunek(i, n, fi)
		local y = 1 - 2 * (i + 0.5) / n
		local r = math.sqrt(1 - y * y)
		local a = i * 2.39996 + fi
		return V(math.cos(a) * r, y, math.sin(a) * r)
	end
	local function zajete(d) return (d.Z < -0.45 and math.abs(d.Y) < 0.7) or d.Y > (if korona then 0.68 else 0.8) end -- buzia i czubek glowy
	ball(g.Cialo, R * 2, Vector3.zero, FIOLET)
	local rogi = {}
	for i = 0, 25 do
		local d = kierunek(i, 26, 0.4)
		if not zajete(d) then
			table.insert(rogi, d)
			ball(g.Cialo, 0.62, d * 1.14, JASNY)
			-- rog wygina sie do gory i do tylu
			local a, prev = d * 1.2, nil
			local dl = if d.Y < -0.3 then 0.42 else 0.85 -- dolne sa krotsze, zeby nie wchodzily w podloge
			for k = 0, 3 do
				local s = k / 3
				local q = a + d * dl * s + V(0, 0.34, 0.16) * s * s
				if prev then pret(g.Rogi, 0.4 - 0.1 * k, prev, q, if k == 3 then ZLOTO elseif k == 2 then JASNY else FIOLET) end
				prev = q
			end
			ball(g.Blask, 0.27, prev, KWAS)
		end
	end
	-- pecherze kwasu miedzy rogami
	local pecherze = {}
	for i = 0, 99 do
		local d = kierunek(i, 100, 2.1)
		local wolne = not zajete(d)
		for _, k in rogi do if (k - d).Magnitude < 0.36 then wolne = false end end
		for _, k in pecherze do if (k - d).Magnitude < 0.7 then wolne = false end end
		if wolne then
			table.insert(pecherze, d)
			ball(g.Cialo, 0.5, d * 1.1, CIEMNY)
			ball(g.Blask, 0.3, d * 1.24, KWAS)
		end
	end
	if not korona then
		-- dwa duze rogi na glowie, wygiete do gory
		for s = -1, 1, 2 do
			local prev
			for k = 0, 6 do
				local u = k / 6
				local q = V(s * (0.5 + 0.62 * math.sin(u * 2.2)), 1 + 0.95 * u, -0.2 - 0.15 * u)
				if prev then
					local gr, kol = 0.46 - 0.33 * u, if k > 4 then ZLOTO elseif k > 2 then JASNY else CIEMNY
					pret(g.Rogi, gr, prev, q, kol)
					ball(g.Rogi, gr, q, kol)
				end
				prev = q
			end
			ball(g.Cialo, 0.62, V(s * 0.5, 1.02, -0.2), JASNY)
		end
	end
	-- korona
	local function wokol(a, r, y) return V(math.sin(a) * r, y, -math.cos(a) * r) end
	local N = 8
	for i = 0, if korona then N * 2 - 1 else -1 do
		local a, b = i / N * math.pi, (i + 1) / N * math.pi
		pret(g.Korona, 0.26, wokol(a, 0.86, 0.98), wokol(b, 0.86, 0.98), ZLOTO)
		ball(g.Korona, 0.26, wokol(a, 0.86, 0.98), ZLOTO)
	end
	for i = 0, if korona then N - 1 else -1 do
		local a = i / N * math.pi * 2
		local wys = if i % 2 == 0 then 0.8 else 0.5
		rog(g.Korona, wokol(a, 0.86, 1), wokol(a, 1.04, 1 + wys), 0.28, ZLOTO, 0, 3)
		ball(g.Blask, if i % 2 == 0 then 0.22 else 0.15, wokol(a, 1.05, 1.04 + wys), KWAS)
	end

	local f = g.Buzia
	local function pow(x, y, e) return V(x, y, -math.sqrt((R + e) ^ 2 - x * x - y * y)) end
	local BIEL = rgb(255, 250, 236)
	for s = -1, 1, 2 do
		ball(f, 0.6, pow(s * 0.36, 0.2, -0.16), CIEMNY)
		ball(g.Oczy, 0.5, pow(s * 0.36, 0.19, -0.08), KWAS)
		if korona then -- pionowa zrenica
			pret(f, 0.12, pow(s * 0.33, 0.29, 0.13), pow(s * 0.33, 0.07, 0.14), rgb(12, 6, 18))
		else
			ball(f, 0.22, pow(s * 0.33, 0.17, 0.09), rgb(20, 8, 6))
			ball(f, 0.08, pow(s * 0.33 + 0.05, 0.23, 0.18), rgb(255, 255, 255))
		end
		local b1, b2 = pow(s * 0.08, 0.3, 0.17), pow(s * 0.7, 0.6, 0.12)
		pret(f, 0.2, b1, b2, CIEMNY)
		ball(f, 0.2, b1, CIEMNY)
		ball(f, 0.2, b2, CIEMNY)
	end
	for i = -7, 7 do
		local k = i / 7
		local x, y = k * 0.52, -0.42 + 0.2 * k * k
		local d = 0.09 + 0.2 * math.sqrt(1 - k * k)
		ball(f, d + 0.08, pow(x, y, -0.03), CIEMNY)
		ball(f, d, pow(x, y, 0.02), USTA)
	end
	for s = -1, 1, 2 do
		rog(f, pow(s * 0.27, -0.28, 0.09), pow(s * 0.25, -0.56, 0.14), 0.16, BIEL, 0, 3)
		rog(f, pow(s * 0.1, -0.32, 0.1), pow(s * 0.1, -0.45, 0.13), 0.1, BIEL, 0, 2)
	end
	return g
end

local KOLORY = { -- blona, wnetrze, rzeski
	{ rgb(70, 165, 150), rgb(20, 85, 85), rgb(120, 195, 175) },
	{ rgb(205, 165, 75), rgb(125, 80, 25), rgb(225, 195, 125) },
	{ rgb(205, 105, 65), rgb(120, 40, 25), rgb(225, 150, 110) },
	{ rgb(130, 85, 175), rgb(60, 25, 100), rgb(170, 130, 205) },
	{ rgb(170, 45, 70), rgb(80, 10, 30), rgb(215, 100, 115) },
	{ rgb(120, 205, 45), rgb(45, 95, 15), rgb(190, 235, 95) },
}

-- ksztalt: lista odcinkow { od, do, promien } blony, zbudowany pionowo; caly model jest potem pochylony do przodu
local KSZTALTY = {
	{ { V(0, -1.7, 0), V(0, 1.7, 0), 1.85 } }, -- paleczka
	{ { V(0, 1.6, 0), V(0, 1.6, 0), 2 }, { V(0.25, -1.6, 0.2), V(0.25, -1.6, 0.2), 1.9 } }, -- dwoinka
	{ { V(0, -2.4, 1), V(0, -0.9, 0.25), 1.55 }, { V(0, -0.9, 0.25), V(0, 0.8, 0.1), 1.6 }, { V(0, 0.8, 0.1), V(0, 2.2, 0), 1.65 } }, -- zgieta
	{ { V(0, -2.5, 0), V(0, 0.4, 0), 1.35 }, { V(0, 0.4, 0), V(-1.75, 2.1, 0), 1.3 }, { V(0, 0.4, 0), V(1.75, 2.1, 0), 1.3 } }, -- bifidobakteria, ksztalt Y
	{ { V(0, -1.9, 0), V(0, 1.8, 0), 2.1 } }, -- gruba paleczka
	{ { V(0.9, -2.5, 0.3), V(-0.6, -1.2, 0), 1.35 }, { V(-0.6, -1.2, 0), V(0.6, 0.5, 0), 1.4 }, { V(0.6, 0.5, 0), V(0, 2.1, 0), 1.55 } }, -- skrecona, z brzucha
}
local OCZY = { V(0, 1.7, 0), V(0, 1.6, 0), V(0, 2.2, 0), V(0, 0.6, 0), V(0, 1.8, 0), V(0, 2.1, 0) } -- srodek kuli, na ktorej sa oczy
local WICI = { 0, 0, 3, 2, 5, 4 }
local POCHYLENIE = math.rad(38)

local function bakteria(k)
	local g = grupy({ "Cialo", "Wnetrze", "Rzeski", "Blask" })
	local a, b, c = table.unpack(KOLORY[k])
	local los = Random.new(k * 7)
	local odcinki = KSZTALTY[k]
	local function wSrodku(p, zapas) -- czy punkt jest w blonie
		for _, o in odcinki do
			local d = o[2] - o[1]
			local t = if d.Magnitude > 0 then math.clamp((p - o[1]):Dot(d) / d:Dot(d), 0, 1) else 0
			if (p - (o[1] + d * t)).Magnitude < o[3] - zapas then return true end
		end
		return false
	end
	for i, o in odcinki do
		ball(g.Cialo, o[3] * 2, o[1], a)
		if (o[2] - o[1]).Magnitude > 0 then
			pret(g.Cialo, o[3] * 2, o[1], o[2], a)
			ball(g.Cialo, o[3] * 2, o[2], a)
		end
		-- skrecona nic DNA
		local os = if (o[2] - o[1]).Magnitude > 0 then o[2] - o[1] else V(0, 1.6, 0)
		local start = (o[1] + o[2]) / 2 - os / 2
		local prev
		for j = 0, 12 do
			local q = start + os * (j / 12) + V(math.sin(j * 1.1 + i), 0, math.cos(j * 1.1 + i)) * o[3] * 0.45
			ball(g.Wnetrze, 0.3, q, b)
			if prev then pret(g.Wnetrze, 0.3, prev, q, b) end
			prev = q
		end
	end
	-- ziarenka w srodku
	local ile = 0
	while ile < 16 do
		local p = V(los:NextNumber(-3, 3), los:NextNumber(-4, 4), los:NextNumber(-2.5, 2.5))
		if wSrodku(p, 0.4) then
			ile += 1
			ball(g.Wnetrze, los:NextNumber(0.25, 0.5), p, if ile % 3 == 0 then c else b)
		end
	end
	-- rzeski: cienkie wloski na calej blonie
	local srodekOczu = OCZY[k]
	local przod = V(0, math.sin(POCHYLENIE), -math.cos(POCHYLENIE))
	local rzeski = if k == 5 then 44 else 38
	for n = 1, rzeski do
		local o = odcinki[(n - 1) % #odcinki + 1]
		local kier = los:NextUnitVector()
		local start = o[1]:Lerp(o[2], los:NextNumber())
		local p = start + kier * o[3]
		local przyOczach = (p - (srodekOczu + przod * o[3])).Magnitude < 1.7
		if not przyOczach and not wSrodku(start + kier * (o[3] + 0.5), 0) then
			local dl = los:NextNumber(0.55, 0.95)
			local zgiecie = los:NextUnitVector() * 0.3
			local gr = if k == 5 then 0.2 else 0.13
			local p2, p3 = p + kier * dl * 0.5, p + kier * dl + zgiecie
			pret(g.Rzeski, gr, p - kier * 0.2, p2, c)
			pret(g.Rzeski, gr * 0.75, p2, p3, c)
		end
	end
	-- wici: dlugie falujace ogony z tylu
	local dol = odcinki[1][1]
	for n = 1, WICI[k] do
		local kat = n / WICI[k] * math.pi * 2
		local bok = V(math.cos(kat) * 0.8, 0, math.sin(kat) * 0.8)
		local start = dol + bok + V(0, -odcinki[1][3] * 0.85, 0)
		local prev = start
		for j = 1, 10 do
			local t = j / 10
			local q = start + bok * t * 1.2 + V(math.sin(t * 9 + n) * 0.4 * t, -2.4 * t, 1.6 * t + math.cos(t * 9 + n) * 0.3 * t)
			pret(g.Rzeski, 0.3 - 0.18 * t, prev, q, c)
			ball(g.Rzeski, 0.3 - 0.18 * t, q, c)
			prev = q
		end
	end
	-- waskie oczy
	local r = if k == 4 then 1.6 else odcinki[#odcinki][3]
	if k == 2 then r = 2 end
	for s = -1, 1, 2 do
		local function p(x, y, e) return srodekOczu + (przod * math.sqrt(r * r - x * x - y * y) + V(x, 0, 0) + V(0, math.cos(POCHYLENIE), math.sin(POCHYLENIE)) * y).Unit * (r + e) end
		local w, z = p(s * 0.28, -0.02, -0.06), p(s * 0.8, 0.27, -0.06)
		pret(g.Wnetrze, 0.38, w, z, rgb(25, 10, 18))
		ball(g.Wnetrze, 0.38, w, rgb(25, 10, 18))
		ball(g.Wnetrze, 0.38, z, rgb(25, 10, 18))
		w, z = p(s * 0.32, 0, 0.08), p(s * 0.76, 0.23, 0.08)
		local oko = rgb(255, 205, 110)
		pret(g.Blask, 0.16, w, z, oko)
		ball(g.Blask, 0.16, w, oko)
		ball(g.Blask, 0.16, z, oko)
	end
	local obrot = CFrame.Angles(-POCHYLENIE, 0, 0)
	for _, grupa in g do
		for _, czesc in grupa:GetChildren() do czesc.CFrame = obrot * czesc.CFrame end
	end
	return g
end

local M = {}

-- "wirus", numer fazy 1-5 albo 6: bakteria z brzucha ("zoladkowy"). Kazda grupa czesci to jedna unia (limit 20 tys. trojkatow).
function M.zbuduj(ktory)
	local gracza = type(ktory) == "string" -- wirus gracza, a nie bakteria
	local g = if ktory == "wirus" then wirus() elseif gracza then krol(ktory == "krol") else bakteria(ktory)
	local model = Instance.new("Model")
	model.Name = if ktory == "wirus" then "Wirus po nosie" elseif ktory == "krol" then "Krol wirusow (na koniec gry)" elseif ktory == "rogaty" then "Wirus po brzuchu" elseif ktory == 6 then "zoladkowy" else tostring(ktory)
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
		unia.Material = if nazwa == "Blask" or nazwa == "Oczy" then Enum.Material.Neon elseif nazwa == "Korona" then Enum.Material.Metal else Enum.Material.SmoothPlastic
		unia.Anchored = true
		if not gracza and nazwa == "Cialo" then unia.Transparency = 0.4 end -- blona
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
