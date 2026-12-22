-- StarterPlayer.StarterPlayerScripts.NosInstrukcja (LocalScript)
-- Karta przy pierwszym wejsciu do nosa: kto bedzie przeszkadzal i co trzeba zrobic.
-- Faza 1 czeka, az karta zniknie (NosWalkaDane.WSTEP). Kto dolaczy w trakcie walki, tez ja widzi.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Dane = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local stan = ReplicatedStorage:WaitForChild("NosWalkaStan")
local gracz = Players.LocalPlayer

local ZOLTY = Color3.fromRGB(255, 225, 90)
local BIALY = Color3.new(1, 1, 1)
local CIEMNY = Color3.fromRGB(45, 6, 16)

local function strzal()
	local tryb = UserInputService.PreferredInput
	if tryb == Enum.PreferredInput.Touch then return "Tap ATTACK to spit at them" end
	if tryb == Enum.PreferredInput.Gamepad then return "Press [R2] to spit at them" end
	return "Press [F] to spit at them"
end

local function tekst(rodzic, tresc, x, y, szer, wys, maks, kolor)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromScale(x, y)
	l.Size = UDim2.fromScale(szer, wys)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = tresc
	l.TextColor3 = kolor
	l.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maks
	limit.Parent = l
	l.Parent = rodzic
	return l
end

local function zbuduj(gui)
	local karta = Instance.new("CanvasGroup") -- dzieki niej cala karta znika naraz
	karta.Name = "Karta"
	karta.AnchorPoint = Vector2.new(0.5, 0)
	karta.Position = UDim2.fromScale(0.5, 0.08)
	karta.Size = UDim2.fromScale(0.62, 0.5)
	karta.BackgroundColor3 = CIEMNY
	karta.BackgroundTransparency = 0.15
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(820, 440)
	limit.Parent = karta
	local rog = Instance.new("UICorner")
	rog.CornerRadius = UDim.new(0, 18)
	rog.Parent = karta
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 4
	obrys.Color = ZOLTY
	obrys.Parent = karta

	tekst(karta, "THE GOOD BACTERIA WILL TRY TO STOP YOU!", 0.04, 0.05, 0.92, 0.15, 44, ZOLTY)
	tekst(karta, "You need to win against them", 0.04, 0.2, 0.92, 0.1, 28, BIALY)

	local kroki = {
		strzal(),
		"Grab the potions on the floor to heal and power up",
		("Beat all %d phases"):format(#Dane.FAZY),
		"Take the toothpick at the end. It opens the tongue!",
	}
	for i, krok in kroki do
		local y = 0.35 + (i - 1) * 0.135
		local kolko = Instance.new("Frame")
		kolko.Position = UDim2.fromScale(0.07, y)
		kolko.Size = UDim2.fromScale(0.11, 0.11)
		kolko.SizeConstraint = Enum.SizeConstraint.RelativeYY
		kolko.BackgroundColor3 = ZOLTY
		local okragle = Instance.new("UICorner")
		okragle.CornerRadius = UDim.new(0.5, 0)
		okragle.Parent = kolko
		tekst(kolko, tostring(i), 0.1, 0.1, 0.8, 0.8, 30, CIEMNY)
		kolko.Parent = karta
		local l = tekst(karta, krok, 0.16, y, 0.8, 0.11, 30, BIALY)
		l.TextXAlignment = Enum.TextXAlignment.Left
	end

	-- pasek pokazuje, ile czasu zostalo
	local pasek = Instance.new("Frame")
	pasek.Name = "Pasek"
	pasek.Position = UDim2.fromScale(0.04, 0.92)
	pasek.Size = UDim2.fromScale(0.92, 0.03)
	pasek.BackgroundColor3 = ZOLTY
	pasek.BorderSizePixel = 0
	local koniec = Instance.new("UICorner")
	koniec.CornerRadius = UDim.new(0.5, 0)
	koniec.Parent = pasek
	pasek.Parent = karta
	karta.Parent = gui
	return karta, pasek
end

local pokazana = false
local function sprawdz()
	if pokazana or stan:GetAttribute("Walka") ~= true or gracz:GetAttribute("WNosie") ~= true then return end
	pokazana = true
	local gui = Instance.new("ScreenGui")
	gui.Name = "NosInstrukcjaGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = gracz:WaitForChild("PlayerGui")
	local karta, pasek = zbuduj(gui)
	gracz:SetAttribute("CzytaInstrukcje", true) -- NosWalkaKlient nie pokazuje wtedy napisow faz

	karta.GroupTransparency = 1
	TweenService:Create(karta, TweenInfo.new(0.4), { GroupTransparency = 0 }):Play()
	local czas = Dane.WSTEP - 1
	TweenService:Create(pasek, TweenInfo.new(czas, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 0.03) }):Play()
	task.wait(czas)
	TweenService:Create(karta, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
	task.wait(0.4)
	gui:Destroy()
	gracz:SetAttribute("CzytaInstrukcje", nil)
end
stan:GetAttributeChangedSignal("Walka"):Connect(sprawdz)
gracz:GetAttributeChangedSignal("WNosie"):Connect(sprawdz)
sprawdz()
