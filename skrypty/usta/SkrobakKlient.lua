-- ReplicatedStorage."Dental Scraper".SkrobakKlient (LocalScript)
-- Ruch skrobania. Activated dziala na mysz, dotyk i pada, i tylko gdy skrobak jest w rece.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local tool = script.Parent
local handle = tool:WaitForChild("Handle")
local weld = handle:WaitForChild("Weld")
local zdarzenie = ReplicatedStorage:WaitForChild("KamienSkrobniecie")

-- polozenie skrobaka wzgledem gracza
local function poza(x, y, z, kat) return (CFrame.new(x, y, z) * CFrame.Angles(math.rad(kat), 0, 0)):Inverse() end
local SPOCZYNEK = poza(1.9, 0.5, -1, -20)
local WYCIAGNIETY = poza(1.2, 1.6, -2.4, -50)
local SCIAGNIETY = poza(1.2, -0.6, -1.8, -75)

local function ruch(cel, czas)
	local t = TweenService:Create(weld, TweenInfo.new(czas, Enum.EasingStyle.Quad), { C0 = cel })
	t:Play()
	t.Completed:Wait()
end

local zajety = false
tool.Activated:Connect(function()
	if zajety then return end
	zajety = true
	handle.Machniecie:Play()
	ruch(WYCIAGNIETY, 0.1)
	zdarzenie:FireServer() -- serwer sprawdza, czy kamien jest blisko
	ruch(SCIAGNIETY, 0.14)
	ruch(SPOCZYNEK, 0.14)
	zajety = false
end)
tool.Unequipped:Connect(function() weld.C0 = SPOCZYNEK end)
