-- ServerScriptService.PlucaSerwer (Script)
-- Level w plucach: zakazanie pokoi, blony miedzy pokojami, makrofag, obroncy, kaszel, wyjscie, nagroda.
-- Liczby: ReplicatedStorage.PlucaDane. Oddech, sluz, skurcz i wyglad: PlucaKlient.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dane = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local stanAll = ReplicatedStorage:WaitForChild("PlucaStan") -- foldery "1" i "2" z atrybutami dla klienta
local zdarzenie = ReplicatedStorage:WaitForChild("PlucaZdarzenie")
local pluca = workspace:WaitForChild("Pluca")
local level = pluca:WaitForChild("level")
local PLASKO = Vector3.new(1, 0, 1)
local ZIELONY = Color3.fromRGB(110, 235, 60)
local los = Random.new()

local folder = Instance.new("Folder")
folder.Name = "PlucaWrogowie"
folder.Parent = workspace

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { pluca }
sciany.RespectCanCollide = true

local gracze = {} -- [gracz] = { nr, pokoj }, ostatnie miejsce zywego gracza

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return root, hum end
	return nil
end

local function wPokoju(nr, pokoj)
	local wynik = {}
	for gracz, g in gracze do
		if g.nr == nr and g.pokoj == pokoj then
			local root, hum = zywy(gracz)
			if root then table.insert(wynik, { gracz = gracz, root = root, hum = hum }) end
		end
	end
	return wynik
end

local function ileWPlucu(nr)
	local n = 0
	for _, g in gracze do
		if g.nr == nr then n += 1 end
	end
	return n
end

local function oglos(nr, tytul, napis)
	for gracz, g in gracze do
		if g.nr == nr then zdarzenie:FireClient(gracz, "Napis", tytul, napis) end
	end
end

----------------------------------------------------------------- stan pluca

local stany = {}

local function pomaluj(czesc, zakazona)
	czesc.Color = if zakazona then ZIELONY else czesc:GetAttribute("KolorPrzed")
	for _, t in czesc:GetChildren() do
		if t:IsA("Texture") then t.Color3 = if zakazona then ZIELONY else t:GetAttribute("KolorPrzed") end
	end
	czesc:SetAttribute("Zakazona", zakazona)
end

-- blona 1-4: przejscie do nastepnego pokoju, 5: skrot z pokoju 5 do 2
local function ustawBlone(s, numer, zamknieta)
	local b = s.blony[numer]
	b.CanCollide = zamknieta
	b.Transparency = if zamknieta then 0.1 else 1
end

local function usunObroncow(s)
	for model in s.obroncy do model:Destroy() end
	table.clear(s.obroncy)
end

local function reset(s)
	usunObroncow(s)
	for pokoj, lista in s.komorki do
		for _, k in lista do
			k.zakazona = false
			k.prompt.Enabled = true
			pomaluj(k.czesc, false)
		end
		s.zakazone[pokoj] = 0
		s.stan:SetAttribute("Z" .. pokoj, 0)
	end
	for numer in s.blony do ustawBlone(s, numer, true) end
	s.pustoOd = nil
	s.stan:SetAttribute("Kaszel", nil)
	s.stan:SetAttribute("Faza", "gra")
end

local function stworzObronce(s)
	local cfg = s.cfg
	local r = Dane.OBRONCA_R
	local model = Instance.new("Model")
	model.Name = "Lung defender"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.one * r * 2
	root.Position = Dane.lustro(s.nr, Vector3.new(-144 + los:NextNumber(-4, 4), -184, 36 + los:NextNumber(-4, 4)))
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root
	-- z Humanoidem, dzieki temu trafia go przycisk ATTACK
	local hum = Instance.new("Humanoid")
	hum.EvaluateStateMachine = false
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.MaxHealth = cfg.ObroncyHP
	hum.Health = cfg.ObroncyHP
	hum.Parent = model
	hum.HealthChanged:Connect(function(hp)
		if hp <= 0 and s.obroncy[model] then
			s.obroncy[model] = nil
			model:SetAttribute("Martwy", true)
			task.delay(0.3, model.Destroy, model)
		end
	end)
	model:SetAttribute("Wyglad", "Obronca")
	s.obroncy[model] = { root = root, nastepny = os.clock() + 1.5 }
	model.Parent = folder
end

local function kaszel(s)
	s.stan:SetAttribute("Faza", "kaszel")
	s.stan:SetAttribute("Kaszel", workspace:GetServerTimeNow())
	usunObroncow(s)
	oglos(s.nr, "IT'S GOING TO COUGH!", "The air will blow you to the exit")
	task.wait(Dane.PODMUCHY[#Dane.PODMUCHY] + 0.2)
	ustawBlone(s, 5, false)
	s.stan:SetAttribute("Faza", "wyjscie")
	oglos(s.nr, "A VESSEL BURST OPEN!", "Jump into the red vessel")
	-- druzyna moze sie podzielic na dwa pluca, solo robi sie je po kolei
	s.zaliczone = true
	for gracz, g in gracze do
		if g.nr == s.nr then gracz:SetAttribute("BylWPlucach", true) end
	end
	if not (stany[1].zaliczone and stany[2].zaliczone) then return end
	for _, gracz in Players:GetPlayers() do
		if gracz:GetAttribute("BylWPlucach") and not gracz:GetAttribute("PodwojnySkok") then
			gracz:SetAttribute("PodwojnySkok", true)
			task.delay(4, function()
				if gracz.Parent then zdarzenie:FireClient(gracz, "Napis", "DOUBLE JUMP!", "Both lungs infected. Jump again in the air") end
			end)
		end
	end
end

local POKOJ_GOTOWY = {
	{ "ROOM INFECTED!", "The hole in the floor is open" },
	{ "ROOM INFECTED!", "The round door is open" },
	{ "ROOM INFECTED!", "The next hole is open. Mind the macrophage!" },
	{ "ROOM INFECTED!", "Run through the tunnel when the lung breathes out" },
}

local function zakaz(s, pokoj, k, gracz)
	local g = gracze[gracz]
	if k.zakazona or s.stan:GetAttribute("Faza") ~= "gra" or not zywy(gracz) or not g or g.nr ~= s.nr then return end
	k.zakazona = true
	k.prompt.Enabled = false
	pomaluj(k.czesc, true)
	s.zakazone[pokoj] += 1
	local ile = s.zakazone[pokoj]
	s.stan:SetAttribute("Z" .. pokoj, ile)
	if ile < #s.komorki[pokoj] then
		if pokoj == 5 and Dane.OBRONA[ile] then
			oglos(s.nr, "THE LUNG FIGHTS BACK!", "White blood cells! Use ATTACK")
			for _ = 1, s.cfg.ObroncyIle + math.max(#wPokoju(s.nr, 5) - 1, 0) do stworzObronce(s) end
		end
		return
	end
	if pokoj == 5 then
		task.spawn(kaszel, s)
		return
	end
	ustawBlone(s, pokoj, false)
	oglos(s.nr, POKOJ_GOTOWY[pokoj][1], POKOJ_GOTOWY[pokoj][2])
	for inny, i in gracze do -- caly pokoj zakazony: pelne HP
		local _, hum = zywy(inny)
		if hum and i.nr == s.nr then hum.Health = hum.MaxHealth end
	end
end

for nr, cfg in Dane.PLUCA do
	local s = {
		nr = nr, cfg = cfg, obroncy = {}, zakazone = {}, blony = {},
		komorki = { {}, {}, {}, {}, {} }, -- [pokoj] = lista
		stan = stanAll:WaitForChild(tostring(nr)),
	}
	local function dodaj(pokoj, czesc, zasieg)
		czesc:SetAttribute("KolorPrzed", czesc.Color)
		for _, t in czesc:GetChildren() do
			if t:IsA("Texture") then t:SetAttribute("KolorPrzed", t.Color3) end
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Infect"
		prompt.ObjectText = if pokoj == 5 then "Air sac" else "Cell"
		prompt.HoldDuration = Dane.ZAKAZANIE[pokoj]
		prompt.MaxActivationDistance = zasieg
		prompt.RequiresLineOfSight = false
		prompt.Parent = czesc
		local k = { czesc = czesc, prompt = prompt, zakazona = false }
		prompt.Triggered:Connect(function(gracz) zakaz(s, pokoj, k, gracz) end)
		table.insert(s.komorki[pokoj], k)
	end
	for _, czesc in level:WaitForChild("komorki " .. nr):GetChildren() do
		dodaj(czesc:GetAttribute("Pokoj"), czesc, Dane.ZASIEG_KOMORKI)
	end
	for _, czesc in pluca:WaitForChild("puco " .. nr .. " pokoje"):GetChildren() do
		if czesc.Name == "Kulka" and czesc.Position.Y < -180 then dodaj(5, czesc, Dane.ZASIEG_PECHERZYKA) end
	end
	for numer = 1, 5 do s.blony[numer] = level:WaitForChild("blona " .. nr .. " " .. numer) end
	for pokoj, lista in s.komorki do s.stan:SetAttribute("N" .. pokoj, #lista) end
	stany[nr] = s
	reset(s)
end

----------------------------------------------------------------- makrofag

local function stworzMakrofaga(s)
	local M = Dane.MAKROFAG
	local model = Instance.new("Model")
	model.Name = "Macrophage"
	model:SetAttribute("Wyglad", "Makrofag") -- bez Humanoida: nie da sie go zabic
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.one * M.R * 2
	root.Position = Dane.lustro(s.nr, M.Trasa[1])
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = folder
	s.makrofag = { model = model, root = root, poz = root.Position, punkt = 1, spokojDo = 0, stoi = 0 }
end
for _, s in stany do stworzMakrofaga(s) end

-- rusza kula, slizga sie po scianach; zwraca nowe miejsce
local function krokKuli(poz, r, ruch)
	for _ = 1, 2 do
		if ruch.Magnitude < 0.001 then break end
		local hit = workspace:Spherecast(poz, r, ruch.Unit * (ruch.Magnitude + 0.2), sciany)
		if not hit then return poz + ruch end
		local n = hit.Normal
		ruch -= n * math.min(ruch:Dot(n), 0)
	end
	return poz
end

local function ruszajMakrofaga(s, dt, teraz)
	local M, m = Dane.MAKROFAG, s.makrofag
	if teraz < m.spokojDo then return end
	local cel, najblizej = nil, math.huge
	for _, g in wPokoju(s.nr, 3) do
		local d = g.root.Position - m.poz
		local dystans = d.Magnitude
		if dystans < M.R + 2.6 then
			g.hum:TakeDamage(s.cfg.MakrofagObrazenia)
			local bok = d * PLASKO
			zdarzenie:FireClient(g.gracz, "Pchnij", (if bok.Magnitude > 0.1 then bok.Unit else Dane.os(s.nr)) * 34)
			m.spokojDo = teraz + M.Przerwa
			m.slad = nil
			m.model:SetAttribute("Zly", false)
			return
		end
		-- gracza za naczyniem nie widac i nie slychac
		local slychac = dystans < M.Czuje
		if not slychac and g.root.AssemblyLinearVelocity.Magnitude > M.Halas and dystans < M.Slyszy then
			slychac = workspace:Raycast(m.poz, d, sciany) == nil
		end
		if slychac and dystans < najblizej then cel, najblizej = g.root.Position, dystans end
	end
	if cel then
		m.slad = Vector3.new(cel.X, m.poz.Y, cel.Z)
		m.sladDo = teraz + 4
	elseif m.slad and (teraz > m.sladDo or (m.slad - m.poz).Magnitude < 1.5) then
		m.slad = nil
		m.spokojDo = teraz + 1 -- rozglada sie
	end
	local zly = m.slad ~= nil
	if m.model:GetAttribute("Zly") ~= zly then m.model:SetAttribute("Zly", zly) end

	local dokad = m.slad or Dane.lustro(s.nr, M.Trasa[m.punkt])
	local droga = (dokad - m.poz) * PLASKO
	if not zly and droga.Magnitude < 1.5 then
		m.punkt = m.punkt % #M.Trasa + 1
		return
	end
	if droga.Magnitude < 0.05 then return end
	local krok = math.min((if zly then s.cfg.MakrofagPogon else s.cfg.MakrofagSpacer) * dt, droga.Magnitude)
	local nowa = krokKuli(m.poz, M.R - 0.3, droga.Unit * krok)
	nowa = Vector3.new(nowa.X, dokad.Y, nowa.Z)
	-- utknal: idzie do nastepnego punktu trasy
	m.stoi = if (nowa - m.poz).Magnitude < krok * 0.2 then m.stoi + dt else 0
	if m.stoi > 1.5 then
		m.stoi, m.slad = 0, nil
		m.punkt = m.punkt % #M.Trasa + 1
	end
	m.poz = nowa
	m.root.Position = nowa
end

----------------------------------------------------------------- obroncy

local function ruszajObroncow(s, dt, teraz)
	if not next(s.obroncy) then return end
	local cele = wPokoju(s.nr, 5)
	local r = Dane.OBRONCA_R
	for model, o in s.obroncy do
		local poz = o.root.Position
		local cel, dystans = nil, math.huge
		for _, g in cele do
			local d = (g.root.Position - poz).Magnitude
			if d < dystans then cel, dystans = g, d end
		end
		if not cel then continue end
		if dystans < r + 2.8 then
			if teraz >= o.nastepny then
				o.nastepny = teraz + Dane.OBRONCA_PRZERWA
				cel.hum:TakeDamage(s.cfg.ObroncyObrazenia)
			end
			continue
		end
		local ruch = (cel.root.Position - poz).Unit * math.min(s.cfg.ObroncyPredkosc * dt, dystans)
		for inny, i in s.obroncy do -- nie wchodza w siebie
			local od = poz - i.root.Position
			if inny ~= model and od.Magnitude < r * 2.2 and od.Magnitude > 0.01 then ruch += od.Unit * 4 * dt end
		end
		o.root.Position = krokKuli(poz, r - 0.2, ruch)
	end
end

----------------------------------------------------------------- skurcz w tunelu

-- Klient zglasza, ze scisnal go zwieracz. Serwer sprawdza miejsce i sam liczy obrazenia.
local ostatniSkurcz = {}
zdarzenie.OnServerEvent:Connect(function(gracz, co)
	if co ~= "Skurcz" then return end
	local root, hum = zywy(gracz)
	local nr = root and Dane.gdzie(root.Position)
	if not nr or os.clock() - (ostatniSkurcz[gracz] or 0) < 0.8 then return end
	if (root.Position - Dane.lustro(nr, Dane.TUNEL)).Magnitude > 35 then return end
	ostatniSkurcz[gracz] = os.clock()
	hum:TakeDamage(Dane.PLUCA[nr].SkurczObrazenia)
end)

----------------------------------------------------------------- wejscie, wyjscie, odrodzenie

local function przenies(gracz, cel)
	pcall(function() gracz:RequestStreamAroundAsync(cel, 5) end)
	local postac = gracz.Character
	if postac and postac.Parent then postac:PivotTo(CFrame.new(cel) * postac:GetPivot().Rotation) end
end

-- z pierwszego pluca do drugiego, a gdy oba sa zakazone, do ust
local function uciekl(gracz, nr)
	local drugie = 3 - nr
	local koniec = stany[1].zaliczone and stany[2].zaliczone
	gracz:SetAttribute("PlucoUcieka", true)
	if koniec then
		gracze[gracz] = nil
		local start = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
		przenies(gracz, start.Position + Vector3.new(los:NextNumber(-3, 3), 5, los:NextNumber(-3, 3)))
		zdarzenie:FireClient(gracz, "Napis", "BOTH LUNGS INFECTED!", "The blood carried you back to the mouth")
	else
		gracze[gracz] = { nr = drugie, pokoj = 1 }
		przenies(gracz, Dane.lustro(drugie, Dane.ODRODZENIA[1]))
	end
	task.wait(0.5)
	gracz:SetAttribute("PlucoUcieka", nil)
end

local function sprawdzGraczy(teraz)
	for _, gracz in Players:GetPlayers() do
		local root = zywy(gracz)
		-- martwy zostaje zapamietany: po odrodzeniu wraca do tego samego pokoju
		if root and not gracz:GetAttribute("PlucoWraca") and not gracz:GetAttribute("PlucoUcieka") then
			local nr, pokoj = Dane.gdzie(root.Position)
			gracze[gracz] = if nr then { nr = nr, pokoj = pokoj } else nil
			if nr and stany[nr].stan:GetAttribute("Faza") == "wyjscie"
				and (root.Position - Dane.lustro(nr, Dane.WYJSCIE)).Magnitude < Dane.WYJSCIE_R + 0.5 then
				task.spawn(uciekl, gracz, nr)
			end
		end
	end
	for nr, s in stany do
		if s.stan:GetAttribute("Faza") ~= "wyjscie" or ileWPlucu(nr) > 0 then
			s.pustoOd = nil
		else
			s.pustoOd = s.pustoOd or teraz
			if teraz - s.pustoOd > Dane.RESET then
				reset(s)
				-- oba zrobione i puste: caly level zaczyna sie od nowa
				if stany[1].zaliczone and stany[2].zaliczone and ileWPlucu(3 - nr) == 0 then
					stany[1].zaliczone, stany[2].zaliczone = nil, nil
				end
			end
		end
	end
end

local function poOdrodzeniu(gracz, postac)
	local g = gracze[gracz]
	if not g then return end
	gracz:SetAttribute("PlucoWraca", true)
	if postac:WaitForChild("HumanoidRootPart", 10) then
		task.wait(0.2)
		local tarcza = Instance.new("ForceField")
		tarcza.Parent = postac
		task.delay(4, tarcza.Destroy, tarcza)
		przenies(gracz, Dane.lustro(g.nr, Dane.ODRODZENIA[g.pokoj]))
	end
	task.wait(0.5)
	gracz:SetAttribute("PlucoWraca", nil)
end

local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(function(postac) poOdrodzeniu(gracz, postac) end)
end
Players.PlayerAdded:Connect(dodajGracza)
for _, gracz in Players:GetPlayers() do dodajGracza(gracz) end
Players.PlayerRemoving:Connect(function(gracz)
	gracze[gracz] = nil
	ostatniSkurcz[gracz] = nil
end)

local zapas, sprawdzOd = 0, 0
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.15
		sprawdzGraczy(teraz)
	end
	zapas += dt
	if zapas < 1 / 30 then return end
	local krok = math.min(zapas, 0.1)
	zapas = 0
	for nr, s in stany do
		if ileWPlucu(nr) > 0 then
			ruszajMakrofaga(s, krok, teraz)
			ruszajObroncow(s, krok, teraz)
		end
	end
end)
