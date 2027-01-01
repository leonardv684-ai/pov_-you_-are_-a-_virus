-- StarterPlayer.StarterPlayerScripts.ZabkiUnoszenie (LocalScript). TYLKO W LOBBY.
-- Zabki z eventu "Tooth Rain", ktore juz stoja, leciutko unosza sie w gore i w dol, zeby bylo widac, ze sa do zebrania.
-- Tylko wyglad, u kazdego gracza osobno: serwer trzyma je w miejscu (DeszczZabkow wpisuje je w atrybut Stoi).
local RunService = game:GetService("RunService")

local WYSOKOSC = 0.15 -- ile studow w gore i w dol
local OKRES = 2 -- sekund na jeden ruch tam i z powrotem

local stojace = {} -- [zabek] = { miejsce, od kiedy }

local function dodaj(zabek)
	local function sprawdz()
		local miejsce = zabek:GetAttribute("Stoi")
		if miejsce then stojace[zabek] = { miejsce, os.clock() } end
	end
	zabek:GetAttributeChangedSignal("Stoi"):Connect(sprawdz)
	sprawdz()
end

local folder = workspace:WaitForChild("DeszczZabkow")
folder.ChildAdded:Connect(dodaj)
folder.ChildRemoved:Connect(function(zabek) stojace[zabek] = nil end)
for _, zabek in folder:GetChildren() do dodaj(zabek) end

RunService.RenderStepped:Connect(function()
	if not next(stojace) then return end
	local teraz = os.clock()
	local czesci, miejsca = {}, {}
	for zabek, s in stojace do
		-- kazdy zaczyna od srodka ruchu, wiec nie skacze
		local y = math.sin((teraz - s[2]) * 2 * math.pi / OKRES) * WYSOKOSC
		table.insert(czesci, zabek)
		table.insert(miejsca, s[1] + Vector3.new(0, y, 0))
	end
	workspace:BulkMoveTo(czesci, miejsca, Enum.BulkMoveMode.FireCFrameChanged)
end)
