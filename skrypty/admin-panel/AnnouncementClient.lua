--[[
	FPS + PING, MESSAGES and VOTING FROM ADMINS, BAN SCREEN (runs for every player)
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

-- Banned players stay in the game, but see only this. AdminService sets the attribute and removes their character.
local function banScreen()
	if not player:GetAttribute("AdminBanned") or playerGui:FindFirstChild("AdminBanScreen") then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminBanScreen"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000000 -- above everything
	gui.ScreenInsets = Enum.ScreenInsets.None
	local cover = Instance.new("TextButton") -- a button, so nothing under it can be clicked
	cover.Name = "Cover"
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.Modal = true -- frees the mouse
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BorderSizePixel = 0
	cover.Parent = gui
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.Size = UDim2.fromScale(0.8, 0.2)
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 59, 83)
	text.Text = "YOU ARE BANNED"
	text.Parent = cover
	gui.Parent = playerGui
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false) -- chat, player list, backpack
	end)
end
player:GetAttributeChangedSignal("AdminBanned"):Connect(banScreen)
banScreen()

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

-- Voting from the admin panel (tab "Voting"): a card slides in from the right side. One card per voting.
task.spawn(function()
	local voteEvent = ReplicatedStorage:WaitForChild("AdminVote")
	local WIDTH = 300
	local YELLOW, WHITE = Color3.fromRGB(255, 201, 77), Color3.new(1, 1, 1)
	local BUTTON, FILL, CHOSEN = Color3.fromRGB(38, 44, 66), Color3.fromRGB(70, 84, 130), Color3.fromRGB(24, 170, 100)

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

	local cards = {} -- [vote id] = { showResult, close }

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
			count.Position, count.Size = UDim2.new(1, -12, 0, 0), UDim2.new(0, 84, 1, 0)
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
					r.button.BackgroundColor3 = j == chosen and CHOSEN or BUTTON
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
		local function showResult(counts)
			open, gotResult = false, true
			local total, best = 0, 0
			for i in rows do
				local votes = tonumber(counts[i]) or 0
				total += votes
				best = math.max(best, votes)
			end
			for i, r in rows do
				local votes = tonumber(counts[i]) or 0
				local part = total > 0 and votes / total or 0
				r.button.AutoButtonColor = false
				r.button.BackgroundColor3 = BUTTON
				r.fill.BackgroundColor3 = votes > 0 and votes == best and CHOSEN or FILL
				r.name.Size = UDim2.new(1, -112, 1, 0)
				r.count.Text = string.format("%d (%d%%)", votes, math.floor(part * 100 + 0.5))
				TweenService:Create(r.fill, TweenInfo.new(0.6), { Size = UDim2.fromScale(part, 1) }):Play()
			end
			footer.Text = total > 0 and "Votes: " .. total or "Nobody voted."
			task.wait(8)
			close()
		end
		cards[id] = { showResult = showResult }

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
