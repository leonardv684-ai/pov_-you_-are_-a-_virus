-- ServerScriptService.SmiercSerwer (Script)
-- Gracz dostaje postac tylko raz, po wejsciu do gry. Kto zginie, juz sie nie odradza: dostaje atrybut Zginal,
-- a ekran smierci pokazuje mu SmiercKlient. Atrybut znika dopiero razem z graczem, gdy wyjdzie z serwera.
local Players = game:GetService("Players")

local CZEKA_NA_WCZYTANIE = 60 -- najdluzej tyle sekund czekamy, az gra sie wczyta (reklama przed gra tez liczy sie do wczytywania)

Players.CharacterAutoLoads = false

local function pilnuj(gracz, postac)
	local hum = postac:FindFirstChildOfClass("Humanoid") or postac:WaitForChild("Humanoid", 10)
	if not hum then return end
	local function zginal() gracz:SetAttribute("Zginal", true) end
	hum.Died:Once(zginal)
	if hum.Health <= 0 then zginal() end
end

-- smierc jest na zawsze, wiec postac pojawia sie dopiero, gdy gracz widzi gre
local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(function(postac) pilnuj(gracz, postac) end)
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
