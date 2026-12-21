-- ServerScriptService.WirusPoNosie (Script)
-- Kto przeszedl nos (atrybut gracza PrzeszedlNos, ustawia go NosWalkaSerwer), ma brazowego wirusa z oczami.
-- Oczy: ServerStorage."Oczy wirusa", srodek modelu to srodek wirusa, a przod to -Z.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local wzorOczu = ServerStorage:WaitForChild("Oczy wirusa")
local BRAZOWY = Color3.fromRGB(115, 70, 38)
local WYSKOK = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function zmien(postac, zEfektem)
	local cialo = postac:WaitForChild("Cialo", 10)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if not (cialo and root) or postac:FindFirstChild("Oczy") then return end

	cialo.TextureID = "" -- zielona tekstura zakrywa kolor
	cialo.Color = BRAZOWY

	local oczy = wzorOczu:Clone()
	oczy.Name = "Oczy"
	for _, czesc in oczy:GetChildren() do
		local spaw = Instance.new("Weld")
		spaw.Part0 = root
		spaw.Part1 = czesc
		spaw.C0 = wzorOczu:GetPivot():ToObjectSpace(czesc.CFrame)
		spaw.Parent = czesc
		czesc.Anchored = false
		if zEfektem then
			local rozmiar = czesc.Size
			czesc.Size = Vector3.one * 0.05
			TweenService:Create(czesc, WYSKOK, { Size = rozmiar }):Play()
		end
	end
	oczy.Parent = postac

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
