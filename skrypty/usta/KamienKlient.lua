-- StarterPlayer.StarterPlayerScripts.KamienKlient (LocalScript)
-- Odpadajace kawalki kamienia, pyl, dzwiek i podpowiedz nad kamieniem.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NAZWA = "Dental Scraper"
local gracz = Players.LocalPlayer
local kamien = workspace:WaitForChild("KamienNazebny")
local blokada = kamien:WaitForChild("Blokada")
local dzwiek = ReplicatedStorage:WaitForChild(NAZWA):WaitForChild("Handle"):WaitForChild("Trafienie")
local los = Random.new()

local function odpadnij(wzor)
	local k = wzor:Clone()
	wzor.Parent = nil -- tylko u tego gracza, serwer usuwa go za chwile
	k.Anchored = false
	k.CanCollide = false
	k.CanQuery = false
	k.Parent = workspace
	k.AssemblyLinearVelocity = Vector3.new(los:NextNumber(8, 18), los:NextNumber(6, 16), los:NextNumber(-8, 8)) -- w strone ust
	k.AssemblyAngularVelocity = Vector3.new(los:NextNumber(-9, 9), los:NextNumber(-9, 9), los:NextNumber(-9, 9))
	TweenService:Create(k, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = k.Size * 0.15 }):Play()
	Debris:AddItem(k, 0.9)
end

ReplicatedStorage:WaitForChild("KamienSkrobniecie").OnClientEvent:Connect(function(kawalki, punkt, koniec)
	for _, kawalek in kawalki do
		if kawalek then odpadnij(kawalek) end
	end
	local miejsce = Instance.new("Attachment")
	miejsce.Parent = workspace.Terrain
	miejsce.WorldPosition = punkt
	for nazwa, ile in { Chips = 14, Sawdust = 10 } do
		local pyl = blokada:FindFirstChild(nazwa)
		if pyl then
			pyl = pyl:Clone()
			pyl.Parent = miejsce
			pyl:Emit(if koniec then ile * 3 else ile)
		end
	end
	local d = dzwiek:Clone()
	d.Parent = miejsce
	d:Play()
	Debris:AddItem(miejsce, 3)
end)

----------------------------------------------------------------- podpowiedz

local gui = Instance.new("BillboardGui")
gui.Name = "KamienGui"
gui.Adornee = blokada
gui.Size = UDim2.fromScale(13, 2.6)
gui.StudsOffsetWorldSpace = Vector3.new(5, 2, 0)
gui.MaxDistance = 45
gui.AlwaysOnTop = true
gui.ResetOnSpawn = false
local napis = Instance.new("TextLabel")
napis.Size = UDim2.fromScale(1, 1)
napis.BackgroundTransparency = 1
napis.Font = Enum.Font.FredokaOne
napis.TextColor3 = Color3.fromRGB(255, 236, 170)
napis.TextScaled = true
local obrys = Instance.new("UIStroke")
obrys.Thickness = 2
obrys.Color = Color3.fromRGB(60, 5, 15)
obrys.Parent = napis
napis.Parent = gui
gui.Parent = gracz:WaitForChild("PlayerGui")

while not kamien:GetAttribute("Zdjety") do
	local postac, plecak = gracz.Character, gracz:FindFirstChildOfClass("Backpack")
	if postac and postac:FindFirstChild(NAZWA) then
		napis.Text = string.format("Scrape off the tartar!\n%d / %d", kamien:GetAttribute("Uderzenia") or 0, kamien:GetAttribute("Potrzeba") or 0)
	elseif plecak and plecak:FindFirstChild(NAZWA) then
		napis.Text = "Take out the Dental Scraper"
	else
		napis.Text = "Hard tartar blocks the way\nFind the Dental Scraper"
	end
	task.wait(0.15)
end
gui:Destroy()
