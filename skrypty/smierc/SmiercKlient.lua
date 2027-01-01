-- StarterPlayer.StarterPlayerScripts.SmiercKlient (LocalScript)
-- Ekran smierci: pokazuje sie, gdy serwer (SmiercSerwer) ustawi graczowi atrybut Zginal, i zostaje do wyjscia z gry.
-- Przy pierwszej smierci ma tez timer i przycisk odrodzenia za Robuxy (atrybut OdrodzenieDo), przy nastepnych jest samo YOU DIED.
-- Znika tylko wtedy, gdy serwer zabierze atrybut Zginal (kupione odrodzenie, bandaz innego gracza albo admin z No Death Screen).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local gracz = Players.LocalPlayer
local CZEKA = 1 -- sekundy od smierci do ekranu, zeby bylo widac, co sie stalo (tyle samo ma SmiercSerwer.EKRAN_PO)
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

----------------------------------------------------------------- odrodzenie za Robuxy

local prosba = ReplicatedStorage:WaitForChild("OdrodzenieZaRobuxy")
local cena = 29 -- na wypadek, gdyby Roblox nie odpowiedzial; prawdziwa cena jest z produktu
task.spawn(function()
	local ok, info = pcall(function() return MarketplaceService:GetProductInfoAsync(prosba:GetAttribute("Produkt"), Enum.InfoType.Product) end)
	if ok and info and info.PriceInRobux then cena = info.PriceInRobux end
end)

-- timer i przycisk znikaja po czasie, zostaje samo YOU DIED
local function oferta(tlo)
	local czas = napis(tlo, "", Color3.fromRGB(255, 255, 255), 0.6, 0.09, 60)
	czas.TextTransparency = 0

	local przycisk = Instance.new("TextButton")
	przycisk.AnchorPoint, przycisk.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.74)
	przycisk.Size, przycisk.BorderSizePixel = UDim2.fromScale(0.6, 0.13), 0
	przycisk.BackgroundColor3, przycisk.TextColor3 = Color3.fromRGB(40, 170, 75), Color3.new(1, 1, 1)
	przycisk.Font, przycisk.TextScaled = Enum.Font.FredokaOne, true
	przycisk.Text = if gracz:GetAttribute("MaOdrodzenie") then "RESPAWN (PAID)" else "RESPAWN  " .. utf8.char(0xE002) .. cena -- znak Robuxa
	przycisk.Modal = true -- zwalnia myszke, gdy kamera jest z oczu
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(360, 80)
	limit.Parent = przycisk
	local odstep = Instance.new("UIPadding")
	odstep.PaddingTop, odstep.PaddingBottom = UDim.new(0.2, 0), UDim.new(0.2, 0)
	odstep.Parent = przycisk
	local rogi = Instance.new("UICorner")
	rogi.CornerRadius = UDim.new(0.25, 0)
	rogi.Parent = przycisk
	przycisk.Activated:Connect(function() prosba:FireServer() end)
	przycisk.Parent = tlo

	task.spawn(function()
		while tlo.Parent do
			local koniec = gracz:GetAttribute("OdrodzenieDo")
			local zostalo = koniec and math.ceil(koniec - workspace:GetServerTimeNow()) or 0
			if zostalo <= 0 then break end
			czas.Text = tostring(math.min(zostalo, 20))
			task.wait(0.1)
		end
		czas:Destroy()
		przycisk:Destroy()
	end)
end

local pokazany = false
local gui
local function pokaz()
	if not gracz:GetAttribute("Zginal") then
		pokazany = false
		if gui then gui:Destroy() gui = nil end
		return
	end
	if pokazany then return end
	pokazany = true
	task.wait(CZEKA)
	if not pokazany then return end -- juz sie odrodzil

	gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "EkranSmierci", false
	gui.DisplayOrder = 50 -- nad cala gra, pod panelem admina (98-110)
	gui.ScreenInsets = Enum.ScreenInsets.None -- caly ekran, takze pod gornym paskiem

	local tlo = Instance.new("Frame")
	tlo.Size, tlo.BorderSizePixel = UDim2.fromScale(1, 1), 0
	tlo.BackgroundColor3, tlo.BackgroundTransparency = Color3.fromRGB(25, 0, 4), 1
	tlo.Active = true -- klikniecia nie trafiaja w przyciski pod spodem
	tlo.Parent = gui

	local tytul = napis(tlo, "YOU DIED", Color3.fromRGB(230, 40, 50), 0.44, 0.2, 130)
	if gracz:GetAttribute("OdrodzenieDo") then oferta(tlo) end
	gui.Parent = gracz:WaitForChild("PlayerGui")

	local ruch = TweenInfo.new(WCHODZI, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(tlo, ruch, { BackgroundTransparency = 0.05 }):Play()
	TweenService:Create(tytul, ruch, { TextTransparency = 0 }):Play()
end

gracz:GetAttributeChangedSignal("Zginal"):Connect(pokaz)
pokaz()
