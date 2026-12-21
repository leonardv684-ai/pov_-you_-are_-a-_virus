-- ServerScriptService.WirusPoNosie (Script)
-- Kto przeszedl nos (atrybut gracza PrzeszedlNos, ustawia go NosWalkaSerwer), ma brazowego wirusa z buzia i +10% HP.
-- Model: ServerStorage."Wirus po nosie" (Cialo i Buzia), punkt obrotu to srodek wirusa, a przod to -Z.
-- Zwykle Cialo postaci robi sie niewidoczne, a "oddychanie" przejmuje nowe (LocalScript w postaci).
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local wzor = ServerStorage:WaitForChild("Wirus po nosie")
local WIECEJ_HP = 1.1 -- 100 -> 110
local WYSKOK = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function zmien(postac, zEfektem)
	local cialo = postac:WaitForChild("Cialo", 10)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	local hum = postac:WaitForChild("Humanoid", 10)
	if not (cialo and root and hum) or postac:FindFirstChild("NowyWyglad") then return end

	if hum.Health > 0 then
		local dodatek = hum.MaxHealth * (WIECEJ_HP - 1)
		hum.MaxHealth += dodatek
		hum.Health += dodatek
	end

	cialo.Transparency = 1
	local wyglad = wzor:Clone()
	wyglad.Name = "NowyWyglad"
	for _, czesc in wyglad:GetChildren() do
		local spaw = Instance.new("Weld")
		spaw.Part0 = root
		spaw.Part1 = czesc
		spaw.C0 = wzor:GetPivot():ToObjectSpace(czesc.CFrame)
		spaw.Parent = czesc
		czesc.Anchored = false
		czesc.Massless = true
		if zEfektem and czesc.Name == "Buzia" then
			local rozmiar = czesc.Size
			czesc.Size = Vector3.one * 0.05
			TweenService:Create(czesc, WYSKOK, { Size = rozmiar }):Play()
		end
	end
	wyglad.Parent = postac

	if zEfektem then
		local blysk = Instance.new("Highlight")
		blysk.FillColor = Color3.new(1, 1, 1)
		blysk.FillTransparency = 0
		blysk.OutlineTransparency = 1
		blysk.DepthMode = Enum.HighlightDepthMode.Occluded
		blysk.Parent = postac
		TweenService:Create(blysk, TweenInfo.new(0.8), { FillTransparency = 1 }):Play()
		task.delay(0.8, blysk.Destroy, blysk)
	end
end

local function dodaj(gracz)
	gracz.CharacterAdded:Connect(function(postac)
		if gracz:GetAttribute("PrzeszedlNos") then zmien(postac, false) end
	end)
	gracz:GetAttributeChangedSignal("PrzeszedlNos"):Connect(function()
		if gracz:GetAttribute("PrzeszedlNos") and gracz.Character then zmien(gracz.Character, true) end
	end)
end
Players.PlayerAdded:Connect(dodaj)
for _, gracz in Players:GetPlayers() do dodaj(gracz) end
