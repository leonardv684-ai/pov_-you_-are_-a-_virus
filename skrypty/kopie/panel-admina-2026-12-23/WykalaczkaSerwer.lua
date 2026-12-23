-- ServerScriptService.WykalaczkaSerwer (Script)
-- Wirus z atrybutem Drop = "Toothpick" po smierci upuszcza wykalaczke.
-- Wykalaczka zostaje na miejscu, wiec kazdy gracz moze wziac swoja (takze po odrodzeniu).
-- Z wykalaczka w rece mozna podniesc i zamknac jezyk: JezykSerwer / JezykKlient.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local NAZWA = "Toothpick"
local NAD_PODLOGA = 3 -- srodek wykalaczki nad podloga
local SZUKAJ_GRACZA = 60
local PRZECHYL = CFrame.Angles(0, 0, math.rad(35))

local wzor = ReplicatedStorage:WaitForChild(NAZWA)

local function daj(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	if not (hum and hum.Health > 0 and root and plecak) then return end
	if postac:FindFirstChild(NAZWA) or plecak:FindFirstChild(NAZWA) then return end

	-- wirus nie ma dloni, wiec narzedzie trzyma sie HumanoidRootPart, jak miecz
	local tool = wzor:Clone()
	tool.Handle.Weld.Part1 = root
	tool.Parent = plecak
	hum:EquipTool(tool)
end

-- Panel admina (zakladka Give) daje wykalaczke dokladnie tak samo, jak podniesienie jej z podlogi.
task.spawn(function()
	ServerStorage:WaitForChild("PanelDaj"):WaitForChild(NAZWA).OnInvoke = daj
end)

local function najblizszyGracz(pozycja)
	local najblizszy, odleglosc = nil, SZUKAJ_GRACZA
	for _, gracz in Players:GetPlayers() do
		local root = gracz.Character and gracz.Character:FindFirstChild("HumanoidRootPart")
		local d = root and (root.Position - pozycja).Magnitude
		if d and d < odleglosc then
			najblizszy, odleglosc = root, d
		end
	end
	return najblizszy
end

-- Wirus przenika przez sciany, a gracz nie. Dlatego szukamy miejsca od strony gracza,
-- zeby wykalaczka nie utknela za sciana.
local function miejsceUpadku(wirus, start)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local pomijane = { wirus }
	for _, gracz in Players:GetPlayers() do
		if gracz.Character then table.insert(pomijane, gracz.Character) end
	end
	params.FilterDescendantsInstances = pomijane

	local od = start
	local root = najblizszyGracz(start)
	if root then
		local droga = start - root.Position
		local sciana = workspace:Raycast(root.Position, droga, params)
		if sciana then
			od = root.Position + droga.Unit * math.max(sciana.Distance - 3, 0)
		end
	end
	local podloga = workspace:Raycast(od, Vector3.new(0, -80, 0), params)
	if podloga then
		return od, podloga.Position + Vector3.new(0, NAD_PODLOGA, 0)
	end
	local zapas = if root then root.Position else od
	return zapas, zapas
end

-- od: skad spada, cel: gdzie zostaje
local function postaw(od, cel)
	local czesc = wzor.Handle:Clone()
	czesc.Name = "ToothpickToCollect"
	czesc.Weld:Destroy()
	czesc.Anchored = true
	czesc.CFrame = CFrame.new(od) * PRZECHYL

	local swiatlo = Instance.new("PointLight")
	swiatlo.Color = Color3.fromRGB(255, 214, 140)
	swiatlo.Range = 14
	swiatlo.Brightness = 1.5
	swiatlo.Parent = czesc

	local obrys = Instance.new("Highlight")
	obrys.FillTransparency = 1
	obrys.OutlineColor = Color3.fromRGB(255, 230, 160)
	obrys.DepthMode = Enum.HighlightDepthMode.Occluded
	obrys.Parent = czesc

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = NAZWA
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Triggered:Connect(daj)
	prompt.Parent = czesc

	czesc.Parent = workspace

	local spadanie = TweenService:Create(
		czesc,
		TweenInfo.new(0.9, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
		{ CFrame = CFrame.new(cel) * PRZECHYL }
	)
	spadanie:Play()
	spadanie.Completed:Wait()
	prompt.Enabled = true
	TweenService:Create(
		czesc,
		TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ CFrame = CFrame.new(cel + Vector3.new(0, 0.6, 0)) * PRZECHYL }
	):Play()
end

local function upusc(wirus, start)
	postaw(miejsceUpadku(wirus, start))
end

-- Boss w nosie (NosWalkaSerwer) podaje punkt na podlodze.
ServerStorage:WaitForChild("UpuscNagrode").Event:Connect(function(nazwa, punkt)
	if nazwa == NAZWA then
		postaw(punkt + Vector3.new(0, 14, 0), punkt + Vector3.new(0, NAD_PODLOGA, 0))
	end
end)

local podlaczone = {}

local function podlacz(wirus)
	if podlaczone[wirus] or wirus:GetAttribute("Drop") ~= NAZWA or not wirus:IsDescendantOf(workspace) then return end
	local hum = wirus:FindFirstChildOfClass("Humanoid")
	if not hum or not wirus.PrimaryPart then return end
	podlaczone[wirus] = true
	wirus.Destroying:Once(function() podlaczone[wirus] = nil end)

	local upuszczona = false
	hum.HealthChanged:Connect(function(zdrowie)
		if zdrowie > 0 or upuszczona then return end
		upuszczona = true
		upusc(wirus, wirus.PrimaryPart.Position)
	end)
end

CollectionService:GetInstanceAddedSignal("Virus"):Connect(podlacz)
for _, wirus in CollectionService:GetTagged("Virus") do podlacz(wirus) end
