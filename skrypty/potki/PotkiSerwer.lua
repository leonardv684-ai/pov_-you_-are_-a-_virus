-- ServerScriptService.PotkiSerwer (Script)
-- Dziala na kazdym modelu z tagiem "Potka". Ustawienia sa w atrybutach modelu:
-- Moc ("Speed", "Jump", "Health"), Procent, Czas (s), Odnowienie (s).
-- Ta sama moc nie sumuje sie: druga potka tylko odnawia czas.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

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

function MOCE.Health(hum, mnoznik)
	local baza = hum.MaxHealth
	hum.MaxHealth = baza * mnoznik
	local nasze = hum.MaxHealth
	hum.Health += nasze - baza
	return function()
		if hum.MaxHealth ~= nasze then return end
		hum.Health = math.min(hum.Health, baza)
		hum.MaxHealth = baza
	end
end

local aktywne = setmetatable({}, { __mode = "k" }) -- [humanoid][moc] = { cofnij, numer }

local function wypij(postac, hum, moc, procent, czas)
	aktywne[hum] = aktywne[hum] or {}
	local stan = aktywne[hum][moc]
	if not stan then
		stan = { cofnij = MOCE[moc](hum, 1 + procent / 100), numer = 0 }
		aktywne[hum][moc] = stan
	end
	stan.numer += 1
	local numer = stan.numer
	-- licznik na ekranie gracza (PotkiKlient)
	postac:SetAttribute("Potka" .. moc, workspace:GetServerTimeNow() + czas)
	postac:SetAttribute("Potka" .. moc .. "Procent", procent)

	task.delay(czas, function()
		if stan.numer ~= numer then return end -- w miedzyczasie wypito nastepna
		aktywne[hum][moc] = nil
		postac:SetAttribute("Potka" .. moc, nil)
		if hum.Parent and hum.Health > 0 then stan.cofnij() end
	end)
end

local podlaczone = {}

local function podlacz(potka)
	if podlaczone[potka] or not potka:IsDescendantOf(workspace) then return end
	local prompt = potka:FindFirstChildWhichIsA("ProximityPrompt", true)
	local moc = potka:GetAttribute("Moc")
	if not (prompt and MOCE[moc]) then
		warn("Potka bez promptu albo z nieznana moca: " .. potka:GetFullName())
		return
	end
	podlaczone[potka] = true
	local rodzic = potka.Parent
	local wolna = true

	prompt.Triggered:Connect(function(gracz)
		local postac = gracz.Character
		local hum = postac and postac:FindFirstChildOfClass("Humanoid")
		if not (wolna and hum and hum.Health > 0 and Players:GetPlayerFromCharacter(postac)) then return end
		wolna = false
		potka.Parent = nil
		wypij(postac, hum, moc, potka:GetAttribute("Procent") or 10, potka:GetAttribute("Czas") or 10)
		task.wait(potka:GetAttribute("Odnowienie") or 15)
		potka.Parent = rodzic
		wolna = true
	end)
end

CollectionService:GetInstanceAddedSignal("Potka"):Connect(podlacz)
for _, potka in CollectionService:GetTagged("Potka") do podlacz(potka) end
