-- StarterPlayer.StarterPlayerScripts.PotkiAnimacja (ModuleScript)
-- Ustawia potke trzymana przez wirusa. Podczas picia: korek wyskakuje, sloik sie przechyla,
-- a zawartosc i ikonka sa wsysane. Wszystko zalezy tylko od czasu t, wiec kazdy gracz widzi to samo.
-- Calosc trwa tyle, ile CZAS_PICIA w PotkiSerwer (2,1 s).
local M = {}

-- chwile w sekundach od klikniecia
local PODNIESIONA = 0.25
local WYSTRZAL = 0.55
local PRZECHYL_OD, PRZECHYL_DO = 0.75, 1.05
local KONIEC = 2.0

-- polozenia wzgledem HumanoidRootPart; sloik jest z boku, zeby gracz widzial go zza plecow
local OTWARCIE = CFrame.new(2.6, 0.7, -1)
local KIERUNEK = Vector3.new(0.65, 0.65, -0.4).Unit
local BOK = (-KIERUNEK):Cross(Vector3.zAxis).Unit
local PICIE = CFrame.fromMatrix(KIERUNEK * 2.6, BOK, -KIERUNEK) -- otworem do wirusa
local ILE_KROPLI = 9

local stany = {} -- [tool] = wyglad sprzed picia i krople

local function plynnie(od, do_, t)
	local x = math.clamp((t - od) / (do_ - od), 0, 1)
	return x * x * (3 - 2 * x)
end

-- Babelek plynie od dna do lustra wody i zaczyna od nowa. Wynik wzgledem srodka sloika.
-- skala: 1 na ziemi, mniej w rece
function M.babelek(nr, zegar, skala)
	local droga = (zegar * (0.3 + 0.15 * (nr * 0.71 % 1)) + nr * 0.618) % 1
	local y = -0.85 + 1.35 * droga
	local promien = math.min(0.45 + 0.3 * (nr * 0.37 % 1), math.sqrt(0.85 - y * y)) -- nie wychodzi poza kule
	local kat = nr * 2.4 + math.sin(zegar * 2 + nr) * 0.15
	return CFrame.new(Vector3.new(math.cos(kat) * promien, y, math.sin(kat) * promien) * skala)
end

-- Male wirusy krazace wokol potek poziomu 4 i 5. Atrybuty czesci: Kat (start), R, Y, Fala, Tempo.
function M.orbita(czesc, zegar, skala)
	local tempo = czesc:GetAttribute("Tempo")
	local start = czesc:GetAttribute("Kat")
	local y = czesc:GetAttribute("Y") + math.sin(zegar * 1.7 + start * 2) * czesc:GetAttribute("Fala")
	return CFrame.Angles(0, start + zegar * tempo, 0) * CFrame.new(czesc:GetAttribute("R") * skala, y * skala, 0)
end

local function zapamietaj(tool, szklo)
	local stan = { szklo = szklo, kolor = szklo.Color, przezr = szklo.Transparency, czesci = {}, krople = {}, grane = {} }
	for _, weld in szklo:GetChildren() do
		if weld:IsA("Weld") and weld.Part1 and weld.Part1 ~= szklo then
			stan.czesci[weld.Part1] = { rozmiar = weld.Part1.Size, przezr = weld.Part1.Transparency }
		end
	end
	stany[tool] = stan
	return stan
end

local function przywroc(tool)
	local stan = stany[tool]
	if not stan then return end
	stany[tool] = nil
	stan.szklo.Color, stan.szklo.Transparency = stan.kolor, stan.przezr
	for czesc, bylo in stan.czesci do czesc.Size, czesc.Transparency = bylo.rozmiar, bylo.przezr end
	for _, kropla in stan.krople do kropla:Destroy() end
end

-- gra kopia przy graczu, bo potka znika, zanim skonczy sie dzwiek
local function zagraj(stan, root, nazwa)
	if stan.grane[nazwa] then return end
	stan.grane[nazwa] = true
	local wzor = stan.szklo:FindFirstChild(nazwa)
	if not wzor then return end
	local dzwiek = wzor:Clone()
	dzwiek.Parent = root
	dzwiek:Play()
	task.delay(6, dzwiek.Destroy, dzwiek)
end

local function ustawKrople(stan, root, sloik, s, kolor, skala)
	for i = 1, ILE_KROPLI do
		local kropla = stan.krople[i]
		if not kropla then
			kropla = Instance.new("Part")
			kropla.Name = "KroplaPotki"
			kropla.Shape = Enum.PartType.Ball
			kropla.Material = Enum.Material.Neon
			kropla.Color = kolor
			kropla.Anchored, kropla.CastShadow = true, false
			kropla.CanCollide, kropla.CanTouch, kropla.CanQuery = false, false, false
			kropla.Parent = workspace
			stan.krople[i] = kropla
		end
		local droga = (s * 4 + i / ILE_KROPLI) % 1 -- od dna sloika do wnetrza wirusa
		local kat = droga * 7 + i * 2.4
		local promien = 0.58 * skala * (1 - droga)
		kropla.Size = Vector3.one * 0.47 * skala * (1 - 0.4 * droga)
		kropla.CFrame = root.CFrame * sloik * CFrame.new(math.cos(kat) * promien, (-0.82 + 3.18 * droga) * skala, math.sin(kat) * promien)
		kropla.Transparency = (s > 0 and s < 1) and 0 or 1
	end
end

-- t: sekundy od klikniecia albo nil, gdy gracz tylko trzyma potke; ruchIkony: krecenie i gora-dol
function M.ustaw(tool, t, ruchIkony)
	local szklo = tool:FindFirstChild("Szklo")
	local uchwyt = szklo and szklo:FindFirstChild("Uchwyt")
	local root = uchwyt and uchwyt.Part0
	if not (root and uchwyt:GetAttribute("Baza")) then return end
	if not t then przywroc(tool) end
	local stan = t and (stany[tool] or zapamietaj(tool, szklo))
	t = t or 0

	local os_ = szklo.PivotOffset
	local rozmiar = szklo.Size.X / 2.2 -- skala potki w rece (SKALA w PotkiSerwer)
	local korekY = CFrame.new(0, 1.27 * rozmiar, 0)
	local sloik = (uchwyt:GetAttribute("Baza") * os_)
		:Lerp(OTWARCIE, plynnie(0, PODNIESIONA, t))
		:Lerp(PICIE, plynnie(PRZECHYL_OD, PRZECHYL_DO, t))
	local s = math.clamp((t - PRZECHYL_DO) / (KONIEC - PRZECHYL_DO), 0, 1) -- postep siorbania
	if s > 0 and s < 1 then -- cztery lyki
		sloik *= CFrame.new(0, math.abs(math.sin(s * math.pi * 4)) * 0.25 * rozmiar, 0) * CFrame.Angles(0, 0, math.sin(s * 50) * 0.04)
	end
	uchwyt.C0 = sloik * os_:Inverse()

	local wessane = plynnie(0.45, 1, s)
	local lot = t - WYSTRZAL
	for _, weld in szklo:GetChildren() do
		local baza = weld ~= uchwyt and weld:IsA("Weld") and weld:GetAttribute("Baza")
		local czesc = baza and weld.Part1
		if not czesc then continue end
		local wSloiku = os_:Inverse() * baza
		if weld.Name == "IkonaWeld" then
			local skala = 1 - 0.9 * wessane
			if stan then czesc.Size = stan.czesci[czesc].rozmiar * skala end
			wSloiku = CFrame.new(0, 2.36 * rozmiar * wessane, 0) * ruchIkony * CFrame.new(wSloiku.Position * skala) * wSloiku.Rotation
		elseif stan and (czesc.Name == "Korek" or czesc.Name == "Wieczko") then
			if lot < 0 then -- luzowanie: korek sie kreci i lekko wychodzi
				local luz = plynnie(PODNIESIONA, WYSTRZAL, t)
				wSloiku = CFrame.new(0, 0.18 * rozmiar * luz, 0) * CFrame.Angles(0, 2.5 * luz, math.sin(t * 60) * 0.06 * luz) * wSloiku
			else -- wystrzal: leci lukiem w bok i znika
				local wzgledemGracza = OTWARCIE * CFrame.new(1.6 * lot, 0.18 * rozmiar + 6 * lot - 9 * lot * lot, -0.6 * lot)
					* korekY * CFrame.Angles(9 * lot, 2.5, -7 * lot) * korekY:Inverse() * wSloiku
				wSloiku = sloik:Inverse() * wzgledemGracza
				czesc.Transparency = plynnie(0.35, 0.75, lot)
			end
		end
		if czesc.Name == "Babelek" then
			wSloiku = M.babelek(czesc:GetAttribute("Nr"), os.clock(), rozmiar)
			if stan then czesc.Transparency = plynnie(PRZECHYL_OD, PRZECHYL_DO, t) end
		elseif czesc.Name == "Orbita" then -- przy siorbaniu wpada do otworu
			wSloiku = M.orbita(czesc, os.clock(), rozmiar):Lerp(CFrame.new(0, 2.18 * rozmiar, 0), wessane)
			if stan then czesc.Transparency = wessane end
		elseif stan and czesc.Name == "Woda" then -- przelewa sie do otworu i ubywa
			local pelna = stan.czesci[czesc]
			local ile = math.max((1 - s) ^ (1 / 3), 0.05) -- objetosc ubywa rowno
			czesc.Size = pelna.rozmiar * ile
			czesc.Transparency = s >= 1 and 1 or pelna.przezr
			-- woda obraca sie w kuli do otworu, a potem kurczy sie przy nim
			wSloiku = CFrame.new(0, rozmiar * (1 - ile), 0)
				* CFrame.Angles(0, 0, math.pi * plynnie(PRZECHYL_OD, PRZECHYL_DO, t))
				* CFrame.new(wSloiku.Position * ile) * wSloiku.Rotation
		end
		weld.C0 = os_ * wSloiku
	end

	if stan then
		szklo.Color = stan.kolor:Lerp(Color3.new(1, 1, 1), s)
		szklo.Transparency = stan.przezr + (0.88 - stan.przezr) * s
		if lot >= 0 then zagraj(stan, root, "Otwieranie") end
		if s > 0 then
			zagraj(stan, root, "Siorbanie")
			local korek = tool:FindFirstChild("Korek")
			ustawKrople(stan, root, sloik, s, korek and korek.Color or stan.kolor, rozmiar)
		end
	end
end

-- sprzata po potkach wypitych albo schowanych
function M.sprzataj()
	for tool in stany do
		if not tool:IsDescendantOf(workspace) then przywroc(tool) end
	end
end

return M
