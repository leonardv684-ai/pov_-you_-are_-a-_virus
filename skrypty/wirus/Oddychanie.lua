-- StarterPlayer.StarterCharacterScripts.LocalScript
-- Wirus "oddycha": rosnie i maleje tylko wyglad (Cialo, bez kolizji).
-- Po przejsciu nosa wyglad to NowyWyglad (WirusPoNosie), wtedy oddycha jego Cialo.
-- UpperTorso to niewidzialna bryla kolizji o stalym rozmiarze. Nie zmieniaj jej rozmiaru
-- w petli: spychalo to gracza po zboczu i wygladalo jak slizganie.
local postac = script.Parent
local cialo = postac:WaitForChild("Cialo")
local nowe, bazaNowego
while true do
	local faza = os.clock() * math.pi * 2 / 3.4 -- jeden oddech trwa 3,4 s
	cialo.Size = Vector3.new(3.5, 3.5 + 0.5 * math.sin(faza), 3.5)
	if not nowe then
		local wyglad = postac:FindFirstChild("NowyWyglad")
		nowe = wyglad and wyglad:FindFirstChild("Cialo")
		bazaNowego = nowe and nowe.Size
	else
		nowe.Size = bazaNowego * Vector3.new(1, 1 + 0.08 * math.sin(faza), 1)
	end
	task.wait()
end
