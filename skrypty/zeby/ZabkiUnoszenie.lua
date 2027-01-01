-- StarterPlayer.StarterPlayerScripts.ZabkiUnoszenie (LocalScript). TYLKO W LOBBY.
-- Zabki z eventu "Tooth Rain", ktore juz stoja, unosza sie w gore i w dol i kreca sie tak samo jak zabki w ciele (TeethCollect.ANNIMACJA).
-- Tylko wyglad, u kazdego gracza osobno: serwer trzyma je w miejscu (DeszczZabkow wpisuje je w atrybut Stoi).
local RunService = game:GetService("RunService")

local WYSOKOSC = 1 -- o ile studow w gore
local OKRES = 3.4 -- sekund na jeden ruch tam i z powrotem
local OBROT = 6 -- sekund na jeden pelny obrot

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
		-- rowno w gore i rowno w dol; kazdy zaczyna od dolu, wiec nie skacze
		local czas = teraz - s[2]
		local y = (1 - math.abs(czas / OKRES % 1 * 2 - 1)) * WYSOKOSC
		table.insert(czesci, zabek)
		table.insert(miejsca, s[1] * CFrame.new(0, y, 0) * CFrame.Angles(0, czas / OBROT * 2 * math.pi, 0))
	end
	workspace:BulkMoveTo(czesci, miejsca, Enum.BulkMoveMode.FireCFrameChanged)
end)
