-- ServerScriptService.TeleportSerwer.TeleportGui.FlyKlient (LocalScript)
-- Przycisk "FLY" na srodku u gory: latanie przez sciany do testowania. Drugie klikniecie wylacza.
-- Lezy w TeleportGui, wiec dostaje go tylko tworca gry (lista WLASCICIELE w TeleportSerwer).
-- Leci tam, gdzie patrzy kamera. Spacja: w gore, lewy Ctrl: w dol.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PREDKOSC = 60
local gracz = Players.LocalPlayer

-- osobne okno na pasku Roblox, bo nizej na srodku sa liczniki leveli
local gui = Instance.new("ScreenGui")
gui.Name = "FlyGui"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.DisplayOrder = 21
local przycisk = Instance.new("TextButton")
przycisk.Name = "Fly"
przycisk.AnchorPoint = Vector2.new(0.5, 0)
przycisk.Position = UDim2.new(0.5, 0, 0, 8)
przycisk.Size = UDim2.fromOffset(120, 40)
przycisk.Font = Enum.Font.FredokaOne
przycisk.TextColor3 = Color3.new(1, 1, 1)
przycisk.TextSize = 20
local rogi = Instance.new("UICorner")
rogi.CornerRadius = UDim.new(0, 10)
rogi.Parent = przycisk
przycisk.Parent = gui

local lot = nil -- { postac, root, hum, kolizje, ped, obrot, dodatki }

local function wyglad()
	przycisk.Text = if lot then "FLY: ON" else "FLY"
	przycisk.BackgroundColor3 = if lot then Color3.fromRGB(70, 170, 45) else Color3.fromRGB(70, 80, 100)
end

local function wylacz()
	local l = lot
	if not l then return end
	lot = nil
	for _, d in l.dodatki do d:Destroy() end
	for czesc, bylo in l.kolizje do czesc.CanCollide = bylo end
	l.postac:SetAttribute("Lata", nil)
	l.hum.PlatformStand = false
	if l.root.Parent and l.hum.Health > 0 then
		l.root.AssemblyLinearVelocity = Vector3.zero
		l.root.AssemblyAngularVelocity = Vector3.zero
		l.hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	wyglad()
end

local function wlacz()
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	-- PlatformStand: gracza niesie juz wiatr z pluc
	if not (hum and root) or hum.Health <= 0 or hum.PlatformStand then return end

	local uchwyt = Instance.new("Attachment")
	uchwyt.Name = "FlyUchwyt"
	uchwyt.Parent = root
	local ped = Instance.new("LinearVelocity")
	ped.Attachment0 = uchwyt
	ped.RelativeTo = Enum.ActuatorRelativeTo.World
	ped.ForceLimitsEnabled = false
	ped.VectorVelocity = Vector3.zero
	ped.Parent = root
	local obrot = Instance.new("AlignOrientation")
	obrot.Mode = Enum.OrientationAlignmentMode.OneAttachment
	obrot.Attachment0 = uchwyt
	obrot.MaxTorque = math.huge
	obrot.Responsiveness = 50
	obrot.CFrame = root.CFrame.Rotation
	obrot.Parent = root

	hum.Sit = false
	hum.PlatformStand = true
	postac:SetAttribute("Lata", true) -- PlucaKlient nie porywa wtedy gracza wiatrem
	lot = { postac = postac, root = root, hum = hum, kolizje = {}, ped = ped, obrot = obrot, dodatki = { ped, obrot, uchwyt } }
	wyglad()
end

przycisk.Activated:Connect(function()
	if lot then wylacz() else wlacz() end
end)

RunService.PreSimulation:Connect(function()
	local l = lot
	if not l then return end
	if l.postac ~= gracz.Character or not l.root.Parent or l.hum.Health <= 0 then return wylacz() end

	-- co klatke, bo Humanoid sam przywraca kolizje, a narzedzia dochodza w locie
	for _, czesc in l.postac:GetDescendants() do
		if czesc:IsA("BasePart") then
			if l.kolizje[czesc] == nil then l.kolizje[czesc] = czesc.CanCollide end
			czesc.CanCollide = false
		end
	end
	l.hum.PlatformStand = true
	if l.hum:GetState() ~= Enum.HumanoidStateType.PlatformStanding then
		l.hum:ChangeState(Enum.HumanoidStateType.PlatformStanding) -- np. po odrzucie w brzuchu
	end

	-- MoveDirection dziala na klawiaturze, telefonie i padzie, ale jest plaski: dokladamy pochylenie kamery
	local kamera = workspace.CurrentCamera.CFrame
	local wPrawo = kamera.RightVector
	local doPrzodu = Vector3.yAxis:Cross(wPrawo)
	local ruch = l.hum.MoveDirection
	local kierunek = kamera.LookVector * ruch:Dot(doPrzodu) + wPrawo * ruch:Dot(wPrawo)
	if not UserInputService:GetFocusedTextBox() then
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then kierunek += Vector3.yAxis end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then kierunek -= Vector3.yAxis end
	end
	if kierunek.Magnitude > 1 then kierunek = kierunek.Unit end
	l.ped.VectorVelocity = kierunek * PREDKOSC
	l.obrot.CFrame = CFrame.lookAlong(Vector3.zero, doPrzodu)
end)

script.Destroying:Connect(function()
	wylacz()
	gui:Destroy()
end)
wyglad()
gui.Parent = gracz:WaitForChild("PlayerGui")
