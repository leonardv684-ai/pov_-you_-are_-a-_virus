-- ServerScriptService.DeszczZabkow (Script). TYLKO W LOBBY.
-- Event "Tooth Rain" z panelu admina (zakladka Events): co kilka minut z sufitu lobby leci naraz sterta zabkow.
-- Zabek dostaje ten, kto pierwszy go dotknie (+1 Teeth). Zapisuje je TeethData, tak jak zabki zebrane w ciele.
-- AdminService robi ServerStorage.PanelDeszcz i wola ja z ustawieniami { teeth, every, started, ends } albo z nil (koniec eventu).
-- Czasy sa wspolne dla wszystkich lobby (czas serwera), wiec lobby, ktore ruszy w trakcie, dolacza do reszty.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

-- gdzie spadaja: wolna czesc hali, bez wind (x > -30), zeby zabki nie wciagaly graczy do kolejki
local X1, X2, Z1, Z2 = -90, -32, -16, 88
local SUFIT = 21 -- najwyzej stad lataja zabki (sufit jest na 24)
local NAD = 17 -- od tej wysokosci do podlogi ma byc pusto (nad dachem budki, pod wirusem spod sufitu), wiec nic nie zostaje na dachu
local SKALA = 2 -- ile razy wieksze od wzoru, zeby bylo je widac
local NARAZ = 20 -- tyle zabkow na klatke, zeby duza sterta nie zaciela serwera
local NAJWIECEJ = 600 -- tyle moze lezec, potem znikaja najstarsze
local SPOZNIENIE = 15 -- sekund: tyle moze sie spoznic pierwsza sterta (wiadomosc miedzy serwerami idzie chwile)

local wzor = ServerStorage:WaitForChild("ToothTemplate")
local los = Random.new()
local lezace = {} -- zabki po kolei, od najstarszego
local folder = Instance.new("Folder")
folder.Name = "DeszczZabkow"
folder.Parent = workspace

local promien = RaycastParams.new()
promien.FilterDescendantsInstances = { folder }

-- losowe miejsce pod sufitem, z podloga pod spodem
local function miejsce()
	for _ = 1, 20 do
		local punkt = Vector3.new(los:NextNumber(X1, X2), NAD, los:NextNumber(Z1, Z2))
		local dol = workspace:Spherecast(punkt, 1.5, Vector3.new(0, -NAD - 2, 0), promien)
		local gora = workspace:Raycast(punkt, Vector3.new(0, 60, 0), promien)
		if dol and dol.Position.Y < 1.5 and gora and gora.Position.Y > NAD + 1 then
			local strop = math.min(SUFIT, gora.Position.Y - 1)
			return Vector3.new(punkt.X, los:NextNumber(strop - 4, strop), punkt.Z)
		end
	end
	return Vector3.new(los:NextNumber(-62, -40), 14, los:NextNumber(50, 80)) -- otwarty srodek hali
end

local function postaw()
	local zabek = wzor:Clone()
	zabek.Name = "Zabek"
	zabek.Size = wzor.Size * SKALA
	zabek.Anchored, zabek.CanCollide, zabek.CanTouch = false, true, true
	zabek.CustomPhysicalProperties = PhysicalProperties.new(1, 0.6, 0.35)
	zabek.CFrame = CFrame.new(miejsce()) * CFrame.Angles(los:NextNumber(0, 6.28), los:NextNumber(0, 6.28), 0)
	local dzwiek = Instance.new("Sound")
	dzwiek.SoundId, dzwiek.Volume, dzwiek.RollOffMaxDistance = "rbxassetid://72264591133889", 0.5, 60 -- ten sam co w ciele
	dzwiek.Parent = zabek

	local zebrany = false
	zabek.Touched:Connect(function(czesc)
		if zebrany then return end
		local postac = czesc:FindFirstAncestorOfClass("Model")
		local gracz = postac and Players:GetPlayerFromCharacter(postac)
		local hum = gracz and postac:FindFirstChildOfClass("Humanoid")
		local ls = gracz and gracz:FindFirstChild("leaderstats")
		local zeby = ls and ls:FindFirstChild("Teeth")
		if not (zeby and hum and hum.Health > 0) then return end

		zebrany = true
		zeby.Value += 1
		local i = table.find(lezace, zabek)
		if i then table.remove(lezace, i) end
		-- znika od razu, a obiekt zostaje, az skonczy sie dzwiek
		zabek.Anchored, zabek.CanCollide, zabek.CanTouch, zabek.Transparency = true, false, false, 1
		dzwiek:Play()
		task.delay(3, zabek.Destroy, zabek)
	end)
	zabek.Parent = folder
	zabek:SetNetworkOwner(nil) -- liczy serwer, zeby nikt nie sciagal zabkow do siebie
	zabek.AssemblyAngularVelocity = Vector3.new(los:NextNumber(-8, 8), los:NextNumber(-8, 8), los:NextNumber(-8, 8))
	table.insert(lezace, zabek)
end

local trwa = nil -- ustawienia eventu, ktory trwa

local function sterta(ustawienia)
	for i = 1, ustawienia.teeth do
		if trwa ~= ustawienia then return end
		postaw()
		if i % NARAZ == 0 then task.wait() end
	end
	while #lezace > NAJWIECEJ do table.remove(lezace, 1):Destroy() end
	for _ = 1, 3 do -- zabek, ktory odbil sie na szyld albo dach, spada jeszcze raz gdzie indziej
		task.wait(3)
		for _, zabek in lezace do
			if zabek.Position.Y > 5 then
				zabek.CFrame = CFrame.new(miejsce())
				zabek.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
end

local function pilnuj(ustawienia)
	local kiedy = ustawienia.started
	while kiedy < workspace:GetServerTimeNow() - SPOZNIENIE do kiedy += ustawienia.every end -- to lobby ruszylo w trakcie
	while kiedy < ustawienia.ends - 1 do
		task.wait(math.max(0, kiedy - workspace:GetServerTimeNow()))
		if trwa ~= ustawienia then return end
		sterta(ustawienia)
		kiedy += ustawienia.every
	end
end

-- Zwraca false, gdy nie bylo czego konczyc.
ServerStorage:WaitForChild("PanelDeszcz").OnInvoke = function(ustawienia)
	if not ustawienia and not trwa then return false end
	trwa = ustawienia
	for _, zabek in lezace do zabek:Destroy() end
	table.clear(lezace)
	if ustawienia then task.spawn(pilnuj, ustawienia) end
	return true
end
