--[[
	ADMIN PANEL CONFIG

	Permission levels:
		1 = Moderator  (kick, teleport, freeze, heal, speed, logs...)
		2 = Admin      (everything above + ban/unban, events, roles, tools, announcements...)
		3 = Owner      (everything + creating/deleting roles and server shutdown)

	The game creator (or the group owner for group games) is always Owner.
	You can ALSO give people roles from inside the panel (Roles tab) - those are saved automatically.
]]

local Config = {}

-- [UserId] = level  (1, 2 or 3).  `true` means level 2.
-- Find a UserId in the URL of a player's Roblox profile.
Config.Admins = {
	[8499878493] = 3, -- CapibaraAnarchia (Leonard, creator of the game)
	[10296597218] = 3, -- Aderto267
	-- [12345678] = 3,
	-- [87654321] = 1,
}

-- Optional: grant levels by group rank. The highest matching level wins.
Config.GroupId = 0 -- set to your group id to enable
Config.GroupRanks = {
	{ rank = 255, level = 3 },
	{ rank = 200, level = 2 },
	{ rank = 100, level = 1 },
}

-- In Roblox Studio, everyone who tests is treated as Owner so you can try the panel.
Config.StudioIsOwner = true

-- Key that opens/closes the panel (an on-screen button is also shown for mobile).
Config.ToggleKey = "F2"

-- Roles --------------------------------------------------------------
-- Show a name tag with the role above the player's head.
Config.ShowRoleTags = true

-- Roles created the first time the panel runs. Owners can add/delete more in the Roles tab.
-- level: 0 = tag only (VIP etc.), 1 = Moderator powers, 2 = Admin powers, 3 = Owner powers
-- color: hex code, icon: any emoji
Config.DefaultRoles = {
	{ name = "Owner", icon = "👑", color = "FFC94D", level = 3 },
	{ name = "Admin", icon = "⚔️", color = "FF7A59", level = 2 },
	{ name = "Moderator", icon = "🛡️", color = "4FA3FF", level = 1 },
	{ name = "VIP", icon = "💎", color = "5EEAD4", level = 0 },
	{ name = "Helper", icon = "🌟", color = "C4B5FD", level = 0 },
}

-- Events -------------------------------------------------------------
Config.EventDefaultDuration = 60 -- seconds

-- Top bar button ------------------------------------------------------
-- The panel button lives INSIDE Roblox's top bar, in the free space Roblox reports
-- (GuiService.TopbarInset), so it lines up with the other top bar icons on every device.
--   "Left"  = right after Roblox's own icons (menu / chat / ...)
--   "Right" = at the far right end of the top bar
Config.TopbarAlign = "Left"

-- Sounds ---------------------------------------------------------------
-- Presets shown on the Sounds page. `id` can be a number / "rbxassetid://123" or one of
-- Roblox's built-in client sounds ("rbxasset://sounds/..."). Add your own IDs here.
-- Note: Roblox only plays audio you own / that is allowed in your experience.
Config.Sounds = {
	{ name = "Oof", icon = "💀", id = "rbxasset://sounds/uuhhh.mp3" },
	{ name = "Explosion", icon = "💥", id = "rbxasset://sounds/impact_explosion_03.mp3" },
	{ name = "Splash", icon = "💦", id = "rbxasset://sounds/impact_water.mp3" },
	{ name = "Glass Break", icon = "🪟", id = "rbxasset://sounds/glassbreak.wav" },
	{ name = "Splat", icon = "🍅", id = "rbxasset://sounds/splat.wav" },
	{ name = "Sword Slash", icon = "⚔️", id = "rbxasset://sounds/swordslash.wav" },
	{ name = "Camera Flash", icon = "📸", id = "rbxasset://sounds/flashbulb.wav" },
	{ name = "Ping", icon = "🔔", id = "rbxasset://sounds/electronicpingshort.wav" },
	{ name = "Victory", icon = "🏆", id = "rbxasset://sounds/victory.wav" },
}

-- Countdown sounds (tick plays every second for the last 10 seconds). "" = silent.
Config.CountdownTickSound = "rbxasset://sounds/electronicpingshort.wav"
Config.CountdownGoSound = "rbxasset://sounds/victory.wav"

-- Morph presets -------------------------------------------------------
-- "Me" is always available. Add more: { name = "Name", icon = "🙂", userId = 123456 }
Config.MorphPresets = {
	{ name = "Roblox", icon = "🤖", userId = 1 },
	{ name = "Builderman", icon = "🧱", userId = 156 },
}

-- DataStores (change the name to reset everything)
Config.BanDataStoreName = "AdminPanelBans_v1"
Config.RolesDataStoreName = "AdminPanelRoles_v1"
Config.PrefsDataStoreName = "AdminPanelPrefs_v1" -- saves each admin's theme / UI size

-- How many log lines to keep per server.
Config.MaxLogs = 100

return Config
