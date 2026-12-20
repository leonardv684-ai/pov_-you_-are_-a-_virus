--[[
	IAV_BodyMapBuilder  (I AM A VIRUS - body map prototype)
	Builds Workspace.IAV_BodyMap in Edit mode. Safe to run again:
	anything that already exists (by name) is skipped, so hand edits are kept.
	Usage (command bar):  require(game.ServerStorage.IAV_BodyMapBuilder:Clone()).Build()
]]
local B = {}
local O = Vector3.new(3000, 0, 0) -- body origin: ground under the feet, far from the original maps
B.ORIGIN = O
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local function V(x, y, z) return Vector3.new(x, y, z) end

local root
local function apply(p, props) if props then for k, v in pairs(props) do p[k] = v end end end
local function newPart(parent, name, cf, size, color, props, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	apply(p, props)
	p.Parent = parent
	return p
end
local function decor(extra)
	local t = { CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false }
	if extra then for k, v in pairs(extra) do t[k] = v end end
	return t
end
local function block(parent, name, c, size, color, props) return newPart(parent, name, CFrame.new(O + c), size, color, props) end
local function dblock(parent, name, c, size, color, extra) return newPart(parent, name, CFrame.new(O + c), size, color, decor(extra)) end
local function ell(parent, name, c, size, color, extra)
	local p = newPart(parent, name, CFrame.new(O + c), size, color, decor(extra))
	local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Sphere; m.Parent = p
	return p
end
local function cyl(parent, name, a, b, d, color, extra)
	local A, Bp = O + a, O + b
	local dir = Bp - A
	local up = math.abs(dir.Unit.Y) > 0.98 and Vector3.zAxis or Vector3.yAxis
	local cf = CFrame.lookAt((A + Bp) / 2, Bp, up) * CFrame.Angles(0, math.rad(90), 0)
	local p = newPart(parent, name, cf, Vector3.new(dir.Magnitude, d, d), color, decor(extra))
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function light(parent, c, range, color, brightness)
	local p = dblock(parent, "RegionLight", c, V(1, 1, 1), WHITE, { Transparency = 1 })
	local l = Instance.new("PointLight")
	l.Range = range or 55; l.Brightness = brightness or 1.3; l.Color = color or C(255, 232, 222); l.Shadows = false
	l.Parent = p
	return p
end
local function billboard(adornee, text, o)
	o = o or {}
	local bb = Instance.new("BillboardGui")
	bb.Name = o.name or "Label"
	bb.Size = UDim2.fromOffset(o.w or 200, o.h or 34)
	bb.StudsOffsetWorldSpace = o.offset or Vector3.zero
	bb.MaxDistance = o.maxDistance or 160
	bb.AlwaysOnTop = o.onTop or false
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = o.bg or C(18, 16, 28)
	t.BackgroundTransparency = o.bgT or 0.2
	t.TextColor3 = o.fg or WHITE
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.Text = text
	t.Parent = bb
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 8); corner.Parent = t
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 6); pad.PaddingRight = UDim.new(0, 6); pad.Parent = t
	bb.Adornee = adornee
	bb.Parent = adornee
	return bb
end
local function sign(parent, name, c, text, o)
	local a = dblock(parent, name, c, V(1, 1, 1), WHITE, { Transparency = 1 })
	billboard(a, text, o)
	return a
end

-- Walkable floor made of rectangles {x0,x1,z0,z1} (relative). Invisible safety barriers are added
-- on every exposed edge; 'openings' are rectangles where an edge must stay open (ramps, bridges).
local function walkArea(parent, name, y, rects, color, openings, barrierH)
	local f = Instance.new("Folder"); f.Name = name; f.Parent = parent
	for _, r in ipairs(rects) do
		block(f, "Floor", V((r[1] + r[2]) / 2, y - 1, (r[3] + r[4]) / 2), V(r[2] - r[1], 2, r[4] - r[3]), color)
	end
	openings = openings or {}
	local H = barrierH or 14
	local function inside(x, z, list)
		for _, r in ipairs(list) do
			if x >= r[1] - 0.01 and x <= r[2] + 0.01 and z >= r[3] - 0.01 and z <= r[4] + 0.01 then return true end
		end
		return false
	end
	local function emit(x0, z0, x1, z1)
		local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
		if len < 0.5 then return end
		local size = (math.abs(x1 - x0) < 0.01) and V(1, H, len) or V(len, H, 1)
		block(f, "SafetyBarrier", V((x0 + x1) / 2, y + H / 2, (z0 + z1) / 2), size, WHITE, { Transparency = 1, CastShadow = false })
	end
	for _, r in ipairs(rects) do
		local edges = {
			{ r[1], r[3], r[2], r[3], 0, -1 }, { r[1], r[4], r[2], r[4], 0, 1 },
			{ r[1], r[3], r[1], r[4], -1, 0 }, { r[2], r[3], r[2], r[4], 1, 0 },
		}
		for _, e in ipairs(edges) do
			local x0, z0, x1, z1, nx, nz = e[1], e[2], e[3], e[4], e[5], e[6]
			local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
			local n = math.max(1, math.floor(len + 0.5))
			local runStart = nil
			for i = 0, n do
				local exposed = false
				if i < n then
					local t = (i + 0.5) / n
					local ox, oz = x0 + (x1 - x0) * t + nx * 0.5, z0 + (z1 - z0) * t + nz * 0.5
					exposed = not inside(ox, oz, rects) and not inside(ox, oz, openings)
				end
				if exposed and not runStart then runStart = i end
				if (not exposed) and runStart then
					local t0, t1 = runStart / n, i / n
					emit(x0 + (x1 - x0) * t0, z0 + (z1 - z0) * t0, x0 + (x1 - x0) * t1, z0 + (z1 - z0) * t1)
					runStart = nil
				end
			end
		end
	end
	return f
end

-- Walkable ramp between two points on its top surface (relative), with side barriers.
local function ramp(parent, name, a, b, width, color, noSides)
	local A, Bp = O + a, O + b
	local len = (Bp - A).Magnitude
	local cf = CFrame.lookAt((A + Bp) / 2, Bp)
	local p = newPart(parent, name, cf * CFrame.new(0, -0.75, 0), V(width, 1.5, len + 1.5), color)
	if not noSides then
		for _, s in ipairs({ -1, 1 }) do
			newPart(parent, "SafetyBarrier", cf * CFrame.new(s * (width / 2 + 0.5), 6, 0), V(1, 14, len + 1.5), WHITE, { Transparency = 1, CastShadow = false })
		end
	end
	return p
end

-- Floor chevrons that point along the route.
local function arrows(parent, from, to, color)
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local len = d.Magnitude
	if len < 8 then return end
	local u = d.Unit
	local n = math.max(1, math.floor(len / 12))
	for i = 1, n do
		local p = from + d * (i / (n + 1))
		local pos = O + V(p.X, from.Y + 0.12, p.Z)
		local base = CFrame.lookAt(pos, pos + u)
		for _, s in ipairs({ -1, 1 }) do
			newPart(parent, "RouteArrow", base * CFrame.new(s * 1.1, 0, 0.6) * CFrame.Angles(0, math.rad(35 * s), 0), V(0.9, 0.2, 4), color or C(255, 205, 60), decor({ Material = Enum.Material.Neon }))
		end
	end
end
local MAIN_ARROW = C(255, 205, 60)
local SIDE_ARROW = C(90, 220, 255)

-- Region model --------------------------------------------------------------
local function region(num, id, display)
	local name = string.format("%02d_%s", num, id)
	if root.Regions:FindFirstChild(name) then return nil end
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	m:SetAttribute("RegionId", id)
	m:SetAttribute("RegionNumber", num)
	m:SetAttribute("DisplayName", display)
	for _, f in ipairs({ "Geometry", "Interior", "Stations", "Markers", "FutureGameplay" }) do
		local x = Instance.new("Folder"); x.Name = f; x.Parent = m
	end
	return m
end
local function finish(m, arrival, facing, entry, exit, labelPos, playSpace)
	local function marker(n, pos, color)
		local cf = CFrame.lookAt(O + pos + V(0, 3, 0), O + pos + V(0, 3, 0) + (facing or V(0, 0, 1)))
		local p = newPart(m.Markers, n, cf, V(3, 5, 3), color, decor({ Transparency = 1 }))
		return p
	end
	local arr = marker("Arrival", arrival, C(80, 255, 120))
	arr:SetAttribute("SafeArrival", true)
	marker("Entry", entry, C(80, 160, 255))
	marker("Exit", exit, C(255, 120, 80))
	local anchor = dblock(m.Markers, "LabelAnchor", labelPos, V(1, 1, 1), WHITE, { Transparency = 1 })
	billboard(anchor, string.format("%02d  %s", m:GetAttribute("RegionNumber"), m:GetAttribute("DisplayName")),
		{ name = "RegionLabel", w = 170, h = 26, maxDistance = 4000, onTop = false, bg = C(25, 20, 45), bgT = 0.1 })
	local space = dblock(m.FutureGameplay, "GameplaySpace", playSpace[1], playSpace[2], C(255, 255, 255), { Transparency = 1 })
	space:SetAttribute("Note", "Reserved volume for future puzzles, enemies and items.")
	m.PrimaryPart = arr
	m.Parent = root.Regions
end

-- Body silhouette -------------------------------------------------------------
local SKIN = C(236, 190, 162)
local BONE = C(236, 228, 205)
local function buildBody()
	if root.Body:FindFirstChild("Silhouette") then return end
	local f = Instance.new("Model"); f.Name = "Silhouette"
	local T = { Transparency = 0.62 }
	-- head: back half only, so the face side is open (cutaway)
	ell(f, "HeadBack", V(0, 925, -32), V(166, 182, 112), SKIN, T)
	ell(f, "Jaw", V(0, 865, 6), V(124, 56, 104), SKIN, { Transparency = 0.82 })
	for _, s in ipairs({ -1, 1 }) do ell(f, "Ear", V(s * 86, 928, -12), V(16, 44, 30), SKIN, T) end
	cyl(f, "Neck", V(0, 785, -18), V(0, 852, -18), 86, SKIN, T)
	-- torso: back shell (front open to show the organs)
	ell(f, "ChestBack", V(0, 705, -34), V(322, 205, 96), SKIN, T)
	ell(f, "AbdomenBack", V(0, 575, -32), V(242, 190, 92), SKIN, T)
	ell(f, "PelvisBack", V(0, 478, -26), V(252, 122, 104), SKIN, T)
	for _, s in ipairs({ -1, 1 }) do
		-- person's right is -X (viewer's left when looking at the face)
		local side = s < 0 and "Right" or "Left"
		ell(f, side .. "Shoulder", V(s * 152, 764, -12), V(92, 72, 82), SKIN, T)
		cyl(f, side .. "UpperArm", V(s * 165, 765, 0), V(s * 180, 612, 0), 70, SKIN, T)
		ell(f, side .. "Elbow", V(s * 180, 610, 0), V(66, 66, 66), SKIN, T)
		cyl(f, side .. "Forearm", V(s * 180, 610, 0), V(s * 184, 462, 6), 58, SKIN, T)
		ell(f, side .. "Wrist", V(s * 184, 462, 6), V(48, 50, 56), SKIN, T)
		-- hand hangs beside the thigh: thin in X so the palm faces the thigh, fingers point down
		ell(f, side .. "Hand", V(s * 185, 415, 8), V(40, 100, 80), SKIN, T)
		for i, dz in ipairs({ -24, -8, 8, 24 }) do
			cyl(f, side .. "Finger" .. i, V(s * 185, 370, 8 + dz), V(s * 186, 322, 10 + dz), 15, SKIN, T)
		end
		cyl(f, side .. "Thumb", V(s * 185, 432, 44), V(s * 183, 392, 58), 16, SKIN, T)
		cyl(f, side .. "Thigh", V(s * 55, 476, 0), V(s * 55, 255, 6), 98, SKIN, T)
		ell(f, side .. "Knee", V(s * 55, 250, 8), V(92, 92, 92), SKIN, T)
		cyl(f, side .. "Shin", V(s * 55, 250, 8), V(s * 55, 48, 10), 76, SKIN, T)
		ell(f, side .. "Ankle", V(s * 55, 45, 12), V(60, 60, 60), SKIN, T)
		-- foot flat on the ground (bottom at Y = 0), toes forward (+Z)
		ell(f, side .. "Foot", V(s * 55, 18, 32), V(62, 36, 128), SKIN, T)
		for i = 0, 4 do
			ell(f, side .. "Toe" .. (i + 1), V(s * (36 + i * 9.5), 12, 92 - i * 2), V(12, 14, 16), SKIN, { Transparency = 0.5 })
		end
	end
	-- skeleton hints
	local spine = Instance.new("Model"); spine.Name = "Spine"; spine.Parent = f
	for y = 470, 862, 18 do
		dblock(spine, "Vertebra", V(0, y, -58), V(26, 11, 22), BONE)
		dblock(spine, "Disc", V(0, y + 9, -58), V(20, 6, 18), C(210, 200, 175))
	end
	ell(f, "Pelvis", V(0, 470, -30), V(190, 60, 70), BONE, { Transparency = 0.55 })
	for i = 0, 5 do
		local y = 760 - i * 26
		for _, s in ipairs({ -1, 1 }) do
			cyl(f, "Rib", V(s * 8, y, -60), V(s * (120 - i * 4), y - 14, -20), 7, BONE, { Transparency = 0.45 })
		end
	end
	f.Parent = root.Body
end

local function buildGroundAndOverview()
	if not root.Ground:FindFirstChild("Ground") then
		block(root.Ground, "Ground", V(0, -1, 60), V(1600, 2, 1600), C(52, 40, 58), { Material = Enum.Material.Slate })
	end
	if not root.Overview:FindFirstChild("OverviewCamera") then
		local cam = newPart(root.Overview, "OverviewCamera", CFrame.lookAt(O + V(0, 500, 960), O + V(0, 500, 0)), V(2, 2, 2), C(255, 255, 0), decor({ Transparency = 1 }))
		cam:SetAttribute("FieldOfView", 70)
		cam:SetAttribute("Note", "Front view: camera on +Z looking toward -Z, centered at half the body height.")
		local stand = dblock(root.Overview, "OverviewStand", V(0, 3, 720), V(4, 4, 4), WHITE, { Transparency = 1 })
		stand:SetAttribute("Note", "Where the virus waits safely while the overview camera is active.")
		sign(root.Overview, "OverviewSign", V(0, 14, 700), "BODY MAP - press B to choose a region", { w = 320, h = 40, maxDistance = 400 })
	end
end

-- Regions --------------------------------------------------------------------------
local function buildRegions()
	local m
	-- 01 MOUTH ------------------------------------------------------------------
	m = region(1, "Mouth", "Mouth")
	if m then
		local g, it = m.Geometry, m.Interior
		ell(g, "MouthCavity", V(0, 874, 52), V(104, 44, 76), C(150, 42, 58), { Transparency = 0.25 })
		for row, y in ipairs({ 884, 869 }) do
			for i = 0, 11 do
				local a = math.rad(-78 + i * (156 / 11))
				local x, z = math.sin(a) * 41, 50 + math.cos(a) * 34
				newPart(g, row == 1 and "UpperTooth" or "LowerTooth", CFrame.new(O + V(x, y, z)) * CFrame.Angles(0, a, 0), V(7, 9, 5), C(246, 246, 236), decor())
			end
		end
		walkArea(it, "MouthFloor", 868, { { -45, 45, 25, 80 }, { 45, 57, 40, 52 } }, C(170, 60, 75), { { 57, 58, 40, 52 } })
		block(it, "TongueBridge", V(0, 869.5, 50), V(30, 3, 32), C(222, 104, 118))
		ramp(it, "TongueRampBack", V(0, 868, 26), V(0, 871, 34), 30, C(222, 104, 118), true)
		ramp(it, "TongueRampFront", V(0, 871, 66), V(0, 868, 74), 30, C(222, 104, 118), true)
		for _, s in ipairs({ -1, 1 }) do -- side ramps so the virus can walk onto the tongue from either side
			local c = O + V(s * 19, 869.5, 50)
			newPart(it, "TongueSideRamp", CFrame.lookAt(c, c + V(s, 0, 0)), V(32, 3, 8), C(222, 104, 118), nil, "WedgePart")
		end
		-- side passage to the nose: short upward ramp, then a bridge back over the cheek
		local sp = Instance.new("Folder"); sp.Name = "SidePassageToNose"; sp.Parent = it
		ramp(sp, "SidePassageRamp", V(57, 868, 46), V(107, 893, 46), 12, C(190, 90, 100))
		walkArea(sp, "SidePassageUpper", 893, { { 107, 119, 40, 52 }, { 20, 119, 52, 64 } }, C(190, 90, 100), { { 106, 107, 40, 52 }, { -22, 22, 55, 95 }, { 19, 20, 52, 64 } })
		cyl(g, "SidePassageTube", V(57, 876, 46), V(107, 901, 46), 20, C(200, 120, 130), { Transparency = 0.75 })
		cyl(g, "SidePassageTube", V(119, 901, 58), V(18, 901, 58), 20, C(200, 120, 130), { Transparency = 0.75 })
		for i, z in ipairs({ 43, 49 }) do
			local pl = dblock(g, "PlankMarker" .. i, V(50, 873 + i * 2, z), V(1.2, 10, 5), C(130, 85, 45))
			pl:SetAttribute("Note", "Future integration point: breakable planks that open the path to the nose.")
		end
		sign(g, "PlankSign", V(51, 884, 46), "Planks (future)", { w = 140, h = 26, maxDistance = 80 })
		sign(g, "PassageSign", V(52, 878, 46), "Side Passage to Nose", { w = 190, h = 30, maxDistance = 120 })
		arrows(g, V(-30, 868, 60), V(51, 868, 46), MAIN_ARROW)
		arrows(g, V(113, 893, 58), V(22, 893, 58), MAIN_ARROW)
		light(g, V(0, 882, 55), 60)
		light(g, V(80, 900, 55), 50)
		finish(m, V(-30, 868, 60), V(1, 0, 0), V(-30, 868, 60), V(51, 868, 46), V(-60, 870, 140), { V(0, 880, 52), V(90, 24, 55) })
	end

	-- 02 NOSE ---------------------------------------------------------------------
	m = region(2, "Nose", "Nose")
	if m then
		local g, it = m.Geometry, m.Interior
		ell(g, "NoseShell", V(0, 902, 84), V(58, 64, 54), C(232, 162, 152), { Transparency = 0.35 })
		for _, s in ipairs({ -1, 1 }) do cyl(g, "NasalPassage", V(s * 11, 897, 60), V(s * 11, 895, 106), 16, C(175, 72, 84), { Transparency = 0.4 }) end
		walkArea(it, "NoseFloor", 893, { { -22, 22, 55, 95 } }, C(205, 120, 125), { { 20, 119, 52, 64 }, { 22, 23, 52, 64 } })
		-- ledge toward the eyes (decor steps climbing the back wall)
		for i = 0, 3 do dblock(g, "LedgeToEyes", V(-12, 897 + i * 6, 53 - i * 1.5), V(12, 1.2, 4), C(190, 110, 115)) end
		-- sword niche: recess in the side wall, future home of the embedded sword
		dblock(g, "SwordNiche", V(23.5, 900, 76), V(3, 14, 16), C(80, 28, 40))
		local sw = newPart(g, "SwordMarker", CFrame.new(O + V(22.6, 900, 76)) * CFrame.Angles(0, 0, math.rad(12)), V(0.8, 11, 1.4), C(190, 195, 205), decor({ Material = Enum.Material.Metal }))
		sw:SetAttribute("Note", "Future integration point: the sword embedded in a side surface.")
		sign(g, "SwordSign", V(18, 909, 76), "Sword Niche", { w = 120, h = 24, maxDistance = 70 })
		light(g, V(0, 905, 75), 50)
		finish(m, V(0, 893, 72), V(0, 0, -1), V(21, 893, 58), V(12, 893, 85), V(0, 905, 150), { V(0, 905, 75), V(44, 24, 40) })
	end

	-- 03 LUNGS ----------------------------------------------------------------------
	m = region(3, "Lungs", "Lungs")
	if m then
		local g, it = m.Geometry, m.Interior
		local LUNG = C(240, 158, 172)
		ell(g, "RightLung", V(-72, 690, 10), V(108, 165, 98), LUNG, { Transparency = 0.45 })
		ell(g, "LeftLung", V(76, 698, 6), V(100, 150, 92), LUNG, { Transparency = 0.45 })
		cyl(g, "Trachea", V(0, 800, 15), V(0, 745, 15), 24, C(232, 205, 205))
		for i = 0, 6 do cyl(g, "TracheaRing", V(0, 750 + i * 7, 15), V(0, 751.2 + i * 7, 15), 26, C(250, 235, 235)) end
		cyl(g, "CentralFork", V(0, 745, 15), V(-45, 712, 12), 18, C(232, 205, 205))
		cyl(g, "CentralFork", V(0, 745, 15), V(45, 712, 12), 18, C(232, 205, 205))
		for _, s in ipairs({ -1, 1 }) do
			cyl(g, "Bronchus", V(s * 45, 712, 12), V(s * 70, 745, 20), 9, C(232, 205, 205), { Transparency = 0.2 })
			cyl(g, "Bronchus", V(s * 45, 712, 12), V(s * 90, 690, 8), 9, C(232, 205, 205), { Transparency = 0.2 })
		end
		walkArea(it, "LungFloors", 665, { { -115, -30, -25, 45 }, { -30, 35, -25, 6 }, { 35, 118, -25, 40 } }, C(214, 122, 138))
		-- two loops of four hollow chambers
		local rc = { V(-100, 678, 22), V(-55, 678, 22), V(-55, 678, -8), V(-100, 678, -8) }
		for i, p in ipairs(rc) do
			ell(g, "RightChamber" .. i, p, V(26, 26, 26), C(252, 196, 202), { Transparency = 0.55 })
			sign(g, "RightChamberSign" .. i, p + V(0, 16, 0), "Right Chamber " .. i, { w = 130, h = 22, maxDistance = 70 })
		end
		local lc = { V(100, 678, 22), V(100, 678, -10), V(62, 678, -12) }
		for i, p in ipairs(lc) do
			ell(g, "LeftChamber" .. (i + 1), p, V(26, 26, 26), C(252, 196, 202), { Transparency = 0.55 })
			sign(g, "LeftChamberSign" .. (i + 1), p + V(0, 16, 0), "Left Chamber " .. (i + 1), { w = 130, h = 22, maxDistance = 70 })
		end
		for i = 1, 4 do
			local a, b2 = rc[i], rc[i % 4 + 1]
			cyl(g, "ChamberLoop", a - V(0, 12.5, 0), b2 - V(0, 12.5, 0), 3, C(255, 170, 185), { Material = Enum.Material.Neon, Transparency = 0.3 })
		end
		-- left chamber 1 = wind test chamber
		local wc = Instance.new("Model"); wc.Name = "WindTestChamber"; wc.Parent = it
		local center, r, H = V(62, 665, 22), 13, 46
		for k = 0, 11 do
			local ang = math.rad(k * 30)
			local dirz = math.cos(ang)
			if dirz > -0.8 then -- leave the side facing -Z open: that is the doorway
				local pos = O + center + V(math.sin(ang) * r, H / 2, math.cos(ang) * r)
				newPart(wc, "ChamberWall", CFrame.lookAt(pos, O + center + V(0, H / 2, 0)), V(7.2, H, 1), WHITE, { Transparency = 1, CastShadow = false })
			end
		end
		block(wc, "ChamberCeiling", center + V(0, H + 0.5, 0), V(30, 1, 30), WHITE, { Transparency = 1, CastShadow = false })
		cyl(wc, "ChamberGlass", center, center + V(0, H, 0), 27, C(200, 232, 255), { Transparency = 0.82 })
		for _, s in ipairs({ -1, 1 }) do
			cyl(wc, "DoorFrame", center + V(s * 6.5, 0, -11), center + V(s * 6.5, 16, -11), 1.2, C(120, 230, 255), { Material = Enum.Material.Neon })
		end
		cyl(wc, "DoorFrame", center + V(-6.5, 16, -11), center + V(6.5, 16, -11), 1.2, C(120, 230, 255), { Material = Enum.Material.Neon })
		local zone = dblock(wc, "WindZone", center + V(0, H / 2, 0), V(23, H, 23), WHITE, { Transparency = 1 })
		zone:SetAttribute("FloorY", 665)
		zone:SetAttribute("GravityReduction", 0.4)
		zone:SetAttribute("UpdraftDelay", 1)
		local em = dblock(wc, "WindEmitter", center + V(0, 0.3, 0), V(20, 0.2, 20), WHITE, { Transparency = 1 })
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "AirflowStreaks"
		pe.Enabled = false
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Rate = 70
		pe.Lifetime = NumberRange.new(0.9, 1.3)
		pe.Speed = NumberRange.new(34, 46)
		pe.SpreadAngle = Vector2.new(6, 6)
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
		pe.Size = NumberSequence.new(0.35)
		pe.Squash = NumberSequence.new(-2.5)
		pe.LightEmission = 1
		pe.Color = ColorSequence.new(C(200, 240, 255))
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(1, 1) })
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Parent = em
		sign(wc, "WindSign", center + V(0, 20, -12), "Left Chamber 1: Wind Test", { w = 210, h = 28, maxDistance = 90, bg = C(20, 60, 90) })
		light(g, V(-70, 690, 10), 60)
		light(g, V(75, 690, 10), 60)
		arrows(g, V(-14, 665, -17), V(-95, 665, 28), MAIN_ARROW)
		finish(m, V(-60, 665, 10), V(-1, 0, 0), V(0, 665, -17), V(-95, 665, 35), V(-150, 700, 140), { V(0, 690, 10), V(230, 60, 70) })
	end

	-- 04 BLOODSTREAM ------------------------------------------------------------
	m = region(4, "Bloodstream", "Bloodstream")
	if m then
		local g, it = m.Geometry, m.Interior
		local RED, BLUE = C(205, 35, 50), C(55, 85, 205)
		walkArea(it, "VesselFloor", 595, { { -110, 110, 70, 86 }, { -88, -72, 40, 70 }, { 72, 88, 40, 70 } }, C(150, 30, 40))
		cyl(g, "RedTunnel", V(-114, 603, 78), V(114, 603, 78), 24, RED, { Transparency = 0.65 })
		cyl(g, "RedBranch", V(-80, 603, 38), V(-80, 603, 78), 21, RED, { Transparency = 0.65 })
		cyl(g, "RedBranch", V(80, 603, 38), V(80, 603, 78), 21, RED, { Transparency = 0.65 })
		cyl(g, "BlueTunnel", V(-114, 600, 96), V(114, 600, 96), 12, BLUE, { Transparency = 0.25 })
		-- branching red (arteries) and blue (veins) vessels through the whole body
		local vs = Instance.new("Folder"); vs.Name = "BodyVessels"; vs.Parent = g
		local function vessel(a, b2, d, col) cyl(vs, "Vessel", a, b2, d, col, { Transparency = 0.15 }) end
		vessel(V(30, 680, 40), V(10, 735, 10), 14, RED)
		vessel(V(10, 735, 10), V(4, 720, -40), 14, RED)
		vessel(V(4, 720, -40), V(4, 480, -40), 13, RED)
		vessel(V(-18, 700, 20), V(-18, 480, -30), 12, BLUE)
		for _, s in ipairs({ -1, 1 }) do
			vessel(V(4, 480, -40), V(s * 52, 455, -8), 9, RED)
			vessel(V(s * 52, 455, -8), V(s * 58, 60, 18), 7, RED)
			vessel(V(-18, 480, -30), V(s * 60, 455, -14), 8, BLUE)
			vessel(V(s * 60, 455, -14), V(s * 63, 60, 12), 6, BLUE)
			vessel(V(10, 735, 10), V(s * 160, 770, 4), 7, RED)
			vessel(V(s * 160, 770, 4), V(s * 186, 440, 20), 5, RED)
			vessel(V(s * 166, 772, -8), V(s * 190, 440, -4), 5, BLUE)
			vessel(V(s * 14, 735, 14), V(s * 24, 905, 8), 6, RED)
			vessel(V(s * 26, 735, 0), V(s * 34, 900, -14), 6, BLUE)
			vessel(V(s * 72, 600, 74), V(s * 120, 560, 40), 6, RED)
		end
		sign(g, "JunctionSign", V(0, 609, 78), "JUNCTION: Lungs / Heart / Lymph Nodes", { w = 300, h = 30, maxDistance = 120, bg = C(90, 20, 30) })
		arrows(g, V(-86, 595, 78), V(80, 595, 78), MAIN_ARROW)
		arrows(g, V(80, 595, 78), V(80, 595, 56), MAIN_ARROW)
		light(g, V(-60, 606, 78), 60, C(255, 200, 200))
		light(g, V(60, 606, 78), 60, C(255, 200, 200))
		finish(m, V(-60, 595, 78), V(1, 0, 0), V(-100, 595, 78), V(80, 595, 48), V(150, 600, 140), { V(0, 605, 70), V(220, 22, 40) })
	end

	-- 05 HEART ----------------------------------------------------------------------
	m = region(5, "Heart", "Heart")
	if m then
		local g, it = m.Geometry, m.Interior
		ell(g, "HeartShell", V(28, 640, 40), V(92, 96, 78), C(188, 36, 52), { Transparency = 0.35 })
		cyl(g, "AortaArch", V(36, 684, 36), V(18, 712, 20), 14, C(205, 35, 50))
		walkArea(it, "HeartFloor", 625, { { -5, 65, 12, 68 } }, C(150, 30, 45))
		local WALL = C(135, 26, 40)
		block(it, "Septum", V(30, 632, 15), V(2, 14, 6), WALL)
		block(it, "Septum", V(30, 632, 47), V(2, 14, 42), WALL)
		block(it, "ValveWall", V(1.5, 632, 40), V(13, 14, 2), WALL)
		block(it, "ValveWall", V(30, 632, 40), V(28, 14, 2), WALL)
		block(it, "ValveWall", V(58.5, 632, 40), V(13, 14, 2), WALL)
		local function valve(name, c, alongX)
			local off = alongX and V(4, 0, 0) or V(0, 0, 4)
			cyl(g, name, c - off, c - off + V(0, 12, 0), 1.4, C(255, 205, 215), { Material = Enum.Material.Neon })
			cyl(g, name, c + off, c + off + V(0, 12, 0), 1.4, C(255, 205, 215), { Material = Enum.Material.Neon })
			cyl(g, name, c - off + V(0, 12, 0), c + off + V(0, 12, 0), 1.4, C(255, 205, 215), { Material = Enum.Material.Neon })
			sign(g, name .. "Sign", c + V(0, 15, 0), name, { w = 120, h = 22, maxDistance = 60 })
		end
		valve("Tricuspid Valve", V(12, 625, 40), true)
		valve("Mitral Valve", V(48, 625, 40), true)
		valve("Atrial Door", V(30, 625, 22), false)
		sign(g, "RoomSign", V(10, 636, 22), "Right Atrium", { w = 120, h = 22, maxDistance = 70 })
		sign(g, "RoomSign", V(10, 636, 58), "Right Ventricle", { w = 130, h = 22, maxDistance = 70 })
		sign(g, "RoomSign", V(50, 636, 22), "Left Atrium", { w = 120, h = 22, maxDistance = 70 })
		sign(g, "RoomSign", V(50, 636, 58), "Left Ventricle", { w = 130, h = 22, maxDistance = 70 })
		arrows(g, V(18, 625, 28), V(30, 625, 22), MAIN_ARROW)
		arrows(g, V(36, 625, 22), V(48, 625, 34), MAIN_ARROW)
		arrows(g, V(48, 625, 44), V(55, 625, 54), MAIN_ARROW)
		light(g, V(28, 640, 40), 60, C(255, 190, 190))
		finish(m, V(18, 625, 30), V(1, 0, 0), V(5, 625, 20), V(55, 625, 58), V(60, 650, 145), { V(30, 640, 40), V(70, 30, 56) })
	end

	-- 06 STOMACH --------------------------------------------------------------------
	m = region(6, "Stomach", "Stomach")
	if m then
		local g, it = m.Geometry, m.Interior
		ell(g, "StomachBody", V(60, 558, 35), V(92, 80, 70), C(236, 146, 168), { Transparency = 0.35 })
		ell(g, "StomachTop", V(25, 578, 30), V(40, 46, 40), C(236, 146, 168), { Transparency = 0.35 })
		cyl(g, "Esophagus", V(18, 600, 25), V(0, 790, 10), 14, C(225, 150, 160), { Transparency = 0.3 })
		walkArea(it, "StomachFloor", 540, { { 15, 100, 10, 60 } }, C(215, 120, 140))
		block(it, "FoodPlatform", V(40, 541, 35), V(10, 2, 10), C(120, 200, 90))
		block(it, "FoodPlatform", V(75, 541.5, 35), V(10, 3, 10), C(240, 200, 80))
		dblock(g, "FoodBlob", V(40, 544, 35), V(5, 4, 6), C(150, 220, 110))
		dblock(g, "FoodBlob", V(75, 545.5, 35), V(6, 4, 5), C(250, 215, 100))
		sign(g, "JunctionSign", V(57, 556, 35), "JUNCTION: Liver / Pancreas / Intestines / Spleen", { w = 330, h = 30, maxDistance = 120, bg = C(90, 30, 60) })
		arrows(g, V(22, 540, 30), V(93, 540, 44), MAIN_ARROW)
		light(g, V(57, 556, 35), 60)
		finish(m, V(40, 540, 24), V(1, 0, 0), V(22, 540, 17), V(93, 540, 52), V(190, 560, 140), { V(57, 555, 35), V(80, 30, 46) })
	end

	-- 07 KIDNEYS --------------------------------------------------------------------
	m = region(7, "Kidneys", "Kidneys")
	if m then
		local g, it = m.Geometry, m.Interior
		for _, s in ipairs({ -1, 1 }) do
			ell(g, s < 0 and "RightKidney" or "LeftKidney", V(s * 55, 515, -45), V(44, 64, 34), C(152, 56, 62), { Transparency = 0.35 })
			ell(g, "KidneyLobe", V(s * 64, 515, -50), V(28, 40, 26), C(152, 56, 62), { Transparency = 0.35 })
			cyl(g, "Ureter", V(s * 40, 500, -40), V(s * 20, 440, -10), 5, C(235, 215, 140))
		end
		walkArea(it, "KidneyFloors", 505, {
			{ -75, -35, -60, -30 }, { -35, -15, -45, -37 }, { -15, -7, -60, -37 }, { -7, 7, -60, -52 },
			{ 7, 15, -60, -37 }, { 15, 35, -45, -37 }, { 35, 75, -60, -30 } }, C(130, 48, 56))
		cyl(g, "ChannelTube", V(35, 510, -41), V(-35, 510, -41), 12, C(170, 80, 90), { Transparency = 0.8 })
		local path = { V(46, 505, -40), V(25, 505, -41), V(11, 505, -48), V(0, 505, -56), V(-11, 505, -48), V(-25, 505, -41), V(-46, 505, -40) }
		for i = 1, #path - 1 do arrows(g, path[i], path[i + 1], MAIN_ARROW) end
		sign(g, "ChannelSign", V(0, 516, -56), "Winding Channel", { w = 150, h = 24, maxDistance = 80 })
		light(g, V(-55, 520, -45), 45); light(g, V(55, 520, -45), 45)
		finish(m, V(48, 505, -52), V(-1, 0, 0), V(60, 505, -40), V(-60, 505, -40), V(-200, 500, 140), { V(0, 515, -45), V(150, 25, 30) })
	end

	-- 08 ARMS AND HANDS ----------------------------------------------------------------
	m = region(8, "ArmsAndHands", "Arms and Hands")
	if m then
		local g, it = m.Geometry, m.Interior
		walkArea(it, "RightPalm", 400, { { -205, -165, -32, 48 } }, C(225, 170, 145))
		walkArea(it, "LeftPalm", 400, { { 165, 205, -32, 48 } }, C(225, 170, 145))
		for _, s in ipairs({ -1, 1 }) do
			for i, dz in ipairs({ -24, -8, 8, 24 }) do
				dblock(g, "FingerPath", V(s * 185 + (dz / 4), 400.1, 8), V(1.5, 0.2, 70), C(255, 235, 210), { Material = Enum.Material.Neon, Transparency = 0.4 })
			end
			sign(g, "FingerSign", V(s * 185, 410, -28), "Finger Paths", { w = 120, h = 22, maxDistance = 70 })
		end
		arrows(g, V(-176, 400, 16), V(-193, 400, 8), MAIN_ARROW)
		arrows(g, V(178, 400, 8), V(185, 400, -18), MAIN_ARROW)
		light(g, V(-185, 412, 8), 50); light(g, V(185, 412, 8), 50)
		finish(m, V(-176, 400, 16), V(0, 0, -1), V(-185, 400, -24), V(185, 400, -24), V(-260, 420, 140), { V(0, 410, 8), V(400, 20, 80) })
	end

	-- 09 LEGS AND FEET ---------------------------------------------------------------
	m = region(9, "LegsAndFeet", "Legs and Feet")
	if m then
		local g, it = m.Geometry, m.Interior
		walkArea(it, "KneePlatforms", 245, { { -80, -30, -20, 35 }, { -30, 30, 0, 16 }, { 30, 80, -20, 35 } }, C(200, 150, 130))
		walkArea(it, "RightFoot", 14, { { -77, -33, -10, 88 } }, C(220, 168, 140))
		walkArea(it, "LeftFoot", 14, { { 33, 77, -10, 88 } }, C(220, 168, 140))
		for _, s in ipairs({ -1, 1 }) do
			ell(g, "Kneecap", V(s * 55, 262, 50), V(36, 40, 14), BONE, { Transparency = 0.25 })
			arrows(g, V(s * 55, 14, 14), V(s * 55, 14, 84), SIDE_ARROW)
			sign(g, "ToesSign", V(s * 55, 24, 84), "Toes", { w = 70, h = 22, maxDistance = 80 })
		end
		sign(g, "BridgeSign", V(0, 256, 8), "Knee Bridge", { w = 120, h = 22, maxDistance = 80 })
		arrows(g, V(-48, 245, 10), V(-6, 245, 8), MAIN_ARROW)
		light(g, V(-55, 256, 8), 50); light(g, V(55, 256, 8), 50); light(g, V(-55, 26, 40), 45); light(g, V(55, 26, 40), 45)
		finish(m, V(-40, 245, 4), V(1, 0, 0), V(-55, 245, 25), V(0, 245, 8), V(-150, 250, 140), { V(0, 140, 30), V(170, 240, 100) })
	end

	-- 10 BRAIN --------------------------------------------------------------------
	m = region(10, "Brain", "Brain")
	if m then
		local g, it = m.Geometry, m.Interior
		local rng = Random.new(10)
		for _, s in ipairs({ -1, 1 }) do
			local c = V(s * 33, 968, -8)
			ell(g, s < 0 and "RightHemisphere" or "LeftHemisphere", c, V(72, 64, 124), C(232, 166, 176), { Transparency = 0.3 })
			for k = 1, 16 do
				local th, ph = rng:NextNumber(-1.2, 1.2), rng:NextNumber(0.25, 1.3)
				local p = c + V(math.sin(th) * 34 * math.sin(ph), 30 * math.cos(ph), math.cos(th) * 58 * math.sin(ph))
				ell(g, "Fold", p, V(16, 7, 22), C(214, 140, 156), { Transparency = 0.2 })
			end
		end
		ell(g, "Cerebellum", V(0, 941, -78), V(82, 38, 42), C(208, 128, 150), { Transparency = 0.35 })
		for i = 0, 3 do cyl(g, "CerebellumFold", V(-36, 932 + i * 5, -96), V(36, 932 + i * 5, -96), 2, C(180, 100, 125)) end
		cyl(g, "Brainstem", V(0, 928, -62), V(0, 852, -42), 24, C(226, 172, 162), { Transparency = 0.2 })
		walkArea(it, "BrainFloor", 955, { { -55, 55, -40, 35 } }, C(215, 150, 165), { { -7, 7, -41, -40 } })
		ramp(it, "BrainstemRamp", V(0, 955, -40), V(0, 935, -68), 14, C(226, 172, 162))
		walkArea(it, "CerebellumFloor", 935, { { -25, 25, -88, -68 } }, C(200, 130, 150), { { -7, 7, -68, -67 } })
		sign(g, "RampSign", V(0, 950, -54), "Brainstem Ramp", { w = 140, h = 24, maxDistance = 80 })
		light(g, V(0, 966, 0), 60); light(g, V(0, 944, -78), 40)
		finish(m, V(20, 955, 10), V(0, 0, 1), V(-30, 955, -20), V(20, 955, 10), V(120, 985, 140), { V(0, 965, -20), V(100, 30, 100) })
	end

	-- 11 EYES -----------------------------------------------------------------------
	m = region(11, "Eyes", "Eyes")
	if m then
		local g, it = m.Geometry, m.Interior
		for _, s in ipairs({ -1, 1 }) do
			ell(g, s < 0 and "RightEye" or "LeftEye", V(s * 38, 935, 60), V(46, 46, 46), C(248, 248, 252), { Transparency = 0.3 })
			cyl(g, "IrisRing", V(s * 38, 935, 82), V(s * 38, 935, 84.5), 26, C(60, 120, 205), { Material = Enum.Material.Neon })
			cyl(g, "Pupil", V(s * 38, 935, 84.5), V(s * 38, 935, 85.3), 11, C(15, 15, 20))
		end
		walkArea(it, "EyeFloor", 920, { { -65, 65, 45, 75 } }, C(225, 215, 220))
		light(g, V(0, 932, 60), 60)
		finish(m, V(-30, 920, 60), V(1, 0, 0), V(0, 920, 60), V(0, 920, 60), V(-120, 950, 140), { V(0, 935, 60), V(130, 30, 30) })
	end

	-- 12 INNER EAR ------------------------------------------------------------------
	m = region(12, "InnerEar", "Inner Ear")
	if m then
		local g, it = m.Geometry, m.Interior
		local BONEY = C(245, 212, 150)
		for i = 0, 28 do
			local a, r = i * 0.5, 15 - i * 0.42
			ell(g, "Cochlea", V(-128, 936 + math.sin(a) * r, -10 + math.cos(a) * r), V(4.5, 4.5, 4.5), BONEY)
		end
		local function loop(center, axis)
			local n = 16
			for k = 0, n - 1 do
				local a1, a2 = k / n * math.pi * 2, (k + 1) / n * math.pi * 2
				local function pt(a)
					if axis == "X" then return center + V(0, math.sin(a) * 11, math.cos(a) * 11) end
					if axis == "Y" then return center + V(math.sin(a) * 11, 0, math.cos(a) * 11) end
					return center + V(math.sin(a) * 11, math.cos(a) * 11, 0)
				end
				cyl(g, "SemicircularLoop", pt(a1), pt(a2), 2.4, C(250, 220, 165))
			end
		end
		loop(V(-104, 948, -14), "X"); loop(V(-104, 948, -14), "Y"); loop(V(-104, 948, -14), "Z")
		walkArea(it, "EarFloor", 922, { { -125, -82, -30, 10 } }, C(220, 190, 150))
		light(g, V(-104, 935, -10), 50)
		finish(m, V(-95, 922, 0), V(0, 0, 1), V(-115, 922, -20), V(-115, 922, -20), V(-200, 960, 140), { V(-104, 935, -10), V(43, 30, 40) })
	end

	-- 13 LIVER ----------------------------------------------------------------------
	m = region(13, "Liver", "Liver")
	if m then
		local g, it = m.Geometry, m.Interior
		local w = newPart(g, "LiverWedge", CFrame.new(O + V(-64, 562, 20)) * CFrame.Angles(0, math.rad(-90), 0), V(90, 66, 128), C(112, 28, 36), decor({ Transparency = 0.35 }), "WedgePart")
		ell(g, "LiverLobe", V(-36, 556, 24), V(70, 46, 72), C(112, 28, 36), { Transparency = 0.35 })
		ell(g, "Gallbladder", V(-28, 540, 56), V(14, 20, 14), C(110, 160, 70), { Transparency = 0.2 })
		walkArea(it, "LiverFloor", 545, { { -115, -10, -15, 55 } }, C(95, 25, 32))
		light(g, V(-60, 556, 20), 60, C(255, 200, 190))
		finish(m, V(-60, 545, 20), V(1, 0, 0), V(-25, 545, 45), V(-25, 545, 45), V(-200, 560, 140), { V(-62, 560, 20), V(100, 30, 66) })
	end

	-- 14 PANCREAS -------------------------------------------------------------------
	m = region(14, "Pancreas", "Pancreas")
	if m then
		local g, it = m.Geometry, m.Interior
		cyl(g, "PancreasBody", V(-14, 531, -25), V(90, 529, -25), 28, C(236, 186, 82), { Transparency = 0.4 })
		ell(g, "PancreasHead", V(-10, 531, -24), V(30, 34, 30), C(236, 186, 82), { Transparency = 0.4 })
		walkArea(it, "PancreasFloor", 525, { { -10, 85, -35, -15 } }, C(215, 165, 70))
		sign(g, "SideAccessSign", V(80, 537, -25), "Side Access", { w = 110, h = 22, maxDistance = 70 })
		light(g, V(35, 534, -25), 55, C(255, 230, 180))
		finish(m, V(30, 525, -25), V(1, 0, 0), V(80, 525, -25), V(80, 525, -25), V(100, 515, 140), { V(37, 532, -25), V(90, 14, 18) })
	end

	-- 15 INTESTINES ----------------------------------------------------------------
	m = region(15, "Intestines", "Intestines")
	if m then
		local g, it = m.Geometry, m.Interior
		local rects = {
			{ -95, 95, -10, 4 }, { -95, 95, 56, 70 }, { -95, -81, -10, 70 }, { 81, 95, -10, 70 },
			{ -50, 50, 12, 24 }, { -50, 50, 36, 48 }, { -50, -38, 12, 48 }, { 38, 50, 12, 48 },
			{ -81, -50, 26, 34 }, { 50, 81, 26, 34 } }
		walkArea(it, "IntestineTracks", 460, rects, C(214, 140, 120))
		local OUT = C(226, 160, 132)
		cyl(g, "OuterLoop", V(-88, 470, -3), V(88, 470, -3), 18, OUT, { Transparency = 0.6 })
		cyl(g, "OuterLoop", V(-88, 470, 63), V(88, 470, 63), 18, OUT, { Transparency = 0.6 })
		cyl(g, "OuterLoop", V(-88, 470, -3), V(-88, 470, 63), 18, OUT, { Transparency = 0.6 })
		cyl(g, "OuterLoop", V(88, 470, -3), V(88, 470, 63), 18, OUT, { Transparency = 0.6 })
		local rng = Random.new(15)
		for k = 1, 12 do
			ell(g, "Coil", V(rng:NextNumber(-34, 34), 478 + rng:NextNumber(-3, 6), rng:NextNumber(14, 46)), V(22, 12, 16), C(240, 176, 150), { Transparency = 0.45 })
		end
		sign(g, "TrackSign", V(0, 470, 30), "Inner Coil Track", { w = 150, h = 24, maxDistance = 90 })
		light(g, V(0, 476, 30), 60)
		finish(m, V(-20, 460, 63), V(1, 0, 0), V(0, 460, 63), V(0, 460, 63), V(0, 440, 150), { V(0, 470, 30), V(190, 20, 80) })
	end

	-- 16 SPLEEN ---------------------------------------------------------------------
	m = region(16, "Spleen", "Spleen")
	if m then
		local g, it = m.Geometry, m.Interior
		ell(g, "SpleenShell", V(118, 565, 0), V(40, 58, 36), C(126, 62, 146), { Transparency = 0.35 })
		walkArea(it, "SpleenFloor", 555, { { 104, 132, -12, 16 } }, C(100, 48, 120))
		light(g, V(118, 565, 2), 40, C(220, 190, 255))
		finish(m, V(122, 555, 6), V(-1, 0, 0), V(112, 555, -4), V(112, 555, -4), V(250, 580, 140), { V(118, 565, 2), V(28, 20, 28) })
	end

	-- 17 BONE MARROW ----------------------------------------------------------------
	m = region(17, "BoneMarrow", "Bone Marrow")
	if m then
		local g, it = m.Geometry, m.Interior
		cyl(g, "Femur", V(55, 458, 0), V(55, 270, 4), 46, BONE, { Transparency = 0.55 })
		ell(g, "FemurHead", V(48, 462, -2), V(46, 40, 46), BONE, { Transparency = 0.55 })
		walkArea(it, "MarrowTunnelFloor", 395, { { 40, 70, -28, 28 } }, C(196, 78, 70))
		block(it, "BoneWall", V(39, 403, 0), V(2, 16, 56), BONE)
		block(it, "BoneWall", V(71, 403, 0), V(2, 16, 56), BONE)
		block(it, "BoneCeiling", V(55, 411.5, 0), V(34, 1, 56), BONE, { Transparency = 0.45 })
		local rng = Random.new(17)
		for k = 1, 14 do
			local s = (k % 2 == 0) and 1 or -1
			ell(g, "Marrow", V(55 + s * 13, rng:NextNumber(397, 408), rng:NextNumber(-25, 25)), V(5, 6, 7), (k % 3 == 0) and C(245, 210, 110) or C(210, 70, 70))
		end
		light(g, V(55, 405, 0), 45, C(255, 220, 200))
		finish(m, V(55, 395, 10), V(0, 0, -1), V(55, 395, -18), V(55, 395, -18), V(150, 400, 140), { V(55, 402, 0), V(28, 14, 54) })
	end

	-- 18 MUSCLES --------------------------------------------------------------------
	m = region(18, "Muscles", "Muscles")
	if m then
		local g, it = m.Geometry, m.Interior
		for k = 0, 13 do
			local a = k / 14 * math.pi * 2
			cyl(g, "MuscleFiber", V(-168 + math.cos(a) * 27, 742, math.sin(a) * 27), V(-176 + math.cos(a) * 27, 628, math.sin(a) * 27), 6, (k % 2 == 0) and C(190, 44, 56) or C(214, 70, 80), { Transparency = 0.1 })
		end
		for k = 0, 5 do
			cyl(g, "FiberBundle", V(-172 + (k - 2.5) * 4, 742, 18), V(-178 + (k - 2.5) * 4, 690, 18), 3, C(225, 90, 100))
		end
		walkArea(it, "MuscleFloor", 685, { { -197, -148, -25, 25 } }, C(170, 40, 52))
		light(g, V(-172, 698, 0), 50)
		finish(m, V(-165, 685, 10), V(0, 0, 1), V(-172, 685, -15), V(-172, 685, -15), V(-290, 700, 140), { V(-172, 695, 0), V(48, 18, 48) })
	end

	-- 19 SKIN -----------------------------------------------------------------------
	m = region(19, "Skin", "Skin")
	if m then
		local g, it = m.Geometry, m.Interior
		walkArea(it, "Epidermis", 530, { { 158, 206, -22, 28 } }, C(240, 202, 178))
		dblock(g, "Dermis", V(182, 524, 3), V(48, 8, 50), C(226, 142, 142))
		dblock(g, "Hypodermis", V(182, 514, 3), V(48, 12, 50), C(250, 222, 132))
		cyl(g, "HairFollicle", V(186, 529, 16), V(186, 511, 16), 8, C(182, 112, 92))
		ell(g, "FollicleBulb", V(186, 510, 16), V(10, 8, 10), C(160, 90, 75))
		cyl(g, "Hair", V(186, 512, 16), V(189, 556, 12), 1.6, C(42, 32, 26))
		for k = 1, 6 do dblock(g, "Pore", V(165 + k * 6, 530.05, -14 + (k % 3) * 12), V(1.5, 0.1, 1.5), C(170, 120, 100)) end
		sign(g, "FollicleSign", V(186, 545, 16), "Hair Follicle", { w = 120, h = 22, maxDistance = 70 })
		light(g, V(182, 542, 3), 50)
		finish(m, V(194, 530, 12), V(-1, 0, 0), V(170, 530, -12), V(170, 530, -12), V(300, 530, 140), { V(182, 540, 3), V(46, 18, 48) })
	end

	-- 20 LYMPH NODES ---------------------------------------------------------------
	m = region(20, "LymphNodes", "Lymph Nodes")
	if m then
		local g, it = m.Geometry, m.Interior
		local GREEN = C(92, 200, 112)
		local nodes = { V(-32, 820, 25), V(32, 820, 25), V(-25, 806, 38), V(25, 806, 38), V(-110, 745, 30), V(110, 745, 30), V(-40, 640, 62), V(40, 640, 62), V(-70, 500, 42), V(70, 500, 42) }
		for _, p in ipairs(nodes) do ell(g, "Node", p, V(13, 13, 13), GREEN, { Material = Enum.Material.Neon, Transparency = 0.15 }) end
		local links = { { 1, 3 }, { 2, 4 }, { 3, 5 }, { 4, 6 }, { 5, 7 }, { 6, 8 }, { 7, 9 }, { 8, 10 }, { 3, 4 } }
		for _, l in ipairs(links) do cyl(g, "LymphPath", nodes[l[1]], nodes[l[2]], 2.2, C(140, 230, 150), { Transparency = 0.2 }) end
		walkArea(it, "NeckFloor", 812, { { -30, 30, 5, 40 } }, C(120, 170, 120))
		light(g, V(0, 822, 24), 45, C(210, 255, 210))
		finish(m, V(12, 812, 28), V(0, 0, 1), V(-18, 812, 20), V(-18, 812, 20), V(130, 820, 140), { V(0, 820, 22), V(60, 16, 35) })
	end
end

-- Connections ----------------------------------------------------------------------
local MAIN, SIDE, INNER, SPINE = C(255, 200, 60), C(80, 220, 255), C(210, 190, 255), C(120, 255, 170)
B.CONNECTIONS = {
	{ id = "C01_Mouth_Nose_SidePassage", kind = "Ramp", main = true, a = "01_Mouth", b = "02_Nose" },
	{ id = "C02_Nose_Tongue_Slide", kind = "Slide", main = true, oneWay = true, a = "02_Nose", b = "01_Mouth",
		aPos = V(12, 893, 85), bLand = V(0, 871, 62), aText = "SLIDE: Back to the Tongue",
		via = { V(12, 905, 104), V(6, 888, 96), V(0, 878, 74) } },
	{ id = "C03_Mouth_Lungs_Throat", kind = "Slide", main = true, a = "01_Mouth", b = "03_Lungs",
		aPos = V(0, 871, 40), aLand = V(0, 871, 52), bPos = V(0, 665, -17), bLand = V(-14, 665, -17),
		aText = "NEXT: Down the Throat to the Lungs", bText = "BACK: Up the Throat to the Mouth",
		via = { V(0, 884, 30), V(0, 850, 12), V(0, 790, 12), V(0, 720, 0), V(0, 690, -17) } },
	{ id = "C04_Lungs_Bloodstream", main = true, a = "03_Lungs", b = "04_Bloodstream",
		aPos = V(-95, 665, 35), aLand = V(-95, 665, 21), bPos = V(-100, 595, 78), bLand = V(-86, 595, 78) },
	{ id = "C05_Bloodstream_Heart", main = true, a = "04_Bloodstream", b = "05_Heart",
		aPos = V(80, 595, 48), aLand = V(80, 595, 62), bPos = V(5, 625, 20), bLand = V(18, 625, 20) },
	{ id = "C06_Heart_Stomach", main = true, a = "05_Heart", b = "06_Stomach",
		aPos = V(55, 625, 58), aLand = V(42, 625, 58), bPos = V(22, 540, 17), bLand = V(22, 540, 30) },
	{ id = "C07_Stomach_Kidneys", main = true, a = "06_Stomach", b = "07_Kidneys",
		aPos = V(93, 540, 52), aLand = V(93, 540, 40), bPos = V(60, 505, -40), bLand = V(46, 505, -40) },
	{ id = "C08_Kidneys_ArmsAndHands", main = true, a = "07_Kidneys", b = "08_ArmsAndHands",
		aPos = V(-60, 505, -40), aLand = V(-46, 505, -40), bPos = V(-185, 400, -24), bLand = V(-185, 400, -10) },
	{ id = "C09_Hands_Knees_RunKey", kind = "RunKey", main = true, a = "08_ArmsAndHands", b = "09_LegsAndFeet",
		aPos = V(185, 400, -24), aLand = V(185, 400, -10), bPos = V(-55, 245, 25), bLand = V(-55, 245, 10),
		aText = "Press RUN: Route to the Knees", bText = "BACK: Arms and Hands" },
	{ id = "C10_Knees_Brain_SpineLift", kind = "Lift", main = true, a = "09_LegsAndFeet", b = "10_Brain",
		aPos = V(0, 245, 8), aLand = V(14, 245, 8), bPos = V(-30, 955, -20), bLand = V(-16, 955, -20),
		aText = "NEXT: Spine Lift to the Brain", bText = "Spine Lift: Back to the Knees",
		via = { V(0, 262, 8), V(0, 300, -30), V(0, 470, -76), V(0, 900, -76), V(-25, 978, -30) } },
	-- side trips (each one is two-way, so it is also the return path)
	{ id = "S01_Nose_Eyes", a = "02_Nose", b = "11_Eyes", aPos = V(-12, 893, 62), aLand = V(2, 893, 62), bPos = V(0, 920, 60), bLand = V(14, 920, 60),
		aText = "LEDGE: Side Trip to the Eyes", via = { V(-12, 905, 58), V(-6, 930, 56) } },
	{ id = "S02_Nose_InnerEar", a = "02_Nose", b = "12_InnerEar", aPos = V(-12, 893, 86), aLand = V(2, 893, 86), bPos = V(-115, 922, -20), bLand = V(-101, 922, -12) },
	{ id = "S03_Stomach_Liver", a = "06_Stomach", b = "13_Liver", aPos = V(22, 540, 52), aLand = V(22, 540, 40), bPos = V(-25, 545, 45), bLand = V(-38, 545, 45) },
	{ id = "S04_Stomach_Pancreas", a = "06_Stomach", b = "14_Pancreas", aPos = V(93, 540, 17), aLand = V(93, 540, 30), bPos = V(80, 525, -25), bLand = V(66, 525, -25) },
	{ id = "S05_Stomach_Intestines", a = "06_Stomach", b = "15_Intestines", aPos = V(57, 540, 53), aLand = V(57, 540, 41), bPos = V(0, 460, 63), bLand = V(14, 460, 63) },
	{ id = "S06_Stomach_Spleen", a = "06_Stomach", b = "16_Spleen", aPos = V(57, 540, 17), aLand = V(57, 540, 29), bPos = V(112, 555, -4), bLand = V(124, 555, 8) },
	{ id = "S07_Arms_Muscles", a = "08_ArmsAndHands", b = "18_Muscles", aPos = V(-185, 400, 40), aLand = V(-185, 400, 26), bPos = V(-172, 685, -15), bLand = V(-172, 685, 0) },
	{ id = "S08_Arms_Skin", a = "08_ArmsAndHands", b = "19_Skin", aPos = V(185, 400, 40), aLand = V(185, 400, 26), bPos = V(170, 530, -12), bLand = V(182, 530, -2) },
	{ id = "S09_Legs_BoneMarrow", a = "09_LegsAndFeet", b = "17_BoneMarrow", aPos = V(55, 245, 25), aLand = V(55, 245, 10), bPos = V(55, 395, -18), bLand = V(55, 395, -4) },
	{ id = "S10_Bloodstream_LymphNodes", a = "04_Bloodstream", b = "20_LymphNodes", aPos = V(0, 595, 78), aLand = V(12, 595, 78), bPos = V(-18, 812, 20), bLand = V(-4, 812, 20) },
	-- moves inside one region
	{ id = "I01_RightHand_LeftHand", kind = "Inner", a = "08_ArmsAndHands", b = "08_ArmsAndHands", aPos = V(-195, 400, 8), aLand = V(-178, 400, 8), bPos = V(195, 400, 8), bLand = V(178, 400, 8),
		aText = "NEXT: Left Hand (RUN key)", bText = "Right Hand" },
	{ id = "I02_RightKnee_RightFoot", kind = "Inner", a = "09_LegsAndFeet", b = "09_LegsAndFeet", aPos = V(-70, 245, -10), aLand = V(-58, 245, -10), bPos = V(-55, 14, 0), bLand = V(-55, 14, 14),
		aText = "Right Foot and Toes", bText = "Right Knee" },
	{ id = "I03_LeftKnee_LeftFoot", kind = "Inner", a = "09_LegsAndFeet", b = "09_LegsAndFeet", aPos = V(70, 245, -10), aLand = V(58, 245, -10), bPos = V(55, 14, 0), bLand = V(55, 14, 14),
		aText = "Left Foot and Toes", bText = "Left Knee" },
}

local function displayOf(regionName)
	local r = root.Regions:FindFirstChild(regionName)
	return r and r:GetAttribute("DisplayName") or regionName
end

local function buildConnections()
	for _, c in ipairs(B.CONNECTIONS) do
		if not root.Connections:FindFirstChild(c.id) then
			local model = Instance.new("Model")
			model.Name = c.id
			model:SetAttribute("Kind", c.kind or (c.id:sub(1, 1) == "S" and "SideTrip" or "Tube"))
			model:SetAttribute("MainRoute", c.main == true)
			model:SetAttribute("OneWay", c.oneWay == true)
			model:SetAttribute("RegionA", c.a)
			model:SetAttribute("RegionB", c.b)
			if c.kind == "Ramp" then
				model:SetAttribute("Note", "Walkable side passage with a short upward ramp: 01_Mouth.Interior.SidePassageToNose")
				model.Parent = root.Connections
			else
				local ra, rb = root.Regions:FindFirstChild(c.a), root.Regions:FindFirstChild(c.b)
				local isSide = c.id:sub(1, 1) == "S"
				local color = (c.kind == "Lift" and SPINE) or (c.kind == "Inner" and INNER) or (isSide and SIDE) or MAIN
				local aText = c.aText or ((c.main and "NEXT: " or "SIDE TRIP: ") .. displayOf(c.b))
				local bText = c.bText or ((c.main and "BACK: " or "RETURN: ") .. displayOf(c.a))
				local function station(reg, side, pos, land, text)
					if not reg then return end
					local st = reg.Stations
					local pname = "Station_" .. c.id .. "_" .. side
					if pos and not st:FindFirstChild(pname) then
						local isRun = c.kind == "RunKey" and side == "A"
						local size = isRun and V(12, 1.4, 10) or V(8, 0.4, 8)
						local pad = block(st, pname, pos + V(0, size.Y / 2, 0), size, isRun and C(248, 248, 252) or color, { Material = isRun and Enum.Material.SmoothPlastic or Enum.Material.Neon })
						pad:SetAttribute("IAV_Station", true)
						pad:SetAttribute("ConnId", c.id)
						pad:SetAttribute("Side", side)
						billboard(pad, text, { name = "StationLabel", w = 230, h = 30, offset = V(0, 7, 0), maxDistance = 140, bg = C(15, 15, 25) })
						if isRun then
							local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Top; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 30; sg.Parent = pad
							local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "RUN"; t.Font = Enum.Font.GothamBlack; t.TextScaled = true; t.TextColor3 = C(20, 20, 25); t.Parent = sg
						end
					end
					local lname = "Landing_" .. c.id .. "_" .. side
					if land and not st:FindFirstChild(lname) then
						local l = dblock(st, lname, land + V(0, 3, 0), V(3, 3, 3), WHITE, { Transparency = 1 })
						l:SetAttribute("ConnId", c.id)
						l:SetAttribute("Side", side)
					end
				end
				station(ra, "A", c.aPos, c.aLand, aText)
				if not c.oneWay then station(rb, "B", c.bPos, c.bLand, bText) else station(rb, "B", nil, c.bLand, nil) end
				-- path: pad A -> via points -> pad B (rides go both ways unless one-way)
				local pts = { c.aPos + V(0, 4, 0) }
				local via = c.via
				if not via then
					local bEnd = (c.bPos or c.bLand)
					local frontZ = math.max(c.aPos.Z, bEnd.Z) + 22
					via = { V(c.aPos.X, c.aPos.Y + 14, frontZ), V(bEnd.X, bEnd.Y + 14, frontZ) }
				end
				local pathF = Instance.new("Folder"); pathF.Name = "Path"; pathF.Parent = model
				for i, p in ipairs(via) do
					dblock(pathF, "WP" .. i, p, V(1, 1, 1), WHITE, { Transparency = 1 })
					table.insert(pts, p)
				end
				table.insert(pts, (c.bPos and (c.bPos + V(0, 4, 0))) or (c.bLand + V(0, 3, 0)))
				local vis = Instance.new("Folder"); vis.Name = "Tube"; vis.Parent = model
				for i = 1, #pts - 1 do
					if (pts[i + 1] - pts[i]).Magnitude > 0.5 then
						cyl(vis, "TubeSegment", pts[i], pts[i + 1], c.kind == "Lift" and 7 or 5, color, { Material = Enum.Material.Neon, Transparency = 0.82 })
					end
				end
				model.Parent = root.Connections
			end
		end
	end
end

function B.Build()
	root = workspace:FindFirstChild("IAV_BodyMap")
	if not root then
		root = Instance.new("Model")
		root.Name = "IAV_BodyMap"
		root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		root:SetAttribute("Note", "I AM A VIRUS - first playable body map prototype. Built by ServerStorage.IAV_BodyMapBuilder.")
		root.Parent = workspace
	end
	for _, n in ipairs({ "Body", "Regions", "Connections", "Overview", "Ground" }) do
		if not root:FindFirstChild(n) then local f = Instance.new("Folder"); f.Name = n; f.Parent = root end
	end
	buildGroundAndOverview()
	buildBody()
	buildRegions()
	buildConnections()
	local count = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then count += 1 end end
	return string.format("IAV_BodyMap ready: %d regions, %d connections, %d parts", #root.Regions:GetChildren(), #root.Connections:GetChildren(), count)
end

return B
