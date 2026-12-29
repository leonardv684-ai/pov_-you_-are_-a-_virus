-- ReplicatedStorage.NosWalkaDane (ModuleScript)
-- Wszystkie liczby walki w nosie. Trudnosc zmienia sie tylko tutaj.
local Dane = {}

-- Plucie gracza (przycisk ATTACK), dziala w calej grze
Dane.PLUCIE = {
	Obrazenia = 10,
	PoNosie = 10, -- o tyle wiecej zadaje brazowy wirus, czyli po przejsciu nosa
	PoBrzuchu = 1.15, -- tyle razy mocniej po przejsciu brzucha
	PoOczach = 0.78, -- po oczach (atrybut gracza PrzeszedlOczy) plucie jest czerwone i zawsze podwojne, wiec kazda z dwoch plujek jest slabsza. Razem 36 na strzal, srednio o 17% wiecej niz wczesniej
	PoJelitach = 1.05, -- tyle razy mocniej po przejsciu jelit (atrybut gracza PrzeszedlJelita)
	Przerwa = 0.4, -- sekundy miedzy strzalami
	PodwojneCo = 3, -- po obu plucach (atrybut gracza PodwojnePlucie) co trzeci strzal to dwie plujki, kazda z pelnymi obrazeniami
	Zasieg = 95,
	Predkosc = 95,
}

-- Wirusy. Kazdy ma model o tej samej nazwie w ReplicatedStorage.NosWzory.
-- Zasieg to odleglosc srodka wirusa od gracza, przy ktorej gryzie.
Dane.WIRUSY = {
	["1"] = { HP = 20, Obrazenia = 4, Predkosc = 11, Srednica = 2.8, Zasieg = 4.6, Przerwa = 1.2 },
	["2"] = { HP = 40, Obrazenia = 7, Predkosc = 12.5, Srednica = 3.6, Zasieg = 5, Przerwa = 1.2 },
	["3"] = { HP = 60, Obrazenia = 8, Predkosc = 13, Srednica = 4.4, Zasieg = 5.5, Przerwa = 1.4 },
	["4"] = { HP = 80, Obrazenia = 10, Predkosc = 13.5, Srednica = 5.4, Zasieg = 6.1, Przerwa = 1.6 },
	["5"] = { HP = 110, Obrazenia = 11, Predkosc = 14, Srednica = 6.2, Zasieg = 6.6, Przerwa = 1.6 },
}
Dane.ZAMACH = 0.35 -- tyle przed ugryzieniem wirus sie cofa, wtedy mozna odskoczyc

-- Fazy: ile wirusow, ile naraz na mapie, co ile sekund wychodzi nastepny
Dane.FAZY = {
	{ Wirus = "1", Ile = 20, Naraz = 6, Co = 0.9, Napis = "Tiny good bacteria" },
	{ Wirus = "2", Ile = 22, Naraz = 6, Co = 1.1, Napis = "They are getting stronger" },
	{ Wirus = "3", Ile = 24, Naraz = 5, Co = 1.5, Napis = "They bite harder" },
	{ Wirus = "4", Ile = 24, Naraz = 4, Co = 2, Napis = "The last guards" },
	{ Wirus = "5", Ile = 10, Naraz = 4, Co = 2, Napis = "The final ten" },
}
Dane.WSTEP = 12 -- sekundy na przeczytanie instrukcji przed faza 1 (NosInstrukcja)
Dane.PRZERWA_FAZ = 5 -- sekundy odpoczynku przed faza
Dane.NA_GRACZA = 0.5 -- kazdy nastepny gracz: +50% wirusow

-- Usta: te same bakterie przeszkadzaja w szukaniu skrobaka (SkrobakBakterieSerwer)
Dane.SKROBAK = {
	Naraz = 4, -- tyle najwyzej naraz przy jednym graczu
	Co = 4, -- co tyle sekund wychodzi nastepna
	ZoltaCo = { Min = 4, Max = 6 }, -- co ktora bakteria jest z drugiego poziomu
	ZolteNaraz = 1,
	Od = 18, -- jak daleko od gracza wychodza z podlogi
	Do = 38,
	Zgubiona = 75, -- dalej od gracza znika
	Spokoj = 6, -- sekundy spokoju po starcie i po odrodzeniu
}

-- Potki z ust pojawiaja sie w tych miejscach na podlodze nosa
Dane.POTKA_CO = 15 -- co tyle sekund pojawia sie nastepna
Dane.POTKA_NARAZ = 2 -- tyle najwyzej lezy na raz
Dane.POTKI = { "PotkaHealth1", "PotkaHealth1", "PotkaSpeed1", "PotkaJump1" } -- leczenie wypada 2x czesciej
Dane.POTKI_PO_WALCE = 2 -- tyle roznych potek na gracza lezy po wygranej przy wykalaczce, a stare znikaja
Dane.POTKI_NAGRODA = { "PotkaHealth1", "PotkaSpeed1", "PotkaJump1" }
Dane.POTKA_MIEJSCA = {
	Vector3.new(-140, 24.43, 272),
	Vector3.new(-133, 24.43, 282),
	Vector3.new(-150, 24.43, 283),
	Vector3.new(-148, 24.43, 322),
	Vector3.new(-135, 24.43, 322),
	Vector3.new(-133, 24.43, 332),
}

Dane.ODRODZENIE = Vector3.new(-177, 54.5, 264) -- podest przy wylocie rury
Dane.NAGRODA_WYKALACZKA = Vector3.new(-133, 24.43, 322)
Dane.NAGRODA_ODSTEP = 5 -- tak daleko od wykalaczki leza potki z nagrody

local PLASKO = Vector3.new(1, 0, 1)

-- komory: { srodek, wejscie, os } z atrybutow modeli Workspace.Nos.wejscia
function Dane.komory(folder)
	local wynik = {}
	for _, model in folder:GetChildren() do
		local numer = tonumber(string.match(model.Name, "^wejscie (%d+)"))
		local srodek, wejscie = model:GetAttribute("Srodek"), model:GetAttribute("Wejscie")
		if numer and srodek and wejscie then
			wynik[numer] = { srodek = srodek, wejscie = wejscie, os = ((srodek - wejscie) * PLASKO).Unit }
		end
	end
	return wynik
end

-- w ktorej komorze (razem z rurka) jest punkt, albo nil
function Dane.ktoraKomora(komory, punkt)
	for numer, k in komory do
		local d = punkt - k.srodek
		if d.Y > -4 and d.Y < 20 then
			local wzdluz = d:Dot(k.os)
			local bok = (d * PLASKO - k.os * wzdluz).Magnitude
			if wzdluz > -27 and wzdluz < 17 and bok < (if wzdluz < -15 then 6 else 17) then return numer end
		end
	end
	return nil
end

function Dane.wNosie(komory, punkt)
	local wPudelku = punkt.X > -300 and punkt.X < -62 and punkt.Y > 5 and punkt.Y < 215 and punkt.Z < 406
	if not wPudelku then return false end
	-- wylot rury z naczynia to jeszcze nie nos: walka rusza dopiero na podescie
	local wRurze = math.abs(punkt.X + 177) < 10 and punkt.Y > 44 and punkt.Y < 64 and punkt.Z < 255
	return (punkt.Z > 246 and not wRurze) or Dane.ktoraKomora(komory, punkt) ~= nil
end

-- Dokad leciec, zeby nie przechodzic przez sciany.
-- mojaKomora: w ktorej komorze wirus jest teraz. Zwraca punkt i komore, do ktorej ten punkt nalezy (false = wnetrze nosa).
function Dane.droga(komory, mojaKomora, celKomora, cel, wys)
	if mojaKomora == celKomora then return cel, mojaKomora or false end
	if mojaKomora then return komory[mojaKomora].wejscie + Vector3.new(0, wys, 0), false end
	return komory[celKomora].wejscie + Vector3.new(0, wys, 0), celKomora
end

return Dane
