-- ServerScriptService.SmiercSerwer (Script)
-- Gracz dostaje postac tylko raz, po wejsciu do gry. Kto zginie, juz sie nie odradza: dostaje atrybut Zginal,
-- a ekran smierci pokazuje mu SmiercKlient. Raz na gre moze sie odrodzic za Robuxy: ma na to 20 sekund (atrybut OdrodzenieDo).
-- Wyjatek: admin, ktory wlaczyl w panelu No Death Screen (atrybut AdminNoDeathScreen), odradza sie bez ekranu smierci.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PRODUKT = 3758351231 -- "Respawn", cene zmienia sie w Creator Hub
local NA_DECYZJE = 20 -- sekundy na klikniecie
local EKRAN_PO = 1 -- po tylu sekundach od smierci SmiercKlient pokazuje ekran, dopiero wtedy rusza czas
local CZEKA_NA_WCZYTANIE = 60 -- najdluzej tyle sekund czekamy, az gra sie wczyta (reklama przed gra tez liczy sie do wczytywania)

Players.CharacterAutoLoads = false

local function pilnuj(gracz, postac)
	local hum = postac:FindFirstChildOfClass("Humanoid") or postac:WaitForChild("Humanoid", 10)
	if not hum then return end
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

----------------------------------------------------------------- odrodzenie za Robuxy, raz na gre

local uzyte = {} -- [UserId] = true: juz raz sie odrodzil za Robuxy
local kupuje = {} -- [gracz] = true: ma otwarte okno zakupu albo czekamy na rachunek
local oddane = {} -- [PurchaseId] = true
Players.PlayerRemoving:Connect(function(gracz) kupuje[gracz] = nil end)

local prosba = Instance.new("RemoteEvent") -- klient: "kliknalem RESPAWN"
prosba.Name = "OdrodzenieZaRobuxy"
prosba:SetAttribute("Produkt", PRODUKT)
prosba.Parent = ReplicatedStorage

-- koniec czasu zamyka oferte, ale nie temu, kto wlasnie placi
local function zamknijPoCzasie(gracz)
	local koniec = gracz:GetAttribute("OdrodzenieDo")
	if koniec and not kupuje[gracz] and workspace:GetServerTimeNow() >= koniec then gracz:SetAttribute("OdrodzenieDo", nil) end
end

local function oferta(gracz)
	if not gracz:GetAttribute("Zginal") then
		kupuje[gracz] = nil
		gracz:SetAttribute("OdrodzenieDo", nil)
	elseif not uzyte[gracz.UserId] and not gracz:GetAttribute("AdminNoDeathScreen") then
		gracz:SetAttribute("OdrodzenieDo", workspace:GetServerTimeNow() + EKRAN_PO + NA_DECYZJE)
		task.delay(EKRAN_PO + NA_DECYZJE + 0.1, zamknijPoCzasie, gracz)
	end
end

prosba.OnServerEvent:Connect(function(gracz)
	local koniec = gracz:GetAttribute("OdrodzenieDo")
	if not koniec or kupuje[gracz] or workspace:GetServerTimeNow() > koniec then return end
	kupuje[gracz] = true
	local ok = pcall(function() MarketplaceService:PromptProductPurchase(gracz, PRODUKT) end)
	if not ok then
		kupuje[gracz] = nil
		zamknijPoCzasie(gracz)
	end
end)

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, produkt, kupil)
	local gracz = Players:GetPlayerByUserId(userId)
	if produkt ~= PRODUKT or not gracz or not kupuje[gracz] then return end
	if kupil then task.wait(30) end -- rachunek przychodzi osobno, do ProcessReceipt
	kupuje[gracz] = nil
	if gracz.Parent then zamknijPoCzasie(gracz) end
end)

-- Zakup, ktorego nie da sie oddac (gracz zyje, wyszedl albo juz raz sie odrodzil), zostaje nieprzyjety i Roblox zwraca Robuxy.
-- Zabki sprzedaje tylko lobby (skrypt Products), wiec tutaj tez zostaja nieprzyjete i czekaja na lobby.
MarketplaceService.ProcessReceipt = function(rachunek)
	local Decyzja = Enum.ProductPurchaseDecision
	if oddane[rachunek.PurchaseId] then return Decyzja.PurchaseGranted end
	local gracz = Players:GetPlayerByUserId(rachunek.PlayerId)
	if rachunek.ProductId ~= PRODUKT or not gracz then return Decyzja.NotProcessedYet end
	if not gracz:GetAttribute("Zginal") or uzyte[gracz.UserId] then return Decyzja.NotProcessedYet end
	uzyte[gracz.UserId] = true
	gracz:SetAttribute("Zginal", nil)
	local ok = pcall(function() gracz:LoadCharacterAsync() end)
	if not ok then
		uzyte[gracz.UserId] = nil
		if gracz.Parent then gracz:SetAttribute("Zginal", true) end
		return Decyzja.NotProcessedYet
	end
	oddane[rachunek.PurchaseId] = true
	return Decyzja.PurchaseGranted
end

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
