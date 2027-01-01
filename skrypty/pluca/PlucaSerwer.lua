-- ServerScriptService.PlucaSerwer (Script)
-- Level w plucach: zakazanie pokoi, blony miedzy pokojami, dobre bakterie, wloski, makrofag, obroncy, kaszel, wyjscie, nagroda.
-- Liczby: ReplicatedStorage.PlucaDane. Oddech, sluz, skurcz i wyglad: PlucaKlient.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Dane = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local Nos = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Ruch = require(ServerScriptService:WaitForChild("BakterieRuch"))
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
local folderBakterii = Instance.new("Folder") -- osobno: ich wyglad rysuje NosWalkaKlient
folderBakterii.Name = "PlucaBakterie"
folderBakterii.Parent = workspace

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

-- Invisibility z panelu admina: wrogowie wychodza jak zawsze, ale nie widza tego gracza
local function widoczni(nr, pokoj)
	local wynik = {}
	for _, g in wPokoju(nr, pokoj) do
		if not (g.root.Parent and g.root.Parent:GetAttribute("AdminInvisible")) then table.insert(wynik, g) end
	end
	return wynik
end

-- gdzie jest niewidzialny najblizej tego miejsca, albo nil. Wolac, gdy w pokoju nie widac nikogo.
local function najblizszyNiewidzialny(nr, pokoj, poz)
	local wynik, dystans = nil, math.huge
	for _, g in wPokoju(nr, pokoj) do
		local d = (g.root.Position - poz).Magnitude
		if d < dystans then wynik, dystans = g.root.Position, d end
	end
	return wynik
end

local function ileWPlucu(nr)
	local n = 0
	for gracz, g in gracze do
		if g.nr == nr and (not gracz:GetAttribute("Zginal") or gracz:GetAttribute("OdrodzenieDo")) then n += 1 end -- martwy, ktory juz nie wroci, sie nie liczy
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

-- zatyczka z tekstura ciala: tekstury gasi sie osobno, bo nie znikaja razem z czescia
local function ustawZatyczke(b, zamknieta)
	b:SetAttribute("Zamknieta", zamknieta) -- klient otwiera ja u siebie na czas lotu i wedlug tego zamyka
	b.CanCollide = zamknieta
	b.Transparency = if zamknieta then 0 else 1
	for _, c in b:GetChildren() do
		if c:IsA("Texture") then
			c.Transparency = b.Transparency
		elseif c.Name == "Znak" then -- "TO THE STOMACH" nad otwarta dziura
			c.Enabled = not zamknieta and stanAll:GetAttribute("DrogaDoBrzucha") == true
		elseif c:IsA("BillboardGui") then
			c.Enabled = zamknieta
		end
	end
end

-- Drugie pluco otwiera sie dopiero po zakazeniu pierwszego, a brzuch po obu.
local function ustawZamki()
	local brzuch = stanAll:GetAttribute("DrogaDoBrzucha") == true
	local drugie = brzuch or stany[1].zaliczone == true
	ustawZatyczke(level:WaitForChild("rura 2 zamknieta"), not drugie)
	-- zejscie do brzucha z holu pluca 2. Kto leci z pluca 1, temu na czas lotu otwiera je PlucaKlient.
	ustawZatyczke(level:WaitForChild("wyrwa 2").blona, not brzuch)
	ustawZatyczke(level:WaitForChild("wyrwa 1").blona, true) -- na dol prowadzi jedna droga, przez pluco 2
	ustawZatyczke(workspace:WaitForChild("Przelyk"):WaitForChild("dno"), not brzuch)
	ustawZatyczke(level:WaitForChild("zejscie"), true) -- otwiera sie tylko na czas lotu, u lecacego gracza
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
	ustawZatyczke(level:WaitForChild("wyjscie " .. s.nr).blona, true)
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

local function ulepszPoPlucach(gracz, zaIle)
	if gracz:GetAttribute("PodwojnePlucie") then return end
	gracz:SetAttribute("BylWPlucach", true)
	gracz:SetAttribute("PodwojnePlucie", true) -- co trzeci strzal podwojny: NosWalkaKlient i NosWalkaSerwer
	task.delay(zaIle, function()
		if gracz.Parent then zdarzenie:FireClient(gracz, "Napis", "DOUBLE SHOT!", "Upgrade: every 3rd attack fires two shots") end
	end)
end

local function kaszel(s)
	s.stan:SetAttribute("Faza", "kaszel")
	s.stan:SetAttribute("Kaszel", workspace:GetServerTimeNow())
	usunObroncow(s)
	oglos(s.nr, "IT'S GOING TO SNEEZE!", "The air will blow you to the exit")
	task.wait(Dane.PODMUCHY[#Dane.PODMUCHY] + 0.2)
	if s.nr == 2 then -- oba pluca sa zakazone: jeszcze jeden, najwiekszy kaszel
		oglos(s.nr, "THE BIGGEST SNEEZE EVER!", "Something is tearing...")
		s.stan:SetAttribute("Kaszel", workspace:GetServerTimeNow())
		task.wait(Dane.PODMUCHY[#Dane.PODMUCHY] + 0.2)
	end
	ustawBlone(s, 5, false)
	-- kaszel rozrywa sciane do szybu miedzy plucami
	s.zaliczone = true
	if s.nr == 2 then
		stany[1].zaliczone = true -- do pluca 2 bez pierwszego trafia tylko tworca gry, z panelu
		stanAll:SetAttribute("DrogaDoBrzucha", true) -- zostaje do konca gry
		oglos(s.nr, "THE SNEEZE TORE A HOLE!", "Climb in and drop down to the stomach")
	else
		oglos(s.nr, "LUNG 1 OF 2 INFECTED!", "The sneeze tore a hole in the wall. Climb in to reach lung 2")
	end
	ustawZamki()
	ustawZatyczke(level["wyjscie " .. s.nr].blona, false)
	s.stan:SetAttribute("Faza", "wyjscie")
	for gracz, g in gracze do
		if g.nr == s.nr then gracz:SetAttribute("BylWPlucach", true) end
	end
	if not (stany[1].zaliczone and stany[2].zaliczone) then return end
	for _, gracz in Players:GetPlayers() do
		if gracz:GetAttribute("BylWPlucach") then ulepszPoPlucach(gracz, 4) end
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
	-- tylko z tego samego pokoju: przez sciane z innego sie nie da
	if k.zakazona or s.stan:GetAttribute("Faza") ~= "gra" or not zywy(gracz) or not g or g.nr ~= s.nr or g.pokoj ~= pokoj then return end
	k.zakazona = true
	k.prompt.Enabled = false
	pomaluj(k.czesc, true)
	s.zakazone[pokoj] += 1
	local ile = s.zakazone[pokoj]
	s.stan:SetAttribute("Z" .. pokoj, ile)
	if ile < #s.komorki[pokoj] then
		if pokoj == 5 and Dane.OBRONA[ile] then
			oglos(s.nr, "THE LUNG FIGHTS BACK!", "White blood cells! Use ATTACK")
			for _ = 1, s.cfg.ObroncyIle + math.max(#widoczni(s.nr, 5) - 1, 0) do stworzObronce(s) end
		end
		return
	end
	if pokoj == 5 then
		task.spawn(kaszel, s)
		return
	end
	ustawBlone(s, pokoj, false)
	oglos(s.nr, POKOJ_GOTOWY[pokoj][1], POKOJ_GOTOWY[pokoj][2])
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
ustawZamki()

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
	for _, g in widoczni(s.nr, 3) do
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
		if slychac and dystans < najblizej then cel, najblizej, m.kogo = g.root.Position, dystans, g.root.Parent end
	end
	if m.slad and m.kogo and m.kogo:GetAttribute("AdminInvisible") then m.slad = nil end -- zniknal, wraca na trase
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
	local cele = widoczni(s.nr, 5)
	local r = Dane.OBRONCA_R
	for model, o in s.obroncy do
		local poz = o.root.Position
		local cel, dystans = nil, math.huge
		for _, g in cele do
			local d = (g.root.Position - poz).Magnitude
			if d < dystans then cel, dystans = g, d end
		end
		if not cel then
			local od = najblizszyNiewidzialny(s.nr, 5, poz)
			if od then
				o.poz, o.r, o.cfg = poz, r, o.cfg or { Predkosc = s.cfg.ObroncyPredkosc }
				Ruch.krazy(o, od, dt, teraz, sciany, los, function(p)
					local nr, tu = Dane.gdzie(p + Vector3.new(0, 2, 0))
					return nr == s.nr and tu == 5
				end)
				o.root.Position = o.poz
			end
			continue
		end
		Ruch.dosc(o)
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

----------------------------------------------------------------- dobre bakterie (poziom 2 z nosa)

local BAK = Dane.BAKTERIE
local BAK_CFG = Nos.WIRUSY[BAK.Rodzaj]
local WYJSCIE = 0.8 -- tyle sekund bakteria wychodzi z podlogi
local bakterie = {} -- [model] = dane bakterii
local wypuszczanie = {} -- [nr * 10 + pokoj] = od kiedy moze wyjsc nastepna

local function peknij(model)
	bakterie[model] = nil
	model:SetAttribute("Martwy", true) -- klient pokazuje pekniecie
	task.delay(0.3, model.Destroy, model)
end

local function stworzBakterie(nr, pokoj, ziemia, teraz)
	local r = BAK_CFG.Srednica / 2
	local model = Instance.new("Model")
	model.Name = "Lung bacteria " .. BAK.Rodzaj
	model:SetAttribute("Rodzaj", BAK.Rodzaj)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.one * r * 2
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
	hum.MaxHealth = BAK_CFG.HP
	hum.Health = BAK_CFG.HP
	hum.Parent = model
	hum.HealthChanged:Connect(function(hp)
		if hp <= 0 and bakterie[model] then peknij(model) end
	end)
	bakterie[model] = {
		model = model, root = root, cfg = BAK_CFG, r = r, nr = nr, pokoj = pokoj,
		poz = root.Position, zPoz = root.Position, naPoz = ziemia + Vector3.new(0, r + 0.2, 0),
		strona = if los:NextNumber() < 0.5 then 1 else -1,
		start = teraz, nastepny = teraz + WYJSCIE + 0.5, widzial = teraz,
	}
	CollectionService:AddTag(model, "NosWirus")
	model.Parent = folderBakterii
end

-- pokoj, w ktorym jest jeszcze co zakazac
local function doZakazenia(s, pokoj)
	return s.stan:GetAttribute("Faza") == "gra" and s.zakazone[pokoj] < #s.komorki[pokoj]
end

local function wypuszczajBakterie(s, teraz)
	for pokoj, naraz in BAK.Naraz do
		if naraz == 0 then continue end
		local klucz = s.nr * 10 + pokoj
		local cele = widoczni(s.nr, pokoj)
		if #cele == 0 then cele = { wPokoju(s.nr, pokoj)[1] } end -- jest tylko niewidzialny
		if #cele == 0 or not doZakazenia(s, pokoj) then
			wypuszczanie[klucz] = teraz + BAK.Spokoj
			continue
		end
		if teraz < (wypuszczanie[klucz] or 0) then continue end
		local ile = 0
		for _, w in bakterie do
			if w.nr == s.nr and w.pokoj == pokoj then ile += 1 end
		end
		if ile >= naraz + #cele - 1 then
			wypuszczanie[klucz] = teraz + BAK.Co -- po zabiciu chwila oddechu
			continue
		end
		local cel = cele[los:NextInteger(1, #cele)]
		local ziemia = Ruch.miejsce(cel.root.Position, BAK_CFG.Srednica, BAK.Od, BAK.Do, sciany, los, function(p)
			local nr, tu = Dane.gdzie(p + Vector3.new(0, 2, 0))
			return nr == s.nr and tu == pokoj
		end)
		if ziemia then
			stworzBakterie(s.nr, pokoj, ziemia, teraz)
			wypuszczanie[klucz] = teraz + BAK.Co
		end
	end
end

local function ruszajBakterie(w, dt, teraz)
	local cel, dystans = nil, math.huge
	if doZakazenia(stany[w.nr], w.pokoj) then
		for _, g in widoczni(w.nr, w.pokoj) do
			local d = (g.root.Position - w.poz).Magnitude
			if d < dystans then cel, dystans = g, d end
		end
	end
	local niewidzialny = not cel and doZakazenia(stany[w.nr], w.pokoj) and najblizszyNiewidzialny(w.nr, w.pokoj, w.poz)
	if not cel and not niewidzialny then -- pokoj zakazony albo pusty
		if teraz - w.widzial > 1 then peknij(w.model) end
		return
	end
	w.widzial = teraz

	local wyszla = (teraz - w.start) / WYJSCIE
	if wyszla < 1 then
		w.poz = w.zPoz:Lerp(w.naPoz, wyszla)
		w.root.Position = w.poz
		return
	end
	if niewidzialny then -- w pokoju jest tylko niewidzialny: krazy
		w.zamachDo = nil
		Ruch.krazy(w, niewidzialny, dt, teraz, sciany, los, function(p)
			local nr, tu = Dane.gdzie(p + Vector3.new(0, 2, 0))
			return nr == w.nr and tu == w.pokoj
		end, bakterie)
		w.root.Position = w.poz
		return
	end
	Ruch.dosc(w)
	if w.zamachDo then
		if teraz < w.zamachDo then return end
		w.zamachDo = nil
		w.nastepny = teraz + w.cfg.Przerwa
		if dystans <= w.cfg.Zasieg + 1 then cel.hum:TakeDamage(BAK.Obrazenia) end
		return
	end
	local celPoz = cel.root.Position
	if dystans <= w.cfg.Zasieg and not workspace:Raycast(w.poz, celPoz - w.poz, sciany) then
		if teraz >= w.nastepny then
			w.zamachDo = teraz + Nos.ZAMACH
			w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
			return
		end
		if dystans <= w.cfg.Zasieg * 0.8 then return end
	end
	Ruch.krok(w, celPoz + Vector3.new(0, w.r - 1.5, 0), dt, teraz, sciany)
	for _, inna in bakterie do -- nie wchodza w siebie
		local od = (w.poz - inna.poz) * PLASKO
		local brak = w.r + inna.r + 0.5 - od.Magnitude
		if inna ~= w and brak > 0 and od.Magnitude > 0.01 and not workspace:Raycast(w.poz, od.Unit * (w.r + 0.5), sciany) then
			w.poz += od.Unit * math.min(brak, 6 * dt)
		end
	end
	w.root.Position = w.poz
end

----------------------------------------------------------------- wloski w pokoju 2

local kepki = { {}, {} } -- [nr] = srodki kepek
for nr, lista in kepki do
	for _, r in level:WaitForChild("rzeski " .. nr):GetChildren() do
		if r:GetAttribute("Kepka") then table.insert(lista, r:GetAttribute("Stoi")) end
	end
end
local ostatnieKlucie = {}

local function kluj(nr, teraz)
	for _, g in wPokoju(nr, 2) do
		if teraz - (ostatnieKlucie[g.gracz] or 0) < Dane.WLOSKI_PRZERWA then continue end
		local p = g.root.Position
		if p.Y - 1.7 > Dane.CHODZENIE + Dane.WLOSKI_WYSOKOSC then continue end -- przeskakuje
		for _, k in kepki[nr] do
			if ((p - k) * PLASKO).Magnitude < Dane.WLOSKI_R then
				ostatnieKlucie[g.gracz] = teraz
				g.hum:TakeDamage(Dane.PLUCA[nr].WloskiObrazenia)
				zdarzenie:FireClient(g.gracz, "Wloski")
				break
			end
		end
	end
end

----------------------------------------------------------------- jezyk otwiera droge wiatrowi z pluc

local JezykRuch = require(ReplicatedStorage:WaitForChild("JezykRuch"))
local jezyk = workspace:WaitForChild("język")
local podnosJezyk = ServerStorage:WaitForChild("PodnoszenieJezyka") -- slucha JezykSerwer
local wylatuja = {} -- [gracz] = do kiedy czekamy, az wyleci
local podnieslismy = false -- opuszczamy tylko jezyk, ktory sami podnieslismy
local opuszczamy = false -- to my kazalismy mu opasc
local pustoPodJezykiem = 0

-- klient wie, od kiedy jezyk jest calkiem podniesiony
local function ogloszJezyk()
	local start = jezyk:GetAttribute("Start")
	local otwarty = jezyk:GetAttribute("Cel") == 1
	stanAll:SetAttribute("JezykOtwartyOd", if otwarty then (if typeof(start) == "number" then start + JezykRuch.CZAS else 0) else nil)
	if not otwarty then
		podnieslismy = false -- opadl: przez nas albo ktos go opuscil wykalaczka
	elseif opuszczamy then
		-- ktos wszedl pod opadajacy jezyk i JezykSerwer go cofnal: sprobujemy jeszcze raz
		if jezyk:GetAttribute("PrzerwaneZamykanie") then podnieslismy = true end
		opuszczamy = false
	end
end
jezyk:GetAttributeChangedSignal("Cel"):Connect(ogloszJezyk)
jezyk:GetAttributeChangedSignal("Start"):Connect(ogloszJezyk)
ogloszJezyk()

local function wylot(gracz, root)
	local p = root.Position
	-- tylko z pluc albo z rury pod jezykiem
	if not Dane.gdzie(p) and not Dane.wPrzelyku(p) and not (p.Y < 12 and p.Y > -125 and math.abs(p.X + 130) < 15) then return end
	wylatuja[gracz] = os.clock() + 15
	if jezyk:GetAttribute("Cel") ~= 1 then
		podnieslismy = true
		podnosJezyk:Fire(true)
	end
end

-- gdy wszyscy wylecieli i nikt nie stoi pod jezykiem, opada z powrotem
local function pilnujJezyka(teraz)
	for gracz, doKiedy in wylatuja do
		local root = zywy(gracz)
		local wylecial = root and root.Position.Y > 12 and ((root.Position - Dane.POD_JEZYKIEM) * PLASKO).Magnitude > 12
		if not root or wylecial or teraz > doKiedy then wylatuja[gracz] = nil end
	end
	if not podnieslismy or next(wylatuja) then
		pustoPodJezykiem = teraz
		return
	end
	for _, gracz in Players:GetPlayers() do
		local root = zywy(gracz)
		local p = root and root.Position
		if p and p.X > -172 and p.X < -86 and math.abs(p.Z - 92.5) < 15 and p.Y > -60 and p.Y < 32 then
			pustoPodJezykiem = teraz
		end
	end
	if teraz - pustoPodJezykiem > 1.5 then
		-- JezykSerwer moze odmowic, gdy ktos jest pod jezykiem. Wtedy podnieslismy zostaje i probujemy dalej.
		opuszczamy = true
		podnosJezyk:Fire(false)
	end
end

----------------------------------------------------------------- skurcz w tunelu i fala sluzu

-- Klient zglasza, ze trafil go zwieracz albo fala. Serwer sprawdza miejsce i sam liczy obrazenia.
local ostatnieTrafienie = {}
zdarzenie.OnServerEvent:Connect(function(gracz, co)
	if co == "Jezyk" then
		local root = zywy(gracz)
		if root then wylot(gracz, root) end
		return
	end
	if co ~= "Skurcz" and co ~= "Fala" then return end
	local root, hum = zywy(gracz)
	if not root or os.clock() - (ostatnieTrafienie[gracz] or 0) < 0.8 then return end
	local nr, pokoj = Dane.gdzie(root.Position)
	if not nr then return end
	if co == "Fala" then
		if pokoj ~= 2 or stany[nr].stan:GetAttribute("Faza") == "wyjscie" then return end
	elseif (root.Position - Dane.lustro(nr, Dane.TUNEL)).Magnitude > 35 then
		return
	end
	ostatnieTrafienie[gracz] = os.clock()
	local cfg = Dane.PLUCA[nr]
	hum:TakeDamage(if co == "Fala" then cfg.FalaObrazenia else cfg.SkurczObrazenia)
end)

----------------------------------------------------------------- wejscie, wyjscie, odrodzenie

local function przenies(gracz, cel)
	pcall(function() gracz:RequestStreamAroundAsync(cel, 5) end)
	local postac = gracz.Character
	if postac and postac.Parent then postac:PivotTo(CFrame.new(cel) * postac:GetPivot().Rotation) end
end

-- pierwsze wejscie do pokoju 2-5 danego pluca daje pelne HP, kazdy pokoj tylko raz
local zaPokoj = {} -- [gracz] = { ["nr pokoj"] = true }
local function nowyPokoj(gracz, nr, pokoj)
	if pokoj < 2 then return end
	local byl = zaPokoj[gracz] or {}
	zaPokoj[gracz] = byl
	local klucz = nr .. " " .. pokoj
	if byl[klucz] then return end
	byl[klucz] = true
	local _, hum = zywy(gracz)
	if not hum then return end
	hum.Health = hum.MaxHealth
	zdarzenie:FireClient(gracz, "Leczenie")
end

local function sprawdzGraczy(teraz)
	for _, gracz in Players:GetPlayers() do
		local root = zywy(gracz)
		-- martwy zostaje zapamietany: po odrodzeniu wraca do tego samego pokoju
		-- nowa postac czeka, az poOdrodzeniu przeniesie ja do pluc, inaczej serwer zapomnialby, ze tam byla
		local g = gracze[gracz]
		local czeka = g ~= nil and g.postac ~= gracz.Character
		if root and not czeka and not gracz:GetAttribute("PlucoWraca") then
			local nr, pokoj = Dane.gdzie(root.Position)
			if nr then
				nowyPokoj(gracz, nr, pokoj)
			else
				pokoj = Dane.przelyk(root.Position)
				nr = pokoj and Dane.PRZELYK
				-- ulepszenie za pluca dostaje kazdy, kto idzie albo leci przejsciem do brzucha, nawet gdy cos ominal.
				-- Szyb (2) liczy sie dopiero, gdy jest otwarty w dol, bo wczesniej prowadzi tylko do pluca 2.
				if pokoj and (pokoj ~= 2 or stanAll:GetAttribute("DrogaDoBrzucha")) then
					ulepszPoPlucach(gracz, if pokoj > 10 then 13 else 0.5) -- w brzuchu dopiero po jego napisach
				end
			end
			gracze[gracz] = if nr then { nr = nr, pokoj = pokoj, postac = gracz.Character } else nil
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
	if gracz:GetAttribute("WstajeTutaj") then -- uratowany bandazem wstaje przy swoim ciele
		gracze[gracz] = nil
		return
	end
	gracz:SetAttribute("PlucoWraca", true)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if root then
		task.wait(0.2)
		local tarcza = Instance.new("ForceField")
		tarcza.Parent = postac
		task.delay(6, tarcza.Destroy, tarcza)
		for _ = 1, 3 do -- gdyby gra odstawila go z powrotem na start, probujemy jeszcze raz
			if gracz.Character ~= postac then return end -- znow zginal, zajmie sie nim nastepne odrodzenie
			przenies(gracz, if g.nr ~= Dane.PRZELYK then Dane.lustro(g.nr, Dane.ODRODZENIA[g.pokoj])
				elseif g.pokoj == 2 and not stanAll:GetAttribute("DrogaDoBrzucha") then Dane.SZYB_DOL
				elseif g.pokoj > 100 then Dane.JELITA.POKOJE[g.pokoj - 100].odrodzenie
				elseif g.pokoj > 10 then Dane.BRZUCH[g.pokoj - 10].odrodzenie
				else Dane.PRZELYK_DOL)
			task.wait(0.5)
			if Dane.gdzie(root.Position) or Dane.wPrzelyku(root.Position) then break end
		end
	end
	if gracz.Character ~= postac then return end
	g.postac = postac
	gracz:SetAttribute("PlucoWraca", nil)
end

local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(function(postac) poOdrodzeniu(gracz, postac) end)
end
Players.PlayerAdded:Connect(dodajGracza)
for _, gracz in Players:GetPlayers() do dodajGracza(gracz) end
-- SKIP ROOM / PHASE z panelu tworcy (TeleportSerwer): zakaza caly pokoj i przenosi do nastepnego.
-- Zwraca false, gdy nie ma czego pomijac.
local pominPokoj = Instance.new("BindableFunction")
pominPokoj.Name = "PominPokoj"
pominPokoj.OnInvoke = function(gracz)
	local g = gracze[gracz]
	local s = g and stany[g.nr]
	if not s then return false end
	local pokoj, faza = g.pokoj, s.stan:GetAttribute("Faza")
	if faza == "kaszel" then return true end -- zaraz otworzy sie dziura
	if faza ~= "gra" then return false end
	for _, k in s.komorki[pokoj] do zakaz(s, pokoj, k, gracz) end
	if pokoj < 5 then
		przenies(gracz, Dane.lustro(s.nr, Dane.ODRODZENIA[pokoj + 1]))
		task.wait(0.5) -- serwer musi zobaczyc gracza w nowym pokoju
	end
	return true
end
pominPokoj.Parent = ServerStorage

Players.PlayerRemoving:Connect(function(gracz)
	gracze[gracz] = nil
	ostatnieTrafienie[gracz] = nil
	ostatnieKlucie[gracz] = nil
	wylatuja[gracz] = nil
	zaPokoj[gracz] = nil
end)

local zapas, sprawdzOd = 0, 0
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.15
		sprawdzGraczy(teraz)
		pilnujJezyka(teraz)
		for nr, s in stany do
			wypuszczajBakterie(s, teraz)
			kluj(nr, teraz)
		end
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
	for _, w in bakterie do ruszajBakterie(w, krok, teraz) end
end)
