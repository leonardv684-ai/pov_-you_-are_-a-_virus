-- Zapis zębów (Teeth). Ten sam moduł jest w lobby i w "ludzkie ciało".
-- Zapisujemy RÓŻNICĘ względem tego, co już jest w DataStore, a nie całą liczbę.
-- Dzięki temu nieudany odczyt ani szybki teleport między miejscami nie kasuje zębów.
local Players = game:GetService("Players")
local store = game:GetService("DataStoreService"):GetDataStore("Teeth")

local TeethData = {}
local ATTEMPTS = 4
local sessions = {} -- [player] = { teeth, key, userId, synced, loaded, busy, releasing }

local function syncOnce(s)
	local delta = s.teeth.Value - s.synced
	local ok, result = pcall(function()
		if delta == 0 then
			local saved = store:GetAsync(s.key) -- osobna zmienna: GetAsync zwraca tez drugi wynik
			return tonumber(saved) or 0
		end
		return store:UpdateAsync(s.key, function(old)
			return math.max(0, (tonumber(old) or 0) + delta), { s.userId }
		end)
	end)
	if not ok or type(result) ~= "number" then
		return false, result
	end
	-- dolicz to, co było w zapisie; zęby zebrane w trakcie zapisu zostają
	s.teeth.Value += result - (s.synced + delta)
	s.synced = result
	s.loaded = true
	return true
end

local function sync(s)
	while s.busy do task.wait(0.1) end
	s.busy = true
	local done, err = false, nil
	for attempt = 1, ATTEMPTS do
		done, err = syncOnce(s)
		if done then break end
		if attempt < ATTEMPTS then task.wait(attempt) end
	end
	s.busy = false
	if not done then warn("[TeethData] zapis/odczyt nieudany: " .. tostring(err)) end
	return done
end

local function isDirty(s)
	return not s.loaded or s.teeth.Value ~= s.synced
end

local function start(player)
	if sessions[player] then return end
	local ls = player:WaitForChild("leaderstats", 30)
	local teeth = ls and ls:WaitForChild("Teeth", 30)
	if not teeth or sessions[player] or player.Parent ~= Players then return end
	local s = { teeth = teeth, key = tostring(player.UserId), userId = player.UserId, synced = 0, loaded = false }
	sessions[player] = s
	sync(s)
	-- poprzednie miejsce mogło zapisać zęby chwilę po naszym odczycie
	task.wait(10)
	if sessions[player] == s and not s.releasing then sync(s) end
end

local function release(player)
	local s = sessions[player]
	if not s or s.releasing then return end
	s.releasing = true
	if s.busy or s.teeth.Value ~= s.synced then sync(s) end
	sessions[player] = nil
end

-- Dodaje zęby i od razu zapisuje. Zwraca true tylko wtedy, gdy zapis się udał.
function TeethData.grant(player, amount)
	local deadline = os.clock() + 30
	while not sessions[player] and player.Parent == Players and os.clock() < deadline do task.wait(0.2) end
	local s = sessions[player]
	if not s or s.releasing then return false end
	s.teeth.Value += amount
	if sync(s) then return true end
	s.teeth.Value -= amount
	return false
end

function TeethData.init()
	Players.PlayerAdded:Connect(start)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do task.spawn(start, player) end
	task.spawn(function()
		while true do
			task.wait(90)
			for _, s in table.clone(sessions) do
				if not s.releasing and not s.busy and isDirty(s) then task.spawn(sync, s) end
			end
		end
	end)
	game:BindToClose(function()
		for player in table.clone(sessions) do task.spawn(release, player) end
		local deadline = os.clock() + 25
		while next(sessions) and os.clock() < deadline do task.wait(0.1) end
	end)
end

return TeethData
