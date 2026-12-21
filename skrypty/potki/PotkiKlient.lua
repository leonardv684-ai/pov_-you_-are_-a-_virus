-- StarterPlayer.StarterPlayerScripts.PotkiKlient (LocalScript)
-- Kreci ikonka w srodku potki i unosi ja gora-dol. Pokazuje tez, ile zostalo mocy.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local gracz = Players.LocalPlayer

local OBROT = math.rad(110) -- na sekunde
local WYSOKOSC = 0.2 -- o ile ikonka idzie w gore i w dol
local OKRES = 2.4 -- sekundy na jeden ruch gora-dol
local ZASIEG = 150 -- dalej nie animujemy

local KOLORY = {
	Speed = Color3.fromRGB(255, 205, 40),
	Jump = Color3.fromRGB(30, 170, 255),
	Health = Color3.fromRGB(255, 45, 60),
}

local gui = Instance.new("ScreenGui")
gui.Name = "PotkiGui"
gui.ResetOnSpawn = false
gui.Parent = gracz:WaitForChild("PlayerGui")
local lista = Instance.new("Frame")
lista.BackgroundTransparency = 1
lista.AnchorPoint = Vector2.new(0.5, 1)
lista.Position = UDim2.new(0.5, 0, 1, -90)
lista.Size = UDim2.fromOffset(220, 110)
lista.Parent = gui
local uklad = Instance.new("UIListLayout")
uklad.VerticalAlignment = Enum.VerticalAlignment.Bottom
uklad.Padding = UDim.new(0, 4)
uklad.Parent = lista

local napisy = {}
for moc, kolor in KOLORY do
	local napis = Instance.new("TextLabel")
	napis.Name = moc
	napis.Size = UDim2.new(1, 0, 0, 30)
	napis.BackgroundTransparency = 1
	napis.Font = Enum.Font.FredokaOne
	napis.TextSize = 24
	napis.TextColor3 = kolor
	napis.Visible = false
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Parent = napis
	napis.Parent = lista
	napisy[moc] = napis
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local kamera = workspace.CurrentCamera.CFrame.Position
	for _, potka in CollectionService:GetTagged("Potka") do
		local szklo = potka.PrimaryPart
		local ikona = potka:FindFirstChild("Ikona")
		if szklo and ikona and potka:IsDescendantOf(workspace) and (szklo.Position - kamera).Magnitude < ZASIEG then
			local srodek = potka:GetPivot()
			local faza = srodek.X -- sasiednie potki nie ruszaja sie identycznie
			local y = math.sin(t * 2 * math.pi / OKRES + faza) * WYSOKOSC
			ikona:PivotTo(srodek * CFrame.new(0, y, 0) * CFrame.Angles(0, t * OBROT + faza, 0))
		end
	end

	local postac = gracz.Character
	local teraz = workspace:GetServerTimeNow()
	for moc, napis in napisy do
		local koniec = postac and postac:GetAttribute("Potka" .. moc)
		local zostalo = koniec and koniec - teraz or 0
		napis.Visible = zostalo > 0
		if zostalo > 0 then
			napis.Text = ("%s +%d%%  %ds"):format(moc, postac:GetAttribute("Potka" .. moc .. "Procent") or 0, math.ceil(zostalo))
		end
	end
end)
