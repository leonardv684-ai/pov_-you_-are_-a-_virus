-- ServerScriptService.UpuszczanieSerwer (Script)
-- Gracz upuszcza przedmiot trzymany w rece (UpuszczanieKlient), a potem kazdy moze go podniesc promptem.
-- Dziala na kazdym narzedziu (Tool): mlotek, miecz, wykalaczka, potki i nastepne, bez dopisywania.
-- Na ziemi lezy tylko wyglad. Prawdziwe narzedzie czeka w pamieci (Parent = nil), wiec zachowuje swoje skrypty.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PRZERWA = 0.3 -- sekundy miedzy upuszczeniami
local PRZED_GRACZEM = 4
local NAD_PODLOGA = 0.4
local GLEBOKO = 12 -- jesli przed graczem jest wieksza dziura, przedmiot zostaje pod graczem
local NAJGLEBIEJ = 80
local NA_GRACZA = 15 -- wiecej lezacych od jednego gracza: najstarszy znika
local RAZEM = 60
local PRZECHYL = CFrame.Angles(0, 0, math.rad(35))

local zdarzenie = Instance.new("RemoteEvent")
zdarzenie.Name = "UpuscPrzedmiot"
zdarzenie.Parent = ReplicatedStorage

local folder = Instance.new("Folder")
folder.Name = "Upuszczone"
folder.Parent = workspace

local lezace = {} -- od najstarszego: { tool, model, kto, podloga, punkt }
local ostatnio = {} -- [gracz] = kiedy upuscil

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return postac, hum, root end
	return nil
end

-- Wirus nie ma dloni, wiec narzedzia trzymaja sie HumanoidRootPart spoina z jednym koncem poza narzedziem.
-- root = nil odczepia narzedzie od gracza.
local function przyczep(tool, root)
	for _, spoina in tool:GetDescendants() do
		if spoina:IsA("JointInstance") then
			local a = spoina.Part0 and spoina.Part0:IsDescendantOf(tool)
			local b = spoina.Part1 and spoina.Part1:IsDescendantOf(tool)
			if a and not b then
				spoina.Part1 = root
			elseif b and not a then
				spoina.Part0 = root
			end
		end
	end
end

----------------------------------------------------------------- miejsce na ziemi

local function parametry()
	local pomijane = { folder }
	for _, gracz in Players:GetPlayers() do
		if gracz.Character then table.insert(pomijane, gracz.Character) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = pomijane
	params.RespectCanCollide = true
	return params
end

local function wDol(od, params)
	return workspace:Raycast(od, Vector3.new(0, -NAJGLEBIEJ, 0), params)
end

-- przed graczem, ale nie za sciana i nie w dziurze; zwraca trafienie w podloge i zapasowy punkt
local function miejsce(root)
	local params = parametry()
	local przod = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	przod = if przod.Magnitude > 0.01 then przod.Unit else Vector3.zAxis
	local sciana = workspace:Raycast(root.Position, przod * (PRZED_GRACZEM + 1), params)
	local odleglosc = if sciana then math.clamp(sciana.Distance - 1.5, 0, PRZED_GRACZEM) else PRZED_GRACZEM
	local podGraczem = wDol(root.Position, params)
	local przedNim = wDol(root.Position + przod * odleglosc, params)
	if przedNim and (przedNim.Distance <= GLEBOKO or not podGraczem) then return przedNim end
	return podGraczem, root.Position
end

-- stawia model najnizszym punktem na danej wysokosci
local function postaw(model, punkt)
	local srodek, rozmiar = model:GetBoundingBox()
	local polowa = (math.abs(srodek.RightVector.Y) * rozmiar.X + math.abs(srodek.UpVector.Y) * rozmiar.Y
		+ math.abs(srodek.LookVector.Y) * rozmiar.Z) / 2
	local cel = punkt + Vector3.new(0, polowa + NAD_PODLOGA, 0)
	model:PivotTo(model:GetPivot() + (cel - srodek.Position))
end

local function poloz(rzecz, podloga, zapas)
	local punkt = if podloga then podloga.Position else zapas
	rzecz.podloga = podloga and podloga.Instance
	rzecz.punkt = podloga and podloga.Instance.CFrame:PointToObjectSpace(punkt)
	rzecz.ramka = podloga and podloga.Instance.CFrame
	postaw(rzecz.model, punkt)
end

----------------------------------------------------------------- wyglad na ziemi

local function zrobWyglad(tool)
	local potka = CollectionService:HasTag(tool, "PotkaWRece")
	local kopia = tool:Clone()
	local glowna = kopia:FindFirstChild("Szklo") or kopia:FindFirstChild("Handle") or kopia:FindFirstChildWhichIsA("BasePart", true)
	if not glowna then
		kopia:Destroy()
		return nil
	end

	local model = Instance.new("Model")
	model.Name = tool.Name
	for _, dziecko in kopia:GetChildren() do dziecko.Parent = model end
	kopia:Destroy()
	for _, rzecz in model:GetDescendants() do
		if rzecz:IsA("Weld") and rzecz.Part0 == glowna and rzecz.Part1 then
			rzecz.Part1.CFrame = glowna.CFrame * rzecz.C0 * rzecz.C1:Inverse()
		end
	end
	for _, rzecz in model:GetDescendants() do
		if rzecz:IsA("BasePart") then
			rzecz.Anchored = true
			rzecz.CanCollide, rzecz.CanTouch, rzecz.CanQuery = false, false, false
		elseif rzecz:IsA("LuaSourceContainer") or rzecz:IsA("JointInstance") or rzecz:IsA("WeldConstraint")
			or rzecz:IsA("Sound") or rzecz:IsA("ValueBase") then
			rzecz:Destroy()
		end
	end
	model.PrimaryPart = glowna
	model:PivotTo(if potka then CFrame.new(glowna.Position) else CFrame.new(glowna.Position) * PRZECHYL)
	if potka then CollectionService:AddTag(model, "PotkaLezaca") end -- PotkiKlient kreci jej ikonka

	local swiatlo = Instance.new("PointLight")
	swiatlo.Color = Color3.fromRGB(255, 214, 140)
	swiatlo.Range = 10
	swiatlo.Parent = glowna
	local obrys = Instance.new("Highlight")
	obrys.FillTransparency = 1
	obrys.OutlineColor = Color3.fromRGB(255, 230, 160)
	obrys.DepthMode = Enum.HighlightDepthMode.Occluded
	obrys.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = tool.Name
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = glowna
	return model, prompt
end

----------------------------------------------------------------- upuszczanie i podnoszenie

local function zapomnij(rzecz)
	local i = table.find(lezace, rzecz)
	if not i then return false end
	table.remove(lezace, i)
	rzecz.model:Destroy()
	return true
end

local function usunNajstarszy(kto)
	for _, rzecz in lezace do
		if not kto or rzecz.kto == kto then
			zapomnij(rzecz)
			rzecz.tool:Destroy()
			return
		end
	end
end

local function podnies(rzecz, gracz)
	local postac, hum, root = zywy(gracz)
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	if not (postac and plecak) then return end
	local tool = rzecz.tool
	local potka = CollectionService:HasTag(tool, "PotkaWRece")
	-- potek mozna miec wiele, a mlotek, miecz i wykalaczke po jednym, tak jak przy zwyklym podnoszeniu
	if not potka and (postac:FindFirstChild(tool.Name) or plecak:FindFirstChild(tool.Name)) then
		zdarzenie:FireClient(gracz, "You already have this")
		return
	end
	if not zapomnij(rzecz) then return end -- ktos byl szybszy

	-- najpierw blisko gracza, zeby spoina nie szarpnela nim w strone przedmiotu
	local glowna = tool:FindFirstChild("Szklo") or tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true)
	local przesun = root.Position - glowna.Position
	for _, czesc in tool:GetDescendants() do
		if czesc:IsA("BasePart") then czesc.CFrame += przesun end
	end
	przyczep(tool, root)
	tool.Parent = plecak
	if not potka then hum:EquipTool(tool) end
end

local function upusc(gracz)
	local postac, _, root = zywy(gracz)
	local tool = postac and postac:FindFirstChildOfClass("Tool")
	if not tool then return end
	local teraz = os.clock()
	if ostatnio[gracz] and teraz - ostatnio[gracz] < PRZERWA then return end
	ostatnio[gracz] = teraz

	local model, prompt = zrobWyglad(tool)
	if not model then return end
	tool.Parent = nil
	tool:SetAttribute("Pije", nil) -- upuszczona w trakcie picia potka zostaje pelna
	przyczep(tool, nil)

	local ile = 0
	for _, rzecz in lezace do
		if rzecz.kto == gracz.UserId then ile += 1 end
	end
	if ile >= NA_GRACZA then usunNajstarszy(gracz.UserId) end
	if #lezace >= RAZEM then usunNajstarszy() end

	local rzecz = { tool = tool, model = model, kto = gracz.UserId }
	poloz(rzecz, miejsce(root))
	table.insert(lezace, rzecz)
	prompt.Triggered:Connect(function(kto) podnies(rzecz, kto) end)
	model.Parent = folder
end

zdarzenie.OnServerEvent:Connect(upusc)

-- Po wygranej w nosie gracz traci stare potki (PotkiSerwer), wiec znikaja tez te, ktore upuscil.
game:GetService("ServerStorage"):WaitForChild("WymienPotki").Event:Connect(function(gracz)
	for _, rzecz in table.clone(lezace) do
		if rzecz.kto == gracz.UserId and CollectionService:HasTag(rzecz.tool, "PotkaWRece") then
			zapomnij(rzecz)
			rzecz.tool:Destroy()
		end
	end
end)

-- Jezyk sie rusza, a deski pekaja: przedmiot jedzie z podloga, a gdy ona zniknie, spada nizej.
local zapasCzasu = 0
RunService.Heartbeat:Connect(function(dt)
	zapasCzasu += dt
	if zapasCzasu < 1 / 20 or #lezace == 0 then return end
	zapasCzasu = 0
	for _, rzecz in lezace do
		local podloga = rzecz.podloga
		if not podloga then continue end
		if not podloga:IsDescendantOf(workspace) or not podloga.CanCollide then
			local tu = rzecz.model:GetPivot().Position
			poloz(rzecz, wDol(tu, parametry()), tu)
		elseif podloga.CFrame ~= rzecz.ramka then
			rzecz.ramka = podloga.CFrame
			postaw(rzecz.model, podloga.CFrame * rzecz.punkt)
		end
	end
end)

----------------------------------------------------------------- gracze

-- Zwykle upuszczanie Robloxa zostawialoby narzedzie przyczepione do gracza, wiec je wylaczamy.
local function wylaczZwykle(dziecko)
	if dziecko:IsA("Tool") then dziecko.CanBeDropped = false end
end
local function nowaPostac(postac)
	postac.ChildAdded:Connect(wylaczZwykle)
	for _, dziecko in postac:GetChildren() do wylaczZwykle(dziecko) end
end
local function nowyGracz(gracz)
	gracz.CharacterAdded:Connect(nowaPostac)
	if gracz.Character then nowaPostac(gracz.Character) end
end
Players.PlayerAdded:Connect(nowyGracz)
for _, gracz in Players:GetPlayers() do nowyGracz(gracz) end
Players.PlayerRemoving:Connect(function(gracz) ostatnio[gracz] = nil end)
