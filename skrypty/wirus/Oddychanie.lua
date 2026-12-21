-- StarterPlayer.StarterCharacterScripts.LocalScript
-- Wirus "oddycha": rosnie i maleje tylko wyglad (Cialo, bez kolizji).
-- UpperTorso to niewidzialna bryla kolizji o stalym rozmiarze. Nie zmieniaj jej rozmiaru
-- w petli: spychalo to gracza po zboczu i wygladalo jak slizganie.
local cialo = script.Parent:WaitForChild("Cialo")
while true do
	local faza = os.clock() * math.pi * 2 / 3.4 -- jeden oddech trwa 3,4 s
	cialo.Size = Vector3.new(3.5, 3.5 + 0.5 * math.sin(faza), 3.5)
	task.wait()
end
