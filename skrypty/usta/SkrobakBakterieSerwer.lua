-- ServerScriptService.SkrobakBakterieSerwer (Script)
-- Usta: dobre bakterie z nosa przeszkadzaja graczom, ktorzy jeszcze nie znalezli skrobaka.
-- Zwykle wychodza niebieskie (rodzaj 1), a co kilka sztuk zolta z drugiego poziomu (rodzaj 2).
-- Liczby: ReplicatedStorage.NosWalkaDane (SKROBAK i WIRUSY). Wyglad, HP nad glowa i plucie: NosWalkaKlient i NosWalkaSerwer.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Dane = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local Ruch = require(ServerScriptService:WaitForChild("BakterieRuch"))
local CFG = Dane.SKROBAK

local KROK = 1 / 30
local WYJSCIE = 0.8 -- tyle sekund bakteria wychodzi z podlogi
local los = Random.new()

local folder = Instance.new("Folder")
folder.Name = "UstaBakterie"
folder.Parent = workspace

local bakterie = {} -- [model] = dane bakterii
local szukaja = {} -- [gracz] = { root, hum }: jest w ustach i nie ma jeszcze skrobaka
local spokojDo = {} -- [gracz] = do kiedy bakterie go nie ruszaja (po starcie i po smierci)
local params

----------------------------------------------------------------- kto szuka skrobaka

local function wKrwiobiegu(p)
	local s, odl = Krew.Najblizszy(p)
	return Krew.Strefa(s) ~= "rynna" and odl < Krew.Promien(s) + 1
end

local function sprawdzGraczy(teraz)
	table.clear(szukaja)
	local pomijane = { folder }
	local kamien = workspace:FindFirstChild("KamienNazebny")
	local kamienStoi = kamien ~= nil and not kamien:GetAttribute("Zdjety") -- bez kamienia skrobak nie jest juz potrzebny
	for _, gracz in Players:GetPlayers() do
		local postac = gracz.Character
		if postac then
			table.insert(pomijane, postac)
			local plecak = gracz:FindFirstChildOfClass("Backpack")
			if postac:FindFirstChild("Dental Scraper") or (plecak and plecak:FindFirstChild("Dental Scraper")) then
				gracz:SetAttribute("ZnalazlSkrobak", true) -- po smierci tez ma juz spokoj
			end
			local hum = postac:FindFirstChildOfClass("Humanoid")
			local root = postac:FindFirstChild("HumanoidRootPart")
			if not spokojDo[gracz] and gracz.Presence == Enum.PlayerPresence.Connected then
				spokojDo[gracz] = teraz + CFG.Spokoj
			end
			if kamienStoi and hum and root and hum.Health > 0 and not gracz:GetAttribute("ZnalazlSkrobak")
				and teraz >= (spokojDo[gracz] or math.huge)
				and Ruch.wUstach(root.Position) and not gracz:GetAttribute("WNosie") and not wKrwiobiegu(root.Position) then
				-- niewidzialny (Invisibility z panelu admina): bakterie wychodza jak zawsze, ale go nie widza
				szukaja[gracz] = { root = root, hum = hum, niewidzialny = postac:GetAttribute("AdminInvisible") == true }
			end
		end
	end
	local nowe = RaycastParams.new()
	nowe.FilterType = Enum.RaycastFilterType.Exclude
	nowe.FilterDescendantsInstances = pomijane
	nowe.RespectCanCollide = true
	params = nowe
end

local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(function() spokojDo[gracz] = nil end) -- odliczanie od nowa
end
Players.PlayerAdded:Connect(dodajGracza)
for _, gracz in Players:GetPlayers() do dodajGracza(gracz) end
Players.PlayerRemoving:Connect(function(gracz)
	szukaja[gracz] = nil
	spokojDo[gracz] = nil
end)

local function najblizszy(pozycja)
	local cel, dystans, doNiewidzialnego, odKogo = nil, math.huge, math.huge, nil
	for _, g in szukaja do
		if g.root.Parent and g.hum.Health > 0 then
			local d = (g.root.Position - pozycja).Magnitude
			if g.niewidzialny then
				if d < doNiewidzialnego then doNiewidzialnego, odKogo = d, g.root.Position end
			elseif d < dystans then
				cel, dystans = g, d
			end
		end
	end
	return cel, dystans, doNiewidzialnego, odKogo
end

----------------------------------------------------------------- bakterie

-- Tak jak w nosie: na serwerze niewidzialna kula z HP, a model dorysowuje klient (tag NosWirus).
local function stworz(rodzaj, ziemia, teraz)
	local cfg = Dane.WIRUSY[rodzaj]
	local r = cfg.Srednica / 2
	local model = Instance.new("Model")
	model.Name = "Mouth bacteria " .. rodzaj
	model:SetAttribute("Rodzaj", rodzaj)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.one * cfg.Srednica
	root.Position = ziemia - Vector3.new(0, r, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root
	local hum = Instance.new("Humanoid")
	hum.EvaluateStateMachine = false
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.MaxHealth = cfg.HP
	hum.Health = cfg.HP
	hum.Parent = model

	local w = {
		model = model, root = root, cfg = cfg, r = r, poz = root.Position, rodzaj = rodzaj,
		strona = if los:NextNumber() < 0.5 then 1 else -1,
		start = teraz, zPoz = root.Position, naPoz = ziemia + Vector3.new(0, r + 0.2, 0),
		nastepny = teraz + WYJSCIE + 0.5,
		sprawdz = teraz + 5, bylo = root.Position,
	}
	hum.HealthChanged:Connect(function(zdrowie)
		if zdrowie > 0 or not bakterie[model] then return end
		bakterie[model] = nil
		model:SetAttribute("Martwy", true) -- klient pokazuje pekniecie
		task.delay(0.3, model.Destroy, model)
	end)
	CollectionService:AddTag(model, "NosWirus")
	bakterie[model] = w
	model.Parent = folder
end

local function usun(w, pekniecie)
	bakterie[w.model] = nil
	if pekniecie then
		w.model:SetAttribute("Martwy", true)
		task.delay(0.3, w.model.Destroy, w.model)
	else
		w.model:Destroy()
	end
end

local function ruszaj(w, dt, teraz)
	local wyszla = (teraz - w.start) / WYJSCIE
	if wyszla < 1 then
		w.poz = w.zPoz:Lerp(w.naPoz, wyszla)
		w.root.Position = w.poz
		return
	end

	local cel, dystans, doNiewidzialnego, odKogo = najblizszy(w.poz)
	if not cel or (dystans > CFG.Zgubiona and doNiewidzialnego <= CFG.Zgubiona) then -- obok jest tylko niewidzialny: krazy
		w.zamachDo, w.sprawdz, w.bylo = nil, teraz + 5, w.poz
		if odKogo then
			Ruch.krazy(w, odKogo, dt, teraz, params, los, nil, bakterie)
			w.root.Position = w.poz
		end
		return
	end
	Ruch.dosc(w)
	local cfg = w.cfg
	if w.zamachDo then
		if teraz < w.zamachDo then return end
		w.zamachDo = nil
		w.nastepny = teraz + cfg.Przerwa
		if dystans <= cfg.Zasieg + 1 then cel.hum:TakeDamage(cfg.Obrazenia) end
		return
	end

	-- zgubiona albo zaklinowana znika, a w jej miejsce wyjdzie nowa blizej gracza
	if dystans > CFG.Zgubiona then return usun(w) end
	if teraz >= w.sprawdz then
		if dystans > cfg.Zasieg + 2 and (w.poz - w.bylo).Magnitude < 3 then return usun(w) end
		w.sprawdz, w.bylo = teraz + 5, w.poz
	end

	local celPoz = cel.root.Position
	if dystans <= cfg.Zasieg and not workspace:Raycast(w.poz, celPoz - w.poz, params) then
		if teraz >= w.nastepny then
			w.zamachDo = teraz + Dane.ZAMACH
			w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
			return
		end
		if dystans <= cfg.Zasieg * 0.8 then return end
	end
	Ruch.krok(w, celPoz + Vector3.new(0, w.r - 1.5, 0), dt, teraz, params)

	-- bakterie nie wchodza w siebie
	for _, inna in bakterie do
		if inna ~= w then
			local od = (w.poz - inna.poz) * Vector3.new(1, 0, 1)
			local brak = w.r + inna.r + 0.5 - od.Magnitude
			if brak > 0 and od.Magnitude > 0.01 and not workspace:Raycast(w.poz, od.Unit * (w.r + 0.5), params) then
				w.poz += od.Unit * math.min(brak, 6 * dt)
			end
		end
	end
	w.root.Position = w.poz
end

----------------------------------------------------------------- wypuszczanie

local wypuszczone = 0
local nastepnaZolta = los:NextInteger(CFG.ZoltaCo.Min, CFG.ZoltaCo.Max)
local nastepnaOd = 0

local function wypuszczaj(teraz)
	local gracze = {}
	local niewidzialni = {}
	for _, g in szukaja do table.insert(if g.niewidzialny then niewidzialni else gracze, g) end
	if #gracze == 0 then gracze = { niewidzialni[1] } end
	if #gracze == 0 or teraz < nastepnaOd then return end

	local ile, zolte = 0, 0
	for _, w in bakterie do
		ile += 1
		if w.rodzaj == "2" then zolte += 1 end
	end
	local mnoznik = 1 + Dane.NA_GRACZA * (#gracze - 1)
	if ile >= math.floor(CFG.Naraz * mnoznik) then
		nastepnaOd = teraz + CFG.Co / mnoznik -- po zabiciu chwila oddechu
		return
	end

	local zolta = wypuszczone + 1 >= nastepnaZolta and zolte < CFG.ZolteNaraz
	local rodzaj = if zolta then "2" else "1"
	local cel = gracze[los:NextInteger(1, #gracze)]
	local ziemia = Ruch.miejsce(cel.root.Position, Dane.WIRUSY[rodzaj].Srednica, CFG.Od, CFG.Do, params, los)
	if not ziemia then return end -- ciasno: nastepna proba za chwile
	stworz(rodzaj, ziemia, teraz)
	wypuszczone += 1
	if zolta then nastepnaZolta = wypuszczone + los:NextInteger(CFG.ZoltaCo.Min, CFG.ZoltaCo.Max) end
	nastepnaOd = teraz + CFG.Co / mnoznik
end

local zapas, sprawdzOd, pustoOd = 0, 0, nil
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.25
		sprawdzGraczy(teraz)
		if next(szukaja) then
			pustoOd = nil
			wypuszczaj(teraz)
		else
			-- wszyscy maja skrobak, wyszli albo zgineli: bakterie pekaja
			pustoOd = pustoOd or teraz
			if teraz - pustoOd > 1 then
				for _, w in bakterie do usun(w, true) end
			end
		end
	end
	zapas += dt
	if zapas < KROK then return end
	local krok = math.min(zapas, 0.1)
	zapas = 0
	for _, w in bakterie do ruszaj(w, krok, teraz) end
end)
