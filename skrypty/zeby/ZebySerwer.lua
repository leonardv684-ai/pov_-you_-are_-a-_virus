-- ServerScriptService.ZebySerwer (Script)
-- Losowe zabki do zebrania (+1 Teeth). Raz, na starcie serwera, kazde miejsce losuje, czy ma zabek i gdzie on lezy.
-- Zabek jest wspolny: dostaje go ten, kto pierwszy go dotknie.
-- Wzor: ServerStorage.TeethCollect (kreci sie sam, skrypt ANNIMACJA).
-- Event z panelu admina (zakladka Events): kazda szansa zmienia sie na SZANSA_EVENTU i zostaje taka do zatrzymania eventu,
-- a wszystkie zabki losuja sie od nowa, tak samo jak na starcie gry. Zebrane zabki zostaja u graczy.
-- Na starcie i na koncu eventu z wylosowanych odejmujemy tyle, ile gracze podniesli w tej grze. Na starcie eventu
-- dopelniamy do NAJMNIEJ_W_EVENCIE, zeby event nie byl pusty. Na koncu nic nie dokladamy.
-- Gdy event jest wlaczony dla wszystkich (Everyone), gra, ktora rusza pozniej, od razu losuje z SZANSA_EVENTU.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local function p(x, y, z) return Vector3.new(x, y, z) end

-- szansa: 0.25 = 25%. punkty: srodek zabka, 1.7 nad podloga (sprawdzone promieniami w Studio).
local MIEJSCA = {
	{ nazwa = "usta", szansa = 0.15, punkty = {
		p(-87.4, 17.7, 82.8), -- tu lezal zawsze
		p(-189.5, 15.5, 47.2), p(-71.8, 15.5, 139.8), p(-162.9, 34.9, 138.6), p(-108.6, 15.5, 62.7),
		p(-134.0, 15.5, -3.8), p(-119.9, 15.5, 155.7), p(-150.7, 17.2, 68.6), p(-81.0, 18.2, 99.4),
		p(-149.3, 19.4, 35.8), p(-203.4, 15.5, 77.8), p(-173.8, 15.5, 22.9), p(-95.2, 18.4, 150.7),
		p(-132.5, 17.3, 59.8),
	} },
	-- stare miejsca haka dentystycznego: kazdy punkt losuje osobno, wiec zabkow moze byc kilka
	{ nazwa = "stare miejsca haka", szansa = 0.15, kazdy = true, punkty = {
		p(-199.7, 18.0, 57.5), p(-186.4, 15.5, 38.0), p(-82.0, 23.5, 61.7), p(-73.0, 15.5, 144.8),
		p(-145.3, 31.2, 141.1), p(-140.7, 15.5, -1.4), p(-193.7, 32.8, 100.5), p(-134.7, 16.7, 68.5),
		p(-71.0, 17.7, 107.6), p(-115.5, 15.5, 157.7), p(-159.6, 15.5, 17.4),
	} },
	{ nazwa = "krwiobieg", szansa = 0.15, punkty = {
		p(-274.4, 25.3, 122.2), p(-316.2, 28.0, 120.4), p(-368.6, 32.5, 102.6), p(-395.0, 35.4, 70.7),
		p(-427.8, 38.0, 25.7), p(-606.4, 47.8, 127.7), p(-580.8, 50.8, 158.7), p(-542.2, 52.4, 175.1),
		p(-491.0, 49.8, 197.9), p(-436.9, 46.5, 209.7), p(-381.7, 42.1, 202.4), p(-315.3, 36.9, 181.5),
		p(-264.7, 34.0, 158.5),
	} },
	{ nazwa = "nos", szansa = 0.15, punkty = {
		p(-194.4, 53.3, 267.6), p(-101.9, 113.2, 362.5), p(-184.3, 26.1, 389.6), p(-81.7, 26.1, 291.6),
		p(-227.6, 113.7, 351.3), p(-99.5, 26.1, 368.3), p(-160.3, 101.2, 217.1), p(-272.1, 89.2, 294.8),
		p(-165.3, 76.0, 336.1), p(-170.4, 113.7, 282.1), p(-138.3, 26.1, 259.9), p(-170.9, 113.7, 383.3),
		p(-137.3, 26.1, 319.3), p(-213.0, 113.7, 241.2), p(-84.0, 65.2, 331.7),
	} },
	{ nazwa = "pluco 1", szansa = 0.1, punkty = {
		p(-149.7, -139.4, 154.2), p(-131.5, -202.4, 130.4), p(-120.3, -173.0, 163.2), p(-162.4, -172.4, 131.1),
		p(-115.1, -139.4, 137.6), p(-159.5, -172.4, 163.4), p(-141.9, -139.4, 123.9), p(-150.8, -199.6, 152.1),
		p(-125.3, -139.4, 159.4), p(-142.0, -172.4, 143.7), p(-114.8, -172.4, 142.9),
	} },
	{ nazwa = "pluco 2", szansa = 0.1, punkty = {
		p(-149.6, -139.4, 41.8), p(-110.9, -193.0, 24.9), p(-153.0, -199.5, 36.4), p(-139.3, -172.4, 8.3),
		p(-117.0, -139.4, 28.0), p(-166.6, -172.4, 23.4), p(-139.4, -172.4, 39.2), p(-128.9, -201.5, 46.3),
		p(-143.8, -139.4, 16.6), p(-117.1, -172.4, 15.6), p(-160.4, -172.4, 45.5),
	} },
}

local SZANSA_EVENTU = 0.2
local NAJMNIEJ_W_EVENCIE = 4

local wzor = ServerStorage:WaitForChild("TeethCollect")
local los = Random.new()
local lezace = {} -- [zabek] = true, dopoki nikt go nie zebral
local podniesione = 0 -- ile zabkow gracze podniesli od startu gry
local trwa = false -- czy w tej grze trwa event

local function postaw(punkt)
	local zabek = wzor:Clone()
	zabek:PivotTo(CFrame.new(punkt))

	local zebrany = false
	zabek.Touched:Connect(function(czesc)
		if zebrany then return end
		local postac = czesc:FindFirstAncestorOfClass("Model")
		local gracz = postac and Players:GetPlayerFromCharacter(postac) -- wrogowie nie zbieraja
		local hum = gracz and postac:FindFirstChildOfClass("Humanoid")
		local ls = gracz and gracz:FindFirstChild("leaderstats")
		local zeby = ls and ls:FindFirstChild("Teeth")
		if not (zeby and hum and hum.Health > 0) then return end

		zebrany = true
		lezace[zabek] = nil
		podniesione += 1
		zeby.Value += 1
		-- znika od razu, a obiekt zostaje, az skonczy sie dzwiek
		zabek.Transparency = 1
		for _, d in zabek:GetDescendants() do
			if d:IsA("BasePart") then d.Transparency = 1 end
		end
		zabek.Zebranie:Play()
		task.delay(3, zabek.Destroy, zabek)
	end)
	zabek.Parent = workspace
	lezace[zabek] = true
end

local function losuj()
	local wybrane = {}
	for _, miejsce in MIEJSCA do
		if miejsce.kazdy then
			for _, punkt in miejsce.punkty do
				if los:NextNumber() < miejsce.szansa then table.insert(wybrane, punkt) end
			end
		elseif los:NextNumber() < miejsce.szansa then
			table.insert(wybrane, miejsce.punkty[los:NextInteger(1, #miejsce.punkty)])
		end
	end
	los:Shuffle(wybrane)
	for _ = 1, math.min(podniesione, #wybrane) do table.remove(wybrane) end
	if trwa and #wybrane < NAJMNIEJ_W_EVENCIE then
		local wolne = {} -- punkty, w ktorych nie bedzie zabka
		for _, miejsce in MIEJSCA do
			for _, punkt in miejsce.punkty do
				if not table.find(wybrane, punkt) then table.insert(wolne, punkt) end
			end
		end
		los:Shuffle(wolne)
		table.move(wolne, 1, NAJMNIEJ_W_EVENCIE - #wybrane, #wybrane + 1, wybrane)
	end
	for _, punkt in wybrane do postaw(punkt) end
end

----- start gry
local function ustawEvent(wlacz)
	trwa = wlacz
	for _, miejsce in MIEJSCA do
		miejsce.zwykla = miejsce.zwykla or miejsce.szansa
		miejsce.szansa = if wlacz then SZANSA_EVENTU else miejsce.zwykla
	end
end

-- AdminService robi te BindableFunction i wpisuje w atrybut OnAtStart, czy event dla wszystkich jest wlaczony.
-- Czekamy na to z pierwszym losowaniem, zeby nie losowac najpierw ze zwykla szansa.
local panel = ServerStorage:WaitForChild("PanelZabki")
local koniec = os.clock() + 15
while panel:GetAttribute("OnAtStart") == nil and os.clock() < koniec do task.wait(0.1) end
if panel:GetAttribute("OnAtStart") then ustawEvent(true) end
losuj()

----- event z panelu admina
-- wlacz = false konczy event: zabki losuja sie od nowa ze zwykla szansa. Zwraca false, gdy nie bylo czego konczyc.
panel.OnInvoke = function(wlacz)
	if not wlacz and not trwa then return false end
	for zabek in lezace do zabek:Destroy() end
	table.clear(lezace)
	ustawEvent(wlacz)
	losuj()
	return true
end
