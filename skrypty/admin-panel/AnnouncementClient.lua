--[[
	FPS + PING, MESSAGES, EVENTS and VOTING FROM ADMINS (runs for every player)
	Two counters in the top bar. The panel button itself is only created for admins (AdminPanelClient).
	The old announcements, weather, pranks, sounds and polls are in the repo, commit 4f533c1.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if player:GetAttribute("AdminAnnounceLoaded") then
	return
end
player:SetAttribute("AdminAnnounceLoaded", true)

local playerGui = player:WaitForChild("PlayerGui")

local GAP, PILL_W = 8, 82
local GREEN, ORANGE, RED = Color3.fromRGB(24, 224, 130), Color3.fromRGB(245, 166, 35), Color3.fromRGB(255, 59, 83)

local statsGui = Instance.new("ScreenGui")
statsGui.Name = "AdminStats"
statsGui.ResetOnSpawn = false
statsGui.DisplayOrder = 98
statsGui.IgnoreGuiInset = true
statsGui.Parent = playerGui

local function makePill(name, text)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.fromOffset(PILL_W, 44)
	f.BackgroundColor3 = Color3.fromRGB(18, 18, 21)
	f.BackgroundTransparency = 0.3
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 22)
	c.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = Color3.new(1, 1, 1)
	st.Transparency = 0.9
	st.Parent = f
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 14
	l.TextColor3 = GREEN
	l.Text = text
	l.Parent = f
	f.Parent = statsGui
	return f, l, c
end
local pingPill, pingLabel, pingCorner = makePill("PingCounter", "-- ms")
local fpsPill, fpsLabel, fpsCorner = makePill("FpsCounter", "-- FPS")

-- Sit at the right end of the free space inside Roblox's top bar (same row as the other icons).
local function place()
	local size, y, right = 44, 12, statsGui.AbsoluteSize.X
	local room = true
	local ok, inset = pcall(function()
		return GuiService.TopbarInset
	end)
	if ok and inset and inset.Height > 10 then
		if inset.Height >= 56 then
			y = inset.Min.Y + 12
		else
			size = math.clamp(math.floor(inset.Height) - 8, 28, 44)
			y = inset.Min.Y + math.floor((inset.Height - size) / 2)
		end
		right = inset.Max.X
		-- leave space for the admin panel button when this player is an admin and it sits on the left
		local adminGui = playerGui:FindFirstChild("AdminPanelTopbar")
		local reserved = (adminGui and adminGui.Enabled) and (size + GAP) or 0
		room = inset.Width >= reserved + PILL_W * 2 + GAP * 3
	end
	fpsPill.Visible = room
	pingPill.Visible = room
	for _, pair in { { fpsPill, fpsCorner }, { pingPill, pingCorner } } do
		pair[1].Size = UDim2.fromOffset(PILL_W, size)
		pair[2].CornerRadius = UDim.new(0, size / 2)
	end
	fpsPill.Position = UDim2.fromOffset(right - PILL_W - GAP, y)
	pingPill.Position = UDim2.fromOffset(right - PILL_W * 2 - GAP * 2, y)
end

-- Only when something really changes: the top bar, the screen size or the admin button.
local function watchAdminButton(gui)
	if gui.Name == "AdminPanelTopbar" then
		gui:GetPropertyChangedSignal("Enabled"):Connect(place)
		place()
	end
end
pcall(function()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
end)
statsGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
playerGui.ChildAdded:Connect(watchAdminButton)
place()
local adminButton = playerGui:FindFirstChild("AdminPanelTopbar")
if adminButton then
	watchAdminButton(adminButton)
end

-- Messages from the admin panel (Messages tab): big plain letters at the very top of the screen, one message after another.
-- On top who wrote it ("Name:"), under it the text. The letters have one size, however long the message is.
task.spawn(function()
	local messageEvent = ReplicatedStorage:WaitForChild("AdminMessage")
	local WIDTH, HEIGHT = 0.8, 0.5 -- the part of the screen for the message
	local LONGEST = 200 -- characters, same as MAX_LENGTH in AdminService

	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminMessages"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true -- from the real top of the screen
	gui.DisplayOrder = 110 -- above the admin panel, so the admin sees it too
	gui.Enabled = false

	local box = Instance.new("Frame")
	box.Name = "Message"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Size = UDim2.fromScale(WIDTH, HEIGHT)
	box.BackgroundTransparency = 1
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = box

	local function letters(name, order, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.LayoutOrder = order
		l.Font = Enum.Font.GothamBold
		l.TextColor3 = color
		l.TextWrapped = true
		l.TextTransparency = 1
		l.Text = ""
		local edge = Instance.new("UIStroke") -- a dark edge, readable on every background
		edge.Color = Color3.new(0, 0, 0)
		edge.Transparency = 1
		edge.Parent = l
		l.Parent = box
		return l, edge
	end
	local author, authorEdge = letters("Author", 1, Color3.fromRGB(255, 201, 77))
	local body, bodyEdge = letters("Text", 2, Color3.new(1, 1, 1))
	box.Parent = gui

	-- A bit smaller than the biggest letters with which the longest message still fits in the box.
	local function resize()
		local screen = gui.AbsoluteSize
		local size = math.sqrt(screen.X * WIDTH * screen.Y * HEIGHT / (LONGEST * 0.72))
		size = math.clamp(math.floor(math.min(size, screen.Y * 0.072) * 0.75), 14, 100)
		-- The name is next to Roblox's top bar icons. On small screens it moves down a bit, so the text starts under them.
		box.Position = UDim2.new(0.5, 0, 0, math.max(6, GuiService:GetGuiInset().Y - size))
		author.TextSize, body.TextSize = size, size
		authorEdge.Thickness, bodyEdge.Thickness = size / 20, size / 20
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	gui.Parent = playerGui
	resize()

	local function fade(transparency)
		for _, l in { author, body } do
			TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = transparency }):Play()
		end
		for _, edge in { authorEdge, bodyEdge } do
			TweenService:Create(edge, TweenInfo.new(0.3), { Transparency = transparency }):Play()
		end
	end

	local queue, showing = {}, false
	messageEvent.OnClientEvent:Connect(function(text, by)
		if type(text) ~= "string" then
			return
		end
		table.insert(queue, { text = text, by = type(by) == "string" and by or "Admin" })
		if showing then
			return
		end
		showing = true
		while #queue > 0 do
			local message = table.remove(queue, 1)
			author.Text, body.Text = message.by .. ":", message.text
			gui.Enabled = true
			fade(0)
			task.wait(math.clamp(4 + (utf8.len(message.text) or 0) * 0.06, 6, 15)) -- longer text, more time to read
			fade(1)
			task.wait(0.35)
		end
		gui.Enabled = false
		showing = false
	end)
end)

-- Events from the admin panel (tab "Events"): the name of the event in big letters when it starts and when it ends, one after another.
task.spawn(function()
	local eventBanner = ReplicatedStorage:WaitForChild("AdminEvent")
	local SECONDS = 6 -- how long it stays

	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminEvents"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 108 -- above the admin panel, under the messages
	gui.Enabled = false

	local box = Instance.new("Frame")
	box.Name = "Banner"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.fromScale(0.5, 0.14)
	box.Size = UDim2.fromScale(0.9, 0)
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.BackgroundTransparency = 1
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = box
	local scale = Instance.new("UIScale")
	scale.Parent = box

	local all = {}
	local function letters(name, order, color, font)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.LayoutOrder = order
		l.Font = font
		l.TextColor3 = color
		l.TextWrapped = true
		l.TextTransparency = 1
		l.Text = ""
		local edge = Instance.new("UIStroke") -- a dark edge, readable on every background
		edge.Color = Color3.new(0, 0, 0)
		edge.Transparency = 1
		edge.Parent = l
		l.Parent = box
		table.insert(all, { l, edge })
		return l, edge
	end
	local title, titleEdge = letters("EventName", 1, Color3.fromRGB(255, 201, 77), Enum.Font.GothamBlack)
	local body, bodyEdge = letters("Text", 2, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	local time, timeEdge = letters("Time", 3, Color3.fromRGB(190, 220, 255), Enum.Font.GothamBold)
	box.Parent = gui

	local function resize()
		local size = math.clamp(math.floor(math.min(gui.AbsoluteSize.X * 0.07, gui.AbsoluteSize.Y * 0.1)), 24, 130)
		title.TextSize, titleEdge.Thickness = size, size / 18
		body.TextSize, bodyEdge.Thickness = size * 0.45, size / 36
		time.TextSize, timeEdge.Thickness = size * 0.36, size / 40
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	gui.Parent = playerGui
	resize()

	local function fade(transparency)
		for _, pair in all do
			TweenService:Create(pair[1], TweenInfo.new(0.35), { TextTransparency = transparency }):Play()
			TweenService:Create(pair[2], TweenInfo.new(0.35), { Transparency = transparency }):Play()
		end
	end

	-- The lobby: "Tooth Rain ends in 12m" in the corner during the whole event, in the last minute "45s". The same as PotkiKlient shows in the body.
	task.spawn(function()
		while not eventBanner:GetAttribute("Countdown") do
			eventBanner.AttributeChanged:Wait()
		end
		local corner = Instance.new("ScreenGui")
		corner.Name = "EventCountdown"
		corner.ResetOnSpawn = false
		local left = Instance.new("TextLabel")
		left.Name = "Left"
		left.AnchorPoint = Vector2.new(1, 1)
		left.Size = UDim2.fromOffset(300, 30)
		left.AutomaticSize = Enum.AutomaticSize.Y -- one line for each event
		left.BackgroundTransparency = 1
		left.Font = Enum.Font.FredokaOne
		left.TextSize = 24
		left.TextXAlignment = Enum.TextXAlignment.Right
		left.TextColor3 = Color3.new(1, 1, 1)
		left.Visible = false
		local edge = Instance.new("UIStroke")
		edge.Thickness = 2
		edge.Parent = left
		left.Parent = corner
		corner.Parent = playerGui
		local input = game:GetService("UserInputService")
		while true do
			local now = workspace:GetServerTimeNow()
			local lines = {}
			for name, ends in eventBanner:GetAttributes() do -- AdminService writes them in markEvent
				if type(ends) ~= "number" then
					continue
				end
				name = string.gsub(name, "_", " ")
				local seconds = ends - now
				if ends == 0 then -- an admin has to end it
					table.insert(lines, name .. " is on")
				elseif seconds > 60 then
					table.insert(lines, string.format("%s ends in %dm", name, math.ceil(seconds / 60 - 0.01)))
				elseif seconds > 0 then
					table.insert(lines, string.format("%s ends in %ds", name, math.ceil(seconds)))
				end
			end
			table.sort(lines)
			left.Visible = #lines > 0
			if left.Visible then
				left.Text = table.concat(lines, "\n")
				-- with touch the jump button is in this corner: the text goes under it, at the very bottom. On a phone there is less room, so it is smaller
				local touch = input.PreferredInput == Enum.PreferredInput.Touch
				local phone = touch and math.min(corner.AbsoluteSize.X, corner.AbsoluteSize.Y) <= 500
				left.Position = UDim2.new(1, -20, 1, phone and 0 or touch and -4 or -20)
				left.Size = UDim2.fromOffset(300, phone and 18 or 30)
				left.TextSize = phone and 16 or 24
			end
			task.wait(0.1)
		end
	end)

	-- name = the event, on = it started (true) or ended (false), ends = when it will end by itself (server time), or nil,
	-- byAdmin = an admin turned it off
	local queue, showing = {}, false
	eventBanner.OnClientEvent:Connect(function(name, on, ends, byAdmin)
		table.insert(queue, { name = tostring(name), on = on, ends = tonumber(ends), byAdmin = byAdmin })
		if showing then
			return
		end
		showing = true
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		while #queue > 0 do
			local event = table.remove(queue, 1)
			title.Text = string.upper(event.name)
			body.Text = event.on and "This event has started!" or event.byAdmin and "Admin has turned off this event." or "This event has ended!"
			time.Visible = event.on and event.ends ~= nil
			if time.Visible then
				local minutes = math.max(1, math.ceil((event.ends - workspace:GetServerTimeNow()) / 60 - 0.1))
				time.Text = "This event will end in " .. minutes .. (minutes == 1 and " minute." or " minutes.")
			end
			gui.Enabled = true
			scale.Scale = 0.6
			TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			fade(0)
			task.wait(SECONDS)
			fade(1)
			task.wait(0.4)
		end
		gui.Enabled = false
		showing = false
	end)
end)

-- Voting from the admin panel (tab "Voting"): a card slides in from the right side. One card per voting.
task.spawn(function()
	local voteEvent = ReplicatedStorage:WaitForChild("AdminVote")
	local WIDTH = 300
	local YELLOW, WHITE = Color3.fromRGB(255, 201, 77), Color3.new(1, 1, 1)
	local BUTTON, FILL, CHOSEN = Color3.fromRGB(38, 44, 66), Color3.fromRGB(70, 84, 130), Color3.fromRGB(24, 170, 100)
	local CHOSEN_FILL, BLACK = Color3.fromRGB(70, 225, 150), Color3.new(0, 0, 0) -- your answer: a green bar and black letters

	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminVotes"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 109 -- above the admin panel, so the admin can vote too
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local column = Instance.new("Frame")
	column.Name = "Cards"
	column.AnchorPoint = Vector2.new(1, 0.5)
	column.Position = UDim2.new(1, -12, 0.45, 0)
	column.Size = UDim2.fromOffset(WIDTH, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.BackgroundTransparency = 1
	local columnList = Instance.new("UIListLayout")
	columnList.Padding = UDim.new(0, 10)
	columnList.SortOrder = Enum.SortOrder.LayoutOrder
	columnList.Parent = column
	local scale = Instance.new("UIScale")
	scale.Parent = column
	column.Parent = gui
	local function resize()
		scale.Scale = math.clamp(gui.AbsoluteSize.Y / 800, 0.6, 1.3)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	gui.Parent = playerGui
	resize()

	local function textLabel(parent, name, text, size, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Font = Enum.Font.GothamBold
		l.TextSize = size
		l.TextColor3 = color
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = text
		l.Parent = parent
		return l
	end

	local cards = {} -- [vote id] = { showLive, showResult }

	local function openCard(id, info)
		local holder = Instance.new("Frame") -- keeps the place in the column while the card slides
		holder.Name = "Vote"
		holder.Size = UDim2.fromScale(1, 0)
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.BackgroundTransparency = 1
		local card = Instance.new("Frame")
		card.Name = "Card"
		card.Position = UDim2.fromOffset(WIDTH + 40, 0)
		card.Size = UDim2.fromScale(1, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.BackgroundColor3 = Color3.fromRGB(12, 14, 24)
		card.BackgroundTransparency = 0.15
		card.BorderSizePixel = 0
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
		pad.Parent = card
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 8)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = card
		card.Parent = holder

		textLabel(card, "Author", tostring(info.by) .. ":", 16, YELLOW).LayoutOrder = 1
		textLabel(card, "Question", tostring(info.question), 22, WHITE).LayoutOrder = 2

		local open, chosen = true, nil
		local rows = {}
		local footer
		for i, answer in info.answers do
			local row = Instance.new("TextButton")
			row.Name = "Answer" .. i
			row.Text = ""
			row.AutoButtonColor = true
			row.Size = UDim2.new(1, 0, 0, 44)
			row.BackgroundColor3 = BUTTON
			row.BorderSizePixel = 0
			row.LayoutOrder = 2 + i
			local fill = Instance.new("Frame") -- the result bar
			fill.Name = "Fill"
			fill.Size = UDim2.fromScale(0, 1)
			fill.BackgroundColor3 = FILL
			fill.BorderSizePixel = 0
			fill.Parent = row
			local name = textLabel(row, "Text", tostring(answer), 17, WHITE)
			name.AutomaticSize = Enum.AutomaticSize.None
			name.Position, name.Size = UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, 0)
			name.ZIndex = 2
			local count = textLabel(row, "Count", "", 17, WHITE)
			count.AutomaticSize = Enum.AutomaticSize.None
			count.AnchorPoint = Vector2.new(1, 0)
			count.Position, count.Size = UDim2.new(1, -12, 0, 0), UDim2.new(0, 52, 1, 0)
			count.TextXAlignment = Enum.TextXAlignment.Right
			count.ZIndex = 2
			row.Parent = card
			rows[i] = { button = row, fill = fill, name = name, count = count }
			row.Activated:Connect(function()
				if not open then
					return
				end
				chosen = i -- can be changed until the end
				voteEvent:FireServer(id, i)
				for j, r in rows do
					local mine = j == chosen
					r.button.BackgroundColor3 = mine and CHOSEN or BUTTON
					r.fill.BackgroundColor3 = mine and CHOSEN_FILL or FILL
					r.name.TextColor3, r.count.TextColor3 = mine and BLACK or WHITE, mine and BLACK or WHITE
				end
			end)
		end
		footer = textLabel(card, "Footer", "", 15, Color3.fromRGB(190, 198, 220))
		footer.LayoutOrder = 10
		holder.Parent = column
		TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new() }):Play()

		local closed = false
		local function close()
			if closed then
				return
			end
			closed = true
			cards[id] = nil
			TweenService:Create(card, TweenInfo.new(0.3), { Position = UDim2.fromOffset(WIDTH + 40, 0) }):Play()
			task.wait(0.35)
			holder:Destroy()
		end
		local gotResult = false
		-- how many percent of the votes each answer has. The numbers are only in the admin panel.
		local function showPercents(percents)
			for i, r in rows do
				local percent = math.clamp(tonumber(percents[i]) or 0, 0, 100)
				r.name.Size = UDim2.new(1, -80, 1, 0)
				r.count.Text = percent .. "%"
				TweenService:Create(r.fill, TweenInfo.new(0.4), { Size = UDim2.fromScale(percent / 100, 1) }):Play()
			end
		end
		local function showLive(percents) -- during the voting, after you voted
			if open and chosen then
				showPercents(percents)
			end
		end
		local function showResult(percents)
			open, gotResult = false, true
			local best = 0
			for i in rows do
				best = math.max(best, tonumber(percents[i]) or 0)
			end
			for i, r in rows do
				r.button.AutoButtonColor = false
				r.button.BackgroundColor3 = BUTTON
				r.fill.BackgroundColor3 = best > 0 and percents[i] == best and CHOSEN or FILL
				r.name.TextColor3, r.count.TextColor3 = WHITE, WHITE
			end
			showPercents(percents)
			footer.Text = best > 0 and "The voting has ended." or "Nobody voted."
			task.wait(8)
			close()
		end
		cards[id] = { showLive = showLive, showResult = showResult }

		task.spawn(function()
			local ends = os.clock() + (tonumber(info.seconds) or 30)
			while not gotResult and os.clock() < ends do
				footer.Text = (chosen and "You voted.  " or "Click to vote.  ") .. math.ceil(ends - os.clock()) .. " s"
				task.wait(0.2)
			end
			if gotResult then
				return
			end
			open = false
			footer.Text = "Counting the votes..."
			task.wait(20) -- the result never came
			if not gotResult then
				close()
			end
		end)
	end

	voteEvent.OnClientEvent:Connect(function(what, id, data)
		if type(id) ~= "string" or type(data) ~= "table" then
			return
		end
		if what == "start" and not cards[id] and type(data.answers) == "table" then
			openCard(id, data)
		elseif what == "live" and cards[id] then
			cards[id].showLive(data)
		elseif what == "result" and cards[id] then
			cards[id].showResult(data)
		end
	end)
end)

local frames, acc = 0, 0
RunService.RenderStepped:Connect(function(dt)
	frames += 1
	acc += dt
	if acc >= 0.5 then
		local fps = math.floor(frames / acc + 0.5)
		frames, acc = 0, 0
		fpsLabel.Text = fps .. " FPS"
		fpsLabel.TextColor3 = fps >= 50 and GREEN or (fps >= 30 and ORANGE or RED)
	end
end)

-- Every player measures their own ping, so the server does not have to send it to everyone.
while true do
	local ping = math.floor(player:GetNetworkPing() * 2000)
	pingLabel.Text = ping .. " ms"
	pingLabel.TextColor3 = ping <= 100 and GREEN or (ping <= 200 and ORANGE or RED)
	task.wait(3)
end
