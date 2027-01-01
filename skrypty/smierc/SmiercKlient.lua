-- StarterPlayer.StarterPlayerScripts.SmiercKlient (LocalScript)
-- Ekran smierci: pokazuje sie, gdy serwer (SmiercSerwer) ustawi graczowi atrybut Zginal, i zostaje do wyjscia z gry.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local gracz = Players.LocalPlayer
local CZEKA = 1 -- sekundy od smierci do ekranu, zeby bylo widac, co sie stalo
local WCHODZI = 1.2 -- tyle sekund ekran sie sciemnia

local function napis(rodzic, tekst, kolor, y, wysokosc, najwiekszy)
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position, l.Size = UDim2.fromScale(0.5, y), UDim2.fromScale(0.9, wysokosc)
	l.BackgroundTransparency, l.TextTransparency = 1, 1
	l.Font, l.Text, l.TextColor3, l.TextScaled = Enum.Font.FredokaOne, tekst, kolor, true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = najwiekszy
	limit.Parent = l
	l.Parent = rodzic
	return l
end

local pokazany = false
local function pokaz()
	if pokazany or not gracz:GetAttribute("Zginal") then return end
	pokazany = true
	task.wait(CZEKA)

	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "EkranSmierci", false
	gui.DisplayOrder = 50 -- nad cala gra, pod panelem admina (98-110)
	gui.ScreenInsets = Enum.ScreenInsets.None -- caly ekran, takze pod gornym paskiem

	local tlo = Instance.new("Frame")
	tlo.Size, tlo.BorderSizePixel = UDim2.fromScale(1, 1), 0
	tlo.BackgroundColor3, tlo.BackgroundTransparency = Color3.fromRGB(25, 0, 4), 1
	tlo.Active = true -- klikniecia nie trafiaja w przyciski pod spodem
	tlo.Parent = gui

	local tytul = napis(tlo, "YOU DIED", Color3.fromRGB(230, 40, 50), 0.44, 0.2, 130)
	local opis = napis(tlo, "You can't respawn.", Color3.fromRGB(235, 215, 215), 0.59, 0.07, 40)
	gui.Parent = gracz:WaitForChild("PlayerGui")

	local ruch = TweenInfo.new(WCHODZI, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(tlo, ruch, { BackgroundTransparency = 0.05 }):Play()
	TweenService:Create(tytul, ruch, { TextTransparency = 0 }):Play()
	TweenService:Create(opis, ruch, { TextTransparency = 0 }):Play()
end

gracz:GetAttributeChangedSignal("Zginal"):Connect(pokaz)
pokaz()
