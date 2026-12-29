-- StarterPlayer.StarterPlayerScripts.ObszaryKlient (LocalScript)
-- Napis z nazwa miejsca: na starcie zadanie (znajdz skrobak), po jego
-- znalezieniu nastepne zadanie (zdrap kamien), a przy pierwszym wejsciu
-- do nowego obszaru "NEW AREA UNLOCKED!". Kazdy napis raz na wejscie do gry.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local Oczy = require(ReplicatedStorage:WaitForChild("OczyDane"))
local gracz = Players.LocalPlayer

local CZAS = 3.5 -- tyle sekund napis stoi na ekranie
local CO_ILE = 0.2 -- co tyle sekund sprawdzamy, gdzie jest gracz
local CZAS_ZADANIA = 6 -- zadanie ma wiecej tekstu
local NOWY = "NEW AREA UNLOCKED!"

local OBSZARY = {
	usta = { nazwa = "THE MOUTH", kolor = Color3.fromRGB(255, 150, 165) },
	krwiobieg = { nazwa = "THE BLOODSTREAM", kolor = Color3.fromRGB(255, 80, 80),
		dopisek = "GO AGAINST THE FLOW TO REACH THE NOSE" },
	nos = { nazwa = "THE NOSE", kolor = Color3.fromRGB(255, 225, 90) },
	pluca = { nazwa = "THE LUNGS", kolor = Color3.fromRGB(130, 215, 255) },
	brzuch = { nazwa = "THE STOMACH", kolor = Color3.fromRGB(215, 240, 80) },
	oczy = { nazwa = "THE EYES", kolor = Color3.fromRGB(120, 200, 255) },
	jelita = { nazwa = "THE INTESTINES", kolor = Color3.fromRGB(255, 165, 200) },
}

-- wnetrze obu pluc (Workspace.Pluca), bez rur z gardla
local PLUCA_MIN, PLUCA_MAX = Vector3.new(-180, -217, -10), Vector3.new(-89, -98, 183)

-- W ktorym obszarze jest punkt. nil = usta albo przejscie miedzy obszarami.
local function obszar(p, wNosie)
	if wNosie then return "nos" end -- atrybut WNosie ustawia NosWalkaSerwer
	if Oczy.wOczach(p) then return "oczy" end
	if p:Max(PLUCA_MIN) == p and p:Min(PLUCA_MAX) == p then return "pluca" end
	if Pluca.brzuch(p) then return "brzuch" end
	if Pluca.JELITA.pokoj(p) then return "jelita" end
	local s, odl = Krew.Najblizszy(p)
	-- rynna to otwarty poczatek i koniec trasy: krwiobieg zaczyna sie w zamknietym naczyniu
	if Krew.Strefa(s) ~= "rynna" and odl < Krew.Promien(s) + 1 then return "krwiobieg" end
	return nil
end

local ZADANIE_KOLOR = Color3.fromRGB(120, 255, 235)
local SZUKAJ = { naglowek = "THE MOUTH", nazwa = "FIND THE DENTAL SCRAPER", kolor = ZADANIE_KOLOR,
	dopisek = "WHILE THE TINY GOOD BACTERIA TRY TO HUNT YOU" }
local ZDRAP = { naglowek = "YOU FOUND THE DENTAL SCRAPER!", nazwa = "SCRAPE OFF THE TARTAR", kolor = ZADANIE_KOLOR,
	dopisek = "IT BLOCKS THE WAY TO THE BLOODSTREAM" }
local JEZYK = { naglowek = "YOU GOT THE TOOTHPICK!", nazwa = "RAISE THE TONGUE", kolor = ZADANIE_KOLOR,
	dopisek = "GO BACK TO THE MOUTH AND HOLD THE TOOTHPICK NEXT TO THE TONGUE" }

----------------------------------------------------------------- napis

local gui = Instance.new("ScreenGui")
gui.Name = "ObszaryGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Enabled = false

-- ponizej srodka ekranu, bo u gory sa napisy faz walki w nosie
local ramka = Instance.new("Frame")
ramka.Name = "Napis"
ramka.AnchorPoint = Vector2.new(0.5, 0.5)
ramka.Position = UDim2.fromScale(0.5, 0.7)
ramka.Size = UDim2.fromScale(0.8, 0.2)
ramka.BackgroundTransparency = 1
ramka.Parent = gui
local skala = Instance.new("UIScale")
skala.Parent = ramka

local function linia(nazwa, y, wysokosc, maks)
	local l = Instance.new("TextLabel")
	l.Name = nazwa
	l.Position = UDim2.fromScale(0, y)
	l.Size = UDim2.fromScale(1, wysokosc)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maks
	limit.Parent = l
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 3
	obrys.Color = Color3.fromRGB(60, 5, 15)
	obrys.Parent = l
	l.Parent = ramka
	return l, obrys
end
local gora, goraObrys = linia("Naglowek", 0, 0.32, 34)
local dol, dolObrys = linia("Nazwa", 0.34, 0.66, 84)
local pod, podObrys = linia("Dopisek", 1.02, 0.28, 30)
gui.Parent = gracz:WaitForChild("PlayerGui")

local function przezroczystosc(cel, czas)
	local info = TweenInfo.new(czas)
	for _, l in { gora, dol, pod } do TweenService:Create(l, info, { TextTransparency = cel }):Play() end
	for _, o in { goraObrys, dolObrys, podObrys } do TweenService:Create(o, info, { Transparency = cel }):Play() end
end

local numer = 0
local function pokaz(naglowek, o)
	numer += 1
	local moj = numer
	gora.Text = o.naglowek or naglowek
	pod.Text = o.dopisek or ""
	dol.Text = o.nazwa
	dol.TextColor3 = o.kolor
	for _, l in { gora, dol, pod } do l.TextTransparency = 1 end
	for _, ob in { goraObrys, dolObrys, podObrys } do ob.Transparency = 1 end
	skala.Scale = 0.6
	gui.Enabled = true
	przezroczystosc(0, 0.3)
	TweenService:Create(skala, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.wait(if o.dopisek then CZAS_ZADANIA else CZAS)
	if moj ~= numer then return end -- w tym czasie wszedl nastepny napis
	przezroczystosc(1, 0.5)
	task.wait(0.5)
	if moj == numer then gui.Enabled = false end
end

----------------------------------------------------------------- start i wykrywanie

local function mojRoot()
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and postac:FindFirstChild("HumanoidRootPart") or nil
end

-- pierwszy napis dopiero, gdy gra sie zaladowala i gracz stoi w ustach
while gracz.Presence ~= Enum.PlayerPresence.Connected or not mojRoot() do task.wait(CO_ILE) end
task.wait(0.5)
local kamien = workspace:WaitForChild("KamienNazebny")
-- kto dolacza pozniej, moze trafic na juz zdrapany kamien: wtedy nie ma czego szukac
local maZadanie = not kamien:GetAttribute("Zdjety")
if maZadanie then task.spawn(pokaz, nil, SZUKAJ) else task.spawn(pokaz, "YOU START HERE", OBSZARY.usta) end

local function maWykalaczke()
	local postac, plecak = gracz.Character, gracz:FindFirstChildOfClass("Backpack")
	return (postac and postac:FindFirstChild("Toothpick")) or (plecak and plecak:FindFirstChild("Toothpick"))
end

local odkryte = {}
local zJezykiem = false
while true do
	local root = mojRoot()
	local gdzie = root and obszar(root.Position, gracz:GetAttribute("WNosie") == true)
	if gdzie and not odkryte[gdzie] then
		odkryte[gdzie] = true
		task.spawn(pokaz, NOWY, OBSZARY[gdzie])
	end
	-- ZnalazlSkrobak ustawia SkrobakBakterieSerwer
	if maZadanie and gracz:GetAttribute("ZnalazlSkrobak") then
		maZadanie = false
		if root and not gdzie and not kamien:GetAttribute("Zdjety") then task.spawn(pokaz, nil, ZDRAP) end
	end
	-- po nosie: co zrobic z wykalaczka. Kto byl juz w plucach, ten to wie
	if not zJezykiem and maWykalaczke() then
		zJezykiem = true
		if not odkryte.pluca then task.spawn(pokaz, nil, JEZYK) end
	end
	task.wait(CO_ILE)
end
