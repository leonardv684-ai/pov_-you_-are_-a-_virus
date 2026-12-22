-- ReplicatedStorage.PlucaDane (ModuleScript)
-- Level w plucach "Make them cough": wszystkie liczby i miejsca. Trudnosc i dlugosc zmienia sie tylko tutaj.
-- Miejsca zapisane sa dla pluca 2, pluco 1 to jego lustro (z -> 176 - z).
local Dane = {}

local ZWYKLE = {
	Tytul = "MAKE THEM COUGH", Napis = "Infect every room of this lung",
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
-- zwraca numer pluca i pokoju albo nil
function Dane.gdzie(p)
	if p:Max(MIN) ~= p or p:Min(MAX) ~= p then return nil end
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
Dane.PODMUCHY = { 3, 5, 7 } -- sekundy od poczatku kaszlu
Dane.PODMUCH_TRWA = 0.8
Dane.PODMUCH_SILA = 28 -- zawsze w bok, w strone wyjscia
Dane.WYJSCIE = Vector3.new(-125.5, -189.5, 56)
Dane.WYJSCIE_KIERUNEK = Vector3.new(-0.6, -0.05, -0.8) -- do srodka pokoju
Dane.WYJSCIE_R = 5
Dane.RESET = 20 -- tyle sekund po wyjsciu ostatniego gracza pluco zdrowieje

----------------------------------------------------------------- wiatr w gore: droga powrotna z pluc
-- Gracz staje w smudze wiatru i skacze, a wiatr niesie go po punktach. Pierwszy punkt to srodek smugi.
Dane.WIATR_PREDKOSC = 38
Dane.WIATR_R = 5
local function p(x, y, z) return Vector3.new(x, y, z) end
-- Pod jezykiem wiatr czeka, az jezyk sie podniesie (PlucaSerwer go podnosi), i wylatuje pod jego lukiem na bok.
Dane.POD_JEZYKIEM = p(-130, 10, 90)
Dane.JEZYK_MAKS_CZEKANIE = 6
Dane.PRZENIKA_PONIZEJ = 5 -- nizej, w rurze, gracz w locie przenika sciany; wyzej juz nie
local GARDLO = { Dane.POD_JEZYKIEM, p(-130, 16.5, 90), p(-112, 16.5, 90), p(-112, 16.5, 107) }
Dane.RURY = { -- z holu przez rure do ust
	{ p(-130, -119, 133), p(-130, -115, 126), p(-130, -104.9, 116.8), p(-130, -87.3, 105.7), p(-130, -68.2, 96.1), p(-130, -61, 92.5) },
	{ p(-130, -107, 42), p(-130, -104, 47), p(-130, -94, 56), p(-130, -81.7, 67.5), p(-130, -66.2, 77.6), p(-130, -53, 87) },
}
for _, rura in Dane.RURY do table.move(GARDLO, 1, #GARDLO, #rura + 1, rura) end
-- smugi w kazdym plucu: pokoj, podloga, blona (musi byc otwarta), punkty
Dane.SMUGI = { {}, {} }
for nr, smugi in Dane.SMUGI do
	table.insert(smugi, { pokoj = 1, dol = -141, napis = "WAY OUT\nJump here!", punkty = Dane.RURY[nr] })
	table.insert(smugi, { pokoj = 2, dol = -174, blona = 1, napis = "BACK UP\nJump here!",
		punkty = { Dane.lustro(nr, p(-156.8, -137, 32.6)), Dane.lustro(nr, p(-144, -137, 33)) } })
	table.insert(smugi, { pokoj = 4, dol = -198, blona = 3, napis = "BACK UP\nJump here!",
		punkty = { Dane.lustro(nr, p(-126.8, -169, 12.6)), Dane.lustro(nr, p(-133, -169, 25)) } })
end

----------------------------------------------------------------- przejscie do brzucha (Workspace.Przelyk)
-- Otwiera sie po obu plucach: ostatni kaszel rozrywa sciane do przelyku. Na dole jest zamknieta brama do zoladka.
-- Gdy zoladek powstanie: usunac czesci "brama" i zbudowac go za nimi, w strone +X.
Dane.PRZELYK = 3 -- numer strefy, pluca maja 1 i 2
Dane.PRZELYK_START = p(-117, -243, 88)
Dane.PRZELYK_DOL = p(-51, -316, 86) -- tu wraca, kto zginie w przelyku
Dane.WYRWY = { p(-148.1, -134.5, 119.2), p(-146.7, -134.5, 57.4) } -- dziury w holach, zostaja otwarte
Dane.WYRWA_R = 6.5
function Dane.wPrzelyku(q)
	return q.X > -135 and q.X < -20 and q.Y > -335 and q.Y < -225 and q.Z > 70 and q.Z < 106
end
-- powrot: w gore przelyku, potem gardlem do ust
Dane.PRZELYK_GORA = p(-118, -243, 88)
Dane.GARDLO_DOL = p(-130, -50, 90) -- tu przelyk laczy sie z gardlem
local powrot = { p(-45, -309, 94.5), -- z boku, zeby nie zabieral kazdego, kto zjedzie
	 p(-66, -300, 88), p(-98, -272, 88), Dane.PRZELYK_GORA, Dane.GARDLO_DOL }
table.move(GARDLO, 1, #GARDLO, #powrot + 1, powrot)
Dane.SMUGI[Dane.PRZELYK] = { { pokoj = 1, dol = -320, napis = "WAY OUT\nJump here!", punkty = powrot } }

return Dane
