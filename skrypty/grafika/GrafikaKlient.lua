-- StarterPlayer.StarterPlayerScripts.GrafikaKlient (LocalScript)
-- Klimat kazdego obszaru: kolory, poswiata, barwa mgly, drobinki w powietrzu i swiatlo wirusa.
-- NIE rusza Ambient, Environment*Scale ani gestosci mgly: tym w naczyniu steruje KrwiobiegKlient.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local gracz = Players.LocalPlayer
local rgb = Color3.fromRGB

local CO_ILE = 0.25 -- co tyle sekund sprawdzamy, gdzie jest gracz
local PRZEJSCIE = 1.5 -- im wiecej, tym szybciej zmienia sie klimat
local PLUCA_MIN, PLUCA_MAX = Vector3.new(-180, -217, -10), Vector3.new(-89, -98, 183)

-- odcien, nasycenie, kontrast = korekcja koloru; blask = Bloom; mgla = kolor Atmosphere
local KLIMAT = {
	usta = { odcien = rgb(255, 246, 242), nasycenie = -0.06, kontrast = 0.1, blask = 0.7, mgla = rgb(255, 150, 140), pyl = rgb(255, 225, 215), ile = 10 },
	krwiobieg = { odcien = rgb(255, 238, 230), nasycenie = -0.04, kontrast = 0.12, blask = 0.85, mgla = rgb(255, 95, 85), pyl = rgb(255, 130, 110), ile = 14 },
	nos = { odcien = rgb(255, 250, 238), nasycenie = -0.06, kontrast = 0.12, blask = 0.7, mgla = rgb(255, 205, 165), pyl = rgb(255, 240, 170), ile = 18 },
	pluca = { odcien = rgb(246, 246, 255), nasycenie = 0, kontrast = 0.12, blask = 0.8, mgla = rgb(240, 165, 195), pyl = rgb(190, 225, 255), ile = 10 },
}

local function obszar(p)
	if gracz:GetAttribute("WNosie") == true then return "nos" end
	if p:Max(PLUCA_MIN) == p and p:Min(PLUCA_MAX) == p then return "pluca" end
	local s, odl = Krew.Najblizszy(p)
	if Krew.Strefa(s) ~= "rynna" and odl < Krew.Promien(s) + 1 then return "krwiobieg" end
	return "usta"
end

local kolor = Lighting:WaitForChild("GrafikaKolor")
local bloom = Lighting:WaitForChild("Bloom")
local mgla = Lighting:WaitForChild("Atmosphere")

----------------------------------------------------------------- drobinki wokol kamery

local pudlo = Instance.new("Part")
pudlo.Name = "GrafikaPyl"
pudlo.Size = Vector3.new(44, 22, 44)
pudlo.Transparency = 1
pudlo.Anchored = true
pudlo.CanCollide = false
pudlo.CanQuery = false
pudlo.CanTouch = false
pudlo.CastShadow = false
local pyl = Instance.new("ParticleEmitter")
pyl.Size = NumberSequence.new(0.09, 0.14)
pyl.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45),
	NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1),
})
pyl.LightEmission = 0.6
pyl.LightInfluence = 0.3
pyl.Lifetime = NumberRange.new(4, 7)
pyl.Speed = NumberRange.new(0.2, 0.8)
pyl.SpreadAngle = Vector2.new(180, 180)
pyl.Parent = pudlo
pudlo.Parent = workspace

----------------------------------------------------------------- swiatlo wirusa

-- kazdy wirus lekko oswietla sciany obok siebie: zielony, a po nosie pomaranczowy
local function swiatloWirusa(ktory, postac)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if not root or root:FindFirstChild("GrafikaSwiatlo") then return end
	local l = Instance.new("PointLight")
	l.Name = "GrafikaSwiatlo"
	l.Range = 15
	l.Brightness = 0.9
	l.Color = if ktory:GetAttribute("PrzeszedlNos") then rgb(255, 160, 90) else rgb(170, 255, 150)
	l.Parent = root
end
local function dodajGracza(p)
	p.CharacterAdded:Connect(function(postac) swiatloWirusa(p, postac) end)
	p:GetAttributeChangedSignal("PrzeszedlNos"):Connect(function()
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local l = root and root:FindFirstChild("GrafikaSwiatlo")
		if l then l.Color = if p:GetAttribute("PrzeszedlNos") then rgb(255, 160, 90) else rgb(170, 255, 150) end
	end)
	if p.Character then task.spawn(swiatloWirusa, p, p.Character) end
end
Players.PlayerAdded:Connect(dodajGracza)
for _, p in Players:GetPlayers() do dodajGracza(p) end

----------------------------------------------------------------- petla

local gdzie, doSprawdzenia = "usta", 0
RunService.PreRender:Connect(function(dt)
	local kam = workspace.CurrentCamera.CFrame
	pudlo.CFrame = CFrame.new(kam.Position + kam.LookVector * 14)
	doSprawdzenia -= dt
	if doSprawdzenia <= 0 then
		doSprawdzenia = CO_ILE
		local root = gracz.Character and gracz.Character:FindFirstChild("HumanoidRootPart")
		gdzie = obszar(root and root.Position or kam.Position)
		pyl.Color = ColorSequence.new(KLIMAT[gdzie].pyl)
		pyl.Rate = KLIMAT[gdzie].ile
	end
	local k = KLIMAT[gdzie]
	local a = 1 - math.exp(-PRZEJSCIE * dt)
	kolor.TintColor = kolor.TintColor:Lerp(k.odcien, a)
	kolor.Saturation += (k.nasycenie - kolor.Saturation) * a
	kolor.Contrast += (k.kontrast - kolor.Contrast) * a
	bloom.Intensity += (k.blask - bloom.Intensity) * a
	mgla.Color = mgla.Color:Lerp(k.mgla, a)
end)
