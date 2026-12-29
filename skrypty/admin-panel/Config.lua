--[[
	ADMIN PANEL CONFIG

	Permission levels:
		1 = Moderator  (switches, player list, teleport to levels)
		2 = Admin      (everything above + ban/unban, giving items and messages)
		3 = Owner      (everything + making new admins)

	The game creator (or the group owner for group games) is always Owner.
	Owners can ALSO make admins from inside the panel (Admin tab) - those are saved automatically.
]]

local Config = {}

-- [UserId] = level  (1, 2 or 3).  `true` means level 2.
-- Find a UserId in the URL of a player's Roblox profile.
Config.Admins = {
	[8499878493] = 3, -- CapibaraAnarchia (Leonard, creator of the game)
	[10296597218] = 3, -- Aderto267
	[2028736692] = 3, -- KeewinekTheDev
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

-- The two places of the game. The same panel runs in both: in the lobby it hides what only works in the body.
Config.LobbyPlaceId = 98201125735510
Config.BodyPlaceId = 131229731857651

-- Create Game: how many players fit in one game. Must be the same as Max Players of the body (Game Settings > Places).
Config.GameSize = 60

-- Key that opens/closes the panel (an on-screen button is also shown for mobile).
Config.ToggleKey = "F2"

-- Roles --------------------------------------------------------------
-- Show a name tag with the role above the player's head.
Config.ShowRoleTags = true

-- Roles created the first time the panel runs.
-- level: 0 = tag only (VIP etc.), 1 = Moderator powers, 2 = Admin powers, 3 = Owner powers
-- color: hex code, icon: any emoji
Config.DefaultRoles = {
	{ name = "Owner", icon = "👑", color = "FFC94D", level = 3 },
	{ name = "Admin", icon = "⚔️", color = "FF7A59", level = 2 },
	{ name = "Moderator", icon = "🛡️", color = "4FA3FF", level = 1 },
	{ name = "VIP", icon = "💎", color = "5EEAD4", level = 0 },
	{ name = "Helper", icon = "🌟", color = "C4B5FD", level = 0 },
}

-- Top bar button ------------------------------------------------------
-- The panel button lives INSIDE Roblox's top bar, in the free space Roblox reports
-- (GuiService.TopbarInset), so it lines up with the other top bar icons on every device.
--   "Left"  = right after Roblox's own icons (menu / chat / ...)
--   "Right" = at the far right end of the top bar
Config.TopbarAlign = "Left"

-- DataStores (change the name to reset everything)
Config.RolesDataStoreName = "AdminPanelRoles_v1"
Config.PrefsDataStoreName = "AdminPanelPrefs_v1" -- saves each admin's theme / UI size

return Config
