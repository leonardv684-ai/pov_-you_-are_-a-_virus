-- Uruchamia sie recznie w Studio (Edit). Stawia od nowa ReplicatedStorage.Bandage: rolka bandaza z materialu,
-- zwoje i czerwony krzyz na bokach, etykieta BANDAGE z przodu i z tylu, luzny koniec zwisa.
-- Wirus nie ma dloni, wiec rolka trzyma sie HumanoidRootPart spoina Weld (Part1 wpisuje UpuszczanieSerwer przy podnoszeniu).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local stary = ReplicatedStorage:FindFirstChild("Bandage")
if stary then stary:Destroy() end

local rgb = Color3.fromRGB
local BIALY, CIEN, CZERWONY, SZEW = rgb(250, 246, 236), rgb(214, 203, 184), rgb(220, 30, 42), rgb(150, 200, 215)
local W_LAPCE = CFrame.new(2.8, 0.2, -1.3) * CFrame.Angles(0, math.rad(-20), 0) -- obok gracza, napisem do kamery
local R, SZER = 0.9, 1.5 -- promien i szerokosc rolki

local tool = Instance.new("Tool")
tool.Name = "Bandage"
tool.ToolTip = "Hold E next to a dead player"
tool.RequiresHandle, tool.CanBeDropped = false, false

local rolka
local function czesc(nazwa, ksztalt, rozmiar, kolor, material, gdzie)
	local c = Instance.new("Part")
	c.Name, c.Shape, c.Size, c.Color, c.Material = nazwa, ksztalt, rozmiar, kolor, material
	c.TopSurface, c.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	c.CanCollide, c.CanTouch, c.CanQuery, c.Massless = false, false, false, true
	c.Parent = tool
	if gdzie then
		c.CFrame = rolka.CFrame * gdzie
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = rolka, c, gdzie
		w.Parent = c
	end
	return c
end
local WALEC, BLOK = Enum.PartType.Cylinder, Enum.PartType.Block
local TKANINA, GLADKI = Enum.Material.Fabric, Enum.Material.SmoothPlastic

-- os walca to X
rolka = czesc("Handle", WALEC, Vector3.new(SZER, R * 2, R * 2), BIALY, TKANINA)
for _, bok in { -1, 1 } do
	czesc("Szew", WALEC, Vector3.new(0.07, R * 2 + 0.03, R * 2 + 0.03), SZEW, TKANINA, CFrame.new(bok * (SZER / 2 - 0.16), 0, 0))
	-- zwoje: coraz mniejsze kola, na zmiane ciemne i jasne
	for i, r in { 0.82, 0.74, 0.66, 0.58 } do
		czesc("Zwoj", WALEC, Vector3.new(0.02, r * 2, r * 2), if i % 2 == 1 then CIEN else BIALY, TKANINA, CFrame.new(bok * (SZER / 2 + i * 0.012), 0, 0))
	end
	local x = bok * (SZER / 2 + 0.07)
	czesc("Krzyz", BLOK, Vector3.new(0.06, 0.96, 0.32), CZERWONY, GLADKI, CFrame.new(x, 0, 0))
	czesc("Krzyz", BLOK, Vector3.new(0.059, 0.32, 0.96), CZERWONY, GLADKI, CFrame.new(x, 0, 0))
end

-- etykieta z przodu (-Z) i z tylu (+Z): czerwona ramka, krzyz i napis
for _, strona in { -1, 1 } do
	local e = czesc("Etykieta", BLOK, Vector3.new(1.4, 0.74, 0.05), BIALY, GLADKI, CFrame.new(0, 0.12, strona * (R + 0.01)))
	local gui = Instance.new("SurfaceGui")
	gui.Face = if strona == 1 then Enum.NormalId.Back else Enum.NormalId.Front
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 150
	gui.LightInfluence = 0.6
	local tlo = Instance.new("Frame")
	tlo.Size, tlo.BackgroundColor3, tlo.BorderSizePixel = UDim2.fromScale(1, 1), CZERWONY, 0
	tlo.Parent = gui
	local srodek = Instance.new("Frame")
	srodek.AnchorPoint, srodek.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	srodek.Size, srodek.BackgroundColor3, srodek.BorderSizePixel = UDim2.new(1, -12, 1, -12), BIALY, 0
	srodek.Parent = tlo
	for _, ramie in { Vector2.new(40, 14), Vector2.new(14, 40) } do
		local k = Instance.new("Frame")
		k.AnchorPoint, k.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.27)
		k.Size, k.BackgroundColor3, k.BorderSizePixel = UDim2.fromOffset(ramie.X, ramie.Y), CZERWONY, 0
		k.Parent = srodek
	end
	local napis = Instance.new("TextLabel")
	napis.AnchorPoint, napis.Position = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.97)
	napis.Size, napis.BackgroundTransparency = UDim2.fromScale(0.92, 0.48), 1
	napis.Font, napis.Text, napis.TextColor3, napis.TextScaled = Enum.Font.FredokaOne, "BANDAGE", CZERWONY, true
	napis.Parent = srodek
	gui.Parent = e
end

-- luzny koniec schodzi z tylu rolki i lekko sie zawija
local punkt, kat = CFrame.new(0, -0.2, R + 0.02), 0
for i, odgiecie in { 4, 10, 16, 20, 22 } do
	kat += math.rad(odgiecie)
	local kawalek = punkt * CFrame.Angles(-kat, 0, 0) * CFrame.new(0, -0.17, 0)
	czesc("Koniec", BLOK, Vector3.new(SZER - 0.02, 0.38, 0.05), if i == 5 then CIEN else BIALY, TKANINA, kawalek)
	for _, bok in { -1, 1 } do
		czesc("Szew", BLOK, Vector3.new(0.07, 0.38, 0.06), SZEW, TKANINA, kawalek * CFrame.new(bok * (SZER / 2 - 0.16), 0, 0))
	end
	punkt = CFrame.new((punkt * CFrame.Angles(-kat, 0, 0) * CFrame.new(0, -0.34, 0)).Position)
end

local uchwyt = Instance.new("Weld")
uchwyt.Name, uchwyt.Part0, uchwyt.C1 = "Weld", rolka, W_LAPCE
uchwyt.Parent = rolka

tool.Parent = ReplicatedStorage
