-- ServerScriptService.KamienSerwer (Script)
-- Usta: Dental Scraper jest wbity w jedna z 7 grud kamienia (Workspace.GrudySkrobaka), a gracz zdrapuje nim kamien nazebny,
-- ktory zarosl ranke w dziasle. Gdy kamien zniknie, droga do krwiobiegu jest otwarta dla wszystkich.
-- Machniecie i efekty: SkrobakKlient (w narzedziu) i KamienKlient.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NAZWA = "Dental Scraper"
local UDERZENIA = 9 -- tyle skrobniec zdejmuje caly kamien
local PRZERWA = 0.35
local ZASIEG = 9 -- od gracza do kamienia

local wzor = ReplicatedStorage:WaitForChild(NAZWA)
local kamien = workspace:WaitForChild("KamienNazebny")
local blokada = kamien:WaitForChild("Blokada")
local kawalki = kamien:WaitForChild("Kawalki"):GetChildren()
kamien:SetAttribute("Potrzeba", UDERZENIA)
kamien:SetAttribute("Uderzenia", 0)

local zdarzenie = Instance.new("RemoteEvent")
zdarzenie.Name = "KamienSkrobniecie"
zdarzenie.Parent = ReplicatedStorage

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return postac, hum, root end
	return nil
end

----------------------------------------------------------------- skrobak do znalezienia

local function daj(gracz)
	local postac, hum, root = zywy(gracz)
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	if not (postac and plecak) or postac:FindFirstChild(NAZWA) or plecak:FindFirstChild(NAZWA) then return end
	-- wirus nie ma dloni, wiec narzedzie trzyma sie HumanoidRootPart
	local tool = wzor:Clone()
	tool.Handle.Weld.Part1 = root
	tool.Parent = plecak
	hum:EquipTool(tool)
end

-- Zostaje na miejscu, wiec kazdy gracz bierze swoj, takze po smierci.
local function postaw(pozycja)
	local tool = wzor:Clone()
	local model = Instance.new("Model")
	model.Name = "ScraperToCollect"
	for _, czesc in tool:GetChildren() do
		if czesc:IsA("BasePart") then czesc.Parent = model end
	end
	tool:Destroy()
	for _, rzecz in model:GetDescendants() do
		if rzecz:IsA("BasePart") then
			rzecz.Anchored = true
		elseif rzecz:IsA("JointInstance") or rzecz:IsA("Sound") then
			rzecz:Destroy()
		end
	end
	model.PrimaryPart = model:FindFirstChild("Handle")
	model:PivotTo(CFrame.new(pozycja) * CFrame.Angles(0, 0, math.rad(25)))

	local swiatlo = Instance.new("PointLight")
	swiatlo.Color = Color3.fromRGB(120, 255, 235)
	swiatlo.Range = 12
	swiatlo.Parent = model.PrimaryPart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = NAZWA
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(daj)
	prompt.Parent = model.PrimaryPart
	model.Parent = workspace
end

local miejsca = workspace:WaitForChild("PozycjeSkrobaka"):GetChildren()
postaw(miejsca[math.random(#miejsca)].Position)

----------------------------------------------------------------- skrobanie

local ostatnio = {}

zdarzenie.OnServerEvent:Connect(function(gracz)
	if kamien:GetAttribute("Zdjety") then return end
	local postac, _, root = zywy(gracz)
	if not (postac and postac:FindFirstChild(NAZWA)) then return end
	local teraz = os.clock()
	if ostatnio[gracz] and teraz - ostatnio[gracz] < PRZERWA then return end
	local polowa = blokada.Size / 2
	local punkt = blokada.CFrame * blokada.CFrame:PointToObjectSpace(root.Position):Max(-polowa):Min(polowa)
	if (punkt - root.Position).Magnitude > ZASIEG then return end
	ostatnio[gracz] = teraz

	local ile = kamien:GetAttribute("Uderzenia") + 1
	local koniec = ile >= UDERZENIA
	-- odpadaja kawalki najblizej gracza
	table.sort(kawalki, function(a, b)
		return (a.Position - punkt).Magnitude < (b.Position - punkt).Magnitude
	end)
	local odpada = {}
	for _ = 1, if koniec then #kawalki else math.ceil(#kawalki / (UDERZENIA - ile + 1)) do
		table.insert(odpada, table.remove(kawalki, 1))
	end
	zdarzenie:FireAllClients(odpada, punkt, koniec)
	for _, kawalek in odpada do
		task.delay(1, kawalek.Destroy, kawalek) -- wczesniej kopiuje go i chowa KamienKlient
	end
	kamien:SetAttribute("Uderzenia", ile)
	if koniec then
		kamien:SetAttribute("Zdjety", true)
		blokada.CanCollide = false
		blokada.CanQuery = false
	end
end)

-- SKIP ROOM / PHASE z panelu tworcy (TeleportSerwer): caly kamien odpada od razu.
-- Zwraca false, gdy kamienia juz nie ma.
local pominKamien = Instance.new("BindableFunction")
pominKamien.Name = "PominKamien"
pominKamien.OnInvoke = function()
	if kamien:GetAttribute("Zdjety") then return false end
	local odpada = table.clone(kawalki)
	table.clear(kawalki)
	zdarzenie:FireAllClients(odpada, blokada.Position, true)
	for _, kawalek in odpada do task.delay(1, kawalek.Destroy, kawalek) end
	kamien:SetAttribute("Uderzenia", UDERZENIA)
	kamien:SetAttribute("Zdjety", true)
	blokada.CanCollide = false
	blokada.CanQuery = false
	return true
end
pominKamien.Parent = game:GetService("ServerStorage")

Players.PlayerRemoving:Connect(function(gracz) ostatnio[gracz] = nil end)
