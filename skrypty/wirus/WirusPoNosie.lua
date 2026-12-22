-- ServerScriptService.WirusPoNosie (Script)
-- Kto przeszedl nos (atrybut gracza PrzeszedlNos, ustawia go NosWalkaSerwer), ma brazowego wirusa z buzia i +10% HP.
-- Kto wzial ulepszenie z tunelu w brzuchu (PrzeszedlBrzuch, ustawia go BrzuchSerwer), ma jeszcze +15% HP, razem +25%,
-- i fioletowego wirusa z korona: ReplicatedStorage."Wirus po brzuchu".
-- Model: ReplicatedStorage."Wirus po nosie" (gracz ma go od startu, wiec nie laduje sie dopiero przy przemianie), punkt obrotu to srodek wirusa, a przod to -Z.
-- Zwykle Cialo postaci robi sie niewidoczne, a "oddychanie" przejmuje nowe (LocalScript w postaci).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local poNosie = ReplicatedStorage:WaitForChild("Wirus po nosie")
local poBrzuchu = ReplicatedStorage:WaitForChild("Wirus po brzuchu")
-- o ile wiecej HP za kazdy przejsciowy level, zawsze liczone od zwyklego HP: 100 -> 110 -> 125
local WIECEJ_HP = { PrzeszedlNos = 0.1, PrzeszedlBrzuch = 0.15 }

local function dodajHP(gracz, postac)
	local hum = postac:WaitForChild("Humanoid", 10)
	if not hum or hum.Health <= 0 then return end
	local zwykle = hum:GetAttribute("ZwykleHP")
	if not zwykle then
		zwykle = hum.MaxHealth
		hum:SetAttribute("ZwykleHP", zwykle)
	end
	local razy = 1
	for atrybut, ile in WIECEJ_HP do
		if gracz:GetAttribute(atrybut) then razy += ile end
	end
	local dodatek = math.round(zwykle * razy) - hum.MaxHealth
	if dodatek <= 0 then return end
	hum.MaxHealth += dodatek
	hum.Health += dodatek
end

-- Blysk to swiatlo i iskry. Highlight rysowal calego ciezkiego wirusa drugi raz i gra lagowala.
local function blysnij(postac)
	local root = postac:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local swiatlo = Instance.new("PointLight")
	swiatlo.Color = Color3.fromRGB(255, 225, 170)
	swiatlo.Range = 16
	swiatlo.Brightness = 8
	swiatlo.Shadows = false
	swiatlo.Parent = root
	TweenService:Create(swiatlo, TweenInfo.new(0.8), { Brightness = 0 }):Play()

	local iskry = Instance.new("ParticleEmitter")
	iskry.Color = ColorSequence.new(Color3.fromRGB(255, 235, 190))
	iskry.LightEmission = 1
	iskry.Size = NumberSequence.new(0.7, 0)
	iskry.Lifetime = NumberRange.new(0.4, 0.7)
	iskry.Speed = NumberRange.new(7, 12)
	iskry.SpreadAngle = Vector2.new(180, 180)
	iskry.Rate = 60
	iskry.Parent = root
	task.delay(0.25, function() iskry.Enabled = false end)
	task.delay(1.2, function()
		swiatlo:Destroy()
		iskry:Destroy()
	end)
end

-- zaklada najlepszy wyglad, na jaki gracz zasluzyl, i zdejmuje poprzedni
local function zmien(gracz, postac, zEfektem)
	local cialo = postac:WaitForChild("Cialo", 10)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	local wzor = if gracz:GetAttribute("PrzeszedlBrzuch") then poBrzuchu elseif gracz:GetAttribute("PrzeszedlNos") then poNosie else nil
	if not (cialo and root and wzor) then return end
	local stary = postac:FindFirstChild("NowyWyglad")
	if stary then
		if stary:GetAttribute("Wzor") == wzor.Name then return end
		stary:Destroy()
	end

	cialo.Transparency = 1
	local wyglad = wzor:Clone()
	wyglad.Name = "NowyWyglad"
	wyglad:SetAttribute("Wzor", wzor.Name)
	for _, czesc in wyglad:GetChildren() do
		-- buzia stoi, a reszta oddycha: klient rusza stawem "Oddech". Nie zmieniac w grze rozmiaru tych unii, to laguje.
		local stoi = czesc.Name == "Buzia" or czesc.Name == "Oczy"
		local spaw = Instance.new(if stoi then "Weld" else "Motor6D")
		spaw.Name = if stoi then "Spaw" else "Oddech"
		spaw.Part0 = root
		spaw.Part1 = czesc
		spaw.C0 = wzor:GetPivot():ToObjectSpace(czesc.CFrame)
		spaw.Parent = czesc
		czesc.Anchored = false
		czesc.Massless = true
	end
	wyglad.Parent = postac

	if zEfektem then blysnij(postac) end
end

local function dodaj(gracz)
	gracz.CharacterAdded:Connect(function(postac)
		dodajHP(gracz, postac)
		zmien(gracz, postac, false)
	end)
	gracz:GetAttributeChangedSignal("PrzeszedlNos"):Connect(function()
		if not (gracz:GetAttribute("PrzeszedlNos") and gracz.Character) then return end
		dodajHP(gracz, gracz.Character)
		zmien(gracz, gracz.Character, true)
	end)
	gracz:GetAttributeChangedSignal("PrzeszedlBrzuch"):Connect(function()
		if not (gracz:GetAttribute("PrzeszedlBrzuch") and gracz.Character) then return end
		dodajHP(gracz, gracz.Character)
		zmien(gracz, gracz.Character, true)
	end)
end
Players.PlayerAdded:Connect(dodaj)
for _, gracz in Players:GetPlayers() do dodaj(gracz) end
