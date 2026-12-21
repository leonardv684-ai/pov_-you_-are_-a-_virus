-- ReplicatedStorage.NosWalkaDane (ModuleScript)
-- Wszystkie liczby walki w nosie. Trudnosc zmienia sie tylko tutaj.
local Dane = {}

-- Plucie gracza (przycisk ATTACK)
Dane.PLUCIE = {
	Obrazenia = 10,
	Przerwa = 0.4, -- sekundy miedzy strzalami
	Zasieg = 95,
	Predkosc = 95,
}

-- Wirusy. Kazdy ma model o tej samej nazwie w ReplicatedStorage.NosWzory.
-- Zasieg to odleglosc srodka wirusa od gracza, przy ktorej gryzie.
Dane.WIRUSY = {
	["1"] = { HP = 10, Obrazenia = 2, Predkosc = 9, Srednica = 2.6, Zasieg = 4.2, Przerwa = 1.6 },
	["2"] = { HP = 20, Obrazenia = 4, Predkosc = 11, Srednica = 3.4, Zasieg = 4.7, Przerwa = 1.5 },
	["3"] = { HP = 30, Obrazenia = 6, Predkosc = 12.5, Srednica = 4.2, Zasieg = 5.2, Przerwa = 1.4 },
	["4"] = { HP = 40, Obrazenia = 8, Predkosc = 14, Srednica = 5.2, Zasieg = 5.8, Przerwa = 1.4 },
}
Dane.ZAMACH = 0.45 -- tyle przed ugryzieniem wirus sie cofa, wtedy mozna odskoczyc

-- Fazy: ile wirusow, ile naraz na mapie, co ile sekund wychodzi nastepny
Dane.FAZY = {
	{ Wirus = "1", Ile = 10, Naraz = 5, Co = 0.9, Napis = "Tiny viruses" },
	{ Wirus = "2", Ile = 10, Naraz = 5, Co = 1.1, Napis = "They are getting stronger" },
	{ Wirus = "3", Ile = 10, Naraz = 5, Co = 1.3, Napis = "Watch their teeth" },
	{ Wirus = "4", Ile = 10, Naraz = 5, Co = 1.6, Napis = "The last guards" },
	{ Boss = true, Napis = "GIANT VIRUS" },
}
Dane.PRZERWA_FAZ = 5 -- sekundy odpoczynku przed faza
Dane.NA_GRACZA = 0.5 -- kazdy nastepny gracz: +50% wirusow i HP bossa

Dane.BOSS = {
	HP = 600,
	Predkosc = 7,
	SrednicaStart = 7, -- taki wychodzi z iglo, potem rosnie
	Srednica = 22,
	CzasWzrostu = 2.5,
	Komora = 5,
	-- uderzenie z bliska: najpierw czerwone kolo, potem cios
	UderzenieObrazenia = 15,
	UderzeniePromien = 19,
	UderzenieOstrzezenie = 1.4,
	UderzeniePrzerwa = 5,
	-- wolne czerwone kule, ktore mozna ominac
	KulaObrazenia = 8,
	KulaPredkosc = 30,
	KulaPromien = 1.6,
	KulaPrzerwa = 3.5,
	Kule = 3,
	KuleWsciekly = 5, -- ponizej polowy HP
	-- pomocnicy
	PomocnikCo = 12,
	PomocnikNaraz = 3,
	-- prostokat, w ktorym porusza sie srodek bossa
	Min = Vector2.new(-208, 283),
	Max = Vector2.new(-142, 322),
}

-- Potki z ust pojawiaja sie w tych miejscach na podlodze nosa
Dane.POTKA_CO = 25 -- sekundy od zabrania poprzedniej
Dane.POTKI = { "PotkaHealth1", "PotkaHealth1", "PotkaSpeed1", "PotkaJump1" } -- leczenie wypada 2x czesciej
Dane.POTKA_MIEJSCA = {
	Vector3.new(-140, 24.43, 272),
	Vector3.new(-133, 24.43, 282),
	Vector3.new(-150, 24.43, 283),
	Vector3.new(-148, 24.43, 322),
	Vector3.new(-135, 24.43, 322),
	Vector3.new(-133, 24.43, 332),
}

Dane.ODRODZENIE = Vector3.new(-177, 54.5, 264) -- podest przy wylocie rury
Dane.NAGRODA_ZBROJA = Vector3.new(-133, 24.43, 284)
Dane.NAGRODA_WYKALACZKA = Vector3.new(-133, 24.43, 322)
Dane.ZBROJA_HP = 25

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
