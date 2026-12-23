-- ServerScriptService.InfektorSerwer (Script)
-- Cell Infector: tylko z nim mozna zakazac komorki w plucach (pilnuje tego PlucaSerwer).
-- Lezy w holu obu pluc i zostaje na miejscu, wiec kazdy gracz bierze swoj. Po smierci gracz dostaje go z powrotem.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local NAZWA = "Cell Infector"
local MIEJSCE = Vector3.new(-128, -138, 28) -- hol pluca 2, w plucu 1 lustro
local ZIELONY = Color3.fromRGB(110, 235, 60)

local Dane = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local wzor = ReplicatedStorage:WaitForChild(NAZWA)
local zdarzenie = ReplicatedStorage:WaitForChild("PlucaZdarzenie")

-- zwraca true, gdy gracz go teraz ma
local function daj(gracz, doReki)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	if not (hum and hum.Health > 0 and root and plecak) then return false end
	gracz:SetAttribute("MaInfektor", true)
	if postac:FindFirstChild(NAZWA) then return true end
	local tool = plecak:FindFirstChild(NAZWA)
	if not tool then
		-- wirus nie ma dloni, wiec narzedzie trzyma sie HumanoidRootPart
		tool = wzor:Clone()
		tool.Handle.Weld.Part1 = root
		tool.Parent = plecak
	end
	if doReki then hum:EquipTool(tool) end
	return true
end

-- dla PlucaSerwer: pomijanie pokoju w panelu tworcy
local dajInfektor = Instance.new("BindableFunction")
dajInfektor.Name = "DajInfektor"
dajInfektor.OnInvoke = daj
dajInfektor.Parent = ServerStorage

local folder = Instance.new("Folder")
folder.Name = "Infektory" -- PlucaKlient chowa napis i przycisk temu, kto juz ma swoj
folder.Parent = workspace

local function poloz(nr)
	local model = Instance.new("Model")
	model.Name = NAZWA
	local kopia = wzor:Clone()
	for _, czesc in kopia:GetChildren() do
		if czesc:IsA("BasePart") then
			for _, d in czesc:GetChildren() do
				if d:IsA("JointInstance") then d:Destroy() end
			end
			czesc.Anchored = true
			czesc.Parent = model
		end
	end
	kopia:Destroy()

	local glowna = model:FindFirstChild("Handle")
	model.PrimaryPart = glowna
	model:ScaleTo(1.5)
	model:PivotTo(CFrame.new(Dane.lustro(nr, MIEJSCE)) * CFrame.Angles(0, math.rad(90), 0))

	local swiatlo = Instance.new("PointLight")
	swiatlo.Color = ZIELONY
	swiatlo.Range = 16
	swiatlo.Brightness = 2
	swiatlo.Shadows = false
	swiatlo.Parent = glowna

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = NAZWA
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(gracz)
		if daj(gracz, true) then
			zdarzenie:FireClient(gracz, "Napis", "CELL INFECTOR!", "Now you can infect the lung cells")
		end
	end)
	prompt.Parent = glowna

	local znak = Instance.new("BillboardGui")
	znak.Name = "Znak"
	znak.Size = UDim2.fromScale(9, 1.6)
	znak.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
	znak.MaxDistance = 90
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(170, 255, 120)
	l.Text = "CELL INFECTOR"
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2.5
	obrys.Color = Color3.fromRGB(15, 45, 10)
	obrys.Parent = l
	l.Parent = znak
	znak.Parent = glowna

	model.Parent = folder
end
for nr = 1, 2 do poloz(nr) end

local function dodaj(gracz)
	gracz.CharacterAdded:Connect(function(postac)
		if not gracz:GetAttribute("MaInfektor") then return end
		if postac:WaitForChild("HumanoidRootPart", 10) and postac:WaitForChild("Humanoid", 10) then daj(gracz, false) end
	end)
end
Players.PlayerAdded:Connect(dodaj)
for _, gracz in Players:GetPlayers() do dodaj(gracz) end
