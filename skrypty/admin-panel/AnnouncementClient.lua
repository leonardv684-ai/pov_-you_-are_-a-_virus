--[[
	FPS + PING and MESSAGES FROM ADMINS (runs for every player)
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
		size = math.clamp(math.floor(math.min(size, screen.Y * 0.072) * 0.88), 14, 100)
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
