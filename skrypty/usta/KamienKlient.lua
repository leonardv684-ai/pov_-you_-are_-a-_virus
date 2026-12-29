-- StarterPlayer.StarterPlayerScripts.KamienKlient (LocalScript)
-- Odpadajace kawalki kamienia, pyl, dzwiek i podpowiedz nad kamieniem (w ustach i na gorze nosa, przed oczami).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NAZWA = "Dental Scraper"
local gracz = Players.LocalPlayer
local pylWzor = workspace:WaitForChild("KamienNazebny"):WaitForChild("Blokada")
local dzwiek = ReplicatedStorage:WaitForChild(NAZWA):WaitForChild("Handle"):WaitForChild("Trafienie")
local los = Random.new()
local zaSlaby = {} -- kamien: do kiedy napis jest czerwony, bo gracz uderzyl za slabym skrobakiem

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

ReplicatedStorage:WaitForChild("KamienSkrobniecie").OnClientEvent:Connect(function(kawalki, punkt, koniec, odbity)
	if odbity then zaSlaby[odbity] = os.clock() + 2 end
	for _, kawalek in kawalki do
		if kawalek then odpadnij(kawalek) end
	end
	local miejsce = Instance.new("Attachment")
	miejsce.Parent = workspace.Terrain
	miejsce.WorldPosition = punkt
	for nazwa, ile in { Chips = 14, Sawdust = 10 } do
		local pyl = not odbity and pylWzor:FindFirstChild(nazwa)
		if pyl then
			pyl = pyl:Clone()
			pyl.Parent = miejsce
			pyl:Emit(if koniec then ile * 3 else ile)
		end
	end
	local d = dzwiek:Clone()
	if odbity then d.PlaybackSpeed *= 1.6 end -- wyzszy brzek: skrobak sie odbija
	d.Parent = miejsce
	d:Play()
	Debris:AddItem(miejsce, 3)
end)

----------------------------------------------------------------- podpowiedz

local ZWYKLY, CZERWONY = Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 70, 60)

local function podpowiedz(kamien, zasieg)
	local gui = Instance.new("BillboardGui")
	gui.Name = "KamienGui"
	gui.Size = UDim2.fromScale(13, 2.6)
	gui.StudsOffsetWorldSpace = Vector3.new(5, 2, 0)
	gui.MaxDistance = zasieg
	gui.AlwaysOnTop = true
	gui.ResetOnSpawn = false
	local napis = Instance.new("TextLabel")
	napis.AnchorPoint = Vector2.new(0.5, 0.5)
	napis.Position = UDim2.fromScale(0.5, 0.5)
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.Font = Enum.Font.FredokaOne
	napis.TextColor3 = ZWYKLY
	napis.TextScaled = true
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(60, 5, 15)
	obrys.Parent = napis
	napis.Parent = gui
	gui.Parent = gracz:WaitForChild("PlayerGui")

	local potrzebny = kamien:GetAttribute("Poziom") or 1
	while not kamien:GetAttribute("Zdjety") do
		gui.Adornee = kamien:FindFirstChild("Blokada") -- daleki kamien znika z pamieci i wraca
		local postac, plecak = gracz.Character, gracz:FindFirstChildOfClass("Backpack")
		local wRece = postac and postac:FindFirstChild(NAZWA)
		local tool = wRece or (plecak and plecak:FindFirstChild(NAZWA))
		local poziom = tool and (tool:GetAttribute("Poziom") or 1) or 0
		local czerwony = os.clock() < (zaSlaby[kamien] or 0)
		if poziom < potrzebny then
			napis.Text = if potrzebny > 1
				then string.format("You need Dental Scraper\nLEVEL %d", potrzebny)
				else "Hard tartar blocks the way\nFind the Dental Scraper"
		elseif wRece then
			napis.Text = string.format("Scrape off the tartar!\n%d / %d", kamien:GetAttribute("Uderzenia") or 0, kamien:GetAttribute("Potrzeba") or 0)
		else
			napis.Text = "Take out the Dental Scraper"
		end
		napis.TextColor3 = if czerwony then CZERWONY else ZWYKLY
		napis.Rotation = if czerwony then los:NextNumber(-4, 4) else 0
		task.wait(if czerwony then 0.05 else 0.15)
	end
	gui:Destroy()
end

task.spawn(function() podpowiedz(workspace:WaitForChild("KamienNazebny"), 45) end)
task.spawn(function() podpowiedz(workspace:WaitForChild("KamienOczy", math.huge), 32) end)
task.spawn(function() podpowiedz(workspace:WaitForChild("KamienUszy", math.huge), 32) end) -- w oczach, droga do uszu
