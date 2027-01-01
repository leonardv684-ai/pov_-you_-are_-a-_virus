-- ServerScriptService.UpuszczanieSerwer (Script)
-- Gracz upuszcza przedmiot trzymany w rece (UpuszczanieKlient), a potem kazdy moze go podniesc promptem.
-- Dziala na kazdym narzedziu (Tool): mlotek, miecz, wykalaczka, potki i nastepne, bez dopisywania.
-- Po smierci wszystko, co gracz mial w rece i w plecaku, wypada na ziemie tam, gdzie zginal. Trzeba tam wrocic i to podniesc.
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
local NA_GRACZA = 40 -- wiecej lezacych od jednego gracza: najstarszy znika
local RAZEM = 150
local SKROBAK = "Dental Scraper"
local PRZECHYL = CFrame.Angles(0, 0, math.rad(35))

local zdarzenie = Instance.new("RemoteEvent")
zdarzenie.Name = "UpuscPrzedmiot"
zdarzenie.Parent = ReplicatedStorage

local folder = Instance.new("Folder")
folder.Name = "Upuszczone"
folder.Parent = workspace

local lezace = {} -- od najstarszego: { tool, model, kto, podloga, punkt }
local ostatnio = {} -- [gracz] = kiedy upuscil
local bezpiecznie = {} -- [gracz] = ostatnie miejsce z podloga pod spodem: tam leza rzeczy, gdy ktos wypadnie poza mape
local spoiny = {} -- [tool] = opis spoin z chwili wziecia do reki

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

-- Smierc niszczy wszystkie spoiny w postaci, takze w trzymanym narzedziu, wiec zapamietujemy je wczesniej.
local function zapamietajSpoiny(tool)
	local opis = {}
	for _, s in tool:GetDescendants() do
		if s:IsA("JointInstance") and s.Part0 and s.Part1 then
			table.insert(opis, {
				spoina = s, rodzic = s.Parent, klasa = s.ClassName, nazwa = s.Name, atrybuty = s:GetAttributes(),
				c0 = s.C0, c1 = s.C1, part0 = s.Part0, part1 = s.Part1,
			})
		end
	end
	if not spoiny[tool] then tool.Destroying:Once(function() spoiny[tool] = nil end) end
	spoiny[tool] = opis
end

-- odtwarza zniszczone spoiny; koniec poza narzedziem zostaje pusty, az ktos je podniesie
local function naprawSpoiny(tool)
	for _, o in spoiny[tool] or {} do
		local s = o.spoina
		if s.Parent ~= o.rodzic then
			s = Instance.new(o.klasa)
			s.Name, s.C0, s.C1 = o.nazwa, o.c0, o.c1
			for nazwa, wartosc in o.atrybuty do s:SetAttribute(nazwa, wartosc) end
			s.Parent = o.rodzic
		end
		s.Part0 = if o.part0:IsDescendantOf(tool) then o.part0 else nil
		s.Part1 = if o.part1:IsDescendantOf(tool) then o.part1 else nil
	end
	spoiny[tool] = nil
	przyczep(tool, nil)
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

-- Miejsce dla i-tej rzeczy po smierci: coraz dalej wokol srodka, ale nie za sciana i nie w dziurze.
-- W samym srodku lezy cialo (SmiercSerwer) i tam tez jest E, wiec rzeczy zaczynaja sie kawalek od niego.
local function miejsceObok(srodek, pod, i, params)
	if not pod then return pod end
	local kat = i * 2.4
	local kierunek = Vector3.new(math.cos(kat), 0, math.sin(kat))
	local daleko = 2 * math.sqrt(i + 3)
	local sciana = workspace:Raycast(srodek, kierunek * (daleko + 1.5), params)
	if sciana then daleko = math.max(sciana.Distance - 1.5, 0) end
	local trafienie = wDol(srodek + kierunek * daleko, params)
	return if trafienie and trafienie.Distance <= pod.Distance + GLEBOKO then trafienie else pod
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
		if rzecz.kto == kto or (not kto and rzecz.kto ~= 0) then -- bandaz z mapy (kto = 0) zostaje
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

local function zostaw(gracz, tool, model, prompt, podloga, zapas)
	local ile = 0
	for _, rzecz in lezace do
		if rzecz.kto == gracz.UserId then ile += 1 end
	end
	if ile >= NA_GRACZA then usunNajstarszy(gracz.UserId) end
	if #lezace >= RAZEM then usunNajstarszy() end

	local rzecz = { tool = tool, model = model, kto = gracz.UserId }
	poloz(rzecz, podloga, zapas)
	table.insert(lezace, rzecz)
	prompt.Triggered:Connect(function(kto) podnies(rzecz, kto) end)
	model.Parent = folder
end

-- Ulepszony skrobak KamienSerwer sam oddaje po odrodzeniu, wiec nie wypada, bo po kazdej smierci bylby jeden wiecej.
local function samWroci(gracz, tool)
	local poziom = gracz:GetAttribute("PoziomSkrobaka") or 1
	return tool.Name == SKROBAK and poziom >= 2 and (tool:GetAttribute("Poziom") or 1) <= poziom
end

-- Smierc: wszystko z reki i z plecaka lezy tam, gdzie gracz zginal. Bez tego Roblox kasuje to przy odrodzeniu.
local function wysypWszystko(gracz, postac)
	local rzeczy = {}
	for _, skad in { postac, gracz:FindFirstChildOfClass("Backpack") } do
		for _, tool in skad:GetChildren() do
			-- miecz pozyczony na level 04 (IAV_Loan) zabiera ten level
			if tool:IsA("Tool") and not tool:GetAttribute("IAV_Loan") and not samWroci(gracz, tool) then
				table.insert(rzeczy, tool)
			end
		end
	end
	if #rzeczy == 0 then return end
	local root = postac:FindFirstChild("HumanoidRootPart")
	local srodek = root and root.Position
	for _, tool in rzeczy do
		tool.Parent = nil
		tool:SetAttribute("Pije", nil)
	end
	task.wait() -- panel admina oddaje w tym czasie wyglad przedmiotom niewidzialnego

	local params = parametry()
	local pod = srodek and wDol(srodek, params)
	if not pod and bezpiecznie[gracz] then -- wypadl poza mape
		srodek = bezpiecznie[gracz]
		pod = wDol(srodek, params)
	end
	if not srodek then return end
	for i, tool in rzeczy do
		naprawSpoiny(tool)
		local model, prompt = zrobWyglad(tool)
		if model then zostaw(gracz, tool, model, prompt, miejsceObok(srodek, pod, i, params), srodek) end
	end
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
	zostaw(gracz, tool, model, prompt, miejsce(root))
end

zdarzenie.OnServerEvent:Connect(upusc)

-- Inne skrypty klada tak przedmiot, ktorego nikt nie upuscil (bandaz: BandazSerwer i BrzuchSerwer). punkt: troche nad podloga.
local NIKT = { UserId = 0 }
local polozPrzedmiot = Instance.new("BindableEvent")
polozPrzedmiot.Name = "PolozPrzedmiot"
polozPrzedmiot.Event:Connect(function(tool, punkt)
	local model, prompt = zrobWyglad(tool)
	if model then zostaw(NIKT, tool, model, prompt, wDol(punkt, parametry()), punkt) end
end)
polozPrzedmiot.Parent = game:GetService("ServerStorage")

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

-- gdzie gracz ostatnio mial podloge pod soba
task.spawn(function()
	while true do
		task.wait(0.5)
		local params = parametry()
		for _, gracz in Players:GetPlayers() do
			local _, _, root = zywy(gracz)
			local pod = root and wDol(root.Position, params)
			if pod and pod.Distance <= GLEBOKO then
				bezpiecznie[gracz] = root.Position
				gracz:SetAttribute("OstatniaPodloga", root.Position) -- SmiercSerwer: gdzie polozyc cialo
			end
		end
	end
end)

----------------------------------------------------------------- gracze

-- Zwykle upuszczanie Robloxa zostawialoby narzedzie przyczepione do gracza, wiec je wylaczamy.
local function wylaczZwykle(dziecko)
	if not dziecko:IsA("Tool") then return end
	dziecko.CanBeDropped = false
	zapamietajSpoiny(dziecko)
end
local function nowaPostac(gracz, postac)
	postac.ChildAdded:Connect(wylaczZwykle)
	for _, dziecko in postac:GetChildren() do wylaczZwykle(dziecko) end
	local hum = postac:WaitForChild("Humanoid", 10)
	if hum then hum.Died:Once(function() wysypWszystko(gracz, postac) end) end
end
local function nowyGracz(gracz)
	gracz.CharacterAdded:Connect(function(postac) nowaPostac(gracz, postac) end)
	if gracz.Character then nowaPostac(gracz, gracz.Character) end
end
Players.PlayerAdded:Connect(nowyGracz)
for _, gracz in Players:GetPlayers() do task.spawn(nowyGracz, gracz) end
Players.PlayerRemoving:Connect(function(gracz) ostatnio[gracz], bezpiecznie[gracz] = nil, nil end)
