-- StarterPlayer.StarterPlayerScripts.PotkiKlient (LocalScript)
-- Kreci ikonka w srodku potki (na ziemi i w rece) i unosi ja gora-dol.
-- W prawym dolnym rogu pokazuje, ile zostalo mocy.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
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

local function ruchIkony(t, faza, skala)
	local y = math.sin(t * 2 * math.pi / OKRES + faza) * WYSOKOSC * skala
	return CFrame.new(0, y, 0) * CFrame.Angles(0, t * OBROT + faza, 0)
end

-- Ruchome czesci kazdej potki zapamietane raz, zeby nie szukac ich co klatke.
-- Przy streamingu czesci dochodza i znikaja, wtedy lista robi sie od nowa.
local pamiec = {} -- [potka] = { ikona = { {czesc, polozenie wzgledem ikony} }, babelki = { {czesc, nr} }, orbity = { czesc } }
-- Polozenie czesci w ikonie liczymy tylko raz, od pozycji ikony sprzed animacji: pozniej czesci sa juz przesuniete.
local wIkonie = {} -- [potka] = { pivot = pozycja ikony na poczatku, [czesc] = polozenie }
local function ruchome(potka)
	local r = pamiec[potka]
	if r then return r end
	r = { ikona = {}, babelki = {}, orbity = {} }
	local ikona = potka:FindFirstChild("Ikona")
	if ikona then
		local polozenia = wIkonie[potka]
		if not polozenia then
			polozenia = { pivot = ikona:GetPivot() }
			wIkonie[potka] = polozenia
		end
		for _, czesc in ikona:GetDescendants() do
			if czesc:IsA("BasePart") then
				polozenia[czesc] = polozenia[czesc] or polozenia.pivot:ToObjectSpace(czesc.CFrame)
				table.insert(r.ikona, { czesc, polozenia[czesc] })
			end
		end
	end
	for _, czesc in potka:GetChildren() do
		if czesc.Name == "Babelek" then
			table.insert(r.babelki, { czesc, czesc:GetAttribute("Nr") })
		elseif czesc.Name == "Orbita" then
			table.insert(r.orbity, czesc)
		end
	end
	pamiec[potka] = r
	return r
end
local pilnowane = {}
local function pilnuj(potka)
	if pilnowane[potka] then return end -- ta sama potka wraca po streamingu
	pilnowane[potka] = true
	potka.Destroying:Connect(function() pilnowane[potka], pamiec[potka], wIkonie[potka] = nil, nil, nil end)
	local function odNowa() pamiec[potka] = nil end
	potka.DescendantAdded:Connect(odNowa)
	potka.DescendantRemoving:Connect(function() task.defer(odNowa) end) -- po usunieciu, nie przed
end
for _, tag in { "Potka", "PotkaLezaca" } do
	for _, potka in CollectionService:GetTagged(tag) do pilnuj(potka) end
	CollectionService:GetInstanceAddedSignal(tag):Connect(pilnuj)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(potka) pamiec[potka] = nil end)
end

local czesci, miejsca = {}, {} -- wszystko przesuwamy jednym zbiorczym ruchem

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	table.clear(czesci)
	table.clear(miejsca)
	local kamera = workspace.CurrentCamera.CFrame.Position
	local naZiemi = CollectionService:GetTagged("Potka")
	for _, potka in CollectionService:GetTagged("PotkaLezaca") do table.insert(naZiemi, potka) end -- upuszczone przez graczy
	for _, potka in naZiemi do
		local szklo = potka.PrimaryPart
		if szklo and potka:IsDescendantOf(workspace) and (szklo.Position - kamera).Magnitude < ZASIEG then
			local srodek = potka:GetPivot()
			local skala = szklo.Size.X / 2.2 -- potki wyzszego poziomu sa wieksze, a upuszczone mniejsze
			local r = ruchome(potka)
			local ikona = srodek * ruchIkony(t, srodek.X, skala) -- X: sasiednie potki nie ruszaja sie identycznie
			for _, d in r.ikona do
				table.insert(czesci, d[1])
				table.insert(miejsca, ikona * d[2])
			end
			for _, d in r.babelki do
				table.insert(czesci, d[1])
				table.insert(miejsca, srodek * PotkiAnimacja.babelek(d[2], t + srodek.X, skala))
			end
			for _, czesc in r.orbity do
				table.insert(czesci, czesc)
				table.insert(miejsca, srodek * PotkiAnimacja.orbita(czesc, t, skala))
			end
		end
	end
	if #czesci > 0 then workspace:BulkMoveTo(czesci, miejsca, Enum.BulkMoveMode.FireCFrameChanged) end
	for _, tool in CollectionService:GetTagged("PotkaWRece") do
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
