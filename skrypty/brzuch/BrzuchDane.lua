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

-- Male schowane kaluze: { x, z, w ktora strone jest sciana }. Kolory losuja sie na poczatku levelu.
Dane.KALUZE = {}
for _, g in {
	{ -333, { 43, 211, 0 }, { -29, 124, 300 }, { 43, 139, 0 }, { -14, 202, 120 }, { -35, 166, 180 } }, -- gas dome
	{ -333, { 43, -30, 0 }, { -17, 51, 90 }, { -11, -21, 240 }, { 28, 21, 30 }, { -32, 15, 180 } }, -- gland cave
	{ -346, { 185, 37, 0 }, { 56, 139, 180 }, { 77, 34, 270 }, { 164, 142, 90 }, { 101, 103, 240 } }, -- great hall
	{ -346, { 185, -44, 0 }, { 56, 10, 180 }, { 143, 16, 120 }, { 95, -50, 0 }, { 140, -50, 270 } }, -- fold maze
	{ -358, { 265, 44, 270 }, { 217, 131, 90 }, { 208, 68, 210 }, { 265, 101, 30 }, { 253, 131, 90 } }, -- lower hall
	{ -358, { 196, 153, 180 }, { 262, 204, 330 }, { 256, 144, 270 }, { 211, 207, 210 }, { 229, 162, 240 } }, -- pits
	{ -358, { 196, -34, 180 }, { 262, 32, 90 }, { 256, -28, 330 }, { 214, 14, 120 }, { 226, -31, 240 } }, -- ulcer
} do
	for i = 2, #g do table.insert(Dane.KALUZE, { p = p(g[i][1], g[1], g[i][2]), kat = g[i][3] }) end
end
Dane.PODPOWIEDZ = 80 -- po tylu sekundach bez nowego kwasu pokazuje sie strzalka do najblizszej potrzebnej kaluzy

-- wysokosc podlogi w kazdym pokoju
Dane.PODLOGA = { -320, -333, -333, -346, -346, -346, -358, -358, -358, -358 }

-- Jezioro, w ktorym miesza sie super kwas
Dane.JEZIORO = p(135, -345, 193)
Dane.JEZIORO_R = 36 -- z tak daleka od srodka mozna wypluc i nabrac
Dane.SUPER_KOLOR = rgb(120, 255, 60)
Dane.LADUNKI = 12 -- tyle strzalow super kwasem po jednym nabraniu

-- Po kazdej rundzie jezioro wrze i trzeba przetrwac
Dane.WRZENIE = { Trwa = 60, NaGracza = 20, Najwyzej = 120, Wrogowie = 3, Co = 3.5 }

-- Guma
Dane.GUMA = {
	HP = 2400, NaGracza = 1200, -- za kazdego nastepnego gracza w brzuchu
	Obrazenia = 40, -- jeden strzal super kwasem
	Co = 2.6, CzasLotu = 0.9, R = 4.5, Boli = 10, Klei = 2, -- klejace balony: co ile sekund, promien, obrazenia, sekundy klejenia
	Zlosc = { 0.66, 0.33 }, -- przy takiej czesci HP rzuca o jeden balon wiecej i wzywa wirusy
	Miejsce = p(316, -349, 88), -- stad leca
}

-- Wrogowie. Gracz biega 16, wiec od wszystkich wolniejszych da sie po prostu uciec.
-- Skok: tak szybko rzuca sie na gracza przy ugryzieniu.
Dane.WIRUSY = {
	["2"] = { HP = 60, Obrazenia = 9, Predkosc = 18, Skok = 32, Srednica = 3.6, Zasieg = 6.5, Przerwa = 1.1 },
	["3"] = { HP = 100, Obrazenia = 14, Predkosc = 19, Skok = 34, Srednica = 4.6, Zasieg = 7.5, Przerwa = 1.2 },
	zoladkowy = { HP = 80, Obrazenia = 0, Predkosc = 14, Srednica = 4.4, Zasieg = 26, Przerwa = 2.6 },
}
-- wirus zoladkowy celuje tam, gdzie gracz bedzie. Strzaly: ile kul kwasu naraz.
Dane.PLUJE = { CzasLotu = 0.7, R = 3.8, Boli = 9, Strzaly = 3, Kaluza = 4, KaluzaBoli = 3 }
Dane.WROGOWIE = {
	Naraz = 4, NaGracza = 2, -- najwyzej tyle zywych w calym brzuchu
	Co = 6, -- co tyle sekund wychodzi nastepny
	Spokoj = 10, -- sekundy spokoju po wejsciu i po odrodzeniu
	-- kolejnosc, potem od nowa. Trojka jest rzadko.
	Kolejnosc = { "2", "2", "zoladkowy", "2", "2", "zoladkowy", "2", "3" },
	Od = 14, Do = 36, Zgubiony = 80,
}

-- Spadajace jedzenie: duze, szybkie i bez cienia. Skala: razy modele z BrzuchWzory. Celnie: jaka czesc leci prosto w gracza.
Dane.JEDZENIE = {
	Wzory = { "winogrono", "pizza", "paczek", "jablko", "hotdog", "frytki", "ser", "marchewka", "brokul", "kurczak", "arbuz" },
	Co = 5, Czas = 1.1, Skala = 1.6, R = 5.5, Boli = 14, Rozrzut = 14, Celnie = 0.6,
}
Dane.BURGERY = { Trwa = 45, Co = 0.5, Czas = 1.1, Skala = 1.5, R = 5.5, Boli = 14, Rozrzut = 18, Celnie = 0.35, Ile = 1000 }
Dane.NIETYKALNY = 1 -- tyle sekund po trafieniu jedzeniem, woda albo kwasem nic nie boli

-- Wydarzenia: co jakis czas czlowiek cos robi i w brzuchu cos sie dzieje. Kolejnosc jest losowa, bez powtorek.
Dane.PRZERWA = { 28, 42 } -- sekundy spokoju miedzy wydarzeniami
Dane.ZAPOWIEDZ = 3 -- tyle sekund od napisu do poczatku
Dane.WYDARZENIA = {
	woda = { Trwa = 28, Co = 1.5, Czas = 0.7, R = 5, Boli = 9, Wysoko = 2.6, Wolniej = 0.75,
		Napis = { "THE HUMAN DRINKS WATER!", "The stomach is flooding. Keep away from the waterfalls" } },
	napoj = { Trwa = 25, Co = 1.3, Czas = 0.8, R = 4.5, Boli = 6, Wyrzut = 85,
		Napis = { "THE HUMAN DRINKS SODA!", "Bubbles explode under your feet" } },
	chili = { Trwa = 25, Co = 1.2, Czas = 1.1, Skala = 2, R = 4.5, Boli = 10, Rozrzut = 12, Celnie = 0.5, Ogien = 6, OgienBoli = 4,
		Napis = { "THE HUMAN ATE HOT CHILI!", "The floor is on fire" } },
	bekniecie = { Trwa = 16, Co = 3.2, Dmucha = 1.3, Sila = 30,
		Napis = { "BUUURP!", "The wind throws you around" } },
	czkawka = { Trwa = 20, Co = 2.5, Wyrzut = 65,
		Napis = { "THE HUMAN HAS HICCUPS!", "HIC! Everybody jumps" } },
	tabletka = { Trwa = 50, Co = 2.5, Boli = 3, HP = 260, NaGracza = 160, Miejsce = p(120, -341.5, 98), Leczy = 40,
		Napis = { "THE HUMAN TOOK A PILL!", "The medicine hurts every virus. Shoot the pill in the great hall!" } },
	rojowisko = { Trwa = 25, Co = 1.6, Wrogowie = 4,
		Napis = { "THE BODY FIGHTS BACK!", "A swarm is coming for you" } },
	obiad = { Trwa = 25, Co = 0.8,
		Napis = { "DINNER TIME!", "The human eats without chewing" } },
	lod = { Trwa = 25, Co = 1.1, Czas = 1.1, Skala = 1.5, R = 5, Boli = 10, Rozrzut = 12, Celnie = 0.5, Klei = 1.6,
		Napis = { "ICE COLD DRINK!", "Ice cubes freeze your legs" } },
}

Dane.RESET = 25 -- tyle sekund po wyjsciu wszystkich ukonczony level zaczyna sie od nowa

Dane.TEKST = {
	Start = { "GUM BLOCKS THE INTESTINES!", "You want to infect them, so melt the gum with super acid" },
	Start2 = { "FIND THE HIDDEN PUDDLES", "Take the acid in your mouth and spit it into the big lake" },
	Buzia = { "YOUR MOUTH IS FULL!", "Spit it into the big lake first" },
	Kolega = { "ALREADY TAKEN!", "Another virus has this acid in its mouth" },
	Runda = { "RECIPE %d OF %d", "Find three new acids" },
	Wrzenie = { "THE LAKE IS BOILING!", "Survive until it is ready" },
	Burgery = { "THE HUMAN WENT TO McBURGERS!", "They ordered 1000 burgers and ate them ALL. Don't get crushed!" },
	Licznik = "BURGERS EATEN: %d / %d",
	Gotowe = { "SUPER ACID IS READY!", "Take a mouthful at the lake, then shoot the gum" },
	Slabe = { "THE GUM IS TOO TOUGH!", "Only super acid from the lake can melt it" },
	Zla = { "THE GUM IS ANGRY!", "It throws more bubbles and calls for help" },
	Tabletka = { "THE PILL IS BROKEN!", "The human stays sick. You feel better" },
	Koniec = { "THE GUM IS GONE!", "Go and infect the intestines" },
}

return Dane
