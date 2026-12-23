-- StarterPlayer.StarterPlayerScripts.BanKlient (LocalScript) - TYLKO W LOBBY
-- Ekran YOU ARE BANNED. Atrybut AdminBanned ustawia BanSerwer. Taki sam ekran jest w AnnouncementClient ("ludzkie cialo").
local StarterGui = game:GetService("StarterGui")
local gracz = game:GetService("Players").LocalPlayer
local playerGui = gracz:WaitForChild("PlayerGui")

local function ekran()
	if not gracz:GetAttribute("AdminBanned") or playerGui:FindFirstChild("AdminBanScreen") then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminBanScreen"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000000 -- nad wszystkim
	gui.ScreenInsets = Enum.ScreenInsets.None
	local tlo = Instance.new("TextButton") -- przycisk, zeby nie dalo sie kliknac niczego pod spodem
	tlo.Name = "Cover"
	tlo.Text = ""
	tlo.AutoButtonColor = false
	tlo.Modal = true -- uwalnia myszke
	tlo.Size = UDim2.fromScale(1, 1)
	tlo.BackgroundColor3 = Color3.new(0, 0, 0)
	tlo.BorderSizePixel = 0
	tlo.Parent = gui
	local napis = Instance.new("TextLabel")
	napis.Name = "Text"
	napis.BackgroundTransparency = 1
	napis.AnchorPoint = Vector2.new(0.5, 0.5)
	napis.Position = UDim2.fromScale(0.5, 0.5)
	napis.Size = UDim2.fromScale(0.8, 0.2)
	napis.Font = Enum.Font.GothamBlack
	napis.TextScaled = true
	napis.TextColor3 = Color3.fromRGB(255, 59, 83)
	napis.Text = "YOU ARE BANNED"
	napis.Parent = tlo
	gui.Parent = playerGui
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end) -- czat, lista graczy, ekwipunek
end
gracz:GetAttributeChangedSignal("AdminBanned"):Connect(ekran)
ekran()
