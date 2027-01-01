--[[
	ADMIN PANEL - CLIENT UI
	Lives in StarterPlayerScripts (so it survives death / respawn).
	It asks the server for your admin level and only builds the UI if you have one.

	Tab "Main": five switches (bottom right): Fly, Noclip, Invisibility, God Mode and No Death Screen (not in the lobby). No hotkeys to switch them yet.
		Under them the Heal button: full health with one click.
		Bottom left: SKIP PHASE and SKIP ORGAN. Level 2 (Admin) and up.
	Tab "Bans": two tabs under it, "Ban" and "Unban", by username. Only for level 2 (Admin) and up.
	Tab "Admin": two tabs under it. "Give" makes someone an admin (level 2) by username. Only for level 3 (Owner).
		"Take" takes all of it back: the panel, the role and the text above their head.
		With "Role" ticked: your own text above their head, and ticks for the tabs they can use (cfg.tabs, checked by the server too).
	Tab "Give": gives a player any tool or potion of the game, or as many teeth as you type. Only for level 2 (Admin) and up.
	Tab "Messages": "Some Players" and "Everyone" show a text on their screens. Level 2 (Admin) and up.
	Tab "Voting": the same two tabs, but asks them a question. Level 2 (Admin) and up.
		CHOOSE TEAMS in "Some Players" opens the Games tab with ticks (teamPick), to pick whole games instead of usernames.
	Tab "Servers": three tabs under it, each one can be ticked in a role.
		"Players": everyone on this server, their rank (Owner, Admin...) and how many teeth they have.
		"Games": every game (server) that is running now, how many players and who. A click on one asks if you want to teleport there.
		"Create Game": takes the typed players from wherever they are and puts them in a new game. Level 2 (Admin) and up.
	A new tab: addTab(name, fill) inside build(). fill(page) builds the page when the tab is first opened.
		Add its name to TABS here and in AdminService.
	The old version with all pages is in the repo, commit 4f533c1 (skrypty/admin-panel).
	Tab "Teleport": takes you to the start of a level. A new level: add it to LEVELS below and to TeleportSerwer.
	Tab "Events": starts an event in the games ticked in the Games tab ("Some Players") or in all games ("Everyone"). Level 2 (Admin) and up.
		"Stop Event": the same two tabs, but shows the events that are running there and ends the ticked ones.
		"Running Event": every event, a click on one shows the games where it is running now. A click on a game asks if the event should end there.
		"Tooth Rain" runs only in the lobbies, so it is only in "Everyone". It needs three numbers and counts its time itself.
		A new event: add it to EVENTS in fillEvents and to eventsHere in AdminService.

	The same script runs in the lobby (cfg.lobby). There is no Teleport tab and no SKIP there, and Give has only teeth.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if player:GetAttribute("AdminPanelClientLoaded") then
	return
end
player:SetAttribute("AdminPanelClientLoaded", true)

local remote = ReplicatedStorage:WaitForChild("AdminPanelRemote")
local levelEvent = ReplicatedStorage:WaitForChild("AdminLevelChanged")
local playerGui = player:WaitForChild("PlayerGui")

---------------------------------------------------------------------
-- Theme / icons
---------------------------------------------------------------------
local C = {
	bg = Color3.fromRGB(6, 14, 38),
	side = Color3.fromRGB(5, 11, 30),
	panel = Color3.fromRGB(10, 22, 58),
	item = Color3.fromRGB(16, 34, 86),
	line = Color3.fromRGB(30, 78, 168),
	accent = Color3.fromRGB(28, 124, 255),
	accent2 = Color3.fromRGB(0, 212, 255),
	danger = Color3.fromRGB(226, 38, 72),
	good = Color3.fromRGB(18, 200, 126),
	warn = Color3.fromRGB(245, 166, 35),
	text = Color3.fromRGB(255, 255, 255),
	sub = Color3.fromRGB(150, 176, 226),
}

local TABS = { "Main", "Skip", "Bans", "Give", "Messages", "Voting", "Players", "Games", "Create Game", "Teleport", "Events" } -- same in AdminService
local ROLE_LENGTH = 20 -- same in AdminService

local ICONS = {
	logo = "👑",
}

---------------------------------------------------------------------
-- UI helpers
---------------------------------------------------------------------
local function new(class, props, children)
	local inst = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 8) })
end

local function stroke(color, thickness, transparency)
	return new("UIStroke", {
		Color = color or C.line,
		Thickness = thickness or 1,
		Transparency = transparency or 0.3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function gradient(parent, a, b, rotation)
	return new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rotation or 90, Parent = parent })
end

local function isImage(s)
	return type(s) == "string" and (string.find(s, "rbxassetid://", 1, true) ~= nil or string.find(s, "rbxthumb://", 1, true) ~= nil)
end

local function hexColor(h)
	h = string.gsub(tostring(h or ""), "#", "")
	if #h ~= 6 then
		return C.accent
	end
	local r, g, b = tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16)
	if not (r and g and b) then
		return C.accent
	end
	return Color3.fromRGB(r, g, b)
end

-- Emoji or image icon (works with rbxassetid:// strings)
local function icon(parent, glyph, size, props)
	props = props or {}
	if isImage(glyph) then
		return new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = glyph,
			Size = UDim2.fromOffset(size, size),
			Position = props.Position or UDim2.new(),
			LayoutOrder = props.LayoutOrder or 0,
			Parent = parent,
		})
	end
	return new("TextLabel", {
		BackgroundTransparency = 1,
		Text = glyph,
		Font = Enum.Font.GothamBold,
		TextSize = math.floor(size * 0.8),
		TextColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromOffset(size, size),
		Position = props.Position or UDim2.new(),
		LayoutOrder = props.LayoutOrder or 0,
		Parent = parent,
	})
end

local function label(parent, text, size, props)
	props = props or {}
	return new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		Font = props.Font or Enum.Font.Gotham,
		TextSize = props.TextSize or 13,
		TextColor3 = props.Color or C.sub,
		TextXAlignment = props.Align or Enum.TextXAlignment.Left,
		TextYAlignment = props.YAlign or Enum.TextYAlignment.Center,
		TextWrapped = props.Wrap ~= false,
		TextTruncate = props.Truncate or Enum.TextTruncate.None,
		Size = size,
		Position = props.Position or UDim2.new(),
		AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.None,
		LayoutOrder = props.LayoutOrder or 0,
		Parent = parent,
	})
end

local function textOn(color)
	local lum = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	return lum > 0.62 and Color3.fromRGB(20, 24, 34) or Color3.new(1, 1, 1)
end

local function button(parent, text, color, callback, props)
	props = props or {}
	local base = color or C.item
	local b = new("TextButton", {
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = textOn(base),
		BackgroundColor3 = base,
		AutoButtonColor = false,
		Size = props.Size or UDim2.new(0, 120, 0, 34),
		Position = props.Position or UDim2.new(),
		LayoutOrder = props.LayoutOrder or 0,
		Parent = parent,
	}, { corner(9), stroke(base:Lerp(Color3.new(1, 1, 1), 0.45), 1, 0.55) })
	new("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 205)),
		Rotation = 90,
		Parent = b,
	})
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.2) }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = base }):Play()
	end)
	b.MouseButton1Click:Connect(callback)
	return b
end

---------------------------------------------------------------------
-- Themes
---------------------------------------------------------------------
local THEMES = {
	{ name = "Neon", c = { bg = "060E26", side = "050B1E", panel = "0A163A", item = "102256", line = "1E4EA8", accent = "1C7CFF", accent2 = "00D4FF", text = "FFFFFF", sub = "96B0E2" } },
	{ name = "Midnight", c = { bg = "161820", side = "11131A", panel = "202330", item = "2C303F", line = "3A3F52", accent = "5E81FF", accent2 = "9662FF", text = "F0F2F9", sub = "929AAF" } },
	{ name = "Ocean", c = { bg = "0E1A24", side = "0A131B", panel = "15283A", item = "1E3A52", line = "2B5272", accent = "2DA8F0", accent2 = "28D9C0", text = "EAF6FF", sub = "88A9C2" } },
	{ name = "Forest", c = { bg = "121A15", side = "0D130F", panel = "1B2A21", item = "25392D", line = "36533F", accent = "2FB878", accent2 = "8FCB2A", text = "EAF7EF", sub = "8DB09C" } },
	{ name = "Sunset", c = { bg = "1F1416", side = "170E10", panel = "2D1B1F", item = "3B262B", line = "573640", accent = "F26A47", accent2 = "F2A93B", text = "FFF1EC", sub = "C79A92" } },
	{ name = "Rose", c = { bg = "1E1219", side = "160D13", panel = "2C1A25", item = "3B2433", line = "573449", accent = "F0488C", accent2 = "B46EF0", text = "FFEEF6", sub = "C795B1" } },
	{ name = "Cyber", c = { bg = "0A0A14", side = "06060D", panel = "13132A", item = "1C1C3D", line = "2E2E66", accent = "00C8D8", accent2 = "E025B8", text = "E8FBFF", sub = "7F8BC9" } },
	{ name = "Mono", c = { bg = "1A1A1A", side = "121212", panel = "252525", item = "303030", line = "444444", accent = "7C7C7C", accent2 = "AAAAAA", text = "FFFFFF", sub = "9A9A9A" } },
	{ name = "Light", c = { bg = "EEF1F6", side = "E0E5EE", panel = "FFFFFF", item = "E6EAF2", line = "C9D1E0", accent = "3B6EF5", accent2 = "8B5CF6", text = "1B2230", sub = "66708A" } },
	{ name = "Dracula", c = { bg = "1E1F29", side = "191A23", panel = "282A36", item = "343746", line = "44475A", accent = "A57FF0", accent2 = "F068B8", text = "F8F8F2", sub = "8A91B5" } },
	{ name = "Nord", c = { bg = "232831", side = "1D222A", panel = "2E3440", item = "3B4252", line = "4C566A", accent = "6FA9BC", accent2 = "7794B8", text = "ECEFF4", sub = "8F9BB3" } },
	{ name = "Lavender", c = { bg = "1A1726", side = "130F1D", panel = "251F38", item = "322A4B", line = "483E6B", accent = "9370F0", accent2 = "D67BEB", text = "F3EEFF", sub = "A59BC9" } },
	{ name = "Crimson", c = { bg = "1A1012", side = "130B0D", panel = "291619", item = "361F23", line = "54303A", accent = "D92D30", accent2 = "F0607E", text = "FFEFEF", sub = "BF8F94" } },
	{ name = "Gold", c = { bg = "1B1810", side = "14120B", panel = "292317", item = "372F1E", line = "524626", accent = "E8A800", accent2 = "F5D04A", text = "FFF8E1", sub = "B8AA7F" } },
	{ name = "Mint", c = { bg = "101A19", side = "0B1312", panel = "172826", item = "203735", line = "2E524F", accent = "20B8A4", accent2 = "6FE09A", text = "E8FFFB", sub = "86B5AE" } },
	{ name = "Coffee", c = { bg = "1C1512", side = "15100D", panel = "2A201B", item = "382C25", line = "52413A", accent = "B87A45", accent2 = "D9A872", text = "F7EBDD", sub = "B79F8C" } },
	{ name = "AMOLED", c = { bg = "000000", side = "000000", panel = "0E0E12", item = "18181F", line = "2A2A36", accent = "5E81FF", accent2 = "9662FF", text = "FFFFFF", sub = "8A8FA3" } },
	{ name = "Candy", c = { bg = "201826", side = "17101D", panel = "2E2238", item = "3C2D4A", line = "5A4570", accent = "F060B4", accent2 = "5EC8F0", text = "FFF0FA", sub = "C7A6D6" } },
	{ name = "Matrix", c = { bg = "050B07", side = "030805", panel = "0B1A10", item = "112A19", line = "1D4A2B", accent = "00C850", accent2 = "86D400", text = "D6FFE6", sub = "5FA877" } },
}

local function applyTheme(name)
	for _, t in THEMES do
		if t.name == name then
			for key, hex in t.c do
				C[key] = hexColor(hex)
			end
			return true
		end
	end
	return false
end

local prefs = {} -- { theme, scale } saved on the server for this admin
local current -- the live UI handle
local onVisibility -- set by the top bar button

---------------------------------------------------------------------
-- The whole UI lives in build() so it can be rebuilt when your level changes
---------------------------------------------------------------------
local function build(level, cfg, startOpen)
	local conns = {}
	local function track(c)
		table.insert(conns, c)
		return c
	end

	local gui = new("ScreenGui", {
		Name = "AdminPanelUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
		Parent = playerGui,
	})

	-- Everything lives inside `root`, which is scaled to fit the device (phones get a smaller UI).
	local root = new("Frame", {
		Name = "Root",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local rootScale = new("UIScale", { Scale = 1, Parent = root })
	local function updateRootScale()
		local vp = gui.AbsoluteSize
		if vp.X < 10 then
			vp = Vector2.new(1280, 720)
		end
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local base = math.min(vp.X / 1000, vp.Y / 640)
		local s = math.clamp(base, touch and 0.72 or 0.55, 1) * (prefs.scale or 1)
		rootScale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end

	-- Window -----------------------------------------------------------
	local WHITE = Color3.new(1, 1, 1)
	local HEADER_H = 80
	local main = new("Frame", {
		Name = "Main",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.96, 0.92),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Visible = false,
		Parent = root,
	}, {
		corner(18),
		new("UISizeConstraint", { MinSize = Vector2.new(300, 240), MaxSize = Vector2.new(1040, 660) }),
	})
	gradient(main, C.bg:Lerp(C.accent, 0.08), C.bg:Lerp(Color3.new(0, 0, 0), 0.25), 90)
	do
		local ms = stroke(C.accent2, 2, 0.05)
		ms.Parent = main
		new("UIGradient", { Color = ColorSequence.new(C.accent2, C.accent), Rotation = 35, Parent = ms })
	end
	local pop = new("UIScale", { Scale = 1, Parent = main })
	updateRootScale()
	track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateRootScale))

	-- Header (logo, title, close) --------------------------------------------
	local header = new("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER_H),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Parent = main,
	}, { corner(18) })
	gradient(header, C.panel:Lerp(C.accent, 0.16), C.side, 0)
	local headerFill = new("Frame", {
		Position = UDim2.new(0, 0, 1, -20),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Parent = header,
	})
	gradient(headerFill, C.panel:Lerp(C.accent, 0.16), C.side, 0)
	new("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = C.accent,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = header,
	})

	icon(header, ICONS.logo, 46, { Position = UDim2.new(0, 16, 0.5, -23) })
	local title = label(header, "", UDim2.new(1, -140, 1, 0), {
		Font = Enum.Font.GothamBlack,
		TextSize = 30,
		Color = C.text,
		Position = UDim2.new(0, 72, 0, 0),
		Wrap = false,
	})
	title.RichText = true
	title.Text = string.format('<i>ADMIN</i> <font color="#%s"><i>PANEL</i></font>', C.accent:ToHex())

	local closeBtn = button(header, "X", C.item, function()
		main.Visible = false
	end, { Size = UDim2.fromOffset(38, 38) })
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -16, 0.5, 0)
	closeBtn.TextSize = 16
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

	-- Content (new options go here) ---------------------------------------------
	local content = new("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 12, 0, HEADER_H + 12),
		Size = UDim2.new(1, -24, 1, -HEADER_H - 24),
		BackgroundTransparency = 1,
		Parent = main,
	})

	-- Tabs ----------------------------------------------------------------------
	-- A row of tabs at the top of `parent`, each with its own page below. Also used for tabs inside a tab.
	-- A page is built by its fill(page) when it is opened for the first time, so unopened tabs cost nothing.
	local function makeTabs(parent, height, color)
		local bar = new("Frame", {
			Name = "Tabs",
			Size = UDim2.new(1, 0, 0, height),
			BackgroundTransparency = 1,
			Parent = parent,
		}, {
			new("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local list = {} -- in order: { button, page, fill }

		local function show(index) -- a number or the name of the tab
			for i, t in list do
				if t.page.Name == tostring(index) .. "Page" then
					index = i
					break
				end
			end
			local fill = list[index].fill
			if fill then
				list[index].fill = nil
				fill(list[index].page)
			end
			for i, t in list do
				t.page.Visible = i == index
				t.button.BackgroundColor3 = i == index and color or C.panel
				t.button.TextColor3 = i == index and textOn(color) or C.sub
			end
		end

		local function add(name, fill)
			local index = #list + 1
			local tabBtn = new("TextButton", {
				Name = name,
				Text = name,
				AutoButtonColor = false,
				Font = Enum.Font.GothamBold,
				TextSize = 15,
				Size = UDim2.fromOffset(120, height),
				BorderSizePixel = 0,
				LayoutOrder = index,
				Parent = bar,
			}, {
				corner(10),
				stroke(C.accent, 1, 0.45),
				new("UIFlexItem", { FlexMode = Enum.UIFlexMode.Shrink }), -- narrower tabs on small screens
			})
			local page = new("Frame", {
				Name = name .. "Page",
				Position = UDim2.new(0, 0, 0, height + 10),
				Size = UDim2.new(1, 0, 1, -height - 10),
				BackgroundTransparency = 1,
				Parent = parent,
			})
			list[index] = { button = tabBtn, page = page, fill = fill }
			tabBtn.Activated:Connect(function()
				show(index)
			end)
			return page
		end

		return { add = add, show = show }
	end

	local mainTabs = makeTabs(content, 38, C.accent)
	local can = cfg.tabs -- { [tab] = true }, what this admin can use
	local function addTab(name, fill)
		if can[name] then
			mainTabs.add(name, fill)
		end
	end
	local mainPage = (can.Main or can.Skip) and mainTabs.add("Main") or nil
	-- Set while teams for a message are being ticked in the Games tab: { chosen = { [game id] = player names }, changed = function }
	local teamPick
	local serverTabs -- Players, Games and Create Game, inside the "Servers" tab
	local fillCreateGame
	local fillEvents
	local askFirst -- the question in the middle of the panel
	-- Bans: two tabs inside, Ban and Unban. The player does not have to be online. ----
	do
		local function inputBox(form, name, placeholder, y)
			return new("TextBox", {
				Name = name,
				PlaceholderText = placeholder,
				PlaceholderColor3 = C.sub,
				Text = "",
				TextColor3 = C.text,
				Font = Enum.Font.Gotham,
				TextSize = 16,
				ClearTextOnFocus = false,
				BackgroundColor3 = C.panel,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, 0, 0, 38),
				Parent = form,
			}, { corner(10), stroke(C.accent, 1, 0.45) })
		end

		-- A small box with a text next to it, a click anywhere on it runs onClick. Returns paint(on)
		local function tickBox(form, text, position, size, onClick)
			local cell = new("Frame", {
				Name = text,
				Position = position,
				Size = size,
				BackgroundTransparency = 1,
				Parent = form,
			})
			local tick = new("TextLabel", {
				Name = "Tick",
				Position = UDim2.new(0, 2, 0.5, -12),
				Size = UDim2.fromOffset(24, 24),
				BorderSizePixel = 0,
				Font = Enum.Font.GothamBold,
				TextSize = 18,
				TextColor3 = WHITE,
				Parent = cell,
			}, { corner(6), stroke(C.accent2, 1.5, 0.2) })
			label(cell, text, UDim2.new(1, -34, 1, 0), {
				Font = Enum.Font.GothamMedium,
				TextSize = 15,
				Color = C.text,
				Position = UDim2.fromOffset(34, 0),
				Wrap = false,
			})
			new("TextButton", {
				Name = "Hit",
				Text = "",
				AutoButtonColor = false,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 10,
				Parent = cell,
			}).Activated:Connect(onClick)
			local function paint(on)
				tick.Text = on and "✓" or ""
				tick.BackgroundColor3 = on and C.good or C.panel
			end
			paint(false)
			return paint
		end

		-- "Time" with ticks: Days, Months, Till unban. Only one can be ticked. Days and Months ask how many.
		-- onChange(needsAmount) runs after every choice. Returns get() -> unit, amount
		local function timePicker(form, y, onChange)
			label(form, "Time", UDim2.new(1, 0, 0, 18), {
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				Color = C.text,
				Position = UDim2.fromOffset(0, y),
			})
			local amountBox = inputBox(form, "Amount", "", y + 64)
			amountBox:GetPropertyChangedSignal("Text"):Connect(function()
				local digits = string.sub(string.gsub(amountBox.Text, "%D", ""), 1, 4)
				if digits ~= amountBox.Text then
					amountBox.Text = digits
				end
			end)

			local options = {
				{ unit = "days", text = "Days", ask = "How many days?" },
				{ unit = "months", text = "Months", ask = "How many months? (1 month = 30 days)" },
				{ unit = "forever", text = "Till unban" },
			}
			local chosen
			local function choose(option)
				chosen = option
				for _, o in options do
					o.paint(o == option)
				end
				amountBox.Visible = option.ask ~= nil
				amountBox.PlaceholderText = option.ask or ""
				onChange(option.ask ~= nil)
			end
			for i, o in options do
				o.paint = tickBox(form, o.text, UDim2.new((i - 1) / 3, 0, 0, y + 22), UDim2.new(1 / 3, -4, 0, 34), function()
					choose(o)
				end)
			end
			choose(options[3])
			return function()
				return chosen.unit, tonumber(amountBox.Text)
			end
		end

		local choosePlayers -- the window behind CHOOSE PLAYERS, see "Forms shared by Give" below
		-- getExtra() -> up to two more values for the server
		-- many: usernames with commas and CHOOSE PLAYERS. The server gets them one by one and checks each of them.
		local function nameForm(page, action, buttonText, buttonColor, withTime, getExtra, many)
			local form = new("Frame", {
				Name = "Form",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
				Size = UDim2.new(1, -8, 0, 270),
				BackgroundTransparency = 1,
				Parent = page,
			}, { new("UISizeConstraint", { MaxSize = Vector2.new(420, 270) }) })
			label(form, many and "Usernames, with a comma between them (max 10)" or "Player username (online or offline)", UDim2.new(1, 0, 0, 18), {
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				Color = C.text,
			})
			local nameBox = inputBox(form, "Username", many and "Username1, Username2" or "Username", 22)
			if many then
				nameBox.Size = UDim2.new(1, -158, 0, 38)
				nameBox.TextTruncate = Enum.TextTruncate.AtEnd
				button(form, "CHOOSE PLAYERS", C.accent, function()
					choosePlayers(nameBox.Text, function(names)
						nameBox.Text = names
					end)
				end, { Size = UDim2.fromOffset(150, 38), Position = UDim2.new(1, -150, 0, 22) }).TextSize = 15
			end
			local status
			-- Sends the action for every username. Returns the same as the remote: ok, success, message
			local function sendToAll(unit, amount)
				local names, seen = {}, {}
				for name in string.gmatch(nameBox.Text, "[^,%s]+") do
					if not seen[string.lower(name)] then
						seen[string.lower(name)] = true
						table.insert(names, name)
					end
				end
				if #names > 10 then
					return true, false, "Up to 10 players at once."
				elseif #names < 2 then
					return pcall(remote.InvokeServer, remote, action, names[1] or "", unit, amount)
				end
				local done, problems = 0, {}
				for i, name in names do
					status.Text = "Please wait... " .. i .. "/" .. #names
					local ok, success, message = pcall(remote.InvokeServer, remote, action, name, unit, amount)
					if ok and success then
						done += 1
					else
						table.insert(problems, ok and tostring(message) or name .. ": request failed.")
					end
					task.wait(0.1) -- the server refuses requests that come too fast
				end
				local text = "Done for " .. done .. " of " .. #names .. " players."
				if #problems > 0 then
					text ..= " " .. problems[1] .. (#problems > 1 and " (+" .. #problems - 1 .. " more)" or "")
				end
				return true, #problems == 0, text
			end
			status = label(form, "", UDim2.new(1, 0, 0, many and 60 or 40), {
				TextSize = 15,
				Font = Enum.Font.GothamMedium,
				Align = Enum.TextXAlignment.Center,
			})
			local getTime = getExtra
			local busy = false
			local sendBtn = button(form, buttonText, buttonColor, function()
				if busy then
					return
				end
				busy = true
				status.TextColor3 = C.sub
				status.Text = "Please wait..."
				local unit, amount
				if getTime then
					unit, amount = getTime()
				end
				local ok, success, message
				if many then
					ok, success, message = sendToAll(unit, amount)
				else
					ok, success, message = pcall(remote.InvokeServer, remote, action, nameBox.Text, unit, amount)
				end
				status.TextColor3 = ok and success and C.good or C.danger
				status.Text = ok and tostring(message) or "Request failed. Try again."
				busy = false
			end, { Size = UDim2.new(1, 0, 0, 40) })
			sendBtn.TextSize = 16
			local function placeButton(y)
				sendBtn.Position = UDim2.fromOffset(0, y)
				status.Position = UDim2.fromOffset(0, y + 44)
			end
			if withTime then
				getTime = timePicker(form, 70, function(needsAmount)
					placeButton(needsAmount and 182 or 136)
				end)
			else
				placeButton(72)
			end
			return form, placeButton
		end

		addTab("Bans", function(page)
			local banTabs = makeTabs(page, 34, C.accent2)
			banTabs.add("Ban", function(banPage)
				nameForm(banPage, "ban", "BAN", C.danger, true)
			end)
			banTabs.add("Unban", function(unbanPage)
				nameForm(unbanPage, "unban", "UNBAN", C.good, false)
			end)
			banTabs.show(1)
		end)

		-- Admin: the username at the top left, the button under it. "Role" opens a box for the name and the ticks on the right. ----
		if level >= 3 then
			local function giveForm(page)
				local withRole = false
				local ticked = {} -- { [tab] = true }
				local roleBox
				local form, placeButton = nameForm(page, "giveadmin", "GIVE ADMIN", C.good, false, function()
					if not withRole then
						return nil
					end
					local list = {}
					for _, name in TABS do
						if ticked[name] then
							table.insert(list, name)
						end
					end
					return roleBox.Text, list
				end, true)
				form.AnchorPoint = Vector2.zero
				form.Position = UDim2.fromOffset(4, 8)
				form.Size = UDim2.new(0.5, -12, 0, 270)

				roleBox = inputBox(form, "RoleName", "Role name, for example Moderator", 110)
				roleBox:GetPropertyChangedSignal("Text"):Connect(function()
					local length = utf8.len(roleBox.Text) or 0
					if length > ROLE_LENGTH then
						roleBox.Text = string.sub(roleBox.Text, 1, utf8.offset(roleBox.Text, ROLE_LENGTH + 1) - 1)
					end
				end)
				local rights = new("Frame", {
					Name = "Rights",
					Position = UDim2.new(0.5, 4, 0, 8),
					Size = UDim2.new(0.5, -8, 0, 270),
					BackgroundTransparency = 1,
					Parent = page,
				})
				label(rights, "What can they use?", UDim2.new(1, 0, 0, 18), {
					Font = Enum.Font.GothamBold,
					TextSize = 14,
					Color = C.text,
				})
				for i, name in TABS do
					local paint
					paint = tickBox(
						rights,
						name,
						UDim2.new((i - 1) % 2 / 2, 0, 0, 22 + (i - 1) // 2 * 38),
						UDim2.new(0.5, -4, 0, 34),
						function()
							ticked[name] = not ticked[name] or nil
							paint(ticked[name])
						end
					)
				end
				label(rights, "No ticks = only the text above their head, no panel.", UDim2.new(1, 0, 0, 36), {
					TextSize = 14,
					Position = UDim2.fromOffset(0, 24 + math.ceil(#TABS / 2) * 38),
				})

				local paintRole
				local function setRole(on)
					withRole = on
					paintRole(on)
					roleBox.Visible = on
					rights.Visible = on
					placeButton(on and 160 or 114)
				end
				paintRole = tickBox(form, "Role", UDim2.fromOffset(0, 70), UDim2.new(1, 0, 0, 34), function()
					setRole(not withRole)
				end)
				setRole(false)
			end
			mainTabs.add("Admin", function(page)
				local adminTabs = makeTabs(page, 34, C.accent2)
				adminTabs.add("Give", giveForm)
				adminTabs.add("Take", function(takePage)
					local form = nameForm(takePage, "takeadmin", "TAKE EVERYTHING", C.danger, false)
					form.AnchorPoint = Vector2.zero
					form.Position = UDim2.fromOffset(4, 8)
					form.Size = UDim2.new(0.5, -12, 0, 270)
				end)
				adminTabs.show(1)
			end)
		end

		-- Forms shared by Give, Messages and Voting. ----
		local function newForm(formPage, height)
			return new("Frame", {
				Name = "Form",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
				Size = UDim2.new(1, -8, 0, height),
				BackgroundTransparency = 1,
				Parent = formPage,
			}, { new("UISizeConstraint", { MaxSize = Vector2.new(520, height) }) })
		end
		local function heading(form, text, top)
			return label(form, text, UDim2.new(1, 0, 0, 18), {
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				Color = C.text,
				Position = UDim2.fromOffset(0, top),
			})
		end
		local function limitText(box, max, onChange)
			box:GetPropertyChangedSignal("Text"):Connect(function()
				local length = utf8.len(box.Text) or 0
				if length > max then
					box.Text = string.sub(box.Text, 1, utf8.offset(box.Text, max + 1) - 1)
					return -- runs again with the shorter text
				end
				if onChange then
					onChange(length)
				end
			end)
		end
		-- CHOOSE PLAYERS: a window with ticks over the whole panel. First the players of this server, then of the other games.
		-- text = the usernames typed so far, they start ticked. DONE calls onDone(usernames with commas, the same as a list).
		-- max = how many can be ticked, 10 without it (same in AdminService)
		function choosePlayers(text, onDone, max)
			local MAX_PLAYERS = max or 10
			local chosen = {} -- usernames, in the order they were ticked
			for name in string.gmatch(text, "[^,%s]+") do
				table.insert(chosen, name)
			end
			local function find(name)
				for i, other in chosen do
					if string.lower(other) == string.lower(name) then
						return i
					end
				end
				return nil
			end

			local cover = new("TextButton", { -- a button, so clicks don't go through to the panel
				Name = "ChoosePlayers",
				Text = "",
				AutoButtonColor = false,
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.4,
				BorderSizePixel = 0,
				ZIndex = 50,
				Parent = main,
			}, { corner(18) })
			local box = new("Frame", {
				Name = "Box",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -40, 1, -40),
				BackgroundColor3 = C.bg,
				BorderSizePixel = 0,
				Parent = cover,
			}, { corner(16), stroke(C.accent2, 2, 0.05), new("UISizeConstraint", { MaxSize = Vector2.new(620, 620) }) })
			local title = label(box, "", UDim2.new(1, -290, 0, 38), {
				Font = Enum.Font.GothamBold,
				TextSize = 17,
				Color = C.text,
				Position = UDim2.fromOffset(18, 14),
			})
			local function paintTitle(full)
				title.Text = full and "Up to " .. MAX_PLAYERS .. (MAX_PLAYERS == 1 and " player" or " players") .. " at once."
					or "Choose the players: " .. #chosen .. (max and "/" .. max or "")
				title.TextColor3 = full and C.warn or C.text
			end
			paintTitle()
			button(box, "DONE", C.good, function()
				cover:Destroy()
				onDone(table.concat(chosen, ", "), chosen)
			end, { Size = UDim2.fromOffset(120, 38), Position = UDim2.new(1, -264, 0, 14) }).TextSize = 15
			button(box, "CANCEL", C.item, function()
				cover:Destroy()
			end, { Size = UDim2.fromOffset(120, 38), Position = UDim2.new(1, -136, 0, 14) }).TextSize = 15
			local list = new("ScrollingFrame", {
				Name = "List",
				Position = UDim2.fromOffset(16, 112),
				Size = UDim2.new(1, -32, 1, -128),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 6,
				ScrollBarImageColor3 = C.accent,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				Parent = box,
			}, {
				new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
				new("UIPadding", {
					PaddingTop = UDim.new(0, 2),
					PaddingBottom = UDim.new(0, 2),
					PaddingLeft = UDim.new(0, 2),
					PaddingRight = UDim.new(0, 12),
				}),
			})

			-- Search: shows only the players whose username or display name starts with the typed letters.
			local searchBox = inputBox(box, "Search", "Search: type the first letters", 64)
			searchBox.Position = UDim2.fromOffset(16, 64)
			searchBox.Size = UDim2.new(1, -32, 0, 38)
			local nobody = label(box, "No players found.", UDim2.new(1, -32, 0, 40), {
				TextSize = 15,
				Align = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(16, 120),
			})
			local order, shown = 0, {} -- shown: [username] = { row, username and display name in small letters }
			local function filter()
				local typed = string.lower(string.gsub(searchBox.Text, "[%s@]", ""))
				local any = false
				for _, item in shown do
					local fits = string.sub(item.name, 1, #typed) == typed or string.sub(item.displayName, 1, #typed) == typed
					item.row.Visible = fits
					any = any or fits
				end
				nobody.Visible = not any
			end
			searchBox:GetPropertyChangedSignal("Text"):Connect(filter)
			local function addRow(name, displayName, place)
				if shown[name] then
					return
				end
				order += 1
				local row = new("TextButton", {
					Name = name,
					Text = "",
					AutoButtonColor = false,
					Size = UDim2.new(1, 0, 0, 40),
					BackgroundColor3 = C.panel,
					BorderSizePixel = 0,
					LayoutOrder = order,
					Parent = list,
				}, { corner(10), stroke(C.accent, 1, 0.45) })
				shown[name] = {
					row = row,
					name = string.lower(name),
					displayName = string.lower(string.gsub(displayName, "%s", "")),
				}
				local tick = new("TextLabel", {
					Name = "Tick",
					Position = UDim2.fromOffset(10, 8),
					Size = UDim2.fromOffset(24, 24),
					BorderSizePixel = 0,
					Font = Enum.Font.GothamBold,
					TextSize = 18,
					TextColor3 = WHITE,
					Parent = row,
				}, { corner(6), stroke(C.accent2, 1.5, 0.2) })
				label(row, displayName == name and name or displayName .. " (@" .. name .. ")", UDim2.new(1, -176, 1, 0), {
					Font = Enum.Font.GothamBold,
					TextSize = 16,
					Color = C.text,
					Position = UDim2.fromOffset(46, 0),
					Wrap = false,
					Truncate = Enum.TextTruncate.AtEnd,
				})
				label(row, place, UDim2.new(0, 110, 1, 0), {
					TextSize = 14,
					Align = Enum.TextXAlignment.Right,
					Position = UDim2.new(1, -124, 0, 0),
					Wrap = false,
				})
				local function paintTick()
					local on = find(name) ~= nil
					tick.Text = on and "✓" or ""
					tick.BackgroundColor3 = on and C.good or C.bg
				end
				paintTick()
				row.MouseEnter:Connect(function()
					row.BackgroundColor3 = C.item
				end)
				row.MouseLeave:Connect(function()
					row.BackgroundColor3 = C.panel
				end)
				row.Activated:Connect(function()
					local at = find(name)
					if at then
						table.remove(chosen, at)
					elseif #chosen >= MAX_PLAYERS then
						paintTitle(true)
						return
					else
						table.insert(chosen, name)
					end
					paintTick()
					paintTitle()
				end)
			end

			local here = Players:GetPlayers()
			table.sort(here, function(a, b)
				return string.lower(a.Name) < string.lower(b.Name)
			end)
			for _, p in here do
				addRow(p.Name, p.DisplayName, p == player and "You" or "This server")
			end
			filter()
			if can.Games then -- the other games are known only to admins with the Games tab
				task.spawn(function()
					local ok, success, data = pcall(remote.InvokeServer, remote, "games")
					if not (ok and success and type(data) == "table" and cover.Parent) then
						return
					end
					for i, info in data.games do -- the same numbers as in the Games tab
						for _, name in info.here and {} or info.names do
							addRow(name, name, "Game " .. i)
						end
					end
					filter() -- something may be typed already
				end)
			end
		end

		-- Usernames, or whole teams ticked in the Games tab. The first 60 pixels of the form.
		-- tab: where DONE in the Games tab goes back to. withPlayers: also CHOOSE PLAYERS, which fills in the usernames.
		-- Returns get() -> usernames with commas, or a list of game ids
		local function targetPicker(form, tab, text, withPlayers)
			local right = withPlayers and 158 or 0 -- room for CHOOSE PLAYERS
			local NAMES_TITLE = text or "Player usernames, with a comma between them (max 10)"
			local teams = {} -- { [game id] = player names }. Used instead of the usernames.
			local title = heading(form, NAMES_TITLE, 0)
			local nameBox = inputBox(form, "Usernames", "Username1, Username2", 22)
			nameBox.Size = UDim2.new(1, (can.Games and -158 or 0) - right, 0, 38)
			nameBox.TextTruncate = Enum.TextTruncate.AtEnd
			local teamNames = label(form, "", UDim2.new(1, -232 - right, 0, 38), {
				Font = Enum.Font.GothamMedium,
				TextSize = 15,
				Color = C.accent2,
				Position = UDim2.fromOffset(0, 22),
				Wrap = false,
				Truncate = Enum.TextTruncate.AtEnd,
			})
			local clear
			local function changed()
				local count, names = 0, {}
				for _, list in teams do
					count += 1
					table.move(list, 1, #list, #names + 1, names)
				end
				title.Text = count > 0 and "Teams: " .. count .. "    Players: " .. #names or NAMES_TITLE
				teamNames.Text = table.concat(names, ", ")
				teamNames.Visible = count > 0
				clear.Visible = count > 0
				nameBox.Visible = count == 0
			end
			local chooseTeams = button(form, "CHOOSE TEAMS", C.accent, function()
				teamPick = { chosen = teams, changed = changed, tab = tab }
				mainTabs.show("Servers")
				serverTabs.show("Games")
			end, { Size = UDim2.fromOffset(150, 38), Position = UDim2.new(1, -150 - right, 0, 22) })
			chooseTeams.TextSize = 15
			chooseTeams.Visible = can.Games == true -- the teams are picked in the Games tab
			clear = button(form, "CLEAR", C.item, function()
				table.clear(teams)
				changed()
			end, { Size = UDim2.fromOffset(66, 38), Position = UDim2.new(1, -224 - right, 0, 22) })
			if withPlayers then
				button(form, "CHOOSE PLAYERS", C.accent, function()
					choosePlayers(nameBox.Text, function(names)
						nameBox.Text = names
						table.clear(teams) -- the players count now, not the teams
						changed()
					end)
				end, { Size = UDim2.fromOffset(150, 38), Position = UDim2.new(1, -150, 0, 22) }).TextSize = 15
			end
			changed()
			return function()
				if not next(teams) then
					return nameBox.Text
				end
				local ids = {}
				for id in teams do
					table.insert(ids, id)
				end
				return ids
			end
		end

		-- Give: for chosen players (or teams) or for everyone. Who gets it is at the top, below it a row per item. ----
		-- One level: a click gives it. More levels: a click shows them next to it (built only then). Teeth: a box for the number.
		local function giveForm(page, withNames)
			local form = new("Frame", {
				Name = "Form",
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.new(0.7, -12, 0, withNames and 60 or 38),
				BackgroundTransparency = 1,
				Parent = page,
			})
			local getTarget = withNames and targetPicker(form, "Give", "Usernames, with a comma between them (empty = you)", true)
			if not withNames then
				heading(form, "Everyone in the game, on all servers", 10)
			end
			local top = withNames and 74 or 50 -- where the items start
			local status = label(page, "", UDim2.new(0.3, -12, 0, top - 8), {
				TextSize = 14,
				Font = Enum.Font.GothamMedium,
				Position = UDim2.new(0.7, 4, 0, 4),
			})
			local list = new("ScrollingFrame", {
				Name = "Items",
				Position = UDim2.fromOffset(0, top),
				Size = UDim2.new(1, 0, 1, -top),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 6,
				ScrollBarImageColor3 = C.accent,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				Parent = page,
			}, {
				new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
				new("UIPadding", {
					PaddingTop = UDim.new(0, 2),
					PaddingBottom = UDim.new(0, 2),
					PaddingLeft = UDim.new(0, 4),
					PaddingRight = UDim.new(0, 12),
				}),
			})
			local busy = false
			local function give(action, value)
				if busy then
					return
				end
				busy = true
				status.TextColor3 = C.sub
				status.Text = "Please wait..."
				local target = true -- everyone
				if getTarget then
					target = getTarget()
				end
				local ok, success, message = pcall(remote.InvokeServer, remote, action, target, value)
				status.TextColor3 = ok and success and C.good or C.danger
				status.Text = ok and tostring(message) or "Request failed. Try again."
				busy = false
			end

			local strip -- the levels that are open now, only one row at a time
			for i, item in cfg.items or {} do
				local row = new("Frame", {
					Name = "Row",
					Size = UDim2.new(1, 0, 0, 48),
					BackgroundTransparency = 1,
					LayoutOrder = i,
					Parent = list,
				})
				local many = item.teeth or #item.levels > 1
				button(row, item.text .. (many and "  ›" or ""), C.item, function()
					local wasOpen = strip and strip.Parent == row
					if strip then
						strip:Destroy()
						strip = nil
					end
					if not many then
						give("giveitem", item.levels[1].id)
					elseif not wasOpen then
						strip = new("Frame", {
							Name = "Levels",
							Position = UDim2.fromOffset(268, 0),
							Size = UDim2.new(1, -268, 1, 0),
							BackgroundTransparency = 1,
							Parent = row,
						}, {
							new("UIListLayout", {
								FillDirection = Enum.FillDirection.Horizontal,
								Padding = UDim.new(0, 8),
								SortOrder = Enum.SortOrder.LayoutOrder,
							}),
						})
						if item.teeth then
							local amountBox = inputBox(strip, "Amount", "How many?", 0)
							amountBox.Size = UDim2.fromOffset(180, 48)
							amountBox.TextSize = 18
							amountBox.LayoutOrder = 1
							amountBox:GetPropertyChangedSignal("Text"):Connect(function()
								local digits = string.sub(string.gsub(amountBox.Text, "%D", ""), 1, 12) -- same in AdminService
								if amountBox.Text ~= digits then
									amountBox.Text = digits
								end
							end)
							button(strip, "GIVE", C.good, function()
								give("giveteeth", amountBox.Text)
							end, { Size = UDim2.fromOffset(90, 48), LayoutOrder = 2 }).TextSize = 16
							amountBox:CaptureFocus() -- type right away
						end
						for _, l in item.levels do
							button(strip, tostring(l.level), C.accent, function()
								give("giveitem", l.id)
							end, { Size = UDim2.fromOffset(48, 48), LayoutOrder = l.level }).TextSize = 18
						end
					end
				end, { Size = UDim2.new(0, 260, 1, 0) }).TextSize = 16
			end
		end
		addTab("Give", function(page)
			local giveTabs = makeTabs(page, 34, C.accent2)
			giveTabs.add("Some Players", function(somePage)
				giveForm(somePage, true)
			end)
			giveTabs.add("Everyone", function(allPage)
				giveForm(allPage, false)
			end)
			giveTabs.show(1)
		end)

		-- Create Game: how many players and their usernames. The server finds them and takes them to a new game. ----
		function fillCreateGame(page)
			local MAX_PLAYERS = 5000 -- same in AdminService
			local NAME_LENGTH = 20
			local ROW, HEAD = 36, 30
			local SIDE = 158 -- room for CHOOSE PLAYERS next to the table
			local LINE = C.accent:Lerp(C.panel, 0.55)
			local form = newForm(page, 0)
			form.Size = UDim2.new(1, -8, 1, -12)
			form:FindFirstChildOfClass("UISizeConstraint").MaxSize = Vector2.new(520 + SIDE, math.huge)
			new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = form })

			local top = new("Frame", {
				Name = "Top",
				Size = UDim2.new(1, 0, 0, 60),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				Parent = form,
			})
			heading(top, "How many players?", 0)
			local amountBox = inputBox(top, "Amount", "For example 10", 22)
			amountBox.Size = UDim2.fromOffset(180, 38)
			local info = label(top, "", UDim2.new(1, -196, 0, 38), { TextSize = 15, Position = UDim2.fromOffset(196, 22) })

			-- The table: as many rows as players. It shows up when the number is typed.
			-- Only the rows on the screen exist, so 5000 of them don't lag. The usernames are kept in `names`.
			local amount = 0
			local names = {} -- [row number] = username
			local grid = new("Frame", {
				Name = "Table",
				BackgroundColor3 = LINE, -- seen between the cells as the lines of the table
				BorderSizePixel = 0,
				LayoutOrder = 2,
				Parent = form,
			}, { stroke(LINE, 1, 0), new("UIFlexItem", { FlexMode = Enum.UIFlexMode.Shrink }) })
			local function headCell(text, x, width)
				return label(new("Frame", {
					Position = UDim2.fromOffset(x, 0),
					Size = UDim2.new(width, width > 0 and -x or 47, 0, HEAD - 1),
					BackgroundColor3 = C.item,
					BorderSizePixel = 0,
					Parent = grid,
				}), text, UDim2.new(1, -20, 1, 0), {
					Font = Enum.Font.GothamBold,
					TextSize = 14,
					Color = C.text,
					Position = UDim2.fromOffset(10, 0),
				})
			end
			headCell("#", 0, 0).TextXAlignment = Enum.TextXAlignment.Center
			headCell("Username", 48, 1)
			local counter = headCell("", 48, 1)
			counter.TextXAlignment = Enum.TextXAlignment.Right
			counter.Parent.BackgroundTransparency = 1
			local list = new("ScrollingFrame", {
				Name = "Rows",
				Position = UDim2.fromOffset(0, HEAD),
				Size = UDim2.new(1, 0, 1, -HEAD),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 6,
				ScrollBarImageColor3 = C.accent,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				CanvasSize = UDim2.new(),
				Parent = grid,
			})

			local rows, spare = {}, {} -- rows[number] = { frame, box, digit, index }
			local focus

			local function refresh()
				local count = 0
				for i in names do
					if i <= amount then
						count += 1
					end
				end
				counter.Text = count .. "/" .. amount
			end
			-- A comma, a space, Tab or a pasted list goes on to the next rows.
			local function onText(row)
				local i, text = row.index, row.box.Text
				if not i or text == (names[i] or "") then
					return
				end
				if string.find(text, "[,;%s]") then
					local words = {}
					for word in string.gmatch(text, "[^,;%s]+") do
						word = string.sub(string.gsub(word, "[^%w_]", ""), 1, NAME_LENGTH)
						if word ~= "" then
							table.insert(words, word)
						end
					end
					names[i] = words[1]
					for k = 2, math.min(#words, amount - i + 1) do
						names[i + k - 1] = words[k]
					end
					for index, r in rows do
						r.box.Text = names[index] or ""
					end
					focus(#words > 1 and i + #words - 1 or i + 1)
				else
					local name = string.sub(string.gsub(text, "[^%w_]", ""), 1, NAME_LENGTH)
					names[i] = name ~= "" and name or nil
					if name ~= text then
						row.box.Text = name
					end
				end
				refresh()
			end
			local function makeRow()
				local row = {}
				row.frame = new("Frame", {
					Name = "Row",
					Size = UDim2.new(1, 0, 0, ROW),
					BackgroundTransparency = 1,
					Parent = list,
				})
				row.digit = new("TextLabel", {
					Name = "Number",
					Size = UDim2.new(0, 47, 1, -1),
					BackgroundColor3 = C.item,
					BorderSizePixel = 0,
					Font = Enum.Font.GothamMedium,
					TextSize = 14,
					TextColor3 = C.sub,
					Parent = row.frame,
				})
				row.box = new("TextBox", {
					Name = "Username",
					Position = UDim2.fromOffset(48, 0),
					Size = UDim2.new(1, -48, 1, -1),
					BackgroundColor3 = C.panel,
					BorderSizePixel = 0,
					Font = Enum.Font.Gotham,
					TextSize = 16,
					TextColor3 = C.text,
					TextXAlignment = Enum.TextXAlignment.Left,
					PlaceholderText = "",
					Text = "",
					ClearTextOnFocus = false,
					Parent = row.frame,
				}, { new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
				row.box:GetPropertyChangedSignal("Text"):Connect(function()
					onText(row)
				end)
				row.box.Focused:Connect(function()
					row.box.BackgroundColor3 = C.item
				end)
				row.box.FocusLost:Connect(function(enter)
					row.box.BackgroundColor3 = C.panel
					local i = row.index
					if enter and i then
						task.defer(focus, i + 1)
					end
				end)
				return row
			end

			-- Pixels on the screen for one pixel here (the panel is smaller on phones)
			local function zoom()
				return amount > 0 and list.AbsoluteCanvasSize.Y > 0 and list.AbsoluteCanvasSize.Y / (amount * ROW) or 1
			end
			local function render()
				local size = ROW * zoom()
				local first = math.max(1, math.floor(list.CanvasPosition.Y / size) - 1)
				local last = math.min(amount, math.ceil((list.CanvasPosition.Y + list.AbsoluteWindowSize.Y) / size) + 2)
				for i, row in table.clone(rows) do
					if (i < first or i > last) and (i > amount or not row.box:IsFocused()) then
						rows[i] = nil
						row.index = nil
						row.frame.Visible = false
						table.insert(spare, row)
					end
				end
				for i = first, last do
					if not rows[i] then
						local row = table.remove(spare) or makeRow()
						rows[i] = row
						row.index = i
						row.digit.Text = tostring(i)
						row.box.Text = names[i] or ""
						row.frame.Position = UDim2.fromOffset(0, (i - 1) * ROW)
						row.frame.Visible = true
					end
				end
			end
			function focus(i)
				if i < 1 or i > amount then
					return
				end
				local size = ROW * zoom()
				local y, window = list.CanvasPosition.Y, list.AbsoluteWindowSize.Y
				if (i - 1) * size < y then
					y = (i - 1) * size
				elseif i * size > y + window then
					y = i * size - window
				end
				list.CanvasPosition = Vector2.new(0, y)
				render()
				if rows[i] then
					rows[i].box:CaptureFocus()
				end
			end
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(render)
			list:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(render)
			list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(render)

			-- CHOOSE PLAYERS writes the ticked players into the table. Those who are in it already keep their rows,
			-- the unticked ones go out and the new ones take the first empty rows.
			button(grid, "CHOOSE PLAYERS", C.accent, function()
				local typed, seen = {}, {}
				for i = 1, amount do
					local key = names[i] and string.lower(names[i])
					if key and not seen[key] then
						seen[key] = true
						table.insert(typed, names[i])
					end
				end
				choosePlayers(table.concat(typed, ","), function(_, chosen)
					local left = {} -- [username in small letters] = true: ticked and not in a row yet
					for _, name in chosen do
						left[string.lower(name)] = true
					end
					for i = 1, amount do
						local key = names[i] and string.lower(names[i])
						if key and left[key] then
							left[key] = nil
						else
							names[i] = nil
						end
					end
					local i = 1
					for _, name in chosen do
						if left[string.lower(name)] then
							while names[i] do
								i += 1
							end
							names[i] = name
						end
					end
					for index, row in rows do
						row.box.Text = names[index] or ""
					end
					refresh()
				end, amount)
			end, { Size = UDim2.fromOffset(SIDE - 8, 38), Position = UDim2.new(1, 8, 0, 0) }).TextSize = 15

			local status = label(form, "", UDim2.new(1, -SIDE, 0, 42), {
				TextSize = 15,
				Font = Enum.Font.GothamMedium,
				Align = Enum.TextXAlignment.Center,
				LayoutOrder = 4,
			})
			local busy = false
			local createBtn = button(form, "CREATE GAME", C.good, function()
				if busy then
					return
				end
				busy = true
				local typed = {}
				for i = 1, amount do
					if names[i] then
						table.insert(typed, names[i])
					end
				end
				status.TextColor3 = C.sub
				status.Text = "Looking for the players..."
				local ok, success, message = pcall(remote.InvokeServer, remote, "creategame", tostring(amount), table.concat(typed, ","))
				status.TextColor3 = ok and success and C.good or C.danger
				status.Text = ok and tostring(message) or "Request failed. Try again."
				if ok and success then -- so the same players are not taken twice by accident
					table.clear(names)
					for _, row in rows do
						row.box.Text = ""
					end
					refresh()
				end
				busy = false
			end, { Size = UDim2.new(1, -SIDE, 0, 40), LayoutOrder = 3 })
			createBtn.TextSize = 16

			local function setAmount(number)
				amount = number
				grid.Visible = amount > 0
				createBtn.Visible = amount > 0
				grid.Size = UDim2.new(1, -SIDE, 0, HEAD + amount * ROW)
				list.CanvasSize = UDim2.fromOffset(0, amount * ROW)
				local games = math.ceil(amount / cfg.gameSize)
				info.Text = amount == 0 and "Type the number and a table for the usernames appears."
					or games > 1 and games .. " games, up to " .. cfg.gameSize .. " players in each"
					or "1 game, up to " .. cfg.gameSize .. " players"
				refresh()
				render()
			end
			amountBox:GetPropertyChangedSignal("Text"):Connect(function()
				local digits = string.sub(string.gsub(amountBox.Text, "%D", ""), 1, 4)
				if digits ~= "" and tonumber(digits) > MAX_PLAYERS then
					digits = tostring(MAX_PLAYERS)
				end
				if digits ~= amountBox.Text then
					amountBox.Text = digits
				end
				setAmount(tonumber(digits) or 0)
			end)
			amountBox.FocusLost:Connect(function(enter)
				if enter then
					task.defer(focus, 1)
				end
			end)
			setAmount(0)
		end

		-- Messages: a text on the players' screens, for chosen players (or teams) or for everyone. ----
		addTab("Messages", function(page)
			local MAX_LENGTH = 200 -- same in AdminService
			local function messageForm(formPage, action, buttonText, withNames)
				local y = withNames and 70 or 0 -- where the message starts
				local form = newForm(formPage, y + 220)
				local getTarget = withNames and targetPicker(form, "Messages", nil, true)
				heading(form, "Message", y)
				local counter = label(form, "0/" .. MAX_LENGTH, UDim2.new(1, 0, 0, 18), {
					TextSize = 13,
					Align = Enum.TextXAlignment.Right,
					Position = UDim2.fromOffset(0, y),
				})
				local textBox = inputBox(form, "Message", "Type your message here", y + 22)
				textBox.Size = UDim2.new(1, 0, 0, 90)
				textBox.MultiLine = true
				textBox.TextWrapped = true
				textBox.TextXAlignment = Enum.TextXAlignment.Left
				textBox.TextYAlignment = Enum.TextYAlignment.Top
				new("UIPadding", {
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 8),
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					Parent = textBox,
				})
				limitText(textBox, MAX_LENGTH, function(length)
					counter.Text = length .. "/" .. MAX_LENGTH
				end)
				local status = label(form, "", UDim2.new(1, 0, 0, 40), {
					TextSize = 15,
					Font = Enum.Font.GothamMedium,
					Align = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(0, y + 172),
				})
				local busy = false
				button(form, buttonText, C.good, function()
					if busy then
						return
					end
					busy = true
					status.TextColor3 = C.sub
					status.Text = "Please wait..."
					local target = getTarget and getTarget()
					local sendAction = type(target) == "table" and "msggames" or action
					local ok, success, message = pcall(remote.InvokeServer, remote, sendAction, textBox.Text, target)
					status.TextColor3 = ok and success and C.good or C.danger
					status.Text = ok and tostring(message) or "Request failed. Try again."
					if ok and success then
						textBox.Text = "" -- so the same message is not sent twice by accident
					end
					busy = false
				end, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, y + 126) }).TextSize = 16
			end

			local messageTabs = makeTabs(page, 34, C.accent2)
			messageTabs.add("Some Players", function(somePage)
				messageForm(somePage, "msgsome", "SEND TO THESE PLAYERS", true)
			end)
			messageTabs.add("Everyone", function(allPage)
				messageForm(allPage, "msgall", "SEND TO EVERYONE", false)
			end)
			messageTabs.show(1)
		end)

		-- Voting: a question with 2-4 answers, for chosen players (or teams) or for everyone. ----
		addTab("Voting", function(page)
			local QUESTION_LENGTH, ANSWER_LENGTH = 100, 30 -- same in AdminService
			local followed = 0 -- only the newest voting updates its form
			local function voteForm(formPage, buttonText, withNames)
				local y = withNames and 70 or 0 -- where the question starts
				local form = newForm(formPage, y + 290)
				local getTarget = withNames and targetPicker(form, "Voting")
				heading(form, "Question", y)
				local questionBox = inputBox(form, "Question", "What do you want to ask?", y + 22)
				limitText(questionBox, QUESTION_LENGTH)
				heading(form, "Answers (2 to 4)", y + 68)
				local answerBoxes = {}
				for i = 1, 4 do
					local right = i % 2 == 0
					local box = inputBox(form, "Answer" .. i, "Answer " .. i .. (i > 2 and " (optional)" or ""), 0)
					box.Position = UDim2.new(right and 0.5 or 0, right and 4 or 0, 0, y + 90 + (i > 2 and 46 or 0))
					box.Size = UDim2.new(0.5, -4, 0, 38)
					limitText(box, ANSWER_LENGTH)
					answerBoxes[i] = box
				end

				local seconds
				local timeButtons = {}
				local function chooseTime(value)
					seconds = value
					for s, b in timeButtons do
						b.BackgroundColor3 = s == value and C.accent or C.panel
						b.TextColor3 = s == value and textOn(C.accent) or C.sub
					end
				end
				for i, s in { 15, 30, 60 } do
					local b = new("TextButton", {
						Name = "Time" .. s,
						Text = s .. " s",
						AutoButtonColor = false,
						Font = Enum.Font.GothamBold,
						TextSize = 15,
						BorderSizePixel = 0,
						Position = UDim2.fromOffset((i - 1) * 58, y + 184),
						Size = UDim2.fromOffset(52, 40),
						Parent = form,
					}, { corner(9), stroke(C.accent, 1, 0.45) })
					timeButtons[s] = b
					b.Activated:Connect(function()
						chooseTime(s)
					end)
				end
				chooseTime(30)

				local status = label(form, "", UDim2.new(1, 0, 0, 56), {
					TextSize = 15,
					Font = Enum.Font.GothamMedium,
					Align = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(0, y + 230),
				})
				-- the votes, live, until the end result
				local function follow()
					followed += 1
					local this = followed
					for _ = 1, 40 do
						task.wait(3)
						if this ~= followed or not gui.Parent then
							return
						end
						local ok, success, data = pcall(remote.InvokeServer, remote, "votestatus")
						if this ~= followed then
							return
						end
						if ok and success and type(data) == "table" then
							local parts = {}
							for i, answer in data.answers do
								table.insert(parts, answer .. ": " .. (data.counts[i] or 0))
							end
							status.TextColor3 = data.done and C.good or C.text
							status.Text = (data.done and "Result:  " or data.left > 0 and data.left .. " s:  " or "Counting:  ")
								.. table.concat(parts, "   ") .. (data.complete and "" or "  (only this server)")
							if data.done then
								return
							end
						end
					end
				end

				local busy = false
				button(form, buttonText, C.good, function()
					if busy then
						return
					end
					busy = true
					followed += 1 -- the old voting must not write over the answer
					status.TextColor3 = C.sub
					status.Text = "Please wait..."
					local answers = {}
					for i, box in answerBoxes do
						answers[i] = box.Text
					end
					local target = nil
					if getTarget then
						target = getTarget()
					end
					local ok, success, message = pcall(remote.InvokeServer, remote, "votestart", questionBox.Text, answers, seconds, target)
					status.TextColor3 = ok and success and C.good or C.danger
					status.Text = ok and tostring(message) or "Request failed. Try again."
					if ok and success then
						questionBox.Text = "" -- so the same voting is not started twice by accident
						for _, box in answerBoxes do
							box.Text = ""
						end
						task.spawn(follow)
					end
					busy = false
				end, { Size = UDim2.new(1, -178, 0, 40), Position = UDim2.fromOffset(178, y + 184) }).TextSize = 16
			end

			local voteTabs = makeTabs(page, 34, C.accent2)
			voteTabs.add("Some Players", function(somePage)
				voteForm(somePage, "START VOTING", true)
			end)
			voteTabs.add("Everyone", function(allPage)
				voteForm(allPage, "START VOTING FOR EVERYONE", false)
			end)
			voteTabs.show(1)
		end)

		-- Events: "Event" opens the list of events on the right, one of them can be ticked. ----
		-- In "Some Players" it shows up only after the teams are chosen.
		function fillEvents(page)
			local EVENTS = { -- { id in AdminService, name, what it does, lobby = true when it runs only in the lobbies }
				{ "teeth", "Tooth Rush", "All teeth in the body appear again, with a 20% chance everywhere." },
				{ "rain", "Tooth Rain", "Only in the lobby: every few minutes a pile of teeth falls from above.", lobby = true },
			}
			local RAIN = { -- the numbers Tooth Rain needs: { name, text, example }
				{ "teeth", "How many teeth fall", "1 - 500" }, -- same limit in AdminService
				{ "every", "Every how many minutes", "Minutes" },
				{ "times", "How many times", "Times" },
			}
			-- stop: the form that ends events. Its list shows only the events that run in the chosen games now, and many can be ticked.
			local function eventForm(formPage, someGames, stop)
				local form = new("Frame", {
					Name = "Form",
					Position = UDim2.fromOffset(4, 8),
					Size = UDim2.new(0.5, -12, 0, 270),
					BackgroundTransparency = 1,
					Parent = formPage,
				})
				local options = new("Frame", {
					Name = "Options",
					Position = UDim2.new(0.5, 4, 0, 8),
					Size = UDim2.new(0.5, -8, 0, 270),
					BackgroundTransparency = 1,
					Parent = formPage,
				})
				heading(options, stop and "Which events? (running now)" or "Which event?", 0)
				local note = label(options, "", UDim2.new(1, 0, 0, 34), { TextSize = 15, Position = UDim2.fromOffset(0, 22) })
				local list = new("Frame", {
					Name = "List",
					Position = UDim2.fromOffset(0, 22),
					Size = UDim2.new(1, 0, 1, -22),
					BackgroundTransparency = 1,
					Parent = options,
				}, { new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
				local chosen = {} -- { [event id] = true }
				local rows = {} -- [event id] = { frame, paint }
				local showRain -- only in the start form: shows or hides the numbers of Tooth Rain
				local function paintRows()
					for id, row in rows do
						row.paint(chosen[id])
					end
				end
				for i, event in EVENTS do
					if event.lobby and someGames then
						continue -- the teams are only in the games, not in the lobbies
					end
					local id = event[1]
					local frame = new("Frame", {
						Name = id,
						Size = UDim2.new(1, 0, 0, 70),
						BackgroundTransparency = 1,
						LayoutOrder = i,
						Visible = not stop,
						Parent = list,
					})
					local paint = tickBox(frame, event[2], UDim2.new(), UDim2.new(1, 0, 0, 34), function()
						local on = not chosen[id] or nil
						if not stop then
							table.clear(chosen) -- only one can be started at once
							on = true
						end
						chosen[id] = on
						paintRows()
						if showRain then
							showRain()
						end
					end)
					label(frame, event[3], UDim2.new(1, -34, 0, 36), { TextSize = 14, Position = UDim2.fromOffset(34, 34) })
					rows[id] = { frame = frame, paint = paint }
				end

				local y = someGames and 70 or 26 -- where the tick is
				local teams = {} -- { [game id] = player names }
				local function getTarget()
					if not someGames then
						return true -- all games
					end
					local ids = {}
					for id in teams do
						table.insert(ids, id)
					end
					return ids
				end

				-- Only in the stop form: asks the server what is running in the chosen games.
				local asked = 0 -- only the newest answer counts
				local function loadRunning()
					asked += 1
					local mine = asked
					local ok, success, data = pcall(remote.InvokeServer, remote, "runningevents", getTarget())
					if mine ~= asked or not gui.Parent then
						return
					end
					if not (ok and success and type(data) == "table") then
						return -- asked again in a moment
					end
					local any = false
					for id, row in rows do
						local running = table.find(data.events, id) ~= nil
						row.frame.Visible = running
						any = any or running
						if not running then
							chosen[id] = nil
						end
					end
					paintRows()
					note.Text = any and "" or data.complete and "No events are running." or "Roblox did not give the list of games."
				end

				local status = label(form, "", UDim2.new(1, 0, 0, 72), {
					TextSize = 15,
					Font = Enum.Font.GothamMedium,
					Align = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(0, y + 88),
				})
				-- "Time" next to "Event": after how many minutes the event ends by itself. Without the tick it lasts until it is stopped.
				local withTime = false
				local paintTime, minutesBox
				local rainBoxes = {} -- [name in RAIN] = text box
				if not stop then
					minutesBox = inputBox(form, "Minutes", "Minutes", y)
					minutesBox.Position = UDim2.new(0.55, 0, 0, y)
					minutesBox.Size = UDim2.new(0.45, 0, 0, 34)
					minutesBox.Visible = false
					paintTime = tickBox(form, "Time", UDim2.new(0.28, 0, 0, y), UDim2.new(0.25, 0, 0, 34), function()
						if chosen.rain then
							return -- always on for Tooth Rain
						end
						withTime = not withTime
						paintTime(withTime)
						minutesBox.Visible = withTime
					end)
				end

				local busy = false
				local startBtn = button(form, stop and "STOP EVENTS" or "START EVENT", stop and C.danger or C.good, function()
					if busy then
						return
					end
					busy = true
					status.TextColor3 = C.sub
					status.Text = "Please wait..."
					local what = next(chosen)
					if stop then
						what = {}
						for id in chosen do
							table.insert(what, id)
						end
					end
					local rain = nil
					if what == "rain" then
						rain = {}
						for name, box in rainBoxes do
							rain[name] = box.Text
						end
					end
					local ok, success, message = pcall(remote.InvokeServer, remote, stop and "stopevent" or "startevent", getTarget(), what, withTime and minutesBox.Text or nil, rain)
					status.TextColor3 = ok and success and C.good or C.danger
					status.Text = ok and tostring(message) or "Request failed. Try again."
					if stop and ok and success then
						table.clear(chosen)
						paintRows()
						task.wait(0.1) -- the server refuses requests that come too fast
						loadRunning()
					end
					busy = false
				end, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, y + 44) })
				startBtn.TextSize = 16

				local tickName = stop and "Stop Events" or "Event"
				local withEvent = false
				if not stop and not someGames then
					local ROW = 40
					local lines = {}
					for i, field in RAIN do
						local line = new("Frame", {
							Name = "Rain" .. i,
							Position = UDim2.fromOffset(0, y + 2 + i * ROW),
							Size = UDim2.new(1, 0, 0, 34),
							BackgroundTransparency = 1,
							Visible = false,
							Parent = form,
						})
						label(line, field[2], UDim2.new(0.55, -8, 1, 0), {
							Font = Enum.Font.GothamMedium,
							TextSize = 15,
							Color = C.text,
							YAlign = Enum.TextYAlignment.Center,
						})
						local box = inputBox(line, field[1], field[3], 0)
						box.Position = UDim2.fromScale(0.55, 0)
						box.Size = UDim2.fromScale(0.45, 1)
						rainBoxes[field[1]] = box
						lines[i] = line
					end
					-- Time of Tooth Rain = every how many minutes x how many times
					local function countTime()
						if chosen.rain then
							local every = string.match(rainBoxes.every.Text, "^%d+$")
							local times = string.match(rainBoxes.times.Text, "^%d+$")
							minutesBox.Text = every and times and string.format("%.0f", every * times) or ""
						end
					end
					rainBoxes.every:GetPropertyChangedSignal("Text"):Connect(countTime)
					rainBoxes.times:GetPropertyChangedSignal("Text"):Connect(countTime)
					local wasRain = false
					function showRain()
						local rain = chosen.rain == true
						if rain ~= wasRain then
							wasRain = rain
							withTime = rain
							paintTime(rain)
							minutesBox.Text = ""
							minutesBox.TextEditable = not rain
							countTime()
						end
						local shown = rain and withEvent
						minutesBox.Visible = withEvent and withTime
						for _, line in lines do
							line.Visible = shown
						end
						local down = shown and #RAIN * ROW or 0
						startBtn.Position = UDim2.fromOffset(0, y + 44 + down)
						status.Position = UDim2.fromOffset(0, y + 88 + down)
					end
				end
				local opened = 0
				local paintEvent
				local function setEvent(on)
					withEvent = on
					paintEvent(on)
					options.Visible = on
					startBtn.Visible = on
					if not stop then
						form.Time.Visible = on
						minutesBox.Visible = on and withTime
						if showRain then
							showRain()
						end
					end
					opened += 1
					if not (on and stop) then
						return
					end
					local mine = opened
					for _, row in rows do
						row.frame.Visible = false
					end
					table.clear(chosen)
					note.Text = "Loading..."
					task.spawn(function() -- the list stays up to date while it is on the screen
						while mine == opened and gui.Parent do
							if main.Visible and page.Visible and formPage.Visible and formPage.Parent.Visible then
								loadRunning()
							end
							task.wait(5)
						end
					end)
				end
				paintEvent = tickBox(form, tickName, UDim2.fromOffset(0, y), UDim2.new(stop and 1 or 0.26, 0, 0, 34), function()
					setEvent(not withEvent)
				end)
				setEvent(false)
				if not someGames then
					heading(form, "All games, on all servers", 0)
					return
				end

				local eventTick = form:FindFirstChild(tickName)
				local title = heading(form, "", 0)
				local teamNames = label(form, "", UDim2.new(1, -158, 0, 38), {
					Font = Enum.Font.GothamMedium,
					TextSize = 15,
					Color = C.accent2,
					Position = UDim2.fromOffset(0, 22),
					Wrap = false,
					Truncate = Enum.TextTruncate.AtEnd,
				})
				local function changed()
					local count, names = 0, {}
					for _, players in teams do
						count += 1
						table.move(players, 1, #players, #names + 1, names)
					end
					title.Text = count > 0 and "Teams: " .. count .. "    Players: " .. #names or "In which games?"
					teamNames.Text = count > 0 and table.concat(names, ", ") or can.Games and "No teams chosen" or "You need the Games tab."
					eventTick.Visible = count > 0
					if count == 0 then
						setEvent(false)
					end
				end
				local chooseBtn = button(form, "CHOOSE TEAMS", C.accent, function()
					status.Text = ""
					if stop then
						setEvent(false) -- other games can have other events
					end
					teamPick = { chosen = teams, changed = changed, tab = "Events" }
					mainTabs.show("Servers")
					serverTabs.show("Games")
				end, { Size = UDim2.fromOffset(150, 38), Position = UDim2.new(1, -150, 0, 22) })
				chooseBtn.TextSize = 15
				chooseBtn.Visible = can.Games == true -- the teams are picked in the Games tab
				changed()
			end

			-- Running Event: the events on the left with the number of games, the games of the clicked one on the right. A click on a game ends the event there.
			local function runningList(runPage)
				heading(runPage, "Events", 8).Position = UDim2.fromOffset(4, 8)
				local left = new("Frame", {
					Name = "Events",
					Position = UDim2.fromOffset(4, 32),
					Size = UDim2.new(0.34, -8, 1, -32),
					BackgroundTransparency = 1,
					Parent = runPage,
				}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
				local title = heading(runPage, "", 8)
				title.Position = UDim2.new(0.34, 8, 0, 8)
				title.Size = UDim2.new(0.66, -12, 0, title.Size.Y.Offset)
				local note = label(runPage, "", UDim2.new(0.66, -12, 0, 40), { TextSize = 15, Position = UDim2.new(0.34, 8, 0, 34) })
				local list = new("ScrollingFrame", {
					Name = "List",
					Position = UDim2.new(0.34, 4, 0, 32),
					Size = UDim2.new(0.66, -4, 1, -32),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ScrollBarThickness = 6,
					ScrollBarImageColor3 = C.accent,
					ScrollingDirection = Enum.ScrollingDirection.Y,
					CanvasSize = UDim2.new(),
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					Parent = runPage,
				}, {
					new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
					new("UIPadding", {
						PaddingTop = UDim.new(0, 2),
						PaddingBottom = UDim.new(0, 2),
						PaddingLeft = UDim.new(0, 2),
						PaddingRight = UDim.new(0, 12),
					}),
				})

				local last, chosen = nil, nil -- the newest answer of the server, the clicked event
				local buttons = {} -- [event id] = button
				local ended = {} -- [game id .. event id] = until when it is not listed: another game tells about the end only after a few seconds
				local paint

				local function addGame(order, info, event, ends) -- ends = when the event ends by itself there, or nil
					local where = info.lobby and "lobby" or "game"
					local name = (info.lobby and "Lobby " or "Game ") .. info.number
					local left = ends and math.max(1, math.ceil((ends - workspace:GetServerTimeNow()) / 60 - 0.1))
					local row = new("TextButton", {
						Name = "Game",
						Text = "",
						AutoButtonColor = false,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y, -- grows when there are many players
						BackgroundColor3 = C.panel,
						BorderSizePixel = 0,
						LayoutOrder = order,
						Parent = list,
					}, {
						corner(10),
						stroke(info.here and C.accent2 or C.accent, info.here and 2 or 1, info.here and 0.1 or 0.45),
						new("UIPadding", {
							PaddingTop = UDim.new(0, 8),
							PaddingBottom = UDim.new(0, 10),
							PaddingLeft = UDim.new(0, 14),
							PaddingRight = UDim.new(0, 14),
						}),
					})
					label(row, name .. (info.here and "  •  you are here" or ""), UDim2.new(1, -220, 0, 22), {
						Font = Enum.Font.GothamBold,
						TextSize = 16,
						Color = info.here and C.accent2 or C.text,
						Wrap = false,
					})
					label(row, (left and "⏱️ " .. left .. " min left    " or "") .. "👥 " .. #info.names, UDim2.new(0, 220, 0, 22), {
						Font = Enum.Font.GothamBold,
						TextSize = 16,
						Color = C.text,
						Align = Enum.TextXAlignment.Right,
						Position = UDim2.new(1, -220, 0, 0),
						Wrap = false,
					})
					label(row, table.concat(info.names, ", "), UDim2.new(1, 0, 0, 18), {
						TextSize = 15,
						Position = UDim2.fromOffset(0, 26),
						AutomaticSize = Enum.AutomaticSize.Y,
					})
					row.MouseEnter:Connect(function()
						row.BackgroundColor3 = C.item
					end)
					row.MouseLeave:Connect(function()
						row.BackgroundColor3 = C.panel
					end)
					row.Activated:Connect(function()
						askFirst(
							"End " .. event[2] .. " in " .. name .. "?",
							"👥 " .. #info.names .. "   " .. table.concat(info.names, ", "),
							"The event ends only in this " .. where .. ".",
							"Please wait...",
							function()
								ended[info.id .. event[1]] = os.clock() + 10
								paint()
							end,
							"stopevent",
							{ info.id },
							{ event[1] }
						)
					end)
				end

				function paint()
					for _, row in list:GetChildren() do
						if row.Name == "Game" then
							row:Destroy()
						end
					end
					title.Text = ""
					note.Text = chosen and "Loading..." or "Click an event to see its games."
					for _, event in EVENTS do
						local id, count = event[1], 0
						for _, info in last and last.games or {} do
							if table.find(info.events, id) and os.clock() >= (ended[info.id .. id] or 0) then
								count += 1
								if id == chosen then
									addGame(info.number, info, event, info.ends[id])
								end
							end
						end
						buttons[id].Text = event[2] .. (last and "  (" .. count .. ")" or "")
						buttons[id].BackgroundColor3 = id == chosen and C.accent or C.panel
						buttons[id].TextColor3 = id == chosen and textOn(C.accent) or C.text
						if id == chosen and last then
							title.Text = event[2] .. (event.lobby and "    Lobbies: " or "    Games: ") .. count
							note.Text = count > 0 and "" or last.complete and "This event is not running in any " .. (event.lobby and "lobby." or "game.") or "Roblox did not give the list of games."
						end
					end
				end
				for i, event in EVENTS do
					local id = event[1]
					buttons[id] = new("TextButton", {
						Name = id,
						AutoButtonColor = false,
						Font = Enum.Font.GothamBold,
						TextSize = 15,
						Size = UDim2.new(1, 0, 0, 40),
						BorderSizePixel = 0,
						LayoutOrder = i,
						Parent = left,
					}, { corner(10), stroke(C.accent, 1, 0.45) })
					buttons[id].Activated:Connect(function()
						chosen = id
						paint()
					end)
				end
				paint()

				local busy = false
				local function load()
					if busy or not (main.Visible and page.Visible and runPage.Visible) then
						return
					end
					busy = true
					local ok, success, data = pcall(remote.InvokeServer, remote, "eventgames")
					busy = false
					if ok and success and type(data) == "table" and gui.Parent then
						last = data
						paint()
					end
				end
				for _, frame in { main, page, runPage } do
					track(frame:GetPropertyChangedSignal("Visible"):Connect(load))
				end
				task.spawn(function() -- the list stays up to date while it is on the screen
					while gui.Parent do
						load()
						task.wait(5)
					end
				end)
			end

			local eventTabs = makeTabs(page, 34, C.accent2)
			eventTabs.add("Some Players", function(somePage)
				eventForm(somePage, true)
			end)
			eventTabs.add("Everyone", function(allPage)
				eventForm(allPage, false)
			end)
			eventTabs.add("Stop Event", function(stopPage)
				local stopTabs = makeTabs(stopPage, 34, C.accent2)
				stopTabs.add("Some Players", function(somePage)
					eventForm(somePage, true, true)
				end)
				stopTabs.add("Everyone", function(allPage)
					eventForm(allPage, false, true)
				end)
				stopTabs.show(1)
			end)
			eventTabs.add("Running Event", runningList)
			eventTabs.show(1)
		end
	end

	-- The question in the middle of the panel after a click on a player or on a game. It covers the whole window.
	-- YES sends action and the values after it to the server, busyText is shown in the meantime.
	-- It closes when the server says it is done without a message, or with any message when there is onDone(), which runs then.
	local asking -- the open question
	local function closeQuestion()
		if asking then
			asking:Destroy()
			asking = nil
		end
	end
	track(main:GetPropertyChangedSignal("Visible"):Connect(function()
		if not main.Visible then
			closeQuestion()
		end
	end))
	function askFirst(title, who, note, busyText, onDone, action, ...)
		local values = table.pack(...)
		closeQuestion()
		local cover = new("TextButton", { -- a button, so clicks don't go through to the panel
			Name = "JoinQuestion",
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			ZIndex = 50,
			Parent = main,
		}, { corner(18) })
		asking = cover
		local box = new("Frame", {
			Name = "Box",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -40, 0, 250),
			BackgroundColor3 = C.bg,
			BorderSizePixel = 0,
			Parent = cover,
		}, {
			corner(16),
			stroke(C.accent2, 2, 0.05),
			new("UISizeConstraint", { MaxSize = Vector2.new(460, 250) }),
		})
		local function line(text, y, height, size, font, color)
			return label(box, text, UDim2.new(1, -40, 0, height), {
				Font = font,
				TextSize = size,
				Color = color,
				Align = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(20, y),
			})
		end
		line(title, 18, 28, 22, Enum.Font.GothamBold, C.text)
		line(who, 54, 40, 15, Enum.Font.GothamMedium, C.accent2).TextTruncate = Enum.TextTruncate.AtEnd
		line(note, 98, 20, 15, Enum.Font.Gotham, C.sub)
		local status = line("", 192, 44, 15, Enum.Font.GothamMedium, C.sub)

		local sending = false
		button(box, "YES", C.good, function()
			if sending then
				return
			end
			sending = true
			status.TextColor3 = C.sub
			status.Text = busyText
			local ok, success, message = pcall(remote.InvokeServer, remote, action, table.unpack(values, 1, values.n))
			sending = false
			if ok and success and (message == nil or onDone) then
				if asking == cover then
					closeQuestion()
				end
				if onDone then
					onDone()
				end
				return
			end
			status.TextColor3 = ok and success and C.sub or C.danger
			status.Text = ok and tostring(message) or "Request failed. Try again."
		end, { Size = UDim2.new(0.5, -26, 0, 44), Position = UDim2.fromOffset(20, 136) }).TextSize = 17
		button(box, "NO", C.item, function()
			if not sending then
				closeQuestion()
			end
		end, { Size = UDim2.new(0.5, -26, 0, 44), Position = UDim2.new(0.5, 6, 0, 136) }).TextSize = 17
	end

	-- Players: everyone on this server and their teeth (leaderstats.Teeth, the value the game saves). Live.
	-- A click on a player asks and teleports to them. ----
	local function fillPlayers(page)
		local list = new("ScrollingFrame", {
			Name = "List",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = C.accent,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = page,
		}, {
			new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.Name }),
			-- room for the outlines and the scroll bar
			new("UIPadding", {
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 2),
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 12),
			}),
		})
		local rows = {} -- [player] = row
		local RANKS = { -- by admin level (attribute "AdminLevel", set by AdminService)
			{ text = "🛡️ Moderator", color = Color3.fromRGB(79, 163, 255) },
			{ text = "⚔️ Admin", color = Color3.fromRGB(255, 122, 89) },
			{ text = ICONS.logo .. " Owner", color = Color3.fromRGB(255, 201, 77) },
		}

		local function addRow(p)
			if rows[p] then
				return
			end
			local row = new("Frame", {
				Name = string.lower(p.Name), -- the list is sorted by this
				Size = UDim2.new(1, 0, 0, 44),
				BackgroundColor3 = C.panel,
				BorderSizePixel = 0,
				Parent = list,
			}, { corner(10), stroke(C.accent, 1, 0.45) })
			rows[p] = row
			label(row, p.DisplayName == p.Name and p.Name or p.DisplayName .. " (@" .. p.Name .. ")", UDim2.new(0.5, -90, 1, 0), {
				Font = Enum.Font.GothamBold,
				TextSize = 16,
				Color = C.text,
				Position = UDim2.fromOffset(14, 0),
				Wrap = false,
				Truncate = Enum.TextTruncate.AtEnd,
			})
			local rank = label(row, "", UDim2.new(0, 140, 1, 0), {
				Font = Enum.Font.GothamBold,
				TextSize = 16,
				Align = Enum.TextXAlignment.Center,
				Position = UDim2.new(0.5, -70, 0, 0),
				Wrap = false,
				Truncate = Enum.TextTruncate.AtEnd,
			})
			local function refreshRank()
				local own = p:GetAttribute("AdminRole") -- typed in the Admin tab
				local r = not own and RANKS[p:GetAttribute("AdminLevel")]
				rank.Text = own or r and r.text or ""
				rank.TextColor3 = r and r.color or C.text
			end
			track(p:GetAttributeChangedSignal("AdminRole"):Connect(refreshRank))
			track(p:GetAttributeChangedSignal("AdminLevel"):Connect(refreshRank))
			refreshRank()
			local count = label(row, "🦷 ...", UDim2.new(0, 140, 1, 0), {
				Font = Enum.Font.GothamBold,
				TextSize = 16,
				Color = C.text,
				Align = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -154, 0, 0),
				Wrap = false,
			})
			task.spawn(function()
				local stats = p:WaitForChild("leaderstats", 30)
				local teeth = stats and stats:WaitForChild("Teeth", 30)
				if rows[p] ~= row or not gui.Parent then
					return -- the player left or the panel was rebuilt in the meantime
				end
				if not teeth then
					count.Text = "🦷 ?"
					return
				end
				local function refresh()
					count.Text = string.format("🦷 %.0f", teeth.Value)
				end
				track(teeth.Changed:Connect(refresh))
				refresh()
			end)
			if p ~= player then
				local hit = new("TextButton", {
					Name = "Hit",
					Text = "",
					AutoButtonColor = false,
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 10,
					Parent = row,
				})
				hit.MouseEnter:Connect(function()
					row.BackgroundColor3 = C.item
				end)
				hit.MouseLeave:Connect(function()
					row.BackgroundColor3 = C.panel
				end)
				hit.Activated:Connect(function()
					askFirst(
						"Teleport to " .. p.DisplayName .. "?",
						"@" .. p.Name,
						can.Main and "Invisibility and God Mode turn on." or "",
						"Teleporting...",
						nil,
						"tpplayer",
						p.UserId
					)
				end)
			end
		end

		track(Players.PlayerAdded:Connect(addRow))
		track(Players.PlayerRemoving:Connect(function(p)
			if rows[p] then
				rows[p]:Destroy()
				rows[p] = nil
			end
		end))
		for _, p in Players:GetPlayers() do
			addRow(p)
		end
	end

	-- Games: every game (server) that is running now, how many players and who. Refreshes itself while it is open. ----
	local function fillGames(page)
		local serversPage = page.Parent
		local REFRESH = 10 -- seconds
		local summary = label(page, "Loading...", UDim2.new(1, -140, 0, 34), {
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			Color = C.text,
			Position = UDim2.fromOffset(4, 0),
			Wrap = false,
			Truncate = Enum.TextTruncate.AtEnd,
		})
		local list = new("ScrollingFrame", {
			Name = "List",
			Position = UDim2.fromOffset(0, 42),
			Size = UDim2.new(1, 0, 1, -42),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = C.accent,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = page,
		}, {
			new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			new("UIPadding", {
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 2),
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 12),
			}),
		})

		local last -- the newest list from the server
		local function paintSummary()
			if not last.complete then
				summary.TextColor3 = C.warn
				summary.Text = cfg.lobby and "Roblox did not give the list of games." or "Only this game: Roblox did not give the others."
			elseif teamPick then
				local count = 0
				for _ in teamPick.chosen do
					count += 1
				end
				summary.TextColor3 = C.accent2
				local short = teamPick.tab == "Give" or teamPick.tab == "Events"
				summary.Text = (short and "Choose the teams: " or "Choose the teams for your message: ") .. count
			else
				local players = 0
				for _, info in last.games do
					players += #info.names
				end
				summary.TextColor3 = C.text
				summary.Text = "Games: " .. #last.games .. "    Players: " .. players
			end
		end

		local function addRow(index, info)
			local pick = teamPick
			local left = pick and 38 or 0 -- room for the tick
			local row = new("TextButton", {
				Name = "Game",
				Text = "",
				AutoButtonColor = false,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y, -- grows when there are many players
				BackgroundColor3 = C.panel,
				BorderSizePixel = 0,
				LayoutOrder = index,
				Parent = list,
			}, {
				corner(10),
				stroke(info.here and C.accent2 or C.accent, info.here and 2 or 1, info.here and 0.1 or 0.45),
				new("UIPadding", {
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 10),
					PaddingLeft = UDim.new(0, 14),
					PaddingRight = UDim.new(0, 14),
				}),
			})
			label(row, "Game " .. index .. (info.here and "  •  you are here" or ""), UDim2.new(1, -230 - left, 0, 22), {
				Font = Enum.Font.GothamBold,
				TextSize = 16,
				Color = info.here and C.accent2 or C.text,
				Position = UDim2.fromOffset(left, 0),
				Wrap = false,
			})
			local time = info.minutes < 60 and info.minutes .. " min" or math.floor(info.minutes / 60) .. " h " .. info.minutes % 60 .. " min"
			label(row, "👥 " .. #info.names .. "    ⏱️ " .. time, UDim2.new(0, 220, 0, 22), {
				Font = Enum.Font.GothamBold,
				TextSize = 16,
				Color = C.text,
				Align = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -220, 0, 0),
				Wrap = false,
			})
			label(row, table.concat(info.names, ", "), UDim2.new(1, -left, 0, 18), {
				TextSize = 15,
				Position = UDim2.fromOffset(left, 26),
				AutomaticSize = Enum.AutomaticSize.Y,
			})
			local tick
			local function paintTick()
				local on = pick.chosen[info.id] ~= nil
				tick.Text = on and "✓" or ""
				tick.BackgroundColor3 = on and C.good or C.bg
			end
			if pick then
				tick = new("TextLabel", {
					Name = "Tick",
					Position = UDim2.fromOffset(0, 9),
					Size = UDim2.fromOffset(24, 24),
					BorderSizePixel = 0,
					Font = Enum.Font.GothamBold,
					TextSize = 18,
					TextColor3 = WHITE,
					Parent = row,
				}, { corner(6), stroke(C.accent2, 1.5, 0.2) })
				paintTick()
			end
			if pick or not info.here then
				row.MouseEnter:Connect(function()
					row.BackgroundColor3 = C.item
				end)
				row.MouseLeave:Connect(function()
					row.BackgroundColor3 = C.panel
				end)
				row.Activated:Connect(function()
					if pick then
						pick.chosen[info.id] = not pick.chosen[info.id] and info.names or nil
						paintTick()
						paintSummary()
						pick.changed()
					else
						askFirst(
							"Teleport to Game " .. index .. "?",
							"👥 " .. #info.names .. "   " .. table.concat(info.names, ", "),
							cfg.lobby and "You will leave the lobby." or "You will leave the game you are in now.",
							"Teleporting...",
							nil,
							"joingame",
							info.id
						)
					end
				end)
			end
		end

		local doneBtn = button(page, "DONE", C.good, function()
			mainTabs.show(teamPick and teamPick.tab or "Messages")
		end, { Size = UDim2.fromOffset(120, 34), Position = UDim2.new(1, -260, 0, 0) })
		doneBtn.TextSize = 15

		local function paint()
			doneBtn.Visible = teamPick ~= nil
			summary.Size = UDim2.new(1, teamPick and -268 or -140, 0, 34)
			if not last then
				return
			end
			for _, row in list:GetChildren() do
				if row.Name == "Game" then
					row:Destroy()
				end
			end
			if teamPick and last.complete then -- forget the ticked games that ended, and use the newest player names
				local running = {}
				for _, info in last.games do
					running[info.id] = info.names
				end
				for id in table.clone(teamPick.chosen) do
					teamPick.chosen[id] = running[id]
				end
				teamPick.changed()
			end
			for i, info in last.games do
				addRow(i, info)
			end
			paintSummary()
		end
		paint()

		local busy = false
		local function load()
			if busy then
				return
			end
			busy = true
			local ok, success, data = pcall(remote.InvokeServer, remote, "games")
			busy = false
			if not gui.Parent then
				return -- the panel was rebuilt in the meantime
			end
			if not (ok and success and type(data) == "table") then
				summary.TextColor3 = C.danger
				summary.Text = "Could not load the games. Try again."
				return
			end
			last = data
			paint()
		end
		local function isShown()
			return main.Visible and serversPage.Visible and page.Visible
		end
		local function loadIfShown()
			if isShown() then
				load()
			end
		end

		button(page, "REFRESH", C.item, load, {
			Size = UDim2.fromOffset(120, 34),
			Position = UDim2.new(1, -132, 0, 0),
		})
		local wasOpen
		local function onTab() -- this tab or the "Servers" tab was opened or left
			local open = serversPage.Visible and page.Visible
			if open == wasOpen then
				return
			end
			wasOpen = open
			if open then
				paint() -- with or without the ticks
			else
				teamPick = nil -- the ticks stay in the message form
			end
			loadIfShown()
		end
		track(page:GetPropertyChangedSignal("Visible"):Connect(onTab))
		track(serversPage:GetPropertyChangedSignal("Visible"):Connect(onTab))
		track(main:GetPropertyChangedSignal("Visible"):Connect(function()
			loadIfShown()
		end))
		task.spawn(function()
			load()
			while task.wait(REFRESH) and gui.Parent do
				loadIfShown()
			end
		end)
	end

	if can.Players or can.Games or can["Create Game"] then
		mainTabs.add("Servers", function(page)
			serverTabs = makeTabs(page, 34, C.accent2)
			for _, t in { { "Players", fillPlayers }, { "Games", fillGames }, { "Create Game", fillCreateGame } } do
				if can[t[1]] then
					serverTabs.add(t[1], t[2])
				end
			end
			serverTabs.show(1)
		end)
	end

	-- Teleport: one button per level, in the order of the journey. Not in the lobby. ----
	if not cfg.lobby then
		addTab("Teleport", function(page)
			local LEVELS = { -- { key in TeleportSerwer, text }
				{ "usta", "Mouth" },
				{ "krwiobieg", "Bloodstream" },
				{ "nos", "Nose" },
				{ "pluco1", "Lung 1" },
				{ "pluco2", "Lung 2" },
				{ "przelyk", "Esophagus" },
				{ "brzuch", "Stomach" },
				{ "oczy", "Eyes" },
				{ "jelita", "Intestines" },
			}
			local grid = new("Frame", {
				Name = "Levels",
				Position = UDim2.fromOffset(4, 8),
				Size = UDim2.new(1, -8, 0, 160),
				BackgroundTransparency = 1,
				Parent = page,
			}, {
				new("UIGridLayout", {
					CellSize = UDim2.new(1 / 3, -6, 0, 48),
					CellPadding = UDim2.fromOffset(8, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})
			local status = label(page, "", UDim2.new(1, -8, 0, 24), {
				TextSize = 15,
				Font = Enum.Font.GothamMedium,
				Position = UDim2.fromOffset(4, 180),
			})
			local busy = false
			for i, l in LEVELS do
				button(grid, l[2], C.item, function()
					if busy then
						return
					end
					busy = true
					status.TextColor3 = C.sub
					status.Text = "Please wait..."
					local ok, success, message = pcall(remote.InvokeServer, remote, "tplevel", l[1])
					status.TextColor3 = ok and success and C.good or C.danger
					status.Text = ok and success and "Teleported: " .. l[2] or ok and tostring(message) or "Request failed. Try again."
					busy = false
				end, { LayoutOrder = i }).TextSize = 16
			end
		end)
	end

	addTab("Events", fillEvents)
	mainTabs.show(1)

	-- SKIP PHASE and SKIP ORGAN: the server checks where you are. Not in the lobby. ------
	if can.Skip and not cfg.lobby then
		local skipBox = new("Frame", {
			Name = "Skip",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 4, 1, -4),
			Size = UDim2.fromOffset(250, 146),
			BackgroundTransparency = 1,
			Parent = mainPage,
		})
		local status = label(skipBox, "", UDim2.new(1, 0, 0, 44), {
			TextSize = 15,
			Font = Enum.Font.GothamMedium,
			YAlign = Enum.TextYAlignment.Bottom,
		})
		local busy = false
		for i, b in { { "SKIP PHASE", "skipphase" }, { "SKIP ORGAN", "skiporgan" } } do
			button(skipBox, b[1], C.accent, function()
				if busy then
					return
				end
				busy = true
				status.TextColor3 = C.sub
				status.Text = "Please wait..."
				local ok, success, message = pcall(remote.InvokeServer, remote, b[2])
				status.TextColor3 = ok and success and C.good or C.danger
				status.Text = ok and tostring(message) or "Request failed. Try again."
				busy = false
			end, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, i * 52 - 2) }).TextSize = 16
		end
	end

	-- Switches: Fly / Noclip / Invisibility / God Mode ------------------------
	local switchBox = new("Frame", {
		Name = "Switches",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(250, cfg.lobby and 252 or 304),
		BackgroundTransparency = 1,
		Visible = can.Main == true,
		Parent = mainPage,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	-- One row: the name on the left, ON / OFF on the right. Returns paint(on).
	-- A see-through button covers the whole row, so a click anywhere on it (also on ON / OFF) works.
	local function switch(order, name, onClick)
		local row = new("Frame", {
			Name = name,
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			LayoutOrder = order,
			Parent = switchBox,
		}, { corner(10), stroke(C.accent, 1, 0.45) })
		label(row, name, UDim2.new(1, -96, 1, 0), {
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			Color = C.text,
			Position = UDim2.new(0, 14, 0, 0),
			Wrap = false,
		})
		local state = new("TextLabel", {
			Name = "State",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(64, 28),
			BorderSizePixel = 0,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = WHITE,
			Parent = row,
		}, { corner(14) })
		local function paint(on)
			state.Text = on and "ON" or "OFF"
			state.BackgroundColor3 = on and C.good or C.danger
		end
		paint(false)
		local hit = new("TextButton", {
			Name = "Hit",
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 10,
			Parent = row,
		})
		hit.MouseEnter:Connect(function()
			row.BackgroundColor3 = C.item
		end)
		hit.MouseLeave:Connect(function()
			row.BackgroundColor3 = C.panel
		end)
		hit.Activated:Connect(onClick)
		return paint
	end

	-- Fly: WSAD goes where the camera looks, Space up, Shift down. Walls still stop you, Noclip is separate.
	local FLY_SPEED = 60
	local fly -- { char, hum, root, velocity, turn, extras }
	local paintFly
	local updateLoop -- the per-frame work runs only while Fly or Noclip is on

	-- Shift means "down" while flying, so it must not switch Shift Lock. Only the server may change that setting.
	local function blockShiftLock(on)
		task.spawn(pcall, remote.InvokeServer, remote, "flyshift", on)
	end

	local function stopFly()
		local f = fly
		if not f then
			return
		end
		fly = nil
		updateLoop()
		for _, o in f.extras do
			o:Destroy()
		end
		paintFly(false)
		blockShiftLock(false)
		f.char:SetAttribute("Lata", nil)
		f.hum.PlatformStand = false
		if f.root.Parent and f.hum.Health > 0 then
			f.root.AssemblyLinearVelocity = Vector3.zero
			f.root.AssemblyAngularVelocity = Vector3.zero
			f.hum:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end

	local function startFly()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		-- PlatformStand: the wind in the lungs or the other FLY button is already moving the player
		if not (hum and root) or hum.Health <= 0 or hum.PlatformStand then
			return
		end
		local att = new("Attachment", { Name = "AdminFlyAttachment", Parent = root })
		local velocity = new("LinearVelocity", {
			Attachment0 = att,
			RelativeTo = Enum.ActuatorRelativeTo.World,
			ForceLimitsEnabled = false,
			VectorVelocity = Vector3.zero,
			Parent = root,
		})
		local turn = new("AlignOrientation", {
			Mode = Enum.OrientationAlignmentMode.OneAttachment,
			Attachment0 = att,
			MaxTorque = math.huge,
			Responsiveness = 50,
			CFrame = root.CFrame.Rotation,
			Parent = root,
		})
		hum.Sit = false
		hum.PlatformStand = true
		char:SetAttribute("Lata", true) -- PlucaKlient does not grab a flying player with the wind
		fly = {
			char = char,
			hum = hum,
			root = root,
			velocity = velocity,
			turn = turn,
			extras = { velocity, turn, att },
		}
		updateLoop()
		paintFly(true)
		blockShiftLock(true)
	end

	paintFly = switch(1, "Fly", function()
		if fly then
			stopFly()
		else
			startFly()
		end
	end)

	-- Noclip: turns collisions of your own character off, and gives them back when switched off.
	local noclip -- { parts = every part of the character, off = parts that had collisions, conns }
	local paintNoclip

	local function stopNoclip()
		local n = noclip
		if not n then
			return
		end
		noclip = nil
		updateLoop()
		for _, c in n.conns do
			c:Disconnect()
		end
		for part in n.off do
			part.CanCollide = true
		end
		paintNoclip(false)
	end

	local function startNoclip(char)
		local n = { parts = {}, off = {}, conns = {} }
		local function add(d)
			if d:IsA("BasePart") then
				n.parts[d] = true
			end
		end
		-- tools and a new look can come and go at any time
		n.conns[1] = char.DescendantAdded:Connect(add)
		n.conns[2] = char.DescendantRemoving:Connect(function(d)
			n.parts[d] = nil
		end)
		for _, d in char:GetDescendants() do
			add(d)
		end
		noclip = n
		updateLoop()
		paintNoclip(true)
	end

	paintNoclip = switch(2, "Noclip", function()
		if noclip then
			stopNoclip()
		elseif player.Character then
			startNoclip(player.Character)
		end
	end)

	local function step()
		if noclip then
			-- every frame, because the Humanoid keeps restoring collisions
			for part in noclip.parts do
				if part.CanCollide then
					noclip.off[part] = true
					part.CanCollide = false
				end
			end
		end

		local f = fly
		if not f then
			return
		end
		if f.char ~= player.Character or not f.root.Parent or f.hum.Health <= 0 then
			stopFly()
			return
		end
		f.hum.PlatformStand = true
		if f.hum:GetState() ~= Enum.HumanoidStateType.PlatformStanding then
			f.hum:ChangeState(Enum.HumanoidStateType.PlatformStanding)
		end
		local cam = Workspace.CurrentCamera.CFrame
		local right = cam.RightVector
		local forward = Vector3.yAxis:Cross(right)
		local ahead, side, up = 0, 0, 0
		if not UserInputService:GetFocusedTextBox() then
			local function axis(plus, minus)
				return (UserInputService:IsKeyDown(plus) and 1 or 0) - (UserInputService:IsKeyDown(minus) and 1 or 0)
			end
			ahead = axis(Enum.KeyCode.W, Enum.KeyCode.S)
			side = axis(Enum.KeyCode.D, Enum.KeyCode.A)
			up = axis(Enum.KeyCode.Space, Enum.KeyCode.LeftShift)
			if UserInputService:IsKeyDown(Enum.KeyCode.RightShift) then
				up = math.max(up - 1, -1)
			end
		end
		if ahead == 0 and side == 0 then
			-- phone joystick, gamepad, arrow keys
			local move = f.hum.MoveDirection
			ahead, side = move:Dot(forward), move:Dot(right)
		end
		local dir = cam.LookVector * ahead + right * side + Vector3.yAxis * up
		if dir.Magnitude > 1 then
			dir = dir.Unit
		end
		f.velocity.VectorVelocity = dir * FLY_SPEED
		f.turn.CFrame = CFrame.lookAlong(Vector3.zero, forward)
	end

	local loopConn
	function updateLoop()
		local needed = fly ~= nil or noclip ~= nil
		if needed and not loopConn then
			loopConn = RunService.PreSimulation:Connect(step)
		elseif not needed and loopConn then
			loopConn:Disconnect()
			loopConn = nil
		end
	end

	-- Invisibility: done by the server, so every player sees it. The state is an attribute on the character.
	local invisibleBusy = false
	local function isInvisible()
		local char = player.Character
		return char ~= nil and char:GetAttribute("AdminInvisible") == true
	end
	local paintInvisible
	paintInvisible = switch(3, "Invisibility", function()
		if invisibleBusy then
			return
		end
		invisibleBusy = true
		local want = not isInvisible()
		paintInvisible(want) -- right away, without waiting for the server
		local ok, success = pcall(remote.InvokeServer, remote, "selfinvisible", want)
		if not (ok and success) then
			paintInvisible(isInvisible())
		end
		invisibleBusy = false
	end)

	-- Ghost: while invisible, you alone see your virus faintly, with an outline. All of it is local, so the server and
	-- the other players still have you fully hidden. AdminService leaves the old look in the attribute "AdminOld".
	-- Only the body, the role above it and the held tool are shown: an outline around the whole upgraded virus (69k triangles) lagged.
	local GHOST_TRANSPARENCY = 0.7
	local ghost -- { char, body, outline, conns, watched }

	local function paintGhost(g, d)
		local old = d:GetAttribute("AdminOld")
		if old == nil then
			return -- not hidden by the server (any more)
		end
		if not d:IsA("BasePart") then -- a light or the role tag
			d.Enabled = old
		elseif old < 1 then
			local shown = d == g.body or g.body == g.char or d:FindFirstAncestorOfClass("Tool") ~= nil
			d.Transparency = shown and math.max(old, GHOST_TRANSPARENCY) or 1
		end
	end

	-- The body of the current look: the upgraded virus covers the first one.
	local function pickBody(g)
		local look = g.char:FindFirstChild("NowyWyglad")
		local body = look and look:FindFirstChild("Cialo") or g.char:FindFirstChild("Cialo")
		if not body and cfg.lobby then
			body = g.char -- players in the lobby are normal avatars, so the whole one is shown
		end
		if body == g.body then
			return
		end
		local before = g.body
		g.body = body
		g.outline.Adornee = body
		if before then
			paintGhost(g, before)
		end
		if body then
			paintGhost(g, body)
		end
	end

	local function stopGhost()
		local g = ghost
		if not g then
			return
		end
		ghost = nil
		for _, c in g.conns do
			c:Disconnect()
		end
		g.outline:Destroy()
		for d in g.watched do
			if d:GetAttribute("AdminOld") ~= nil then -- still hidden by the server
				if d:IsA("BasePart") then
					d.Transparency = 1
				else
					d.Enabled = false
				end
			end
		end
	end

	local function startGhost(char)
		if ghost and ghost.char == char then
			return
		end
		stopGhost()
		local g = { char = char, conns = {}, watched = {} }
		ghost = g
		g.outline = new("Highlight", {
			Name = "AdminGhostOutline",
			FillTransparency = 1,
			OutlineColor = Color3.new(1, 1, 1),
			OutlineTransparency = 0.2,
			DepthMode = Enum.HighlightDepthMode.Occluded,
			Parent = gui,
		})
		local function watch(d)
			if g.watched[d] or not (d:IsA("BasePart") or d:IsA("Light") or d.Name == "AdminRoleTag") then
				return
			end
			g.watched[d] = true
			-- the server may hide it a moment later (new look, tool taken out)
			local prop = d:IsA("BasePart") and "Transparency" or "Enabled"
			table.insert(g.conns, d:GetPropertyChangedSignal(prop):Connect(function()
				paintGhost(g, d)
			end))
			paintGhost(g, d)
		end
		pickBody(g)
		for _, d in char:GetDescendants() do
			watch(d)
		end
		table.insert(g.conns, char.DescendantAdded:Connect(function(d)
			if d.Name == "Cialo" then
				pickBody(g)
			end
			watch(d)
		end))
	end

	local function updateGhost()
		if isInvisible() then
			startGhost(player.Character)
		else
			stopGhost()
		end
	end

	-- Owners still see the name and the role above invisible players. Everyone else sees nothing.
	-- Only on this screen: the server keeps the tag off and leaves "AdminOld" on it (the same as for the ghost).
	if level >= 3 then
		local function watchTag(d)
			if d.Name ~= "AdminRoleTag" or not d:IsA("BillboardGui") then
				return
			end
			local function paint()
				local old = d:GetAttribute("AdminOld")
				if old ~= nil and d.Enabled ~= old then
					d.Enabled = old
				end
			end
			track(d:GetPropertyChangedSignal("Enabled"):Connect(paint))
			track(d:GetAttributeChangedSignal("AdminOld"):Connect(paint))
			paint()
		end
		local function watchTags(char)
			track(char.DescendantAdded:Connect(watchTag))
			for _, d in char:GetDescendants() do
				watchTag(d)
			end
		end
		local function watchPlayer(p)
			if p == player then
				return -- the ghost shows your own
			end
			track(p.CharacterAdded:Connect(watchTags))
			if p.Character then
				watchTags(p.Character)
			end
		end
		track(Players.PlayerAdded:Connect(watchPlayer))
		for _, p in Players:GetPlayers() do
			watchPlayer(p)
		end
	end

	-- God Mode: done by the server too (attribute "AdminGod" on the character). Here only the health bar is hidden.
	local godBusy = false
	local function isGod()
		local char = player.Character
		return char ~= nil and char:GetAttribute("AdminGod") == true
	end
	local paintGod
	paintGod = switch(4, "God Mode", function()
		if godBusy then
			return
		end
		godBusy = true
		local want = not isGod()
		paintGod(want) -- right away, without waiting for the server
		local ok, success = pcall(remote.InvokeServer, remote, "selfgod", want)
		if not (ok and success) then
			paintGod(isGod())
		end
		godBusy = false
	end)
	-- No Death Screen: you respawn after death instead of YOU DIED, only you. Done by SmiercSerwer (attribute on the player),
	-- so it stays on after death. Not in the lobby: everyone respawns there.
	if not cfg.lobby then
		local deathBusy = false
		local paintDeath
		local function updateDeath()
			paintDeath(player:GetAttribute("AdminNoDeathScreen") == true)
		end
		paintDeath = switch(5, "No Death Screen", function()
			if deathBusy then
				return
			end
			deathBusy = true
			local want = not player:GetAttribute("AdminNoDeathScreen")
			paintDeath(want) -- right away, without waiting for the server
			local ok, success = pcall(remote.InvokeServer, remote, "selfnodeath", want)
			if not (ok and success) then
				updateDeath()
			end
			deathBusy = false
		end)
		track(player:GetAttributeChangedSignal("AdminNoDeathScreen"):Connect(updateDeath))
		updateDeath()
	end
	-- Heal: not a switch, every click gives full health.
	button(switchBox, "❤️ Heal", C.good, function()
		pcall(remote.InvokeServer, remote, "selfheal")
	end, { Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 6 }).TextSize = 16
	local healthHidden = false
	local function hideHealth(hide)
		if hide ~= healthHidden then
			healthHidden = hide
			game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, not hide)
		end
	end
	local function updateGod()
		paintGod(isGod())
		hideHealth(isGod())
	end

	local godConn
	local invisibleConn
	local function watchCharacter(char)
		if invisibleConn then
			invisibleConn:Disconnect()
		end
		invisibleConn = char:GetAttributeChangedSignal("AdminInvisible"):Connect(function()
			paintInvisible(isInvisible())
			updateGhost()
		end)
		paintInvisible(isInvisible())
		updateGhost()
		if godConn then
			godConn:Disconnect()
		end
		godConn = char:GetAttributeChangedSignal("AdminGod"):Connect(updateGod)
		updateGod()
	end
	if player.Character then
		watchCharacter(player.Character)
	end

	-- After death everything starts switched off, only No Death Screen stays.
	track(player.CharacterAdded:Connect(function(char)
		stopFly()
		stopNoclip()
		watchCharacter(char)
	end))

	-- Dragging (grab the header) ---------------------------------------------
	do
		local moveConn -- listens to the mouse only while the window is being dragged
		header.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			if moveConn then
				moveConn:Disconnect()
			end
			local dragStart, startPos = input.Position, main.Position
			local conn = UserInputService.InputChanged:Connect(function(moved)
				if moved.UserInputType == Enum.UserInputType.MouseMovement or moved.UserInputType == Enum.UserInputType.Touch then
					local d = (moved.Position - dragStart) / (pop.Scale * rootScale.Scale)
					main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				end
			end)
			moveConn = conn
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					conn:Disconnect()
				end
			end)
		end)
	end

	---------------------------------------------------------------------
	-- Open / close
	---------------------------------------------------------------------
	local function setOpen(open)
		main.Visible = open
		if open then
			pop.Scale = 0.92
			TweenService:Create(pop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	-- While the window is open, items can't be picked: the item bar and its keys (1, 2, 3...) are off.
	-- The item already in the hand stays there.
	local itemsLocked = false
	local function lockItems(on)
		if on == itemsLocked then
			return
		end
		if on and not StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) then
			return -- something else has already hidden the bar, so leave it alone
		end
		itemsLocked = on
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not on)
	end

	track(main:GetPropertyChangedSignal("Visible"):Connect(function()
		lockItems(main.Visible)
		if onVisibility then
			onVisibility(main.Visible)
		end
	end))

	local okKey, toggleKey = pcall(function()
		return Enum.KeyCode[cfg.toggleKey or "F2"]
	end)
	track(UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if okKey and toggleKey and input.KeyCode == toggleKey then
			setOpen(not main.Visible)
		end
	end))

	if startOpen then
		setOpen(true)
	end

	-- Cleanup handle
	return {
		isOpen = function()
			return main.Visible
		end,
		toggle = function()
			setOpen(not main.Visible)
		end,
		destroy = function()
			for _, c in conns do
				c:Disconnect()
			end
			if invisibleConn then
				invisibleConn:Disconnect()
			end
			if godConn then
				godConn:Disconnect()
			end
			hideHealth(false)
			stopGhost()
			stopFly()
			stopNoclip()
			lockItems(false)
			gui:Destroy()
		end,
	}
end

---------------------------------------------------------------------
-- Roblox top bar button (lives inside the top bar)
---------------------------------------------------------------------
local topbarGui, topbarBtn
local topbarAlign = "Left"
local function setupTopbarButton(align)
	if topbarGui then
		return
	end
	topbarAlign = align == "Right" and "Right" or "Left"
	local GuiService = game:GetService("GuiService")
	local GAP = 8

	topbarGui = new("ScreenGui", {
		Name = "AdminPanelTopbar",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 99,
		Parent = playerGui,
	})
	topbarBtn = new("TextButton", {
		Name = "AdminButton",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = Color3.fromRGB(18, 18, 21),
		BackgroundTransparency = 0.3,
		Parent = topbarGui,
	}, { corner(22), stroke(Color3.fromRGB(255, 255, 255), 1, 0.9) })
	local topCorner = topbarBtn:FindFirstChildOfClass("UICorner")
	local logo = icon(topbarBtn, ICONS.logo, 26, { Position = UDim2.new(0.5, -13, 0.5, -13) })
	local glow = stroke(C.accent2, 2, 1)
	glow.Parent = topbarBtn

	-- GuiService.TopbarInset is the free space INSIDE Roblox's top bar (Roblox's own icons are
	-- outside it and it moves when menus open), so the button always sits in the bar, vertically centred.
	local function place()
		local size, x, y = 44, 12 + 44 + GAP, 7
		local ok, inset = pcall(function()
			return GuiService.TopbarInset
		end)
		if ok and inset and inset.Height > 10 then
			if inset.Height >= 56 then
				size = 44
				y = inset.Min.Y + 12 -- Roblox's own icons are 44px tall, 12px below the top edge
			else
				size = math.clamp(math.floor(inset.Height) - 8, 28, 44)
				y = inset.Min.Y + math.floor((inset.Height - size) / 2)
			end
			if topbarAlign == "Right" then
				-- the FPS + ping pills (shown to every player) occupy the far right end
				x = inset.Max.X - GAP - (82 * 2 + GAP) - GAP - size
			else
				x = inset.Min.X + GAP
			end
		end
		topbarBtn.Size = UDim2.fromOffset(size, size)
		topbarBtn.Position = UDim2.fromOffset(x, y)
		topCorner.CornerRadius = UDim.new(0, size / 2)
		local g = math.floor(size * 0.6)
		logo.Size = UDim2.fromOffset(g, g)
		logo.Position = UDim2.new(0.5, -g / 2, 0.5, -g / 2)
		if logo:IsA("TextLabel") then
			logo.TextSize = math.floor(g * 0.8)
		end
	end
	place()
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	end)
	pcall(function()
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end)

	topbarBtn.MouseEnter:Connect(function()
		TweenService:Create(topbarBtn, TweenInfo.new(0.12), { BackgroundTransparency = 0.05 }):Play()
	end)
	topbarBtn.MouseLeave:Connect(function()
		TweenService:Create(topbarBtn, TweenInfo.new(0.12), { BackgroundTransparency = 0.3 }):Play()
	end)
	topbarBtn.MouseButton1Click:Connect(function()
		if current then
			current.toggle()
		end
	end)
	onVisibility = function(open)
		TweenService:Create(glow, TweenInfo.new(0.15), { Transparency = open and 0.1 or 1 }):Play()
		TweenService:Create(topbarBtn, TweenInfo.new(0.15), {
			BackgroundColor3 = open and C.accent:Lerp(Color3.new(0, 0, 0), 0.5) or Color3.fromRGB(18, 18, 21),
		}):Play()
	end
end

---------------------------------------------------------------------
-- Start up + react to level changes (e.g. someone gives you a role)
---------------------------------------------------------------------
local lastCfg

local function rebuild(level, cfg)
	if cfg then
		lastCfg = cfg
	end
	local wasOpen = false
	if current then
		wasOpen = current.isOpen()
		current.destroy()
		current = nil
	end
	if level >= 1 and lastCfg then
		current = build(level, lastCfg, wasOpen)
		setupTopbarButton(lastCfg.topbarAlign)
		topbarGui.Enabled = true
	elseif topbarGui then
		topbarGui.Enabled = false
	end
end

local ok, success, data = pcall(remote.InvokeServer, remote, "init")
if ok and success and type(data) == "table" then
	print("[AdminPanel] Client loaded. Your admin level: " .. tostring(data.level))
	if data.level < 1 then
		print("[AdminPanel] You are not an admin. Add your UserId to Config.Admins.")
	end
	if type(data.prefs) == "table" then
		prefs = data.prefs
		if prefs.theme then
			applyTheme(prefs.theme)
		end
	end
	rebuild(data.level, data)
else
	warn("[AdminPanel] Could not reach the server: " .. tostring(success))
end

levelEvent.OnClientEvent:Connect(function(level, tabs)
	if type(level) == "number" then
		if lastCfg then
			lastCfg.tabs = tabs
		end
		rebuild(level)
	end
end)
