-- StarterPlayer.StarterCharacterScripts.LocalScript
-- Wirus "oddycha": rosnie i maleje tylko wyglad (Cialo, bez kolizji).
-- Po przejsciu nosa wyglad to NowyWyglad (WirusPoNosie), wtedy oddycha wszystko w nim oprocz buzi.
-- UpperTorso to niewidzialna bryla kolizji o stalym rozmiarze. Nie zmieniaj jej rozmiaru
-- w petli: spychalo to gracza po zboczu i wygladalo jak slizganie.
local postac = script.Parent
local cialo = postac:WaitForChild("Cialo")
local nowe = {} -- [czesc] = zwykly rozmiar
local function dodaj(czesc)
	if czesc:IsA("BasePart") and czesc.Name ~= "Buzia" then nowe[czesc] = czesc.Size end
end
local function nowyWyglad(wyglad)
	if wyglad.Name ~= "NowyWyglad" then return end
	wyglad.ChildAdded:Connect(dodaj)
	for _, czesc in wyglad:GetChildren() do dodaj(czesc) end
end
postac.ChildAdded:Connect(nowyWyglad)
for _, dziecko in postac:GetChildren() do nowyWyglad(dziecko) end

while true do
	local fala = math.sin(os.clock() * math.pi * 2 / 3.4) -- jeden oddech trwa 3,4 s
	cialo.Size = Vector3.new(3.5, 3.5 + 0.5 * fala, 3.5)
	for czesc, rozmiar in nowe do
		czesc.Size = rozmiar * Vector3.new(1, 1 + 0.06 * fala, 1)
	end
	task.wait()
end
