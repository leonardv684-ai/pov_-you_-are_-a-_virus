-- ServerScriptService.KamienSerwer (Script)
-- Usta: Dental Scraper jest wbity w jedna z 8 schowanych grud kamienia (Workspace.GrudySkrobaka), a gracz zdrapuje nim kamien nazebny,
-- ktory zarosl ranke w dziasle. Gdy kamien zniknie, droga do krwiobiegu jest otwarta dla wszystkich.
-- Drugi kamien (Workspace.KamienOczy, na samej gorze nosa) zamyka wejscie do oczu i wymaga skrobaka poziomu 2.
-- Poziom skrobaka to atrybut Poziom na narzedziu (brak = 1), a kamienia atrybut Poziom na modelu.
-- Machniecie i efekty: SkrobakKlient (w narzedziu) i KamienKlient.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NAZWA = "Dental Scraper"
local UDERZENIA = 9 -- tyle skrobniec zdejmuje caly kamien
local PRZERWA = 0.35
local ZASIEG = 9 -- od gracza do kamienia

local wzor = ReplicatedStorage:WaitForChild(NAZWA)
local function przygotuj(model)
	model:SetAttribute("Potrzeba", UDERZENIA)
	model:SetAttribute("Uderzenia", 0)
	return { model = model, blokada = model:WaitForChild("Blokada"), kawalki = model:WaitForChild("Kawalki"):GetChildren() }
end
local usta = przygotuj(workspace:WaitForChild("KamienNazebny"))
local kamienie = { usta, przygotuj(workspace:WaitForChild("KamienOczy")) }

local function otworz(kamien)
	kamien.model:SetAttribute("Zdjety", true)
	kamien.blokada.CanCollide = false
	kamien.blokada.CanQuery = false
end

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
local function postaw(miejsce)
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
	model:PivotTo(miejsce * CFrame.Angles(0, 0, math.rad(50)))

	-- bez swiatla i z krotkim promptem, zeby trzeba go bylo poszukac
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = NAZWA
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(daj)
	prompt.Parent = model.PrimaryPart
	model.Parent = workspace
end

local miejsca = workspace:WaitForChild("PozycjeSkrobaka"):GetChildren()
postaw(miejsca[math.random(#miejsca)].CFrame)

----------------------------------------------------------------- skrobanie

local ostatnio = {}

-- kamien w zasiegu gracza i najblizszy punkt na nim
local function kamienPrzy(pozycja)
	for _, kamien in kamienie do
		if not kamien.model:GetAttribute("Zdjety") then
			local blokada = kamien.blokada
			local polowa = blokada.Size / 2
			local punkt = blokada.CFrame * blokada.CFrame:PointToObjectSpace(pozycja):Max(-polowa):Min(polowa)
			if (punkt - pozycja).Magnitude <= ZASIEG then return kamien, punkt end
		end
	end
	return nil
end

zdarzenie.OnServerEvent:Connect(function(gracz)
	local postac, _, root = zywy(gracz)
	local tool = postac and postac:FindFirstChild(NAZWA)
	if not tool then return end
	local teraz = os.clock()
	if ostatnio[gracz] and teraz - ostatnio[gracz] < PRZERWA then return end
	local kamien, punkt = kamienPrzy(root.Position)
	if not kamien then return end
	ostatnio[gracz] = teraz

	if (tool:GetAttribute("Poziom") or 1) < (kamien.model:GetAttribute("Poziom") or 1) then
		zdarzenie:FireClient(gracz, {}, punkt, false, kamien.model) -- za slaby skrobak: nic nie odpada
		return
	end

	local kawalki = kamien.kawalki
	local ile = kamien.model:GetAttribute("Uderzenia") + 1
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
	kamien.model:SetAttribute("Uderzenia", ile)
	if koniec then otworz(kamien) end
end)

-- SKIP ROOM / PHASE z panelu tworcy (TeleportSerwer): caly kamien odpada od razu.
-- Zwraca false, gdy kamienia juz nie ma.
local pominKamien = Instance.new("BindableFunction")
pominKamien.Name = "PominKamien"
pominKamien.OnInvoke = function()
	if usta.model:GetAttribute("Zdjety") then return false end
	local odpada = table.clone(usta.kawalki)
	table.clear(usta.kawalki)
	zdarzenie:FireAllClients(odpada, usta.blokada.Position, true)
	for _, kawalek in odpada do task.delay(1, kawalek.Destroy, kawalek) end
	usta.model:SetAttribute("Uderzenia", UDERZENIA)
	otworz(usta)
	return true
end
pominKamien.Parent = game:GetService("ServerStorage")

Players.PlayerRemoving:Connect(function(gracz) ostatnio[gracz] = nil end)
