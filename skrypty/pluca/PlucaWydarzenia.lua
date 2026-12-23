-- ServerScriptService.PlucaWydarzenia (Script)
-- Wydarzenia w plucach: kaszel, pyl (u palacza smola) i sluz spod podlogi. Osobno dla kazdego pluca, w losowej kolejnosci.
-- Sa tylko w pokojach z POKOJE: w 3 trzeba stac cicho przy makrofagu, a w 4 jest tunel ze zwieraczami.
-- Efekty rysuje BrzuchKlient, napisy PlucaKlient. Postep pluc liczy PlucaSerwer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dane = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local stanAll = ReplicatedStorage:WaitForChild("PlucaStan")
local efekty = ReplicatedStorage:WaitForChild("BrzuchZdarzenie")
local napisy = ReplicatedStorage:WaitForChild("PlucaZdarzenie")
local los = Random.new()
local PLASKO = Vector3.new(1, 0, 1)

local POKOJE = { [1] = true, [2] = true, [5] = true }
local PIERWSZE, PRZERWA = 20, { 25, 35 } -- sekundy od wejscia do pluca i miedzy wydarzeniami
local NIETYKALNY = 1.8
local SLUZ = Color3.fromRGB(190, 215, 110)
local W = {
	kaszel = { Trwa = 9, Co = 2.8, Sila = 26, Dmucha = 0.9, Napis = { "THE HUMAN IS COUGHING!", "The air pushes you. Walk against it" } },
	pyl = { Trwa = 13, Co = 1.7, Czas = 1.6, R = 3.6, Boli = 5, Celnie = 0.35, Rozrzut = 12,
		Napis = { "THE HUMAN BREATHED IN DUST!", "Stay away from the circles on the floor" },
		NapisPalacz = { "TAR IS DRIPPING FROM CIGARETTES!", "Stay away from the circles on the floor" } },
	sluz = { Trwa = 12, Co = 2.2, Czas = 1.1, R = 3.8, Boli = 5, Napis = { "MUCUS BURSTS FROM THE FLOOR!", "Run away when it bubbles under you" } },
}
local PALACZ_BOLI = 1.4 -- u palacza boli mocniej

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { workspace:WaitForChild("Pluca") }
sciany.RespectCanCollide = true

local function wPlucu(nr) -- zywi gracze w pokojach z wydarzeniami
	local wynik = {}
	for _, gracz in Players:GetPlayers() do
		local postac = gracz.Character
		local hum = postac and postac:FindFirstChildOfClass("Humanoid")
		local root = postac and postac:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 and not gracz:GetAttribute("PlucoWraca") then
			local n, pokoj = Dane.gdzie(root.Position)
			if n == nr and POKOJE[pokoj] then table.insert(wynik, { gracz = gracz, hum = hum, root = root, pokoj = pokoj }) end
		end
	end
	return wynik
end

local function ziemia(g, d) -- podloga obok gracza, nigdy za sciana
	local start = g.root.Position + Vector3.new(0, 1, 0)
	if d.Magnitude > 0.5 then
		local h = workspace:Raycast(start, d.Unit * (d.Magnitude + 2), sciany)
		if h then d = d.Unit * math.max(h.Distance - 2, 0) end
	end
	local h = workspace:Raycast(start + d, Vector3.new(0, -25, 0), sciany)
	return if h and h.Normal.Y > 0.6 then h.Position else nil
end

local nietykalny = {}
local function uderz(nr, punkt, r, boli)
	local teraz = os.clock()
	for _, g in wPlucu(nr) do
		local d = g.root.Position - punkt
		if (d * PLASKO).Magnitude < r + 1 and d.Y > -3 and d.Y < 8 and teraz > (nietykalny[g.gracz] or 0) then
			nietykalny[g.gracz] = teraz + NIETYKALNY
			g.hum:TakeDamage(boli)
		end
	end
end
Players.PlayerRemoving:Connect(function(gracz) nietykalny[gracz] = nil end)

local tyk = {
	kaszel = function(nr, cfg, ludzie)
		local kat = los:NextNumber(0, 2 * math.pi)
		for _, g in ludzie do efekty:FireClient(g.gracz, "Wiatr", Vector3.new(math.cos(kat), 0, math.sin(kat)) * cfg.Sila, cfg.Dmucha) end
	end,
	pyl = function(nr, cfg, ludzie, boli)
		for _, g in ludzie do
			local d = g.root.AssemblyLinearVelocity * PLASKO * cfg.Czas * 0.8
			if los:NextNumber() > cfg.Celnie then
				local kat = los:NextNumber(0, 2 * math.pi)
				d = Vector3.new(math.cos(kat), 0, math.sin(kat)) * los:NextNumber(3, cfg.Rozrzut)
			end
			local punkt = ziemia(g, d)
			if not punkt then continue end
			local sufit = workspace:Raycast(punkt + Vector3.new(0, 1, 0), Vector3.new(0, 60, 0), sciany)
			local wys = math.clamp((if sufit then sufit.Distance else 24) - 4, 6, 40)
			for _, inny in ludzie do efekty:FireClient(inny.gracz, "Spada", if Dane.PLUCA[nr].Palacz then "smola" else "pyl", punkt, wys, cfg.Czas, 1, cfg.R) end
			task.delay(cfg.Czas, uderz, nr, punkt, cfg.R, cfg.Boli * boli)
		end
	end,
	sluz = function(nr, cfg, ludzie, boli)
		for _, g in ludzie do
			local punkt = ziemia(g, g.root.AssemblyLinearVelocity * PLASKO * 0.4)
			if not punkt then continue end
			for _, inny in ludzie do efekty:FireClient(inny.gracz, "Gejzer", punkt, cfg.Czas, cfg.R, SLUZ) end
			task.delay(cfg.Czas, uderz, nr, punkt, cfg.R, cfg.Boli * boli)
		end
	end,
}

for nr in Dane.PLUCA do
	task.spawn(function()
		local stan = stanAll:WaitForChild(tostring(nr))
		local boli = if Dane.PLUCA[nr].Palacz then PALACZ_BOLI else 1
		local worek, nastepne, teraz = {}, nil, nil
		while true do
			task.wait(0.5)
			local ludzie = wPlucu(nr)
			if #ludzie == 0 or stan:GetAttribute("Faza") ~= "gra" then
				if #ludzie == 0 then nastepne = nil end
				continue
			end
			teraz = os.clock()
			nastepne = nastepne or teraz + PIERWSZE
			if teraz < nastepne then continue end
			if #worek == 0 then
				for nazwa in W do table.insert(worek, nazwa) end
				los:Shuffle(worek)
			end
			local nazwa = table.remove(worek)
			local cfg = W[nazwa]
			local napis = if boli > 1 and cfg.NapisPalacz then cfg.NapisPalacz else cfg.Napis
			for _, g in ludzie do napisy:FireClient(g.gracz, "Napis", napis[1], napis[2]) end
			task.wait(1)
			local koniec = os.clock() + cfg.Trwa
			while os.clock() < koniec and stan:GetAttribute("Faza") == "gra" do
				tyk[nazwa](nr, cfg, wPlucu(nr), boli)
				task.wait(cfg.Co)
			end
			nastepne = os.clock() + los:NextNumber(PRZERWA[1], PRZERWA[2])
		end
	end)
end
