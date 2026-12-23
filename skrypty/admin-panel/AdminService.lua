--[[
	ADMIN PANEL - SERVER
	Permissions, actions, bans, roles and events.
	Every action is re-checked here, so the client can never give itself extra powers.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(script.Parent:WaitForChild("Config"))
local PanelTemplate = script.Parent:WaitForChild("AdminPanelClient")
local AnnounceTemplate = script.Parent:WaitForChild("AnnouncementClient")
local ToolsFolder = script.Parent:FindFirstChild("Tools")

---------------------------------------------------------------------
-- Install client scripts FIRST (before any DataStore call can yield).
-- They live in StarterPlayerScripts, which are NOT reset on death / respawn.
---------------------------------------------------------------------
local function installClients()
	local starterScripts = StarterPlayer:WaitForChild("StarterPlayerScripts")
	PanelTemplate:Clone().Parent = starterScripts
	AnnounceTemplate:Clone().Parent = starterScripts

	-- Players who somehow joined before this ran still get the scripts.
	for _, p in Players:GetPlayers() do
		local ps = p:FindFirstChild("PlayerScripts")
		local target = ps or p:FindFirstChildOfClass("PlayerGui")
		if target then
			PanelTemplate:Clone().Parent = target
			AnnounceTemplate:Clone().Parent = target
		end
	end
end
installClients()

---------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------
local function str(v, max)
	if type(v) ~= "string" then
		return ""
	end
	v = string.sub(v, 1, max or 200)
	return string.match(v, "^%s*(.-)%s*$") or ""
end

local function num(v, min, max)
	v = tonumber(v)
	if not v or v ~= v then
		return nil
	end
	return math.clamp(v, min, max)
end

local function limitChars(s, n)
	local len = utf8.len(s)
	if not len then
		return ""
	end
	if len <= n then
		return s
	end
	return string.sub(s, 1, utf8.offset(s, n + 1) - 1)
end

local function getRoot(p)
	return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
end

local function getHum(p)
	return p.Character and p.Character:FindFirstChildOfClass("Humanoid")
end

-- R6 has no scale values, so we resize its body parts + joints ourselves (originals are remembered,
-- so scale 1 restores the exact original look).
local function scaleR6(char, h, w, d, headScale)
	local function vec(part)
		if part.Name == "Head" then
			return Vector3.new(headScale, headScale, headScale)
		end
		return Vector3.new(w, h, d)
	end
	local function isBody(p)
		return p ~= nil and p:IsA("BasePart") and p.Parent == char
	end
	for _, part in char:GetChildren() do
		if part:IsA("BasePart") then
			if part:GetAttribute("AdminOrigSize") == nil then
				part:SetAttribute("AdminOrigSize", part.Size)
			end
			local v = vec(part)
			part.Size = part:GetAttribute("AdminOrigSize") * v
			for _, a in part:GetChildren() do
				if a:IsA("Attachment") then
					if a:GetAttribute("AdminOrigPos") == nil then
						a:SetAttribute("AdminOrigPos", a.Position)
					end
					a.Position = a:GetAttribute("AdminOrigPos") * v
				end
			end
		end
	end
	local function scaled(cf, v)
		return CFrame.new(cf.Position * v) * (cf - cf.Position)
	end
	for _, m in char:GetDescendants() do
		if m:IsA("Motor6D") and isBody(m.Part0) and isBody(m.Part1) then
			if m:GetAttribute("AdminOrigC0") == nil then
				m:SetAttribute("AdminOrigC0", m.C0)
				m:SetAttribute("AdminOrigC1", m.C1)
			end
			m.C0 = scaled(m:GetAttribute("AdminOrigC0"), vec(m.Part0))
			m.C1 = scaled(m:GetAttribute("AdminOrigC1"), vec(m.Part1))
		end
	end
end

-- Works for R15 (Humanoid scale values) AND R6 (resized parts).
local function setShape(hum, h, w, d, head)
	if hum:FindFirstChild("BodyHeightScale") then
		local values = { BodyHeightScale = h, BodyWidthScale = w, BodyDepthScale = d, HeadScale = head }
		for name, v in values do
			local nv = hum:FindFirstChild(name)
			if nv and nv:IsA("NumberValue") then
				nv.Value = v
			end
		end
	elseif hum.RigType == Enum.HumanoidRigType.R6 and hum.Parent then
		scaleR6(hum.Parent, h, w, d, head)
	else
		error("unsupported rig")
	end
end

-- headOnly = only change the head size.
local function setBodyScale(hum, scale, headOnly)
	if headOnly then
		setShape(hum, 1, 1, 1, scale)
	else
		setShape(hum, scale, scale, scale, scale)
	end
end

local function parseColor(hex)
	hex = tostring(hex or "")
	local r, g, b = tonumber(string.sub(hex, 1, 2), 16), tonumber(string.sub(hex, 3, 4), 16), tonumber(string.sub(hex, 5, 6), 16)
	if r and g and b and #hex == 6 then
		return Color3.fromRGB(r, g, b)
	end
	return Color3.new(1, 1, 1)
end

---------------------------------------------------------------------
-- Bans (DataStore)
---------------------------------------------------------------------
local banStore = DataStoreService:GetDataStore(Config.BanDataStoreName)
local banIndex = {} -- ["userId"] = { name, reason, by, time, expires }
local lastBanRefresh = -math.huge

local function refreshBans(force)
	if not force and os.clock() - lastBanRefresh < 30 then
		return
	end
	lastBanRefresh = os.clock()
	local ok, data = pcall(function()
		return banStore:GetAsync("Index")
	end)
	if ok then
		if type(data) == "table" then
			banIndex = data
		end
	else
		warn("[AdminPanel] Could not load bans (is API access enabled?): " .. tostring(data))
	end
end

local function mutateBans(fn)
	local ok, result = pcall(function()
		return banStore:UpdateAsync("Index", function(old)
			old = type(old) == "table" and old or {}
			fn(old)
			return old
		end)
	end)
	if ok and type(result) == "table" then
		banIndex = result
	else
		fn(banIndex)
		warn("[AdminPanel] Ban only saved for this server: " .. tostring(result))
	end
end

local function banMessage(info)
	local msg = "You are banned from this game.\nReason: " .. (info.reason or "No reason given")
	if info.expires then
		msg ..= "\nExpires in " .. math.max(1, math.ceil((info.expires - os.time()) / 60)) .. " minute(s)."
	else
		msg ..= "\nThis ban is permanent."
	end
	return msg
end

local function checkBan(player)
	refreshBans(false)
	local key = tostring(player.UserId)
	local info = banIndex[key]
	if not info then
		return false
	end
	if info.expires and os.time() >= info.expires then
		mutateBans(function(t)
			t[key] = nil
		end)
		return false
	end
	player:Kick(banMessage(info))
	return true
end

---------------------------------------------------------------------
-- Roles (DataStore)
---------------------------------------------------------------------
local roleStore = DataStoreService:GetDataStore(Config.RolesDataStoreName)
local roleData = { roles = {}, assign = {} } -- roles[id] = {name, icon, color, level}; assign["userId"] = id
local lastRoleRefresh = -math.huge

local function makeId(existing, name)
	local base = string.lower(name):gsub("%W", "")
	if base == "" then
		base = "role"
	end
	local id = base
	while existing[id] do
		id = base .. math.random(100, 999)
	end
	return id
end

local function normalize(data)
	if type(data) ~= "table" then
		data = {}
	end
	if type(data.roles) ~= "table" then
		data.roles = {}
	end
	if type(data.assign) ~= "table" then
		data.assign = {}
	end
	if not data.seeded and next(data.roles) == nil then
		data.seeded = true
		for _, r in Config.DefaultRoles do
			data.roles[makeId(data.roles, r.name)] = { name = r.name, icon = r.icon, color = r.color, level = r.level }
		end
	end
	return data
end

local function refreshRoles(force)
	if not force and os.clock() - lastRoleRefresh < 30 then
		return
	end
	lastRoleRefresh = os.clock()
	local ok, data = pcall(function()
		return roleStore:GetAsync("Data")
	end)
	if ok then
		roleData = normalize(data)
	else
		roleData = normalize(roleData)
		warn("[AdminPanel] Could not load roles (is API access enabled?): " .. tostring(data))
	end
end

-- Returns true when the change was saved for good, false when only this server knows about it.
local function mutateRoles(fn)
	local ok, result = pcall(function()
		return roleStore:UpdateAsync("Data", function(old)
			old = normalize(old)
			fn(old)
			return old
		end)
	end)
	if ok and type(result) == "table" then
		roleData = normalize(result)
		return true
	end
	fn(roleData)
	warn("[AdminPanel] Role change only saved for this server: " .. tostring(result))
	return false
end

local function roleOf(userId)
	local id = roleData.assign[tostring(userId)]
	if id then
		return roleData.roles[id], id
	end
	return nil
end

-- Load saved data BEFORE anything else can ask for it.
refreshBans(true)
refreshRoles(true)

---------------------------------------------------------------------
-- Remotes
---------------------------------------------------------------------
local remote = Instance.new("RemoteFunction")
remote.Name = "AdminPanelRemote"
remote.Parent = ReplicatedStorage

local announceEvent = Instance.new("RemoteEvent")
announceEvent.Name = "AdminAnnounce"
announceEvent.Parent = ReplicatedStorage

local levelEvent = Instance.new("RemoteEvent")
levelEvent.Name = "AdminLevelChanged"
levelEvent.Parent = ReplicatedStorage

local fxEvent = Instance.new("RemoteEvent")
fxEvent.Name = "AdminFX"
fxEvent.Parent = ReplicatedStorage

-- Players -> server: poll votes (anyone can vote, the server validates everything)
local pollVoteEvent = Instance.new("RemoteEvent")
pollVoteEvent.Name = "AdminPollVote"
pollVoteEvent.Parent = ReplicatedStorage

-- Per-admin preferences (theme, UI size)
local prefStore = DataStoreService:GetDataStore(Config.PrefsDataStoreName or "AdminPanelPrefs_v1")
local prefs = {} -- [player] = { theme, scale }
local prefSavePending = {}

local function loadPrefs(player)
	if prefs[player] then
		return prefs[player]
	end
	local ok, data = pcall(function()
		return prefStore:GetAsync(tostring(player.UserId))
	end)
	prefs[player] = (ok and type(data) == "table") and data or {}
	return prefs[player]
end

---------------------------------------------------------------------
-- Permission levels
---------------------------------------------------------------------
local levels = {}

local function computeLevel(player)
	if RunService:IsStudio() and Config.StudioIsOwner then
		return 3
	end

	local level = 0

	if game.CreatorType == Enum.CreatorType.User then
		if player.UserId == game.CreatorId then
			return 3
		end
	elseif game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		if ok and rank >= 255 then
			return 3
		end
	end

	local listed = Config.Admins[player.UserId]
	if listed then
		level = math.max(level, listed == true and 2 or (tonumber(listed) or 0))
	end

	if Config.GroupId and Config.GroupId > 0 then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(Config.GroupId)
		end)
		if ok then
			for _, entry in Config.GroupRanks do
				if rank >= entry.rank and entry.level > level then
					level = entry.level
				end
			end
		end
	end

	local role = roleOf(player.UserId)
	if role then
		level = math.max(level, tonumber(role.level) or 0)
	end

	return math.clamp(level, 0, 3)
end

local function getLevel(player)
	local level = levels[player]
	if level == nil then
		level = computeLevel(player)
		levels[player] = level
		player:SetAttribute("AdminLevel", level > 0 and level or nil) -- shown in the Players tab
	end
	return level
end

local function canTarget(admin, target)
	return target == admin or getLevel(target) < getLevel(admin)
end

---------------------------------------------------------------------
-- Role tags + attributes
---------------------------------------------------------------------
local function applyRoleAttributes(player)
	local role = roleOf(player.UserId)
	player:SetAttribute("AdminRole", role and role.name or nil)
	player:SetAttribute("AdminRoleIcon", role and role.icon or nil)
	player:SetAttribute("AdminRoleColor", role and role.color or nil)
end

local function applyTag(player)
	local char = player.Character
	local head = char and char:WaitForChild("Head", 5)
	if not head then
		return
	end
	local old = head:FindFirstChild("AdminRoleTag")
	if old then
		old:Destroy()
	end
	if not Config.ShowRoleTags then
		return
	end
	local role = roleOf(player.UserId)
	if not role then
		return
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "AdminRoleTag"
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(220, 24)
	bb.StudsOffset = Vector3.new(0, 2.7, 0)
	bb.MaxDistance = 90
	bb.ResetOnSpawn = false

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBold
	text.TextSize = 16
	text.Text = (role.icon or "") .. " " .. (role.name or "")
	text.TextColor3 = parseColor(role.color)
	text.TextStrokeTransparency = 0.35
	text.Parent = bb

	bb.Parent = head
end

local function refreshPlayerRole(player)
	applyRoleAttributes(player)
	task.spawn(applyTag, player)
	local before = levels[player]
	levels[player] = nil
	local after = getLevel(player)
	if before ~= after then
		levelEvent:FireClient(player, after)
	end
end

---------------------------------------------------------------------
-- Logs
---------------------------------------------------------------------
local logs = {}

local function log(admin, text)
	table.insert(logs, string.format("[%s UTC] %s: %s", os.date("!%H:%M:%S"), admin.Name, text))
	while #logs > Config.MaxLogs do
		table.remove(logs, 1)
	end
	print("[AdminPanel] " .. admin.Name .. ": " .. text)
end

---------------------------------------------------------------------
-- Player lookup
---------------------------------------------------------------------
local function findPlayers(admin, query)
	query = string.lower(query)
	local result = {}
	if query == "" then
		return result
	end
	if query == "all" or query == "others" then
		for _, p in Players:GetPlayers() do
			if query == "all" or p ~= admin then
				table.insert(result, p)
			end
		end
		return result
	end
	if query == "me" then
		return { admin }
	end
	for _, p in Players:GetPlayers() do
		if string.lower(p.Name) == query or string.lower(p.DisplayName) == query then
			return { p }
		end
	end
	for _, p in Players:GetPlayers() do
		if string.sub(string.lower(p.Name), 1, #query) == query or string.sub(string.lower(p.DisplayName), 1, #query) == query then
			return { p }
		end
	end
	return result
end

-- Resolves one player, online or not. Returns userId, name, onlinePlayer, errorMessage
local function resolveUser(admin, query)
	local lowered = string.lower(query)
	if lowered == "" or lowered == "all" or lowered == "others" then
		return nil, nil, nil, "Pick one specific player."
	end
	local online = findPlayers(admin, query)[1]
	if online then
		return online.UserId, online.Name, online
	end
	local asId = tonumber(query)
	if asId then
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, asId)
		return asId, ok and n or ("User " .. asId)
	end
	local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, query)
	if not ok then
		return nil, nil, nil, "Player not found."
	end
	return id, query
end

-- Runs fn(target) on every player matched by `query`, returns (ok, message).
local function applyTo(admin, query, protected, verb, fn)
	local targets = findPlayers(admin, str(query, 50))
	if #targets == 0 then
		return false, "No player found."
	end
	local done = {}
	for _, t in targets do
		local skipSelf = protected and #targets > 1 and t == admin
		if not skipSelf and (not protected or canTarget(admin, t)) then
			if pcall(fn, t) then
				table.insert(done, t)
			end
		end
	end
	if #done == 0 then
		return false, "You can't do that to that player."
	end
	local who = #done == 1 and done[1].Name or (#done .. " players")
	log(admin, verb .. " " .. who)
	return true, verb .. " " .. who .. "."
end

local shuttingDown = false

---------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------
local actions = {}
local function define(name, level, fn)
	actions[name] = { level = level, fn = fn }
end

-- Moderation -------------------------------------------------------
define("kick", 1, function(admin, query, reason)
	reason = str(reason, 100)
	if reason == "" then
		reason = "You were kicked by an admin."
	end
	return applyTo(admin, query, true, "Kicked", function(t)
		t:Kick(reason)
	end)
end)

-- Ban / unban by exact username, online or offline. Uses Roblox's own ban system (Players:BanAsync), so it
-- covers every place of the game, the lobby too, and removes the player from all servers at once.
-- The old DataStore list ("Index") is no longer written to: checkBan still respects bans made before.
-- Returns userId, name, errorMessage
local function userFromName(query)
	local name = string.match(str(query, 50), "^%s*@?([%w_]+)%s*$")
	if not name then
		return nil, nil, "Type the player's username first."
	end
	for _, p in Players:GetPlayers() do
		if string.lower(p.Name) == string.lower(name) then
			return p.UserId, p.Name
		end
	end
	local ok, userId = pcall(Players.GetUserIdFromNameAsync, Players, name)
	if not ok or type(userId) ~= "number" then
		return nil, nil, "Player not found: " .. name
	end
	return userId, name
end

-- Roblox does not apply bans made in a Studio test to the real game.
local STUDIO_NOTE = RunService:IsStudio() and " Studio test only: use the published game for a real ban/unban." or ""

-- Ban length chosen in the panel. "forever" = until someone unbans them.
local DAY = 24 * 60 * 60
local BAN_UNITS = {
	days = { seconds = DAY, max = 3650, one = "day", many = "days" },
	months = { seconds = 30 * DAY, max = 120, one = "month", many = "months" },
}

-- Returns seconds (-1 = no end), text, errorMessage
local function banLength(unit, amount)
	if unit == "forever" then
		return -1, "until you unban them"
	end
	local u = type(unit) == "string" and BAN_UNITS[unit]
	if not u then
		return nil, nil, "Choose the ban time first."
	end
	if type(amount) ~= "number" or amount ~= math.floor(amount) or amount < 1 or amount > u.max then
		return nil, nil, "Type how many " .. u.many .. " (1-" .. u.max .. ")."
	end
	return amount * u.seconds, "for " .. amount .. " " .. (amount == 1 and u.one or u.many)
end

define("ban", 2, function(admin, query, unit, amount)
	local userId, name, err = userFromName(query)
	if not userId then
		return false, err
	end
	local seconds, lengthText, lengthErr = banLength(unit, amount)
	if not seconds then
		return false, lengthErr
	end

	local online = Players:GetPlayerByUserId(userId)
	local listed = Config.Admins[userId]
	local theirRole = roleOf(userId)
	if
		userId == admin.UserId
		or (game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId)
		or (online and not canTarget(admin, online))
		or (listed and (listed == true and 2 or listed) >= getLevel(admin))
		or (theirRole and (tonumber(theirRole.level) or 0) >= getLevel(admin))
	then
		return false, "You can't ban that player."
	end

	local ok, problem = pcall(Players.BanAsync, Players, {
		UserIds = { userId },
		ApplyToUniverse = true,
		Duration = seconds,
		DisplayReason = "You are banned from this game.",
		PrivateReason = "Admin panel, banned by " .. admin.Name,
		ExcludeAltAccounts = true, -- only this one account
	})
	if not ok then
		warn("[AdminPanel] Ban failed: " .. tostring(problem))
		return false, "Roblox did not accept the ban. Try again."
	end
	log(admin, "Banned " .. name .. " " .. lengthText)
	return true, "Banned " .. name .. " " .. lengthText .. "." .. STUDIO_NOTE
end)

define("unban", 2, function(admin, query)
	local userId, name, err = userFromName(query)
	if not userId then
		return false, err
	end
	local ok, problem = pcall(Players.UnbanAsync, Players, { UserIds = { userId }, ApplyToUniverse = true })
	if not ok then
		warn("[AdminPanel] Unban failed: " .. tostring(problem))
		return false, "Roblox did not accept the unban. Try again."
	end
	refreshBans(true)
	local key = tostring(userId)
	if banIndex[key] then -- a ban from the old list
		mutateBans(function(t)
			t[key] = nil
		end)
	end
	log(admin, "Unbanned " .. name)
	return true, "Unbanned " .. name .. "." .. STUDIO_NOTE
end)

define("banlist", 2, function()
	refreshBans(true)
	local list = {}
	for key, info in banIndex do
		local expires = "Permanent"
		if info.expires then
			expires = "Expires in " .. math.max(1, math.ceil((info.expires - os.time()) / 60)) .. " min"
		end
		table.insert(list, {
			userId = key,
			name = info.name or key,
			reason = info.reason or "",
			by = info.by or "?",
			expires = expires,
		})
	end
	table.sort(list, function(a, b)
		return string.lower(a.name) < string.lower(b.name)
	end)
	return true, list
end)

define("logs", 1, function()
	local out = {}
	for i = #logs, 1, -1 do
		table.insert(out, logs[i])
	end
	return true, out
end)

-- Teleport ---------------------------------------------------------
define("goto", 1, function(admin, query)
	local targets = findPlayers(admin, str(query, 50))
	if #targets ~= 1 then
		return false, "Pick a single player."
	end
	local t = targets[1]
	local root = getRoot(t)
	if not root or not admin.Character then
		return false, "Character not available."
	end
	admin.Character:PivotTo(root.CFrame * CFrame.new(0, 0, 5))
	log(admin, "Teleported to " .. t.Name)
	return true, "Teleported to " .. t.Name .. "."
end)

define("bring", 1, function(admin, query)
	local root = getRoot(admin)
	if not root then
		return false, "Your character isn't loaded."
	end
	local i = 0
	return applyTo(admin, query, true, "Brought", function(t)
		i += 1
		local angle = i * (math.pi * 2 / 8)
		t.Character:PivotTo(root.CFrame * CFrame.new(math.cos(angle) * 6, 0, math.sin(angle) * 6))
	end)
end)

-- Player tools -----------------------------------------------------
define("freeze", 1, function(admin, query)
	return applyTo(admin, query, true, "Froze", function(t)
		assert(getRoot(t)).Anchored = true
	end)
end)

define("unfreeze", 1, function(admin, query)
	return applyTo(admin, query, false, "Unfroze", function(t)
		assert(getRoot(t)).Anchored = false
	end)
end)

define("kill", 1, function(admin, query)
	return applyTo(admin, query, true, "Killed", function(t)
		assert(getHum(t)).Health = 0
	end)
end)

define("heal", 1, function(admin, query)
	return applyTo(admin, query, false, "Healed", function(t)
		local h = assert(getHum(t))
		h.Health = h.MaxHealth
	end)
end)

define("god", 1, function(admin, query)
	return applyTo(admin, query, false, "Enabled god mode for", function(t)
		local h = assert(getHum(t))
		h.MaxHealth = math.huge
		h.Health = math.huge
	end)
end)

define("ungod", 1, function(admin, query)
	return applyTo(admin, query, false, "Disabled god mode for", function(t)
		local h = assert(getHum(t))
		h.MaxHealth = 100
		h.Health = 100
	end)
end)

define("respawn", 1, function(admin, query)
	return applyTo(admin, query, true, "Respawned", function(t)
		t:LoadCharacter()
	end)
end)

define("speed", 1, function(admin, query, value)
	local v = num(value, 0, 500)
	if not v then
		return false, "Enter a number first."
	end
	return applyTo(admin, query, false, "Set speed to " .. v .. " for", function(t)
		assert(getHum(t)).WalkSpeed = v
	end)
end)

define("jump", 1, function(admin, query, value)
	local v = num(value, 0, 500)
	if not v then
		return false, "Enter a number first."
	end
	return applyTo(admin, query, false, "Set jump power to " .. v .. " for", function(t)
		local h = assert(getHum(t))
		h.UseJumpPower = true
		h.JumpPower = v
	end)
end)

define("invisible", 1, function(admin, query, on)
	on = on == true
	return applyTo(admin, query, false, on and "Made invisible" or "Made visible", function(t)
		for _, d in assert(t.Character):GetDescendants() do
			if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
				if on then
					if d:GetAttribute("AdminOrigTransparency") == nil then
						d:SetAttribute("AdminOrigTransparency", d.Transparency)
					end
					d.Transparency = 1
				else
					local orig = d:GetAttribute("AdminOrigTransparency")
					if orig ~= nil then
						d.Transparency = orig
						d:SetAttribute("AdminOrigTransparency", nil)
					end
				end
			end
		end
	end)
end)

-- Invisibility switch in the panel: only for the admin who clicked it, ends on death.
-- Also covers things added later (new virus look, tools, role tag) and gives back their look when they leave.
do
	local hidden = {} -- [character] = { saved = { [instance] = { property, old value } }, conns }

	local function hideOne(state, d)
		if state.saved[d] then
			return
		end
		local prop, off
		if d:IsA("BasePart") or d:IsA("Decal") then
			prop, off = "Transparency", 1
		elseif d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Highlight") or d:IsA("Light") then
			prop, off = "Enabled", false
		elseif d:IsA("Humanoid") then
			prop, off = "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None -- name and health bar
		else
			return
		end
		state.saved[d] = { prop, d[prop] }
		-- The admin's own screen (AdminPanelClient) reads this to show a faint ghost. Must be set before the property.
		if d:IsA("BasePart") or d:IsA("Light") then
			d:SetAttribute("AdminOld", d[prop])
		end
		d[prop] = off
	end

	local function showOne(state, d)
		local old = state.saved[d]
		if old then
			state.saved[d] = nil
			d:SetAttribute("AdminOld", nil) -- before the property, so the ghost lets go of it
			d[old[1]] = old[2]
		end
	end

	local function show(char)
		local state = hidden[char]
		if not state then
			return
		end
		hidden[char] = nil
		for _, c in state.conns do
			c:Disconnect()
		end
		-- "Cialo" is the first virus body. WirusPoNosie hides it under the new look, so it stays hidden.
		local body = char:FindFirstChild("NowyWyglad") and char:FindFirstChild("Cialo")
		if body then
			state.saved[body] = nil
			body:SetAttribute("AdminOld", nil)
		end
		for d in table.clone(state.saved) do
			showOne(state, d)
		end
		char:SetAttribute("AdminInvisible", nil)
	end

	local function hide(char)
		if hidden[char] then
			return
		end
		local state = { saved = {}, conns = {} }
		hidden[char] = state
		for _, d in char:GetDescendants() do
			hideOne(state, d)
		end
		table.insert(state.conns, char.DescendantAdded:Connect(function(d)
			hideOne(state, d)
		end))
		table.insert(state.conns, char.DescendantRemoving:Connect(function(d)
			showOne(state, d)
		end))
		table.insert(state.conns, char.Destroying:Connect(function()
			hidden[char] = nil
		end))
		char:SetAttribute("AdminInvisible", true)
	end

	define("selfinvisible", 1, function(admin, on)
		local char = admin.Character
		if not char then
			return false, "Your character isn't loaded."
		end
		if on == true then
			hide(char)
		else
			show(char)
		end
		return true
	end)
end

-- God Mode switch in the panel: only for the admin who clicked it, ends on death.
-- Everything in the game hurts players with Humanoid:TakeDamage, which a ForceField blocks completely.
define("selfgod", 1, function(admin, on)
	local char, hum = admin.Character, getHum(admin)
	if not (char and hum) or hum.Health <= 0 then
		return false, "Your character isn't loaded."
	end
	local shield = char:FindFirstChild("AdminGodShield")
	if on == true then
		if not shield then
			shield = Instance.new("ForceField")
			shield.Name = "AdminGodShield"
			shield.Visible = false
			shield.Parent = char
		end
		hum.Health = hum.MaxHealth
		char:SetAttribute("AdminGod", true)
	else
		if shield then
			shield:Destroy()
		end
		char:SetAttribute("AdminGod", nil)
	end
	return true
end)

-- Fly in the panel uses Shift for "down", so Shift Lock is off for that time.
define("flyshift", 1, function(admin, flying)
	local ok = pcall(function()
		admin.DevEnableMouseLock = flying ~= true
	end)
	return ok
end)

define("sit", 1, function(admin, query)
	return applyTo(admin, query, true, "Sat down", function(t)
		assert(getHum(t)).Sit = true
	end)
end)

-- Fun --------------------------------------------------------------
define("fling", 2, function(admin, query)
	return applyTo(admin, query, true, "Flung", function(t)
		assert(getRoot(t)).AssemblyLinearVelocity = Vector3.new(math.random(-120, 120), 180, math.random(-120, 120))
	end)
end)

define("explode", 2, function(admin, query)
	return applyTo(admin, query, true, "Exploded", function(t)
		local e = Instance.new("Explosion")
		e.Position = assert(getRoot(t)).Position
		e.BlastPressure = 500000
		e.BlastRadius = 10
		e.DestroyJointRadiusPercent = 0
		e.Parent = Workspace
	end)
end)

define("ignite", 2, function(admin, query)
	return applyTo(admin, query, true, "Set on fire", function(t)
		local fire = Instance.new("Fire")
		fire.Name = "AdminFire"
		fire.Parent = assert(getRoot(t))
		task.delay(8, function()
			if fire then
				fire:Destroy()
			end
		end)
	end)
end)

-- Troll / fun ------------------------------------------------------
local jails = {}

define("spin", 2, function(admin, query)
	return applyTo(admin, query, true, "Spun", function(t)
		local root, hum = assert(getRoot(t)), assert(getHum(t))
		task.spawn(function()
			hum.PlatformStand = true
			for _ = 1, 40 do
				if not root.Parent then
					break
				end
				root.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), 35, math.random(-15, 15))
				task.wait(0.125)
			end
			hum.PlatformStand = false
		end)
	end)
end)

define("trip", 2, function(admin, query)
	return applyTo(admin, query, true, "Tripped", function(t)
		local root, hum = assert(getRoot(t)), assert(getHum(t))
		hum.PlatformStand = true
		root.AssemblyLinearVelocity = root.CFrame.LookVector * 45 + Vector3.new(0, 12, 0)
		task.delay(2.5, function()
			hum.PlatformStand = false
		end)
	end)
end)

define("slap", 2, function(admin, query)
	return applyTo(admin, query, true, "Slapped", function(t)
		assert(getRoot(t)).AssemblyLinearVelocity = Vector3.new(math.random(-60, 60), 70, math.random(-60, 60))
	end)
end)

define("bounce", 2, function(admin, query)
	return applyTo(admin, query, true, "Bounced", function(t)
		local root = assert(getRoot(t))
		task.spawn(function()
			for _ = 1, 6 do
				if not root.Parent then
					break
				end
				root.AssemblyLinearVelocity = Vector3.new(0, 95, 0)
				task.wait(0.7)
			end
		end)
	end)
end)

define("firework", 2, function(admin, query)
	return applyTo(admin, query, true, "Launched a firework at", function(t)
		local root = assert(getRoot(t))
		local fire = Instance.new("Fire")
		fire.Size = 10
		fire.Parent = root
		root.AssemblyLinearVelocity = Vector3.new(0, 170, 0)
		task.delay(1.3, function()
			if root.Parent then
				local e = Instance.new("Explosion")
				e.Position = root.Position
				e.BlastPressure = 0
				e.BlastRadius = 16
				e.DestroyJointRadiusPercent = 0
				e.ExplosionType = Enum.ExplosionType.NoCraters
				e.Parent = Workspace
			end
			fire:Destroy()
		end)
	end)
end)

define("meteor", 2, function(admin, query)
	return applyTo(admin, query, true, "Dropped a meteor on", function(t)
		local pos = assert(getRoot(t)).Position
		local rock = Instance.new("Part")
		rock.Shape = Enum.PartType.Ball
		rock.Size = Vector3.new(8, 8, 8)
		rock.Material = Enum.Material.Neon
		rock.Color = Color3.fromRGB(255, 110, 40)
		rock.CanCollide = false
		rock.Position = pos + Vector3.new(0, 90, 0)
		rock.Parent = Workspace
		local fire = Instance.new("Fire")
		fire.Size = 20
		fire.Parent = rock
		rock.AssemblyLinearVelocity = Vector3.new(0, -160, 0)
		Debris:AddItem(rock, 8)
		local hit = false
		rock.Touched:Connect(function()
			if hit then
				return
			end
			hit = true
			local e = Instance.new("Explosion") -- harmless: no pressure, no joint breaking
			e.Position = rock.Position
			e.BlastPressure = 0
			e.BlastRadius = 14
			e.DestroyJointRadiusPercent = 0
			e.Parent = Workspace
			rock:Destroy()
		end)
	end)
end)

define("jail", 2, function(admin, query)
	return applyTo(admin, query, true, "Jailed", function(t)
		local root = assert(getRoot(t))
		if jails[t] then
			jails[t]:Destroy()
		end
		local model = Instance.new("Model")
		model.Name = "AdminJail_" .. t.Name
		local pos = root.Position
		local function wall(size, offset)
			local part = Instance.new("Part")
			part.Size = size
			part.Anchored = true
			part.CanCollide = true
			part.Material = Enum.Material.ForceField
			part.Color = Color3.fromRGB(255, 80, 80)
			part.Position = pos + offset
			part.Parent = model
		end
		wall(Vector3.new(10, 1, 10), Vector3.new(0, -3.6, 0))
		wall(Vector3.new(10, 1, 10), Vector3.new(0, 7.5, 0))
		wall(Vector3.new(10, 10, 1), Vector3.new(0, 2, 5))
		wall(Vector3.new(10, 10, 1), Vector3.new(0, 2, -5))
		wall(Vector3.new(1, 10, 10), Vector3.new(5, 2, 0))
		wall(Vector3.new(1, 10, 10), Vector3.new(-5, 2, 0))
		model.Parent = Workspace
		jails[t] = model
		Debris:AddItem(model, 25)
	end)
end)

define("unjail", 2, function(admin, query)
	return applyTo(admin, query, false, "Freed", function(t)
		local j = jails[t]
		assert(j and j.Parent)
		j:Destroy()
		jails[t] = nil
	end)
end)

define("size", 2, function(admin, query, kind)
	kind = str(kind, 12)
	local map = { giant = 2.5, tiny = 0.5, normal = 1, bighead = 3 }
	if not map[kind] then
		return false, "Unknown size."
	end
	return applyTo(admin, query, true, "Resized", function(t)
		local hum = assert(getHum(t))
		setBodyScale(hum, map[kind], kind == "bighead")
	end)
end)

define("particles", 2, function(admin, query, kind)
	kind = str(kind, 10)
	local classes = { sparkles = "Sparkles", smoke = "Smoke", fire = "Fire" }
	if kind ~= "clear" and kind ~= "trail" and not classes[kind] then
		return false, "Unknown effect."
	end
	return applyTo(admin, query, false, kind == "clear" and "Cleared effects on" or "Added effects to", function(t)
		local root = assert(getRoot(t))
		for _, c in root:GetChildren() do
			if string.sub(c.Name, 1, 8) == "AdminFX_" then
				c:Destroy()
			end
		end
		if kind == "trail" then
			local a0 = Instance.new("Attachment")
			a0.Name = "AdminFX_trailA"
			a0.Position = Vector3.new(0, 1.5, 0)
			a0.Parent = root
			local a1 = Instance.new("Attachment")
			a1.Name = "AdminFX_trailB"
			a1.Position = Vector3.new(0, -1.5, 0)
			a1.Parent = root
			local tr = Instance.new("Trail")
			tr.Name = "AdminFX_trail"
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Lifetime = 1.2
			tr.LightEmission = 1
			tr.Transparency = NumberSequence.new(0.1, 1)
			tr.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
				ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 190, 60)),
				ColorSequenceKeypoint.new(0.4, Color3.fromRGB(240, 255, 80)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(70, 230, 120)),
				ColorSequenceKeypoint.new(0.8, Color3.fromRGB(70, 150, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 90, 255)),
			})
			tr.Parent = root
		elseif kind ~= "clear" then
			local e = Instance.new(classes[kind])
			e.Name = "AdminFX_" .. kind
			e.Parent = root
		end
	end)
end)

local FX_NAMES = {
	blur = true, blind = true, dizzy = true, flip = true, shake = true,
	rainbow = true, boo = true, spincam = true, clear = true,
	reverse = true, fisheye = true, tunnel = true, bw = true,
}
define("fx", 2, function(admin, query, name, duration)
	name = str(name, 20)
	if not FX_NAMES[name] then
		return false, "Unknown prank."
	end
	local d = num(duration, 1, 120) or 8
	return applyTo(admin, query, true, "Pranked", function(t)
		fxEvent:FireClient(t, "fx", name, name == "clear" and 0 or d)
	end)
end)

-- Built-in tools (built from code, no assets needed) ----------------
local BUILTIN_TOOLS, BUILTIN_ORDER = {}, {}

local function defineTool(name, icon, build)
	BUILTIN_TOOLS[name] = { icon = icon, build = build }
	table.insert(BUILTIN_ORDER, name)
end

local function newTool(name, size, color, material, shape)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.ToolTip = name
	tool.RequiresHandle = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = size
	handle.Color = color
	handle.Material = material or Enum.Material.SmoothPlastic
	if shape then
		handle.Shape = shape
	end
	handle.Parent = tool
	return tool, handle
end

local function swordGrip(tool)
	tool.GripPos = Vector3.new(0, 0, -1.5)
	tool.GripForward = Vector3.new(-1, 0, 0)
	tool.GripRight = Vector3.new(0, 1, 0)
	tool.GripUp = Vector3.new(0, 0, 1)
end

local function holderOf(tool)
	local parent = tool.Parent
	if parent and parent:IsA("Model") then
		return Players:GetPlayerFromCharacter(parent), parent
	end
	return nil, nil
end

-- A swingable tool that does something to the player it hits.
-- Only works for the holder if they are Admin level (or Moderator if `anyLevel`).
local function weaponTool(name, color, material, onHit, anyLevel)
	local tool, handle = newTool(name, Vector3.new(1, 0.8, 4), color, material)
	swordGrip(tool)
	local swinging = false
	local recent = {}
	tool.Activated:Connect(function()
		if swinging then
			return
		end
		swinging = true
		local anim = Instance.new("StringValue")
		anim.Name = "toolanim"
		anim.Value = "Slash"
		anim.Parent = tool
		task.delay(0.6, function()
			swinging = false
		end)
	end)
	handle.Touched:Connect(function(hit)
		if not swinging then
			return
		end
		local owner = holderOf(tool)
		local model = hit:FindFirstAncestorOfClass("Model")
		local victim = model and Players:GetPlayerFromCharacter(model)
		if not owner or not victim or victim == owner then
			return
		end
		local needed = anyLevel and 1 or 2
		if getLevel(owner) < needed then
			return
		end
		if not anyLevel and not canTarget(owner, victim) then
			return
		end
		if recent[victim] and os.clock() - recent[victim] < 1 then
			return
		end
		recent[victim] = os.clock()
		pcall(onHit, owner, victim)
	end)
	return tool
end

local function coilTool(name, color, onEquip, onUnequip)
	local tool = newTool(name, Vector3.new(1.6, 1.6, 1.6), color, Enum.Material.Neon, Enum.PartType.Ball)
	local hum, saved
	tool.Equipped:Connect(function()
		hum = tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid")
		if hum then
			saved = onEquip(hum)
		end
	end)
	tool.Unequipped:Connect(function()
		if hum then
			onUnequip(hum, saved)
		end
	end)
	return tool
end

defineTool("Speed Coil", "⚡", function()
	return coilTool("Speed Coil", Color3.fromRGB(255, 220, 60), function(h)
		local old = h.WalkSpeed
		h.WalkSpeed = 40
		return old
	end, function(h, old)
		h.WalkSpeed = old or 16
	end)
end)

defineTool("Gravity Coil", "🌙", function()
	return coilTool("Gravity Coil", Color3.fromRGB(120, 170, 255), function(h)
		local old = h.JumpPower
		h.UseJumpPower = true
		h.JumpPower = 110
		return old
	end, function(h, old)
		h.JumpPower = old or 50
	end)
end)

defineTool("Rocket Boots", "🚀", function()
	local tool, handle = newTool("Rocket Boots", Vector3.new(1.4, 1, 1.8), Color3.fromRGB(230, 90, 60), Enum.Material.Metal)
	local fire = Instance.new("Fire")
	fire.Enabled = false
	fire.Size = 8
	fire.Parent = handle
	local cooling = false
	tool.Activated:Connect(function()
		local _, char = holderOf(tool)
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or cooling then
			return
		end
		cooling = true
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, 130, v.Z)
		fire.Enabled = true
		task.delay(0.5, function()
			fire.Enabled = false
		end)
		task.delay(0.9, function()
			cooling = false
		end)
	end)
	return tool
end)

defineTool("Dash Boots", "💨", function()
	local tool = newTool("Dash Boots", Vector3.new(1.4, 1, 1.8), Color3.fromRGB(80, 200, 255), Enum.Material.Neon)
	local cooling = false
	tool.Activated:Connect(function()
		local _, char = holderOf(tool)
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or cooling then
			return
		end
		cooling = true
		root.AssemblyLinearVelocity = root.CFrame.LookVector * 95 + Vector3.new(0, 25, 0)
		task.delay(0.7, function()
			cooling = false
		end)
	end)
	return tool
end)

defineTool("Kill Sword", "🗡️", function()
	return weaponTool("Kill Sword", Color3.fromRGB(255, 60, 60), Enum.Material.Neon, function(_, victim)
		assert(getHum(victim)).Health = 0
	end)
end)

defineTool("Fling Bat", "🏏", function()
	return weaponTool("Fling Bat", Color3.fromRGB(150, 100, 55), Enum.Material.Wood, function(owner, victim)
		local dir = assert(getRoot(owner)).CFrame.LookVector
		assert(getRoot(victim)).AssemblyLinearVelocity = dir * 130 + Vector3.new(0, 90, 0)
	end)
end)

defineTool("Freeze Wand", "🧊", function()
	return weaponTool("Freeze Wand", Color3.fromRGB(120, 230, 255), Enum.Material.Neon, function(_, victim)
		local root = assert(getRoot(victim))
		root.Anchored = true
		task.delay(4, function()
			root.Anchored = false
		end)
	end)
end)

defineTool("Heal Wand", "💚", function()
	return weaponTool("Heal Wand", Color3.fromRGB(80, 230, 130), Enum.Material.Neon, function(_, victim)
		local h = assert(getHum(victim))
		h.Health = h.MaxHealth
	end, true)
end)

defineTool("Torch", "🔥", function()
	local tool, handle = newTool("Torch", Vector3.new(0.5, 0.5, 2.4), Color3.fromRGB(120, 80, 40), Enum.Material.Wood)
	swordGrip(tool)
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Parent = handle
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 80)
	light.Range = 18
	light.Brightness = 2
	light.Parent = handle
	return tool
end)

defineTool("Glow Stick", "🟢", function()
	local tool, handle = newTool("Glow Stick", Vector3.new(0.35, 0.35, 2), Color3.fromRGB(80, 255, 120), Enum.Material.Neon)
	swordGrip(tool)
	local light = Instance.new("PointLight")
	light.Color = handle.Color
	light.Range = 16
	light.Brightness = 3
	light.Parent = handle
	return tool
end)

defineTool("Rainbow Wand", "🌈", function()
	local tool, handle = newTool("Rainbow Wand", Vector3.new(0.4, 0.4, 2.6), Color3.new(1, 1, 1), Enum.Material.Neon)
	swordGrip(tool)
	Instance.new("Sparkles").Parent = handle
	task.spawn(function()
		local t = 0
		while tool.Parent do
			t += 0.03
			handle.Color = Color3.fromHSV(t % 1, 0.8, 1)
			task.wait(0.06)
		end
	end)
	return tool
end)

defineTool("Golden Apple", "🍎", function()
	local tool = newTool("Golden Apple", Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(255, 205, 60), Enum.Material.Neon, Enum.PartType.Ball)
	tool.Activated:Connect(function()
		local _, char = holderOf(tool)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = hum.MaxHealth
			tool:Destroy()
		end
	end)
	return tool
end)

-- Game items --------------------------------------------------------
-- Every Tool in the game shows up in "Give Tool" automatically.
local ITEM_ICONS = {
	["Dental Scraper"] = "🦷",
	Sword = "⚔️",
	Toothpick = "🥢",
	["Rainbow Star Periastron"] = "🌟",
}

-- Tools lying on the map can be picked up or fall out of the world,
-- so keep a copy of each one from server start.
local mapTemplates = {}
for _, d in Workspace:GetDescendants() do
	if d:IsA("BackpackItem") and not mapTemplates[d.Name] then
		mapTemplates[d.Name] = d:Clone()
	end
end

-- name -> template. The first place a name is found wins.
local function findGameItems()
	local items = {}
	local containers = { ReplicatedStorage, game:GetService("ServerStorage"), game:GetService("StarterPack") }
	if ToolsFolder then
		table.insert(containers, 1, ToolsFolder)
	end
	for _, container in containers do
		for _, d in container:GetDescendants() do
			if d:IsA("BackpackItem") and not items[d.Name] then
				items[d.Name] = d
			end
		end
	end
	for name, template in mapTemplates do
		items[name] = items[name] or template
	end
	return items
end

local function giveGameItem(player, template)
	local handle = template:FindFirstChild("Handle")
	local weld = handle and handle:FindFirstChild("Weld")
	if weld and not weld:IsA("Weld") then
		weld = nil
	end
	-- Dental Scraper, Toothpick and Sword don't work from the Backpack: like their pickup
	-- scripts, put them straight into the character.
	if not weld and template.Name ~= "Sword" then
		template:Clone().Parent = assert(player:FindFirstChildOfClass("Backpack"))
		return
	end
	local char = assert(player.Character)
	local root = assert(getRoot(player))
	if char:FindFirstChild(template.Name) then
		return
	end
	local tool = template:Clone()
	if weld then
		tool.Handle.Position = root.Position
	end
	tool.Parent = char
	if weld then
		tool.Handle.Weld.Part1 = root
	end
end

define("listtools", 2, function()
	local list = {}
	local items = findGameItems()
	local names = {}
	for name in items do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	for _, name in names do
		table.insert(list, { name = name, icon = ITEM_ICONS[name] or "🧰", custom = true })
	end
	for _, name in BUILTIN_ORDER do
		if not items[name] then
			table.insert(list, { name = name, icon = BUILTIN_TOOLS[name].icon, custom = false })
		end
	end
	return true, list
end)

define("give", 2, function(admin, query, toolName)
	toolName = str(toolName, 100)
	local item = findGameItems()[toolName]
	local builtin = BUILTIN_TOOLS[toolName]
	if not item and not builtin then
		return false, "Tool not found."
	end
	return applyTo(admin, query, false, "Gave " .. toolName .. " to", function(t)
		if item then
			giveGameItem(t, item)
		else
			builtin.build().Parent = assert(t:FindFirstChildOfClass("Backpack"))
		end
	end)
end)

-- "Give" tab: the tools and potions of this game. The client gets the list with "init".
-- This script is sandboxed, and so is everything it clones: a tool made here could not fire the game's remotes.
-- So the game's own scripts make the items, with the same code as when a player picks one up. They answer these
-- functions: KamienSerwer (Dental Scraper), WykalaczkaSerwer (Toothpick), SwordService (Sword), PotkiSerwer (Potka).
local giveItems, giveList = {}, {} -- [id] = { name, label, level, maker }; rows for the client, in order
do
	local folder = Instance.new("Folder")
	folder.Name = "PanelDaj"
	local makers = {}
	for _, name in { "Sword", "Toothpick", "Dental Scraper", "Potka" } do
		makers[name] = Instance.new("BindableFunction")
		makers[name].Name = name
		makers[name].Parent = folder
	end
	folder.Parent = game:GetService("ServerStorage")

	-- One row per kind of item. With more than one level the client lets you pick which one.
	local function add(name, icon, maker, items)
		table.sort(items, function(a, b)
			return a.level < b.level
		end)
		local levels = {}
		for _, item in items do
			giveItems[item.id] = {
				name = item.name,
				label = (maker ~= "Potka" and #items > 1) and item.name .. " level " .. item.level or item.name,
				level = item.level,
				maker = makers[maker],
				potion = maker == "Potka",
			}
			table.insert(levels, { id = item.id, level = item.level })
		end
		table.insert(giveList, { text = icon .. " " .. name, levels = levels })
	end
	-- Tools and how many levels each one has.
	for _, t in { { "Sword", 1 }, { "Toothpick", 1 }, { "Dental Scraper", 2 } } do
		local name, items = t[1], {}
		for level = 1, t[2] do
			items[level] = { id = name .. " " .. level, name = name, level = level }
		end
		if ReplicatedStorage:FindFirstChild(name) then
			add(name, ITEM_ICONS[name], name, items)
		end
	end
	-- Potions: every level that stands on the map.
	local onMap = Workspace:FindFirstChild("Potki")
	for _, power in { { "Speed", "⚡" }, { "Jump", "⬆️" }, { "Health", "❤️" } } do
		local items = {}
		for _, potion in onMap and onMap:GetChildren() or {} do
			local prompt = potion:FindFirstChildWhichIsA("ProximityPrompt", true)
			if prompt and potion:GetAttribute("Moc") == power[1] then
				table.insert(items, { id = potion.Name, name = prompt.ObjectText, level = potion:GetAttribute("Poziom") or 1 })
			end
		end
		if #items > 0 then
			add(power[1] .. " Potion", power[2], "Potka", items)
		end
	end
end

-- Exactly like picking it up. Tools: one of each, straight into the hand. Potions: as many as you want, to the backpack.
define("giveitem", 2, function(admin, query, id)
	local item = giveItems[str(id, 60)]
	if not item then
		return false, "Item not found."
	end
	query = str(query, 50)
	local target = query == "" and admin or findPlayers(admin, query)[1]
	if not target then
		return false, "Player is not on this server: " .. query
	end
	local char = target.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local backpack = target:FindFirstChildOfClass("Backpack")
	if not (hum and hum.Health > 0 and getRoot(target) and backpack) then
		return false, target.Name .. " is dead right now. Try again in a moment."
	end

	local function has()
		return char:FindFirstChild(item.name) or backpack:FindFirstChild(item.name)
	end
	local function hasLevel()
		return has() and (has():GetAttribute("Poziom") or 1)
	end
	if not item.potion and hasLevel() == item.level then
		return false, target.Name .. " already has " .. item.label .. "."
	end
	item.maker:Invoke(target, item.id, item.level) -- another level of a tool replaces the one they have
	if not has() then
		return false, "Could not give " .. item.label .. ". Try again."
	end
	if not item.potion and hasLevel() ~= item.level then
		return false, target.Name .. " has unlocked level " .. hasLevel() .. ", so they always get that one."
	end
	log(admin, "Gave " .. item.label .. " to " .. target.Name)
	return true, "Gave " .. item.label .. " to " .. target.Name .. "."
end)

-- "Teleport" tab: takes the admin to the start of a level. TeleportSerwer knows the places and does the move.
local teleportToLevel = Instance.new("BindableFunction")
teleportToLevel.Name = "PanelTeleport"
teleportToLevel.Parent = game:GetService("ServerStorage")

define("tplevel", 1, function(admin, level)
	if not teleportToLevel:Invoke(admin, str(level, 20)) then
		return false, "Could not teleport. Try again in a moment."
	end
	return true, "Teleported."
end)

-- Preferences -------------------------------------------------------
define("setprefs", 1, function(admin, theme, scale)
	local p = loadPrefs(admin)
	theme = str(theme, 24)
	if theme ~= "" and string.match(theme, "^[%w ]+$") then
		p.theme = theme
	end
	local sc = num(scale, 0.6, 1.5)
	if sc then
		p.scale = sc
	end
	if not prefSavePending[admin] then
		prefSavePending[admin] = true
		task.delay(3, function()
			prefSavePending[admin] = nil
			pcall(function()
				prefStore:SetAsync(tostring(admin.UserId), p)
			end)
		end)
	end
	return true
end)

-- Server -----------------------------------------------------------
define("announce", 2, function(admin, text, duration)
	text = str(text, 250)
	if text == "" then
		return false, "Type an announcement first."
	end
	local d = num(duration, 3, 30) or 8
	announceEvent:FireAllClients(text, admin.DisplayName, d)
	log(admin, "Announced: " .. text)
	return true, "Announcement sent."
end)

define("gravity", 2, function(admin, value)
	local g = num(value, 0, 500)
	if not g then
		return false, "Enter a number."
	end
	Workspace.Gravity = g
	log(admin, "Set gravity to " .. g)
	return true, "Gravity set to " .. g .. "."
end)

define("settime", 2, function(admin, value)
	local h = num(value, 0, 24)
	if not h then
		return false, "Enter an hour from 0 to 24."
	end
	Lighting.ClockTime = h
	log(admin, "Set time to " .. h)
	return true, "Time set to " .. h .. ":00."
end)

define("shutdown", 3, function(admin, reason)
	reason = str(reason, 100)
	shuttingDown = true
	log(admin, "Shut down the server")
	local msg = "This server was closed by an admin." .. (reason ~= "" and ("\nReason: " .. reason) or "")
	for _, p in Players:GetPlayers() do
		p:Kick(msg)
	end
	return true, "Shutting down..."
end)

-- Roles ------------------------------------------------------------
local function roleList()
	local list = {}
	for id, r in roleData.roles do
		table.insert(list, {
			id = id,
			name = r.name,
			icon = r.icon,
			color = r.color,
			level = tonumber(r.level) or 0,
		})
	end
	table.sort(list, function(a, b)
		if a.level ~= b.level then
			return a.level > b.level
		end
		return string.lower(a.name) < string.lower(b.name)
	end)
	return list
end

define("roles", 2, function()
	refreshRoles(false)
	return true, roleList()
end)

define("setrole", 2, function(admin, query, roleId)
	local adminLevel = getLevel(admin)
	roleId = str(roleId, 40)

	local role
	if roleId ~= "" then
		role = roleData.roles[roleId]
		if not role then
			return false, "That role doesn't exist."
		end
		if adminLevel < 3 and (tonumber(role.level) or 0) >= adminLevel then
			return false, "You can only give roles below your own level."
		end
	end

	local userId, name, online, err = resolveUser(admin, str(query, 50))
	if not userId then
		return false, err
	end
	if adminLevel < 3 then
		if userId == admin.UserId then
			return false, "You can't change your own role."
		end
		if online and not canTarget(admin, online) then
			return false, "You can't change that player's role."
		end
		local current = roleOf(userId)
		if current and (tonumber(current.level) or 0) >= adminLevel then
			return false, "You can't change that player's role."
		end
	end

	local key = tostring(userId)
	mutateRoles(function(t)
		t.assign[key] = roleId ~= "" and roleId or nil
	end)
	if online then
		refreshPlayerRole(online)
	end

	if role then
		log(admin, "Gave role " .. role.name .. " to " .. name)
		return true, "Gave " .. role.name .. " to " .. name .. "."
	end
	log(admin, "Removed the role of " .. name)
	return true, "Removed the role of " .. name .. "."
end)

-- "Give Admin" tab: gives the Admin role (level 2) by username, online or offline. Saved for good.
-- Only level 3 (Owner) can do it, so new admins can't make more admins.
define("giveadmin", 3, function(admin, query)
	local userId, name, err = userFromName(query)
	if not userId then
		return false, err
	end
	refreshRoles(true)
	local online = Players:GetPlayerByUserId(userId)
	local listed = Config.Admins[userId]
	local current = roleOf(userId)
	if
		userId == admin.UserId
		or (game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId)
		or (listed and (listed == true and 2 or listed) >= 2)
		or (current and (tonumber(current.level) or 0) >= 2)
	then
		return false, name .. " is already an admin."
	end

	local saved = mutateRoles(function(t)
		local roleId
		for id, r in t.roles do
			if r.name == "Admin" and tonumber(r.level) == 2 then
				roleId = id
				break
			end
		end
		if not roleId then -- someone deleted the role
			roleId = makeId(t.roles, "Admin")
			t.roles[roleId] = { name = "Admin", icon = "⚔️", color = "FF7A59", level = 2 }
		end
		t.assign[tostring(userId)] = roleId
	end)
	if online and online.Parent then
		refreshPlayerRole(online) -- the panel shows up for them right away
	end
	log(admin, "Gave admin to " .. name)
	if not saved then
		return false, name .. " is an admin only on this server. Roblox did not save it. Try again later."
	end
	return true, name .. " is now an admin." .. (online and "" or " They get the panel when they join.")
end)

define("createrole", 3, function(admin, name, icon, color, level)
	name = str(name, 24)
	if name == "" then
		return false, "Enter a role name."
	end
	icon = limitChars(str(icon, 16), 3)
	if icon == "" then
		icon = "⭐"
	end
	color = string.upper((string.gsub(str(color, 8), "#", "")))
	if not string.match(color, "^%x%x%x%x%x%x$") then
		color = "FFFFFF"
	end
	local lvl = math.floor(num(level, 0, 3) or 0)

	mutateRoles(function(t)
		t.roles[makeId(t.roles, name)] = { name = name, icon = icon, color = color, level = lvl }
	end)
	log(admin, "Created role " .. name .. " (level " .. lvl .. ")")
	return true, "Created role " .. name .. "."
end)

define("deleterole", 3, function(admin, roleId)
	roleId = str(roleId, 40)
	local role = roleData.roles[roleId]
	if not role then
		return false, "That role doesn't exist."
	end
	local name = role.name
	mutateRoles(function(t)
		t.roles[roleId] = nil
		for userId, id in t.assign do
			if id == roleId then
				t.assign[userId] = nil
			end
		end
	end)
	for _, p in Players:GetPlayers() do
		refreshPlayerRole(p)
	end
	log(admin, "Deleted role " .. name)
	return true, "Deleted role " .. name .. "."
end)

---------------------------------------------------------------------
-- Events
---------------------------------------------------------------------
local EVENTS = {}
local activeEvents = {} -- id -> { cleanup, endsAt, token }

local function defineEvent(id, name, icon, desc, startFn)
	table.insert(EVENTS, { id = id, name = name, icon = icon, desc = desc, start = startFn })
end

local function findEvent(id)
	for _, e in EVENTS do
		if e.id == id then
			return e
		end
	end
	return nil
end

-- Runs fn(humanoid) for every current and future character. Returns a stop function.
local function eachHumanoid(fn)
	local conns = {}
	local function hook(p)
		local function onChar(char)
			local hum = char:WaitForChild("Humanoid", 5)
			if hum then
				fn(hum)
			end
		end
		if p.Character then
			task.spawn(onChar, p.Character)
		end
		table.insert(conns, p.CharacterAdded:Connect(onChar))
	end
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	table.insert(conns, Players.PlayerAdded:Connect(hook))
	return function()
		for _, c in conns do
			c:Disconnect()
		end
	end
end

local function stopEvent(id)
	local a = activeEvents[id]
	if not a then
		return false
	end
	activeEvents[id] = nil
	pcall(a.cleanup)
	return true
end

defineEvent("lowgrav", "Low Gravity", "🌙", "Everyone floats with moon-like gravity.", function()
	local old = Workspace.Gravity
	Workspace.Gravity = 40
	return function()
		Workspace.Gravity = old
	end
end)

defineEvent("hyperspeed", "Hyper Speed", "⚡", "Everyone runs at super speed.", function()
	local stop = eachHumanoid(function(h)
		h.WalkSpeed = 40
	end)
	return function()
		stop()
		for _, p in Players:GetPlayers() do
			local h = getHum(p)
			if h then
				h.WalkSpeed = 16
			end
		end
	end
end)

defineEvent("superjump", "Super Jump", "🦘", "Everyone can jump extremely high.", function()
	local stop = eachHumanoid(function(h)
		h.UseJumpPower = true
		h.JumpPower = 120
	end)
	return function()
		stop()
		for _, p in Players:GetPlayers() do
			local h = getHum(p)
			if h then
				h.JumpPower = 50
			end
		end
	end
end)

defineEvent("night", "Midnight", "🌃", "Turns the world dark and mysterious.", function()
	local clock, amb, outAmb, bright = Lighting.ClockTime, Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness
	Lighting.ClockTime = 0
	Lighting.Ambient = Color3.fromRGB(25, 25, 55)
	Lighting.OutdoorAmbient = Color3.fromRGB(25, 25, 55)
	Lighting.Brightness = 1
	return function()
		Lighting.ClockTime = clock
		Lighting.Ambient = amb
		Lighting.OutdoorAmbient = outAmb
		Lighting.Brightness = bright
	end
end)

defineEvent("disco", "Disco Party", "🪩", "Rainbow lighting flashes across the screen.", function()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "AdminDisco"
	cc.Saturation = 0.6
	cc.Parent = Lighting
	local running = true
	task.spawn(function()
		local t = 0
		while running do
			t += 0.02
			cc.TintColor = Color3.fromHSV(t % 1, 0.45, 1)
			task.wait(0.03)
		end
	end)
	return function()
		running = false
		cc:Destroy()
	end
end)

defineEvent("fog", "Thick Fog", "🌫️", "A heavy fog rolls over the map.", function()
	local fStart, fEnd, fColor = Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local oldDensity = atm and atm.Density
	Lighting.FogStart = 0
	Lighting.FogEnd = 180
	Lighting.FogColor = Color3.fromRGB(180, 185, 195)
	if atm then
		atm.Density = 0.6
	end
	return function()
		Lighting.FogStart = fStart
		Lighting.FogEnd = fEnd
		Lighting.FogColor = fColor
		if atm and atm.Parent and oldDensity then
			atm.Density = oldDensity
		end
	end
end)

-- Helpers for the bigger events ------------------------------------
local activeWeather = {}
local function setWeather(name, on)
	activeWeather[name] = on or nil
	fxEvent:FireAllClients("weather", name, on)
end

-- Dashboard extras (Overview page) ------------------------------------
define("givemoney", 2, function(admin, query, amount)
	local n = num(amount, -1000000000, 1000000000)
	if not n then
		return false, "Type a number."
	end
	n = math.floor(n)
	local done, failed = 0, 0
	local ok, msg = applyTo(admin, query, false, "Gave " .. n .. " teeth to", function(t)
		local ls = t:FindFirstChild("leaderstats")
		local stat
		if ls then
			for _, name in { "Teeth", "Money", "Cash", "Coins", "Gold", "Gems", "Points" } do
				local v = ls:FindFirstChild(name)
				if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then
					stat = v
					break
				end
			end
			stat = stat or ls:FindFirstChildWhichIsA("IntValue") or ls:FindFirstChildWhichIsA("NumberValue")
		end
		assert(stat, "no currency")
		stat.Value += n
	end)
	if not ok then
		return false, "That player has no Teeth in leaderstats."
	end
	return ok, msg
end)

define("teams", 1, function()
	local list = {}
	for _, t in game:GetService("Teams"):GetTeams() do
		table.insert(list, t.Name)
	end
	return true, list
end)

define("setteam", 2, function(admin, query, teamName)
	teamName = string.lower(str(teamName, 50))
	local team
	for _, t in game:GetService("Teams"):GetTeams() do
		if string.lower(t.Name) == teamName then
			team = t
			break
		end
	end
	if not team then
		return false, "Team not found."
	end
	return applyTo(admin, query, false, "Moved to " .. team.Name .. ":", function(t)
		t.Neutral = false
		t.Team = team
	end)
end)

-- Teleport locations: Parts/Models inside Workspace.AdminTeleports, else SpawnLocations
local function collectLocations()
	local list = {}
	local folder = Workspace:FindFirstChild("AdminTeleports")
	if folder then
		for _, o in folder:GetChildren() do
			if o:IsA("BasePart") or o:IsA("Model") then
				table.insert(list, { name = o.Name, desc = tostring(o:GetAttribute("Description") or "Teleport location"), inst = o })
			end
		end
	end
	if #list == 0 then
		for _, o in Workspace:GetDescendants() do
			if o:IsA("SpawnLocation") and #list < 8 then
				table.insert(list, { name = o.Name, desc = "Spawn point", inst = o })
			end
		end
	end
	return list
end

define("tplocations", 1, function()
	local out = {}
	for _, l in collectLocations() do
		table.insert(out, { name = l.name, desc = l.desc })
	end
	return true, out
end)

define("tploc", 1, function(admin, query, locName)
	locName = str(locName, 60)
	local found
	for _, l in collectLocations() do
		if l.name == locName then
			found = l.inst
			break
		end
	end
	if not found then
		return false, "Location not found."
	end
	local cf = found:IsA("Model") and found:GetPivot() or found.CFrame
	local i = 0
	return applyTo(admin, query, true, "Teleported to " .. locName .. ":", function(t)
		local n = i
		i += 1
		assert(t.Character):PivotTo(cf * CFrame.new((n % 4) * 4, 4, math.floor(n / 4) * 4))
	end)
end)

-- Game controls (switches on the Overview page).
-- State lives in Workspace attributes so your own game scripts can read it:
--   AdminAutoStart, AdminMusic, AdminWeather, AdminPVP
local GAME_TOGGLES = { autostart = "AdminAutoStart", music = "AdminMusic", weather = "AdminWeather", pvp = "AdminPVP" }
define("gametoggle", 2, function(admin, key, on)
	local attr = GAME_TOGGLES[str(key, 20)]
	if not attr then
		return false, "Unknown control."
	end
	on = on == true
	Workspace:SetAttribute(attr, on)
	if attr == "AdminMusic" then
		for _, s in game:GetService("SoundService"):GetDescendants() do
			if s:IsA("Sound") and s.Looped then
				s.Playing = on
			end
		end
	elseif attr == "AdminWeather" then
		setWeather("rain", on)
	end
	log(admin, (on and "Enabled " or "Disabled ") .. key)
	return true, (on and "Enabled " or "Disabled ") .. key .. "."
end)

-- Changes Lighting properties (and optionally Atmosphere density). Returns a restore function.
local function applyLighting(changes, density)
	local saved = {}
	for prop, value in changes do
		saved[prop] = Lighting[prop]
		Lighting[prop] = value
	end
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local oldDensity = atm and atm.Density
	if atm and density then
		atm.Density = density
	end
	return function()
		for prop, value in saved do
			Lighting[prop] = value
		end
		if atm and atm.Parent and oldDensity then
			atm.Density = oldDensity
		end
	end
end

local function colorTint(color, saturation, contrast)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "AdminEventTint"
	cc.TintColor = color
	cc.Saturation = saturation or 0
	cc.Contrast = contrast or 0
	cc.Parent = Lighting
	return function()
		cc:Destroy()
	end
end

-- An event that shows a client-side weather overlay (rain, snow, emojis...) + optional lighting/tint.
local function weatherEvent(id, name, icon, desc, weatherName, lighting, density, extra)
	defineEvent(id, name, icon, desc, function()
		local restore = applyLighting(lighting or {}, density)
		setWeather(weatherName, true)
		local extraCleanup = extra and extra() or nil
		return function()
			setWeather(weatherName, false)
			restore()
			if extraCleanup then
				extraCleanup()
			end
		end
	end)
end

local C3 = Color3.fromRGB

-- Weather ------------------------------------------------------------
weatherEvent("rain", "Rainfall", "🌧️", "Rain falls over the whole server.", "rain", {
	Brightness = 1, Ambient = C3(70, 80, 100), OutdoorAmbient = C3(90, 100, 120), FogEnd = 650, FogColor = C3(120, 130, 145),
}, 0.45)

weatherEvent("storm", "Thunderstorm", "⛈️", "Heavy rain with lightning flashes.", "storm", {
	Brightness = 0.8, Ambient = C3(45, 50, 65), OutdoorAmbient = C3(60, 65, 80), FogEnd = 380, FogColor = C3(80, 88, 100),
}, 0.6)

weatherEvent("snow", "Snowfall", "❄️", "Soft snow drifts down.", "snow", {
	Brightness = 2, Ambient = C3(150, 165, 190), OutdoorAmbient = C3(170, 185, 210), FogEnd = 800, FogColor = C3(220, 230, 245),
}, 0.35)

weatherEvent("halloween", "Halloween", "🎃", "Spooky night with pumpkins, ghosts and bats.", "halloween", {
	ClockTime = 0, Ambient = C3(70, 35, 80), OutdoorAmbient = C3(120, 60, 30), Brightness = 1, FogEnd = 420, FogColor = C3(60, 25, 10),
}, nil, function()
	return colorTint(C3(255, 175, 115), 0.2, 0.1)
end)

weatherEvent("christmas", "Christmas", "🎄", "Snow, gifts and festive lights.", "christmas", {
	ClockTime = 21, Ambient = C3(80, 90, 120), OutdoorAmbient = C3(100, 110, 140), FogEnd = 900, FogColor = C3(200, 215, 235),
}, nil, function()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "AdminEventTint"
	cc.Saturation = 0.3
	cc.Parent = Lighting
	local running = true
	task.spawn(function()
		local red = true
		while running do
			cc.TintColor = red and C3(255, 200, 200) or C3(200, 255, 205)
			red = not red
			task.wait(1.2)
		end
	end)
	return function()
		running = false
		cc:Destroy()
	end
end)

weatherEvent("autumn", "Autumn Leaves", "🍂", "Warm sunset with falling leaves.", "autumn", {
	ClockTime = 17.5, Ambient = C3(150, 100, 60), OutdoorAmbient = C3(170, 120, 70),
}, nil, function()
	return colorTint(C3(255, 215, 170), 0.15, 0.05)
end)

weatherEvent("underwater", "Underwater", "🌊", "The whole map feels like the ocean floor.", "underwater", {
	FogEnd = 130, FogColor = C3(30, 100, 140), Ambient = C3(40, 90, 120), OutdoorAmbient = C3(50, 110, 140),
}, 0.7, function()
	return colorTint(C3(130, 210, 235), 0.1, 0)
end)

weatherEvent("space", "Outer Space", "🚀", "Dark sky, drifting stars and low gravity.", "space", {
	ClockTime = 0, Ambient = C3(30, 25, 60), OutdoorAmbient = C3(40, 30, 80),
}, nil, function()
	local old = Workspace.Gravity
	Workspace.Gravity = 40
	return function()
		Workspace.Gravity = old
	end
end)

weatherEvent("starfall", "Starfall", "🌠", "Stars rain down from a purple night sky.", "starfall", {
	ClockTime = 0, Ambient = C3(60, 40, 100), OutdoorAmbient = C3(70, 50, 120),
})

-- Rain of goodies ---------------------------------------------------
weatherEvent("confetti", "Confetti Rain", "🎊", "Colorful confetti falls on everyone.", "confetti")
weatherEvent("candy", "Candy Rain", "🍬", "Sweets fall from the sky.", "candy", nil, nil, function()
	return colorTint(C3(255, 225, 245), 0.3, 0)
end)
weatherEvent("money", "Money Rain", "💸", "Cash showers down on everyone.", "money", nil, nil, function()
	return colorTint(C3(255, 248, 205), 0.1, 0)
end)
weatherEvent("pizza", "Pizza Party", "🍕", "Pizza, burgers and fries rain down.", "pizza")
weatherEvent("hearts", "Love Day", "💖", "Hearts float down with a pink glow.", "hearts", nil, nil, function()
	return colorTint(C3(255, 205, 225), 0.25, 0)
end)

-- Lighting / mood -----------------------------------------------------
defineEvent("blackout", "Blackout", "🔦", "Almost total darkness.", function()
	return applyLighting({
		ClockTime = 0, Brightness = 0, Ambient = C3(5, 5, 8), OutdoorAmbient = C3(8, 8, 12),
	}, nil)
end)

defineEvent("sunset", "Golden Hour", "🌇", "A warm, glowing sunset.", function()
	local restore = applyLighting({ ClockTime = 17.8, Ambient = C3(160, 110, 80), OutdoorAmbient = C3(190, 130, 90) })
	local tint = colorTint(C3(255, 220, 180), 0.2, 0.05)
	return function()
		restore()
		tint()
	end
end)

-- Gravity / movement / size -------------------------------------------
defineEvent("zerog", "Zero Gravity", "🛸", "Almost no gravity, everyone floats.", function()
	local old = Workspace.Gravity
	Workspace.Gravity = 6
	return function()
		Workspace.Gravity = old
	end
end)

defineEvent("heavy", "Heavy Gravity", "🪨", "Everything feels extremely heavy.", function()
	local old = Workspace.Gravity
	Workspace.Gravity = 350
	return function()
		Workspace.Gravity = old
	end
end)

defineEvent("slowmo", "Slow Motion", "🐌", "Everyone moves in slow motion.", function()
	local stop = eachHumanoid(function(h)
		h.WalkSpeed = 6
		h.UseJumpPower = true
		h.JumpPower = 25
	end)
	return function()
		stop()
		for _, p in Players:GetPlayers() do
			local h = getHum(p)
			if h then
				h.WalkSpeed = 16
				h.JumpPower = 50
			end
		end
	end
end)

local function sizeEvent(id, name, icon, desc, scale, headOnly)
	defineEvent(id, name, icon, desc, function()
		local stop = eachHumanoid(function(h)
			setBodyScale(h, scale, headOnly)
		end)
		return function()
			stop()
			for _, p in Players:GetPlayers() do
				local h = getHum(p)
				if h then
					setBodyScale(h, 1)
				end
			end
		end
	end)
end
sizeEvent("giant", "Giant Mode", "🦖", "Everyone becomes a giant.", 2.4, false)
sizeEvent("tiny", "Tiny Mode", "🐜", "Everyone shrinks to a tiny size.", 0.5, false)
sizeEvent("bighead", "Big Heads", "🤯", "Everyone gets a giant head.", 3, true)

defineEvent("earthquake", "Earthquake", "🌍", "The whole screen shakes for everyone.", function(secs)
	fxEvent:FireAllClients("fx", "shake", secs)
	return function()
		fxEvent:FireAllClients("fx", "shake", 0)
	end
end)

define("eventlist", 2, function()
	local list = {}
	for _, e in EVENTS do
		local a = activeEvents[e.id]
		table.insert(list, {
			id = e.id,
			name = e.name,
			icon = e.icon,
			desc = e.desc,
			active = a ~= nil,
			remaining = a and math.max(0, a.endsAt - os.time()) or 0,
		})
	end
	return true, list
end)

define("startevent", 2, function(admin, id, seconds)
	id = str(id, 30)
	local def = findEvent(id)
	if not def then
		return false, "Unknown event."
	end
	if activeEvents[id] then
		return false, def.name .. " is already running."
	end
	local secs = math.floor(num(seconds, 5, 3600) or Config.EventDefaultDuration)

	local ok, cleanup = pcall(def.start, secs)
	if not ok then
		warn("[AdminPanel] Event '" .. id .. "' failed: " .. tostring(cleanup))
		return false, "That event failed to start."
	end

	local token = {}
	activeEvents[id] = { cleanup = cleanup, endsAt = os.time() + secs, token = token }
	task.delay(secs, function()
		local a = activeEvents[id]
		if a and a.token == token then
			stopEvent(id)
			announceEvent:FireAllClients(def.icon .. " " .. def.name .. " has ended.", "Events", 4)
		end
	end)

	announceEvent:FireAllClients(def.icon .. " " .. def.name .. " has started!", "Events", 6)
	log(admin, "Started event " .. def.name .. " for " .. secs .. "s")
	return true, "Started " .. def.name .. "."
end)

define("stopevent", 2, function(admin, id)
	id = str(id, 30)
	local def = findEvent(id)
	if not def or not stopEvent(id) then
		return false, "That event isn't running."
	end
	announceEvent:FireAllClients(def.icon .. " " .. def.name .. " has ended.", "Events", 4)
	log(admin, "Stopped event " .. def.name)
	return true, "Stopped " .. def.name .. "."
end)

define("stopevents", 2, function(admin)
	local count = 0
	for id in activeEvents do
		if stopEvent(id) then
			count += 1
		end
	end
	if count == 0 then
		return false, "No events are running."
	end
	log(admin, "Stopped all events")
	return true, "Stopped all events."
end)

---------------------------------------------------------------------
-- NEW: more trolls
---------------------------------------------------------------------
define("tornado", 2, function(admin, query)
	return applyTo(admin, query, true, "Sent a tornado at", function(t)
		local root, hum = assert(getRoot(t)), assert(getHum(t))
		task.spawn(function()
			hum.PlatformStand = true
			for i = 1, 36 do
				if not root.Parent then
					break
				end
				root.AssemblyAngularVelocity = Vector3.new(0, 30, 0)
				root.AssemblyLinearVelocity = Vector3.new(math.sin(i) * 12, 38, math.cos(i) * 12)
				task.wait(0.1)
			end
			hum.PlatformStand = false
		end)
	end)
end)

define("abduct", 2, function(admin, query)
	return applyTo(admin, query, true, "Abducted", function(t)
		local root = assert(getRoot(t))
		assert(not root:GetAttribute("AdminAbducting"), "busy")
		root:SetAttribute("AdminAbducting", true)
		task.spawn(function()
			local beam = Instance.new("Part")
			beam.Name = "AdminBeam"
			beam.Anchored = true
			beam.CanCollide = false
			beam.CanQuery = false
			beam.CanTouch = false
			beam.Material = Enum.Material.Neon
			beam.Color = Color3.fromRGB(120, 255, 160)
			beam.Transparency = 0.6
			beam.Size = Vector3.new(9, 90, 9)
			beam.CFrame = CFrame.new(root.Position + Vector3.new(0, 38, 0))
			beam.Parent = Workspace
			Debris:AddItem(beam, 6)

			local wasAnchored = root.Anchored
			root.Anchored = true
			local start = root.CFrame
			for i = 1, 40 do
				if not root.Parent then
					break
				end
				root.CFrame = start * CFrame.new(0, i * 1.6, 0) * CFrame.Angles(0, i * 0.35, 0)
				task.wait(0.05)
			end
			task.wait(0.4)
			if root.Parent then
				root.Anchored = wasAnchored
				root.AssemblyLinearVelocity = Vector3.zero
				root:SetAttribute("AdminAbducting", nil)
			end
			beam:Destroy()
		end)
	end)
end)

define("smite", 2, function(admin, query)
	return applyTo(admin, query, true, "Smote", function(t)
		local root = assert(getRoot(t))
		local pos = root.Position
		local bolt = Instance.new("Part")
		bolt.Anchored = true
		bolt.CanCollide = false
		bolt.CanQuery = false
		bolt.CanTouch = false
		bolt.Material = Enum.Material.Neon
		bolt.Color = Color3.fromRGB(190, 220, 255)
		bolt.Size = Vector3.new(1.5, 160, 1.5)
		bolt.CFrame = CFrame.new(pos + Vector3.new(0, 80, 0))
		bolt.Parent = Workspace
		Debris:AddItem(bolt, 0.35)

		local e = Instance.new("Explosion") -- harmless: no pressure, no joint breaking
		e.Position = pos
		e.BlastPressure = 0
		e.BlastRadius = 12
		e.DestroyJointRadiusPercent = 0
		e.ExplosionType = Enum.ExplosionType.NoCraters
		e.Parent = Workspace

		root.AssemblyLinearVelocity = Vector3.new(0, 55, 0)
		local scorch = Instance.new("Fire")
		scorch.Name = "AdminFire"
		scorch.Parent = root
		Debris:AddItem(scorch, 3)
	end)
end)

-- Finds solid ground below a position (used by Random TP when you have no teleport locations)
local function groundNear(pos)
	local ignore = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(pos + Vector3.new(0, 200, 0), Vector3.new(0, -500, 0), params)
	return hit and (hit.Position + Vector3.new(0, 4, 0)) or nil
end

define("randomtp", 2, function(admin, query)
	local spots = {}
	for _, l in collectLocations() do
		table.insert(spots, l.inst:IsA("Model") and l.inst:GetPivot() or l.inst.CFrame)
	end
	return applyTo(admin, query, true, "Randomly teleported", function(t)
		local char = assert(t.Character)
		local root = assert(getRoot(t))
		if #spots > 0 then
			char:PivotTo(spots[math.random(1, #spots)] * CFrame.new(0, 4, 0))
			return
		end
		local bases = {}
		for _, p in Players:GetPlayers() do
			local r = getRoot(p)
			if p ~= t and r then
				table.insert(bases, r.Position)
			end
		end
		local base = #bases > 0 and bases[math.random(1, #bases)] or root.Position
		for _ = 1, 10 do
			local ground = groundNear(base + Vector3.new(math.random(-70, 70), 0, math.random(-70, 70)))
			if ground then
				char:PivotTo(CFrame.new(ground))
				return
			end
		end
		error("no safe spot")
	end)
end)

define("swap", 2, function(admin, query)
	local targets = findPlayers(admin, str(query, 50))
	if #targets ~= 1 or targets[1] == admin then
		return false, "Pick one other player."
	end
	local t = targets[1]
	if not canTarget(admin, t) then
		return false, "You can't do that to that player."
	end
	local a, b = getRoot(admin), getRoot(t)
	if not a or not b then
		return false, "Character not available."
	end
	local cfA, cfB = a.CFrame, b.CFrame
	admin.Character:PivotTo(cfB)
	t.Character:PivotTo(cfA)
	log(admin, "Swapped places with " .. t.Name)
	return true, "Swapped places with " .. t.Name .. "."
end)

-- Roblox's own emote animations, one set per rig type
local DANCES = {
	R15 = { dance = "rbxassetid://507771019", dance2 = "rbxassetid://507776043", dance3 = "rbxassetid://507777268" },
	R6 = { dance = "rbxassetid://182435998", dance2 = "rbxassetid://182491037", dance3 = "rbxassetid://182491065" },
}
define("dance", 2, function(admin, query, kind)
	kind = str(kind, 10)
	return applyTo(admin, query, true, "Made dance:", function(t)
		local hum = assert(getHum(t))
		local set = hum.RigType == Enum.HumanoidRigType.R6 and DANCES.R6 or DANCES.R15
		local animId = set[kind] or set.dance
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
		local anim = Instance.new("Animation")
		anim.AnimationId = animId
		local track = animator:LoadAnimation(anim)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = true
		track:Play()
		task.delay(10, function()
			track:Stop()
			anim:Destroy()
		end)
	end)
end)

define("raincloud", 2, function(admin, query)
	return applyTo(admin, query, true, "Put a rain cloud over", function(t)
		local char = assert(t.Character)
		local root = assert(getRoot(t))
		local old = char:FindFirstChild("AdminRainCloud")
		if old then
			old:Destroy()
		end
		local cloud = Instance.new("Part")
		cloud.Name = "AdminRainCloud"
		cloud.Shape = Enum.PartType.Ball
		cloud.Size = Vector3.new(5, 5, 5)
		cloud.Color = Color3.fromRGB(105, 110, 128)
		cloud.Material = Enum.Material.SmoothPlastic
		cloud.CanCollide = false
		cloud.CanQuery = false
		cloud.CanTouch = false
		cloud.Massless = true
		cloud.CFrame = root.CFrame * CFrame.new(0, 7, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = cloud
		weld.Part1 = root
		weld.Parent = cloud

		local rain = Instance.new("ParticleEmitter")
		rain.Rate = 70
		rain.Lifetime = NumberRange.new(0.7, 0.9)
		rain.Speed = NumberRange.new(26, 32)
		rain.EmissionDirection = Enum.NormalId.Bottom
		rain.SpreadAngle = Vector2.new(10, 10)
		rain.Size = NumberSequence.new(0.2)
		rain.Color = ColorSequence.new(Color3.fromRGB(120, 170, 255))
		rain.Transparency = NumberSequence.new(0.2)
		rain.LightEmission = 0.3
		rain.Acceleration = Vector3.new(0, -20, 0)
		rain.Parent = cloud

		cloud.Parent = char
		Debris:AddItem(cloud, 20)
	end)
end)

local SHAPES = { -- height, width, depth
	noodle = { 1.7, 0.35, 0.35 },
	chonk = { 0.9, 2.2, 2.2 },
	flat = { 0.4, 2.2, 1.4 },
}
define("shape", 2, function(admin, query, kind)
	local s = SHAPES[str(kind, 12)]
	if not s then
		return false, "Unknown shape."
	end
	return applyTo(admin, query, true, "Reshaped", function(t)
		setShape(assert(getHum(t)), s[1], s[2], s[3], 1)
	end)
end)

define("discoskin", 2, function(admin, query)
	return applyTo(admin, query, true, "Made disco:", function(t)
		local char = assert(t.Character)
		assert(not char:GetAttribute("AdminDisco"), "busy")
		local saved, count = {}, 0
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				saved[d] = d.Color
				count += 1
			end
		end
		assert(count > 0)
		char:SetAttribute("AdminDisco", true)
		task.spawn(function()
			local started = os.clock()
			while os.clock() - started < 10 and char.Parent do
				local hue = (os.clock() * 1.5) % 1
				local i = 0
				for part in saved do
					if part.Parent then
						i += 1
						part.Color = Color3.fromHSV((hue + i * 0.07) % 1, 0.9, 1)
					end
				end
				task.wait(0.1)
			end
			for part, color in saved do
				if part.Parent then
					part.Color = color
				end
			end
			char:SetAttribute("AdminDisco", nil)
		end)
	end)
end)

---------------------------------------------------------------------
-- NEW: Morph (copy any player's / any user's avatar onto someone)
---------------------------------------------------------------------
local morphs = {} -- [player] = HumanoidDescription (re-applied after respawn until "Unmorph")

local function morphPresets()
	local list = {}
	for _, p in Config.MorphPresets or {} do
		if type(p) == "table" and tonumber(p.userId) then
			table.insert(list, {
				name = tostring(p.name or p.userId),
				icon = tostring(p.icon or "🧍"),
				userId = tonumber(p.userId),
			})
		end
	end
	return list
end

-- Returns userId, name, errorMessage
local function resolveMorphSource(admin, query)
	local q = string.lower(query)
	if q == "me" or q == "myself" then
		return admin.UserId, admin.Name
	end
	for _, p in morphPresets() do
		if string.lower(p.name) == q then
			return p.userId, p.name
		end
	end
	local userId, name, _, err = resolveUser(admin, query)
	return userId, name, err
end

local function applyMorph(player, desc)
	local hum = getHum(player)
	if not hum then
		return
	end
	local ok, err = pcall(function()
		hum:ApplyDescription(desc:Clone())
	end)
	if not ok then
		warn("[AdminPanel] Morph failed for " .. player.Name .. ": " .. tostring(err))
	end
end

define("morphpresets", 2, function()
	return true, morphPresets()
end)

define("morph", 2, function(admin, query, source)
	source = str(source, 50)
	if source == "" then
		return false, "Type whose character to copy, or pick a preset."
	end
	local userId, name, err = resolveMorphSource(admin, source)
	if not userId then
		return false, err or "Player not found."
	end
	local ok, desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(userId)
	end)
	if not ok or not desc then
		return false, "Couldn't load that player's avatar."
	end
	return applyTo(admin, query, true, "Morphed into " .. name .. ":", function(t)
		assert(getHum(t))
		morphs[t] = desc
		task.spawn(applyMorph, t, desc)
	end)
end)

define("unmorph", 2, function(admin, query)
	return applyTo(admin, query, false, "Restored the avatar of", function(t)
		assert(getHum(t))
		morphs[t] = nil
		task.spawn(function()
			local ok, desc = pcall(function()
				return Players:GetHumanoidDescriptionFromUserId(t.UserId)
			end)
			if ok and desc then
				applyMorph(t, desc)
			elseif t.Parent then
				pcall(function()
					t:LoadCharacter()
				end)
			end
		end)
	end)
end)

---------------------------------------------------------------------
-- NEW: Sounds
---------------------------------------------------------------------
local SOUND_IDS = {}
for _, s in Config.Sounds or {} do
	if type(s) == "table" and type(s.id) == "string" then
		SOUND_IDS[s.id] = true
	end
end

local function cleanSoundId(raw)
	raw = str(raw, 80)
	if string.match(raw, "^%d+$") then
		return "rbxassetid://" .. raw
	end
	if string.match(raw, "^rbxassetid://%d+$") or SOUND_IDS[raw] then
		return raw
	end
	return nil
end

-- "" or "all" = everyone, otherwise the players matching the name
local function soundTargets(admin, query)
	query = str(query, 50)
	if query == "" or string.lower(query) == "all" then
		return Players:GetPlayers(), true
	end
	return findPlayers(admin, query), false
end

define("soundlist", 2, function()
	local out = {}
	for _, s in Config.Sounds or {} do
		if type(s) == "table" and type(s.id) == "string" then
			table.insert(out, { name = tostring(s.name or "Sound"), icon = tostring(s.icon or "🔊"), id = s.id })
		end
	end
	return true, out
end)

define("playsound", 2, function(admin, query, id, volume, loop)
	local sid = cleanSoundId(id)
	if not sid then
		return false, "Type a numeric sound ID or pick a preset."
	end
	local vol = num(volume, 0, 10) or 1
	local targets, everyone = soundTargets(admin, query)
	if #targets == 0 then
		return false, "No player found."
	end
	for _, p in targets do
		fxEvent:FireClient(p, "sound", sid, { volume = vol, loop = loop == true })
	end
	local who = everyone and "everyone" or (#targets == 1 and targets[1].Name or (#targets .. " players"))
	log(admin, "Played sound " .. sid .. " for " .. who)
	return true, "Playing sound for " .. who .. "."
end)

define("stopsounds", 2, function(admin, query)
	local targets = soundTargets(admin, query)
	if #targets == 0 then
		return false, "No player found."
	end
	for _, p in targets do
		fxEvent:FireClient(p, "stopsound", "all", 0)
	end
	log(admin, "Stopped sounds")
	return true, "Stopped sounds."
end)

---------------------------------------------------------------------
-- NEW: Countdown
---------------------------------------------------------------------
local countdown = nil -- { token, endsAt, payload }

define("countdown", 2, function(admin, seconds, title, finalText)
	local secs = math.floor(num(seconds, 1, 600) or 10)
	title = str(title, 60)
	if title == "" then
		title = "Starting in"
	end
	finalText = str(finalText, 30)
	if finalText == "" then
		finalText = "GO!"
	end
	local endsAt = Workspace:GetServerTimeNow() + secs
	local token = {}
	local payload = {
		endsAt = endsAt,
		title = title,
		final = finalText,
		tick = Config.CountdownTickSound or "",
		go = Config.CountdownGoSound or "",
	}
	countdown = { token = token, endsAt = endsAt, payload = payload }
	Workspace:SetAttribute("AdminCountdownEndsAt", endsAt) -- your own scripts can read this
	fxEvent:FireAllClients("countdown", "start", payload)
	task.delay(secs + 3, function()
		if countdown and countdown.token == token then
			countdown = nil
			Workspace:SetAttribute("AdminCountdownEndsAt", nil)
		end
	end)
	log(admin, "Started a " .. secs .. "s countdown (" .. title .. ")")
	return true, "Countdown started (" .. secs .. "s)."
end)

define("cancelcountdown", 2, function(admin)
	if not countdown then
		return false, "No countdown is running."
	end
	countdown = nil
	Workspace:SetAttribute("AdminCountdownEndsAt", nil)
	fxEvent:FireAllClients("countdown", "cancel", 0)
	log(admin, "Cancelled the countdown")
	return true, "Countdown cancelled."
end)

---------------------------------------------------------------------
-- NEW: Polls
---------------------------------------------------------------------
local poll = nil -- active poll
local lastPoll = nil -- result of the last finished poll
local pollCounter = 0
local pollDirty = false
local lastVote = {}

local function pollCounts(p)
	local counts = table.create(#p.options, 0)
	for _, idx in p.votes do
		if counts[idx] then
			counts[idx] += 1
		end
	end
	return counts
end

local function pollPayload(p)
	return { id = p.id, question = p.question, options = p.options, endsAt = p.endsAt, counts = pollCounts(p) }
end

local function finishPoll(p)
	if poll ~= p then
		return
	end
	poll = nil
	local counts = pollCounts(p)
	local total, best, bestIdx, tie = 0, -1, 0, false
	for i, c in counts do
		total += c
		if c > best then
			best, bestIdx, tie = c, i, false
		elseif c == best then
			tie = true
		end
	end
	local result = {
		id = p.id,
		question = p.question,
		options = p.options,
		counts = counts,
		total = total,
		winner = (total > 0 and not tie) and bestIdx or nil,
		tie = total > 0 and tie or false,
	}
	lastPoll = result
	fxEvent:FireAllClients("poll", "end", result)
	local msg
	if total == 0 then
		msg = "📊 Poll ended - nobody voted."
	elseif tie then
		msg = "📊 Poll ended - it's a tie!"
	else
		msg = '📊 Poll ended - "' .. p.options[bestIdx] .. '" won with ' .. best .. " of " .. total .. " vote(s)."
	end
	announceEvent:FireAllClients(msg, "Poll", 7)
end

define("startpoll", 2, function(admin, question, options, seconds)
	question = str(question, 120)
	if question == "" then
		return false, "Type a question first."
	end
	if type(options) ~= "table" then
		return false, "Add at least two options."
	end
	local opts = {}
	for i = 1, 6 do
		local o = options[i]
		if type(o) == "string" then
			o = limitChars(str(o, 80), 40)
			if o ~= "" then
				table.insert(opts, o)
			end
		end
	end
	if #opts < 2 then
		return false, "Add at least two options."
	end
	if poll then
		return false, "A poll is already running. End it first."
	end
	local secs = math.floor(num(seconds, 5, 600) or 30)
	pollCounter += 1
	local p = {
		id = pollCounter,
		question = question,
		options = opts,
		votes = {}, -- [userId] = option index
		endsAt = Workspace:GetServerTimeNow() + secs,
	}
	poll = p
	lastPoll = nil
	fxEvent:FireAllClients("poll", "start", pollPayload(p))
	task.delay(secs, function()
		finishPoll(p)
	end)
	log(admin, "Started poll: " .. question)
	return true, "Poll started."
end)

define("endpoll", 2, function(admin)
	if not poll then
		return false, "No poll is running."
	end
	finishPoll(poll)
	log(admin, "Ended the poll early")
	return true, "Poll ended."
end)

define("pollstatus", 2, function()
	if poll then
		return true, {
			active = true,
			question = poll.question,
			options = poll.options,
			counts = pollCounts(poll),
			remaining = math.max(0, math.ceil(poll.endsAt - Workspace:GetServerTimeNow())),
		}
	end
	if lastPoll then
		return true, {
			active = false,
			question = lastPoll.question,
			options = lastPoll.options,
			counts = lastPoll.counts,
			winner = lastPoll.winner,
			tie = lastPoll.tie,
			total = lastPoll.total,
		}
	end
	return true, { active = false }
end)

-- Everyone (not just admins) can vote; the server counts one vote per player.
pollVoteEvent.OnServerEvent:Connect(function(player, pollId, idx)
	local p = poll
	if not p or pollId ~= p.id then
		return
	end
	if type(idx) ~= "number" or idx ~= idx then
		return
	end
	idx = math.floor(idx)
	if idx < 1 or idx > #p.options then
		return
	end
	local now = os.clock()
	if lastVote[player] and now - lastVote[player] < 0.25 then
		return
	end
	lastVote[player] = now
	p.votes[player.UserId] = idx
	if not pollDirty then
		pollDirty = true
		task.delay(0.8, function()
			pollDirty = false
			if poll == p then
				fxEvent:FireAllClients("poll", "update", { id = p.id, counts = pollCounts(p) })
			end
		end)
	end
end)

---------------------------------------------------------------------
-- Remote handler
---------------------------------------------------------------------
local lastCall = {}

remote.OnServerInvoke = function(player, action, ...)
	if type(action) ~= "string" then
		return false, "Bad request."
	end

	local level = getLevel(player)

	if action == "init" then
		local pr = loadPrefs(player)
		return true, {
			level = level,
			toggleKey = Config.ToggleKey,
			eventDuration = Config.EventDefaultDuration,
			topbarAlign = Config.TopbarAlign or "Left",
			items = giveList, -- for the Give tab (sent to everyone: someone can become an admin later)
			prefs = { theme = pr.theme, scale = pr.scale },
		}
	end

	local def = actions[action]
	if not def or level < def.level then
		return false, "You don't have permission to do that."
	end

	local now = os.clock()
	if lastCall[player] and now - lastCall[player] < 0.05 then
		return false, "Slow down."
	end
	lastCall[player] = now

	local ok, a, b = pcall(def.fn, player, ...)
	if not ok then
		warn("[AdminPanel] Error in '" .. action .. "': " .. tostring(a))
		return false, "Something went wrong."
	end
	return a, b
end

---------------------------------------------------------------------
-- Player setup
---------------------------------------------------------------------
local function setup(player)
	player.CharacterAdded:Connect(function(char)
		task.spawn(applyTag, player)
		local desc = morphs[player]
		if desc then
			task.spawn(function()
				if not char:WaitForChild("Humanoid", 10) then
					return
				end
				local t0 = os.clock()
				while char.Parent and not player:HasAppearanceLoaded() and os.clock() - t0 < 10 do
					task.wait(0.2)
				end
				if char.Parent and morphs[player] == desc then
					applyMorph(player, desc)
				end
			end)
		end
	end)

	task.spawn(function()
		if shuttingDown then
			player:Kick("This server is shutting down.")
			return
		end
		if checkBan(player) then
			return
		end
		local before = levels[player]
		refreshRoles(false)
		applyRoleAttributes(player)
		levels[player] = nil
		local after = getLevel(player)
		if before ~= nil and before ~= after then
			levelEvent:FireClient(player, after)
		end
		task.spawn(applyTag, player)
		task.delay(5, function()
			if player.Parent then
				for name in activeWeather do
					fxEvent:FireClient(player, "weather", name, true)
				end
				if countdown and Workspace:GetServerTimeNow() < countdown.endsAt + 3 then
					fxEvent:FireClient(player, "countdown", "start", countdown.payload)
				end
				if poll then
					fxEvent:FireClient(player, "poll", "start", pollPayload(poll))
				end
			end
		end)
	end)
end

Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do
	setup(p)
end

Players.PlayerRemoving:Connect(function(p)
	levels[p] = nil
	lastCall[p] = nil
	lastVote[p] = nil
	morphs[p] = nil
	prefs[p] = nil
	if jails[p] then
		jails[p]:Destroy()
		jails[p] = nil
	end
end)

-- Publishes each player's ping so the panel can show it (GetNetworkPing is server-only)
task.spawn(function()
	while true do
		for _, p in Players:GetPlayers() do
			local ok, ping = pcall(function()
				return p:GetNetworkPing()
			end)
			if ok and type(ping) == "number" then
				p:SetAttribute("AdminPing", math.floor(ping * 2000))
			end
		end
		task.wait(3)
	end
end)

print("[AdminPanel] Ready.")
