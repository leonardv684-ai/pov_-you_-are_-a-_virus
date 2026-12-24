-- Miecz dziala jak Hammer: Tool w postaci, Weld (Handle -> HumanoidRootPart), serwer liczy trafienia.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local remote = RS:WaitForChild("SwordSwing")

local DAMAGE = 25
local COOLDOWN = 0.6
local HIT_DELAY = 0.15
local BOX_SIZE = Vector3.new(10, 8, 10)
local BOX_OFFSET = CFrame.new(0, 0, -5)

local BASE = CFrame.new(-1.6, 0, 0.4) * CFrame.Angles(0, math.rad(-90), 0)
local REST = BASE
local WINDUP = BASE * CFrame.Angles(math.rad(90), 0, 0)

local lastSwing = {}

local function attach(char, tool)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local handle = tool:FindFirstChild("Handle")
	if not (hrp and handle) then return end
	handle.CanCollide = false
	local weld = handle:FindFirstChild("GripWeld")
	if not weld then
		weld = Instance.new("Weld")
		weld.Name = "GripWeld"
		weld.Part0 = handle
		weld.C0 = REST
		weld.Parent = handle
	end
	if weld.Part1 ~= hrp then
		handle.Position = hrp.Position
		weld.Part1 = hrp
	end
end

local function watch(player)
	player.CharacterAdded:Connect(function(char)
		char.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name == "Sword" then attach(char, child) end
		end)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do
	watch(p)
	if p.Character then
		for _, c in ipairs(p.Character:GetChildren()) do
			if c:IsA("Tool") and c.Name == "Sword" then attach(p.Character, c) end
		end
	end
end
Players.PlayerAdded:Connect(watch)

-- Panel admina (zakladka Give) daje miecz od razu do reki; do gracza przyczepia go attach.
task.spawn(function()
	game:GetService("ServerStorage"):WaitForChild("PanelDaj"):WaitForChild("Sword").OnInvoke = function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not (hum and hum.Health > 0 and backpack) then return end
		local tool = RS.Sword:Clone()
		tool.Parent = backpack
		hum:EquipTool(tool)
	end
end)

local function animate(weld)
	weld.C0 = WINDUP
	local t = TweenService:Create(weld, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = REST })
	t:Play()
end

remote.OnServerEvent:Connect(function(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local myHum = char and char:FindFirstChildOfClass("Humanoid")
	local tool = char and char:FindFirstChild("Sword")
	if not (hrp and myHum and myHum.Health > 0 and tool and tool:IsA("Tool")) then return end
	local ukryty = char:GetAttribute("AdminInvisible") == true -- Invisibility z panelu admina: rani tylko wrogow, miecz i dzwiek ma tylko on

	local now = os.clock()
	if lastSwing[player] and now - lastSwing[player] < COOLDOWN then return end
	lastSwing[player] = now

	attach(char, tool)
	local weld = tool.Handle:FindFirstChild("GripWeld")
	if weld then animate(weld) end

	task.wait(HIT_DELAY)
	if not (hrp.Parent and tool.Parent == char) then return end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }

	local hit = {}
	for _, part in ipairs(workspace:GetPartBoundsInBox(hrp.CFrame * BOX_OFFSET, BOX_SIZE, params)) do
		local model = part:FindFirstAncestorOfClass("Model")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not hit[hum] and not (ukryty and Players:GetPlayerFromCharacter(model)) then
			hit[hum] = true
			hum:TakeDamage(DAMAGE)
		end
	end

	-- dzwiek uderzenia: zawsze przy zamachu (jak w Hammer), nie tylko przy trafieniu
	local snd = tool:FindFirstChild("hit")
	if snd and not ukryty then snd:Play() end -- niewidzialnemu gra go SwordClient, tylko u niego
end)

Players.PlayerRemoving:Connect(function(p) lastSwing[p] = nil end)
