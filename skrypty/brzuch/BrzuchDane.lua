-- ReplicatedStorage.BrzuchDane (ModuleScript)
-- Level w brzuchu "The Gum": wszystkie liczby, miejsca i teksty. Trudnosc zmienia sie tylko tutaj.
-- Guma do zucia zatkala wyjscie do jelit. Gracze znosza skladniki do jeziora kwasu, po jednym naraz,
-- a powstaly super kwas rozpuszcza gume.
local Dane = {}
local function p(x, y, z) return Vector3.new(x, y, z) end
local rgb = Color3.fromRGB

-- Skladniki. wzor: model z ReplicatedStorage.BrzuchWzory. Jedzenie spada w miejsce "gdzie",
-- a kwas nabiera sie z basenika w Workspace.Brzuch.kwasy (basenik: poczatek nazwy).
-- pokoj: numer z PlucaDane.BRZUCH, plyn: kolor jeziora po wlaniu.
Dane.SKLADNIKI = {
	{ nazwa = "Green acid", skad = "Fold maze", wzor = "kwas", basenik = "kwas 06", pokoj = 6, kolor = rgb(85, 215, 40), zasieg = 13 },
	{ nazwa = "Orange acid", skad = "Gland cave", wzor = "kwas", basenik = "kwas 02", pokoj = 3, kolor = rgb(255, 135, 25), zasieg = 18 },
	{ nazwa = "Purple acid", skad = "Lower hall", wzor = "kwas", basenik = "kwas 08", pokoj = 7, kolor = rgb(145, 65, 230), zasieg = 16 },
	{ nazwa = "Lemon", skad = "Gas dome", wzor = "cytryna", gdzie = p(-28, -331.4, 158), pokoj = 2, kolor = rgb(255, 232, 60), zasieg = 10 },
	{ nazwa = "Hot chili", skad = "The ulcer", wzor = "papryczka", gdzie = p(257, -356.6, -26), pokoj = 9, kolor = rgb(225, 30, 20), zasieg = 10 },
	{ nazwa = "Cola", skad = "The pits", wzor = "cola", gdzie = p(253, -356.2, 201), pokoj = 8, kolor = rgb(120, 40, 25), zasieg = 10 },
}
Dane.POWROT = 4 -- tyle sekund po upuszczeniu skladnik spada na swoje miejsce od nowa

-- Jezioro, w ktorym miesza sie super kwas
Dane.JEZIORO = p(135, -345, 193)
Dane.JEZIORO_R = 36 -- z tak daleka od srodka mozna wlac i nabrac
Dane.SUPER_KOLOR = rgb(120, 255, 60)
Dane.LADUNKI = 12 -- tyle strzalow super kwasem po jednym nabraniu

-- Guma
Dane.GUMA = {
	HP = 800, NaGracza = 400, -- za kazdego nastepnego gracza w brzuchu
	Obrazenia = 40, -- jeden strzal super kwasem
	Co = 3, CzasLotu = 1.2, R = 4.5, Boli = 8, Klei = 2, -- klejace balony: co ile sekund, promien, obrazenia, sekundy klejenia
	Miejsce = p(316, -349, 88), -- stad leca
}

-- Wrogowie: rodzaje 2 i 3 to bakterie z nosa (NosWalkaDane.WIRUSY), "zoladkowy" jest tylko tutaj
Dane.ZOLADKOWY = { HP = 50, Obrazenia = 0, Predkosc = 10, Srednica = 4.2, Zasieg = 0, Przerwa = 4 }
Dane.PLUJE = { Od = 24, CzasLotu = 1, R = 3.6, Boli = 6, Kaluza = 5, KaluzaBoli = 2 } -- z jakiej odleglosci pluje, kaluza: sekundy i obrazenia co pol sekundy
Dane.WROGOWIE = {
	Naraz = 3, NaGracza = 1, -- najwyzej tyle zywych w calym brzuchu
	Co = 7, -- co tyle sekund wychodzi nastepny
	Spokoj = 10, -- sekundy spokoju po wejsciu i po odrodzeniu
	-- kolejnosc, potem od nowa. Trojka jest rzadko.
	Kolejnosc = { "2", "2", "zoladkowy", "2", "2", "zoladkowy", "2", "3" },
	Obrazenia = { ["2"] = 4, ["3"] = 6 }, -- slabiej niz w nosie, bo trzeba nosic skladniki
	Od = 14, Do = 36, Zgubiony = 80,
}

-- Spadajace jedzenie
Dane.JEDZENIE = { Wzory = { "winogrono", "pizza", "paczek", "jablko" }, Co = 6, Czas = 1.8, R = 3.4, Boli = 8, Rozrzut = 12 }

-- Deszcz burgerow, raz na level
Dane.DESZCZ = {
	PoSkladniku = 3, -- po ktorym wlanym skladniku
	Ostrzezenie = 6, Trwa = 40, Co = 0.45, -- co tyle sekund burger przy kazdym graczu
	Czas = 1.6, R = 4, Boli = 10, Rozrzut = 20, Ile = 1000,
}
Dane.NIETYKALNY = 1 -- tyle sekund po trafieniu jedzeniem nic nie boli
Dane.RESET = 25 -- tyle sekund po wyjsciu wszystkich ukonczony level zaczyna sie od nowa

Dane.TEKST = {
	Start = { "GUM BLOCKS THE INTESTINES!", "Mix a super acid in the lake to melt it" },
	Rece = { "YOUR HANDS ARE FULL!", "You can only carry one thing. Pour it into the acid lake first" },
	-- nazwy marek: jesli trzeba je zmienic, to tylko tutaj
	Deszcz = { "THE HUMAN WENT TO McDONALD'S!", "They ordered 1000 Big Macs and ate them ALL. Don't get crushed!" },
	Licznik = "BIG MACS EATEN: %d / %d",
	PoDeszczu = { "1000 BIG MACS EATEN!", "The human feels sick. Keep mixing the acid" },
	Gotowe = { "SUPER ACID IS READY!", "Fill up at the lake, then shoot the gum at the exit" },
	Slabe = { "THE GUM IS TOO TOUGH!", "Only super acid from the lake can melt it" },
	Koniec = { "THE GUM IS GONE!", "The way to the intestines is open" },
}

return Dane
