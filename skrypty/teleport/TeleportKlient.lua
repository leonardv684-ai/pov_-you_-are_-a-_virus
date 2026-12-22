-- ServerScriptService.TeleportSerwer.TeleportGui.TeleportKlient (LocalScript)
-- Okno "TELEPORT TO LEVELS". Serwer wklada je do PlayerGui tylko wlascicielowi gry (TeleportSerwer).
local gui = script.Parent
local zdarzenie = gui:WaitForChild("Teleport")

-- bez klucza: level jeszcze nie istnieje, przycisk jest szary
local LISTA = {
	{ klucz = "usta", napis = "MOUTH", kolor = Color3.fromRGB(225, 95, 120) },
	{ klucz = "krwiobieg", napis = "BLOODSTREAM", kolor = Color3.fromRGB(200, 45, 50) },
	{ klucz = "nos", napis = "NOSE", kolor = Color3.fromRGB(205, 150, 20) },
	{ klucz = "pluco1", napis = "LUNGS", kolor = Color3.fromRGB(45, 140, 195) },
	{ klucz = "pluco2", napis = "SMOKER'S LUNG", kolor = Color3.fromRGB(85, 95, 115) },
	{ klucz = "przelyk", napis = "WAY TO STOMACH", kolor = Color3.fromRGB(205, 115, 40) },
	{ klucz = "brzuch", napis = "STOMACH", kolor = Color3.fromRGB(150, 165, 35) },
	{ klucz = "oczy", napis = "EYES", kolor = Color3.fromRGB(60, 130, 200) },
	{ klucz = "jelita", napis = "INTESTINES", kolor = Color3.fromRGB(215, 105, 140) },
	{ napis = "LIVER (NOT BUILT YET)", kolor = Color3.fromRGB(60, 50, 55) },
}

local ramka = Instance.new("Frame")
ramka.Name = "Okno"
ramka.AnchorPoint = Vector2.new(1, 0.5)
ramka.Position = UDim2.new(1, -12, 0.4, 0) -- po prawej, bo po lewej jest przepis w brzuchu
ramka.Size = UDim2.fromOffset(210, 0)
ramka.AutomaticSize = Enum.AutomaticSize.Y
ramka.BackgroundTransparency = 1
ramka.Parent = gui
local uklad = Instance.new("UIListLayout")
uklad.Padding = UDim.new(0, 5)
uklad.SortOrder = Enum.SortOrder.LayoutOrder
uklad.Parent = ramka

-- na niskim ekranie telefonu cale okno sie zmniejsza
local skala = Instance.new("UIScale")
skala.Parent = ramka
local function dopasuj()
	skala.Scale = math.clamp(gui.AbsoluteSize.Y / 640, 0.5, 1)
end
dopasuj()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(dopasuj)

local function przycisk(napis, kolor, kolejnosc)
	local p = Instance.new("TextButton")
	p.Name = napis
	p.LayoutOrder = kolejnosc
	p.Size = UDim2.new(1, 0, 0, 36)
	p.BackgroundColor3 = kolor
	p.Font = Enum.Font.FredokaOne
	p.Text = napis
	p.TextColor3 = Color3.new(1, 1, 1)
	p.TextSize = 17
	local rogi = Instance.new("UICorner")
	rogi.CornerRadius = UDim.new(0, 10)
	rogi.Parent = p
	p.Parent = ramka
	return p
end

local tytul = przycisk("TELEPORT TO LEVELS", Color3.fromRGB(70, 150, 45), 0)
local srodek = {}
local function pokaz(otwarte)
	for _, p in srodek do p.Visible = otwarte end
end
tytul.Activated:Connect(function() pokaz(not srodek[1].Visible) end)

for i, level in LISTA do
	local p = przycisk(level.napis, level.kolor, i)
	table.insert(srodek, p)
	if level.klucz then
		p.Activated:Connect(function()
			pokaz(false)
			zdarzenie:FireServer("Idz", level.klucz)
		end)
	else
		p.Active = false
		p.AutoButtonColor = false
		p.TextTransparency = 0.5
	end
end

-- okno zostaje otwarte, zeby mozna bylo pominac kilka leveli pod rzad
local pominEtap = przycisk("SKIP ROOM / PHASE >", Color3.fromRGB(165, 95, 215), #LISTA + 1) -- pokoj, faza w nosie albo etap w ustach
table.insert(srodek, pominEtap)
pominEtap.Activated:Connect(function() zdarzenie:FireServer("PominEtap") end)
local pomin = przycisk("SKIP THIS LEVEL >>", Color3.fromRGB(130, 70, 190), #LISTA + 2)
table.insert(srodek, pomin)
pomin.Activated:Connect(function() zdarzenie:FireServer("Pomin") end)

pokaz(false)
