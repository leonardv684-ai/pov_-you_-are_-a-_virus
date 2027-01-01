-- ServerScriptService.NosWalkaSerwer (Script)
-- Level w nosie: 5 faz wirusow z komor (iglo), potki i wykalaczka na koniec.
-- Liczy tez trafienia plucia graczy (przycisk ATTACK) w calej grze.
-- Liczby: ReplicatedStorage.NosWalkaDane. Wyglad wirusow i napisy: NosWalkaKlient.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Dane = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Ruch = require(game:GetService("ServerScriptService"):WaitForChild("BakterieRuch"))
local stan = ReplicatedStorage:WaitForChild("NosWalkaStan") -- atrybuty dla ekranu gracza
local plucie = ReplicatedStorage:WaitForChild("NosPlucie")
local nagroda = ServerStorage:WaitForChild("UpuscNagrode")
local wymienPotki = ServerStorage:WaitForChild("WymienPotki") -- slucha PotkiSerwer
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

local function niewidzialny(gracz) -- Invisibility z panelu admina: wirusy wychodza jak zawsze, ale go nie widza
	return gracz.Character ~= nil and gracz.Character:GetAttribute("AdminInvisible") == true
end

local function najblizszy(pozycja, wszyscy) -- wszyscy: takze niewidzialni
	local cel, celHum, dystans = nil, nil, math.huge
	for gracz in wNosie do
		local root, hum = zywy(gracz)
		if root and (wszyscy or not niewidzialny(gracz)) then
			local d = (root.Position - pozycja).Magnitude
			if d < dystans then cel, celHum, dystans = root, hum, d end
		end
	end
	return cel, celHum, dystans
end

local function iluWalczy()
	local n = 0
	for gracz in wNosie do
		if not niewidzialny(gracz) and not gracz:GetAttribute("Zginal") then n += 1 end -- martwy juz nie wroci
	end
	return math.max(n, 1)
end

local function czekajNaGraczy()
	while not najblizszy(Dane.ODRODZENIE, true) do task.wait(0.5) end
end

-- kto zginal w trakcie walki, wraca na podest w nosie, a faza trwa dalej
local function poOdrodzeniu(gracz, postac)
	if not (walka and wNosie[gracz]) or gracz:GetAttribute("WstajeTutaj") then return end -- uratowany bandazem wstaje przy swoim ciele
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
	local poz = komory[numerKomory].srodek + Vector3.new(0, srednica / 2 + 0.6, 0)

	local model = Instance.new("Model")
	model.Name = "Nose virus " .. rodzaj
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
		komora = numerKomory, nastepny = os.clock() + 1,
	}
	hum.HealthChanged:Connect(function(zdrowie)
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

local function ruszajWirusa(w, dt, teraz)
	local cfg = w.cfg
	local cel, celHum, dystans = najblizszy(w.poz)

	if w.zamachDo then
		if teraz < w.zamachDo then return end
		w.zamachDo = nil
		w.nastepny = teraz + cfg.Przerwa
		if cel and dystans <= cfg.Zasieg + 1 then celHum:TakeDamage(cfg.Obrazenia) end
		return
	end

	if cel then
		Ruch.dosc(w)
	elseif not w.komora then -- jest tylko niewidzialny: krazy po nosie
		local od = najblizszy(w.poz, true)
		if od then
			Ruch.krazy(w, od.Position, dt, teraz, sciany, los, function(p)
				return Dane.wNosie(komory, p) and not Dane.ktoraKomora(komory, p)
			end, wrogowie)
			w.root.Position = w.poz
			return
		end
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
			if inny ~= w then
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

----------------------------------------------------------------- plucie graczy

-- wrog spoza nosa: dowolny model z Humanoidem, ktory nie jest graczem
local function innyWrog(model)
	if not (typeof(model) == "Instance" and model:IsA("Model") and model:IsDescendantOf(workspace)) then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	if not (hum and root and hum.Health > 0) or Players:GetPlayerFromCharacter(model) then return nil end
	return { hum = hum, poz = root.Position, r = root.Size.X / 2 }
end

-- w nosie zaslaniaja tylko jego sciany, gdzie indziej wszystko, co twarde
local function przeszkody(gracz, model)
	if wNosie[gracz] then return sciany end
	local pomijane = { model, folder }
	for _, inny in Players:GetPlayers() do
		if inny.Character then table.insert(pomijane, inny.Character) end
	end
	local krwiobieg = workspace:FindFirstChild("Krwiobieg")
	local zapory = krwiobieg and krwiobieg:FindFirstChild("Zapory") -- niewidzialne
	if zapory then table.insert(pomijane, zapory) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = pomijane
	params.RespectCanCollide = true
	return params
end

local ostatnie = {}
local odPodwojnego = {} -- [gracz] = strzaly od ostatniego podwojnego
Players.PlayerRemoving:Connect(function(gracz)
	ostatnie[gracz] = nil
	odPodwojnego[gracz] = nil
end)

plucie.OnServerEvent:Connect(function(gracz, kierunek, celModel, chcePodwojnie)
	local root = zywy(gracz)
	local ukryty = niewidzialny(gracz) -- rani wrogow, ale inni nie dostaja jego strzalu
	if not root or typeof(kierunek) ~= "Vector3" or not (kierunek.Magnitude > 0.5 and kierunek.Magnitude < 2) then return end
	local cfg = Dane.PLUCIE
	local teraz = os.clock()
	if teraz - (ostatnie[gracz] or 0) < cfg.Przerwa * 0.85 then return end -- zapas na opoznienie sieci
	ostatnie[gracz] = teraz

	local obrazenia = cfg.Obrazenia + (if gracz:GetAttribute("PrzeszedlNos") then cfg.PoNosie else 0)
	if gracz:GetAttribute("PrzeszedlBrzuch") then obrazenia *= cfg.PoBrzuchu end
	local czerwone = gracz:GetAttribute("PrzeszedlOczy") == true -- po oczach kazdy strzal jest podwojny
	if czerwone then obrazenia *= cfg.PoOczach end
	if gracz:GetAttribute("PrzeszedlJelita") then obrazenia *= cfg.PoJelitach end
	-- klient liczy strzaly sam, a serwer pilnuje, zeby podwojny nie wypadl czesciej
	odPodwojnego[gracz] = (odPodwojnego[gracz] or 0) + 1
	local podwojnie = czerwone or (chcePodwojnie == true and gracz:GetAttribute("PodwojnePlucie") == true and odPodwojnego[gracz] >= cfg.PodwojneCo)
	if podwojnie then
		odPodwojnego[gracz] = 0
		obrazenia *= 2
	end
	local w = typeof(celModel) == "Instance" and (wrogowie[celModel] or innyWrog(celModel))
	if w then
		local droga = w.poz - root.Position
		local dystans = math.max(droga.Magnitude - w.r, 0)
		local sciana = workspace:Raycast(root.Position, droga, przeszkody(gracz, celModel))
		if dystans > cfg.Zasieg or (sciana and sciana.Distance < dystans - 1) then
			w = nil
		else
			-- guma w brzuchu: rozpuszcza ja tylko super kwas (atrybut gracza SuperKwas, daje go BrzuchSerwer)
			if celModel:GetAttribute("TylkoSuper") then
				local ladunki = gracz:GetAttribute("SuperKwas") or 0
				if ladunki > 0 then
					gracz:SetAttribute("SuperKwas", ladunki - 1)
					obrazenia = (celModel:GetAttribute("SuperObrazenia") or 0) * (if podwojnie then 2 else 1)
				else
					obrazenia = 0
					if not ukryty then ReplicatedStorage.BrzuchStan:SetAttribute("Slabe", workspace:GetServerTimeNow()) end -- napis widza wszyscy
				end
			end
			-- sciana miedzy brzuchem a jelitami: rozwala ja tylko czerwone plucie. BrzuchSerwer liczy obrazenia z atrybutu Czerwone.
			local sciana = celModel:GetAttribute("TylkoCzerwone")
			if sciana and not czerwone then
				obrazenia = 0
				if not ukryty then celModel:SetAttribute("Slabe", workspace:GetServerTimeNow()) end
			end
			task.delay(dystans / cfg.Predkosc, function()
				if w.hum.Health <= 0 then return end
				if sciana then celModel:SetAttribute("Czerwone", (celModel:GetAttribute("Czerwone") or 0) + obrazenia) else w.hum:TakeDamage(obrazenia) end
			end)
		end
	end
	if ukryty then return end -- swoj strzal widzi tylko on, rysuje go jego NosWalkaKlient
	for _, inny in Players:GetPlayers() do
		if inny ~= gracz then plucie:FireClient(inny, root.Position, kierunek.Unit, w and celModel or nil, podwojnie, czerwone) end
	end
end)

----------------------------------------------------------------- potki

local wzoryPotek = {}
for _, skad in { "Boksy z potkami", "Potki" } do -- komplet stoi w boksach na arenie, a te z ust moga zniknac z mapy
	for _, potka in workspace:WaitForChild(skad):GetDescendants() do
		if potka:IsA("Model") and potka:GetAttribute("Moc") then wzoryPotek[potka.Name] = potka:Clone() end
	end
end

-- stawia na podlodze jednorazowa potke: po podniesieniu nie wraca
local function polozPotke(wzor, punkt)
	local potka = wzor:Clone()
	potka:SetAttribute("Odnowienie", 1e9)
	potka:PivotTo(CFrame.new(punkt + Vector3.new(0, 0.34 + 1.26 * wzor:GetScale(), 0)) * wzor:GetPivot().Rotation)
	potka.Parent = folder
	return potka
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
	potki[miejsce] = polozPotke(wzor, Dane.POTKA_MIEJSCA[miejsce])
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
		ruszajWirusa(w, krok, teraz)
	end
end)

local function iluZyje()
	local n = 0
	for _ in wrogowie do n += 1 end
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

-- SKIP ROOM / PHASE z panelu tworcy (TeleportSerwer): konczy trwajaca faze, a w przerwie pomija nastepna.
-- Zwraca false, gdy walka jest juz skonczona.
local doPominiecia, poWalce = 0, false
local pominFaze = Instance.new("BindableFunction")
pominFaze.Name = "PominFaze"
pominFaze.OnInvoke = function()
	if poWalce then return false end
	doPominiecia = 1
	return true
end
pominFaze.Parent = ServerStorage

local function czekaj(sekundy)
	local koniec = os.clock() + sekundy
	while os.clock() < koniec and doPominiecia == 0 do task.wait(0.1) end
end

local function fazaWirusow(faza)
	local gracze = iluWalczy()
	local mnoznik = 1 + Dane.NA_GRACZA * (gracze - 1)
	local ile = math.floor(faza.Ile * mnoznik)
	local naraz = math.floor(faza.Naraz * mnoznik)
	local wypuszczone, nastepny = 0, 0
	repeat
		if doPominiecia > 0 then
			wypuszczone = ile
			for _, w in table.clone(wrogowie) do w.hum.Health = 0 end
		end
		if wypuszczone < ile and iluZyje() < naraz and os.clock() >= nastepny and najblizszy(Dane.ODRODZENIE, true) then
			wypusc(faza.Wirus)
			wypuszczone += 1
			nastepny = os.clock() + faza.Co
		end
		stan:SetAttribute("Zostalo", ile - wypuszczone + iluZyje())
		task.wait(0.2)
	until wypuszczone >= ile and iluZyje() == 0
end

local function oglos(tytul, napis)
	stan:SetAttribute("Tytul", tytul)
	stan:SetAttribute("Napis", napis)
	stan:SetAttribute("Ogloszenie", (stan:GetAttribute("Ogloszenie") or 0) + 1)
end

-- Po wygranej walka czeka i zaczyna sie od nowa, gdy do nosa wejdzie ktos, kto jej jeszcze nie przeszedl (np. dolaczyl pozniej).
local function ktosBezNosa()
	for gracz in wNosie do
		if zywy(gracz) and not gracz:GetAttribute("PrzeszedlNos") then return true end
	end
	return false
end

local wykalaczkaLezy = false -- zostaje na miejscu, wiec wypada tylko raz
local function calaWalka()
	stan:SetAttribute("Zostalo", nil)
	stan:SetAttribute("Faza", 0)
	czekajNaGraczy()
	doPominiecia, poWalce = 0, false
	walka = true
	stan:SetAttribute("Walka", true)
	potkaOd = os.clock() + Dane.POTKA_CO

	for numer, faza in ipairs(Dane.FAZY) do
		stan:SetAttribute("Zostalo", nil)
		czekaj(if numer == 1 then Dane.WSTEP else Dane.PRZERWA_FAZ)
		czekajNaGraczy()
		stan:SetAttribute("Faza", numer)
		oglos("PHASE " .. numer, faza.Napis)
		czekaj(3)
		fazaWirusow(faza)
		doPominiecia = 0
	end

	walka = false
	poWalce = true
	stan:SetAttribute("Walka", false)
	-- najpierw widac napis o ulepszeniu wirusa (UlepszenieKlient, ok. 5,7 s)
	task.delay(6, oglos, "NOSE CLEARED!", "Pick up the toothpick and potions")
	if not wykalaczkaLezy then
		wykalaczkaLezy = true
		nagroda:Fire("Toothpick", Dane.NAGRODA_WYKALACZKA)
	end

	-- potki, ktorych nikt nie podniosl, znikaja z podlogi
	for _, potka in potki do potka:Destroy() end
	table.clear(potki)

	-- kazdy, kto walczyl, traci stare potki, a obok wykalaczki leza za niego losowe nowe:
	-- pierwszy rzad po obu jej stronach, a dla nastepnych graczy rzedy obok
	local RZEDY = { 0, 4, -4, 8 }
	local ktory = 0
	for gracz in wNosie do
		if gracz:GetAttribute("PrzeszedlNos") then continue end -- ma juz nagrode: tylko pomagal albo przechodzil przez nos
		local nazwy = table.clone(Dane.POTKI_NAGRODA)
		los:Shuffle(nazwy)
		local rzad = RZEDY[ktory % #RZEDY + 1]
		local dalej = ktory // #RZEDY * 4
		for i = 1, Dane.POTKI_PO_WALCE do
			local x = (if i % 2 == 1 then -1 else 1) * (Dane.NAGRODA_ODSTEP + dalej)
			polozPotke(wzoryPotek[nazwy[i]], Dane.NAGRODA_WYKALACZKA + Vector3.new(x, 0, rzad))
		end
		ktory += 1
		wymienPotki:Fire(gracz, {}) -- tylko zabiera
		gracz:SetAttribute("PrzeszedlNos", true) -- brazowy wirus i +10% HP (WirusPoNosie)
	end
end

while true do
	calaWalka()
	repeat task.wait(0.5) until ktosBezNosa()
end
