-- ReplicatedStorage.BrzuchDane (ModuleScript)
-- Level w brzuchu "The Gum": wszystkie liczby, miejsca i teksty. Trudnosc zmienia sie tylko tutaj.
-- Guma do zucia zatkala wejscie do jelit, a my chcemy je zarazic. Gracze szukaja schowanych malych kaluz z kwasem,
-- biora kwas do buzi (po jednym naraz) i wypluwaja go do jeziora. Powstaje super kwas, ktory rozpuszcza gume.
local Dane = {}
local function p(x, y, z) return Vector3.new(x, y, z) end
local rgb = Color3.fromRGB

-- Kwasy: przepis ma RUNDY rund po NA_RUNDE kwasow, w tej kolejnosci
Dane.NA_RUNDE = 3
Dane.KWASY = {
	{ nazwa = "Yellow acid", kolor = rgb(255, 225, 40) },
	{ nazwa = "Blue acid", kolor = rgb(50, 140, 255) },
	{ nazwa = "Red acid", kolor = rgb(230, 35, 35) },
	{ nazwa = "Green acid", kolor = rgb(60, 205, 50) },
	{ nazwa = "White acid", kolor = rgb(250, 250, 245) },
	{ nazwa = "Purple acid", kolor = rgb(140, 50, 230) },
	{ nazwa = "Orange acid", kolor = rgb(255, 125, 15) },
	{ nazwa = "Teal acid", kolor = rgb(20, 205, 190) },
	{ nazwa = "Pink acid", kolor = rgb(255, 115, 200) },
	{ nazwa = "Black acid", kolor = rgb(28, 26, 34) },
	{ nazwa = "Lime acid", kolor = rgb(185, 255, 45) },
	{ nazwa = "Brown acid", kolor = rgb(125, 70, 30) },
}
Dane.RUNDY = #Dane.KWASY / Dane.NA_RUNDE

-- Male schowane kaluze: { x, z, w ktora strone jest sciana }, po 5 w pokoju. Kazde miejsce sprawdzone: da sie dojsc od wejscia. Kolory losuja sie w kazdej rundzie.
Dane.KALUZE = {}
for _, g in {
	{ -333, { 32, 150, 330 }, { -8, 132.5, 255 }, { 38, 191.5, 90 }, { -14, 202, 120 }, { -35, 166, 180 } }, -- gas dome
	{ -333, { -4, 41.5, 105 }, { 36, -13.5, 270 }, { -9.5, -21.5, 240 }, { 28, 21, 30 }, { -32, 15, 180 } }, -- gland cave
	{ -346, { 88, 46, 240 }, { 170, 110, 30 }, { 131.5, 134.5, 90 }, { 172, 70, 330 }, { 101, 103, 240 } }, -- great hall
	{ -346, { 178, -18, 345 }, { 92, -2, 255 }, { 143, 16, 120 }, { 96, -51.5, 0 }, { 140, -50, 270 } }, -- fold maze
	{ -358, { 226, 120, 105 }, { 246, 56, 300 }, { 208, 68, 210 }, { 265, 101, 30 }, { 267, 76, 330 } }, -- lower hall
	{ -358, { 262, 186, 60 }, { 240, 208, 45 }, { 256.5, 158.5, 255 }, { 211.5, 206, 210 }, { 229, 162, 240 } }, -- pits
	{ -358, { 256, 14, 45 }, { 264, -6, 15 }, { 256, -28, 330 }, { 214, 14, 120 }, { 226, -31, 240 } }, -- ulcer
} do
	for i = 2, #g do table.insert(Dane.KALUZE, { p = p(g[i][1], g[1], g[i][2]), kat = g[i][3] }) end
end
Dane.NA_KOLOR = 2 -- tyle kaluz ma kazdy kolor z obecnego przepisu, kazda w innym pokoju
Dane.PODPOWIEDZ = 120 -- po tylu sekundach bez nowego kwasu podswietlaja sie najblizsze potrzebne kaluze

-- wysokosc podlogi w kazdym pokoju
Dane.PODLOGA = { -320, -333, -333, -346, -346, -346, -358, -358, -358, -358 }

-- Jezioro, w ktorym miesza sie super kwas
Dane.JEZIORO = p(135, -345, 193)
Dane.JEZIORO_R = 36 -- z tak daleka od srodka mozna wypluc i nabrac
Dane.SUPER_KOLOR = rgb(120, 255, 60)
Dane.LADUNKI = 1 -- jedna pelna buzia super kwasu

-- Po kazdej rundzie jezioro wrze i trzeba przetrwac
-- Wirusow jest wtedy wiecej niz zwykle: Naraz (po kolei w kazdej rundzie) i Co zamiast tych z WROGOWIE
Dane.WRZENIE = { Trwa = 60, NaGracza = 20, Najwyzej = 120, Naraz = { 4, 5, 5, 6 }, Co = 3.5 }

-- Guma nikogo nie atakuje. Jedna porcja super kwasu ja rozpuszcza.
Dane.GUMA = {
	HP = 100, Topi = 4, -- tyle sekund sie rozpuszcza
	Zasieg = 20, -- z tak daleka mozna wylac na nia kwas
	Naraz = 2, Wychodzi = 12, -- przy gumie bakterii jest mniej: ile naraz i co ile sekund, zamiast tych z WROGOWIE
}

-- Wrogowie. Gracz biega 16: da sie im uciec, ale z bliska rzucaja sie na gracza i trafiaja.
-- Skok: tak szybko rzuca sie na gracza przy ugryzieniu.
Dane.WIRUSY = {
	["2"] = { HP = 40, Obrazenia = 5, Predkosc = 14, Skok = 24, Srednica = 3.6, Zasieg = 5.5, Przerwa = 1.6 },
	["3"] = { HP = 60, Obrazenia = 8, Predkosc = 14.5, Skok = 25, Srednica = 4.6, Zasieg = 6.2, Przerwa = 1.8 },
	zoladkowy = { HP = 50, Obrazenia = 0, Predkosc = 11, Srednica = 4.4, Zasieg = 24, Przerwa = 4 },
}
-- zoladkowy: dobra bakteria brzucha. Celuje tam, gdzie gracz bedzie. Strzaly: ile kul kwasu naraz.
Dane.PLUJE = { CzasLotu = 0.9, R = 3.4, Boli = 6, Strzaly = 2, Kaluza = 3, KaluzaBoli = 1.5 }
Dane.WROGOWIE = {
	Naraz = 3, NaGracza = 1, -- najwyzej tyle zywych w calym brzuchu
	Co = 7, -- co tyle sekund wychodzi nastepny
	Spokoj = 10, -- sekundy spokoju po wejsciu i po odrodzeniu
	-- kolejnosc, potem od nowa. Trojka jest rzadko.
	Kolejnosc = { "2", "2", "zoladkowy", "2", "2", "zoladkowy", "2", "3" },
	Od = 14, Do = 36, Zgubiony = 80,
}

-- Na caly level jest tylko 5 potek (Speed, Jump albo Health, losowo). Pojawiaja sie na podlodze kolo gracza.
Dane.POTKI = {
	WRundzie = { 1, 1, 1, 2 }, -- ile w ktorym przepisie. Kto skonczy przepis szybciej, dostaje zalegla w nastepnym.
	CoOd = 60, CoDo = 120, -- tyle sekund od poczatku przepisu albo od poprzedniej potki
	Lezy = math.huge, -- niepodniesiona znika po tylu sekundach (huge = nie znika, lezy do nowego levelu)
	Naraz = 5, -- tyle moze lezec w calym brzuchu
	Poziomy = { 2, 2, 2, 2, 3 }, -- poziomy wszystkich 5 potek, kolejnosc losowa w kazdej grze
	Moce = { "Speed", "Jump", "Health" },
	Od = 14, Do = 40,
}

-- Spadajace jedzenie: duze, szybkie i bez cienia. Skala: razy modele z BrzuchWzory. Celnie: jaka czesc leci prosto w gracza.
Dane.JEDZENIE = {
	Wzory = { "winogrono", "pizza", "paczek", "jablko", "hotdog", "frytki", "ser", "marchewka", "brokul", "kurczak", "arbuz" },
	Co = 7, Czas = 1.4, Skala = 1.5, R = 4.5, Boli = 8, Rozrzut = 16, Celnie = 0.35,
}
-- Burgery leca raz na level: w rundzie Runda, zaraz po oddaniu pierwszego kwasu
Dane.BURGERY = { Runda = 3, Trwa = 40, Co = 0.6, Czas = 1.4, Skala = 1.4, R = 4.3, Boli = 8, Rozrzut = 20, Celnie = 0.2, Ile = 1000 }
Dane.NIETYKALNY = 1.8 -- tyle sekund po trafieniu jedzeniem, woda albo kwasem nic nie boli

-- Wydarzenia: co jakis czas czlowiek cos robi i w brzuchu cos sie dzieje.
-- Kazda runda ma swoja grupe, w losowej kolejnosci. Czego gracze nie zdaza zobaczyc, to przepada razem z runda. Ostatnia grupa jest przy gumie.
Dane.GRUPY = {
	{ "obiad", "czkawka", "napoj", "popcorn" },
	{ "woda", "lod", "bekniecie", "sen" },
	{ "chili", "tabletka", "rojowisko", "mleko" },
	{ "bieganie", "cukierki", "woda", "chili", "mleko" },
	{ "obiad", "bekniecie", "lod", "bieganie", "mleko" },
}
Dane.PRZERWA = { 25, 38 } -- sekundy spokoju miedzy wydarzeniami
Dane.WYDARZENIA = {
	woda = { Trwa = 25, Co = 2.2, Czas = 0.9, R = 4.5, Boli = 7, Wysoko = 2.6, Wolniej = 0.75,
		Napis = { "THE HUMAN DRINKS WATER!", "The stomach is flooding. Keep away from the waterfalls" } },
	napoj = { Trwa = 22, Co = 1.8, Czas = 1, R = 4, Boli = 5, Wyrzut = 75,
		Napis = { "THE HUMAN DRINKS BLOXY!", "Bubbles explode under your feet" } },
	chili = { Trwa = 22, Co = 1.8, Czas = 1.4, Skala = 2, R = 4, Boli = 8, Rozrzut = 14, Celnie = 0.3, Ogien = 5, OgienBoli = 3,
		Napis = { "THE HUMAN ATE HOT CHILI!", "The floor is on fire" } },
	bekniecie = { Trwa = 16, Co = 3.2, Dmucha = 1.3, Sila = 30,
		Napis = { "BUUURP!", "The wind throws you around" } },
	czkawka = { Trwa = 20, Co = 2.5, Wyrzut = 65,
		Napis = { "THE HUMAN HAS HICCUPS!", "HIC! Everybody jumps" } },
	tabletka = { Trwa = 45, Co = 3, Boli = 3, HP = 200, NaGracza = 120, Miejsce = p(120, -341.5, 98), Leczy = 40,
		Napis = { "THE HUMAN TOOK A PILL!", "The medicine hurts every virus. Shoot the pill in the great hall!" } },
	rojowisko = { Trwa = 20, Co = 3, Wrogowie = 2,
		Napis = { "THE BODY FIGHTS BACK!", "A swarm is coming for you" } },
	obiad = { Trwa = 20, Co = 1.3,
		Napis = { "DINNER TIME!", "The human eats without chewing" } },
	lod = { Trwa = 22, Co = 1.6, Czas = 1.4, Skala = 1.4, R = 4.2, Boli = 7, Rozrzut = 14, Celnie = 0.3, Klei = 1.2,
		Napis = { "ICE COLD DRINK!", "Ice cubes freeze your legs" } },
	-- popcorn po upadku strzela i wyrzuca w gore
	popcorn = { Trwa = 22, Co = 1.7, Czas = 1.2, Skala = 1.4, R = 4, Boli = 5, Rozrzut = 12, Celnie = 0.3, Wybuch = 0.8, WybuchR = 6, Wyrzut = 65,
		Napis = { "MOVIE NIGHT!", "The popcorn is still popping. Keep away from it" } },
	bieganie = { Trwa = 18, Co = 1.6, Sila = 26, Wyrzut = 22,
		Napis = { "THE HUMAN IS RUNNING!", "The whole stomach shakes from side to side" } },
	sen = { Trwa = 25, Co = 5, Wrogowie = 1,
		Napis = { "THE HUMAN FELL ASLEEP!", "It is dark, and good bacteria are looking for you" } },
	cukierki = { Trwa = 22, Co = 1.4, Czas = 1.4, Skala = 1.4, R = 3.8, Boli = 5, Rozrzut = 14, Celnie = 0.3, Szybciej = 1.4,
		Napis = { "SUGAR RUSH!", "You run faster, but watch out for the candy" } },
	mleko = { Trwa = 20, Co = 2, Czas = 1, R = 4.5, Leczy = 8, Rozrzut = 14,
		Napis = { "THE HUMAN DRINKS MILK!", "Milk calms the acid. Stand under it to get HP back" } },
}


Dane.TEKST = {
	Start = { "GUM BLOCKS THE INTESTINES!", "You want to infect them, so melt the gum with super stomach acid" },
	Start2 = { "FIND THE HIDDEN PUDDLES", "Take the acid in your mouth and spit it into the big lake" },
	Buzia = { "YOUR MOUTH IS FULL!", "Spit it into the big lake first" },
	Kolega = { "ALREADY TAKEN!", "Another virus has this acid in its mouth" },
	Runda = { "RECIPE %d OF %d", "New puddles appeared. Find three new acids" },
	Wrzenie = { "THE LAKE IS BOILING!", "Survive until it is ready" },
	Burgery = { "THE HUMAN WENT TO McBURGERS!", "They ordered 1000 burgers and ate them ALL. Don't get crushed!" },
	Licznik = "BURGERS EATEN: %d / %d",
	Gotowe = { "SUPER STOMACH ACID IS READY!", "Take one mouthful at the lake and pour it on the gum" },
	Slabe = { "THE GUM IS TOO TOUGH!", "Only super stomach acid from the lake can melt it" },
	Tabletka = { "THE PILL IS BROKEN!", "The human stays sick. You feel better" },
	Topi = { "THE GUM IS MELTING!", "Nothing can stop super stomach acid" },
	Koniec = { "THE GUM IS GONE!", "Go to the end of the tunnel" },
	Potka = { "%s POTION LEVEL %d APPEARED!", "Look on the floor in: %s", 6 }, -- moc, poziom, pokoj
	Rozwal = { "SPIT AT THE WALL!", "Your red spit can break the way to the intestines", 5 },
	Rozwalone = { "THE WALL IS BROKEN!", "The way to the intestines is open", 5 },
	Zamkniete = { "GO BACK TO THE NOSE!", "The intestines are closed. Break the way to the eyes at the top of the nose", 6 },
	-- trzecia liczba: ile sekund widac napis (zwykle 3,5). Taki napis czeka na swoja kolej i zaden inny go nie przerywa.
	Skrobak = { "YOUR DENTAL SCRAPER GOT AN UPGRADE!", "Level 2: now it can break the rock at the top of the nose", 4 },
	Ulepszenie = { "YOUR VIRUS GOT AN UPGRADE!", "+15% damage and +15% health", 5 },
}
-- Najpierw trzeba przejsc oczy: po rozpuszczeniu gumy otwiera sie korytarz, ale na jego koncu stoi sciana (Workspace.Brzuch."zapora do jelit").
-- Rozwala ja czerwone plucie, ulepszenie za oczy: ok. 5 sekund strzelania.
-- true = droga do jelit otwiera sie razem z guma, jak wczesniej.
Dane.JELITA_OTWARTE = false
Dane.ZAPORA_HP = 600
-- Kto dojdzie na koniec korytarza, nagle zmienia sie w wirusa z rogami i dostaje +15% HP i obrazen. Nic tam nie stoi.
Dane.ULEPSZENIE = Vector3.new(374, -353, 88)
Dane.ULEPSZENIE_R = 10

return Dane
