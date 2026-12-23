--[[
	EFFECTS CLIENT (runs for every player)
	- Announcement banners
	- Weather / emoji-rain overlays used by events (rain, snow, halloween, ...)
	- Screen pranks (blur, blind, dizzy, flip, shake, ...)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if player:GetAttribute("AdminAnnounceLoaded") then
	return
end
player:SetAttribute("AdminAnnounceLoaded", true)

local announceEvent = ReplicatedStorage:WaitForChild("AdminAnnounce")
local fxEvent = ReplicatedStorage:WaitForChild("AdminFX")
local playerGui = player:WaitForChild("PlayerGui")
local rnd = Random.new()

local function makeGui(name, order)
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.DisplayOrder = order
	g.IgnoreGuiInset = true
	g.Parent = playerGui
	return g
end

local announceGui = makeGui("AdminAnnouncements", 200)
local fxGui = makeGui("AdminScreenFX", 150)
local weatherGui = makeGui("AdminWeather", 20)

---------------------------------------------------------------------
-- Announcements
---------------------------------------------------------------------
local queue = {}
local showing = false

local function show(text, author, duration)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, -160)
	banner.Size = UDim2.new(0.7, 0, 0, 0)
	banner.AutomaticSize = Enum.AutomaticSize.Y
	banner.BackgroundColor3 = Color3.fromRGB(24, 26, 33)
	banner.BorderSizePixel = 0
	banner.Parent = announceGui

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = banner

	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(88, 125, 255)
	s.Thickness = 2
	s.Parent = banner

	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(240, 0)
	size.MaxSize = Vector2.new(620, math.huge)
	size.Parent = banner

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.Parent = banner

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 4)
	list.Parent = banner

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 18)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextColor3 = Color3.fromRGB(120, 150, 255)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "📢  ANNOUNCEMENT  •  " .. author
	title.LayoutOrder = 1
	title.Parent = banner

	local body = Instance.new("TextLabel")
	body.BackgroundTransparency = 1
	body.Size = UDim2.new(1, 0, 0, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Font = Enum.Font.GothamMedium
	body.TextSize = 18
	body.TextWrapped = true
	body.TextColor3 = Color3.fromRGB(240, 242, 248)
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.Text = text
	body.LayoutOrder = 2
	body.Parent = banner

	TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 70),
	}):Play()
	task.wait(duration + 0.4)
	local out = TweenService:Create(banner, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -160) })
	out:Play()
	out.Completed:Wait()
	banner:Destroy()
end

local function pump()
	if showing then
		return
	end
	showing = true
	while #queue > 0 do
		local item = table.remove(queue, 1)
		show(item[1], item[2], item[3])
	end
	showing = false
end

announceEvent.OnClientEvent:Connect(function(text, author, duration)
	if type(text) ~= "string" then
		return
	end
	table.insert(queue, { text, tostring(author or "Admin"), tonumber(duration) or 8 })
	task.spawn(pump)
end)

---------------------------------------------------------------------
-- Weather overlays (2D, cheap, look the same for everyone)
---------------------------------------------------------------------
local WEATHER = {
	rain = { kind = "line", count = 130, speed = { 800, 1100 }, color = Color3.fromRGB(180, 205, 255), angle = -10, wind = 0.12 },
	storm = { kind = "line", count = 230, speed = { 1100, 1500 }, color = Color3.fromRGB(190, 210, 255), angle = -16, wind = 0.25, lightning = true },
	snow = { kind = "dot", count = 110, speed = { 50, 120 }, size = { 4, 10 }, sway = 30, color = Color3.new(1, 1, 1) },
	confetti = { kind = "confetti", count = 100, speed = { 120, 260 }, sway = 40 },
	halloween = { kind = "emoji", list = { "🎃", "👻", "🦇", "🕷️", "🍬" }, count = 26, speed = { 50, 130 }, size = { 26, 42 }, sway = 40, rotate = true },
	christmas = { kind = "emoji", list = { "❄️", "🎁", "🎄", "⛄", "⭐" }, count = 34, speed = { 50, 120 }, size = { 22, 36 }, sway = 35, rotate = true },
	candy = { kind = "emoji", list = { "🍬", "🍭", "🍫", "🍩", "🧁" }, count = 30, speed = { 80, 170 }, size = { 24, 38 }, sway = 25, rotate = true },
	money = { kind = "emoji", list = { "💸", "💵", "💰", "💲" }, count = 32, speed = { 90, 190 }, size = { 24, 38 }, sway = 30, rotate = true },
	pizza = { kind = "emoji", list = { "🍕", "🍔", "🌭", "🍟", "🍩" }, count = 28, speed = { 80, 170 }, size = { 26, 40 }, sway = 25, rotate = true },
	hearts = { kind = "emoji", list = { "❤️", "💖", "💕", "💗", "💝" }, count = 30, speed = { 50, 110 }, size = { 22, 38 }, sway = 40 },
	starfall = { kind = "emoji", list = { "⭐", "✨", "🌟", "💫" }, count = 34, speed = { 120, 260 }, size = { 18, 34 }, sway = 10, rotate = true },
	autumn = { kind = "emoji", list = { "🍂", "🍁", "🍃" }, count = 30, speed = { 50, 110 }, size = { 24, 38 }, sway = 70, rotate = true },
	underwater = { kind = "emoji", list = { "🫧", "🐠", "🐟", "💧" }, count = 28, speed = { 50, 120 }, size = { 22, 38 }, sway = 40, up = true },
	space = { kind = "emoji", list = { "⭐", "✨", "☄️", "🪐", "🌙" }, count = 30, speed = { 30, 90 }, size = { 18, 36 }, sway = 15, rotate = true, up = true },
}

local weatherState = {}

local function makeParticle(cfg, container)
	local obj
	local sz = cfg.size and rnd:NextNumber(cfg.size[1], cfg.size[2]) or 0
	if cfg.kind == "line" then
		obj = Instance.new("Frame")
		obj.Size = UDim2.fromOffset(2, rnd:NextInteger(18, 30))
		obj.BackgroundColor3 = cfg.color
		obj.BackgroundTransparency = rnd:NextNumber(0.4, 0.75)
		obj.BorderSizePixel = 0
		obj.Rotation = cfg.angle or 0
	elseif cfg.kind == "dot" then
		obj = Instance.new("Frame")
		obj.Size = UDim2.fromOffset(sz, sz)
		obj.BackgroundColor3 = cfg.color
		obj.BackgroundTransparency = rnd:NextNumber(0.1, 0.4)
		obj.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = obj
	elseif cfg.kind == "confetti" then
		obj = Instance.new("Frame")
		obj.Size = UDim2.fromOffset(rnd:NextInteger(6, 10), rnd:NextInteger(10, 16))
		obj.BackgroundColor3 = Color3.fromHSV(rnd:NextNumber(), 0.8, 1)
		obj.BorderSizePixel = 0
	else
		obj = Instance.new("TextLabel")
		obj.BackgroundTransparency = 1
		obj.Text = cfg.list[rnd:NextInteger(1, #cfg.list)]
		obj.TextSize = sz
		obj.Font = Enum.Font.Gotham
		obj.TextColor3 = Color3.new(1, 1, 1)
		obj.Size = UDim2.fromOffset(sz * 1.4, sz * 1.4)
	end
	obj.AnchorPoint = Vector2.new(0.5, 0.5)
	obj.Parent = container
	local rotSpeed = 0
	if cfg.kind == "confetti" then
		rotSpeed = rnd:NextNumber(-300, 300)
	elseif cfg.rotate then
		rotSpeed = rnd:NextNumber(-80, 80)
	end
	return {
		obj = obj,
		speed = rnd:NextNumber(cfg.speed[1], cfg.speed[2]),
		phase = rnd:NextNumber(0, 6.28),
		rot = rnd:NextNumber(0, 360),
		rotSpeed = rotSpeed,
		x = 0,
		y = 0,
	}
end

local function stopWeather(name)
	local s = weatherState[name]
	if not s then
		return
	end
	weatherState[name] = nil
	s.conn:Disconnect()
	s.container:Destroy()
end

local function startWeather(name)
	if weatherState[name] then
		return
	end
	local cfg = WEATHER[name]
	if not cfg then
		return
	end

	local container = Instance.new("Frame")
	container.Name = name
	container.BackgroundTransparency = 1
	container.Size = UDim2.fromScale(1, 1)
	container.Parent = weatherGui

	local dir = cfg.up and -1 or 1
	local W, H = 1000, 600
	local function measure()
		local s = container.AbsoluteSize
		if s.X > 0 then
			W, H = s.X, s.Y
		end
	end
	measure()

	local parts = {}
	for i = 1, cfg.count do
		local p = makeParticle(cfg, container)
		p.x = rnd:NextNumber(0, W)
		p.y = rnd:NextNumber(0, H)
		parts[i] = p
	end

	local flash
	local nextFlash = os.clock() + rnd:NextNumber(4, 9)
	if cfg.lightning then
		flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 1
		flash.BorderSizePixel = 0
		flash.ZIndex = 5
		flash.Parent = container
	end

	local conn = RunService.RenderStepped:Connect(function(dt)
		measure()
		for _, p in parts do
			p.y += p.speed * dt * dir
			p.phase += dt
			if cfg.wind then
				p.x += cfg.wind * p.speed * dt
			end
			if dir > 0 and p.y > H + 50 then
				p.y = -50
				p.x = rnd:NextNumber(0, W)
			elseif dir < 0 and p.y < -50 then
				p.y = H + 50
				p.x = rnd:NextNumber(0, W)
			end
			if p.x > W + 50 then
				p.x = -50
			end
			local sx = p.x + (cfg.sway and math.sin(p.phase * 1.6) * cfg.sway or 0)
			p.obj.Position = UDim2.fromOffset(sx, p.y)
			if p.rotSpeed ~= 0 then
				p.rot += p.rotSpeed * dt
				p.obj.Rotation = p.rot
			end
		end
		if flash and os.clock() > nextFlash then
			nextFlash = os.clock() + rnd:NextNumber(4, 10)
			task.spawn(function()
				flash.BackgroundTransparency = 0.35
				task.wait(0.07)
				flash.BackgroundTransparency = 0.9
				task.wait(0.07)
				flash.BackgroundTransparency = 0.45
				TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
			end)
		end
	end)

	weatherState[name] = { container = container, conn = conn }
end

---------------------------------------------------------------------
-- Screen pranks
---------------------------------------------------------------------
local fxStops = {}

local function stopFx(name)
	local stop = fxStops[name]
	if stop then
		fxStops[name] = nil
		stop()
	end
end

local function clearFx()
	local names = {}
	for name in fxStops do
		table.insert(names, name)
	end
	for _, name in names do
		stopFx(name)
	end
end

local function bindCamera(bindName, fn)
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Camera.Value + 1, function()
		local cam = Workspace.CurrentCamera
		if cam then
			fn(cam)
		end
	end)
	return function()
		RunService:UnbindFromRenderStep(bindName)
	end
end

local function fullFrame(color, transparency, zindex)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency
	f.BorderSizePixel = 0
	f.ZIndex = zindex or 10
	f.Parent = fxGui
	return f
end

local function runFx(name, duration)
	if name == "clear" then
		clearFx()
		return
	end
	stopFx(name)
	if duration <= 0 then
		return
	end
	duration = math.min(duration, 120)

	local cleanup
	local bind = "AdminFX_" .. name

	if name == "blur" then
		local b = Instance.new("BlurEffect")
		b.Size = 0
		b.Parent = Lighting
		TweenService:Create(b, TweenInfo.new(0.4), { Size = 28 }):Play()
		cleanup = function()
			b:Destroy()
		end
	elseif name == "blind" then
		local f = fullFrame(Color3.new(0, 0, 0), 1, 10)
		TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 0 }):Play()
		cleanup = function()
			f:Destroy()
		end
	elseif name == "dizzy" then
		local b = Instance.new("BlurEffect")
		b.Size = 14
		b.Parent = Lighting
		local unbind = bindCamera(bind, function(cam)
			local t = os.clock()
			cam.CFrame = cam.CFrame * CFrame.Angles(0, math.sin(t * 1.7) * 0.12, math.sin(t * 2.3) * 0.22)
		end)
		cleanup = function()
			unbind()
			b:Destroy()
		end
	elseif name == "flip" then
		cleanup = bindCamera(bind, function(cam)
			cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, math.pi)
		end)
	elseif name == "spincam" then
		cleanup = bindCamera(bind, function(cam)
			cam.CFrame = cam.CFrame * CFrame.Angles(0, (os.clock() * 2.5) % (math.pi * 2), 0)
		end)
	elseif name == "shake" then
		cleanup = bindCamera(bind, function(cam)
			cam.CFrame = cam.CFrame
				* CFrame.new(rnd:NextNumber(-0.25, 0.25), rnd:NextNumber(-0.25, 0.25), 0)
				* CFrame.Angles(0, 0, rnd:NextNumber(-0.02, 0.02))
		end)
	elseif name == "rainbow" then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.8
		cc.Parent = Lighting
		local running = true
		task.spawn(function()
			local t = 0
			while running do
				t += 0.02
				cc.TintColor = Color3.fromHSV(t % 1, 0.55, 1)
				task.wait(0.03)
			end
		end)
		cleanup = function()
			running = false
			cc:Destroy()
		end
	elseif name == "reverse" then
		local controls
		pcall(function()
			controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 3)):GetControls()
		end)
		if not controls then
			return
		end
		RunService:BindToRenderStep(bind, Enum.RenderPriority.Character.Value + 1, function()
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				local mv = controls:GetMoveVector()
				if mv.Magnitude > 0 then
					hum:Move(-mv, true)
				end
			end
		end)
		cleanup = function()
			RunService:UnbindFromRenderStep(bind)
		end
	elseif name == "fisheye" or name == "tunnel" then
		local fov = name == "fisheye" and 120 or 25
		local cam0 = Workspace.CurrentCamera
		local oldFov = cam0 and cam0.FieldOfView or 70
		local unbind = bindCamera(bind, function(cam)
			cam.FieldOfView = fov
		end)
		cleanup = function()
			unbind()
			local cam = Workspace.CurrentCamera
			if cam then
				cam.FieldOfView = oldFov
			end
		end
	elseif name == "bw" then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = -1
		cc.Contrast = 0.15
		cc.Parent = Lighting
		cleanup = function()
			cc:Destroy()
		end
	elseif name == "boo" then
		duration = math.min(duration, 5)
		local f = fullFrame(Color3.new(0, 0, 0), 0, 20)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = "👻 BOO! 👻"
		l.TextScaled = true
		l.Font = Enum.Font.GothamBlack
		l.TextColor3 = Color3.fromRGB(255, 40, 40)
		l.Parent = f
		local running = true
		task.spawn(function()
			local i = 0
			while running do
				i += 1
				local even = i % 2 == 0
				f.BackgroundColor3 = even and Color3.new(0, 0, 0) or Color3.fromRGB(120, 0, 0)
				l.TextColor3 = even and Color3.fromRGB(255, 40, 40) or Color3.new(1, 1, 1)
				task.wait(0.12)
			end
		end)
		local unbind = bindCamera(bind, function(cam)
			cam.CFrame = cam.CFrame * CFrame.new(rnd:NextNumber(-0.4, 0.4), rnd:NextNumber(-0.4, 0.4), 0)
		end)
		cleanup = function()
			running = false
			unbind()
			f:Destroy()
		end
	else
		return
	end

	local stopper = function()
		cleanup()
	end
	fxStops[name] = stopper
	task.delay(duration, function()
		if fxStops[name] == stopper then
			stopFx(name)
		end
	end)
end

---------------------------------------------------------------------
-- Sounds (played locally, started by the admin panel)
---------------------------------------------------------------------
local SoundService = game:GetService("SoundService")
local activeSounds = {}

local function playAdminSound(id, opts)
	if type(id) ~= "string" or id == "" then
		return
	end
	opts = type(opts) == "table" and opts or {}
	local s = Instance.new("Sound")
	s.Name = "AdminSound"
	s.SoundId = id
	s.Volume = math.clamp(tonumber(opts.volume) or 1, 0, 10)
	s.Looped = opts.loop == true
	s.Parent = SoundService
	activeSounds[s] = true
	s.Ended:Connect(function()
		activeSounds[s] = nil
		s:Destroy()
	end)
	s:Play()
	task.delay(s.Looped and 300 or 90, function() -- safety net (also cleans up sounds that never loaded)
		if activeSounds[s] then
			activeSounds[s] = nil
			s:Destroy()
		end
	end)
end

local function stopAdminSounds()
	for s in activeSounds do
		s:Destroy()
	end
	table.clear(activeSounds)
end

---------------------------------------------------------------------
-- Countdown
---------------------------------------------------------------------
local countdownGui = makeGui("AdminCountdown", 180)
local cd = {}
do
	cd.frame = Instance.new("Frame")
	cd.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	cd.frame.Position = UDim2.fromScale(0.5, 0.3)
	cd.frame.Size = UDim2.new(0.9, 0, 0, 230)
	cd.frame.BackgroundTransparency = 1
	cd.frame.Visible = false
	cd.frame.Parent = countdownGui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 230)
	limit.Parent = cd.frame

	cd.title = Instance.new("TextLabel")
	cd.title.BackgroundTransparency = 1
	cd.title.Size = UDim2.new(1, 0, 0, 40)
	cd.title.Font = Enum.Font.GothamBold
	cd.title.TextSize = 28
	cd.title.TextColor3 = Color3.new(1, 1, 1)
	cd.title.Parent = cd.frame
	local ts = Instance.new("UIStroke")
	ts.Thickness = 2
	ts.Transparency = 0.3
	ts.Parent = cd.title

	cd.number = Instance.new("TextLabel")
	cd.number.BackgroundTransparency = 1
	cd.number.Position = UDim2.new(0, 0, 0, 44)
	cd.number.Size = UDim2.new(1, 0, 0, 170)
	cd.number.Font = Enum.Font.GothamBlack
	cd.number.TextScaled = true
	cd.number.TextColor3 = Color3.new(1, 1, 1)
	cd.number.Parent = cd.frame
	local ns = Instance.new("UIStroke")
	ns.Thickness = 4
	ns.Transparency = 0.2
	ns.Parent = cd.number
	local nl = Instance.new("UITextSizeConstraint")
	nl.MaxTextSize = 150
	nl.Parent = cd.number
	cd.scale = Instance.new("UIScale")
	cd.scale.Parent = cd.number
end

local cdToken = 0

local function stopCountdown()
	cdToken += 1
	cd.frame.Visible = false
end

local function startCountdown(data)
	if type(data) ~= "table" or type(data.endsAt) ~= "number" then
		return
	end
	cdToken += 1
	local token = cdToken
	local endsAt = data.endsAt
	cd.title.Text = tostring(data.title or "Starting in")
	cd.number.Text = ""
	cd.frame.Visible = true
	task.spawn(function()
		local lastShown
		while token == cdToken do
			local remaining = endsAt - Workspace:GetServerTimeNow()
			if remaining <= 0 then
				break
			end
			local n = math.ceil(remaining)
			if n ~= lastShown then
				lastShown = n
				cd.number.Text = tostring(n)
				cd.number.TextColor3 = n <= 3 and Color3.fromRGB(255, 80, 80) or Color3.new(1, 1, 1)
				cd.scale.Scale = 1.35
				TweenService:Create(cd.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				if n <= 10 and type(data.tick) == "string" and data.tick ~= "" then
					playAdminSound(data.tick, { volume = 0.6 })
				end
			end
			task.wait(0.05)
		end
		if token ~= cdToken then
			return
		end
		cd.title.Text = ""
		cd.number.Text = tostring(data.final or "GO!")
		cd.number.TextColor3 = Color3.fromRGB(80, 255, 140)
		cd.scale.Scale = 0.6
		TweenService:Create(cd.scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if type(data.go) == "string" and data.go ~= "" then
			playAdminSound(data.go, { volume = 0.9 })
		end
		task.wait(2.2)
		if token == cdToken then
			cd.frame.Visible = false
		end
	end)
end

---------------------------------------------------------------------
-- Polls (everyone can vote)
---------------------------------------------------------------------
local pollGui = makeGui("AdminPoll", 170)
local pollVoteRemote
task.spawn(function()
	pollVoteRemote = ReplicatedStorage:WaitForChild("AdminPollVote", 60)
end)

local pollUI = {}
local pollState = { id = nil, rows = {}, myVote = nil, dismissed = nil, token = 0, finished = false }

do
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(1, 0.5)
	f.Position = UDim2.new(1, -12, 0.45, 0)
	f.Size = UDim2.new(0.85, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.BackgroundColor3 = Color3.fromRGB(20, 24, 38)
	f.BackgroundTransparency = 0.05
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = pollGui
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 14)
	fc.Parent = f
	local fs = Instance.new("UIStroke")
	fs.Color = Color3.fromRGB(88, 125, 255)
	fs.Thickness = 2
	fs.Parent = f
	local fz = Instance.new("UISizeConstraint")
	fz.MaxSize = Vector2.new(320, math.huge)
	fz.MinSize = Vector2.new(220, 0)
	fz.Parent = f
	local fp = Instance.new("UIPadding")
	fp.PaddingTop, fp.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
	fp.PaddingLeft, fp.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	fp.Parent = f
	local fl = Instance.new("UIListLayout")
	fl.Padding = UDim.new(0, 8)
	fl.SortOrder = Enum.SortOrder.LayoutOrder
	fl.Parent = f

	local head = Instance.new("Frame")
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, 0, 0, 24)
	head.LayoutOrder = 1
	head.Parent = f
	pollUI.timer = Instance.new("TextLabel")
	pollUI.timer.BackgroundTransparency = 1
	pollUI.timer.Size = UDim2.new(1, -34, 1, 0)
	pollUI.timer.Font = Enum.Font.GothamBold
	pollUI.timer.TextSize = 13
	pollUI.timer.TextColor3 = Color3.fromRGB(120, 150, 255)
	pollUI.timer.TextXAlignment = Enum.TextXAlignment.Left
	pollUI.timer.Text = "📊 POLL"
	pollUI.timer.Parent = head
	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, 0, 0.5, 0)
	close.Size = UDim2.fromOffset(28, 28)
	close.BackgroundColor3 = Color3.fromRGB(44, 48, 66)
	close.Text = "✕"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 14
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = head
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = close
	close.MouseButton1Click:Connect(function()
		pollState.dismissed = pollState.id
		f.Visible = false
	end)

	pollUI.question = Instance.new("TextLabel")
	pollUI.question.BackgroundTransparency = 1
	pollUI.question.Size = UDim2.new(1, 0, 0, 0)
	pollUI.question.AutomaticSize = Enum.AutomaticSize.Y
	pollUI.question.Font = Enum.Font.GothamBold
	pollUI.question.TextSize = 17
	pollUI.question.TextWrapped = true
	pollUI.question.TextColor3 = Color3.fromRGB(240, 242, 248)
	pollUI.question.TextXAlignment = Enum.TextXAlignment.Left
	pollUI.question.LayoutOrder = 2
	pollUI.question.Parent = f

	pollUI.options = Instance.new("Frame")
	pollUI.options.BackgroundTransparency = 1
	pollUI.options.Size = UDim2.new(1, 0, 0, 0)
	pollUI.options.AutomaticSize = Enum.AutomaticSize.Y
	pollUI.options.LayoutOrder = 3
	pollUI.options.Parent = f
	local ol = Instance.new("UIListLayout")
	ol.Padding = UDim.new(0, 6)
	ol.SortOrder = Enum.SortOrder.LayoutOrder
	ol.Parent = pollUI.options

	pollUI.footer = Instance.new("TextLabel")
	pollUI.footer.BackgroundTransparency = 1
	pollUI.footer.Size = UDim2.new(1, 0, 0, 16)
	pollUI.footer.Font = Enum.Font.Gotham
	pollUI.footer.TextSize = 12
	pollUI.footer.TextColor3 = Color3.fromRGB(150, 160, 190)
	pollUI.footer.TextXAlignment = Enum.TextXAlignment.Left
	pollUI.footer.LayoutOrder = 4
	pollUI.footer.Parent = f
	pollUI.frame = f
end

local function paintPoll(counts, winner)
	local total = 0
	for _, c in counts do
		total += c
	end
	for i, r in pollState.rows do
		local c = counts[i] or 0
		local frac = total > 0 and c / total or 0
		TweenService:Create(r.fill, TweenInfo.new(0.3), { Size = UDim2.new(frac, 0, 1, 0) }):Play()
		r.count.Text = c .. "  •  " .. math.floor(frac * 100 + 0.5) .. "%"
		local mine = pollState.myVote == i
		r.stroke.Color = (winner == i) and Color3.fromRGB(24, 224, 130) or (mine and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(70, 80, 120))
		r.stroke.Thickness = (mine or winner == i) and 2 or 1
		r.fill.BackgroundColor3 = (winner == i) and Color3.fromRGB(24, 200, 120) or Color3.fromRGB(60, 100, 230)
	end
end

local function startPoll(data)
	if type(data) ~= "table" or type(data.options) ~= "table" then
		return
	end
	pollState.token += 1
	local token = pollState.token
	pollState.id = data.id
	pollState.myVote = nil
	pollState.dismissed = nil
	pollState.finished = false
	pollState.rows = {}
	for _, c in pollUI.options:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	pollUI.question.Text = tostring(data.question or "")
	pollUI.footer.Text = "Tap an option to vote"
	for i, name in data.options do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 44)
		b.BackgroundColor3 = Color3.fromRGB(34, 40, 62)
		b.AutoButtonColor = false
		b.Text = ""
		b.LayoutOrder = i
		b.ClipsDescendants = true
		b.Parent = pollUI.options
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 10)
		bc.Parent = b
		local bs = Instance.new("UIStroke")
		bs.Color = Color3.fromRGB(70, 80, 120)
		bs.Parent = b
		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = Color3.fromRGB(60, 100, 230)
		fill.BackgroundTransparency = 0.45
		fill.BorderSizePixel = 0
		fill.Parent = b
		local nm = Instance.new("TextLabel")
		nm.BackgroundTransparency = 1
		nm.Size = UDim2.new(1, -90, 1, 0)
		nm.Position = UDim2.new(0, 10, 0, 0)
		nm.Font = Enum.Font.GothamMedium
		nm.TextSize = 15
		nm.TextColor3 = Color3.new(1, 1, 1)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextTruncate = Enum.TextTruncate.AtEnd
		nm.Text = tostring(name)
		nm.Parent = b
		local ct = Instance.new("TextLabel")
		ct.BackgroundTransparency = 1
		ct.Size = UDim2.new(0, 84, 1, 0)
		ct.Position = UDim2.new(1, -90, 0, 0)
		ct.Font = Enum.Font.Gotham
		ct.TextSize = 12
		ct.TextColor3 = Color3.fromRGB(200, 210, 235)
		ct.TextXAlignment = Enum.TextXAlignment.Right
		ct.Parent = b
		pollState.rows[i] = { fill = fill, count = ct, stroke = bs }
		b.MouseButton1Click:Connect(function()
			if pollState.finished or pollState.id ~= data.id then
				return
			end
			pollState.myVote = i
			if pollVoteRemote then
				pollVoteRemote:FireServer(data.id, i)
			end
			paintPoll(data.counts or {}, nil)
			pollUI.footer.Text = "Voted: " .. tostring(name) .. " (tap another to change)"
		end)
	end
	data.counts = data.counts or {}
	paintPoll(data.counts, nil)
	pollUI.frame.Visible = true
	task.spawn(function()
		while token == pollState.token and not pollState.finished do
			local left = math.max(0, math.ceil((data.endsAt or 0) - Workspace:GetServerTimeNow()))
			pollUI.timer.Text = "📊 POLL  •  " .. left .. "s left"
			task.wait(0.5)
		end
	end)
end

local function endPoll(data)
	if type(data) ~= "table" or data.id ~= pollState.id then
		return
	end
	pollState.finished = true
	local token = pollState.token
	paintPoll(data.counts or {}, data.winner)
	pollUI.timer.Text = "📊 POLL RESULTS"
	if data.winner and data.options then
		pollUI.footer.Text = "Winner: " .. tostring(data.options[data.winner])
	elseif data.tie then
		pollUI.footer.Text = "It's a tie!"
	else
		pollUI.footer.Text = "Nobody voted."
	end
	if pollState.dismissed ~= data.id then
		pollUI.frame.Visible = true
		task.delay(9, function()
			if token == pollState.token then
				pollUI.frame.Visible = false
			end
		end)
	end
end

local function handlePoll(kind, data)
	if kind == "start" then
		startPoll(data)
	elseif kind == "update" then
		if type(data) == "table" and data.id == pollState.id and not pollState.finished then
			paintPoll(data.counts or {}, nil)
		end
	elseif kind == "end" then
		endPoll(data)
	end
end

---------------------------------------------------------------------
-- FPS + ping in the top bar (shown to EVERY player)
-- The panel button itself is only created for admins (AdminPanelClient).
---------------------------------------------------------------------
do
	local GuiService = game:GetService("GuiService")
	local GAP, PILL_W = 8, 82
	local GREEN, ORANGE, RED = Color3.fromRGB(24, 224, 130), Color3.fromRGB(245, 166, 35), Color3.fromRGB(255, 59, 83)

	local statsGui = makeGui("AdminStats", 98)
	local function makePill(name)
		local f = Instance.new("Frame")
		f.Name = name
		f.Size = UDim2.fromOffset(PILL_W, 44)
		f.BackgroundColor3 = Color3.fromRGB(18, 18, 21)
		f.BackgroundTransparency = 0.3
		f.Parent = statsGui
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
		l.Parent = f
		return f, l, c
	end
	local pingPill, pingLabel, pingCorner = makePill("PingCounter")
	local fpsPill, fpsLabel, fpsCorner = makePill("FpsCounter")
	pingLabel.Text = "-- ms"
	fpsLabel.Text = "-- FPS"

	local function updatePing()
		local ping = player:GetAttribute("AdminPing")
		if type(ping) == "number" then
			pingLabel.Text = ping .. " ms"
			pingLabel.TextColor3 = ping <= 100 and GREEN or (ping <= 200 and ORANGE or RED)
		else
			pingLabel.Text = "-- ms"
		end
	end
	updatePing()
	player:GetAttributeChangedSignal("AdminPing"):Connect(updatePing)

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

	-- sit at the right end of the free space inside Roblox's top bar (same row as the other icons)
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
	place()
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	end)
	playerGui.ChildAdded:Connect(function()
		task.defer(place)
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			place()
		end
	end)
end

---------------------------------------------------------------------
-- Events from the server
---------------------------------------------------------------------
fxEvent.OnClientEvent:Connect(function(kind, name, value)
	if type(name) ~= "string" then
		return
	end
	if kind == "weather" then
		if value then
			startWeather(name)
		else
			stopWeather(name)
		end
	elseif kind == "fx" then
		runFx(name, tonumber(value) or 8)
	elseif kind == "sound" then
		playAdminSound(name, value)
	elseif kind == "stopsound" then
		stopAdminSounds()
	elseif kind == "countdown" then
		if name == "start" then
			startCountdown(value)
		else
			stopCountdown()
		end
	elseif kind == "poll" then
		handlePoll(name, value)
	end
end)
