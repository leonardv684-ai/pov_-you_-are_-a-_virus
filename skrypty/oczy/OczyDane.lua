-- ReplicatedStorage.OczyDane (ModuleScript)
-- Pokoje oczu (Workspace.Oczy): nazwa, srodek podlogi, promien. Podloga wszedzie na tej samej wysokosci.
-- Tych samych danych uzywaja skrypty/oczy/BudowaOczu.lua i WygladOczu.lua.
-- Uklad: u rosnie na zachod od sali, w to odleglosc w bok (+ prawe oko, - lewe).
local Dane = {}

Dane.PODLOGA = 112.04
Dane.SALA = Vector3.new(-450, Dane.PODLOGA, 303)
Dane.BOK = 150 -- tyle w bok od sali jest os kazdego oka
Dane.SKALA = 2 -- galka: promien wnetrza 36 x 2

function Dane.punkt(u, w, y)
	return Dane.SALA + Vector3.new(-u, y or 0, w)
end

-- os oka: x do przodu (do zrenicy), y w gore, z na skron
function Dane.rama(s)
	return Dane.punkt(0, s * Dane.BOK), Vector3.new(-1, 0, 0), Vector3.new(0, 0, s)
end

-- male pokoje: kopuly z plaska podloga. sc: sciana, po: podloga, styl: ozdoby
local rgb = Color3.fromRGB
Dane.POKOJE = {
	{ id = "00 kanal lzowy", nazwa = "The tear duct", u = -115, w = 0, r = 28, sc = rgb(150, 190, 226), po = rgb(170, 200, 226), styl = "krople" },
	{ id = "01 sala nerwow", nazwa = "The nerve crossing", u = 0, w = 0, r = 40, sc = rgb(226, 150, 130), po = rgb(236, 180, 150), styl = "sala" },
	{ id = "02 sala lez", nazwa = "The tear gland", u = 74, w = 0, r = 28, sc = rgb(96, 170, 220), po = rgb(130, 184, 214), styl = "krople" },
	{ id = "03 sala naczyn", nazwa = "The blood vessel room", u = 134, w = 0, r = 28, sc = rgb(240, 120, 104), po = rgb(214, 110, 98), styl = "naczynia" },
	{ id = "04 zatoka", nazwa = "The bone cave", u = 194, w = 0, r = 28, sc = rgb(250, 232, 196), po = rgb(236, 214, 176), styl = "kulki" },
	{ id = "05 ciemnia", nazwa = "The dark room", u = 256, w = 0, r = 28, sc = rgb(112, 74, 130), po = rgb(104, 78, 124), styl = "kulki" },
	{ id = "06 miesnie", nazwa = "The muscle room", u = 64, w = 294, r = 31, sc = rgb(226, 96, 84), po = rgb(206, 104, 92), styl = "wlokna" },
	{ id = "07 tluszcz", nazwa = "The fat room", u = 130, w = 294, r = 31, sc = rgb(255, 220, 130), po = rgb(240, 200, 126), styl = "kulki" },
	{ id = "08 kolory", nazwa = "The color room", u = 196, w = 294, r = 31, sc = rgb(250, 170, 110), po = rgb(236, 156, 106), styl = "czopki" },
	{ id = "09 nerwy", nazwa = "The nerve room", u = 64, w = -294, r = 31, sc = rgb(170, 140, 206), po = rgb(160, 136, 190), styl = "nerwy" },
	{ id = "10 barwnik", nazwa = "The brown room", u = 130, w = -294, r = 31, sc = rgb(176, 116, 76), po = rgb(160, 112, 80), styl = "kulki" },
	{ id = "11 noc", nazwa = "The night room", u = 196, w = -294, r = 31, sc = rgb(92, 108, 170), po = rgb(92, 106, 156), styl = "preciki" },
	{ id = "12 miod", nazwa = "The honey room", u = 262, w = 294, r = 31, sc = rgb(244, 176, 60), po = rgb(236, 170, 76), styl = "krople" },
	{ id = "13 galazki", nazwa = "The branch room", u = 64, w = 362, r = 31, sc = rgb(250, 150, 176), po = rgb(236, 150, 170), styl = "naczynia" },
	{ id = "14 wezly", nazwa = "The knot room", u = 130, w = 362, r = 31, sc = rgb(90, 180, 170), po = rgb(100, 170, 160), styl = "nerwy" },
	{ id = "15 zielen", nazwa = "The green room", u = 196, w = 362, r = 31, sc = rgb(120, 186, 96), po = rgb(120, 170, 100), styl = "preciki" },
	{ id = "16 perly", nazwa = "The pearl room", u = 262, w = 362, r = 31, sc = rgb(226, 222, 240), po = rgb(214, 208, 228), styl = "kulki" },
	{ id = "17 sol", nazwa = "The salt room", u = 262, w = -294, r = 31, sc = rgb(160, 222, 214), po = rgb(160, 208, 202), styl = "krople" },
	{ id = "18 fiolet", nazwa = "The violet room", u = 64, w = -362, r = 31, sc = rgb(190, 96, 200), po = rgb(170, 96, 180), styl = "naczynia" },
	{ id = "19 rdza", nazwa = "The rust room", u = 130, w = -362, r = 31, sc = rgb(200, 100, 60), po = rgb(184, 100, 66), styl = "wlokna" },
	{ id = "20 teczowka", nazwa = "The iris room", u = 196, w = -362, r = 31, sc = rgb(70, 140, 210), po = rgb(84, 140, 196), styl = "czopki" },
	{ id = "21 cisza", nazwa = "The quiet room", u = 262, w = -362, r = 31, sc = rgb(150, 160, 176), po = rgb(146, 154, 168), styl = "kulki" },
}
for _, p in Dane.POKOJE do p.srodek = Dane.punkt(p.u, p.w) end

Dane.ODRODZENIE = Dane.SALA + Vector3.new(24, 4, 0)

-- czy punkt jest w oczach (razem z tunelem za kamieniem, od x = -300)
function Dane.wOczach(q)
	if q.X < -790 and q.X > -840 and math.abs(q.Z - 303) < 18 then return q.Y > 110 and q.Y < 172 end -- tunel w gore do uszu
	if q.X > -300 or q.X < -790 or q.Y < 95 or q.Y > 262 then return false end
	if q.X > -405 then return math.abs(q.Z - 303) < 32 end
	return math.abs(q.Z - 303) < 400
end

-- nazwa miejsca: maly pokoj, wnetrze galki, przednia komora albo oczodol. nil = przejscie miedzy pokojami
function Dane.gdzie(q)
	if not Dane.wOczach(q) then return nil end
	local plasko = Vector3.new(1, 0, 1)
	for _, p in Dane.POKOJE do
		if ((q - p.srodek) * plasko).Magnitude < p.r then return p.nazwa, p.id end
	end
	local u, w = Dane.SALA.X - q.X, q.Z - Dane.SALA.Z
	if math.abs(math.abs(w) - Dane.BOK) > 104 then return nil end
	local oko = if w > 0 then "right" else "left"
	if (q - Dane.punkt(190, math.sign(w) * Dane.BOK, 40)).Magnitude < 74 or u > 226 then
		return if u > 226 then `The front of the {oko} eye` else `Inside the {oko} eye`
	end
	return `Behind the {oko} eye`
end

return Dane
