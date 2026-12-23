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
	Zryw = 1.9, ZrywTrwa = 2.5, -- po udanym skoku przy SQUEEZE
	SkurczCo = { 8, 11 }, SkurczUprzedza = 2, SkurczOkno = 0.5, SkurczKara = 4,
	Co = 9, Resztek = 0.66, -- co tyle kratek cos lezy na trasie; jaka czesc to jedzenie, reszta to pestki
	Resztka = 2, Pestka = -4, Plask = 3, -- punkty: jedzenie, pestka, rozjechany wrog
	Wsiadanie = 8, PierwszeWsiadanie = 15,
	Wystrzal = 70, -- predkosc w tunelu na koncu
}
Dane.ROZMIAR = { Od = 0.75, Do = 1.45, Punkty = 100 } -- tyle razy wiekszy czubek kupy
-- co dziwnego robi sie w czasie jazdy w tych pokojach
Dane.POKOJE_JAZDY = {
	[2] = { slisko = true }, [11] = { slisko = true }, [17] = { slisko = true },
	[19] = { kruszy = 1 }, [20] = { kruszy = 1 }, -- tyle punktow co sekunde
}

----------------------------------------------------------------- przystanki

-- stoj: gdzie czeka kupa, zator: srodek zatoru (model o tym samym numerze w Workspace.JelitaLevel.Zatory)
-- typy zadan: zbierz, laskotki, fala, nies, korek, pianino, babelki, zlota, final (JelitaSerwer)
-- Ile: tyle dla jednego gracza, NaGracza: tyle wiecej na kazdego nastepnego
Dane.PRZYSTANKI = {
	{ pokoj = 2, stoj = p(498, -376, 88), zator = p(533, -376, 88), typ = "zbierz", Ile = 18, NaGracza = 6, Naraz = 4, Odstep = 2.5,
		Wzory = { "kukurydza", "groszek", "fasola", "marchew" },
		Napis = { "THE POOP IS TOO SMALL!", "Collect food scraps to make it bigger" }, Zadanie = "Collect food scraps" },
	{ pokoj = 5, stoj = p(700, -402, 88), zator = p(727, -402, 137), typ = "laskotki", Ile = 9, NaGracza = 3, Naraz = 2, Odstep = 3, Trzymaj = 1.6,
		Napis = { "THE INTESTINE IS TOO SERIOUS!", "Tickle the pink spots until it laughs" }, Zadanie = "Tickle the pink spots" },
	{ pokoj = 8, stoj = p(820, -402, 187), zator = p(837, -402, 138), typ = "fala", Ile = 14, NaGracza = 5,
		Napis = { "THE GOOD BACTERIA HATE THIS SMELL!", "Defend your poop. Defeat them!" }, Zadanie = "Defeat the good bacteria" },
	{ pokoj = 9, stoj = p(837, -402, 88), zator = p(837, -402, 39), typ = "nies", Ile = 9, NaGracza = 3, Naraz = 3, Odstep = 1, Wzory = { "klopsik" },
		Napis = { "THE POOP IS HUNGRY!", "Bring it meatballs. You can carry only one" }, Zadanie = "Feed meatballs to the poop" },
	{ pokoj = 11, stoj = p(843, -402, -88), zator = p(782, -377, -100), typ = "korek", Ile = 100, NaGracza = 0, HP = 2200, HPNaGracza = 1500,
		Napis = { "THIS PLUG IS HARD AS ROCK!", "Shoot it until it breaks" }, Zadanie = "Shoot the plug" },
	{ pokoj = 15, stoj = p(637, -352, -8), zator = p(637, -352, 38), typ = "pianino", Ile = 4, NaGracza = 0,
		Napis = { "FART PIANO!", "Watch the colors, then step on them in the same order" }, Zadanie = "Repeat the melody" },
	{ pokoj = 17, stoj = p(637, -352, 184), zator = p(637, -352, 236), typ = "babelki", Ile = 20, NaGracza = 8, Naraz = 3, Odstep = 1.5, Znika = 9,
		Napis = { "SO MUCH GAS!", "Pop the green bubbles before they fly away" }, Zadanie = "Pop the gas bubbles" },
	{ pokoj = 20, stoj = p(852, -402, 276), zator = p(892, -402, 276), typ = "nies", Ile = 9, NaGracza = 3, Naraz = 2, Odstep = 1, Wzory = { "kropla" },
		Napis = { "THE POOP IS TOO DRY!", "Bring it water drops. You can carry only one" }, Zadanie = "Water the poop" },
	{ pokoj = 22, stoj = p(932, -402, 166), zator = p(932, -402, 126), typ = "zlota", Ile = 5, NaGracza = 2, Predkosc = 13, Ucieka = 20,
		Napis = { "THE GOLDEN CORN RAN AWAY!", "Nobody can digest it. Catch it!" }, Zadanie = "Catch the golden corn" },
	{ pokoj = 23, stoj = p(940, -414, 78), zator = p(984, -414, 78), typ = "final", Ile = 100, NaGracza = 0, Naraz = 2, Odstep = 3, Znika = 9,
		NaSekunde = 0.75, NaBabelek = 3,
		Napis = { "THE LAST DOOR IS CLOSED!", "Survive until there is enough gas. Pop bubbles to go faster" }, Zadanie = "Build up the gas" },
}
Dane.BONUS = 0.25 -- najwyzej taka czesc zadania odpada za duza kupe
for _, e in Dane.PRZYSTANKI do
	e.s = Dane.najblizej(e.stoj)
	e.sZator = Dane.najblizej(e.zator)
end

----------------------------------------------------------------- wrogowie: poziom 3, czasem 4, i nowy wirus jelitowy

Dane.WIRUSY = {
	["3"] = { HP = 60, Obrazenia = 8, Predkosc = 14.5, Skok = 25, Srednica = 4.6, Zasieg = 6.2, Przerwa = 1.8 },
	["4"] = { HP = 85, Obrazenia = 10, Predkosc = 14.5, Skok = 25, Srednica = 5.4, Zasieg = 6.6, Przerwa = 2 },
	jelitowy = { HP = 60, Obrazenia = 0, Predkosc = 11, Srednica = 4.8, Zasieg = 26, Przerwa = 4.5 },
}
Dane.GAZ = { CzasLotu = 1, R = 4.2, Boli = 5, Chmura = 4, ChmuraBoli = 1.5 } -- jelitowy rzuca smrodliwym gazem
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
	bak = { Trwa = 12, Co = 3.2, Sila = 30, Dmucha = 1.2, Napis = { "THE HUMAN FARTED!", "Hold on, the wind is strong" } },
	skurcz = { Trwa = 10, Co = 2.4, Wyrzut = 60, Napis = { "THE INTESTINE IS SQUEEZING!", "Everybody hops" } },
	fasola = { Trwa = 14, Co = 1.6, Czas = 1.4, Skala = 1.3, R = 4, Boli = 7, Rozrzut = 14, Celnie = 0.3, Napis = { "BEANS FOR DINNER!", "Watch out, they fall from above" } },
	cola = { Trwa = 14, Co = 1.9, Czas = 1, R = 4, Boli = 5, Wyrzut = 75, Napis = { "THE HUMAN DRINKS COLA!", "Bubbles explode under your feet" } },
}

Dane.TEKST = {
	Start = { "WELCOME TO THE INTESTINES!", "Hop on the poop and ride it all the way to the exit", 5 },
	Start2 = { "HOW TO RIDE", "Steer left and right, eat the food, avoid the spiky stones", 5 },
	Bonk = { "BONK!", "A plug blocks the way" },
	Gotowe = { "THE POOP IS READY!", "Hop on! It leaves in %d seconds" },
	Rozbity = { "SMASH!", "The way is open" },
	Dogon = { "CATCH UP!", "Your friends are here" },
	Final = { "HOLD ON TIGHT!", "The human is running to the bathroom..." },
	Koniec = { "YOU MADE IT OUT!", "That was the fastest poop in history", 6 },
	Skurcz = "SQUEEZE! JUMP WHEN THE RINGS MEET",
}

return Dane
