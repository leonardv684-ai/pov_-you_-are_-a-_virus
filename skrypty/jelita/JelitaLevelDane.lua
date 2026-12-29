-- ReplicatedStorage.JelitaLevelDane (ModuleScript)
-- Level w jelitach "Poop Ride": trasa, przystanki, zadania, wrogowie i teksty. Trudnosc i czas zmienia sie tylko tutaj.
-- Gracze jada razem na smiesznej kupie. Na kazdym przystanku droge blokuje zator: trzeba zsiasc, zrobic zadanie i go rozbic.
-- Kupa ma byc jak z kreskowki, nigdy realistyczna (gra jest dla dzieci).
local Dane = {}
local function p(x, y, z) return Vector3.new(x, y, z) end

----------------------------------------------------------------- trasa: punkty na podlodze, zakrety sa zaokraglane

local PUNKTY = {
	p(402, -358, 88), p(452, -358, 88), p(494, -376, 88), p(532, -376, 88), p(590, -402, 88), p(700, -402, 88),
	p(727, -402, 116), p(727, -402, 153), p(689, -402, 153), p(689, -402, 220), p(722, -402, 220), p(722, -402, 187),
	p(822, -402, 187), p(837, -402, 170), p(837, -402, 22), p(806, -402, 22), p(806, -402, -11), p(872, -402, -11),
	p(872, -402, -42), p(837, -402, -42), p(837, -402, -78), p(850, -402, -100), p(840, -402, -100), p(782, -377, -100),
	p(730, -377, -100), p(672, -352, -100), p(637, -352, -100), p(637, -352, 276), p(672, -352, 276), p(730, -377, 276),
	p(782, -377, 276), p(840, -402, 276), p(932, -402, 276), p(932, -402, 126), p(932, -414, 98), p(932, -414, 78),
	p(984, -414, 78), p(1292, -414, 78),
}
local tor, dlugosci = {}, {}
do
	local function dodaj(q)
		if #tor > 0 then
			local d = (q - tor[#tor]).Magnitude
			if d < 0.05 then return end
			dlugosci[#tor + 1] = dlugosci[#tor] + d
		else
			dlugosci[1] = 0
		end
		table.insert(tor, q)
	end
	dodaj(PUNKTY[1])
	for i = 2, #PUNKTY - 1 do
		local a, b, c = PUNKTY[i - 1], PUNKTY[i], PUNKTY[i + 1]
		local r = math.min(11, (b - a).Magnitude * 0.48, (c - b).Magnitude * 0.48)
		local od, dod = b + (a - b).Unit * r, b + (c - b).Unit * r
		for k = 0, 6 do
			local t = k / 6
			dodaj(od:Lerp(b, t):Lerp(b:Lerp(dod, t), t))
		end
	end
	dodaj(PUNKTY[#PUNKTY])
end
Dane.DLUGOSC = dlugosci[#tor]

function Dane.punkt(s)
	s = math.clamp(s, 0, Dane.DLUGOSC)
	local a, b = 1, #tor
	while b - a > 1 do
		local m = (a + b) // 2
		if dlugosci[m] <= s then a = m else b = m end
	end
	return tor[a]:Lerp(tor[b], (s - dlugosci[a]) / (dlugosci[b] - dlugosci[a]))
end
-- srodek trasy na podlodze, przodem w kierunku jazdy
function Dane.rama(s)
	local d = Dane.punkt(s + 3) - Dane.punkt(s - 3)
	return CFrame.lookAlong(Dane.punkt(s), d)
end
-- najblizsze miejsce na trasie: s i odleglosc
function Dane.najblizej(q)
	local naj, s = math.huge, 0
	for i = 1, #tor - 1 do
		local a, d = tor[i], tor[i + 1] - tor[i]
		local t = math.clamp((q - a):Dot(d) / d:Dot(d), 0, 1)
		local od = (a + d * t - q).Magnitude
		if od < naj then naj, s = od, dlugosci[i] + d.Magnitude * t end
	end
	return s, naj
end

----------------------------------------------------------------- jazda

Dane.JAZDA = {
	Predkosc = 14, NaPunkt = 0.05, NaPunktMaks = 4, -- wieksza kupa jedzie szybciej
	Skret = 13, Obrot = 0.35,
	Zryw = 1.7, ZrywTrwa = 1.5, -- rozped po rozjechaniu i zakazeniu komorki
	Co = 9, Resztek = 0.58, ObokPestki = 0.5, -- co tyle kratek cos lezy na trasie; jaka czesc to samo jedzenie, reszta to pestki (ObokPestki: szansa, ze po drugiej stronie jest jedzenie)
	Resztka = 2, Pestka = -6, Plask = 2, ZasiegResztki = 4.4, -- punkty: jedzenie, pestka, rozjechany wrog
	Wsiadanie = 1.5, PierwszeWsiadanie = 5, PrzedWystrzalem = 3, -- gracz siedzi na kupie od razu, a ona rusza po tylu sekundach
	Wystrzal = 70, -- predkosc w tunelu na koncu
}
-- Kupa rozbita do zera: wszyscy gina i wracaja na poprzedni przystanek z tyloma punktami, z iloma ruszyli.
-- Na koncu musi miec co najmniej Final punktow, inaczej wystrzal ja rozrywa i ostatni przystanek zaczyna sie od nowa.
Dane.KUPA = { Start = 20, Final = 285, Wraca = 4, Resztka = 4, Pominieta = 28 } -- Resztka: tyle daje jedzenie lezace na ostatnim przystanku. Pominieta: tyle dostaje kupa za jazde pominieta w panelu admina
Dane.ROZMIAR = { Od = 0.75, Do = 1.45, Punkty = 285 } -- tyle razy wiekszy czubek kupy
-- co dziwnego robi sie w czasie jazdy w tych pokojach
Dane.POKOJE_JAZDY = {
	[2] = { slisko = true }, [11] = { slisko = true }, [17] = { slisko = true },
	[19] = { kruszy = 1 }, [20] = { kruszy = 1 }, -- tyle punktow co sekunde
}

----------------------------------------------------------------- przystanki

-- stoj: gdzie czeka kupa, zator: srodek zatoru (model o tym samym numerze w Workspace.JelitaLevel.Zatory)
-- typy zadan: zbierz, nerwy, fala, nies, korek, kolonie, babelki, poslaniec, final (JelitaSerwer)
-- Ile: tyle dla jednego gracza, NaGracza: tyle wiecej na kazdego nastepnego
Dane.PRZYSTANKI = {
	{ pokoj = 2, stoj = p(498, -376, 88), zator = p(533, -376, 88), typ = "zbierz", Ile = 26, NaGracza = 9, Naraz = 4, Odstep = 2.5,
		Wzory = { "kukurydza", "groszek", "fasola", "marchew" },
		Napis = { "THE POOP IS TOO SMALL!", "Collect food scraps. A bigger poop can break the plug" }, Zadanie = "Collect food scraps" },
	{ pokoj = 5, stoj = p(700, -402, 88), zator = p(727, -402, 137), typ = "nerwy", Ile = 11, NaGracza = 4, Naraz = 2, Odstep = 4, Trzymaj = 2.5,
		Napis = { "TAKE CONTROL OF THE INTESTINE!", "Infect the yellow nerves, then it will push your poop forward" }, Zadanie = "Infect the yellow nerves" },
	{ pokoj = 8, stoj = p(820, -402, 187), zator = p(837, -402, 138), typ = "fala", Ile = 24, NaGracza = 9,
		Napis = { "THE BODY IS FIGHTING BACK!", "Good bacteria protect this room. Defeat them" }, Zadanie = "Defeat the good bacteria" },
	{ pokoj = 9, stoj = p(837, -402, 88), zator = p(837, -402, 39), typ = "nies", Ile = 13, NaGracza = 5, Naraz = 3, Odstep = 1, Wzory = { "klopsik" },
		Napis = { "THE POOP IS TOO LIGHT!", "Bring it meatballs to make it heavier. You can carry only one" }, Zadanie = "Bring meatballs to the poop" },
	{ pokoj = 11, stoj = p(843, -402, -88), zator = p(782, -377, -100), typ = "korek", Ile = 100, NaGracza = 0, HP = 3600, HPNaGracza = 2600,
		Napis = { "THIS PLUG IS HARD AS ROCK!", "Shoot it until it breaks" }, Zadanie = "Shoot the plug" },
	{ pokoj = 15, stoj = p(637, -352, -8), zator = p(637, -352, 38), typ = "kolonie", Ile = 100, NaGracza = 0, Stoj = 22, -- tyle sekund na jedna kolonie
		Napis = { "GOOD BACTERIA LIVE HERE!", "Stand on their 4 colonies until each one is infected" }, Zadanie = "Stand on the colonies to infect them" },
	{ pokoj = 17, stoj = p(637, -352, 184), zator = p(637, -352, 236), typ = "babelki", Ile = 32, NaGracza = 12, Naraz = 3, Odstep = 1.8, Znika = 9,
		Napis = { "GAS CAN PUSH THE PLUG OUT!", "Pop the green bubbles before they disappear" }, Zadanie = "Pop the gas bubbles" },
	{ pokoj = 20, stoj = p(852, -402, 276), zator = p(892, -402, 276), typ = "nies", Ile = 13, NaGracza = 5, Naraz = 2, Odstep = 1, Wzory = { "kropla" },
		Napis = { "THE POOP DRIED OUT!", "It got stuck. Bring it water drops, one at a time" }, Zadanie = "Bring water to the poop" },
	{ pokoj = 22, stoj = p(932, -402, 166), zator = p(932, -402, 126), typ = "poslaniec", Ile = 8, NaGracza = 3, Predkosc = 13, Ucieka = 20,
		Napis = { "MESSENGER CELLS ARE CALLING FOR HELP!", "Catch the white cells and infect them" }, Zadanie = "Catch the white messenger cells" },
	{ pokoj = 23, stoj = p(940, -414, 78), zator = p(984, -414, 78), typ = "final", Ile = 100, NaGracza = 0, Naraz = 2, Odstep = 3, Znika = 9,
		NaSekunde = 0.45, NaBabelek = 1.5,
		Napis = { "THE LAST DOOR IS CLOSED!", "Survive until there is enough gas to blast it open. Bubbles add gas" }, Zadanie = "Collect gas for the blast" },
}
-- Zakazanie: na kazdym przystanku trzeba tez zakazic komorki jelita (przytrzymac "Infect").
-- Komorka rozjechana kupa w czasie jazdy tez sie zakaza i odejmuje jedna z nastepnego przystanku (najwyzej ZTrasy).
Dane.ZAKAZANIE = { Ile = 7, NaGracza = 2, Trzymaj = 2.5, Zasieg = 10, Naraz = 2, Co = 4, CoTrasy = 45, ZTrasy = 3, Od = 12, Do = 42 }
Dane.BONUS = 0.25 -- najwyzej taka czesc zadania odpada za duza kupe
for _, e in Dane.PRZYSTANKI do
	e.s = Dane.najblizej(e.stoj)
	e.sZator = Dane.najblizej(e.zator)
end

----------------------------------------------------------------- wrogowie: poziom 3, czasem 4, i nowy wirus jelitowy

Dane.WIRUSY = {
	["3"] = { HP = 60, Obrazenia = 8, Predkosc = 14.5, Skok = 25, Srednica = 4.6, Zasieg = 6.2, Przerwa = 1.8 },
	["4"] = { HP = 85, Obrazenia = 10, Predkosc = 14.5, Skok = 25, Srednica = 5.4, Zasieg = 6.6, Przerwa = 2 },
	jelitowy = { HP = 60, Obrazenia = 0, Predkosc = 11, Srednica = 4.8, Zasieg = 24, Przerwa = 3 },
}
-- Atak jelitowego: nadyma sie (Nadyma s, pas na podlodze pokazuje droge) i pedzi prosto na wlasnym gazie.
-- Kogo potraci, temu zabiera Boli i odrzuca go w bok. Za soba zostawia chmury gazu.
Dane.SZARZA = { Nadyma = 1, Predkosc = 42, Dalej = 6, Maks = 28, Boli = 7, Odrzut = 34, Odpoczynek = 1.2,
	CoChmura = 7, R = 2.8, Chmura = 3.5, ChmuraBoli = 1.5 }
Dane.WROGOWIE = {
	Kolejnosc = { "3", "jelitowy", "3", "3", "jelitowy", "3", "3", "4" },
	Naraz = 2, NaGracza = 1, Co = 8, Spokoj = 6, Od = 16, Do = 36, Zgubiony = 80,
	Fala = { Naraz = 4, Co = 2.5 }, -- w kopulach odpornosci
	Final = { Naraz = 3, Co = 6 },
	Jazda = { Naraz = 2, Co = 5, Przed = 60 }, -- staja na trasie, mozna je rozjechac
}
Dane.NIETYKALNY = 1.8

----------------------------------------------------------------- wydarzenia w czasie zadan

Dane.PRZERWA = { 20, 30 }
Dane.WYDARZENIA = {
	gaz = { Trwa = 12, Co = 3.2, Sila = 30, Dmucha = 1.2, Napis = { "GAS IS RUSHING THROUGH!", "It pushes you. Walk against it" } },
	jedzenie = { Trwa = 14, Co = 1.6, Czas = 1.4, Skala = 1.3, R = 4, Boli = 7, Rozrzut = 14, Celnie = 0.3, Napis = { "FOOD IS FALLING FROM THE STOMACH!", "Stay away from the circles on the floor" } },
	wybuchy = { Trwa = 14, Co = 1.9, Czas = 1, R = 4, Boli = 5, Wyrzut = 60, Napis = { "GAS BURSTS FROM THE FLOOR!", "Run out of the circle before it bursts" } },
	alarm = { Trwa = 9, Co = 2.5, Napis = { "THE BODY FOUND YOU!", "More good bacteria are coming" } },
}

----------------------------------------------------------------- potki

-- Na caly level Ile potek, najwyzej jedna nowa na przystanek (ktore przystanki, losuje sie w kazdej grze).
-- Niepodniesiona nie przepada: pojawia sie jeszcze raz na nastepnym przystanku.
Dane.POTKI = {
	Ile = 8, CoOd = 12, CoDo = 35, -- tyle sekund od poczatku przystanku albo od poprzedniej potki
	Poziomy = { { 3, 25 }, { 4, 35 }, { 5, 40 } }, -- { poziom, waga }: im wyzszy poziom, tym wieksza szansa
	Moce = { "Speed", "Jump", "Health" },
	Dluzej = 0.35, -- szansa potki Speed i Jump na wersje z dluzszym czasem
	Czasy = { { 20, 50 }, { 30, 28 }, { 40, 15 }, { 60, 7 } }, -- ktora dluzsza wersja: { sekundy, waga }
}

Dane.TEKST = {
	Start = { "WELCOME TO THE INTESTINES!", "Infect them all! The poop carries your virus", 5 },
	Start2 = { "HOW TO RIDE", "Steer left and right. Hit the pink cells to infect them and the food to grow. Spiky stones break pieces off. No poop left = you die!", 7 },
	Bonk = { "BONK!", "A plug blocks the way" },
	Zakaz = { "NOW INFECT THE PINK CELLS!", "The poop won't leave until this part is infected" },
	Zakazone = { "THIS PART IS INFECTED!", "Now finish the task" },
	Gotowe = { "SMASH! THE WAY IS OPEN!", "Hold on, the poop is rolling to the next stop" },
	Rozbity = { "SMASH!", "The way is open" },
	Rozpad = { "NOTHING IS LEFT OF YOUR POOP!", "Spiky stones broke it piece by piece. Try again from the last stop", 5 },
	Mala = { "YOUR POOP WAS NOT BIG ENOUGH!", "The blast tore it apart. Make it bigger and try again", 8 },
	Uwaga = { "YOUR POOP IS NOT BIG ENOUGH!", "Feed it: collect the food in this room before the gas is full", 10 },
	Potka = { "%s POTION LEVEL %d%s APPEARED!", "Look on the floor in: %s", 6 }, -- moc, poziom, dluzszy czas, pokoj
	Dosc = { "YOUR POOP IS BIG ENOUGH!", "Now wait for the gas. Bubbles make it faster", 4 },
	Dogon = { "CATCH UP!", "Your friends are here" },
	Final = { "HOLD ON TIGHT!", "The gas is going to blast you out" },
	Koniec = { "YOU MADE IT OUT!", "The intestines are 100% infected by the fastest poop in history", 6 },
	Skrobak = { "YOUR DENTAL SCRAPER IS LEVEL 3!", "Now it can break the purple rock in the eyes, on the way up to the ears", 6 },
	Wirus = { "YOUR VIRUS GOT STRONGER!", "+5% damage", 4 },
}

return Dane
