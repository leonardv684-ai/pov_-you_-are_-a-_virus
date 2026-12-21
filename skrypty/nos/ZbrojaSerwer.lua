-- ServerScriptService.ZbrojaSerwer (Script)
-- Lekka zbroja: wypada po bossie w nosie, daje wiecej HP i zostaje na graczu takze po smierci.
-- Upuszczenie: ServerStorage.UpuscNagrode:Fire("Light armor", punktNaPodlodze)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local wzor = ServerStorage:WaitForChild("Lekka zbroja")
local NAZWA = "Light armor"

local function zaloz(postac)
	local hum = postac:WaitForChild("Humanoid", 10)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root) or postac:FindFirstChild(NAZWA) then return end
	local zbroja = wzor:Clone()
	zbroja.Name = NAZWA
	zbroja.Massless = true
	zbroja.RootPriority = -10
	zbroja:PivotTo(root.CFrame)
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = zbroja
	weld.C0 = zbroja.PivotOffset:Inverse()
	weld.Parent = zbroja
	zbroja.Anchored = false
	zbroja.Parent = postac
	hum.MaxHealth += Dane.ZBROJA_HP
	hum.Health += Dane.ZBROJA_HP
end

local function wez(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	if gracz:GetAttribute("LekkaZbroja") or not hum or hum.Health <= 0 then return end
	gracz:SetAttribute("LekkaZbroja", true)
	zaloz(postac)
end

local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(function(postac)
		if gracz:GetAttribute("LekkaZbroja") then zaloz(postac) end
	end)
end
Players.PlayerAdded:Connect(dodajGracza)
for _, gracz in Players:GetPlayers() do dodajGracza(gracz) end

-- Zbroja zostaje na miejscu, zeby kazdy gracz mogl wziac swoja.
local function upusc(punkt)
	local zbroja = wzor:Clone()
	zbroja.Name = "LightArmorToCollect"
	local cel = CFrame.new(punkt + Vector3.new(0, 3, 0))
	zbroja:PivotTo(cel + Vector3.new(0, 14, 0))

	local swiatlo = Instance.new("PointLight")
	swiatlo.Color = Color3.fromRGB(190, 220, 255)
	swiatlo.Range = 14
	swiatlo.Brightness = 1.5
	swiatlo.Parent = zbroja
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Put on"
	prompt.ObjectText = NAZWA .. " (+" .. Dane.ZBROJA_HP .. " HP)"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(wez)
	prompt.Parent = zbroja
	zbroja.Parent = workspace

	local dol = cel * zbroja.PivotOffset:Inverse()
	local spadanie = TweenService:Create(zbroja, TweenInfo.new(0.9, Enum.EasingStyle.Bounce), { CFrame = dol })
	spadanie:Play()
	spadanie.Completed:Wait()
	TweenService:Create(
		zbroja,
		TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ CFrame = dol + Vector3.new(0, 0.6, 0) }
	):Play()
end

ServerStorage:WaitForChild("UpuscNagrode").Event:Connect(function(nazwa, punkt)
	if nazwa == NAZWA then upusc(punkt) end
end)
