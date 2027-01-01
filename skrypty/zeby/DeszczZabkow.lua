-- ServerScriptService.DeszczZabkow (Script). TYLKO W LOBBY.
-- Event "Tooth Rain" z panelu admina (zakladka Events): co kilka minut przez lobby leci worek, od sciany do sciany,
-- w prostej linii nad zielonym wirusem na srodku podlogi, i wysypuja sie z niego zabki.
-- Zabek dostaje ten, kto pierwszy go dotknie (+1 Teeth). Zapisuje je TeethData, tak jak zabki zebrane w ciele.
-- Na koniec eventu worek przelatuje jeszcze raz, pusty, i wciaga po kolei zabki, ktorych nikt nie podniosl.
-- AdminService robi ServerStorage.PanelDeszcz i wola ja z ustawieniami { teeth, every, started, ends } albo z nil (koniec eventu).
-- Czasy sa wspolne dla wszystkich lobby (czas serwera), wiec lobby, ktore ruszy w trakcie, dolacza do reszty.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

-- trasa worka. Pod nia jest sama podloga, wiec gracz dojdzie do kazdego zabka
local X = -50.8 -- srodek zielonego wirusa
local Z1, Z2 = -21, 90 -- od sciany do sciany
local WYSOKOSC = 10.1 -- nad glowami, pod sercem, ktore wisi pod sufitem (jego dol jest na 13.7)
local PREDKOSC = 18 -- studow na sekunde, caly lot trwa 6 s
local PRZECHYL = math.rad(-140) -- otworem w dol i do tylu
local SKALA_WORKA = 2
local BOK = 9 -- dalej od trasy zabek nie moze zostac

local SKALA = 2 -- ile razy zabek jest wiekszy od wzoru, zeby bylo go widac
local NAD_ZIEMIA = 0.4 -- tyle studow nad podloga wisza korzonki
local NAJWIECEJ = 600 -- tyle moze lezec, potem znikaja najstarsze
local WCIAGANIE = 0.5 -- sekund leci zabek z podlogi do worka
local PRZED_WORKIEM = 4 -- o tyle studow przed otworem worek juz wciaga
local SPOZNIENIE = 15 -- sekund: tyle moze sie spoznic pierwszy worek (wiadomosc miedzy serwerami idzie chwile)

local wzor = ServerStorage:WaitForChild("ToothTemplate")
local wzorWorka = ReplicatedStorage:WaitForChild("ShopAssets"):WaitForChild("Sack") -- ten sam co w sklepie
local los = Random.new()
local lezace = {} -- zabki po kolei, od najstarszego
local folder = Instance.new("Folder")
folder.Name = "DeszczZabkow"
folder.Parent = workspace

local function losowy(ile) return los:NextNumber(-ile, ile) end

-- Zabek upadl i sie uspokoil: wstaje korzonkami w dol i zawisa tuz nad podloga, wiec widac, ze jest do zebrania.
-- Unoszenie w gore i w dol robi u graczy ZabkiUnoszenie. Zabek, ktory odturlal sie tam, gdzie gracz moglby go
-- nie dosiegnac, wraca blizej trasy.
local function wstan(zabek, rzad)
	task.wait(0.7)
	local koniec = os.clock() + 2
	while zabek.Parent and zabek.AssemblyLinearVelocity.Magnitude > 1.5 and os.clock() < koniec do task.wait(0.1) end
	if not zabek.Parent or zabek.Anchored then return end -- zebrany albo koniec eventu
	local p = zabek.Position
	local x = math.clamp(p.X, X - BOK, X + BOK)
	local z = if p.Y < -1 or math.abs(p.Z - rzad) > BOK then rzad else p.Z
	local pomin = { folder }
	for _, gracz in Players:GetPlayers() do table.insert(pomin, gracz.Character) end
	local promien = RaycastParams.new()
	promien.RespectCanCollide = true
	promien.FilterDescendantsInstances = pomin
	local podloga = workspace:Raycast(Vector3.new(x, 5, z), Vector3.new(0, -8, 0), promien)
	local y = (podloga and podloga.Position.Y or 0) + zabek.Size.Y / 2 + NAD_ZIEMIA
	local cel = CFrame.new(x, y, z) * CFrame.Angles(0, losowy(math.pi), 0)
	zabek.Anchored, zabek.CanCollide = true, false
	local ruch = TweenService:Create(zabek, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = cel })
	ruch.Completed:Connect(function() zabek:SetAttribute("Stoi", cel) end)
	ruch:Play()
end

-- rozrzut: od 0 do 1, jak bardzo zabek leci w bok od miejsca, w ktorym wypadl
local function postaw(miejsce, rozrzut)
	local zabek = wzor:Clone()
	zabek.Name = "Zabek"
	zabek.Size = wzor.Size * SKALA
	zabek.Anchored, zabek.CanCollide, zabek.CanTouch = false, true, true
	zabek.CustomPhysicalProperties = PhysicalProperties.new(1, 0.8, 0.25)
	zabek.CFrame = CFrame.new(miejsce + Vector3.new(losowy(1.2), losowy(0.6), losowy(1.2)) * rozrzut) * CFrame.Angles(losowy(3.1), losowy(3.1), 0)
	local dzwiek = Instance.new("Sound")
	-- ten sam dzwiek co zabek w ciele (TeethCollect.Zebranie)
	dzwiek.SoundId, dzwiek.Volume, dzwiek.RollOffMaxDistance = "rbxassetid://72264591133889", 0.5, 10003
	dzwiek.Parent = zabek

	local zebrany = false
	zabek.Touched:Connect(function(czesc)
		if zebrany or zabek:GetAttribute("Wciagany") then return end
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
	zabek.AssemblyLinearVelocity = Vector3.new(losowy(7) * rozrzut, -12, losowy(3) * rozrzut)
	zabek.AssemblyAngularVelocity = Vector3.new(losowy(12), losowy(12), losowy(12)) * math.max(rozrzut, 0.3)
	table.insert(lezace, zabek)
	task.spawn(wstan, zabek, miejsce.Z)
end

-- Worek leci na fizyce (stala predkosc), a nie przestawiany co klatke, zeby u graczy lecial plynnie.
-- Zwraca worek i punkt na jego otworze.
local function nowyWorek()
	local worek = wzorWorka:Clone()
	worek.Name = "Worek"
	worek:ScaleTo(SKALA_WORKA)
	local srodek = worek.Body
	worek.PrimaryPart = srodek
	for _, czesc in worek:GetDescendants() do
		if czesc:IsA("BasePart") then
			czesc.CanCollide, czesc.CanTouch, czesc.CanQuery = false, false, false
			if czesc ~= srodek then
				local spoina = Instance.new("WeldConstraint")
				spoina.Part0, spoina.Part1, spoina.Parent = srodek, czesc, czesc
			end
		end
	end
	local otwor = Instance.new("Attachment")
	otwor.Position = srodek.CFrame:PointToObjectSpace(worek.Opening.Position)
	otwor.Parent = srodek
	local chwyt = Instance.new("Attachment")
	chwyt.Parent = srodek
	worek:PivotTo(CFrame.new(X, WYSOKOSC, Z1) * CFrame.Angles(PRZECHYL, 0, 0))

	local ped = Instance.new("LinearVelocity")
	ped.Attachment0, ped.RelativeTo = chwyt, Enum.ActuatorRelativeTo.World
	ped.MaxForce, ped.VectorVelocity = math.huge, Vector3.new(0, 0, PREDKOSC)
	ped.Parent = srodek
	local obrot = Instance.new("AlignOrientation")
	obrot.Mode, obrot.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, chwyt
	obrot.RigidityEnabled, obrot.CFrame = true, chwyt.WorldCFrame.Rotation
	obrot.Parent = srodek

	for _, czesc in worek:GetDescendants() do
		if czesc:IsA("BasePart") then czesc.Anchored = false end
	end
	worek.Parent = folder
	srodek:SetNetworkOwner(nil)
	srodek.AssemblyLinearVelocity = Vector3.new(0, 0, PREDKOSC)
	return worek, otwor
end

local trwa = nil -- ustawienia eventu, ktory trwa

local function przelot(ustawienia)
	local worek, otwor = nowyWorek()
	-- zabki wypadaja w rownych odstepach na calej trasie: przy 5 kazdy na srodku swojej jednej piatej drogi.
	-- Im mniej zabkow, tym mniejszy rozrzut, zeby te odstepy bylo widac
	local wysypane = 0
	local pierwszy = otwor.WorldPosition.Z
	local odstep = (Z2 - Z1) / ustawienia.teeth
	local rozrzut = math.clamp(ustawienia.teeth / 100, 0, 1)
	local start = os.clock()
	while trwa == ustawienia and os.clock() - start < 15 do
		local miejsce = otwor.WorldPosition
		while wysypane < ustawienia.teeth do
			local z = pierwszy + (wysypane + 0.5) * odstep
			if miejsce.Z < z then break end
			wysypane += 1
			postaw(Vector3.new(miejsce.X, miejsce.Y, z), rozrzut)
		end
		if worek.Body.Position.Z >= Z2 then break end
		task.wait()
	end
	worek:Destroy()
	if trwa ~= ustawienia then return end

	while #lezace > NAJWIECEJ do table.remove(lezace, 1):Destroy() end
end

local function pilnuj(ustawienia)
	local kiedy = ustawienia.started
	while kiedy < workspace:GetServerTimeNow() - SPOZNIENIE do kiedy += ustawienia.every end -- to lobby ruszylo w trakcie
	while kiedy < ustawienia.ends - 1 do
		task.wait(math.max(0, kiedy - workspace:GetServerTimeNow()))
		if trwa ~= ustawienia then return end
		przelot(ustawienia)
		kiedy += ustawienia.every
	end
end

-- Lot zabka do worka rysuje u graczy ZabkiUnoszenie, gdy zobaczy atrybut Wciagany (ile sekund trwa lot).
local function wciagnij(i)
	local zabek = table.remove(lezace, i)
	zabek.Anchored, zabek.CanCollide, zabek.CanTouch = true, false, false
	zabek:SetAttribute("Wciagany", WCIAGANIE)
	task.delay(WCIAGANIE + 0.3, zabek.Destroy, zabek)
end

-- Koniec eventu: pusty worek leci ta sama trasa i zbiera to, co zostalo. Dopoki nie doleci, zabek moze jeszcze wziac gracz.
-- Nowy event przerywa ten lot.
local function pozbieraj()
	if #lezace == 0 then return end
	local worek, otwor = nowyWorek()
	local start = os.clock()
	local doleci = false
	while not trwa and not doleci and os.clock() - start < 15 do
		doleci = worek.Body.Position.Z >= Z2
		local z = if doleci then math.huge else otwor.WorldPosition.Z + PRZED_WORKIEM
		for i = #lezace, 1, -1 do
			if lezace[i].Position.Z <= z then wciagnij(i) end
		end
		task.wait()
	end
	if doleci then -- czeka przy scianie na ostatnie zabki
		worek.Body.LinearVelocity.VectorVelocity = Vector3.zero
		task.wait(WCIAGANIE)
	end
	worek:Destroy()
end

-- Zwraca false, gdy nie bylo czego konczyc.
ServerStorage:WaitForChild("PanelDeszcz").OnInvoke = function(ustawienia)
	if not ustawienia and not trwa then return false end
	trwa = ustawienia
	if ustawienia then
		for _, zabek in lezace do zabek:Destroy() end
		table.clear(lezace)
		task.spawn(pilnuj, ustawienia)
	else
		task.spawn(pozbieraj)
	end
	return true
end
