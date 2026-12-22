-- ServerScriptService.WirusPoNosie (Script)
-- Kto przeszedl nos (atrybut gracza PrzeszedlNos, ustawia go NosWalkaSerwer), ma brazowego wirusa z buzia i +10% HP.
-- Kto przeszedl brzuch (PrzeszedlBrzuch, ustawia go BrzuchSerwer), ma jeszcze +15% HP, razem +25%.
-- Model: ServerStorage."Wirus po nosie" (Cialo i Buzia), punkt obrotu to srodek wirusa, a przod to -Z.
-- Zwykle Cialo postaci robi sie niewidoczne, a "oddychanie" przejmuje nowe (LocalScript w postaci).
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local wzor = ServerStorage:WaitForChild("Wirus po nosie")
-- o ile wiecej HP za kazdy przejsciowy level, zawsze liczone od zwyklego HP: 100 -> 110 -> 125
local WIECEJ_HP = { PrzeszedlNos = 0.1, PrzeszedlBrzuch = 0.15 }
local WYSKOK = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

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

local function blysnij(postac)
	local blysk = Instance.new("Highlight")
	blysk.FillColor = Color3.new(1, 1, 1)
	blysk.FillTransparency = 0
	blysk.OutlineTransparency = 1
	blysk.DepthMode = Enum.HighlightDepthMode.Occluded
	blysk.Parent = postac
	TweenService:Create(blysk, TweenInfo.new(0.8), { FillTransparency = 1 }):Play()
	task.delay(0.8, blysk.Destroy, blysk)
end

local function zmien(postac, zEfektem)
	local cialo = postac:WaitForChild("Cialo", 10)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if not (cialo and root) or postac:FindFirstChild("NowyWyglad") then return end

	cialo.Transparency = 1
	local wyglad = wzor:Clone()
	wyglad.Name = "NowyWyglad"
	for _, czesc in wyglad:GetChildren() do
		local spaw = Instance.new("Weld")
		spaw.Part0 = root
		spaw.Part1 = czesc
		spaw.C0 = wzor:GetPivot():ToObjectSpace(czesc.CFrame)
		spaw.Parent = czesc
		czesc.Anchored = false
		czesc.Massless = true
		if zEfektem and czesc.Name == "Buzia" then
			local rozmiar = czesc.Size
			czesc.Size = Vector3.one * 0.05
			TweenService:Create(czesc, WYSKOK, { Size = rozmiar }):Play()
		end
	end
	wyglad.Parent = postac

	if zEfektem then blysnij(postac) end
end

local function dodaj(gracz)
	gracz.CharacterAdded:Connect(function(postac)
		dodajHP(gracz, postac)
		if gracz:GetAttribute("PrzeszedlNos") then zmien(postac, false) end
	end)
	gracz:GetAttributeChangedSignal("PrzeszedlNos"):Connect(function()
		if not (gracz:GetAttribute("PrzeszedlNos") and gracz.Character) then return end
		dodajHP(gracz, gracz.Character)
		zmien(gracz.Character, true)
	end)
	gracz:GetAttributeChangedSignal("PrzeszedlBrzuch"):Connect(function()
		if not (gracz:GetAttribute("PrzeszedlBrzuch") and gracz.Character) then return end
		dodajHP(gracz, gracz.Character)
		blysnij(gracz.Character)
	end)
end
Players.PlayerAdded:Connect(dodaj)
for _, gracz in Players:GetPlayers() do dodaj(gracz) end
