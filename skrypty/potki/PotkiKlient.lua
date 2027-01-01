-- StarterPlayer.StarterPlayerScripts.PotkiKlient (LocalScript)
-- Kreci ikonka w srodku potki (na ziemi i w rece) i unosi ja gora-dol.
-- W prawym dolnym rogu pokazuje, ile zostalo mocy, a w ostatniej minucie eventu z panelu admina takze, ile sekund zostalo do jego konca.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local PotkiAnimacja = require(script.Parent:WaitForChild("PotkiAnimacja"))
local gracz = Players.LocalPlayer

local OBROT = math.rad(110) -- na sekunde
local WYSOKOSC = 0.2 -- o ile ikonka idzie w gore i w dol
local OKRES = 2.4 -- sekundy na jeden ruch gora-dol
local ZASIEG = 70 -- dalej nie animujemy (150 ruszalo tez potki schowane za scianami, 0,5 ms w kazdej klatce)

local KOLORY = {
	Speed = Color3.fromRGB(255, 205, 40),
	Jump = Color3.fromRGB(30, 170, 255),
}

local gui = Instance.new("ScreenGui")
gui.Name = "PotkiGui"
gui.ResetOnSpawn = false
gui.Parent = gracz:WaitForChild("PlayerGui")
local lista = Instance.new("Frame")
lista.BackgroundTransparency = 1
lista.AnchorPoint = Vector2.new(1, 1)
lista.Size = UDim2.fromOffset(300, 110)
lista.Parent = gui
-- na telefonie w tym rogu jest przycisk skoku, wiec licznik stoi nad nim
local function ustawRog()
	local dotyk = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	lista.Position = UDim2.new(1, -20, 1, dotyk and -190 or -20)
end
ustawRog()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ustawRog)
local uklad = Instance.new("UIListLayout")
uklad.VerticalAlignment = Enum.VerticalAlignment.Bottom
uklad.Padding = UDim.new(0, 4)
uklad.Parent = lista

local function nowyNapis(moc, kolor)
	local napis = Instance.new("TextLabel")
	napis.Name = moc
	napis.Size = UDim2.new(1, 0, 0, 30)
	napis.BackgroundTransparency = 1
	napis.Font = Enum.Font.FredokaOne
	napis.TextSize = 24
	napis.TextXAlignment = Enum.TextXAlignment.Right
	napis.TextColor3 = kolor
	napis.Visible = false
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Parent = napis
	napis.Parent = lista
	return napis
end

local napisy = {}
for moc, kolor in KOLORY do napisy[moc] = nowyNapis(moc, kolor) end
local napisOdmowy = nowyNapis("Odmowa", Color3.fromRGB(255, 45, 60))
local napisEventu = nowyNapis("Event", Color3.fromRGB(255, 255, 255))
local ODLICZANIE = 60 -- od ilu sekund widac koniec eventu

local function ruchIkony(t, faza, skala)
	local y = math.sin(t * 2 * math.pi / OKRES + faza) * WYSOKOSC * skala
	return CFrame.new(0, y, 0) * CFrame.Angles(0, t * OBROT + faza, 0)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local kamera = workspace.CurrentCamera.CFrame.Position
	local naZiemi = CollectionService:GetTagged("Potka")
	for _, potka in CollectionService:GetTagged("PotkaLezaca") do table.insert(naZiemi, potka) end -- upuszczone przez graczy
	for _, potka in naZiemi do
		local szklo = potka.PrimaryPart
		local ikona = potka:FindFirstChild("Ikona")
		if szklo and ikona and potka:IsDescendantOf(workspace) and (szklo.Position - kamera).Magnitude < ZASIEG then
			local srodek = potka:GetPivot()
			local skala = szklo.Size.X / 2.2 -- potki wyzszego poziomu sa wieksze, a upuszczone mniejsze
			ikona:PivotTo(srodek * ruchIkony(t, srodek.X, skala)) -- X: sasiednie potki nie ruszaja sie identycznie
			for _, czesc in potka:GetChildren() do
				if czesc.Name == "Babelek" then
					czesc.CFrame = srodek * PotkiAnimacja.babelek(czesc:GetAttribute("Nr"), t + srodek.X, skala)
				elseif czesc.Name == "Orbita" then
					czesc.CFrame = srodek * PotkiAnimacja.orbita(czesc, t, skala)
				end
			end
		end
	end
	for _, tool in CollectionService:GetTagged("PotkaWRece") do
		-- niewidzialny admin: animacja picia odslonilaby jego potke u innych graczy
		if tool.Parent and tool.Parent ~= gracz.Character and tool.Parent:GetAttribute("AdminInvisible") then continue end
		local szklo = tool:IsDescendantOf(workspace) and tool:FindFirstChild("Szklo")
		if szklo and (szklo.Position - kamera).Magnitude < ZASIEG then
			local start = tool:GetAttribute("Pije") -- ustawia serwer w chwili klikniecia
			local odKlikniecia = start and math.max(0, workspace:GetServerTimeNow() - start)
			PotkiAnimacja.ustaw(tool, odKlikniecia, ruchIkony(t, 0, szklo.Size.X / 2.2))
		end
	end
	PotkiAnimacja.sprzataj()

	local postac = gracz.Character
	local teraz = workspace:GetServerTimeNow()
	local adminEvent = ReplicatedStorage:FindFirstChild("AdminEvent") -- AdminService wpisuje tu, kiedy konczy sie kazdy event na czas
	local doKonca = math.huge
	for _, koniec in adminEvent and adminEvent:GetAttributes() or {} do
		if koniec > teraz then doKonca = math.min(doKonca, koniec - teraz) end
	end
	napisEventu.Visible = doKonca <= ODLICZANIE
	if napisEventu.Visible then napisEventu.Text = ("Event ends in %ds"):format(math.ceil(doKonca)) end
	local odmowa = postac and postac:GetAttribute("PotkaOdmowaCzas") -- serwer: tej potki nie da sie teraz wypic
	napisOdmowy.Visible = odmowa ~= nil and teraz - odmowa < 1.5
	if napisOdmowy.Visible then napisOdmowy.Text = postac:GetAttribute("PotkaOdmowa") or "" end
	for moc, napis in napisy do
		local koniec = postac and postac:GetAttribute("Potka" .. moc)
		local zostalo = koniec and koniec - teraz or 0
		napis.Visible = zostalo > 0
		if zostalo > 0 then
			napis.Text = ("%s +%d%%  %ds"):format(moc, postac:GetAttribute("Potka" .. moc .. "Procent") or 0, math.ceil(zostalo))
		end
	end
end)
