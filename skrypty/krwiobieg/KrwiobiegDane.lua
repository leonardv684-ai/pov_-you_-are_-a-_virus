-- ReplicatedStorage.KrwiobiegDane (ModuleScript)
-- Jedno zrodlo prawdy o naczyniu: trasa, promienie, strefy, tetno.
-- s rosnie POD PRAD: od dolu (usta) do gory (nos). Krew plynie w strone malejacego s.
local D = {}

D.BEAT = 1.1 -- sekundy na jedno uderzenie serca

local V = Vector3.new
-- pozycja srodka, promien w srodku, strefa OD tego punktu, znacznik
local P = {
	{ V(-244.3, -15.3, 0.2), 4.6, "rynna" },
	{ V(-242.6, -9.3, 16.4), 4.6, "rynna" },
	{ V(-240.0, -3.4, 32.4), 4.6, "rynna" },
	{ V(-236.5, 1.8, 48.5), 4.6, "rynna" },
	{ V(-233.4, 5.1, 62.2), 4.6, "rynna" },
	{ V(-231.0, 10.5, 76.7), 4.6, "rynna" },
	{ V(-231.8, 14.5, 85.7), 4.6, "rynna" },
	{ V(-233.5, 22.2, 102), 5, "zyla", "start" },
	{ V(-237, 25, 112), 5.2, "zyla" },
	{ V(-250, 27.5, 121), 6, "zyla" },
	{ V(-280, 30, 122), 8, "zyla" },
	{ V(-330, 35, 118), 10, "zyla", "zastawka1" },
	{ V(-375, 39, 98), 10, "zyla" },
	{ V(-402, 42, 60), 10, "zyla", "zastawka2" },
	{ V(-430, 44, 24), 10, "zyla" },
	{ V(-470, 45, 12), 11, "zatoka", "zatokaDol" },
	{ V(-500, 45, 13), 20, "zatoka" },
	{ V(-550, 45, 28), 20, "zatoka" },
	{ V(-582, 45, 50), 10, "skrzep", "zatokaGora" },
	{ V(-603, 46, 82), 9, "skrzep", "skrzep" },
	{ V(-609, 49, 112), 5.5, "kapilara", "kapilaraDol" },
	{ V(-598, 52, 146), 5.5, "kapilara" },
	{ V(-570, 54, 164), 5.5, "kapilara" },
	{ V(-540, 55, 176), 5.5, "tetnica", "kapilaraGora" },
	{ V(-505, 55, 192), 9, "tetnica", "patrolDol" },
	{ V(-460, 53, 208), 9, "tetnica", "wneka1" },
	{ V(-410, 49, 208), 9, "tetnica" },
	{ V(-365, 45.5, 198), 9, "tetnica", "wneka2" },
	{ V(-325, 42, 186), 8.5, "tetnica", "patrolGora" },
	{ V(-290, 38.5, 168), 7, "tetnica" },
	{ V(-262, 36, 158), 5.5, "tetnica" },
	{ V(-245, 35.6, 160.5), 5.1, "tetnica" },
	{ V(-233, 36.6, 171.6), 5, "rynna", "koniec" },
	{ V(-227.2, 35.8, 179.3), 4.6, "rynna" },
	{ V(-216.5, 37.5, 191.3), 4.6, "rynna" },
	{ V(-204.0, 39.9, 200.1), 4.6, "rynna" },
	{ V(-192.2, 43.0, 207.5), 4.6, "rynna" },
	{ V(-181.2, 46.1, 218.5), 4.6, "rynna" },
	{ V(-175.0, 48.0, 227.3), 4.6, "rynna" },
	{ V(-172.8, 50.4, 238.6), 4.6, "rynna" },
	{ V(-176.8, 52.9, 249.7), 4.6, "rynna" },
}

-- Wyglad i prad w kazdej strefie.
-- prad = ile studow/s spycha gracza, puls = ile dochodzi przy uderzeniu serca
D.STREFY = {
	rynna = { prad = 0, puls = 0, krew = 15, kolor = Color3.fromRGB(200, 90, 90) },
	zyla = { prad = 1, puls = 0.5, krew = 12, kolor = Color3.fromRGB(188, 108, 132) },
	zatoka = { prad = 1, puls = 0, krew = 7, kolor = Color3.fromRGB(176, 98, 126) },
	skrzep = { prad = 0, puls = 0, krew = 8, kolor = Color3.fromRGB(186, 100, 112) },
	kapilara = { prad = 1, puls = 0.5, krew = 9, kolor = Color3.fromRGB(246, 178, 172) },
	tetnica = { prad = 1.5, puls = 3, krew = 16, kolor = Color3.fromRGB(240, 112, 100) },
}

-- Probkowanie trasy co KROK studow
local KROK = 1
local pos, rad, zon = {}, {}, {}
D.Znacznik = {}
do
	local dense, dr, dz, marks = {}, {}, {}, {}
	for i = 1, #P - 1 do
		local a = P[math.max(i - 1, 1)][1]
		local b, c = P[i][1], P[i + 1][1]
		local d = P[math.min(i + 2, #P)][1]
		-- styczne skalowane dlugoscia odcinka: nie robi petli przy nierownych odstepach
		local len = (c - b).Magnitude
		local m1 = (c - a).Unit * len
		local m2 = (d - b).Unit * len
		if P[i][4] then marks[P[i][4]] = #dense + 1 end
		for k = 0, 39 do
			local t = k / 40
			local t2, t3 = t * t, t * t * t
			table.insert(dense, b * (2 * t3 - 3 * t2 + 1) + m1 * (t3 - 2 * t2 + t) + c * (-2 * t3 + 3 * t2) + m2 * (t3 - t2))
			local e = t * t * (3 - 2 * t)
			table.insert(dr, P[i][2] + (P[i + 1][2] - P[i][2]) * e)
			table.insert(dz, P[i][3])
		end
	end
	local acc, nextS = 0, 0
	local dlug = { 0 }
	for i = 2, #dense do
		acc += (dense[i] - dense[i - 1]).Magnitude
		dlug[i] = acc
	end
	local j = 1
	while nextS < acc do
		while dlug[j + 1] < nextS do j += 1 end
		local t = (nextS - dlug[j]) / (dlug[j + 1] - dlug[j])
		table.insert(pos, dense[j]:Lerp(dense[j + 1], t))
		table.insert(rad, dr[j] + (dr[j + 1] - dr[j]) * t)
		table.insert(zon, dz[j])
		nextS += KROK
	end
	for name, idx in marks do D.Znacznik[name] = dlug[idx] end
end
D.DLUGOSC = (#pos - 1) * KROK

function D.Pozycja(s)
	local f = math.clamp(s / KROK, 0, #pos - 1.001)
	local i = math.floor(f)
	return pos[i + 1]:Lerp(pos[i + 2], f - i)
end

function D.Promien(s)
	local f = math.clamp(s / KROK, 0, #pos - 1.001)
	local i = math.floor(f)
	return rad[i + 1] + (rad[i + 2] - rad[i + 1]) * (f - i)
end

function D.Strefa(s)
	return zon[math.clamp(math.floor(s / KROK) + 1, 1, #zon)]
end

-- Rama w punkcie s: LookVector = pod prad, UpVector = gora
function D.Rama(s)
	local a, b = D.Pozycja(s - 1.5), D.Pozycja(s + 1.5)
	local p = D.Pozycja(s)
	return CFrame.lookAt(p, p + (b - a))
end

-- Najblizszy punkt trasy. podpowiedz = poprzednie s (szybsze szukanie)
function D.Najblizszy(p, podpowiedz)
	local lo, hi, krok = 1, #pos, 3
	if podpowiedz then
		local c = math.floor(podpowiedz / KROK) + 1
		lo, hi, krok = math.max(1, c - 25), math.min(#pos, c + 25), 1
	end
	local best, bi = math.huge, lo
	for i = lo, hi, krok do
		local d = (pos[i] - p).Magnitude
		if d < best then best, bi = d, i end
	end
	return (bi - 1) * KROK, best
end

-- Skurcz serca 0..1 w chwili t
function D.Puls(t)
	local f = (t % D.BEAT) / D.BEAT
	return f < 0.4 and math.sin(math.pi * f / 0.4) or 0
end

-- Zastawki: 2 uderzenia otwarte, 2 zamkniete. Zwraca otwarcie 0..1
D.ZASTAWKI = { D.Znacznik.zastawka1, D.Znacznik.zastawka1 + 45, D.Znacznik.zastawka2 }
function D.Otwarcie(i, t)
	local okres = D.BEAT * 4
	local f = ((t + i * D.BEAT) % okres) / okres
	if f < 0.08 then return f / 0.08 end
	if f < 0.5 then return 1 end
	if f < 0.62 then return 1 - (f - 0.5) / 0.12 end
	return 0
end

-- Zatoka z osoczem
D.OSOCZE_Y = 33.5
D.ZATOKA = { dol = D.Znacznik.zatokaDol, gora = D.Znacznik.zatokaGora }

-- Biala krwinka krazy po tetnicy tam i z powrotem
D.BIALA = { promien = 4.2, dol = D.Znacznik.patrolDol, gora = D.Znacznik.patrolGora, predkosc = 9, obrazenia = 15 }
-- Wszystko, co biale i plynie, broni ciala: dotkniecie zabiera HP
D.OBRAZENIA = { plytka = 5, limfocyt = 10 }
function D.BialaKrwinka(t)
	local b = D.BIALA
	local L = b.gora - b.dol
	local f = (t * b.predkosc / L) % 2
	local s = b.dol + (f < 1 and f or 2 - f) * L
	local r = D.Promien(s)
	local rama = D.Rama(s)
	local bok = math.sin(t * 0.9) * (r - b.promien - 1)
	local y = -math.sqrt(math.max((r - b.promien) ^ 2 - bok ^ 2, 0))
	y = math.max(y, b.promien - 0.3 - 0.74 * r) -- toczy sie po plaskiej podlodze
	return rama * CFrame.new(bok, y, 0), s
end

return D
