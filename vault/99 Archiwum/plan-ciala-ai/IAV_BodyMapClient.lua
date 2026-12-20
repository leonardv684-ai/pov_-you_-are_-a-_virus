--[[
	IAV_BodyMapClient - Studio-only test controls for the I AM A VIRUS body map prototype.
	B or the BODY MAP button opens the menu: overview of the standing body, fast travel to
	all 20 regions (all unlocked in test mode), Rescue, and Back to Game.
	Station pads in the regions ride the virus through tubes and lifts.
	Left Chamber 1 in the Lungs runs the wind test (local updraft, 40% less gravity, local only).
	Nothing here saves campaign progress or changes global gravity or wind.
]]
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local map = workspace:WaitForChild("IAV_BodyMap", 60)
if not map then
	warn("[IAV] Workspace.IAV_BodyMap was not found; body map test controls are disabled.")
	return
end
local regionsFolder = map:WaitForChild("Regions")
local overviewFolder = map:WaitForChild("Overview")
local overviewCam = overviewFolder:WaitForChild("OverviewCamera")
local overviewStand = overviewFolder:WaitForChild("OverviewStand")

local state = {
	mode = "Game", -- Game | Overview | Body
	region = nil,
	savedCFrame = nil,
	riding = false,
	armed = true,
	offPadTime = 0,
	windStart = nil,
	savedDensity = nil,
	savedFov = nil,
}

local function setMode(mode)
	state.mode = mode
	player:SetAttribute("IAV_Mode", mode)
end
setMode("Game")

local function getChar()
	local char = player.Character
	if not char then return nil end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then return nil end
	return char, hrp, hum
end

-- Regions and stations -----------------------------------------------------------
local regions = {}
local function refreshRegions()
	regions = {}
	for _, r in ipairs(regionsFolder:GetChildren()) do
		if r:IsA("Model") and r:GetAttribute("RegionNumber") then table.insert(regions, r) end
	end
	table.sort(regions, function(a, b) return a:GetAttribute("RegionNumber") < b:GetAttribute("RegionNumber") end)
end
refreshRegions()

local pads, landings = {}, {}
local function refreshStations()
	pads, landings = {}, {}
	for _, d in ipairs(regionsFolder:GetDescendants()) do
		if d:IsA("BasePart") then
			if d:GetAttribute("IAV_Station") then
				table.insert(pads, d)
			elseif d.Name:sub(1, 8) == "Landing_" then
				landings[d:GetAttribute("ConnId") .. "_" .. d:GetAttribute("Side")] = d
			end
		end
	end
end
refreshStations()

local function regionOf(inst)
	local m = inst
	while m and m.Parent ~= regionsFolder do m = m.Parent end
	return m
end
local function arrivalOf(regionModel)
	local markers = regionModel:FindFirstChild("Markers")
	return markers and markers:FindFirstChild("Arrival")
end

-- Region labels are shown in the overview only ---------------------------------------
local function setRegionLabels(on)
	for _, d in ipairs(regionsFolder:GetDescendants()) do
		if d:IsA("BillboardGui") and d.Name == "RegionLabel" then d.Enabled = on end
	end
end
setRegionLabels(false)

-- Wind test ------------------------------------------------------------------------
local windZone = map:FindFirstChild("WindZone", true)
local windEmitter = windZone and windZone.Parent:FindFirstChild("WindEmitter")
local streaks = windEmitter and windEmitter:FindFirstChildOfClass("ParticleEmitter")

local function cleanupWind()
	state.windStart = nil
	if streaks then streaks.Enabled = false end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		for _, c in ipairs(hrp:GetChildren()) do
			if c.Name == "IAV_WindForce" or c.Name == "IAV_WindAttachment" then c:Destroy() end
		end
	end
	player:SetAttribute("IAV_WindActive", false)
end

local function insideWind(pos)
	if not windZone then return false end
	local rel = windZone.CFrame:PointToObjectSpace(pos)
	local hs = windZone.Size / 2
	return Vector2.new(rel.X, rel.Z).Magnitude <= math.min(hs.X, hs.Z) and math.abs(rel.Y) <= hs.Y
end

local function updateWind(hrp, now)
	if state.riding or not insideWind(hrp.Position) then
		if state.windStart then cleanupWind() end
		return
	end
	if not state.windStart then
		state.windStart = now
		if streaks then streaks.Enabled = true end -- airflow is shown first...
	end
	if now - state.windStart < (windZone:GetAttribute("UpdraftDelay") or 1) then return end
	-- ...and one second later the gentle updraft starts (one force only, never stacked)
	local vf = hrp:FindFirstChild("IAV_WindForce")
	if not vf then
		local att = Instance.new("Attachment"); att.Name = "IAV_WindAttachment"; att.Parent = hrp
		vf = Instance.new("VectorForce")
		vf.Name = "IAV_WindForce"
		vf.Attachment0 = att
		vf.RelativeTo = Enum.ActuatorRelativeTo.World
		vf.ApplyAtCenterOfMass = true
		vf.Parent = hrp
		player:SetAttribute("IAV_WindActive", true)
	end
	local g = workspace.Gravity
	local mass = hrp.AssemblyMass
	local height = hrp.Position.Y - (windZone:GetAttribute("FloorY") or 0)
	local lowGravity = windZone:GetAttribute("GravityReduction") or 0.4 -- 40% less gravity in this chamber
	local updraft
	if height < 22 then updraft = 0.75 elseif height < 30 then updraft = 0.6 else updraft = 0.45 end
	updraft = updraft or 0.6
	if hrp.AssemblyLinearVelocity.Y > 14 then updraft = 0.3 end
	vf.Force = Vector3.new(0, mass * g * (lowGravity + updraft), 0)
	player:SetAttribute("IAV_WindHeight", math.floor(height * 10) / 10)
end

-- Camera and atmosphere ---------------------------------------------------------------
local miniModel
local function restoreAtmosphere()
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm and state.savedDensity then atm.Density = state.savedDensity end
	state.savedDensity = nil
end
local function cameraToGame()
	pcall(function() RunService:UnbindFromRenderStep("IAV_OverviewCamera") end)
	if miniModel then miniModel.Parent = nil end
	local cam = workspace.CurrentCamera
	local _, _, hum = getChar()
	cam.CameraType = Enum.CameraType.Custom
	if hum then cam.CameraSubject = hum end
	if state.savedFov then cam.FieldOfView = state.savedFov; state.savedFov = nil end
	restoreAtmosphere()
	setRegionLabels(false)
end

-- Movement -----------------------------------------------------------------------------
local car
local function stopRide()
	state.riding = false
	if car then car:Destroy(); car = nil end
	local _, hrp = getChar()
	if hrp then hrp.Anchored = false end
end

-- Markers and landings sit 3 studs above the floor; the virus root rests about 1.5 above it.
-- Placing it at floor + 1.9 avoids a fall and landing on every teleport.
local REST_DROP = Vector3.new(0, 1.1, 0)
local function placeAt(cf, exact)
	local char, hrp = getChar()
	if not char then return false end
	cleanupWind()
	stopRide()
	-- move the root part, not the model pivot: the virus model has no PrimaryPart and its pivot is far from the body
	hrp.CFrame = exact and cf or (cf - REST_DROP)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	state.armed = false
	return true
end

local function saveReturnPoint()
	if state.mode == "Game" then
		local _, hrp = getChar()
		if hrp then state.savedCFrame = hrp.CFrame end
	end
end

local statusLabel -- set by the UI
local function setStatus(text)
	player:SetAttribute("IAV_Status", text)
	if statusLabel then statusLabel.Text = text end
end

local function goToRegion(regionModel)
	local arrival = regionModel and arrivalOf(regionModel)
	if not arrival then return false end
	saveReturnPoint()
	if not placeAt(arrival.CFrame) then return false end
	setMode("Body")
	state.region = regionModel
	player:SetAttribute("IAV_Region", regionModel.Name)
	cameraToGame()
	setStatus("In: " .. regionModel:GetAttribute("DisplayName"))
	return true
end

-- Overview miniature: low graphics quality only draws about 500 studs, so the 1000-stud body
-- cannot be seen whole from one camera. The overview shows a local 1:4 copy (never saved, never replicated).
local ORIGIN = overviewCam.Position - Vector3.new(0, 500, 960)
local MINI_SCALE = 0.25
local MINI_ORIGIN = ORIGIN + Vector3.new(0, 2000, 0)
local function getMini()
	if miniModel then return miniModel end
	local m = Instance.new("Model")
	m.Name = "IAV_OverviewMiniature"
	local function add(inst)
		if inst then inst:Clone().Parent = m end
	end
	add(map.Body:FindFirstChild("Silhouette"))
	for _, r in ipairs(regionsFolder:GetChildren()) do
		local holder = Instance.new("Model")
		holder.Name = r.Name
		local g = r:FindFirstChild("Geometry"); if g then g:Clone().Parent = holder end
		local it = r:FindFirstChild("Interior"); if it then it:Clone().Parent = holder end
		local mk = r:FindFirstChild("Markers")
		local la = mk and mk:FindFirstChild("LabelAnchor"); if la then la:Clone().Parent = holder end
		holder.Parent = m
	end
	for _, c in ipairs(map.Connections:GetChildren()) do add(c:FindFirstChild("Tube")) end
	local floor = Instance.new("Part")
	floor.Name = "MiniGround"; floor.Anchored = true; floor.Size = Vector3.new(700, 2, 700)
	floor.CFrame = CFrame.new(ORIGIN + Vector3.new(0, -1, 60)); floor.Color = Color3.fromRGB(52, 40, 58); floor.Material = Enum.Material.Slate
	floor.Parent = m
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false
			if d.Name == "SafetyBarrier" or d.Name == "ChamberWall" or d.Name == "ChamberCeiling" then d.Transparency = 1 end
		elseif d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		elseif d:IsA("BillboardGui") and d.Name ~= "RegionLabel" then
			d:Destroy()
		end
	end
	m.WorldPivot = CFrame.new(ORIGIN)
	m:ScaleTo(MINI_SCALE)
	m:PivotTo(CFrame.new(MINI_ORIGIN))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BillboardGui") then d.Enabled = true; d.MaxDistance = 2000 end
	end
	miniModel = m
	return m
end
local function miniCameraCFrame()
	local h = 1000 * MINI_SCALE
	return CFrame.lookAt(MINI_ORIGIN + Vector3.new(0, h / 2, 250), MINI_ORIGIN + Vector3.new(0, h / 2, 0))
end

local function enterOverview()
	saveReturnPoint()
	if not placeAt(overviewStand.CFrame) then return false end
	setMode("Overview")
	state.region = nil
	player:SetAttribute("IAV_Region", "")
	local cam = workspace.CurrentCamera
	if not state.savedFov then state.savedFov = cam.FieldOfView end
	getMini().Parent = workspace
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = miniCameraCFrame()
	cam.FieldOfView = overviewCam:GetAttribute("FieldOfView") or 70
	-- the game's own camera code may reset the camera, so hold the overview every frame while it is open
	pcall(function() RunService:UnbindFromRenderStep("IAV_OverviewCamera") end)
	RunService:BindToRenderStep("IAV_OverviewCamera", Enum.RenderPriority.Camera.Value + 10, function()
		local c = workspace.CurrentCamera
		if c.CameraType ~= Enum.CameraType.Scriptable then c.CameraType = Enum.CameraType.Scriptable end
		c.CFrame = miniCameraCFrame()
		c.FieldOfView = overviewCam:GetAttribute("FieldOfView") or 70
	end)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		if not state.savedDensity then state.savedDensity = atm.Density end
		atm.Density = 0.05 -- local only, restored when the overview closes
	end
	-- labels are shown on the miniature; the full-size labels stay hidden
	setStatus("Overview: choose a region")
	return true
end

local function exitToGame()
	cleanupWind()
	stopRide()
	if state.mode ~= "Game" and state.savedCFrame then placeAt(state.savedCFrame, true) end
	setMode("Game")
	state.region = nil
	player:SetAttribute("IAV_Region", "")
	cameraToGame()
	setStatus("Back in the game")
	return true
end

local function rescue()
	cleanupWind()
	stopRide()
	local char, hrp = getChar()
	if not char then return false end
	if state.mode == "Body" and state.region then
		return goToRegion(state.region)
	elseif state.mode == "Overview" then
		return enterOverview()
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	setStatus("Rescue: you are safe")
	return true
end

-- Rides along tubes, slides and lifts -------------------------------------------------------
local function buildRide(pad)
	local id, side = pad:GetAttribute("ConnId"), pad:GetAttribute("Side")
	local conn = map.Connections:FindFirstChild(id)
	if not conn then return nil end
	local via = {}
	local path = conn:FindFirstChild("Path")
	if path then
		local wps = path:GetChildren()
		table.sort(wps, function(a, b) return tonumber(a.Name:sub(3)) < tonumber(b.Name:sub(3)) end)
		for _, w in ipairs(wps) do table.insert(via, w.Position) end
	end
	local other = side == "A" and "B" or "A"
	if side == "B" then
		local rev = {}
		for i = #via, 1, -1 do table.insert(rev, via[i]) end
		via = rev
	end
	local destPad
	for _, p in ipairs(pads) do
		if p:GetAttribute("ConnId") == id and p:GetAttribute("Side") == other then destPad = p end
	end
	local destLand = landings[id .. "_" .. other]
	if not destLand then return nil end
	local pts = { pad.Position + Vector3.new(0, 4, 0) }
	for _, v in ipairs(via) do table.insert(pts, v) end
	if destPad then table.insert(pts, destPad.Position + Vector3.new(0, 4, 0)) end
	table.insert(pts, destLand.Position)
	return pts, destLand, conn:GetAttribute("Kind")
end

local function ride(pad)
	local pts, destLand, kind = buildRide(pad)
	local char, hrp = getChar()
	if not pts or not char then return false end
	cleanupWind()
	state.riding = true
	state.armed = false
	player:SetAttribute("IAV_Riding", pad:GetAttribute("ConnId"))
	local total, lens = 0, {}
	for i = 1, #pts - 1 do lens[i] = (pts[i + 1] - pts[i]).Magnitude; total += lens[i] end
	local speed = (kind == "Lift") and 160 or 140
	local duration = math.max(1.2, total / speed)
	hrp.Anchored = true
	car = Instance.new("Part")
	car.Name = "IAV_RideCapsule"
	car.Shape = Enum.PartType.Ball
	car.Size = Vector3.new(8, 8, 8)
	car.Material = Enum.Material.Neon
	car.Color = (kind == "Lift") and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 220, 120)
	car.Transparency = 0.7
	car.Anchored, car.CanCollide, car.CanQuery, car.CanTouch, car.CastShadow = true, false, false, false, false
	car.Parent = workspace
	local t0 = os.clock()
	while state.riding do
		local alpha = math.clamp((os.clock() - t0) / duration, 0, 1)
		local dist = alpha * total
		local pos, dir = pts[#pts], Vector3.zAxis
		for i = 1, #lens do
			if dist <= lens[i] or i == #lens then
				local a = lens[i] > 0 and math.clamp(dist / lens[i], 0, 1) or 1
				pos = pts[i]:Lerp(pts[i + 1], a)
				dir = pts[i + 1] - pts[i]
				break
			end
			dist -= lens[i]
		end
		local flat = Vector3.new(dir.X, 0, dir.Z)
		local look = flat.Magnitude > 0.1 and flat.Unit or hrp.CFrame.LookVector
		hrp.CFrame = CFrame.lookAt(pos, pos + look)
		car.CFrame = CFrame.new(pos)
		if alpha >= 1 then break end
		RunService.Heartbeat:Wait()
		if not getChar() then break end
	end
	local ok = state.riding and getChar() ~= nil
	stopRide()
	player:SetAttribute("IAV_Riding", "")
	if ok then
		local _, hrp2 = getChar()
		hrp2.CFrame = CFrame.new(destLand.Position - REST_DROP) * hrp2.CFrame.Rotation
		hrp2.AssemblyLinearVelocity = Vector3.zero
		local reg = regionOf(destLand)
		if reg then
			state.region = reg
			player:SetAttribute("IAV_Region", reg.Name)
			setStatus("In: " .. reg:GetAttribute("DisplayName"))
		end
		setMode("Body")
	end
	state.armed = false
	return ok
end

local function padUnder(pos)
	for _, pad in ipairs(pads) do
		local rel = pad.CFrame:PointToObjectSpace(pos)
		local hs = pad.Size / 2
		if math.abs(rel.X) <= hs.X and math.abs(rel.Z) <= hs.Z and rel.Y > -1 and rel.Y < 7 then return pad end
	end
end

RunService.Heartbeat:Connect(function()
	local _, hrp = getChar()
	if not hrp then return end
	local now = os.clock()
	updateWind(hrp, now)
	if state.riding then return end
	local pad = padUnder(hrp.Position)
	if pad then
		if state.armed then task.spawn(ride, pad) end
	else
		if not state.armed and now - state.offPadTime > 0.25 then state.armed = true end
		state.offPadTime = state.armed and state.offPadTime or now
	end
end)

-- UI (all text in English) ----------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "IAV_BodyMapGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = p end
local function button(parent, text, size, pos, color)
	local b = Instance.new("TextButton")
	b.Size = size; b.Position = pos or UDim2.new()
	b.BackgroundColor3 = color or Color3.fromRGB(45, 40, 70)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = text
	b.AutoButtonColor = true
	corner(b)
	local tc = Instance.new("UITextSizeConstraint"); tc.MaxTextSize = 17; tc.Parent = b
	local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 6); p.PaddingRight = UDim.new(0, 6); p.PaddingTop = UDim.new(0, 4); p.PaddingBottom = UDim.new(0, 4); p.Parent = b
	b.Parent = parent
	return b
end

local openBtn = button(gui, "BODY MAP (B)", UDim2.fromOffset(150, 38), UDim2.new(1, -162, 0, 64), Color3.fromRGB(150, 40, 70))
openBtn.Name = "BodyMapButton"
local quickRescue = button(gui, "RESCUE", UDim2.fromOffset(150, 32), UDim2.new(1, -162, 0, 108), Color3.fromRGB(40, 120, 80))
quickRescue.Name = "QuickRescue"
quickRescue.Visible = false

local panel = Instance.new("Frame")
panel.Name = "BodyMapPanel"
panel.Size = UDim2.fromOffset(560, 430)
panel.Position = UDim2.new(0.5, -280, 0.5, -215)
panel.BackgroundColor3 = Color3.fromRGB(18, 14, 30)
panel.BackgroundTransparency = 0.08
panel.Visible = false
panel.Parent = gui
corner(panel, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 32); title.Position = UDim2.fromOffset(10, 8)
title.BackgroundTransparency = 1; title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBlack; title.TextScaled = true; title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "BODY MAP - Test Mode"
title.Parent = panel
local sub = Instance.new("TextLabel")
sub.Size = UDim2.new(1, -20, 0, 18); sub.Position = UDim2.fromOffset(10, 40)
sub.BackgroundTransparency = 1; sub.TextColor3 = Color3.fromRGB(190, 180, 220)
sub.Font = Enum.Font.Gotham; sub.TextScaled = true; sub.TextXAlignment = Enum.TextXAlignment.Left
sub.Text = "All regions are unlocked for testing. No campaign progress is saved."
sub.Parent = panel

local grid = Instance.new("Frame")
grid.Size = UDim2.new(1, -20, 0, 270); grid.Position = UDim2.fromOffset(10, 66)
grid.BackgroundTransparency = 1
grid.Parent = panel
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.fromOffset(130, 46); layout.CellPadding = UDim2.fromOffset(6, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid

local function closePanel() panel.Visible = false end
for _, r in ipairs(regions) do
	local b = button(grid, string.format("%02d %s", r:GetAttribute("RegionNumber"), r:GetAttribute("DisplayName")), UDim2.new(), nil, Color3.fromRGB(60, 45, 95))
	b.Name = "Go_" .. r.Name
	b.LayoutOrder = r:GetAttribute("RegionNumber")
	b.Activated:Connect(function() goToRegion(r); closePanel() end)
end

local row = Instance.new("Frame")
row.Size = UDim2.new(1, -20, 0, 40); row.Position = UDim2.new(0, 10, 1, -88)
row.BackgroundTransparency = 1
row.Parent = panel
local rl = Instance.new("UIListLayout"); rl.FillDirection = Enum.FillDirection.Horizontal; rl.Padding = UDim.new(0, 8); rl.Parent = row
local bOverview = button(row, "Overview", UDim2.fromOffset(126, 40), nil, Color3.fromRGB(70, 90, 160)); bOverview.Name = "OverviewButton"
local bRescue = button(row, "Rescue", UDim2.fromOffset(126, 40), nil, Color3.fromRGB(40, 120, 80)); bRescue.Name = "RescueButton"
local bExit = button(row, "Back to Game", UDim2.fromOffset(150, 40), nil, Color3.fromRGB(150, 60, 50)); bExit.Name = "BackToGameButton"
local bClose = button(row, "Close", UDim2.fromOffset(110, 40), nil, Color3.fromRGB(70, 70, 80)); bClose.Name = "CloseButton"

statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.Size = UDim2.new(1, -20, 0, 22); statusLabel.Position = UDim2.new(0, 10, 1, -40)
statusLabel.BackgroundTransparency = 1; statusLabel.TextColor3 = Color3.fromRGB(255, 220, 120)
statusLabel.Font = Enum.Font.GothamMedium; statusLabel.TextScaled = true; statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Text = "Press B or BODY MAP to open this menu."
statusLabel.Parent = panel

bOverview.Activated:Connect(function() enterOverview() end)
bRescue.Activated:Connect(function() rescue(); closePanel() end)
bExit.Activated:Connect(function() exitToGame(); closePanel() end)
bClose.Activated:Connect(closePanel)
quickRescue.Activated:Connect(function() rescue() end)

local function togglePanel()
	panel.Visible = not panel.Visible
end
openBtn.Activated:Connect(togglePanel)

player:GetAttributeChangedSignal("IAV_Mode"):Connect(function()
	quickRescue.Visible = state.mode ~= "Game"
end)

-- B shortcut through the Input Action System (falls back to UserInputService if unavailable)
local okInput = pcall(function()
	local ctx = Instance.new("InputContext")
	ctx.Name = "IAV_BodyMapInput"
	local act = Instance.new("InputAction")
	act.Name = "ToggleBodyMap"
	act.Parent = ctx
	local bind = Instance.new("InputBinding")
	bind.Name = "KeyboardB"
	bind.KeyCode = Enum.KeyCode.B
	bind.Parent = act
	act.Pressed:Connect(function()
		if UserInputService:GetFocusedTextBox() then return end
		togglePanel()
	end)
	ctx.Parent = game:GetService("ReplicatedStorage")
end)
if not okInput then
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then togglePanel() end
	end)
end

-- Death or reset: drop every test effect and return the camera to the game
local function onCharacter(char)
	cleanupWind()
	state.riding = false
	if car then car:Destroy(); car = nil end
	if state.mode ~= "Game" then
		setMode("Game")
		state.region = nil
		player:SetAttribute("IAV_Region", "")
	end
	task.defer(cameraToGame)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then hum.Died:Connect(function() cleanupWind(); state.riding = false end) end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then task.spawn(onCharacter, player.Character) end

-- Test hook for automated checks in Studio (local to this client)
local hook = Instance.new("BindableFunction")
hook.Name = "IAV_TestCommand"
hook.OnInvoke = function(cmd, arg)
	if cmd == "overview" then return enterOverview()
	elseif cmd == "go" then refreshRegions(); return goToRegion(regionsFolder:FindFirstChild(arg))
	elseif cmd == "exit" then return exitToGame()
	elseif cmd == "rescue" then return rescue()
	elseif cmd == "toggle" then togglePanel(); return panel.Visible
	elseif cmd == "padcount" then return #pads
	end
	return nil
end
hook.Parent = player

