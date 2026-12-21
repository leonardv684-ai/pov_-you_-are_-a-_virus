-- ServerScriptService.KrwiobiegSerwer (Script)
-- Obrazenia. Duza biala krwinke sprawdza sam serwer: jej pozycja wynika z czasu serwera,
-- wiec klient rysuje ja dokladnie tam, gdzie jest tutaj. Male biale komorki (plytki, limfocyty)
-- istnieja tylko u klienta, wiec klient zglasza dotkniecie, a serwer ustala ile HP zabrac.
local Players = game:GetService("Players")
local D = require(game:GetService("ReplicatedStorage"):WaitForChild("KrwiobiegDane"))

local PRZERWA = 1.5
local ostatnio = {} -- [player] = czas ostatniego trafienia
Players.PlayerRemoving:Connect(function(p) ostatnio[p] = nil end)

local PRZERWA_MALE = 0.8
local ostatnioMale = {}
Players.PlayerRemoving:Connect(function(p) ostatnioMale[p] = nil end)
local trafienie = Instance.new("RemoteEvent")
trafienie.Name = "KrwiobiegTrafienie"
trafienie.Parent = game:GetService("ReplicatedStorage")
trafienie.OnServerEvent:Connect(function(p, rodzaj)
	local ile = type(rodzaj) == "string" and D.OBRAZENIA[rodzaj]
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if not (ile and root and hum and hum.Health > 0) then return end
	if os.clock() - (ostatnioMale[p] or 0) < PRZERWA_MALE then return end
	local s, odl = D.Najblizszy(root.Position)
	if odl > D.Promien(s) + 6 then return end -- nie jest w naczyniu
	ostatnioMale[p] = os.clock()
	hum:TakeDamage(ile)
end)

-- DROGA DO NOSA: tylko przez cale naczynie. Gracz zalicza po kolei punkty w srodku rury.
-- Kto znajdzie sie w nosie bez kompletu, wraca na poczatek rury, bez wyjatkow (takze po teleporcie).
-- Do testow mozna to wylaczyc: atrybut Workspace.NosBezRury = true.
local PUNKTY = { 250, 480, 650, 850 }
local droga = {} -- [player] = { postac, ile }
Players.PlayerRemoving:Connect(function(p) droga[p] = nil end)
local function pilnujDrogi(p)
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not root or root.Anchored then return end
	local d = droga[p]
	if not d or d.postac ~= p.Character then
		d = { postac = p.Character, ile = 0 }
		droga[p] = d
	end
	if d.ile >= #PUNKTY then return end
	local poz = root.Position
	-- cale pudlo nosa (Krwiobieg.Zapory), razem z miejscem pod podloga
	local wNosie = poz.Z > 176 and poz.Z < 338 and poz.Y > -36 and poz.Y < 185 and poz.X > -272 and poz.X < -10
	if wNosie then
		if workspace:GetAttribute("NosBezRury") then return end
		local start = D.Pozycja(86) + Vector3.new(0, 3, 0)
		p.Character:PivotTo(CFrame.lookAlong(start, D.Rama(86).LookVector * Vector3.new(1, 0, 1)))
		root.AssemblyLinearVelocity = Vector3.zero
	else
		local s, odl = D.Najblizszy(poz)
		local cel = PUNKTY[d.ile + 1]
		if odl < D.Promien(s) and s >= cel and s < cel + 80 then d.ile += 1 end
	end
end

while true do
	task.wait(0.1)
	local srodek = D.BialaKrwinka(workspace:GetServerTimeNow()).Position
	for _, p in Players:GetPlayers() do
		pilnujDrogi(p)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and (root.Position - srodek).Magnitude < D.BIALA.promien + 1.8 then
			if os.clock() - (ostatnio[p] or 0) > PRZERWA then
				ostatnio[p] = os.clock()
				hum:TakeDamage(D.BIALA.obrazenia)
			end
		end
	end
end
