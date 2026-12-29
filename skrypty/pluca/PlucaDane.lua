-- ReplicatedStorage.PlucaDane (ModuleScript)
-- Level w plucach "Make them cough": wszystkie liczby i miejsca. Trudnosc i dlugosc zmienia sie tylko tutaj.
-- Miejsca zapisane sa dla pluca 2, pluco 1 to jego lustro (z -> 176 - z).
local Dane = {}

local ZWYKLE = {
	Tytul = "MAKE THEM SNEEZE", Napis = "Infect every room of this lung",
	Oddech = 1, -- mnoznik sily oddechu
	FalaPredkosc = 7, FalaObrazenia = 5, WloskiObrazenia = 2,
	MakrofagObrazenia = 8, MakrofagSpacer = 6, MakrofagPogon = 9,
	SkurczObrazenia = 5,
	ObroncyIle = 2, ObroncyHP = 30, ObroncyObrazenia = 3, ObroncyPredkosc = 9,
}
local PALACZ = {
	Tytul = "SMOKER'S LUNG", Napis = "Harder: dark, smoky and full of tar",
	Palacz = true,
	Oddech = 1.15,
	FalaPredkosc = 7.5, FalaObrazenia = 8, WloskiObrazenia = 3,
	MakrofagObrazenia = 12, MakrofagSpacer = 6, MakrofagPogon = 11,
	SkurczObrazenia = 8,
	ObroncyIle = 3, ObroncyHP = 40, ObroncyObrazenia = 4, ObroncyPredkosc = 10,
}
Dane.PLUCA = { ZWYKLE, PALACZ }

----------------------------------------------------------------- zakazanie (glowne pokretlo dlugosci levelu)
-- Ile sekund trzyma sie przycisk przy jednej komorce w pokojach 1-5.
-- Liczba komorek w pokojach 1-4 to liczba modeli w Workspace.Pluca.level, w pokoju 5 to 10 pecherzykow.
-- Komorki z atrybutem Skok wisza wysoko: trzeba podskoczyc i trzymac przycisk w locie.
Dane.ZAKAZANIE = { 1, 1, 1, 1, 1 }
Dane.ZASIEG_KOMORKI = 14
Dane.ZASIEG_PECHERZYKA = 24
Dane.OBRONA = { [3] = true, [7] = true } -- przy tylu pecherzykach wychodza obroncy
Dane.OBRONCA_R = 1.8
Dane.OBRONCA_PRZERWA = 1.6

-- Dobre bakterie z nosa przeszkadzaja w zakazaniu. HP i wyglad: NosWalkaDane.WIRUSY.
Dane.BAKTERIE = {
	Rodzaj = "2",
	Obrazenia = 4, -- slabiej niz w nosie
	Naraz = { 1, 1, 1, 1, 0 }, -- najwyzej tyle naraz w pokojach 1-5 (w 5 sa obroncy), +1 na kazdego nastepnego gracza
	Co = 12, -- co tyle sekund wychodzi nastepna
	Spokoj = 8, -- sekundy spokoju po wejsciu do pokoju
	Od = 12, Do = 32, -- jak daleko od gracza wychodza z podlogi
}

----------------------------------------------------------------- dzwieki (Creator Store)
Dane.MUZYKA = "rbxassetid://113603259167759" -- Sneaky Peek (APM Music)
Dane.MUZYKA_GLOSNOSC = 0.35
Dane.KICHNIECIE = "rbxassetid://112959241882325" -- female_sneeze_1
Dane.ROZWALENIE = "rbxassetid://75221355097604" -- slime splat 2, przy zakazonej komorce

----------------------------------------------------------------- oddech
Dane.OKRES = 8 -- wdech i wydech razem, w sekundach
-- Grawitacja w plucach to 20. Wydech zabiera z niej czesc, ale nigdy calosci,
-- wiec oddech sam nie podniesie gracza z ziemi ani nie wystrzeli go w gore.
Dane.WYDECH = 7
Dane.WDECH = 9
Dane.MAKS_WYDECH = 13
Dane.NA_PECHERZYK = 0.05 -- kazdy zakazony pecherzyk wzmacnia oddech o 5%

-- od -1 (pelny wdech) do 1 (pelny wydech)
function Dane.oddech(czas)
	return math.sin(czas % Dane.OKRES / Dane.OKRES * math.pi * 2)
end
function Dane.silaOddechu(nr, pecherzyki, czas)
	local f = Dane.oddech(czas)
	local moc = Dane.PLUCA[nr].Oddech * (1 + Dane.NA_PECHERZYK * pecherzyki)
	if f > 0 then return math.min(f * Dane.WYDECH * moc, Dane.MAKS_WYDECH) end
	return f * Dane.WDECH * moc
end

----------------------------------------------------------------- pokoje
local MIN, MAX = Vector3.new(-180, -217, -10), Vector3.new(-89, -98, 183)
local SRODEK_Z = 88
Dane.SCIANA = Vector3.new(-137.2, 0, 28.8) -- srodkowa sciana, dzieli pokoje 2|3 i 5|4
Dane.PODLOGA_GORA = -142.5
Dane.PODLOGA_SRODEK = -175.5
Dane.CHODZENIE = -174 -- wierzch podlogi pokoi 2 i 3

function Dane.lustro(nr, p)
	return if nr == 1 then Vector3.new(p.X, p.Y, 176 - p.Z) else p
end
-- prostopadle do sciany, w strone pokoi 3 i 4
function Dane.os(nr)
	return if nr == 1 then Vector3.new(0.8, 0, 0.6) else Vector3.new(0.8, 0, -0.6)
end
function Dane.wzdluz(nr)
	return if nr == 1 then Vector3.new(-0.6, 0, 0.8) else Vector3.new(-0.6, 0, -0.8)
end
-- odleglosc od srodkowej sciany: ujemna w pokojach 2 i 5, dodatnia w 3 i 4
function Dane.odSciany(nr, p)
	return (p - Dane.lustro(nr, Dane.SCIANA)):Dot(Dane.os(nr))
end
-- zwraca numer pluca i pokoju albo nil (takze w szybie miedzy plucami)
function Dane.gdzie(p)
	if p:Max(MIN) ~= p or p:Min(MAX) ~= p or Dane.wSzybie(p) then return nil end
	local nr = if p.Z > SRODEK_Z then 1 else 2
	if p.Y > Dane.PODLOGA_GORA then return nr, 1 end
	local u = Dane.odSciany(nr, p)
	if p.Y > Dane.PODLOGA_SRODEK then return nr, if u < 0 then 2 else 3 end
	return nr, if u < 0 then 5 else 4
end

-- kto zginie, wraca do pokoju, w ktorym zginal
Dane.ODRODZENIA = {
	Vector3.new(-134, -137, 34),
	Vector3.new(-157, -169, 32),
	Vector3.new(-133, -169, 25),
	Vector3.new(-125, -192, 12),
	Vector3.new(-145, -199, 36),
}

----------------------------------------------------------------- pokoj 2: sluz
Dane.FALA_OD, Dane.FALA_DO = -3, -31 -- droga fali, liczona od sciany
Dane.FALA_WYSOKOSC = 3
Dane.FALA_PCHA = 30
Dane.SLUZ_SKOK = 16 -- najwieksza predkosc skoku w sluzie (ok. 6 studow wysokosci)
Dane.WLOSKI_R = 2.4 -- tak blisko srodka kepki wloski kluja
Dane.WLOSKI_WYSOKOSC = 2.6 -- wyzej mozna je przeskoczyc
Dane.WLOSKI_PRZERWA = 1
function Dane.fala(nr, czas)
	local droga = Dane.FALA_OD - Dane.FALA_DO
	return Dane.FALA_OD - (czas * Dane.PLUCA[nr].FalaPredkosc) % droga
end

----------------------------------------------------------------- pokoj 3: makrofag
Dane.MAKROFAG = {
	R = 4.2,
	Slyszy = 30, -- slyszy ruch z tej odleglosci
	Czuje = 7.5, -- z tak bliska znajdzie tez stojacego gracza
	Halas = 3, -- predkosc gracza, od ktorej go slychac
	Przerwa = 4, -- odpoczynek po trafieniu
	Trasa = { -- krazy przy otworze do pokoju 4
		Vector3.new(-134, -169.3, 12), Vector3.new(-128, -169.3, 20), Vector3.new(-118, -169.3, 20),
		Vector3.new(-114, -169.3, 30), Vector3.new(-126, -169.3, 28),
	},
}

----------------------------------------------------------------- pokoj 4: skurcz
Dane.TUNEL = Vector3.new(-136.4, -198.5, 29.8) -- srodek okraglych drzwi do pokoju 5
Dane.TUNEL_R = 8.2
Dane.PIERSCIENIE = { 3.5, 8.5, 13.5 } -- odleglosci zwieraczy od sciany
Dane.PIERSCIEN_OPOZNIENIE = 0.35
-- 0 = otwarty, 1 = zamkniety. Otwarty na wydechu, zamkniety na wdechu.
function Dane.scisk(i, czas)
	return math.clamp(0.5 - Dane.oddech(czas - (i - 1) * Dane.PIERSCIEN_OPOZNIENIE) * 1.6, 0, 1)
end

----------------------------------------------------------------- pokoj 5: kaszel
Dane.PODMUCHY = { 3, 5, 7 } -- sekundy od poczatku, przy kazdym slychac kichniecie
Dane.PODMUCH_TRWA = 0.8
Dane.PODMUCH_SILA = 28 -- zawsze w bok, w strone wyjscia
Dane.WYJSCIE = Vector3.new(-125.5, -189.5, 56)
Dane.WYJSCIE_KIERUNEK = Vector3.new(-0.6, -0.05, -0.8) -- do srodka pokoju
Dane.RESET = 20 -- tyle sekund po wyjsciu ostatniego gracza pluco zdrowieje

----------------------------------------------------------------- wiatr w gore: droga powrotna z pluc
-- Gracz staje w smudze wiatru i przytrzymuje przycisk, a wiatr niesie go po punktach. Sam skok nic nie robi. Pierwszy punkt to srodek smugi.
Dane.WIATR_PREDKOSC = 38
Dane.WIATR_R = 5
local function p(x, y, z) return Vector3.new(x, y, z) end
-- Pod jezykiem wiatr czeka, az jezyk sie podniesie (PlucaSerwer go podnosi), i wylatuje pod jego lukiem na bok.
Dane.POD_JEZYKIEM = p(-130, 10, 90)
Dane.JEZYK_MAKS_CZEKANIE = 6
Dane.PRZENIKA_PONIZEJ = 5 -- nizej, w rurze, gracz w locie nie zaczepia o sciany; trasa i tak idzie srodkiem
Dane.WIATR_KAMERA = 7 -- w locie kamera leci tyle studow za graczem, po jego sladzie
local GARDLO = { Dane.POD_JEZYKIEM, p(-130, 16.5, 90), p(-112, 16.5, 90), p(-112, 16.5, 107) }
-- Punkty leza na srodku rur (srodek jest przy x = -128), wszedzie co najmniej 4 study od scian.
Dane.RURY = { -- z holu przez rure do ust
	{ p(-130, -126, 133), p(-128, -119.9, 127.8), p(-127.9, -112.4, 122.1), p(-127.8, -104.9, 116.8), p(-127.9, -87.3, 105.6),
		p(-127.9, -68.1, 96.3), p(-128.5, -61.1, 92), p(-127.9, -55.6, 90.6), p(-127.6, -50, 89), p(-128.5, -44, 88.9), p(-128.5, 3, 88.9) },
	{ p(-130, -117, 41), p(-128.5, -109.9, 43.8), p(-128.1, -104.7, 47.8), p(-128.5, -93.8, 55.7), p(-128.2, -81.5, 67.2),
		p(-127.6, -78.2, 70.7), p(-127.8, -70.6, 75.9), p(-127.9, -61.4, 80.2), p(-127.8, -57.2, 83.6), p(-127.6, -53.1, 87.5),
		p(-128.4, -44, 88.9), p(-128.5, 3, 88.9) },
}
for _, rura in Dane.RURY do table.move(GARDLO, 1, #GARDLO, #rura + 1, rura) end
-- smugi w kazdym plucu: pokoj, podloga, blona (musi byc otwarta), punkty
Dane.SMUGI = { {}, {} }
for nr, smugi in Dane.SMUGI do
	table.insert(smugi, { pokoj = 1, dol = -141, napis = "WAY OUT", akcja = "Fly out", punkty = Dane.RURY[nr] })
	table.insert(smugi, { pokoj = 2, dol = -174, blona = 1, napis = "BACK UP", akcja = "Fly up",
		punkty = { Dane.lustro(nr, p(-156.8, -137, 32.6)), Dane.lustro(nr, p(-144, -137, 33)) } })
	table.insert(smugi, { pokoj = 4, dol = -198, blona = 3, napis = "BACK UP", akcja = "Fly up",
		punkty = { Dane.lustro(nr, p(-126.8, -169, 12.6)), Dane.lustro(nr, p(-133, -169, 25)) } })
end

----------------------------------------------------------------- przejscie do brzucha (Workspace.Przelyk)
-- Przelyk biegnie miedzy plucami jako pionowy szyb. Wszystko jest prawdziwym przejsciem, bez teleportow:
-- pluco 1 (pokoj 5) -> dziura po kaszlu -> szyb -> wiatr w gore -> hol pluca 2,
-- pluco 2 (pokoj 5) -> dziura po kaszlu -> szyb -> dno peka -> zejscie na dol -> otwarte wejscie do zoladka.
-- Zoladek: Workspace.Brzuch, pokoje w Dane.BRZUCH nizej.
Dane.PRZELYK = 3 -- numer strefy, pluca maja 1 i 2
Dane.PRZELYK_START = p(-117, -243, 88)
Dane.PRZELYK_DOL = p(-51, -316, 86) -- tu wraca, kto zginie w przelyku
Dane.SZYB_DOL = p(-132, -199, 88) -- dno szybu, dopoki jest zamkniete
Dane.WYRWY = { p(-148.1, -134.5, 119.2), p(-146.7, -134.5, 57.4) } -- otwory w holach
local WYRWY_BOK = { p(-0.4327, 0, -0.9015), p(-0.4327, 0, 0.9015) } -- w strone szybu
-- odcinki szybu i tuneli: od, do, promien
local ODCINKI = {
	{ p(-120, -240, 88), p(-132, -204, 88), 8.2 },
	{ p(-132, -204, 88), p(-132, -130, 88), 8.2 },
	{ p(-132, -130, 88), p(-130.6, -100, 69.1), 6.5 }, -- wyzej laczy sie z rura pluca 2 (level.zejscie)
}
for nr = 1, 2 do
	local wyjscie, bok = Dane.lustro(nr, Dane.WYJSCIE), p(0.6, 0, if nr == 1 then -0.8 else 0.8)
	table.insert(ODCINKI, { wyjscie + bok * 6, wyjscie + bok * 9, 5.8 })
	table.insert(ODCINKI, { wyjscie + bok * 9, p(-132, -190.5, 88), 5.8 })
	local hol = Dane.WYRWY[nr]
	table.insert(ODCINKI, { hol + WYRWY_BOK[nr] * 6, hol + WYRWY_BOK[nr] * 9, 5.8 })
	table.insert(ODCINKI, { hol + WYRWY_BOK[nr] * 9, p(-132, -135.5, 88), 5.8 })
end
function Dane.wSzybie(q)
	if math.abs(q.Z - SRODEK_Z) > 32 then return false end
	for _, o in ODCINKI do
		local d = o[2] - o[1]
		local t = math.clamp((q - o[1]):Dot(d) / d:Dot(d), 0, 1)
		if (q - o[1] - d * t).Magnitude < o[3] then return true end
	end
	return false
end
-- Pokoje zoladka: nazwa na ekranie, zakres x i z, miejsce odrodzenia. Te same zakresy ma skrypty/brzuch/BudowaBrzucha.lua.
-- Sale 5 i 6 sa dluzsze niz ich sciany (z 238 i -62), bo nalezy do nich tez tunel do reki.
Dane.BRZUCH = {
	{ nazwa = "Stomach entrance", x0 = -30, x1 = 50, z0 = 58, z1 = 118, odrodzenie = p(-8, -316, 88) },
	{ nazwa = "The gas dome", x0 = -50, x1 = 50, z0 = 118, z1 = 218, odrodzenie = p(10, -329, 156) },
	{ nazwa = "The gland cave", x0 = -50, x1 = 50, z0 = -42, z1 = 58, odrodzenie = p(10, -329, 20) },
	{ nazwa = "The great hall", x0 = 50, x1 = 190, z0 = 28, z1 = 148, odrodzenie = p(120, -342, 98) },
	{ nazwa = "The acid lake", x0 = 50, x1 = 190, z0 = 148, z1 = 288, odrodzenie = p(88, -342, 190) },
	{ nazwa = "The fold maze", x0 = 50, x1 = 190, z0 = -112, z1 = 28, odrodzenie = p(120, -342, 8) },
	{ nazwa = "The lower hall", x0 = 190, x1 = 280, z0 = 38, z1 = 138, odrodzenie = p(228, -354, 88) },
	{ nazwa = "The pits", x0 = 190, x1 = 280, z0 = 138, z1 = 228, odrodzenie = p(235, -354, 180) },
	{ nazwa = "The ulcer", x0 = 190, x1 = 280, z0 = -52, z1 = 38, odrodzenie = p(240, -354, 18) },
	{ nazwa = "The locked exit", x0 = 280, x1 = 392, z0 = 58, z1 = 118, odrodzenie = p(304, -354, 88) },
}
-- numer pokoju w zoladku albo nil
function Dane.brzuch(q)
	if q.Y > -250 or q.Y < -375 then return nil end
	for i, b in Dane.BRZUCH do
		if q.X >= b.x0 and q.X < b.x1 and q.Z >= b.z0 and q.Z < b.z1 then return i end
	end
	return nil
end
-- pokoje jelit, za brzuchem
Dane.JELITA = require(game:GetService("ReplicatedStorage"):WaitForChild("JelitaDane"))
-- 1 = zejscie i komora na dole, 2 = szyb miedzy plucami, 11-20 = pokoj zoladka + 10, 101-123 = pokoj jelit + 100,
-- nil = nie w przelyku
function Dane.przelyk(q)
	local pokoj = Dane.brzuch(q)
	if pokoj then return pokoj + 10 end
	pokoj = Dane.JELITA.pokoj(q)
	if pokoj then return pokoj + 100 end
	if q.X > -135 and q.X < -30 and q.Y > -335 and q.Y < -225 and q.Z > 66 and q.Z < 110 then return 1 end
	return if Dane.wSzybie(q) then 2 else nil
end
function Dane.wPrzelyku(q)
	return Dane.przelyk(q) ~= nil
end
-- powrot: w gore przelyku i szybu, potem gardlem do ust
local powrot = { p(-45, -309, 94.5), -- z boku, zeby nie zabieral kazdego, kto zjedzie
	p(-46, -310, 88), p(-56.3, -305.5, 87.8), p(-66, -300, 88), p(-98, -272, 88), p(-120, -240, 88), p(-132, -204, 88),
	p(-132, -130, 88), p(-130.2, -92.7, 64.5), p(-128.8, -84.4, 65) }
table.move(Dane.RURY[2], 5, #Dane.RURY[2], #powrot + 1, powrot) -- dalej rura pluca 2, od miejsca, gdzie laczy sie z szybem
Dane.SMUGI[Dane.PRZELYK] = {
	{ pokoj = 1, dol = -320, napis = "WAY OUT", akcja = "Fly out", punkty = powrot },
	-- w szybie: z pluca 1 do pluca 2. Znika, gdy otworzy sie droga do brzucha. Dziala na calym dnie.
	{ pokoj = 2, dol = -203, r = 8, doDrogi = true, napis = "UP TO LUNG 2", akcja = "Fly to lung 2", punkty = {
		p(-132, -188, 88), p(-132, -135.5, 88), Dane.WYRWY[2] + WYRWY_BOK[2] * 9, Dane.WYRWY[2] - WYRWY_BOK[2] * 5,
	} },
}

return Dane
