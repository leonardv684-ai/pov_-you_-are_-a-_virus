-- Uruchamia sie recznie w Studio (Edit). Stawia od nowa ReplicatedStorage.Bandage: rolka bandaza z czerwonym krzyzem.
-- Wirus nie ma dloni, wiec rolka trzyma sie HumanoidRootPart spoina Weld (Part1 wpisuje UpuszczanieSerwer przy podnoszeniu).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local stary = ReplicatedStorage:FindFirstChild("Bandage")
if stary then stary:Destroy() end

local BIALY, CIEMNIEJSZY, CZERWONY = Color3.fromRGB(245, 240, 228), Color3.fromRGB(205, 192, 170), Color3.fromRGB(215, 35, 45)

local tool = Instance.new("Tool")
tool.Name = "Bandage"
tool.ToolTip = "Hold E next to a dead player"
tool.RequiresHandle, tool.CanBeDropped = false, false

local function czesc(nazwa, ksztalt, rozmiar, kolor, material)
	local c = Instance.new("Part")
	c.Name, c.Shape, c.Size, c.Color, c.Material = nazwa, ksztalt, rozmiar, kolor, material
	c.CanCollide, c.CanTouch, c.CanQuery, c.Massless = false, false, false, true
	c.Parent = tool
	return c
end

-- walec ma os wzdluz X, wiec krzyz jest na koncach rolki
local rolka = czesc("Handle", Enum.PartType.Cylinder, Vector3.new(1.1, 1.7, 1.7), BIALY, Enum.Material.Fabric)
local function dolacz(c, gdzie)
	c.CFrame = rolka.CFrame * gdzie
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = rolka, c, gdzie
	w.Parent = c
end
for _, bok in { -1, 1 } do
	dolacz(czesc("Srodek", Enum.PartType.Cylinder, Vector3.new(0.04, 1.45, 1.45), CIEMNIEJSZY, Enum.Material.Fabric), CFrame.new(bok * 0.55, 0, 0))
	dolacz(czesc("Krzyz", Enum.PartType.Block, Vector3.new(0.06, 1, 0.32), CZERWONY, Enum.Material.SmoothPlastic), CFrame.new(bok * 0.57, 0, 0))
	dolacz(czesc("Krzyz", Enum.PartType.Block, Vector3.new(0.06, 0.32, 1), CZERWONY, Enum.Material.SmoothPlastic), CFrame.new(bok * 0.57, 0, 0))
end
dolacz(czesc("Koniec", Enum.PartType.Block, Vector3.new(1.1, 0.08, 1), BIALY, Enum.Material.Fabric), CFrame.new(0, -0.82, 0.45)) -- luzny koniec

local uchwyt = Instance.new("Weld")
uchwyt.Name, uchwyt.Part0 = "Weld", rolka
uchwyt.C1 = CFrame.new(2.6, 0, -1) * CFrame.Angles(0, math.rad(60), 0) -- to samo miejsce przy graczu co potki
uchwyt.Parent = rolka

tool.Parent = ReplicatedStorage
