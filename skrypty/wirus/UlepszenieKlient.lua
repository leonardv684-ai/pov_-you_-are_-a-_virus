-- StarterPlayer.StarterPlayerScripts.UlepszenieKlient (LocalScript)
-- Napis, gdy wirus po nosie zmienia sie w brazowego i dostaje +10% HP (atrybut gracza PrzeszedlNos).
-- Napis o ulepszeniu w brzuchu pokazuje BrzuchSerwer.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CZAS = 5 -- tyle sekund widac caly napis
local gracz = Players.LocalPlayer

local function linia(rodzic, tekst, kolor, wysokosc, y, maks)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, wysokosc)
	l.Position = UDim2.fromScale(0, y)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = tekst
	l.TextColor3 = kolor
	l.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maks
	limit.Parent = l
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 3
	obrys.Color = Color3.fromRGB(60, 25, 5)
	obrys.Parent = l
	l.Parent = rodzic
end

local function pokaz()
	local gui = Instance.new("ScreenGui")
	gui.Name = "UlepszenieGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20

	local ramka = Instance.new("CanvasGroup")
	ramka.AnchorPoint = Vector2.new(0.5, 0.5)
	ramka.Position = UDim2.fromScale(0.5, 0.27)
	ramka.Size = UDim2.fromScale(0.8, 0.24)
	ramka.BackgroundTransparency = 1
	ramka.GroupTransparency = 1
	ramka.Parent = gui
	local skala = Instance.new("UIScale")
	skala.Scale = 0.6
	skala.Parent = ramka

	linia(ramka, "YOUR VIRUS GOT AN UPGRADE!", Color3.fromRGB(255, 170, 50), 0.52, 0.02, 80)
	linia(ramka, "+10% HEALTH", Color3.fromRGB(150, 255, 100), 0.38, 0.58, 56)
	gui.Parent = gracz:WaitForChild("PlayerGui")

	TweenService:Create(ramka, TweenInfo.new(0.3), { GroupTransparency = 0 }):Play()
	TweenService:Create(skala, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.wait(0.3 + CZAS)
	TweenService:Create(ramka, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
	task.wait(0.4)
	gui:Destroy()
end

gracz:GetAttributeChangedSignal("PrzeszedlNos"):Connect(function()
	if gracz:GetAttribute("PrzeszedlNos") then pokaz() end
end)
