-- ServerScriptService.NosWalkaSerwer (Script)
-- Level w nosie: 4 fazy wirusow z komor (iglo), potki, boss i nagrody.
-- Liczby: ReplicatedStorage.NosWalkaDane. Wyglad wirusow i napisy: NosWalkaKlient.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Dane = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local stan = ReplicatedStorage:WaitForChild("NosWalkaStan") -- atrybuty dla ekranu gracza
local plucie = ReplicatedStorage:WaitForChild("NosPlucie")
local nagroda = ServerStorage:WaitForChild("UpuscNagrode")
local nos = workspace:WaitForChild("Nos")
local komory = Dane.komory(nos:WaitForChild("wejscia"))

local PLASKO = Vector3.new(1, 0, 1)
local KROK = 1 / 30
local los = Random.new()

local folder = Instance.new("Folder")
folder.Name = "NosWirusy"
folder.Parent = workspace

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { nos }
sciany.RespectCanCollide = true

local wrogowie = {} -- [model] = dane wirusa
local kule = {} -- lecace kule bossa
local walka = false
local wNosie = {} -- [gracz] = true

----------------------------------------------------------------- gracze

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return root, hum end
	return nil
end

local function sprawdzGraczy()
	for _, gracz in Players:GetPlayers() do
		local root = zywy(gracz)
		-- martwy zostaje zapamietany: po odrodzeniu wraca do walki
		if root and not gracz:GetAttribute("WracaDoNosa") then
			local jest = Dane.wNosie(komory, root.Position)
			wNosie[gracz] = jest or nil
			if gracz:GetAttribute("WNosie") ~= jest then gracz:SetAttribute("WNosie", jest) end
		end
	end
end

local function najblizszy(pozycja)
	local cel, celHum, dystans = nil, nil, math.huge
	for gracz in wNosie do
		local root, hum = zywy(gracz)
		if root then
			local d = (root.Position - pozycja).Magnitude
			if d < dystans then cel, celHum, dystans = root, hum, d end
		end
	end
	return cel, celHum, dystans
end

local function iluWalczy()
	local n = 0
	for _ in wNosie do n += 1 end
	return math.max(n, 1)
end

local function czekajNaGraczy()
	while not najblizszy(Dane.ODRODZENIE) do task.wait(0.5) end
end

-- kto zginal w trakcie walki, wraca na podest w nosie, a faza trwa dalej
local function poOdrodzeniu(gracz, postac)
	if not (walka and wNosie[gracz]) then return end
	gracz:SetAttribute("WracaDoNosa", true)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if root then
		pcall(function() gracz:RequestStreamAroundAsync(Dane.ODRODZENIE, 5) end)
		task.wait(0.2)
		if postac.Parent and walka then
			local tarcza = Instance.new("ForceField")
			tarcza.Parent = postac
			task.delay(4, tarcza.Destroy, tarcza)
			postac:PivotTo(CFrame.lookAlong(Dane.ODRODZENIE + Vector3.new(los:NextNumber(-8, 8), 0, 0), Vector3.zAxis))
		end
	end
	task.wait(0.5)
	gracz:SetAttribute("WracaDoNosa", nil)
end

local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(function(postac) poOdrodzeniu(gracz, postac) end)
end
Players.PlayerAdded:Connect(dodajGracza)
for _, gracz in Players:GetPlayers() do dodajGracza(gracz) end
Players.PlayerRemoving:Connect(function(gracz) wNosie[gracz] = nil end)

----------------------------------------------------------------- wirusy

-- Na serwerze wirus to niewidzialna kula z HP. Model dorysowuje klient, dlatego ruch jest plynny.
local function stworz(rodzaj, cfg, hp, numerKomory)
	local srednica = cfg.Srednica
	local poz = cfg.Start or komory[numerKomory].srodek + Vector3.new(0, srednica / 2 + 0.6, 0)

	local model = Instance.new("Model")
	model.Name = if rodzaj == "Boss" then "Giant virus" else "Nose virus " .. rodzaj
	model:SetAttribute("Rodzaj", rodzaj)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.one * srednica
	root.Position = poz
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
	hum.MaxHealth = hp
	hum.Health = hp
	hum.Parent = model

	local w = {
		model = model, root = root, hum = hum, cfg = cfg, poz = poz, r = srednica / 2,
		komora = numerKomory, nastepny = os.clock() + 1, boss = rodzaj == "Boss",
	}
	hum.HealthChanged:Connect(function(zdrowie)
		if w.boss then stan:SetAttribute("BossHP", math.max(zdrowie, 0)) end
		if zdrowie > 0 or w.martwy then return end
		w.martwy = true
		wrogowie[model] = nil
		model:SetAttribute("Martwy", true) -- klient pokazuje pekniecie
		task.delay(0.3, model.Destroy, model)
	end)
	CollectionService:AddTag(model, "NosWirus")
	model.Parent = folder
	wrogowie[model] = w
	return w
end

local function ruszajMalego(w, dt, teraz)
	local cfg = w.cfg
	local cel, celHum, dystans = najblizszy(w.poz)

	if w.zamachDo then
		if teraz < w.zamachDo then return end
		w.zamachDo = nil
		w.nastepny = teraz + cfg.Przerwa
		if cel and dystans <= cfg.Zasieg + 1 then celHum:TakeDamage(cfg.Obrazenia) end
		return
	end

	local punkt, dokad
	if cel then
		local celPoz = cel.Position + Vector3.new(0, w.r - 1.5, 0)
		punkt, dokad = Dane.droga(komory, w.komora, Dane.ktoraKomora(komory, cel.Position), celPoz, w.r + 0.6)
		if dokad == (w.komora or false) then
			if dystans <= cfg.Zasieg and teraz >= w.nastepny then
				w.zamachDo = teraz + Dane.ZAMACH
				w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
				return
			end
			if dystans <= cfg.Zasieg * 0.8 then punkt = nil end
		end
	elseif w.komora then
		punkt, dokad = komory[w.komora].wejscie + Vector3.new(0, w.r + 0.6, 0), false
	end

	local nowa = w.poz
	if punkt then
		local droga = punkt - nowa
		if dokad ~= (w.komora or false) and droga.Magnitude < 2 then
			w.komora = dokad or nil
		elseif droga.Magnitude > 0.05 then
			nowa += droga.Unit * math.min(cfg.Predkosc * dt, droga.Magnitude)
		end
	end
	-- wirusy nie wchodza w siebie
	if not w.komora then
		for _, inny in wrogowie do
			if inny ~= w and not inny.boss then
				local od = (nowa - inny.poz) * PLASKO
				local brak = w.r + inny.r + 0.5 - od.Magnitude
				if brak > 0 and od.Magnitude > 0.01 then nowa += od.Unit * math.min(brak, 6 * dt) end
			end
		end
	end
	-- nie wchodzi w podloge; gdy cel jest nizej, przelatuje przez droge, zeby na niej nie utknac
	local wDol = punkt and punkt.Y < nowa.Y - 3
	local ziemia = not wDol and workspace:Raycast(nowa + Vector3.new(0, 2.5, 0), Vector3.new(0, -2.5 - w.r, 0), sciany)
	if ziemia then nowa = Vector3.new(nowa.X, ziemia.Position.Y + w.r + 0.2, nowa.Z) end
	w.poz = nowa
	w.root.Position = nowa
end

----------------------------------------------------------------- boss

local function kuleBossa(w, cel)
	local cfg = w.cfg
	local ile = if w.hum.Health < w.hum.MaxHealth / 2 then cfg.KuleWsciekly else cfg.Kule
	local prosto = (cel.Position - w.poz).Unit
	for i = 1, ile do
		local kat = math.rad(16) * (i - (ile + 1) / 2)
		local kierunek = CFrame.Angles(0, kat, 0):VectorToWorldSpace(prosto)
		local od = w.poz + kierunek * w.r * 0.8
		local sciana = workspace:Raycast(od, kierunek * 120, sciany)
		local kula = {
			od = od, v = kierunek * cfg.KulaPredkosc, start = os.clock(),
			czas = (if sciana then sciana.Distance else 120) / cfg.KulaPredkosc, trafieni = {},
		}
		table.insert(kule, kula)
		plucie:FireAllClients("Boss", od, kula.v, kula.czas)
	end
end

local function ruszajKule(teraz)
	local zasieg = Dane.BOSS.KulaPromien + 1.8
	for i = #kule, 1, -1 do
		local kula = kule[i]
		local t = teraz - kula.start
		local poz = kula.od + kula.v * t
		for gracz in wNosie do
			local root, hum = zywy(gracz)
			if root and not kula.trafieni[gracz] and (root.Position - poz).Magnitude < zasieg then
				kula.trafieni[gracz] = true
				hum:TakeDamage(Dane.BOSS.KulaObrazenia)
			end
		end
		if t > kula.czas then table.remove(kule, i) end
	end
end

local function wPolu(cfg, p)
	return Vector3.new(math.clamp(p.X, cfg.Min.X, cfg.Max.X), 0, math.clamp(p.Z, cfg.Min.Y, cfg.Max.Y))
end

-- punkt, w ktorym boss stoi na podlodze
local function stanie(w, p)
	local ziemia = workspace:Raycast(Vector3.new(p.X, 42, p.Z), Vector3.new(0, -40, 0), sciany)
	local y = if ziemia then math.min(ziemia.Position.Y, 29) else 24.43
	return Vector3.new(p.X, y + w.r + 0.3, p.Z)
end

-- klient rysuje czerwone kolo do chwili uderzenia
local function skocz(w, cel, czekaj, lot, teraz, wysokosc)
	w.skok = { od = w.poz, cel = cel, start = teraz + czekaj, czas = lot, wys = wysokosc }
	w.model:SetAttribute("UderzenieGdzie", cel - Vector3.new(0, w.r, 0))
	w.model:SetAttribute("Uderzenie", workspace:GetServerTimeNow() + czekaj + lot)
end

local function ladowanie(w)
	local cfg = w.cfg
	for gracz in wNosie do
		local root, hum = zywy(gracz)
		if root then
			local d = root.Position - w.poz
			if (d * PLASKO).Magnitude < cfg.UderzeniePromien and math.abs(d.Y) < 14 then
				hum:TakeDamage(cfg.UderzenieObrazenia)
			end
		end
	end
end

local function ruszajBossa(w, dt, teraz)
	local cfg = w.cfg
	if not w.gotowy then -- wejscie: wisi pod sufitem i spada na srodek
		w.gotowy = true
		skocz(w, stanie(w, cfg.Start), cfg.CzasWejscia, 0.7, teraz, 0)
		w.uderzenieOd = teraz + cfg.CzasWejscia + 4
		w.kuleOd = teraz + cfg.CzasWejscia + 2
		w.pomocOd = teraz + cfg.CzasWejscia + cfg.PomocnikCo
	end

	local skok = w.skok
	if skok then
		local a = (teraz - skok.start) / skok.czas
		if a >= 1 then
			w.poz = skok.cel
			w.skok = nil
			ladowanie(w)
		elseif a > 0 then
			w.poz = skok.od:Lerp(skok.cel, a) + Vector3.new(0, math.sin(a * math.pi) * skok.wys, 0)
		end
		w.root.Position = w.poz
		return
	end

	local tempo = if w.hum.Health < w.hum.MaxHealth / 2 then cfg.Wsciekly else 1
	local cel = najblizszy(w.poz)
	if cel then
		if teraz >= w.uderzenieOd then
			w.uderzenieOd = teraz + cfg.UderzeniePrzerwa * tempo
			w.spacer = nil
			skocz(w, stanie(w, wPolu(cfg, cel.Position)), cfg.UderzenieOstrzezenie, cfg.CzasSkoku, teraz, cfg.WysokoscSkoku)
			return
		end
		if teraz >= w.kuleOd then
			w.kuleOd = teraz + cfg.KulaPrzerwa * tempo
			w.model:SetAttribute("Celuje", workspace:GetServerTimeNow())
			kuleBossa(w, cel)
		end
	end
	-- miedzy atakami chodzi po nosie, zamiast stac i patrzec
	if not w.spacer or ((w.spacer - w.poz) * PLASKO).Magnitude < 1 then
		w.spacer = Vector3.new(los:NextNumber(cfg.Min.X, cfg.Max.X), 0, los:NextNumber(cfg.Min.Y, cfg.Max.Y))
	end
	local droga = (w.spacer - w.poz) * PLASKO
	if droga.Magnitude > 0.05 then w.poz += droga.Unit * math.min(cfg.Predkosc * dt, droga.Magnitude) end
	local y = stanie(w, w.poz).Y
	w.poz += Vector3.new(0, math.clamp(y - w.poz.Y, -10 * dt, 10 * dt), 0)
	w.root.Position = w.poz
end

----------------------------------------------------------------- plucie graczy

local ostatnie = {}
Players.PlayerRemoving:Connect(function(gracz) ostatnie[gracz] = nil end)

plucie.OnServerEvent:Connect(function(gracz, kierunek, celModel)
	local root = zywy(gracz)
	if not (root and wNosie[gracz]) or typeof(kierunek) ~= "Vector3" or not (kierunek.Magnitude > 0.5 and kierunek.Magnitude < 2) then return end
	local cfg = Dane.PLUCIE
	local teraz = os.clock()
	if teraz - (ostatnie[gracz] or 0) < cfg.Przerwa * 0.85 then return end -- zapas na opoznienie sieci
	ostatnie[gracz] = teraz

	local w = typeof(celModel) == "Instance" and wrogowie[celModel]
	if w then
		local droga = w.poz - root.Position
		local dystans = math.max(droga.Magnitude - w.r, 0)
		local sciana = workspace:Raycast(root.Position, droga, sciany)
		if dystans > cfg.Zasieg or (sciana and sciana.Distance < dystans - 1) then
			w = nil
		else
			task.delay(dystans / cfg.Predkosc, function()
				if not w.martwy then w.hum:TakeDamage(cfg.Obrazenia) end
			end)
		end
	end
	for _, inny in Players:GetPlayers() do
		if inny ~= gracz then plucie:FireClient(inny, "Gracz", root.Position, kierunek.Unit, w and celModel or nil) end
	end
end)

----------------------------------------------------------------- potki

local wzoryPotek = {}
for _, potka in workspace:WaitForChild("Potki"):GetChildren() do
	wzoryPotek[potka.Name] = potka:Clone()
end

local potki = {} -- [miejsce] = potka
local potkaOd = 0
local function pilnujPotki(teraz)
	local lezy, wolne = 0, {}
	for numer in Dane.POTKA_MIEJSCA do
		if potki[numer] and not potki[numer].Parent then potki[numer] = nil end -- ktos ja wzial
		if potki[numer] then lezy += 1 else table.insert(wolne, numer) end
	end
	if lezy >= Dane.POTKA_NARAZ then potkaOd = math.max(potkaOd, teraz + Dane.POTKA_CO / 2) end
	if teraz < potkaOd then return end
	potkaOd = teraz + Dane.POTKA_CO
	local wzor = wzoryPotek[Dane.POTKI[los:NextInteger(1, #Dane.POTKI)]]
	if not wzor then return end
	local miejsce = wolne[los:NextInteger(1, #wolne)]
	local potka = wzor:Clone()
	potka:SetAttribute("Odnowienie", 1e9) -- jednorazowa: ta nie wraca, zamiast niej pojawi sie nowa
	potka:PivotTo(CFrame.new(Dane.POTKA_MIEJSCA[miejsce] + Vector3.new(0, 1.6, 0)) * wzor:GetPivot().Rotation)
	potka.Parent = folder
	potki[miejsce] = potka
end

----------------------------------------------------------------- petla i fazy

local zapas, sprawdzOd = 0, 0
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.25
		sprawdzGraczy()
		if walka then pilnujPotki(teraz) end
	end
	zapas += dt
	if zapas < KROK then return end
	local krok = math.min(zapas, 0.1)
	zapas = 0
	for _, w in wrogowie do
		if w.boss then ruszajBossa(w, krok, teraz) else ruszajMalego(w, krok, teraz) end
	end
	ruszajKule(teraz)
end)

local function iluZyje(tylkoMale)
	local n = 0
	for _, w in wrogowie do
		if not (tylkoMale and w.boss) then n += 1 end
	end
	return n
end

-- kazda komora wypuszcza po jednym, zanim ktoras powtorzy
local kolejka = {}
local function nastepnaKomora()
	if #kolejka == 0 then
		for numer in komory do table.insert(kolejka, numer) end
		los:Shuffle(kolejka)
	end
	return table.remove(kolejka)
end

local function wypusc(rodzaj)
	local cfg = Dane.WIRUSY[rodzaj]
	return stworz(rodzaj, cfg, cfg.HP, nastepnaKomora())
end

local function fazaWirusow(faza)
	local gracze = iluWalczy()
	local mnoznik = 1 + Dane.NA_GRACZA * (gracze - 1)
	local ile = math.floor(faza.Ile * mnoznik)
	local naraz = math.floor(faza.Naraz * mnoznik)
	local wypuszczone, nastepny = 0, 0
	repeat
		if wypuszczone < ile and iluZyje() < naraz and os.clock() >= nastepny and najblizszy(Dane.ODRODZENIE) then
			wypusc(faza.Wirus)
			wypuszczone += 1
			nastepny = os.clock() + faza.Co
		end
		stan:SetAttribute("Zostalo", ile - wypuszczone + iluZyje())
		task.wait(0.2)
	until wypuszczone >= ile and iluZyje() == 0
end

local function fazaBossa()
	local cfg = Dane.BOSS
	local hp = cfg.HP * (1 + Dane.NA_GRACZA * (iluWalczy() - 1))
	stan:SetAttribute("BossMax", hp)
	stan:SetAttribute("BossHP", hp)
	local boss = stworz("Boss", cfg, hp)
	repeat
		if boss.pomocOd and os.clock() >= boss.pomocOd and najblizszy(boss.poz) then
			boss.pomocOd = os.clock() + cfg.PomocnikCo
			if iluZyje(true) < cfg.PomocnikNaraz then wypusc(cfg.Pomocnik) end
		end
		task.wait(0.2)
	until boss.martwy
	stan:SetAttribute("BossHP", nil)
	for _, w in wrogowie do w.hum.Health = 0 end -- pomocnicy gina razem z bossem
	table.clear(kule)
end

local function oglos(tytul, napis)
	stan:SetAttribute("Tytul", tytul)
	stan:SetAttribute("Napis", napis)
	stan:SetAttribute("Ogloszenie", (stan:GetAttribute("Ogloszenie") or 0) + 1)
end

stan:SetAttribute("Faza", 0)
czekajNaGraczy()
walka = true
stan:SetAttribute("Walka", true)
potkaOd = os.clock() + Dane.POTKA_CO

for numer, faza in ipairs(Dane.FAZY) do
	stan:SetAttribute("Zostalo", nil)
	task.wait(if numer == 1 then 2 else Dane.PRZERWA_FAZ)
	czekajNaGraczy()
	stan:SetAttribute("Faza", numer)
	oglos("PHASE " .. numer, faza.Napis)
	task.wait(3)
	if faza.Boss then fazaBossa() else fazaWirusow(faza) end
end

walka = false
stan:SetAttribute("Walka", false)
oglos("NOSE CLEARED!", "Take the armor and the toothpick")
nagroda:Fire("Light armor", Dane.NAGRODA_ZBROJA)
nagroda:Fire("Toothpick", Dane.NAGRODA_WYKALACZKA)
