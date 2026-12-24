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
	if not (ile and root and hum and hum.Health > 0) or p.Character:GetAttribute("AdminInvisible") then return end
	if os.clock() - (ostatnioMale[p] or 0) < PRZERWA_MALE then return end
	local s, odl = D.Najblizszy(root.Position)
	if odl > D.Promien(s) + 6 then return end -- nie jest w naczyniu
	ostatnioMale[p] = os.clock()
	hum:TakeDamage(ile)
end)

while true do
	task.wait(0.1)
	local srodek = D.BialaKrwinka(workspace:GetServerTimeNow()).Position
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and not p.Character:GetAttribute("AdminInvisible") and (root.Position - srodek).Magnitude < D.BIALA.promien + 1.8 then
			if os.clock() - (ostatnio[p] or 0) > PRZERWA then
				ostatnio[p] = os.clock()
				hum:TakeDamage(D.BIALA.obrazenia)
			end
		end
	end
end
