-- StarterPlayer.StarterCharacterScripts.LocalScript
-- Wirus "oddycha": rosnie i maleje tylko wyglad (Cialo, bez kolizji).
-- Po przejsciu nosa wyglad to NowyWyglad (WirusPoNosie): ciezkie unie, ok. 69 tys. trojkatow.
-- Ich rozmiaru NIE zmieniamy w petli, bo to laguje. Lekko unosza sie i opadaja (Motor6D "Oddech"), a buzia stoi.
-- UpperTorso to niewidzialna bryla kolizji o stalym rozmiarze. Nie zmieniaj jej rozmiaru
-- w petli: spychalo to gracza po zboczu i wygladalo jak slizganie.
local RunService = game:GetService("RunService")
local postac = script.Parent
local cialo = postac:WaitForChild("Cialo")
local UNOSZENIE = 0.08
local stawy = {} -- Motor6D nowego wygladu

local function dodaj(d)
	if d:IsA("Motor6D") and d.Name == "Oddech" then table.insert(stawy, d) end
end
local function nowyWyglad(wyglad)
	if wyglad.Name ~= "NowyWyglad" then return end
	wyglad.DescendantAdded:Connect(dodaj)
	for _, d in wyglad:GetDescendants() do dodaj(d) end
end
postac.ChildAdded:Connect(nowyWyglad)
for _, dziecko in postac:GetChildren() do nowyWyglad(dziecko) end

RunService.PreSimulation:Connect(function()
	local fala = math.sin(os.clock() * math.pi * 2 / 3.4) -- jeden oddech trwa 3,4 s
	if #stawy == 0 then
		cialo.Size = Vector3.new(3.5, 3.5 + 0.5 * fala, 3.5)
		return
	end
	local ruch = CFrame.new(0, UNOSZENIE * fala, 0)
	for _, staw in stawy do staw.Transform = ruch end
end)
