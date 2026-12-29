-- ReplicatedStorage.OczyLevelDane (ModuleScript)
-- Level w oczach "Make them see things": wszystkie liczby, miejsca i teksty. Trudnosc zmienia sie tylko tutaj.
-- Gracze kradna czopki (czerwone, zielone, niebieskie), a po kazdym kolorze maja inna misje: zamiana obrazow, krople do oczu, straznik.
-- Potem strasza czlowieka w swietle zrenicy, a lzy wynosza ich do nosa. Calosc ma trwac ok. 15 minut.
local Oczy = require(game:GetService("ReplicatedStorage"):WaitForChild("OczyDane"))
local Dane = {}
local rgb = Color3.fromRGB

-- Etapy: kolor czopkow, ile ich jest i jak wyglada swiat, gdy wszystkie sa juz skradzione
Dane.KOLORY = {
	{ nazwa = "RED", kolor = rgb(255, 60, 50), ile = 5, tint = rgb(110, 255, 255), szaro = 0 },
	{ nazwa = "GREEN", kolor = rgb(70, 230, 80), ile = 5, tint = rgb(115, 135, 255), szaro = 0 },
	{ nazwa = "BLUE", kolor = rgb(60, 130, 255), ile = 5, tint = rgb(235, 235, 235), szaro = -1 },
}
Dane.NAJWIECEJ_CZOPKOW = 5 -- najwieksze "ile" z tabeli wyzej
Dane.LECZY = 30 -- tyle HP daje wyrwany czopek
Dane.PODPOWIEDZ = 40 -- po tylu sekundach bez nowego czopka widac znacznik przez sciany
Dane.BEZ_CZOPKOW = { ["00 kanal lzowy"] = true, ["01 sala nerwow"] = true } -- tu wchodzi sie do oczu

-- cztery wolne miejsca na podlodze kazdego pokoju (sprawdzone: nic tam nie stoi i da sie dojsc)
function Dane.miejsca(pokoj)
	local m = {}
	for k = 0, 3 do
		local kat = math.pi / 4 + k * math.pi / 2
		m[k + 1] = pokoj.srodek + Vector3.new(math.cos(kat), 0, math.sin(kat)) * pokoj.r * 0.6
	end
	return m
end

-- Wrogowie. Gracz biega 16. oczowa: nowa dobra bakteria, gryzie jak zwykla i na chwile rozmazuje obraz.
Dane.WIRUSY = {
	oczowa = { nazwa = "Eye bacteria", HP = 50, Obrazenia = 6, Predkosc = 14, Skok = 25, Srednica = 4.4, Zasieg = 6, Przerwa = 1.6, Rozmazuje = 1.6 },
	["3"] = { nazwa = "Good bacteria 3", HP = 60, Obrazenia = 8, Predkosc = 14.5, Skok = 25, Srednica = 4.6, Zasieg = 6.2, Przerwa = 1.7 },
	["4"] = { nazwa = "Good bacteria 4", HP = 80, Obrazenia = 10, Predkosc = 14, Skok = 25, Srednica = 5.4, Zasieg = 6.6, Przerwa = 1.8 },
}
Dane.WROGOWIE = {
	Naraz = { 3, 3, 4 }, NaGracza = 1, -- najwyzej tylu zywych, w kazdym etapie
	Co = 6, -- co tyle sekund wychodzi nastepny
	Spokoj = 10, -- sekundy spokoju po wejsciu i po odrodzeniu
	Kolejnosc = { "3", "oczowa", "3", "oczowa", "3", "3", "oczowa", "4" }, -- potem od nowa. Czworka jest rzadko.
	Od = 12, Do = 34, Zgubiony = 90,
}

-- Misja 1: obraz z jednego oka trzeba zaniesc do gniazda w drugim oku
Dane.SYGNAL = {
	Ile = 3, -- tyle przeniesien
	Zrodla = { Oczy.punkt(165, Oczy.BOK + 28), Oczy.punkt(165, -Oczy.BOK - 28) },
	Gniazda = { Oczy.punkt(165, Oczy.BOK - 28), Oczy.punkt(165, -Oczy.BOK + 28) },
	Kolory = { rgb(255, 205, 70), rgb(90, 220, 255) }, -- prawe oko, lewe oko
}
-- Misja 2: czlowiek zakrapla oczy, trzeba przetrwac
Dane.KROPLE = { Trwa = 80, Co = 1.1, Czas = 1.2, R = 5, Boli = 9, Rozrzut = 16, Celnie = 0.45, kolor = rgb(120, 230, 255) }
-- Misja 3: wielka bakteria oka w prawym oku. Co Strzela sekund patrzy na podloge i to miejsce wybucha.
Dane.STRAZNIK = {
	HP = 1700, NaGracza = 1000, Miejsce = Oczy.punkt(190, Oczy.BOK), Promien = 46,
	Cfg = { nazwa = "Eye guardian", Obrazenia = 10, Predkosc = 10, Skok = 22, Srednica = 10, Zasieg = 9.5, Przerwa = 2.4, Rozmazuje = 1.2 },
	Strzela = 3.6, Strzaly = 3, Naraz = 1,
	Plama = { Czas = 1.1, R = 5.5, Boli = 8, Rozrzut = 14, kolor = rgb(255, 90, 60) },
}

-- Potki na podlodze kolo gracza, przez caly level. Poziom losuje sie z wag, a wersje z dluzszym czasem jak w NAGRODA (Dluzej, Czasy).
Dane.POTKI = {
	Pierwsza = 30, CoOd = 60, CoDo = 100, -- sekundy
	Naraz = 3, -- tyle moze lezec w oczach
	Poziomy = { { 2, 62 }, { 3, 24 }, { 4, 11 }, { 5, 3 } }, -- { poziom, waga }: poziom 5 to 3%
	Moce = { "Speed", "Jump", "Health" },
	Od = 12, Do = 34,
}

-- Wydarzenia to odpowiedz oka na kradziez: po 1. czopku szczypie, po 2. swedzi, po 3. czlowiek gorzej widzi, po 4. oko lzawi.
Dane.WYDARZENIA = {
	Po = 5, -- tyle sekund po wyrwaniu czopka
	Odstep = 20, -- najmniej tyle miedzy wydarzeniami, zeby nie bylo dwoch naraz
	Kolejnosc = { "mrugniecie", "tarcie", "spojrzenie", "fala" },
	tarcie = { Palce = 6, Co = 1.9, Czas = 1.7, R = 8, Boli = 14, Rozrzut = 10, Celnie = 0.5, Rodzaj = "Palec", kolor = rgb(240, 178, 140) }, -- palec zgniata tez bakterie
	spojrzenie = { Razy = 4, Co = 1.7, Trwa = 0.8, Sila = 26 },
	fala = { Trwa = 12, Wysoko = 1.6, Szybciej = 13 }, -- plytka woda: bakterie znikaja, a gracz slizga sie szybciej
}

-- Nagroda za caly level, raz na gracza, prosto do ekwipunku: dwie potki poziomu 3 i jedna 4, kazda innej mocy.
Dane.NAGRODA = {
	Moce = { "Speed", "Jump", "Health" },
	Piatka = 0.03, -- szansa, ze zamiast poziomu 4 jest 5
	Dluzej = 0.25, -- szansa kazdej potki Speed i Jump na wersje z dluzszym czasem
	Czasy = { { 20, 50 }, { 30, 28 }, { 40, 15 }, { 60, 7 } }, -- ktora dluzsza wersja: { sekundy, waga }
}

-- Mrugniecie: ostrzezenie, powieki zamykaja sie na chwile i bakterie uciekaja. Gracz zostaje w miejscu.
Dane.MRUGNIECIE = { Ostrzega = 3, Zamyka = 0.25, Ciemno = 0.45, Otwiera = 0.4, Spokoj = 8 }

-- Ekran na tylnej scianie galki i swiatlo ze zrenicy, w ktorym straszy sie czlowieka
Dane.EKRAN = { u = 131, y = 45, szer = 58, wys = 38 }
Dane.EKRANY = { Oczy.punkt(Dane.EKRAN.u, Oczy.BOK, Dane.EKRAN.y), Oczy.punkt(Dane.EKRAN.u, -Oczy.BOK, Dane.EKRAN.y) }
Dane.SWIATLA = { Oczy.punkt(186, Oczy.BOK, 0), Oczy.punkt(186, -Oczy.BOK, 0) }
Dane.SWIATLO_R = 9
-- Straszenie: kto stoi w swietle, rzuca cien na ekran. Cien rosnie przez Trwa sekund, a gdy nikt nie stoi, powoli maleje.
Dane.STRASZENIE = { Trwa = 12, Maleje = 0.3 }

-- Lzy: woda sie podnosi, potem fala niesie wszystkich prosto przez kanal lzowy do nosa.
-- Kamien stoi na x = -196: gdy jeszcze stoi (teleport z panelu), fala zatrzymuje sie przed nim.
Dane.LZY = {
	Rosnie = 7, Wysoko = 16, Niesie = 5, Start = Oczy.punkt(-20, 0, 4),
	Koniec = Vector3.new(-180, Oczy.PODLOGA + 4, 303), PrzedKamieniem = Vector3.new(-212, Oczy.PODLOGA + 4, 303),
}

Dane.TEKST = {
	Start = { "MAKE THEM SEE THINGS!", "The human trusts these eyes. Let's break them", 4 },
	Etap = { "STEAL THE %s CONES!", "Cones see colors. Rip out all %d and %s is gone" },
	Jeden = { "%s CONE STOLEN!", "%d more and the color is gone" },
	Kradziez = {
		{ "RED IS GONE!", "The eyes can't see red anymore", 4.5 },
		{ "GREEN IS GONE!", "The eyes can't see green anymore", 4.5 },
		{ "BLUE IS GONE!", "The eyes can't see any colors now", 4.5 },
	},
	Sygnal = { "MAKE THE HUMAN DIZZY!", "Carry a picture from one eye and plug it into the other eye. Do it 3 times", 6 },
	SygnalJeden = { "THE HUMAN GETS DIZZY!", "The pictures are mixed up. %d more to go" },
	SygnalPelne = { "YOU ALREADY CARRY A PICTURE!", "Plug it into the other eye" },
	SygnalZle = { "WRONG EYE!", "This picture must go into the other eye" },
	SygnalKoniec = { "THE HUMAN FELL OVER!", "The left eye sees what the right eye should see", 4.5 },
	Krople = { "EYE DROPS!", "You made the eyes red and sore, so the human uses medicine. Keep off the circles", 6 },
	KropleKoniec = { "THE BOTTLE IS EMPTY!", "The medicine did not help. You are still here", 4 },
	Straznik = { "THE EYE GUARDIAN WOKE UP!", "It waits inside the right eye. Go there and destroy it", 5 },
	StraznikKoniec = { "THE GUARDIAN IS DEAD!", "Nobody protects these eyes now", 4 },
	tarcie = { "THE EYE IS ITCHY!", "The human rubs it. Run away from the giant fingers" },
	spojrzenie = { "THE HUMAN SEES WORSE!", "They look around to check why. The whole eye rolls from side to side" },
	fala = { "THE EYE IS WATERING!", "The tears wash the bacteria away. Surf on them to the last cone" },
	Potka = { "%s APPEARED!", "Look on the floor in: %s", 4 }, -- nazwa potki, pokoj
	Ulepszenie = { "YOUR SPIT GOT AN UPGRADE!", "It is red now, always double and a bit stronger", 5 },
	Nagroda = { "YOU GOT 3 POTIONS!", "%s", 6 },
	Mrugniecie = { "THE EYE STINGS!", "The human is going to blink. Dark for a second, and the bacteria run away" },
	Strasz = { "NOW SCARE THE HUMAN!", "Stand in the light inside an eye. The human will see your shadow as a monster", 6 },
	Cien = { { "WHAT WAS THAT?", "The human saw something small. Stay in the light" }, { "THE HUMAN IS SCARED!", "Your shadow is huge now. Just a little more" } }, -- po 1/3 i 2/3
	Potwor = { "AAAAAH! A MONSTER!", "The human sees your giant shadow and starts to cry", 4 },
	Lzy = { "HOLD ON!", "The tears wash everybody into the nose" },
	Koniec = { "YOU BROKE THE EYES!", "Go back to the stomach. Your red spit breaks the wall to the intestines", 7 },
}

-- Co widzi czlowiek: niebo, ziemia i rzeczy { obrazek, x, y, wielkosc }. Ekran wisi do gory nogami, jak w prawdziwym oku.
Dane.WIDOKI = {
	{ niebo = rgb(130, 205, 255), ziemia = rgb(95, 190, 75), { "\u{2600}\u{FE0F}", 0.85, 0.16, 0.24 }, { "\u{1F3E0}", 0.28, 0.5, 0.42 }, { "\u{1F333}", 0.6, 0.5, 0.4 }, { "\u{1F415}", 0.78, 0.78, 0.24 } },
	{ niebo = rgb(255, 225, 170), ziemia = rgb(170, 110, 65), { "\u{1F354}", 0.32, 0.6, 0.4 }, { "\u{1F35F}", 0.62, 0.62, 0.34 }, { "\u{1F964}", 0.84, 0.56, 0.3 }, { "\u{1F570}\u{FE0F}", 0.14, 0.2, 0.2 } },
	{ niebo = rgb(200, 180, 235), ziemia = rgb(130, 90, 140), { "\u{1F408}", 0.45, 0.62, 0.46 }, { "\u{1F6CB}\u{FE0F}", 0.8, 0.6, 0.34 }, { "\u{1FA9F}", 0.18, 0.28, 0.28 }, { "\u{1F9F6}", 0.16, 0.8, 0.16 } },
	{ niebo = rgb(150, 200, 235), ziemia = rgb(95, 95, 105), { "\u{1F697}", 0.3, 0.66, 0.38 }, { "\u{1F6A6}", 0.62, 0.4, 0.34 }, { "\u{1F3E2}", 0.84, 0.42, 0.42 }, { "\u{1F6B2}", 0.62, 0.82, 0.2 } },
}
Dane.WIDOK_CO = 9 -- co tyle sekund czlowiek patrzy na cos innego

return Dane
