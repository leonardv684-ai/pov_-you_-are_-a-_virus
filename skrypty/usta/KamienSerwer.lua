-- ServerScriptService.KamienSerwer (Script)
-- Usta: Dental Scraper jest wbity w jedna z 8 schowanych grud kamienia (Workspace.GrudySkrobaka), a gracz zdrapuje nim kamien nazebny,
-- ktory zarosl ranke w dziasle. Gdy kamien zniknie, droga do krwiobiegu jest otwarta dla wszystkich.
-- Drugi kamien (Workspace.KamienOczy, na samej gorze nosa) zamyka wejscie do oczu i wymaga skrobaka poziomu 2.
-- Trzeci (Workspace.KamienUszy, w oczach na szczycie tunelu) zamyka droge do uszu i wymaga poziomu 3, czyli nagrody za jelita (JelitaSerwer).
-- KamienLewaReka i KamienPrawaReka (brzuch, przejscia do rak) tez wymagaja poziomu 3, a prawy jeszcze przejscia lewej reki (atrybut Wymaga).
-- Poziom skrobaka to atrybut Poziom na narzedziu (brak = 1), a kamienia atrybut Poziom na modelu.
-- Poziom 2 daje atrybut gracza PoziomSkrobaka (BrzuchSerwer, gdy guma sie rozpusci, i TeleportSerwer): kazdy jego skrobak
-- robi sie zloty, a gdy nie ma zadnego, dostaje nowy, takze po smierci.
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
local kamienie = { usta, przygotuj(workspace:WaitForChild("KamienOczy")), przygotuj(workspace:WaitForChild("KamienUszy")),
	przygotuj(workspace:WaitForChild("KamienLewaReka")), przygotuj(workspace:WaitForChild("KamienPrawaReka")) }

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

local WYGLAD = { -- [poziom] = ostrze, uchwyt, pierscien
	[2] = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(125, 60, 215), Color3.fromRGB(75, 30, 140) }, -- zloty
	[3] = { Color3.fromRGB(90, 240, 255), Color3.fromRGB(200, 30, 50), Color3.fromRGB(110, 10, 30) }, -- diamentowy
}
local function ustawPoziom(tool, poziom)
	if poziom < 2 or tool.Name ~= NAZWA or not tool:IsA("Tool") or tool:GetAttribute("Poziom") == poziom then return end
	local W = WYGLAD[math.min(poziom, 3)] -- nie #WYGLAD: tabela zaczyna sie od 2, wiec jej dlugosc to 0
	tool:SetAttribute("Poziom", poziom)
	tool.ToolTip = NAZWA .. " - LEVEL " .. poziom
	for _, c in tool:GetChildren() do
		if c.Name == "Uchwyt" then
			c.Color = W[2]
		elseif c.Name == "Pierscien" then
			c.Color = W[3]
		elseif c:IsA("BasePart") and c.Material == Enum.Material.Metal then
			c.Color = W[1]
		end
	end
	local czubek = tool:FindFirstChild("Czubek")
	local blask = czubek and czubek:FindFirstChild("Blask") or Instance.new("PointLight")
	blask.Name, blask.Color, blask.Range, blask.Brightness = "Blask", W[1], 7, 0.8
	blask.Parent = czubek
end

local function ulepsz(gracz, tool) ustawPoziom(tool, gracz:GetAttribute("PoziomSkrobaka") or 1) end

-- Panel admina (zakladka Give) daje skrobak tak samo, jak podniesienie go z grudy, w wybranym poziomie.
-- Inny poziom zastepuje skrobak, ktory gracz juz ma. Postep gracza (PoziomSkrobaka) sie nie zmienia.
task.spawn(function()
	game:GetService("ServerStorage"):WaitForChild("PanelDaj"):WaitForChild(NAZWA).OnInvoke = function(gracz, _, poziom)
		local postac = zywy(gracz)
		local plecak = gracz:FindFirstChildOfClass("Backpack")
		if not (postac and plecak) then return end
		local stary = postac:FindFirstChild(NAZWA) or plecak:FindFirstChild(NAZWA)
		if stary then stary:Destroy() end
		daj(gracz)
		local nowy = postac:FindFirstChild(NAZWA) or plecak:FindFirstChild(NAZWA)
		if nowy then ustawPoziom(nowy, poziom) end
	end
end)

local function dajUlepszony(gracz)
	if (gracz:GetAttribute("PoziomSkrobaka") or 1) < 2 then return end
	local postac, _, root = zywy(gracz)
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	if not (postac and plecak) then return end
	local tool = postac:FindFirstChild(NAZWA) or plecak:FindFirstChild(NAZWA)
	if not tool then
		tool = wzor:Clone()
		tool.Handle.Weld.Part1 = root
		tool.Parent = plecak
	end
	ulepsz(gracz, tool)
end

local function pilnuj(gracz)
	local function nowaPostac(postac)
		postac:WaitForChild("HumanoidRootPart", 10)
		local plecak = gracz:WaitForChild("Backpack", 10)
		if not plecak or gracz.Character ~= postac then return end
		plecak.ChildAdded:Connect(function(rzecz) ulepsz(gracz, rzecz) end) -- podniesiony skrobak najpierw trafia do plecaka
		dajUlepszony(gracz)
	end
	gracz.CharacterAdded:Connect(nowaPostac)
	gracz:GetAttributeChangedSignal("PoziomSkrobaka"):Connect(function() dajUlepszony(gracz) end)
	if gracz.Character then nowaPostac(gracz.Character) end
end
Players.PlayerAdded:Connect(pilnuj)
for _, gracz in Players:GetPlayers() do task.spawn(pilnuj, gracz) end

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

	local wymaga = kamien.model:GetAttribute("Wymaga")
	if (tool:GetAttribute("Poziom") or 1) < (kamien.model:GetAttribute("Poziom") or 1) or (wymaga and not gracz:GetAttribute(wymaga)) then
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
