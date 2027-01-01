-- ServerScriptService.SmiercSerwer (Script)
-- Gracz dostaje postac tylko raz, po wejsciu do gry. Kto zginie, juz sie nie odradza: dostaje atrybut Zginal,
-- a ekran smierci pokazuje mu SmiercKlient. Raz na gre moze sie odrodzic za Robuxy: ma na to 20 sekund (atrybut OdrodzenieDo).
-- Inny gracz moze go tez uratowac przy jego ciele, bez limitu czasu: bandazem z ekwipunku (za darmo, bandaz znika) albo za Robuxy (kazdy raz na gre).
-- Po kazdym odrodzeniu gracz wstaje tam, gdzie zginal, i przez TARCZA sekund nic mu nie zabiera HP.
-- Wyjatek: admin, ktory wlaczyl w panelu No Death Screen (atrybut AdminNoDeathScreen), odradza sie bez ekranu smierci.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RESPAWN = 3758351231 -- produkt "Respawn", cene zmienia sie w Creator Hub
local BANDAZ = 3758357464 -- produkt "Bandage"
local NA_DECYZJE = 20 -- sekundy na klikniecie
local EKRAN_PO = 1 -- po tylu sekundach od smierci SmiercKlient pokazuje ekran, dopiero wtedy rusza czas
local TARCZA = 2 -- tyle sekund po odrodzeniu gracz jest niesmiertelny
local CZEKA_NA_WCZYTANIE = 60 -- najdluzej tyle sekund czekamy, az gra sie wczyta (reklama przed gra tez liczy sie do wczytywania)

Players.CharacterAutoLoads = false

local function pilnuj(gracz, postac)
	local hum = postac:FindFirstChildOfClass("Humanoid") or postac:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.BreakJointsOnDeath = false -- cialo zostaje w calosci, zanim zostawCialo je polozy
	local function zginal()
		if gracz:GetAttribute("AdminNoDeathScreen") then task.wait(Players.RespawnTime) end
		if gracz.Character == postac then gracz:SetAttribute("Zginal", true) end -- admina od razu odradza wskrzes
	end
	hum.Died:Once(zginal)
	if hum.Health <= 0 then zginal() end
end

-- dziala tez, gdy admin wlaczy No Death Screen juz na ekranie smierci
local function wskrzes(gracz)
	if gracz:GetAttribute("Zginal") and gracz:GetAttribute("AdminNoDeathScreen") then
		gracz:SetAttribute("Zginal", nil)
		gracz:LoadCharacterAsync()
	end
end

----------------------------------------------------------------- ozywanie

-- lezy: miejsce, gdzie lezy cialo. Gdyby go nie bylo, skrypt levelu sam odstawia gracza na start pokoju.
local function ozyw(gracz, lezy)
	if lezy then gracz:SetAttribute("WstajeTutaj", true) end -- skrypty leveli go wtedy nie przenosza
	gracz:SetAttribute("Zginal", nil)
	local ok = pcall(function() gracz:LoadCharacterAsync() end)
	if not ok then
		gracz:SetAttribute("WstajeTutaj", nil)
		if gracz.Parent then gracz:SetAttribute("Zginal", true) end
		return false
	end
	if lezy then
		task.spawn(function()
			local postac = gracz.Character
			local root = postac and postac:WaitForChild("HumanoidRootPart", 10)
			if root then
				local tarcza = Instance.new("ForceField")
				tarcza.Parent = postac
				pcall(function() gracz:RequestStreamAroundAsync(lezy, 5) end)
				task.wait(0.2) -- TeleportSerwer ustawia w tym czasie PrimaryPart
				if postac.Parent then postac:PivotTo(CFrame.new(lezy + Vector3.new(0, 1.5, 0))) end
				task.delay(TARCZA, tarcza.Destroy, tarcza) -- czas liczy sie od wstania
			end
			gracz:SetAttribute("WstajeTutaj", nil)
		end)
	end
	return true
end

----------------------------------------------------------------- cialo zmarlego i bandaz

local ciala = {} -- [gracz] = { znacznik, punkt }

local function zabierzCialo(gracz)
	if ciala[gracz] then ciala[gracz].znacznik:Destroy() end
	ciala[gracz] = nil
end

-- podloga pod miejscem smierci, a gdy jej nie ma (wypadl poza mape), ostatnie miejsce, gdzie gracz ja mial
local function gdzieLezy(gracz, root)
	local pomijane = {}
	for _, inny in Players:GetPlayers() do table.insert(pomijane, inny.Character) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = pomijane
	params.RespectCanCollide = true
	local zapas = gracz:GetAttribute("OstatniaPodloga")
	for _, od in { root and root.Position or zapas, zapas } do
		local podloga = workspace:Raycast(od, Vector3.new(0, -150, 0), params)
		if podloga then return podloga.Position + Vector3.new(0, 1.7, 0) end
	end
	return zapas or (root and root.Position)
end

-- cialo zostaje w miejscu, lezy na boku i nikogo nie blokuje
local function poloz(postac, punkt)
	for _, czesc in postac:GetDescendants() do
		if not czesc:IsA("BasePart") or czesc:FindFirstAncestorWhichIsA("Tool") then continue end
		for _, staw in czesc:GetJoints() do -- np. przyczepienie do kupy w jelitach, inaczej ona tez by stanela
			if staw:IsA("JointInstance") and not (staw.Part0 and staw.Part1 and staw.Part0:IsDescendantOf(postac) and staw.Part1:IsDescendantOf(postac)) then
				staw:Destroy()
			end
		end
		czesc.Anchored, czesc.CanCollide = true, false
	end
	postac:PivotTo(CFrame.new(punkt) * CFrame.Angles(0, 0, math.rad(100)))
end

local lecz -- nizej
local function zostawCialo(gracz)
	task.wait(0.3) -- skrypty leveli koncza w tym czasie swoje (upuszczanie rzeczy, zsiadanie z kupy)
	if not gracz.Parent or not gracz:GetAttribute("Zginal") or ciala[gracz] then return end
	local postac = gracz.Character
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	local punkt = gdzieLezy(gracz, root)
	if not punkt then return end
	if root then poloz(postac, punkt) end

	local znacznik = Instance.new("Part")
	znacznik.Name, znacznik.Size, znacznik.CFrame = "CialoGracza", Vector3.one, CFrame.new(punkt)
	znacznik.Anchored, znacznik.Transparency = true, 1
	znacznik.CanCollide, znacznik.CanQuery, znacznik.CanTouch = false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Heal", gracz.DisplayName
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 1, 12, false
	prompt:AddTag("Bandaz") -- BandazKlient wpisuje cene albo "Use bandage" i chowa go temu, kto nie moze juz leczyc
	prompt.Triggered:Connect(function(kto) lecz(kto, gracz) end)
	prompt.Parent = znacznik
	znacznik.Parent = workspace
	ciala[gracz] = { znacznik = znacznik, punkt = punkt }
end

----------------------------------------------------------------- zakupy: odrodzenie siebie i bandaz, kazde raz na gre

local uzyte = { [RESPAWN] = {}, [BANDAZ] = {} } -- [produkt][UserId] = true
local kupuje = {} -- [gracz] = true: ma otwarte okno zakupu odrodzenia albo czekamy na rachunek
local ratuje = {} -- [gracz] = kogo ratuje bandazem, za ktory wlasnie placi
local zaplacone = { [RESPAWN] = {}, [BANDAZ] = {} } -- [produkt][gracz] = { PurchaseId }: kupione, jeszcze nieuzyte
local oddane = {} -- [PurchaseId] = true
local ATRYBUT = { [RESPAWN] = "MaOdrodzenie", [BANDAZ] = "MaBandaz" } -- klient pisze wtedy, ze to juz zaplacone

local prosba = Instance.new("RemoteEvent") -- klient: "kliknalem RESPAWN"
prosba.Name = "OdrodzenieZaRobuxy"
prosba:SetAttribute("Produkt", RESPAWN)
prosba:SetAttribute("Bandaz", BANDAZ)
prosba.Parent = ReplicatedStorage

local function odrodzSiebie(gracz)
	local id = gracz.UserId
	if uzyte[RESPAWN][id] or not gracz:GetAttribute("Zginal") then return false end
	uzyte[RESPAWN][id] = true
	if ozyw(gracz, ciala[gracz] and ciala[gracz].punkt) then return true end
	uzyte[RESPAWN][id] = nil
	return false
end

-- kupiony, raz na gre
local function uzyjBandaza(gracz, cel)
	local id, cialo = gracz.UserId, cel and ciala[cel]
	if uzyte[BANDAZ][id] or not cialo or not cel.Parent or not cel:GetAttribute("Zginal") then return false end
	uzyte[BANDAZ][id] = true
	if ozyw(cel, cialo.punkt) then
		gracz:SetAttribute("BandazUzyty", true)
		return true
	end
	uzyte[BANDAZ][id] = nil
	return false
end

-- znaleziony na mapie albo z tabletki: za darmo, nie liczy sie do limitu, znika po uzyciu
local function uzyjZnalezionego(tool, cel)
	local cialo = ciala[cel]
	if not cialo or not cel.Parent or not cel:GetAttribute("Zginal") then return end
	local skad = tool.Parent
	tool.Parent = nil -- od razu, zeby jednym bandazem nie uratowac dwoch osob
	if ozyw(cel, cialo.punkt) then
		tool:Destroy()
	else
		tool.Parent = skad
	end
end

-- zuzywa zakup, ktory czekal na gracza; ProcessReceipt zobaczy go w "oddane" i wtedy go przyjmie
local function zZapasu(gracz, produkt, uzyj)
	local lista = zaplacone[produkt][gracz]
	if not lista or not lista[1] then return false end
	local id = table.remove(lista, 1)
	if uzyj() then
		oddane[id] = true
	else
		table.insert(lista, 1, id)
	end
	gracz:SetAttribute(ATRYBUT[produkt], #lista > 0 or nil)
	return true
end

-- koniec czasu zamyka oferte, ale nie temu, kto wlasnie placi
local function zamknijPoCzasie(gracz)
	local koniec = gracz:GetAttribute("OdrodzenieDo")
	if koniec and not kupuje[gracz] and workspace:GetServerTimeNow() >= koniec then gracz:SetAttribute("OdrodzenieDo", nil) end
end

local function oferta(gracz)
	if not gracz:GetAttribute("Zginal") then
		kupuje[gracz] = nil
		gracz:SetAttribute("OdrodzenieDo", nil)
		zabierzCialo(gracz)
	elseif not gracz:GetAttribute("AdminNoDeathScreen") then
		task.spawn(zostawCialo, gracz)
		if uzyte[RESPAWN][gracz.UserId] then return end
		gracz:SetAttribute("OdrodzenieDo", workspace:GetServerTimeNow() + EKRAN_PO + NA_DECYZJE)
		task.delay(EKRAN_PO + NA_DECYZJE + 0.1, zamknijPoCzasie, gracz)
	end
end

prosba.OnServerEvent:Connect(function(gracz)
	local koniec = gracz:GetAttribute("OdrodzenieDo")
	if not koniec or kupuje[gracz] or workspace:GetServerTimeNow() > koniec then return end
	if zZapasu(gracz, RESPAWN, function() return odrodzSiebie(gracz) end) then return end
	kupuje[gracz] = true
	local ok = pcall(function() MarketplaceService:PromptProductPurchase(gracz, RESPAWN) end)
	if not ok then
		kupuje[gracz] = nil
		zamknijPoCzasie(gracz)
	end
end)

function lecz(gracz, cel)
	local postac, plecak = gracz.Character, gracz:FindFirstChildOfClass("Backpack")
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	if gracz == cel or not hum or hum.Health <= 0 then return end
	local tool = postac:FindFirstChild("Bandage") or (plecak and plecak:FindFirstChild("Bandage"))
	if tool then
		uzyjZnalezionego(tool, cel)
		return
	end
	if uzyte[BANDAZ][gracz.UserId] or ratuje[gracz] then return end
	if zZapasu(gracz, BANDAZ, function() return uzyjBandaza(gracz, cel) end) then return end
	ratuje[gracz] = cel
	local ok = pcall(function() MarketplaceService:PromptProductPurchase(gracz, BANDAZ) end)
	if not ok then ratuje[gracz] = nil end
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, produkt, kupil)
	local gracz = Players:GetPlayerByUserId(userId)
	if not gracz or not uzyte[produkt] then return end
	if kupil then task.wait(30) end -- rachunek przychodzi osobno, do ProcessReceipt
	if produkt == BANDAZ then
		ratuje[gracz] = nil
	else
		kupuje[gracz] = nil
		if gracz.Parent then zamknijPoCzasie(gracz) end
	end
end)

-- Roblox nie zwraca Robuxow za nieprzyjety zakup. Gdy nie da sie go od razu uzyc (np. ktos inny juz uratowal zmarlego),
-- zakup czeka na gracza i nastepnym razem nic nie kosztuje. Rachunek przyjmujemy dopiero po uzyciu, wiec gdy gracz
-- wyjdzie, Roblox przysle go jeszcze raz w nastepnej grze.
-- Zabki sprzedaje tylko lobby (skrypt Products), wiec tutaj zostaja nieprzyjete i czekaja na lobby.
MarketplaceService.ProcessReceipt = function(rachunek)
	local Decyzja = Enum.ProductPurchaseDecision
	local id, produkt = rachunek.PurchaseId, rachunek.ProductId
	if oddane[id] then return Decyzja.PurchaseGranted end
	local gracz = Players:GetPlayerByUserId(rachunek.PlayerId)
	if not uzyte[produkt] or not gracz then return Decyzja.NotProcessedYet end

	local udane
	if produkt == BANDAZ then
		local cel = ratuje[gracz]
		ratuje[gracz] = nil
		udane = uzyjBandaza(gracz, cel)
	else
		udane = odrodzSiebie(gracz)
	end
	if udane then
		oddane[id] = true
		return Decyzja.PurchaseGranted
	end

	local lista = zaplacone[produkt][gracz] or {}
	zaplacone[produkt][gracz] = lista
	if not table.find(lista, id) then table.insert(lista, id) end
	gracz:SetAttribute(ATRYBUT[produkt], true)
	while gracz.Parent and not oddane[id] do task.wait(0.5) end
	return if oddane[id] then Decyzja.PurchaseGranted else Decyzja.NotProcessedYet
end

Players.PlayerRemoving:Connect(function(gracz)
	zabierzCialo(gracz)
	kupuje[gracz], ratuje[gracz] = nil, nil
	for _, lista in zaplacone do lista[gracz] = nil end
end)

-- smierc jest na zawsze, wiec postac pojawia sie dopiero, gdy gracz widzi gre
local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(function(postac) pilnuj(gracz, postac) end)
	gracz:GetAttributeChangedSignal("Zginal"):Connect(function()
		wskrzes(gracz)
		oferta(gracz)
	end)
	gracz:GetAttributeChangedSignal("AdminNoDeathScreen"):Connect(function() wskrzes(gracz) end)
	if gracz.Character then pilnuj(gracz, gracz.Character) return end
	local koniec = os.clock() + CZEKA_NA_WCZYTANIE
	while gracz.Presence ~= Enum.PlayerPresence.Connected and os.clock() < koniec do
		task.wait(0.1)
		if not gracz.Parent then return end
	end
	if not gracz.Character then gracz:LoadCharacterAsync() end
end
Players.PlayerAdded:Connect(dodajGracza)
for _, gracz in Players:GetPlayers() do task.spawn(dodajGracza, gracz) end
