-- ReplicatedStorage.ReceDane (ModuleScript)
-- Ksztalt obu rak (Workspace.Rece): bark, ramie, lokiec, przedramie, nadgarstek, dlon i 5 palcow. Uklad kosci wedlug zdjecia zespolu.
-- Uklad: u = droga od brzucha do palcow, w = w bok (kciuk jest po stronie minus). Podloga wszedzie rowna.
-- Lewa reka to lustro prawej. Tych samych danych uzywaja BudowaRak, WygladRak, ReceSerwer i ReceKlient.
local Dane = {}
local rgb = Color3.fromRGB

Dane.PODLOGA = -346
Dane.LEWA, Dane.PRAWA = 1, 2
Dane.RECE = {
	{ id = "lewa reka", nazwa = "LEFT", start = Vector3.new(120, Dane.PODLOGA, -112), os = Vector3.new(0, 0, -1) },
	{ id = "prawa reka", nazwa = "RIGHT", start = Vector3.new(135, Dane.PODLOGA, 288), os = Vector3.new(0, 0, 1) },
}
local BOK = Vector3.xAxis

function Dane.punkt(nr, u, w, y)
	local R = Dane.RECE[nr]
	return R.start + R.os * u + BOK * w + Vector3.new(0, y or 0, 0)
end
function Dane.uklad(nr, q) -- odwrotnie: u, w, wysokosc nad podloga
	local d = q - Dane.RECE[nr].start
	return d:Dot(Dane.RECE[nr].os), d.X, d.Y
end

-- Pokoje to kapsuly: od (u1, w1) do (u2, w2), promien r, os h nad podloga.
local P = {}
local function pokoj(id, nazwa, u1, w1, u2, w2, r, h, sc, po)
	table.insert(P, { id = id, nazwa = nazwa, a = Vector2.new(u1, w1), b = Vector2.new(u2, w2), r = r, h = h, sc = sc, po = po })
end
pokoj("01 bark", "The shoulder", 52, 0, 52, 0, 44, 14, rgb(226, 132, 116), rgb(224, 150, 130))
pokoj("02 biceps", "The biceps", 125, -52, 175, -52, 34, 12, rgb(206, 70, 66), rgb(190, 84, 76))
pokoj("03 triceps", "The triceps", 125, 52, 175, 52, 34, 12, rgb(180, 58, 78), rgb(168, 72, 86))
pokoj("04 lokiec", "The elbow", 246, 0, 246, 0, 42, 14, rgb(238, 206, 160), rgb(226, 190, 146))
pokoj("05 promieniowa 1", "The radius hall", 318, -54, 358, -54, 36, 12, rgb(222, 108, 92), rgb(208, 120, 102))
pokoj("06 promieniowa 2", "The tendon hall", 438, -54, 478, -54, 36, 12, rgb(232, 160, 120), rgb(216, 158, 124))
pokoj("07 lokciowa 1", "The ulna hall", 318, 54, 358, 54, 36, 12, rgb(196, 88, 110), rgb(184, 100, 118))
pokoj("08 lokciowa 2", "The nerve hall", 438, 54, 478, 54, 36, 12, rgb(196, 146, 176), rgb(182, 142, 168))
pokoj("09 nadgarstek", "The wrist", 560, -22, 560, 22, 44, 14, rgb(240, 200, 170), rgb(230, 188, 158))
pokoj("10 dlon", "The palm", 668, -26, 668, 30, 50, 15, rgb(238, 146, 130), rgb(234, 164, 146))
-- palce: paliczek blizszy, srodkowy, dalszy. Kciuk: kosc srodrecza, blizszy, dalszy.
local PALCE = {
	{ "kciuk", "thumb", nil, rgb(236, 140, 112), { "base", "middle", "tip" } },
	{ "wskazujacy", "index finger", { -22, 172 }, rgb(232, 122, 128) },
	{ "srodkowy", "middle finger", { -1, 176 }, rgb(226, 112, 104) },
	{ "serdeczny", "ring finger", { 20, 173 }, rgb(214, 120, 150) },
	{ "maly", "pinky", { 41, 172 }, rgb(240, 156, 142) },
}
local CZESCI = { "base", "middle", "tip" }
Dane.PALCE = {} -- [1-5] = { nazwa, pokoje = { 3 numery }, kier = Vector2 }
local SRODEK = Vector2.new(590, 0) -- palce rozchodza sie z tego punktu
for i, p in PALCE do
	local kat, od, skad
	if p[3] then
		kat, od, skad = math.rad(p[3][1]), p[3][2], SRODEK
	else
		kat, od, skad = math.rad(-58), 0, Vector2.new(620, -100)
	end
	local kier = Vector2.new(math.cos(kat), math.sin(kat))
	local F = { nazwa = p[2], pokoje = {}, kier = kier }
	for k = 1, 3 do
		local c = skad + kier * (od + (k - 1) * 74)
		local r = 25 - k * 0.8
		local jasny = p[4]:Lerp(rgb(255, 214, 196), (k - 1) * 0.22)
		pokoj(("%d %s %d"):format(10 + (i - 1) * 3 + k, p[1], k), ("The %s: %s"):format(p[2], CZESCI[k]), c.X - kier.X * 10, c.Y - kier.Y * 10, c.X + kier.X * 10, c.Y + kier.Y * 10, r, 9, jasny, jasny:Lerp(rgb(255, 230, 214), 0.25))
		F.pokoje[k] = #P
	end
	Dane.PALCE[i] = F
end
Dane.POKOJE = P
function Dane.srodek(nr, i, y) -- srodek pokoju na podlodze
	local c = (P[i].a + P[i].b) / 2
	return Dane.punkt(nr, c.X, c.Y, y)
end

-- przejscia: od, do, promien. Os jest OS_TUNELU nad podloga.
Dane.OS_TUNELU = 6.5
local T = {}
local function tunel(u1, w1, u2, w2, r, szpik) table.insert(T, { a = Vector2.new(u1, w1), b = Vector2.new(u2, w2), r = r or 10, szpik = szpik }) end
tunel(-13, 0, 30, 0)
tunel(52, 0, 125, -52)
tunel(52, 0, 125, 52)
tunel(60, 0, 246, 0, 12, true) -- srodek kosci ramiennej: szpik, najkrotsza droga do lokcia
tunel(150, -52, 150, 52, 9)
tunel(175, -52, 246, 0)
tunel(175, 52, 246, 0)
tunel(246, 0, 318, -54)
tunel(246, 0, 318, 54)
tunel(358, -54, 438, -54)
tunel(358, 54, 438, 54)
tunel(338, -54, 338, 54, 9)
tunel(458, -54, 458, 54, 9)
tunel(478, -54, 560, -22)
tunel(478, 54, 560, 22)
tunel(560, 0, 668, 0, 14)
tunel(668, -26, 620, -100)
for i, F in Dane.PALCE do
	if i > 1 then
		local a, b = SRODEK + F.kier * 100, P[F.pokoje[1]].a
		tunel(a.X, a.Y, b.X, b.Y)
	end
	for k = 1, 2 do
		local a, b = P[F.pokoje[k]].b, P[F.pokoje[k + 1]].a
		tunel(a.X, a.Y, b.X, b.Y)
	end
end
-- krwiobiegi po bokach: tetnica (strona kciuka) niesie do dloni, zyla z powrotem do barku. Punkty w kolejnosci plyniecia krwi.
Dane.NACZYNIA = {
	{ nazwa = "The artery", kolor = rgb(214, 40, 44), krew = rgb(214, 34, 30), r = 12, punkty = { Vector2.new(60, -30), Vector2.new(100, -112), Vector2.new(500, -112), Vector2.new(560, -50) } },
	{ nazwa = "The vein", kolor = rgb(112, 60, 128), krew = rgb(128, 18, 40), r = 12, punkty = { Vector2.new(560, 50), Vector2.new(500, 112), Vector2.new(100, 112), Vector2.new(60, 30) } },
}
Dane.PRAD = 24 -- predkosc krwi, gracz biega 16
tunel(246, -34, 246, -108, 9) -- lokiec: wejscia do obu naczyn
tunel(246, 34, 246, 108, 9)
Dane.TUNELE = T

local function odOdcinka(q, a, b)
	local d = b - a
	local t = if d.Magnitude < 0.01 then 0 else math.clamp((q - a):Dot(d) / d:Dot(d), 0, 1)
	return (q - a - d * t).Magnitude
end
Dane.odOdcinka = odOdcinka

-- numer reki (1 lewa, 2 prawa) albo nil
function Dane.gdzie(q)
	if q.Y < Dane.PODLOGA - 12 or q.Y > Dane.PODLOGA + 75 then return nil end
	for nr = 1, 2 do
		local u, w = Dane.uklad(nr, q)
		if u > 0 and u < 965 and w > -262 and w < 262 then return nr end
	end
	return nil
end
-- numer pokoju, nazwa na ekranie, numer naczynia
function Dane.pokoj(nr, q)
	local u, w = Dane.uklad(nr, q)
	local p2 = Vector2.new(u, w)
	for i, p in P do
		if odOdcinka(p2, p.a, p.b) < p.r then return i, p.nazwa end
	end
	for i, n in Dane.NACZYNIA do
		for k = 1, #n.punkty - 1 do
			if odOdcinka(p2, n.punkty[k], n.punkty[k + 1]) < n.r then return nil, n.nazwa, i end
		end
	end
	return nil, "a passage"
end
-- w dloni (tam sa ostatnie zadania). zapas: o tyle dalej od sciany
function Dane.wDloni(nr, q, zapas)
	local u, w = Dane.uklad(nr, q)
	return odOdcinka(Vector2.new(u, w), P[10].a, P[10].b) < P[10].r - 2 - (zapas or 0)
end

-- odrodzenia: bark, lokiec, nadgarstek (u, w)
Dane.ODRODZENIA = { Vector2.new(24, 0), Vector2.new(246, 26), Vector2.new(526, 0) }
function Dane.odrodzenie(nr, q)
	local u = if q then Dane.uklad(nr, q) else 0
	local c = Dane.ODRODZENIA[if u < 215 then 1 elseif u < 520 then 2 else 3]
	return Dane.punkt(nr, c.X, c.Y, 4)
end

return Dane
