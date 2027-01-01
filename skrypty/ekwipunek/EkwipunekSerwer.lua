-- ServerScriptService.EkwipunekSerwer (Script)
-- Ekwipunek zostaje po smierci. Roblox przy odrodzeniu niszczy plecak razem z cala zawartoscia, wiec kto stal w miejscu
-- i zginal (np. od bakterii w ustach), wracal do gry bez niczego. Tutaj narzedzia czekaja w pamieci (Parent = nil)
-- i wracaja do plecaka nowej postaci, ze swoimi skryptami. Dziala na kazdym narzedziu (Tool), bez dopisywania.
-- Wyjscie z gry dalej kasuje ekwipunek.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local NOWY_PLECAK = 2 -- tyle sekund najwyzej czekamy, az Roblox wymieni stary plecak na nowy

local schowane = {} -- [gracz] = { tool, ... }
local staryPlecak = {} -- [gracz] = plecak, z ktorego zabralismy rzeczy
local spoiny = setmetatable({}, { __mode = "k" }) -- [tool] = opis spoin z chwili wziecia do reki

local function doSchowania(rzecz)
	return rzecz:IsA("Tool") and not rzecz:GetAttribute("IAV_Loan") -- miecz pozyczony na level 04 oddaje i zabiera ten level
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
	spoiny[tool] = opis
end

-- naprawia spoiny i przyczepia narzedzie do nowej postaci (wirus nie ma dloni, wiec trzyma sie HumanoidRootPart)
local function przyczep(tool, root)
	for _, o in spoiny[tool] or {} do
		local s = o.spoina
		if s.Parent ~= o.rodzic then
			s = Instance.new(o.klasa)
			s.Name, s.C0, s.C1 = o.nazwa, o.c0, o.c1
			for nazwa, wartosc in o.atrybuty do s:SetAttribute(nazwa, wartosc) end
			s.Parent = o.rodzic
		end
		-- koniec poza narzedziem to stara postac
		s.Part0 = if o.part0:IsDescendantOf(tool) then o.part0 else root
		s.Part1 = if o.part1:IsDescendantOf(tool) then o.part1 else root
	end
	spoiny[tool] = nil
	for _, s in tool:GetDescendants() do
		if s:IsA("JointInstance") then
			local a = s.Part0 and s.Part0:IsDescendantOf(tool)
			local b = s.Part1 and s.Part1:IsDescendantOf(tool)
			if a and not b then s.Part1 = root elseif b and not a then s.Part0 = root end
		end
	end
	-- blisko gracza, zeby spoina nie szarpnela nim w strone przedmiotu
	local glowna = tool:FindFirstChild("Szklo") or tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true)
	if not glowna then return end
	local przesun = root.Position - glowna.Position
	for _, czesc in tool:GetDescendants() do
		if czesc:IsA("BasePart") then czesc.CFrame += przesun end
	end
end

local function schowaj(gracz, postac)
	if not gracz.Parent then return end -- wychodzi z gry
	local lista = schowane[gracz] or {}
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	for _, miejsce in { plecak or false, postac } do
		if not miejsce then continue end
		for _, rzecz in miejsce:GetChildren() do
			if doSchowania(rzecz) then
				rzecz.Parent = nil
				rzecz:SetAttribute("Pije", nil) -- niedopita potka zostaje pelna
				table.insert(lista, rzecz)
			end
		end
	end
	if #lista > 0 then
		schowane[gracz] = lista
		staryPlecak[gracz] = plecak
	end
end

local function oddaj(gracz, postac)
	if not schowane[gracz] then return end
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	local hum = postac:WaitForChild("Humanoid", 10)
	if not (root and hum) then return end

	local koniec = os.clock() + NOWY_PLECAK
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	while os.clock() < koniec and (not plecak or plecak == staryPlecak[gracz] or not postac:IsDescendantOf(workspace)) do
		task.wait()
		plecak = gracz:FindFirstChildOfClass("Backpack")
	end
	-- zginal znowu albo wyszedl: rzeczy czekaja na nastepna postac
	if not plecak or gracz.Character ~= postac or hum.Health <= 0 then return end

	local lista = schowane[gracz]
	schowane[gracz], staryPlecak[gracz] = nil, nil
	for _, tool in lista or {} do
		-- narzedzia poza potkami mozna miec po jednym, a KamienSerwer mogl juz dac nowy skrobak
		if not CollectionService:HasTag(tool, "PotkaWRece") then
			local drugi = plecak:FindFirstChild(tool.Name) or postac:FindFirstChild(tool.Name)
			if drugi and drugi:IsA("Tool") then drugi:Destroy() end
		end
		przyczep(tool, root)
		tool.Parent = plecak
	end
end

-- Po wygranej w nosie gracz traci stare potki (PotkiSerwer), takze te, ktore czekaja na jego odrodzenie.
ServerStorage:WaitForChild("WymienPotki").Event:Connect(function(gracz)
	local lista = schowane[gracz]
	if not lista then return end
	for i = #lista, 1, -1 do
		if CollectionService:HasTag(lista[i], "PotkaWRece") then table.remove(lista, i):Destroy() end
	end
end)

local function nowaPostac(gracz, postac)
	postac.ChildAdded:Connect(function(rzecz)
		if rzecz:IsA("Tool") then zapamietajSpoiny(rzecz) end
	end)
	for _, rzecz in postac:GetChildren() do
		if rzecz:IsA("Tool") then zapamietajSpoiny(rzecz) end
	end
	task.spawn(oddaj, gracz, postac)
	local hum = postac:WaitForChild("Humanoid", 10)
	if hum then hum.Died:Once(function() schowaj(gracz, postac) end) end
end

local function nowyGracz(gracz)
	gracz.CharacterAdded:Connect(function(postac) nowaPostac(gracz, postac) end)
	-- nowa postac bez smierci (WypadanieSerwer) tez czysci plecak; po zwyklej smierci nie ma tu juz czego chowac
	gracz.CharacterRemoving:Connect(function(postac) schowaj(gracz, postac) end)
	if gracz.Character then nowaPostac(gracz, gracz.Character) end
end
Players.PlayerAdded:Connect(nowyGracz)
for _, gracz in Players:GetPlayers() do task.spawn(nowyGracz, gracz) end

Players.PlayerRemoving:Connect(function(gracz)
	for _, tool in schowane[gracz] or {} do tool:Destroy() end
	schowane[gracz], staryPlecak[gracz] = nil, nil
end)
