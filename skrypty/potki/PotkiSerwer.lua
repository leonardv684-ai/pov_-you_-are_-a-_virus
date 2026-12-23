-- ServerScriptService.PotkiSerwer (Script)
-- Potke podnosi sie promptem do ekwipunku, wyjmuje klawiszem (1, 2, 3...) i pije kliknieciem.
-- Dziala na kazdym modelu z tagiem "Potka". Ustawienia sa w atrybutach modelu:
-- Moc ("Speed", "Jump", "Health"), Procent, Czas (s), Odnowienie (s).
-- Ta sama moc nie sumuje sie: druga taka sama potka tylko odnawia czas, mocniejsza zastepuje slabsza,
-- a slabszej nie da sie wypic, dopoki dziala mocniejsza.
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local SKALA = 0.495 -- potka w rece jest mniejsza niz ta na ziemi
-- polozenie wzgledem gracza (wirus nie ma dloni, wiec potka trzyma sie HumanoidRootPart jak miecz)
local W_RECE = CFrame.new(2.6, 0, -1)
local CZAS_PICIA = 2.1 -- tyle trwa animacja w PotkiAnimacja
local DZWIEKI = {
	Otwieranie = "rbxassetid://10721950",
	Siorbanie = "rbxassetid://10722059",
}

-- kazda funkcja wlacza moc i zwraca funkcje, ktora ja cofa
local MOCE = {}

function MOCE.Speed(hum, mnoznik)
	local baza = hum.WalkSpeed
	hum.WalkSpeed = baza * mnoznik
	local nasza = hum.WalkSpeed
	return function()
		if hum.WalkSpeed == nasza then hum.WalkSpeed = baza end -- inny skrypt mogl ja zmienic
	end
end

-- Strefa "low 67 puca" tez zmienia skok i czyta atrybut SkokMnoznik,
-- dzieki temu wejscie lub wyjscie z pluc w trakcie potki niczego nie psuje.
function MOCE.Jump(hum, mnoznik)
	hum:SetAttribute("SkokMnoznik", mnoznik)
	hum.JumpHeight *= mnoznik
	return function()
		hum:SetAttribute("SkokMnoznik", nil)
		hum.JumpHeight /= mnoznik
	end
end

-- moce jednorazowe: dzialaja od razu, bez czasu i bez cofania
local NATYCHMIAST = {}

-- leczy procent pelnego HP (80 -> 90), nigdy ponad pelne
function NATYCHMIAST.Health(hum, procent)
	hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * procent / 100)
end

local aktywne = setmetatable({}, { __mode = "k" }) -- [humanoid][moc] = { cofnij, numer, procent }

local function wypij(postac, hum, moc, procent, czas)
	if NATYCHMIAST[moc] then
		NATYCHMIAST[moc](hum, procent)
		return
	end
	aktywne[hum] = aktywne[hum] or {}
	local stan = aktywne[hum][moc]
	if stan and stan.procent ~= procent then
		stan.numer += 1 -- uniewaznia koniec poprzedniej potki
		stan.cofnij()
		stan = nil
	end
	if not stan then
		stan = { cofnij = MOCE[moc](hum, 1 + procent / 100), numer = 0, procent = procent }
		aktywne[hum][moc] = stan
	end
	stan.numer += 1
	local numer = stan.numer
	-- licznik na ekranie gracza (PotkiKlient)
	stan.koniec = workspace:GetServerTimeNow() + czas
	postac:SetAttribute("Potka" .. moc, stan.koniec)
	postac:SetAttribute("Potka" .. moc .. "Procent", procent)

	task.delay(czas, function()
		if stan.numer ~= numer then return end -- w miedzyczasie wypito nastepna
		aktywne[hum][moc] = nil
		postac:SetAttribute("Potka" .. moc, nil)
		if hum.Parent and hum.Health > 0 then stan.cofnij() end
	end)
end

-- dlaczego tej potki nie da sie teraz wypic (napis dla gracza) albo nil
local function odmowa(hum, moc, procent, czas)
	if moc == "Health" then
		return hum.Health >= hum.MaxHealth - 0.5 and "HP is full" or nil
	end
	local stan = aktywne[hum] and aktywne[hum][moc]
	if not stan or stan.procent < procent then return nil end
	if stan.procent > procent then return "Stronger potion active" end
	return stan.koniec - workspace:GetServerTimeNow() > czas and "Longer potion active" or nil -- krotsza nie skraca dluzszej
end

local function spawaj(szklo, czesc, nazwa)
	local weld = Instance.new("Weld")
	weld.Name = nazwa
	weld.Part0 = szklo
	weld.Part1 = czesc
	weld.C0 = szklo.CFrame:ToObjectSpace(czesc.CFrame)
	weld:SetAttribute("Baza", weld.C0) -- od tego polozenia PotkiKlient kreci ikonka
	weld.Parent = szklo
end

-- robi z potki stojacej na ziemi przedmiot do ekwipunku
-- (potke mozna upuscic i moze ja podniesc inny gracz: UpuszczanieSerwer, dlatego pijacy to zawsze ten, kto ja trzyma)
local function zrobPrzedmiot(potka, root)
	local model = potka:Clone()
	model:ScaleTo(SKALA)
	local szklo = model.PrimaryPart
	local prompt = szklo:FindFirstChildWhichIsA("ProximityPrompt")
	local ikona = model:FindFirstChild("Ikona")

	local tool = Instance.new("Tool")
	tool.Name = prompt.ObjectText
	tool.ToolTip = "Click to drink"
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	prompt:Destroy()

	for _, czesc in model:GetDescendants() do
		if czesc:IsA("BasePart") then
			czesc.Massless = true
			czesc.RootPriority = -10
			if czesc ~= szklo then
				spawaj(szklo, czesc, ikona and czesc:IsDescendantOf(ikona) and "IkonaWeld" or "Weld")
			end
			czesc.Anchored = false
		end
	end
	for _, dziecko in model:GetChildren() do dziecko.Parent = tool end
	model:Destroy()

	local obrot = szklo.PivotOffset:Inverse()
	local uchwyt = Instance.new("Weld")
	uchwyt.Name = "Uchwyt"
	uchwyt.Part0 = root
	uchwyt.Part1 = szklo
	uchwyt.C0 = W_RECE * obrot
	uchwyt:SetAttribute("Baza", uchwyt.C0)
	uchwyt.Parent = szklo

	for nazwa, id in DZWIEKI do
		local dzwiek = Instance.new("Sound")
		dzwiek.Name = nazwa
		dzwiek.SoundId = id
		dzwiek.RollOffMaxDistance = 60
		dzwiek.Parent = szklo
	end

	local moc = potka:GetAttribute("Moc")
	local procent = potka:GetAttribute("Procent") or 10
	local czas = potka:GetAttribute("Czas") or 10

	-- atrybut Pije (czas klikniecia) uruchamia animacje u wszystkich graczy
	local pijacy = nil
	tool.AncestryChanged:Connect(function()
		if tool:GetAttribute("Pije") and tool.Parent ~= pijacy then -- schowana w trakcie picia: zostaje w ekwipunku
			tool:SetAttribute("Pije", nil)
		end
	end)
	tool.Activated:Connect(function()
		local postac = tool.Parent
		local hum = postac and postac:FindFirstChildOfClass("Humanoid")
		if tool:GetAttribute("Pije") or not hum or hum.Health <= 0 then return end
		local powod = odmowa(hum, moc, procent, czas)
		if powod then -- potka zostaje w ekwipunku, gracz widzi napis
			postac:SetAttribute("PotkaOdmowa", powod)
			postac:SetAttribute("PotkaOdmowaCzas", workspace:GetServerTimeNow())
			return
		end
		pijacy = postac
		local start = workspace:GetServerTimeNow()
		tool:SetAttribute("Pije", start)
		task.wait(CZAS_PICIA)
		if tool:GetAttribute("Pije") ~= start or tool.Parent ~= postac or hum.Health <= 0 then return end
		tool:Destroy()
		wypij(postac, hum, moc, procent, czas)
	end)

	CollectionService:AddTag(tool, "PotkaWRece")
	return tool
end

local podlaczone = {}

local function podlacz(potka)
	if podlaczone[potka] or not potka:IsDescendantOf(workspace) then return end
	local prompt = potka:FindFirstChildWhichIsA("ProximityPrompt", true)
	local moc = potka:GetAttribute("Moc")
	if not (prompt and (MOCE[moc] or NATYCHMIAST[moc])) then
		warn("Potka bez promptu albo z nieznana moca: " .. potka:GetFullName())
		return
	end
	podlaczone[potka] = true
	local rodzic = potka.Parent
	local wolna = true

	prompt.Triggered:Connect(function(gracz)
		local postac = gracz.Character
		local hum = postac and postac:FindFirstChildOfClass("Humanoid")
		local root = postac and postac:FindFirstChild("HumanoidRootPart")
		local plecak = gracz:FindFirstChildOfClass("Backpack")
		if not (wolna and hum and hum.Health > 0 and root and plecak) then return end
		wolna = false
		zrobPrzedmiot(potka, root).Parent = plecak
		potka.Parent = nil
		task.wait(potka:GetAttribute("Odnowienie") or 15)
		potka.Parent = rodzic
		wolna = true
	end)
end

-- Zabiera graczowi wszystkie potki z ekwipunku i z reki, a potem daje nowe (nagroda po walce w nosie).
-- Kto akurat nie zyje, dostaje je po odrodzeniu. Pusta lista nowych: tylko zabiera
-- (po walce nowe leza obok wykalaczki, a przy pominieciu levelu ida do ekwipunku).
ServerStorage:WaitForChild("WymienPotki").Event:Connect(function(gracz, nowe)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then postac = gracz.CharacterAdded:Wait() end
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	local plecak = gracz:WaitForChild("Backpack", 10)
	if not (root and plecak) then return end
	for _, miejsce in { plecak, postac } do
		for _, rzecz in miejsce:GetChildren() do
			if CollectionService:HasTag(rzecz, "PotkaWRece") then rzecz:Destroy() end
		end
	end
	for _, potka in nowe do zrobPrzedmiot(potka, root).Parent = plecak end
end)

-- Dodaje potki do ekwipunku, a stare zostaja (nagroda za level w oczach, OczySerwer). Kto nie zyje, dostaje je po odrodzeniu.
local dajPotki = Instance.new("BindableEvent")
dajPotki.Name = "DajPotki"
dajPotki.Event:Connect(function(gracz, nowe)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then postac = gracz.CharacterAdded:Wait() end
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	local plecak = gracz:WaitForChild("Backpack", 10)
	if not (root and plecak) then return end
	for _, potka in nowe do zrobPrzedmiot(potka, root).Parent = plecak end
end)
dajPotki.Parent = ServerStorage

-- Panel admina (zakladka Give, AdminService) dodaje jedna potke do ekwipunku, a stare zostaja.
-- Kopie od razu na starcie, bo potki z podlogi znikaja po podniesieniu.
local wzory = {}
for _, skad in { "Boksy z potkami", "Potki" } do -- komplet stoi w boksach na arenie, a te z ust moga zniknac z mapy
	for _, potka in workspace:WaitForChild(skad):GetDescendants() do
		if potka:IsA("Model") and potka:GetAttribute("Moc") then wzory[potka.Name] = potka:Clone() end
	end
end
task.spawn(function()
	ServerStorage:WaitForChild("PanelDaj"):WaitForChild("Potka").OnInvoke = function(gracz, nazwa)
		local root = gracz.Character and gracz.Character:FindFirstChild("HumanoidRootPart")
		local plecak = gracz:FindFirstChildOfClass("Backpack")
		if root and plecak and wzory[nazwa] then zrobPrzedmiot(wzory[nazwa], root).Parent = plecak end
	end
end)

CollectionService:GetInstanceAddedSignal("Potka"):Connect(podlacz)
for _, potka in CollectionService:GetTagged("Potka") do podlacz(potka) end
