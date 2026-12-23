-- ReplicatedStorage.OczyLevelDane (ModuleScript)
-- Level w oczach "Make them see things": wszystkie liczby, miejsca i teksty. Trudnosc zmienia sie tylko tutaj.
-- Gracze kradna czopki (czerwone, zielone, niebieskie), strasza czlowieka w swietle zrenicy, a lzy wynosza ich do nosa.
local Oczy = require(game:GetService("ReplicatedStorage"):WaitForChild("OczyDane"))
local Dane = {}
local rgb = Color3.fromRGB

-- Etapy: kolor czopkow, ile ich jest i jak wyglada swiat, gdy wszystkie sa juz skradzione
Dane.KOLORY = {
	{ nazwa = "RED", kolor = rgb(255, 60, 50), ile = 4, tint = rgb(110, 255, 255), szaro = 0 },
	{ nazwa = "GREEN", kolor = rgb(70, 230, 80), ile = 4, tint = rgb(115, 135, 255), szaro = 0 },
	{ nazwa = "BLUE", kolor = rgb(60, 130, 255), ile = 4, tint = rgb(235, 235, 235), szaro = -1 },
}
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

-- Mrugniecie: ostrzezenie, powieki sie zamykaja, w ciemnosci kazdy laduje w innym pokoju
Dane.MRUGNIECIE = { CoOd = 45, CoDo = 65, Ostrzega = 3, Zamyka = 0.3, Ciemno = 1.2, Otwiera = 0.5 }

-- Ekran na tylnej scianie galki i swiatlo ze zrenicy, w ktorym straszy sie czlowieka
Dane.EKRAN = { u = 131, y = 45, szer = 58, wys = 38 }
Dane.EKRANY = { Oczy.punkt(Dane.EKRAN.u, Oczy.BOK, Dane.EKRAN.y), Oczy.punkt(Dane.EKRAN.u, -Oczy.BOK, Dane.EKRAN.y) }
Dane.SWIATLA = { Oczy.punkt(186, Oczy.BOK, 0), Oczy.punkt(186, -Oczy.BOK, 0) }
Dane.SWIATLO_R = 9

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
		{ "RED IS GONE!", "Human: \"Why is my ketchup black?!\"", 4.5 },
		{ "GREEN IS GONE!", "Human: \"Who painted the grass blue?!\"", 4.5 },
		{ "BLUE IS GONE!", "Human: \"Am I in an old movie?!\"", 4.5 },
	},
	Mrugniecie = { "THE HUMAN IS GOING TO BLINK!", "After the dark, you will be somewhere else" },
	Strasz = { "NOW SCARE THE HUMAN!", "Go inside an eye and step into the light. Your shadow will be a monster", 6 },
	Potwor = { "AAAAAH! A MONSTER!", "The human sees your giant shadow and starts to cry", 4 },
	Lzy = { "HOLD ON!", "The tears wash everybody into the nose" },
	Koniec = { "YOU BROKE THE EYES!", "The way to the intestines is open. It is at the end of the stomach", 7 },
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
