-- ServerScriptService.BanSerwer (Script) - TYLKO W LOBBY
-- Zbanowany w panelu admina gracz (AdminService w "ludzkie cialo") widzi w lobby tylko ekran YOU ARE BANNED (BanKlient).
-- Lista banow jest wspolna dla calej gry. Tutaj tylko ja czytamy, banuje i odbanowuje panel.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")

local bany = DataStoreService:GetDataStore("AdminPanelBans_v1") -- ta sama nazwa co w Config panelu
local TEMAT = "AdminPanelBan" -- ten sam co w AdminService

local function zbanowany(userId)
	local opcje = Instance.new("DataStoreGetOptions")
	opcje.UseCache = false -- ban sprzed chwili tez ma dzialac
	local blad
	for proba = 1, 3 do
		local ok, lista = pcall(bany.GetAsync, bany, "Index", opcje)
		if ok then
			local info = type(lista) == "table" and lista[tostring(userId)]
			return type(info) == "table" and not (info.expires and os.time() >= info.expires)
		end
		blad = lista
		task.wait(proba)
	end
	warn("[BanSerwer] Nie udalo sie wczytac banow: " .. tostring(blad))
	return false
end

local function sprawdz(gracz)
	if not zbanowany(gracz.UserId) or gracz.Parent ~= Players then return end
	gracz:SetAttribute("AdminBanned", true) -- BanKlient pokazuje ekran
	local function usun(postac) -- bez postaci nie wejdzie do windy
		task.wait() -- Roblox musi najpierw skonczyc ja wstawiac
		postac:Destroy()
	end
	gracz.CharacterAdded:Connect(usun)
	if gracz.Character then usun(gracz.Character) end
end

Players.PlayerAdded:Connect(sprawdz)
for _, gracz in Players:GetPlayers() do task.spawn(sprawdz, gracz) end

-- ktos dostal bana, kiedy stoi w lobby: wylatuje z gry
for proba = 1, 5 do
	local ok = pcall(function()
		MessagingService:SubscribeAsync(TEMAT, function(wiadomosc)
			local gracz = type(wiadomosc.Data) == "number" and Players:GetPlayerByUserId(wiadomosc.Data)
			if gracz and not gracz:GetAttribute("AdminBanned") then gracz:Kick("You are banned from this game.") end
		end)
	end)
	if ok then break end
	task.wait(10 * proba)
end
