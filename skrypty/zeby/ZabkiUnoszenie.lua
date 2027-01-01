-- StarterPlayer.StarterPlayerScripts.ZabkiUnoszenie (LocalScript). TYLKO W LOBBY.
-- Zabki z eventu "Tooth Rain", ktore juz stoja, unosza sie w gore i w dol i kreca sie tak samo jak zabki w ciele (TeethCollect.ANNIMACJA).
-- Na koniec eventu leca do worka i maleja (atrybut Wciagany).
-- Tylko wyglad, u kazdego gracza osobno: serwer trzyma je w miejscu (DeszczZabkow wpisuje je w atrybut Stoi).
local RunService = game:GetService("RunService")

local WYSOKOSC = 1 -- o ile studow w gore
local OKRES = 3.4 -- sekund na jeden ruch tam i z powrotem
local OBROT = 6 -- sekund na jeden pelny obrot

local stojace = {} -- [zabek] = { miejsce, od kiedy }
local wciagane = {} -- [zabek] = { skad, od kiedy, wielkosc, ile sekund }

local function dodaj(zabek)
	local function sprawdz()
		local miejsce = zabek:GetAttribute("Stoi")
		if miejsce and not wciagane[zabek] then stojace[zabek] = { miejsce, os.clock() } end
	end
	zabek:GetAttributeChangedSignal("Stoi"):Connect(sprawdz)
	zabek:GetAttributeChangedSignal("Wciagany"):Connect(function()
		stojace[zabek] = nil
		wciagane[zabek] = { zabek.CFrame, os.clock(), zabek.Size, zabek:GetAttribute("Wciagany") }
	end)
	sprawdz()
end

local folder = workspace:WaitForChild("DeszczZabkow")
folder.ChildAdded:Connect(dodaj)
folder.ChildRemoved:Connect(function(zabek) stojace[zabek], wciagane[zabek] = nil, nil end)
for _, zabek in folder:GetChildren() do dodaj(zabek) end

RunService.RenderStepped:Connect(function()
	local teraz = os.clock()
	if next(wciagane) then
		local worek = folder:FindFirstChild("Worek")
		local otwor = worek and worek:FindFirstChild("Opening")
		for zabek, s in wciagane do
			local droga = math.min((teraz - s[2]) / s[4], 1) ^ 2 -- najpierw wolno, potem coraz szybciej
			if otwor then zabek.CFrame = s[1]:Lerp(CFrame.new(otwor.Position) * s[1].Rotation, droga) end
			zabek.Size = s[3] * (1 - 0.7 * droga)
			if droga == 1 or not otwor then zabek.LocalTransparencyModifier = 1 end
		end
	end
	if not next(stojace) then return end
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
