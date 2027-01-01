--[[
	ADMIN PANEL - SERVER
	Permissions, bans, admin roles and everything the window (AdminPanelClient) can ask for.
	The old actions (kick, events, weather, pranks, polls...) are in the repo, commit 4f533c1.
	Every action is re-checked here, so the client can never give itself extra powers.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local StarterPlayer = game:GetService("StarterPlayer")
local TextService = game:GetService("TextService")
local MessagingService = game:GetService("MessagingService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent:WaitForChild("Config"))
local IN_LOBBY = game.PlaceId == Config.LobbyPlaceId -- no levels, tools or potions there
local PanelTemplate = script.Parent:WaitForChild("AdminPanelClient")
local AnnounceTemplate = script.Parent:WaitForChild("AnnouncementClient")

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

local function getRoot(p)
	return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
end

local function getHum(p)
	return p.Character and p.Character:FindFirstChildOfClass("Humanoid")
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
-- Roles (DataStore)
---------------------------------------------------------------------
local roleStore = DataStoreService:GetDataStore(Config.RolesDataStoreName)
-- roles[id] = {name, icon, color, level, tabs}; assign["userId"] = id
-- A role typed in the "Admin" tab belongs to one person (id "person:<userId>") and has tabs = list of the panel tabs they can use.
local roleData = { roles = {}, assign = {} }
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
refreshRoles(true)

---------------------------------------------------------------------
-- Remotes
---------------------------------------------------------------------
local remote = Instance.new("RemoteFunction")
remote.Name = "AdminPanelRemote"
remote.Parent = ReplicatedStorage

local levelEvent = Instance.new("RemoteEvent")
levelEvent.Name = "AdminLevelChanged"
levelEvent.Parent = ReplicatedStorage

-- Server -> players: a message from an admin (Messages tab). AnnouncementClient shows it.
local messageEvent = Instance.new("RemoteEvent")
messageEvent.Name = "AdminMessage"
messageEvent.Parent = ReplicatedStorage

-- Server -> players: an event started or ended in this game (Events tab). AnnouncementClient shows its name.
local eventBanner = Instance.new("RemoteEvent")
eventBanner.Name = "AdminEvent"
eventBanner.Parent = ReplicatedStorage

-- Saved look of the window (theme, UI size). Read once, when the client of an admin starts.
local prefStore = DataStoreService:GetDataStore(Config.PrefsDataStoreName or "AdminPanelPrefs_v1")

local function loadPrefs(player)
	local ok, data = pcall(function()
		return prefStore:GetAsync(tostring(player.UserId))
	end)
	return (ok and type(data) == "table") and data or {}
end

---------------------------------------------------------------------
-- Permission levels
---------------------------------------------------------------------
local levels = {} -- [player] = 0 to 3
local tabsOf = {} -- [player] = { [tab] = true }, what they can use in the panel
local accessKeys = {} -- [player] = level and tabs as a text, to notice a change

local TABS = { "Main", "Skip", "Bans", "Give", "Messages", "Voting", "Players", "Games", "Create Game", "Teleport", "Events" } -- same in AdminPanelClient
local LEVEL_1_TABS = { "Main", "Players", "Games", "Teleport" }
local BODY_TABS = { Skip = true, Teleport = true } -- nothing for them in the lobby

local function computeTabs(player, level)
	local role = roleOf(player.UserId)
	local list = {}
	if level >= 2 then
		list = TABS
	elseif role and role.tabs then
		list = role.tabs
	elseif level == 1 then
		list = LEVEL_1_TABS
	end
	local set = {}
	for _, tab in list do
		if not (BODY_TABS[tab] and game.PlaceId == Config.LobbyPlaceId) then
			set[tab] = true
		end
	end
	return set
end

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
		local tabs = computeTabs(player, level)
		if not next(tabs) then
			level = 0 -- nothing to show, so no panel
		end
		levels[player] = level
		tabsOf[player] = tabs
		local key = tostring(level)
		for _, tab in TABS do
			key ..= tabs[tab] and " " .. tab or ""
		end
		accessKeys[player] = key
		-- shown in the Players tab
		local role = roleOf(player.UserId)
		player:SetAttribute("AdminLevel", level > 0 and level or nil)
		player:SetAttribute("AdminRole", role and role.tabs and role.name or nil)
	end
	return level
end

-- After a role change: counts the level again and tells the player's panel when something changed.
local function updateLevel(player)
	local before = accessKeys[player]
	levels[player] = nil
	local level = getLevel(player)
	if before ~= nil and before ~= accessKeys[player] then
		levelEvent:FireClient(player, level, tabsOf[player])
	end
	return level
end


---------------------------------------------------------------------
-- Role tags
---------------------------------------------------------------------
local function applyTag(player)
	local char = player.Character
	-- the virus has no head, so its tag is held by the root part, above the horns of the biggest look
	local virus = char and char:FindFirstChild("Cialo") ~= nil
	local head = char and char:WaitForChild(virus and "HumanoidRootPart" or "Head", 5)
	if not head then
		return
	end
	local old = head:FindFirstChild("AdminRoleTag")
	if old then
		old:Destroy()
	end
	local role = Config.ShowRoleTags and roleOf(player.UserId) or nil
	-- Roblox's own name above the head (only in the lobby, the virus has none) would be a second one
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.NameDisplayDistance = 0
	end

	local LINE = 20 -- pixels
	local height = role and LINE * 2 or LINE
	local bb = Instance.new("BillboardGui")
	bb.Name = "AdminRoleTag"
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(220, height)
	bb.SizeOffset = Vector2.new(0, (height - LINE) / 2 / height) -- grows up, so the name never covers the character
	bb.StudsOffsetWorldSpace = Vector3.new(0, virus and 3.8 or 2.7, 0)
	bb.MaxDistance = 90
	bb.ResetOnSpawn = false

	local function line(y, text, color)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, LINE)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 16
		label.Text = text
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.35
		label.Parent = bb
	end
	if role then
		local glyph = role.icon or ""
		line(0, (glyph ~= "" and glyph .. " " or "") .. (role.name or ""), parseColor(role.color))
	end
	line(height - LINE, player.DisplayName, Color3.new(1, 1, 1)) -- everyone's name, under the role

	bb.Parent = head
end

local function refreshPlayerRole(player)
	task.spawn(applyTag, player)
	updateLevel(player)
end

---------------------------------------------------------------------
-- Logs
---------------------------------------------------------------------
local function log(admin, text)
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

---------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------
local actions = {}
-- need: the tab (see TABS) someone must have, or 3 = only an Owner
local function define(name, need, fn)
	actions[name] = { need = need, fn = fn }
end

local checkText -- the Roblox text filter, set below with the messages

-- Ban / unban by exact username, online or offline. Uses Roblox's own ban system (Players:BanAsync): it removes
-- the player from all servers at once and does not let them in again, not even to the lobby. Roblox shows them BAN_TEXT.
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

local BAN_TEXT = "YOU ARE BANNED"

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

define("ban", "Bans", function(admin, query, unit, amount)
	local userId, name, err = userFromName(query)
	if not userId then
		return false, err
	end
	local seconds, lengthText, lengthErr = banLength(unit, amount)
	if not seconds then
		return false, lengthErr
	end

	-- Nobody can ban themselves or another admin (level 2 and higher), online or offline.
	if userId == admin.UserId then
		return false, "You can't ban yourself."
	end
	refreshRoles(true) -- the role could have been given on another server
	local online = Players:GetPlayerByUserId(userId)
	local listed = Config.Admins[userId]
	local theirRole = roleOf(userId)
	if
		(game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId)
		or (listed and (listed == true and 2 or listed) >= 2)
		or (theirRole and ((tonumber(theirRole.level) or 0) >= 2 or (theirRole.tabs and #theirRole.tabs > 0)))
		or (online and getLevel(online) >= 2)
	then
		return false, "You can't ban an admin."
	end

	local ok, problem = pcall(Players.BanAsync, Players, {
		UserIds = { userId },
		ApplyToUniverse = true,
		Duration = seconds,
		DisplayReason = BAN_TEXT,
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

define("unban", "Bans", function(admin, query)
	local userId, name, err = userFromName(query)
	if not userId then
		return false, err
	end
	local ok, problem = pcall(Players.UnbanAsync, Players, { UserIds = { userId }, ApplyToUniverse = true })
	if not ok then
		warn("[AdminPanel] Unban failed: " .. tostring(problem))
		return false, "Roblox did not accept the unban. Try again."
	end
	log(admin, "Unbanned " .. name)
	return true, "Unbanned " .. name .. "." .. STUDIO_NOTE
end)

-- Invisibility switch in the panel: only for the admin who clicked it, ends on death.
-- Also covers things added later (new virus look, tools, role tag) and gives back their look when they leave.
local hideCharacter, showCharacter -- also used after a teleport from the Games tab (setup)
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
		if d:IsA("BasePart") or d:IsA("Light") or d.Name == "AdminRoleTag" then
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

	hideCharacter, showCharacter = hide, show

	define("selfinvisible", "Main", function(admin, on)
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
local function setGod(admin, on)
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
end
define("selfgod", "Main", setGod)

-- No Death Screen switch in the panel: this admin respawns after death, the others get YOU DIED. SmiercSerwer reads the attribute.
define("selfnodeath", "Main", function(admin, on)
	admin:SetAttribute("AdminNoDeathScreen", on == true or nil)
	return true
end)

-- "Players" tab: takes the admin to a player on this server. Like joining a game from the "Games" tab:
-- Invisibility and God Mode turn on first, so nobody sees the admin arrive (only for those who have the Main tab).
do
	local SPOTS = { -- where to stand, seen from the player. Not in the same place: players push each other.
		Vector3.new(0, 0, 6),
		Vector3.new(6, 0, 0),
		Vector3.new(-6, 0, 0),
		Vector3.new(0, 0, -6),
	}
	-- The first spot without a wall on the way and with a floor under it. None: above the player's head.
	local function spotNear(root)
		local skip = {}
		for _, p in Players:GetPlayers() do
			table.insert(skip, p.Character)
		end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = skip
		params.RespectCanCollide = true
		local _, turn = root.CFrame:ToOrientation()
		local flat = CFrame.new(root.Position) * CFrame.Angles(0, turn, 0) -- the virus rolls, so only its direction counts
		for _, spot in SPOTS do
			local way = flat:VectorToWorldSpace(spot)
			local place = root.Position + way
			if
				not Workspace:Spherecast(root.Position, 1.5, way * 1.2, params)
				and Workspace:Raycast(place, Vector3.new(0, -12, 0), params)
			then
				return CFrame.lookAt(place, root.Position)
			end
		end
		return flat + Vector3.new(0, 5, 0)
	end

	local moving = {} -- [admin] = true
	define("tpplayer", "Players", function(admin, userId)
		local target = type(userId) == "number" and Players:GetPlayerByUserId(userId)
		if not target then
			return false, "This player has just left."
		elseif target == admin then
			return false, "That's you."
		elseif moving[admin] then
			return false, "Please wait..."
		end
		local function ready()
			local hum, targetHum = getHum(admin), getHum(target)
			if not (hum and getRoot(admin)) or hum.Health <= 0 then
				return false, "Your character isn't loaded."
			elseif not (targetHum and getRoot(target)) or targetHum.Health <= 0 then
				return false, target.Name .. " is dead right now. Try again in a moment."
			end
			return true
		end
		local ok, problem = ready()
		if not ok then
			return false, problem
		end
		moving[admin] = true
		-- First the admin's game loads the place, otherwise they could fall through the floor.
		pcall(admin.RequestStreamAroundAsync, admin, getRoot(target).Position, 5)
		local getOff = admin:GetAttribute("NaKupie") and game:GetService("ServerStorage"):FindFirstChild("ZejdzZKupy")
		if getOff then -- riding in the intestines, the same as in TeleportSerwer
			pcall(getOff.Invoke, getOff, admin)
			task.wait(0.25)
		end
		moving[admin] = nil
		ok, problem = ready() -- a lot can happen in that time
		if not ok then
			return false, problem
		end
		local char, root = admin.Character, getRoot(admin)
		if tabsOf[admin].Main then
			hideCharacter(char)
			setGod(admin, true)
		end
		-- Moves the whole character so that its root part lands there. Works without a PrimaryPart too.
		char:PivotTo(spotNear(getRoot(target)) * root.CFrame:ToObjectSpace(char:GetPivot()))
		root.AssemblyLinearVelocity = Vector3.zero
		log(admin, "Teleported to " .. target.Name)
		return true
	end)
end

-- Heal button under God Mode: full health right away, only for the admin who clicked it.
define("selfheal", "Main", function(admin)
	local hum = getHum(admin)
	if not hum or hum.Health <= 0 then
		return false, "Your character isn't loaded."
	end
	hum.Health = hum.MaxHealth
	return true
end)

-- Fly in the panel uses Shift for "down", so Shift Lock is off for that time.
define("flyshift", "Main", function(admin, flying)
	local ok = pcall(function()
		admin.DevEnableMouseLock = flying ~= true
	end)
	return ok
end)

-- Game items --------------------------------------------------------
local ITEM_ICONS = {
	["Dental Scraper"] = "🦷",
	Sword = "⚔️",
	Toothpick = "🥢",
	Bandage = "🩹",
}

-- "Give" tab: the tools and potions of this game. The client gets the list with "init".
-- This script is sandboxed, and so is everything it clones: a tool made here could not fire the game's remotes.
-- So the game's own scripts make the items, with the same code as when a player picks one up. They answer these
-- functions: KamienSerwer (Dental Scraper), WykalaczkaSerwer (Toothpick), SwordService (Sword), BandazSerwer (Bandage), PotkiSerwer (Potka).
local giveItems, giveList = {}, {} -- [id] = { id, name, label, level, maker }; rows for the client, in order
do
	local folder = Instance.new("Folder")
	folder.Name = "PanelDaj"
	local makers = {}
	for _, name in { "Sword", "Toothpick", "Dental Scraper", "Bandage", "Potka" } do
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
				id = item.id, -- PotkiSerwer needs it to know which potion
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
	-- Teeth have no levels: the client shows a box for the number and calls "giveteeth".
	table.insert(giveList, { text = "🦷 Teeth", teeth = true, levels = {} })
	-- Tools and how many levels each one has.
	for _, t in { { "Sword", 1 }, { "Toothpick", 1 }, { "Dental Scraper", 3 }, { "Bandage", 1 } } do
		local name, items = t[1], {}
		for level = 1, t[2] do
			items[level] = { id = name .. " " .. level, name = name, level = level }
		end
		if ReplicatedStorage:FindFirstChild(name) then
			add(name, ITEM_ICONS[name], name, items)
		end
	end
	-- Potions: every level that stands on the map. The same places as in PotkiSerwer.
	local potions = {} -- [name] = model
	for _, place in { "Boksy z potkami", "Potki" } do
		local folder = Workspace:FindFirstChild(place)
		for _, d in folder and folder:GetDescendants() or {} do
			-- the longer ones ("PotkaSpeed1_20s") are not in the panel
			if d:IsA("Model") and d:GetAttribute("Moc") and not string.find(d.Name, "_%d+s$") then
				potions[d.Name] = d
			end
		end
	end
	for _, power in { { "Speed", "⚡" }, { "Jump", "⬆️" }, { "Health", "❤️" } } do
		local items = {}
		for _, potion in potions do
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
local function giveItemTo(target, item)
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
	return true
end

-- Teeth, as many as the admin types. The same as collecting them: TeethData saves the new number.
local MAX_TEETH = 999999999999 -- 12 digits, same in AdminPanelClient
local function giveTeethTo(target, amount)
	local stats = target:FindFirstChild("leaderstats")
	local teeth = stats and stats:FindFirstChild("Teeth")
	if not teeth then
		return false, target.Name .. " is still loading. Try again in a moment."
	end
	teeth.Value += amount
	return true, string.format(" Now: %.0f.", teeth.Value)
end

-- Gives one thing to players on this server. what = { item = id } or { teeth = number }, ids = list of UserIds, or nil for everyone.
-- Returns the names of those who got it, why the others did not, and a note about the last one.
local function giveHere(what, ids)
	local given, problems, note = {}, {}, nil
	local item = giveItems[str(what.item, 60)]
	local teeth = type(what.teeth) == "number" and math.clamp(what.teeth, 1, MAX_TEETH)
	if not item and not teeth then
		return given, problems -- another place of the game, that does not have this item
	end
	for _, p in Players:GetPlayers() do
		if not ids or table.find(ids, p.UserId) then
			local ran, ok, text
			if item then
				ran, ok, text = pcall(giveItemTo, p, item)
			else
				ran, ok, text = pcall(giveTeethTo, p, teeth)
			end
			if ran and ok then
				table.insert(given, p.Name)
				note = text
			else
				table.insert(problems, ran and text or "Could not give it to " .. p.Name .. ".")
				if not ran then
					warn("[AdminPanel] Give failed: " .. tostring(ok))
				end
			end
		end
	end
	return given, problems, note
end

-- "Teleport" tab: takes the admin to the start of a level. TeleportSerwer knows the places and does the move.
-- Not in the lobby: nothing would answer there.
if not IN_LOBBY then
	local teleportToLevel = Instance.new("BindableFunction")
	teleportToLevel.Name = "PanelTeleport"
	teleportToLevel.Parent = game:GetService("ServerStorage")

	define("tplevel", "Teleport", function(admin, level)
		if not teleportToLevel:Invoke(admin, str(level, 20)) then
			return false, "Could not teleport. Try again in a moment."
		end
		return true, "Teleported."
	end)
end

-- SKIP PHASE and SKIP ORGAN in the "Main" tab. TeleportSerwer knows where the admin is and what comes next.
-- A phase ends for everyone on the server. An organ is skipped only by the admin who clicked.
if not IN_LOBBY then
	local skip = Instance.new("BindableFunction")
	skip.Name = "PanelSkip"
	skip.Parent = game:GetService("ServerStorage")

	define("skipphase", "Skip", function(admin)
		return skip:Invoke(admin, "phase")
	end)
	define("skiporgan", "Skip", function(admin)
		return skip:Invoke(admin, "organ")
	end)
end

-- An event for everyone stays on for the games that start later, until it is stopped for everyone. Saved for the whole game: { [event id] = true, or the time (os.time) when it ends by itself }.
-- Studio has its own key, so a test there does not change the real game.
local eventStore = DataStoreService:GetDataStore("AdminPanelEvents_v1")
local EVENTS_KEY = RunService:IsStudio() and "studio" or "everyone"
-- Tooth Rain is saved with its numbers: { teeth = in one pile, every = seconds between piles, started, ends }.
local function isOn(saved) -- saved = true, the time when it ends, the numbers of Tooth Rain, or nil
	if type(saved) == "table" then
		saved = saved.ends
	end
	return saved == true or type(saved) == "number" and saved > os.time()
end
-- What is saved for this event, or nil when it is off
local function savedEvent(id)
	for try = 1, 3 do
		local ok, saved = pcall(eventStore.GetAsync, eventStore, EVENTS_KEY)
		if ok then
			local on = type(saved) == "table" and saved[id]
			return isOn(on) and on or nil
		end
		warn("[AdminPanel] Could not read the events: " .. tostring(saved))
		task.wait(try)
	end
	return nil
end
-- on = true, the time when it ends, or false. Returns true when it is saved.
-- An event that is already on is not saved again: then the second result is true.
local function saveEvents(ids, on)
	local already = false
	local ok, problem = pcall(eventStore.UpdateAsync, eventStore, EVENTS_KEY, function(old)
		old = type(old) == "table" and old or {}
		already = false
		for _, id in ids do
			if on and isOn(old[id]) then
				already = true
				return nil -- changes nothing
			end
			old[id] = on or nil
		end
		return old
	end)
	if not ok then
		warn("[AdminPanel] Event not saved: " .. tostring(problem))
	end
	return ok, already
end

-- "Events" tab, Teeth: all teeth are rolled again, as if the game just started, with the same bigger chance everywhere (ZebySerwer).
-- on = false ends it: the teeth are rolled again with the normal chances.
-- Returns true when it started or ended, false when there was nothing to end, or nil in the lobby (no teeth there).
local EVENT_NAMES = { teeth = "Tooth Rush", rain = "Tooth Rain" } -- players see it on the screen. The same names are in AdminPanelClient.
local runningEvents = {} -- [event id] = true, or the time when it ends by itself, on this server
local eventsChanged = nil -- tells the shared list of games about it, see the "Games" tab below
local gamesWithEvent = nil -- (event id) -> { [game id] = true }, the other games where it runs, see the "Games" tab below
local setEventHere

-- The event is on or off on this server from now on: remembers it, tells the players and ends it by itself when its time is over.
-- byAdmin = true when an admin turned it off, the players see it
local function markEvent(event, on, byAdmin)
	runningEvents[event] = on or nil
	if eventsChanged then
		eventsChanged()
	end
	local ends = type(on) == "number" and on or nil
	-- For the line in the corner of the screen (PotkiKlient in the body, AnnouncementClient in the lobby), also for who joins later:
	-- name of the event with _ instead of spaces = when it ends, or 0 when it has no end time
	eventBanner:SetAttribute((string.gsub(EVENT_NAMES[event], " ", "_")), on and (ends or 0) or nil)
	eventBanner:FireAllClients(EVENT_NAMES[event], on ~= false, ends, byAdmin)
	if ends then
		task.delay(ends - workspace:GetServerTimeNow(), function()
			if runningEvents[event] == ends then -- not stopped or started again in the meantime
				setEventHere(event, false)
			end
		end)
	end
end
-- Who joins during an event sees it too
Players.PlayerAdded:Connect(function(player)
	for event, on in runningEvents do
		eventBanner:FireClient(player, EVENT_NAMES[event], true, type(on) == "number" and on or nil)
	end
end)

-- Tooth Rain: only in the lobby. DeszczZabkow drops the teeth there.
local teethEventHere, rainEventHere
if IN_LOBBY then
	teethEventHere = function()
		return nil
	end
	local rainEvent = Instance.new("BindableFunction")
	rainEvent.Name = "PanelDeszcz"
	rainEvent.Parent = game:GetService("ServerStorage")
	rainEventHere = function(on)
		if on and type(on) ~= "table" then
			return nil -- without the numbers it can't start
		end
		return rainEvent:Invoke(on or nil)
	end
	eventBanner:SetAttribute("Countdown", true) -- there is no PotkiKlient here, so AnnouncementClient shows the event in the corner
	task.defer(function()
		local on = savedEvent("rain")
		if on and not runningEvents.rain then
			setEventHere("rain", on)
		end
	end)
else
	rainEventHere = function()
		return nil
	end
	local teethEvent = Instance.new("BindableFunction")
	teethEvent.Name = "PanelZabki"
	teethEvent.Parent = game:GetService("ServerStorage")
	teethEventHere = function(on)
		return teethEvent:Invoke(on ~= false)
	end
	task.spawn(function() -- ZebySerwer waits for this before it puts the first teeth
		local on = savedEvent("teeth")
		teethEvent:SetAttribute("OnAtStart", on ~= nil)
		if on then
			markEvent("teeth", on)
		end
	end)
end

local eventsHere = { teeth = teethEventHere, rain = rainEventHere } -- [event id] = starts (on) or ends (false) it on this server. The same ids are in AdminPanelClient.
function setEventHere(event, on, byAdmin) -- on = true, the time when it ends by itself, the numbers of Tooth Rain, or false. Returns what eventsHere returns
	local done = eventsHere[event](on)
	if done then
		markEvent(event, type(on) == "table" and on.ends or on, byAdmin)
	end
	return done
end
local function stopEventsHere(ids) -- an admin ends them. Returns true when any of them was running
	local stopped = false
	for _, id in ids do
		if eventsHere[id] then
			stopped = setEventHere(id, false, true) or stopped
		end
	end
	return stopped
end

-- "Messages" tab: a text on the screen of chosen players or of everyone, on every server of the game.
-- Other servers get it through MessagingService. It reaches the body and the lobby, because both have this panel.
do
	local TOPIC = "AdminPanelMessage"
	local MAX_LENGTH = 200 -- same in AdminPanelClient
	local MAX_PLAYERS = 10
	local MAX_GAMES = 50
	local GAMES_AT_ONCE = 5 -- in one message between servers: Roblox allows only 1 kB
	local HERE = game.JobId ~= "" and game.JobId or "studio" -- this game's id in the Games tab

	-- ids = list of UserIds, or nil for everyone. by = username of the admin who wrote it
	local function showHere(text, ids, by)
		for _, p in Players:GetPlayers() do
			if not ids or table.find(ids, p.UserId) then
				messageEvent:FireClient(p, text, by)
			end
		end
	end

	local startVote -- see "Voting" below

	task.spawn(function()
		if RunService:IsStudio() then
			return -- Roblox has no messages between servers in Studio
		end
		for _ = 1, 5 do
			local ok, problem = pcall(function()
				MessagingService:SubscribeAsync(TOPIC, function(message)
					local data = message.Data
					if type(data) ~= "table" or data.from == game.JobId then
						return
					end
					local ids = type(data.ids) == "table" and data.ids or nil
					if type(data.games) == "table" then
						if not table.find(data.games, HERE) then
							return
						end
						ids = nil -- everyone in this game
					end
					if type(data.vote) == "table" then
						startVote(data.vote, ids)
					elseif type(data.give) == "table" then
						giveHere(data.give, ids)
					elseif eventsHere[data.event] then
						if not runningEvents[data.event] then -- the same event is never started twice
							setEventHere(data.event, (type(data.ends) == "number" or type(data.ends) == "table") and data.ends or true)
						end
					elseif type(data.stopEvents) == "table" then
						stopEventsHere(data.stopEvents)
					elseif type(data.text) == "string" then
						showHere(data.text, ids, data.by)
					end
				end)
			end)
			if ok then
				return
			end
			warn("[AdminPanel] Messages from other servers are off, trying again: " .. tostring(problem))
			task.wait(10)
		end
	end)

	-- Returns the filtered text, or nil and why it can't be sent.
	function checkText(admin, text, max, emptyText)
		max = max or MAX_LENGTH
		text = string.gsub(str(text, 1000), "%s+", " ")
		if text == "" then
			return nil, emptyText or "Type the message first."
		end
		local length = utf8.len(text)
		if not length or length > max then
			return nil, "The text is too long (max " .. max .. " characters)."
		end
		local ok, filtered = pcall(function()
			return TextService:FilterStringAsync(text, admin.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if not ok then
			warn("[AdminPanel] Text filter failed: " .. tostring(filtered))
			return nil, "Roblox could not check the text. Try again."
		end
		if filtered ~= text then
			return nil, "Roblox does not allow some words here. Change it: " .. text
		end
		return text
	end

	-- To the other servers. Returns true when Roblox took it.
	local function publish(data)
		if RunService:IsStudio() then
			return false
		end
		data.from = game.JobId
		local ok, problem = pcall(MessagingService.PublishAsync, MessagingService, TOPIC, data)
		if not ok then
			warn("[AdminPanel] Message not sent to other servers: " .. tostring(problem))
		end
		return ok
	end
	-- Only to these games (ids from the Games tab). Returns how many of them Roblox took.
	local function publishToGames(games, data)
		local sent = 0
		for i = 1, #games, GAMES_AT_ONCE do
			local part = table.clone(data)
			part.games = table.move(games, i, math.min(i + GAMES_AT_ONCE - 1, #games), 1, {})
			part.ids = {} -- a server that still runs the version without "games" shows it to nobody, not to everyone
			if publish(part) then
				sent += #part.games
			end
		end
		return sent
	end
	-- Returns true when the other servers got it too.
	local function sendEverywhere(text, ids, by)
		showHere(text, ids, by)
		return publish({ text = text, ids = ids, by = by })
	end
	local ONLY_HERE = RunService:IsStudio() and " Studio test: only this server." or " Only on this server: Roblox did not pass it to the others."

	local sending = {} -- [UserId] = true, while a message or a voting of this admin is being sent
	-- Runs send(). No waiting between messages, only a double click can't send the same one twice.
	-- Roblox recommends 60 s between texts written by a player. Without it, it can limit all texts in the game for a day or more.
	local function sendOnce(admin, send)
		if sending[admin.UserId] then
			return false, "Please wait..."
		end
		sending[admin.UserId] = true
		local ran, ok, message = pcall(send)
		sending[admin.UserId] = nil
		if not ran then
			error(ok, 0)
		end
		return ok, message
	end

	define("msgall", "Messages", function(admin, text)
		return sendOnce(admin, function()
			local checked, err = checkText(admin, text)
			if not checked then
				return false, err
			end
			local everywhere = sendEverywhere(checked, nil, admin.Name)
			log(admin, "Message to everyone: " .. checked)
			return true, "Sent to everyone." .. (everywhere and "" or ONLY_HERE)
		end)
	end)

	-- Usernames with commas. Returns their UserIds, the names on this server and the other names, or nil and the error.
	local function playersFrom(names)
		local ids, here, away = {}, {}, {}
		for name in string.gmatch(str(names, 400), "[^,%s]+") do
			local userId, realName, nameErr = userFromName(name)
			if not userId then
				return nil, nameErr
			end
			if not table.find(ids, userId) then
				table.insert(ids, userId)
				table.insert(Players:GetPlayerByUserId(userId) and here or away, realName)
			end
			if #ids > MAX_PLAYERS then
				return nil, "Up to " .. MAX_PLAYERS .. " players at once."
			end
		end
		if #ids == 0 then
			return nil, "Type the player's username first."
		end
		return ids, here, away
	end

	-- Ids ticked in the Games tab. Returns the other games and if this game is ticked too, or nil and the error.
	local function gamesFrom(games)
		local here, away = false, {}
		for _, id in type(games) == "table" and games or {} do
			id = str(id, 60)
			if id == HERE then
				here = true
			elseif id ~= "" and not table.find(away, id) then
				table.insert(away, id)
			end
			if #away > MAX_GAMES then
				return nil, "Up to " .. MAX_GAMES .. " teams at once."
			end
		end
		if not here and #away == 0 then
			return nil, "Choose the teams first."
		end
		return away, here
	end

	define("msgsome", "Messages", function(admin, text, names)
		return sendOnce(admin, function()
			local ids, here, away = playersFrom(names)
			if not ids then
				return false, here
			end
			local checked, err = checkText(admin, text)
			if not checked then
				return false, err
			end
			local everywhere = sendEverywhere(checked, ids, admin.Name)
			if #here == 0 and not everywhere then
				return false, "Not on this server: " .. table.concat(away, ", ") .. "." .. ONLY_HERE
			end
			log(admin, "Message to " .. table.concat(here, ", ") .. " " .. table.concat(away, ", ") .. ": " .. checked)
			local parts = {}
			if #here > 0 then
				table.insert(parts, "Sent to " .. table.concat(here, ", ") .. ".")
			end
			if #away > 0 then
				table.insert(parts, everywhere and table.concat(away, ", ") .. ": only if they are playing now." or "Not sent to " .. table.concat(away, ", ") .. "." .. ONLY_HERE)
			end
			return true, table.concat(parts, " ")
		end)
	end)

	-- To everyone in the games ticked in the Games tab (their ids come from the "games" action).
	define("msggames", "Messages", function(admin, text, games)
		return sendOnce(admin, function()
			local away, here = gamesFrom(games)
			if not away then
				return false, here
			end
			local checked, err = checkText(admin, text)
			if not checked then
				return false, err
			end
			if here then
				showHere(checked, nil, admin.Name)
			end
			local sent = (here and 1 or 0) + publishToGames(away, { text = checked, by = admin.Name })
			local all = #away + (here and 1 or 0)
			if sent == 0 then
				return false, "Roblox did not send the message. Try again."
			end
			log(admin, "Message to " .. sent .. " teams: " .. checked)
			if sent < all then
				return true, "Sent to " .. sent .. " of " .. all .. " teams. Roblox did not pass it to the others."
			end
			return true, "Sent to " .. sent .. (sent == 1 and " team." or " teams.")
		end)
	end)

	-- "Give" tab. target = usernames with commas ("" = the admin), a list of game ids, or true for everyone.
	-- Players on other servers get it too, but only if they are playing now. The answer can only name the ones here.
	local function give(admin, target, what, label)
		return sendOnce(admin, function()
			local given, problems, note = {}, {}, nil
			local parts = {}
			if target == true then
				given, problems, note = giveHere(what)
				table.insert(parts, publish({ give = what }) and "Sent to all the other servers." or string.sub(ONLY_HERE, 2))
			elseif type(target) == "table" then
				local away, here = gamesFrom(target)
				if not away then
					return false, here
				end
				if here then
					given, problems, note = giveHere(what)
				end
				if #away > 0 then
					local sent = publishToGames(away, { give = what })
					table.insert(parts, "Sent to " .. sent .. " of " .. #away .. (#away == 1 and " other team." or " other teams."))
					if sent == 0 and not here then
						return false, "Roblox did not send it. Try again."
					end
				end
			else
				local ids, away = { admin.UserId }, {}
				if string.match(str(target, 400), "[^,%s]") then
					local names
					ids, names, away = playersFrom(target)
					if not ids then
						return false, names
					end
				end
				given, problems, note = giveHere(what, ids)
				if #away > 0 then
					local others = {}
					for _, id in ids do
						if not Players:GetPlayerByUserId(id) then
							table.insert(others, id)
						end
					end
					local names = table.concat(away, ", ")
					if publish({ give = what, ids = others }) then
						table.insert(parts, names .. ": only if they are playing now.")
					elseif #given == 0 and #problems == 0 then
						return false, "Not on this server: " .. names .. "." .. ONLY_HERE
					else
						table.insert(parts, "Not given to " .. names .. "." .. ONLY_HERE)
					end
				end
			end
			if #problems > 0 then
				table.insert(parts, 1, #problems > 2 and #problems .. " players here did not get it." or table.concat(problems, " "))
			end
			if #given > 0 then
				local who = #given > 3 and #given .. " players here" or table.concat(given, ", ")
				table.insert(parts, 1, "Gave " .. label .. " to " .. who .. "." .. (#given == 1 and note or ""))
			end
			local who = target == true and "everyone" or type(target) == "table" and #target .. " teams" or "players: " .. str(target, 400)
			log(admin, "Gave " .. label .. " to " .. who .. ". Here: " .. table.concat(given, ", "))
			return #given > 0 or #problems == 0, table.concat(parts, " ")
		end)
	end
	define("giveitem", "Give", function(admin, target, id)
		id = str(id, 60)
		if not giveItems[id] then
			return false, "Item not found."
		end
		return give(admin, target, { item = id }, giveItems[id].label)
	end)
	define("giveteeth", "Give", function(admin, target, amountText)
		local digits = str(amountText, 20)
		local amount = string.match(digits, "^%d+$") and tonumber(digits)
		if not amount or amount < 1 then
			return false, "Type how many teeth first."
		elseif amount > MAX_TEETH then
			return false, "Too many at once. Max 12 digits."
		end
		return give(admin, target, { teeth = amount }, string.format("%.0f teeth", amount))
	end)

	-- "Events" tab. target = a list of game ids, or true for all games. minutes = after how long it ends by itself, nil = only when it is stopped.
	-- An event that is already running there is not started again.
	local MAX_MINUTES = 1440 -- a day
	local ALREADY = "You can't start it: this event is already running!"
	local MAX_RAIN = 500 -- teeth in one pile, same in AdminPanelClient
	local function whole(text, max) -- a whole number from 1 to max, or nil
		local digits = str(text, 10)
		local amount = string.match(digits, "^%d+$") and tonumber(digits)
		return amount and amount >= 1 and amount <= max and amount or nil
	end
	-- rain = only for Tooth Rain: { teeth = in one pile, every = minutes between piles, times = how many piles }. Its time is every x times.
	define("startevent", "Events", function(admin, target, event, minutes, rain)
		if not eventsHere[event] then
			return false, "Choose the event first."
		end
		local on = true -- what is saved and sent to the other servers
		if event == "rain" then
			if not IN_LOBBY then
				return false, "You can't start it here: Tooth Rain is only in the lobby."
			end
			if target ~= true then
				return false, "Tooth Rain is only in the lobby. Start it in Everyone."
			end
			rain = type(rain) == "table" and rain or {}
			local teeth, every, times = whole(rain.teeth, MAX_RAIN), whole(rain.every, MAX_MINUTES), whole(rain.times, MAX_MINUTES)
			if not teeth then
				return false, "Type how many teeth fall: 1 to " .. MAX_RAIN .. "."
			elseif not every then
				return false, "Type every how many minutes: 1 to " .. MAX_MINUTES .. "."
			elseif not times then
				return false, "Type how many times: 1 or more."
			elseif every * times > MAX_MINUTES then
				return false, "Too long. Max " .. MAX_MINUTES .. " minutes in total."
			end
			minutes = every * times
			local now = os.time()
			on = { teeth = teeth, every = every * 60, started = now, ends = now + minutes * 60 }
		elseif minutes ~= nil then
			minutes = whole(minutes, MAX_MINUTES)
			if not minutes then
				return false, "Type how many minutes: 1 to " .. MAX_MINUTES .. "."
			end
			on = os.time() + minutes * 60
		end
		return sendOnce(admin, function()
			local text = "Event started."
			if target == true then
				local saved, already = saveEvents({ event }, on) -- before the message, so a game that starts right now does not miss it
				if already then
					return false, ALREADY
				end
				local started = runningEvents[event] or setEventHere(event, on)
				local sent = publish({ event = event, ends = on })
				if not sent and not started then
					if saved then
						saveEvents({ event }, false) -- so it can be tried again
					end
					return false, "Roblox did not start the event. Try again."
				end
				if not sent and not RunService:IsStudio() then
					text ..= ONLY_HERE
				end
				if not saved then
					text ..= " Roblox did not save it, so new games start without it."
				end
			else
				local away, here = gamesFrom(target)
				if not away then
					return false, here
				end
				local all = #away + (here and 1 or 0)
				here = here and not runningEvents[event]
				if #away > 0 then
					local running = gamesWithEvent(event)
					for i = #away, 1, -1 do
						if running[away[i]] then
							table.remove(away, i)
						end
					end
				end
				local skipped = all - #away - (here and 1 or 0)
				if skipped == all then
					return false, ALREADY
				elseif skipped > 0 then
					text = "Event started. It was already running in " .. skipped .. " of the games."
				end
				if here then
					setEventHere(event, on)
				end
				if #away > 0 then
					local sent = publishToGames(away, { event = event, ends = on })
					if sent == 0 and not here then
						return false, "Roblox did not start the event. Try again."
					end
					if sent < #away then
						text = "Event started, but Roblox did not pass it to " .. #away - sent .. " of the games."
					end
				end
			end
			log(admin, "Event " .. event .. " in " .. (target == true and "all games" or #target .. " games") .. (minutes and ", " .. minutes .. " min" or "") .. (event == "rain" and ", " .. on.teeth .. " teeth at once" or ""))
			return true, text
		end)
	end)

	-- Ends the chosen events there. target as above, events = a list of event ids. All games: also the games that start later begin without them.
	define("stopevent", "Events", function(admin, target, events)
		local ids = {}
		for id in eventsHere do
			if type(events) == "table" and table.find(events, id) then
				table.insert(ids, id)
			end
		end
		if #ids == 0 then
			return false, "Choose the events first."
		end
		return sendOnce(admin, function()
			local text = #ids == 1 and "Event stopped." or "Events stopped."
			if target == true then
				if not saveEvents(ids, false) then
					return false, "Roblox did not stop the events. Try again."
				end
				stopEventsHere(ids)
				if not publish({ stopEvents = ids }) and not RunService:IsStudio() then
					text = "New games start without it, but Roblox did not pass it to the other running games. Try again."
				end
			else
				local away, here = gamesFrom(target)
				if not away then
					return false, here
				end
				local stopped = here and stopEventsHere(ids)
				if #away == 0 and not stopped then
					return false, "It is not running in this game anymore."
				elseif #away > 0 then
					local sent = publishToGames(away, { stopEvents = ids })
					if sent == 0 and not stopped then
						return false, "Roblox did not stop the event. Try again."
					end
					if sent < #away then
						text = "Event stopped, but Roblox did not pass it to " .. #away - sent .. " of the games."
					end
				end
			end
			log(admin, "Stopped " .. table.concat(ids, ", ") .. " in " .. (target == true and "all games" or #target .. " games"))
			return true, text
		end)
	end)

	-- Voting: a question with 2-4 answers at the side of the screen (AnnouncementClient).
	-- Every server counts its own players and writes the counts to a shared list, one list per voting.
	local QUESTION_LENGTH, ANSWER_LENGTH, MAX_ANSWERS = 100, 30, 4 -- same in AdminPanelClient
	local VOTE_SECONDS = { 15, 30, 60 }

	local voteEvent = Instance.new("RemoteEvent")
	voteEvent.Name = "AdminVote"
	voteEvent.Parent = ReplicatedStorage

	-- [vote id] = { size, choices = { [UserId] = number of the answer, or false }, others = votes from other servers, closed, changed, fresh }
	local running = {}

	voteEvent.OnServerEvent:Connect(function(player, id, choice)
		local vote = type(id) == "string" and running[id]
		if not vote or vote.closed or vote.choices[player.UserId] == nil then
			return
		end
		if type(choice) == "number" and choice % 1 == 0 and choice >= 1 and choice <= vote.size then
			vote.choices[player.UserId] = choice -- can be changed until the end
			vote.changed = true -- to save
			vote.fresh = true -- to show
		end
	end)

	local function voteList(id)
		return MemoryStoreService:GetSortedMap("AdminPanelVote_" .. id)
	end

	local function countHere(vote)
		local counts = table.create(vote.size, 0)
		for _, choice in vote.choices do
			if choice then
				counts[choice] += 1
			end
		end
		return counts
	end

	-- Players get only percentages, the numbers are for the admins (votestatus).
	local function percentOf(counts)
		local total, percents = 0, {}
		for _, votes in counts do
			total += votes
		end
		for i, votes in counts do
			percents[i] = total > 0 and math.floor(votes / total * 100 + 0.5) or 0
		end
		return percents
	end

	-- Only for those who already voted, so the others choose on their own.
	local function showPercents(id, vote)
		vote.fresh = false
		local counts = countHere(vote)
		for i in counts do
			counts[i] += vote.others[i]
		end
		local percents = percentOf(counts)
		for _, p in Players:GetPlayers() do
			if vote.choices[p.UserId] then
				voteEvent:FireClient(p, "live", id, percents)
			end
		end
	end

	-- Votes from all servers. The second value is false when Roblox did not give the other servers.
	local function countAll(id, size, onlyOthers)
		local total = table.create(size, 0)
		local function add(counts)
			for i = 1, size do
				total[i] += tonumber(counts[i]) or 0
			end
		end
		local mine = running[id]
		local ok, problem = pcall(function()
			local from
			for _ = 1, 5 do
				local items = voteList(id):GetRangeAsync(Enum.SortDirection.Ascending, 200, from)
				for _, item in items do
					if type(item.value) == "table" and not (mine and item.key == HERE) then
						add(item.value)
					end
				end
				if #items < 200 then
					break
				end
				from = { key = items[#items].key, sortKey = items[#items].sortKey }
			end
		end)
		if not ok then
			warn("[AdminPanel] Voting: could not read the other servers: " .. tostring(problem))
		end
		if mine and not onlyOthers then
			add(countHere(mine)) -- newer than the shared list
		end
		return total, ok
	end

	-- data = { id, question, answers, by, ends }, ids = list of UserIds, or nil for everyone on this server
	startVote = function(data, ids)
		if running[data.id] then
			return
		end
		local seconds = math.clamp(data.ends - os.time(), 1, 60)
		local vote = { size = #data.answers, choices = {}, others = table.create(#data.answers, 0), closed = false, changed = false, fresh = false }
		for _, p in Players:GetPlayers() do
			if not ids or table.find(ids, p.UserId) then
				vote.choices[p.UserId] = false
				voteEvent:FireClient(p, "start", data.id, { question = data.question, answers = data.answers, by = data.by, seconds = seconds })
			end
		end
		if next(vote.choices) == nil then
			return
		end
		running[data.id] = vote

		task.spawn(function()
			local function save()
				vote.changed = false
				local ok, problem = pcall(function()
					voteList(data.id):SetAsync(HERE, countHere(vote), 300)
				end)
				if not ok then
					warn("[AdminPanel] Voting: could not save the votes: " .. tostring(problem))
				end
			end
			local ends = os.clock() + seconds
			local nextSync = os.clock() + 3 -- with the other servers
			while os.clock() < ends do
				task.wait(math.min(0.3, ends - os.clock()))
				if vote.fresh then
					showPercents(data.id, vote)
				end
				if os.clock() >= nextSync then
					nextSync = os.clock() + 3
					if vote.changed then
						save()
					end
					local others, ok = countAll(data.id, vote.size, true)
					if ok then
						vote.others, vote.fresh = others, true
					end
				end
			end
			task.wait(1) -- clicks from the last moment
			vote.closed = true
			if vote.changed then
				save()
			end
			task.wait(4) -- the other servers save theirs
			local percents = percentOf(countAll(data.id, vote.size))
			for _, p in Players:GetPlayers() do
				if vote.choices[p.UserId] ~= nil then
					voteEvent:FireClient(p, "result", data.id, percents)
				end
			end
			save() -- the panel reads the shared list from now on
			running[data.id] = nil
		end)
	end

	local lastVote = {} -- [UserId of the admin] = { id, answers, ends, counts, complete, readAt }

	-- target = nil (everyone), usernames with commas, or a list of game ids
	define("votestart", "Voting", function(admin, question, answers, seconds, target)
		return sendOnce(admin, function()
			local ids, away, here, err
			if type(target) == "table" then
				away, here = gamesFrom(target)
				if not away then
					return false, here
				end
			elseif target ~= nil then
				ids, here = playersFrom(target)
				if not ids then
					return false, here
				end
			end
			if not table.find(VOTE_SECONDS, seconds) then
				return false, "Choose the time first."
			end
			question, err = checkText(admin, question, QUESTION_LENGTH, "Type the question first.")
			if not question then
				return false, err
			end
			local list = {}
			for i = 1, MAX_ANSWERS do
				local answer = type(answers) == "table" and answers[i] or nil
				if str(answer, 1000) ~= "" then
					answer, err = checkText(admin, answer, ANSWER_LENGTH)
					if not answer then
						return false, err
					end
					if table.find(list, answer) then
						return false, "Two answers are the same."
					end
					table.insert(list, answer)
				end
			end
			if #list < 2 then
				return false, "Type at least 2 answers."
			end

			local data = { id = HttpService:GenerateGUID(false), question = question, answers = list, by = admin.Name, ends = os.time() + seconds }
			local note = ""
			if away then
				if here then
					startVote(data, nil)
				end
				local sent = publishToGames(away, { vote = data })
				if sent == 0 and not here then
					return false, "Roblox did not send the voting. Try again."
				elseif sent < #away then
					note = " Roblox did not pass it to some teams."
				end
			else
				startVote(data, ids)
				if not publish({ vote = data, ids = ids }) then
					if ids and #here == 0 then
						return false, "These players are not on this server." .. ONLY_HERE
					end
					note = ONLY_HERE
				end
			end
			lastVote[admin.UserId] = { id = data.id, answers = list, ends = os.clock() + seconds, counts = table.create(#list, 0), complete = true, readAt = 0 }
			log(admin, "Voting: " .. question .. " (" .. table.concat(list, ", ") .. ")")
			return true, "Voting started." .. note
		end)
	end)

	-- The votes so far, for the admin who started it. done = the end result.
	define("votestatus", "Voting", function(admin)
		local last = lastVote[admin.UserId]
		if not last then
			return false, "No voting yet."
		end
		local left = last.ends - os.clock()
		if not last.done and os.clock() - last.readAt > 2 then
			last.readAt = os.clock()
			last.counts, last.complete = countAll(last.id, #last.answers)
			last.done = left < -6
		end
		return true, { answers = last.answers, counts = last.counts, left = math.max(0, math.ceil(left)), complete = last.complete, done = last.done == true }
	end)
end

-- "Games" tab: every game (server of this place) that is running now and who plays in it.
-- Each server writes itself to a shared list in MemoryStore. One that crashed disappears after EXPIRES seconds.
-- A lobby is there only when an event runs in it, and only the "Running Event" tab shows it.
do
	local HEARTBEAT = 30 -- seconds between reports when nobody joins or leaves
	local EXPIRES = 90
	local CACHE = 5 -- the list is read at most once in this many seconds
	local PAGE, MAX_PAGES = 200, 5 -- 200 is Roblox's limit for one read

	local serverId = game.JobId ~= "" and game.JobId or "studio"
	local started = os.time()
	local gotMap, map = pcall(function()
		return MemoryStoreService:GetSortedMap("AdminPanelGames_v1")
	end)

	local function describe()
		local names = {}
		for _, p in Players:GetPlayers() do
			table.insert(names, p.Name)
		end
		table.sort(names)
		local events, ends = {}, {}
		for id, on in runningEvents do
			table.insert(events, id)
			ends[id] = type(on) == "number" and on or nil -- when it ends by itself
		end
		return { names = names, started = started, events = events, ends = ends, lobby = IN_LOBBY or nil }
	end

	local closing, changed = false, false
	local function report()
		changed = false
		local ok, problem = pcall(function()
			local info = describe()
			if closing or #info.names == 0 or IN_LOBBY and #info.events == 0 then
				map:RemoveAsync(serverId)
			else
				if game.PrivateServerId ~= "" then -- needed to join it ("joingame"), never sent to the clients
					info.private = game.PrivateServerId
					info.vip = game.PrivateServerOwnerId ~= 0
				end
				map:SetAsync(serverId, info, EXPIRES, started) -- sorted by the start, the oldest game first
			end
		end)
		if not ok then
			warn("[AdminPanel] Games list: could not report this server: " .. tostring(problem))
		end
	end

	if gotMap then
		eventsChanged = function()
			changed = true
		end
		Players.PlayerAdded:Connect(function()
			changed = true
		end)
		Players.PlayerRemoving:Connect(function()
			changed = true
		end)
		task.spawn(function()
			while not closing do
				report()
				local waited = 0
				repeat -- a change is reported after 3 seconds, so a whole group joining is one report
					waited += task.wait(3)
				until changed or closing or waited >= HEARTBEAT
			end
		end)
		game:BindToClose(function()
			closing = true
			report()
		end)
	end

	local cached, cachedAt, cachedAll, reading = {}, -math.huge, false, false
	local function readAll()
		while reading do -- another admin asked a moment ago: use the same answer
			task.wait()
		end
		if os.clock() - cachedAt < CACHE then
			return
		end
		reading = true
		local ok, result = pcall(function()
			local all, from = {}, nil
			for _ = 1, MAX_PAGES do
				local items = map:GetRangeAsync(Enum.SortDirection.Ascending, PAGE, from)
				for _, item in items do
					table.insert(all, item)
				end
				if #items < PAGE then
					break
				end
				from = { key = items[#items].key, sortKey = items[#items].sortKey }
			end
			return all
		end)
		reading = false
		cachedAt = os.clock()
		cachedAll = ok
		if ok then
			cached = result
		else
			warn("[AdminPanel] Games list: could not read it: " .. tostring(result))
		end
	end

	-- Returns { games = { { id, names, minutes, here } }, complete = false when Roblox did not give the other games }
	-- withLobbies = true: also the lobbies where an event is running
	local function listGames(withLobbies)
		readAll()
		local games = {}
		local function add(id, info, here)
			table.insert(games, {
				id = id,
				lobby = info.lobby == true,
				names = info.names,
				started = info.started,
				minutes = math.max(0, math.floor((os.time() - info.started) / 60)),
				here = here,
				events = type(info.events) == "table" and info.events or {},
				ends = type(info.ends) == "table" and info.ends or {},
			})
		end
		if not IN_LOBBY or withLobbies then
			add(serverId, describe(), true) -- this server is always up to date
		end
		for _, item in cached do
			local info = item.value
			if item.key ~= serverId and type(info) == "table" and (withLobbies or not info.lobby) and type(info.names) == "table" and type(info.started) == "number" then
				add(item.key, info, false)
			end
		end
		table.sort(games, function(a, b)
			return a.started < b.started
		end)
		local gameCount, lobbyCount = 0, 0
		for _, info in games do -- "Game 1", "Game 2"... the same in every tab, and the lobbies on their own: "Lobby 1"...
			if info.lobby then
				lobbyCount += 1
				info.number = lobbyCount
			else
				gameCount += 1
				info.number = gameCount
			end
		end
		return true, { games = games, complete = cachedAll }
	end
	define("games", "Games", function()
		return listGames()
	end)

	-- "Running Event" tab: the same list, but only the games where an event is running.
	define("eventgames", "Events", function()
		local _, data = listGames(true)
		local games = {}
		for _, info in data.games do
			if #info.events > 0 then
				table.insert(games, info)
			end
		end
		return true, { games = games, complete = data.complete }
	end)

	gamesWithEvent = function(event)
		readAll()
		local found = {}
		for _, item in cached do
			local events = type(item.value) == "table" and item.value.events
			if type(events) == "table" and table.find(events, event) then
				found[item.key] = true
			end
		end
		return found
	end

	-- "Stop Event" tab: the events that are running there. target = a list of game ids, or true for all games.
	-- All games: also the events that are on for the games that start later.
	define("runningevents", "Events", function(_, target)
		readAll()
		local found = {}
		local function add(id, info)
			if (target == true or type(target) == "table" and table.find(target, id)) and type(info.events) == "table" then
				for _, event in info.events do
					found[event] = true
				end
			end
		end
		add(serverId, describe()) -- this server is always up to date
		for _, item in cached do
			if item.key ~= serverId and type(item.value) == "table" then
				add(item.key, item.value)
			end
		end
		if target == true then
			local ok, saved = pcall(eventStore.GetAsync, eventStore, EVENTS_KEY)
			for event, on in ok and type(saved) == "table" and saved or {} do
				if isOn(on) then
					found[event] = true
				end
			end
		end
		local events = {}
		for event in found do
			table.insert(events, event)
		end
		return true, { events = events, complete = cachedAll }
	end)

	-- Takes the admin to another game of the list. Answers only when it failed: when it works, the admin is gone.
	local joining = {} -- [player] = true
	local FAILED = {
		[Enum.TeleportResult.GameFull] = "That game is full.",
		[Enum.TeleportResult.GameEnded] = "That game has just ended.",
		[Enum.TeleportResult.GameNotFound] = "That game has just ended.",
	}
	define("joingame", "Games", function(admin, id)
		id = str(id, 60)
		if id == "" or id == serverId then
			return false, "You are already in this game."
		end
		if joining[admin] then
			return false, "Please wait..."
		end
		-- Asked again right now: joining a private server that has ended would start a new, empty one.
		local ok, info = pcall(function()
			return (map:GetAsync(id))
		end)
		if not ok then
			warn("[AdminPanel] Could not check the game: " .. tostring(info))
			return false, "Roblox did not answer. Try again."
		end
		if type(info) ~= "table" then
			return false, "That game has just ended."
		end

		local options = Instance.new("TeleportOptions")
		if type(info.private) == "string" then
			options[info.vip and "VipServerId" or "ReservedServerId"] = info.private
		else
			options.ServerInstanceId = id
		end
		options:SetTeleportData({ AdminJoin = true }) -- there: Invisibility and God Mode on from the start (setup)
		joining[admin] = true
		local failed
		local conn = TeleportService.TeleportInitFailed:Connect(function(p, result, message)
			if p == admin then
				failed = result
				warn("[AdminPanel] Teleport to a game failed: " .. tostring(message))
			end
		end)
		log(admin, "Joining the game of " .. table.concat(info.names, ", "))
		local sent, problem = pcall(TeleportService.TeleportAsync, TeleportService, Config.BodyPlaceId, { admin }, options)
		local deadline = os.clock() + 30
		while sent and not failed and admin.Parent and os.clock() < deadline do
			task.wait(0.5)
		end
		conn:Disconnect()
		joining[admin] = nil
		if not sent then
			warn("[AdminPanel] Teleport to a game failed: " .. tostring(problem))
			return false, "Roblox did not accept the teleport. Try again."
		elseif failed then
			return false, FAILED[failed] or "Could not teleport. Try again."
		end
		return true, "Still teleporting. It can take a moment."
	end)
end

-- "Create Game": takes the typed players from wherever they play now (lobby or any game) and puts them in a new game.
-- Every server gets the usernames, answers who of them is there and sends them itself. All go to one ReservedServerId:
-- the first teleport starts that server. More players than fit in one game = more games.
do
	local TOPIC = "AdminPanelGather"
	local MAX_PLAYERS = 5000 -- same in AdminPanelClient
	local NAMES_AT_ONCE = 30 -- in one message between servers: Roblox allows only 1 kB
	local ANSWER_TIME = 6 -- seconds to wait for the other servers
	local TRIES = 3

	-- Sends players of this server to the game `id`, again when Roblox says it failed.
	local function send(id, players)
		for from = 1, #players, 50 do
			local left = table.move(players, from, math.min(from + 49, #players), 1, {})
			task.spawn(function()
				for try = 1, TRIES do
					local failed = {}
					local conn = TeleportService.TeleportInitFailed:Connect(function(p, result, message)
						if result ~= Enum.TeleportResult.IsTeleporting and table.find(left, p) and not table.find(failed, p) then
							table.insert(failed, p)
							warn("[AdminPanel] Create Game: " .. p.Name .. ": " .. tostring(message))
						end
					end)
					local options = Instance.new("TeleportOptions")
					options.ReservedServerId = id
					local ok, problem = pcall(TeleportService.TeleportAsync, TeleportService, Config.BodyPlaceId, left, options)
					if ok then
						local deadline = os.clock() + 30
						local waiting
						repeat
							task.wait(0.5)
							waiting = 0
							for _, p in left do
								if p.Parent and not table.find(failed, p) then
									waiting += 1
								end
							end
						until waiting == 0 or os.clock() > deadline
					else
						warn("[AdminPanel] Create Game: teleport failed: " .. tostring(problem))
						failed = left
					end
					conn:Disconnect()
					left = {}
					for _, p in failed do
						if p.Parent then
							table.insert(left, p)
						end
					end
					if #left == 0 then
						return
					end
					task.wait(try * 2)
				end
			end)
		end
	end

	-- names in small letters. Returns the players of this server and their names
	local function findHere(names)
		local players, found = {}, {}
		for _, p in Players:GetPlayers() do
			local name = string.lower(p.Name)
			if table.find(names, name) then
				table.insert(players, p)
				table.insert(found, name)
			end
		end
		return players, found
	end

	local function publish(data)
		data.from = game.JobId
		local ok, problem = pcall(MessagingService.PublishAsync, MessagingService, TOPIC, data)
		if not ok then
			warn("[AdminPanel] Create Game: other servers did not get it: " .. tostring(problem))
		end
		return ok
	end

	local answers = {} -- [game id] = { [name] = true }, only while this server waits for them
	local function onMessage(message)
		local data = message.Data
		if type(data) ~= "table" or data.from == game.JobId or type(data.id) ~= "string" or type(data.names) ~= "table" then
			return
		end
		if data.answer then
			for _, name in answers[data.id] and data.names or {} do
				answers[data.id][name] = true
			end
			return
		end
		local players, found = findHere(data.names)
		if #players > 0 then
			publish({ id = data.id, names = found, answer = true }) -- before the teleport: this server can close after it
			send(data.id, players)
		end
	end
	if not RunService:IsStudio() then -- Roblox has no messages between servers in Studio
		task.spawn(function()
			for try = 1, 5 do
				local ok, problem = pcall(MessagingService.SubscribeAsync, MessagingService, TOPIC, onMessage)
				if ok then
					return
				end
				warn("[AdminPanel] Create Game can't take players from this server yet: " .. tostring(problem))
				task.wait(try * 10)
			end
		end)
	end

	local creating = false
	define("creategame", "Create Game", function(admin, amountText, namesText)
		local amount = tonumber(string.match(str(amountText, 10), "^%d+$"))
		if not amount or amount < 1 or amount > MAX_PLAYERS then
			return false, "Type how many players first (1-" .. MAX_PLAYERS .. ")."
		end
		local names, seen = {}, {}
		for word in string.gmatch(str(namesText, MAX_PLAYERS * 24), "[^,;%s]+") do
			local name = string.lower(string.match(word, "^@?([%w_]+)$") or "")
			if name == "" or #name > 20 then
				return false, "This is not a username: " .. string.sub(word, 1, 30)
			end
			if not seen[name] then
				seen[name] = true
				table.insert(names, name)
			end
		end
		if #names == 0 then
			return false, "Type the usernames first."
		elseif #names > amount then
			return false, "You chose " .. amount .. " players, but there are " .. #names .. " on the list."
		end
		if RunService:IsStudio() then
			return false, "The list is OK, but teleports work only in the published game."
		end
		if creating then
			return false, "Another game is being created. Try again in a moment."
		end
		creating = true

		local ids, here = {}, {}
		local found = {} -- [name] = true, shared by all these games
		local passed = true
		for from = 1, #names, Config.GameSize do
			local id = HttpService:GenerateGUID(false)
			table.insert(ids, id)
			answers[id] = found
			local last = math.min(from + Config.GameSize - 1, #names)
			for i = from, last, NAMES_AT_ONCE do
				local part = table.move(names, i, math.min(i + NAMES_AT_ONCE - 1, last), 1, {})
				local players, foundHere = findHere(part)
				for _, name in foundHere do
					found[name] = true
				end
				if #players > 0 then
					table.insert(here, { id = id, players = players })
				end
				if #foundHere < #part then
					passed = publish({ id = id, names = part }) and passed
				end
			end
		end
		for _, group in here do -- after the messages: the admin can be on the list too
			send(group.id, group.players)
		end

		local deadline = os.clock() + ANSWER_TIME
		local missing
		repeat
			task.wait(0.25)
			missing = {}
			for _, name in names do
				if not found[name] then
					table.insert(missing, name)
				end
			end
		until #missing == 0 or os.clock() > deadline
		for _, id in ids do
			answers[id] = nil
		end
		creating = false

		local count = #names - #missing
		log(admin, "Create Game: " .. count .. " of " .. #names .. " players, games: " .. #ids)
		local notHere = ""
		if #missing > 0 then
			notHere = " Not playing now: " .. table.concat(missing, ", ", 1, math.min(#missing, 5))
				.. (#missing > 5 and " and " .. #missing - 5 .. " more." or ".")
		end
		if not passed then
			notHere ..= " Roblox did not pass it to all servers."
		end
		if count == 0 then
			return false, "No game was created." .. notHere
		end
		return true, "Taking " .. count .. " of " .. #names .. " players to " .. (#ids == 1 and "a new game." or #ids .. " new games.") .. notHere
	end)
end

-- "Admin" tab: gives the Admin role (level 2) by username, online or offline. Saved for good.
-- With a role name (own text above the head, no icon) they can use only the ticked tabs. No tabs = only the text, no panel.
-- Giving it again changes the role. Only level 3 (Owner) can do it, so new admins can't make more admins.
local ROLE_LENGTH = 20 -- same in AdminPanelClient
define("giveadmin", 3, function(admin, query, roleName, tabs)
	local userId, name, err = userFromName(query)
	if not userId then
		return false, err
	end
	local own
	if roleName ~= nil then
		local text, problem = checkText(admin, roleName, ROLE_LENGTH, "Type the role name first.")
		if not text then
			return false, problem
		end
		local list = {}
		for _, tab in TABS do
			if type(tabs) == "table" and table.find(tabs, tab) then
				table.insert(list, tab)
			end
		end
		own = { name = text, icon = "", color = "FFFFFF", level = #list > 0 and 1 or 0, tabs = list }
	end
	refreshRoles(true)
	local online = Players:GetPlayerByUserId(userId)
	local listed = Config.Admins[userId]
	local current = roleOf(userId)
	if
		userId == admin.UserId
		or (game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId)
		or (listed and (listed == true and 2 or listed) >= 2)
		or (current and (tonumber(current.level) or 0) >= 3)
	then
		return false, "You can't change the role of " .. name .. "."
	end
	if not own and current and (tonumber(current.level) or 0) >= 2 then
		return false, name .. " is already an admin."
	end

	local ownId = "person:" .. userId
	local saved = mutateRoles(function(t)
		t.roles[ownId] = own -- nil = removes the old one
		if own then
			t.assign[tostring(userId)] = ownId
			return
		end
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
	log(admin, own and "Gave the role " .. own.name .. " to " .. name or "Gave admin to " .. name)
	if not saved and own then
		return false, name .. " has this role only on this server. Roblox did not save it. Try again later."
	elseif own then
		return true, name .. " now has the role " .. own.name .. "." .. (online and "" or " They get it when they join.")
	end
	if not saved then
		return false, name .. " is an admin only on this server. Roblox did not save it. Try again later."
	end
	return true, name .. " is now an admin." .. (online and "" or " They get the panel when they join.")
end)

-- "Take" under "Admin": takes back everything given there: the panel, the role and the text above the head.
-- The other servers get it at once too. Owners can't lose it here.
do
	local TOPIC = "AdminPanelTake"

	local function forget(data, userId)
		data.assign[tostring(userId)] = nil
		data.roles["person:" .. userId] = nil -- a role typed only for them
	end

	local function dropOnline(userId)
		local player = Players:GetPlayerByUserId(userId)
		if not player then
			return
		end
		refreshPlayerRole(player) -- the panel closes, which also stops Fly and Noclip
		if not tabsOf[player].Main then -- the switches they left on
			if player.Character then
				showCharacter(player.Character)
			end
			setGod(player, false)
			player:SetAttribute("AdminNoDeathScreen", nil)
			player.DevEnableMouseLock = true -- Fly switches it off
		end
	end

	if not RunService:IsStudio() then
		task.spawn(function()
			for try = 1, 5 do
				local ok, problem = pcall(MessagingService.SubscribeAsync, MessagingService, TOPIC, function(message)
					local userId = message.Data
					if type(userId) == "number" then
						forget(roleData, userId) -- the saved data can still be old here for a few seconds
						dropOnline(userId)
					end
				end)
				if ok then
					return
				end
				warn("[AdminPanel] Taking roles from other servers does not work yet: " .. tostring(problem))
				task.wait(try * 10)
			end
		end)
	end

	define("takeadmin", 3, function(admin, query)
		local userId, name, err = userFromName(query)
		if not userId then
			return false, err
		end
		if userId == admin.UserId then
			return false, "You can't take it from yourself."
		end
		refreshRoles(true)
		local listed = Config.Admins[userId]
		local current = roleOf(userId)
		if
			(game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId)
			or (listed and (listed == true and 2 or listed) >= 2)
			or (current and (tonumber(current.level) or 0) >= 3)
		then
			return false, "You can't take it from " .. name .. ", they are an Owner."
		end
		if not roleData.assign[tostring(userId)] then
			return false, name .. " has nothing to take."
		end

		local saved = mutateRoles(function(t)
			forget(t, userId)
		end)
		dropOnline(userId)
		log(admin, "Took everything from " .. name)
		if not saved then
			return false, name .. " lost it only on this server. Roblox did not save it. Try again later."
		end
		if not RunService:IsStudio() then
			local ok, problem = pcall(MessagingService.PublishAsync, MessagingService, TOPIC, userId)
			if not ok then
				warn("[AdminPanel] Other servers don't know yet: " .. tostring(problem))
				return true, "Took everything from " .. name .. ". On another server it is gone when they join again."
			end
		end
		return true, "Took everything from " .. name .. "."
	end)
end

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
		local pr = level > 0 and loadPrefs(player) or {}
		return true, {
			level = level,
			tabs = tabsOf[player],
			toggleKey = Config.ToggleKey,
			topbarAlign = Config.TopbarAlign or "Left",
			lobby = IN_LOBBY,
			gameSize = Config.GameSize,
			items = giveList, -- for the Give tab (sent to everyone: someone can become an admin later)
			prefs = { theme = pr.theme, scale = pr.scale },
		}
	end

	local def = actions[action]
	if not def or not (def.need == 3 and level >= 3 or tabsOf[player][def.need]) then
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
-- True for someone who came here from the Games tab. A player could fake this, so God Mode waits for the level check.
local function cameFromPanel(player)
	local ok, data = pcall(function()
		return player:GetJoinData().TeleportData
	end)
	return ok and type(data) == "table" and data.AdminJoin == true
end

local function setup(player)
	-- After a teleport from the Games tab the first character is hidden at once, so nobody sees the admin arrive.
	local arriving = cameFromPanel(player)
	local hideFirst = arriving
	local function hideArriving(char)
		if hideFirst then
			hideFirst = false
			hideCharacter(char)
		end
	end
	player.CharacterAdded:Connect(function(char)
		hideArriving(char)
		task.spawn(applyTag, player)
	end)
	if player.Character then
		hideArriving(player.Character)
	end

	task.spawn(function()
		refreshRoles(false)
		updateLevel(player)
		task.spawn(applyTag, player)

		if arriving and tabsOf[player].Main then
			local char = player.Character or player.CharacterAdded:Wait()
			if char:WaitForChild("Humanoid", 10) then
				setGod(player, true)
			end
		elseif arriving then -- not an admin (any more), or can't switch it off
			hideFirst = false
			if player.Character then
				showCharacter(player.Character)
			end
		end
	end)
end

Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do
	setup(p)
end

Players.PlayerRemoving:Connect(function(p)
	levels[p] = nil
	tabsOf[p] = nil
	accessKeys[p] = nil
	lastCall[p] = nil
end)

print("[AdminPanel] Ready.")
