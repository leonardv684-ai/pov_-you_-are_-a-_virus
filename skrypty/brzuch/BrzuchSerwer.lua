-- ServerScriptService.BrzuchSerwer (Script)
-- Level w brzuchu "The Gum": skladniki, jezioro, wrogowie, spadajace jedzenie, deszcz burgerow, guma i wyjscie.
-- Liczby i teksty: ReplicatedStorage.BrzuchDane. Wyglad i napisy: BrzuchKlient. Odrodzenie w brzuchu: PlucaSerwer.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("BrzuchDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local Nos = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Ruch = require(ServerScriptService:WaitForChild("BakterieRuch"))
local stan = ReplicatedStorage:WaitForChild("BrzuchStan") -- atrybuty dla klienta: Faza, S1-S6, Ile, DeszczOd
local zdarzenie = ReplicatedStorage:WaitForChild("BrzuchZdarzenie")
local napisy = ReplicatedStorage:WaitForChild("PlucaZdarzenie") -- duzy napis na ekranie rysuje PlucaKlient
local wzory = ReplicatedStorage:WaitForChild("BrzuchWzory")
local brzuch = workspace:WaitForChild("Brzuch")
local level = workspace:WaitForChild("BrzuchLevel")
local PLASKO = Vector3.new(1, 0, 1)
local los = Random.new()

local folder = Instance.new("Folder")
folder.Name = "BrzuchWrogowie"
folder.Parent = workspace

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { brzuch }
sciany.RespectCanCollide = true

----------------------------------------------------------------- gracze

local gracze = {} -- [gracz] = { root, hum, pokoj, spokojDo }, tylko zywi w brzuchu
local powitani = {}

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return root, hum, postac end
	return nil
end
local function ileGraczy()
	local n = 0
	for _ in gracze do n += 1 end
	return n
end
local function powiedz(gracz, tekst) napisy:FireClient(gracz, "Napis", tekst[1], tekst[2]) end
local function oglos(tekst)
	for gracz in gracze do powiedz(gracz, tekst) end
end
local function pokaz(...)
	for gracz in gracze do zdarzenie:FireClient(gracz, ...) end
end

local nietykalnyDo = {}
local function zran(gracz, g, ile, teraz)
	if g.hum.Health <= 0 or teraz < (nietykalnyDo[gracz] or 0) then return false end
	nietykalnyDo[gracz] = teraz + Dane.NIETYKALNY
	g.hum:TakeDamage(ile)
	return true
end
-- kto stoi w kole na podlodze
local function wKole(punkt, r, funkcja)
	for gracz, g in gracze do
		local d = g.root.Position - punkt
		if (d * PLASKO).Magnitude < r + 1 and d.Y > -3 and d.Y < 8 then funkcja(gracz, g) end
	end
end

----------------------------------------------------------------- spadajace jedzenie

-- wzor spada na punkt podlogi; klient rysuje cien i model, serwer sprawdza, kto pod nim stoi
local function zrzuc(wzor, punkt, cfg, zostaje)
	local sufit = workspace:Raycast(punkt + Vector3.new(0, 1, 0), Vector3.new(0, 80, 0), sciany)
	local wys = math.clamp((if sufit then sufit.Distance else 40) - 5, 6, 45)
	pokaz("Spada", wzor, punkt, wys, cfg.Czas, cfg.R, zostaje == true)
	task.delay(cfg.Czas, function()
		local teraz = os.clock()
		wKole(punkt, cfg.R, function(gracz, g)
			if zran(gracz, g, cfg.Boli, teraz) then zdarzenie:FireClient(gracz, "Trafiony") end
		end)
	end)
end

local function zrzucKolo(g, wzor, cfg)
	local kat, od = los:NextNumber(0, 2 * math.pi), math.sqrt(los:NextNumber()) * cfg.Rozrzut
	local nad = g.root.Position + Vector3.new(math.cos(kat) * od, 2, math.sin(kat) * od)
	if workspace:Raycast(g.root.Position + Vector3.new(0, 2, 0), nad - g.root.Position - Vector3.new(0, 2, 0), sciany) then return end -- za sciana
	local ziemia = workspace:Raycast(nad, Vector3.new(0, -25, 0), sciany)
	if ziemia and ziemia.Normal.Y > 0.5 then zrzuc(wzor, ziemia.Position, cfg) end
end

----------------------------------------------------------------- skladniki

local niesie = {} -- [gracz] = { nr, model }
local skladniki = {} -- [nr] = { cfg, prompt, model (jedzenie na podlodze), spadl }
local faza = "gra" -- gra, guma, koniec
local kwas = brzuch["05 jezioro kwasu"].kulki.kwas
local kwasKolor, kwasMaterial = kwas.Color, kwas.Material
local wzorGumy = level:WaitForChild("Guma"):Clone()
local guma

local function ustawFaze(nowa)
	faza = nowa
	stan:SetAttribute("Faza", nowa)
end

local function niewidzialna(nazwa, poz)
	local p = Instance.new("Part")
	p.Name = nazwa
	p.Size = Vector3.one
	p.Position = poz
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Parent = level
	return p
end
local function przycisk(czesc, nazwa, akcja, obiekt, sekundy, zasieg)
	local pr = Instance.new("ProximityPrompt")
	pr.Name = nazwa
	pr.ActionText, pr.ObjectText = akcja, obiekt
	pr.HoldDuration = sekundy
	pr.MaxActivationDistance = zasieg
	pr.RequiresLineOfSight = false
	pr.Parent = czesc
	return pr
end

local function pomalujPorcje(model, cfg)
	for _, c in model:GetDescendants() do
		if c:IsA("BasePart") and c.Name == "plyn" then c.Color = cfg.kolor end
	end
end

-- jedzenie spada na swoje miejsce i dopiero wtedy mozna je wziac
local function polozJedzenie(s)
	if not s.cfg.gdzie or s.kladzie or s.model.Parent then return end
	s.kladzie = true
	local ziemia = workspace:Raycast(s.cfg.gdzie + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), sciany)
	zrzuc(s.cfg.wzor, if ziemia then ziemia.Position else s.cfg.gdzie, Dane.JEDZENIE, true)
	task.delay(Dane.JEDZENIE.Czas, function()
		s.kladzie = false
		if stan:GetAttribute("S" .. s.nr) then return end
		for _, n in niesie do if n.nr == s.nr then return end end
		s.model.Parent = level
		s.prompt.Enabled = true
	end)
end

local function zabierz(gracz) -- gracz juz nic nie niesie; zwraca numer skladnika
	local n = niesie[gracz]
	if not n then return nil end
	niesie[gracz] = nil
	n.model:Destroy()
	gracz:SetAttribute("NiesieSkladnik", nil)
	return n.nr
end
local function upusc(gracz)
	local nr = zabierz(gracz)
	local s = nr and skladniki[nr]
	if not s or stan:GetAttribute("S" .. nr) then return end
	task.delay(Dane.POWROT, function()
		if faza ~= "gra" or stan:GetAttribute("S" .. nr) then return end
		for _, n in niesie do if n.nr == nr then return end end
		if s.cfg.gdzie then polozJedzenie(s) else s.prompt.Enabled = true end
	end)
end

local function wez(gracz, s)
	local root, _, postac = zywy(gracz)
	if not root or faza ~= "gra" or not gracze[gracz] or stan:GetAttribute("S" .. s.nr) or not s.prompt.Enabled then return end
	if niesie[gracz] then return powiedz(gracz, Dane.TEKST.Rece) end
	s.prompt.Enabled = false
	if s.cfg.gdzie then s.model.Parent = nil end
	local model = wzory[s.cfg.wzor]:Clone()
	model.Name = "Skladnik"
	pomalujPorcje(model, s.cfg)
	model:PivotTo(root.CFrame * CFrame.new(0, 3.6, 0))
	for _, c in model:GetDescendants() do
		if c:IsA("BasePart") then
			c.Anchored, c.Massless = false, true
			local spoina = Instance.new("WeldConstraint")
			spoina.Part0, spoina.Part1 = root, c
			spoina.Parent = c
		end
	end
	model.Parent = postac
	niesie[gracz] = { nr = s.nr, model = model }
	gracz:SetAttribute("NiesieSkladnik", s.nr)
end

for nr, cfg in Dane.SKLADNIKI do
	local s = { nr = nr, cfg = cfg }
	local srodek
	if cfg.gdzie then
		s.model = wzory[cfg.wzor]:Clone()
		s.model:PivotTo(CFrame.new(cfg.gdzie))
		s.model.Name = cfg.nazwa
		srodek = cfg.gdzie
	else
		for _, m in brzuch.kwasy:GetChildren() do
			if m.Name:sub(1, #cfg.basenik) == cfg.basenik then srodek = m:WaitForChild("kwas").Position + Vector3.new(0, 1, 0) end
		end
	end
	local czesc = niewidzialna("Skladnik " .. nr, srodek)
	s.prompt = przycisk(czesc, "Wez", if cfg.gdzie then "Pick up" else "Scoop", cfg.nazwa, 0.6, cfg.zasieg)
	s.prompt.Enabled = not cfg.gdzie
	s.prompt.Triggered:Connect(function(gracz) wez(gracz, s) end)
	skladniki[nr] = s
end

----------------------------------------------------------------- wrogowie

local wrogowie = {} -- [model] = dane
local kaluze = {} -- { punkt, r, doKiedy, tyk }
local WYJSCIE = 0.8 -- tyle sekund wrog wychodzi z podlogi

local function peknij(model)
	if not wrogowie[model] then return end
	wrogowie[model] = nil
	model:SetAttribute("Martwy", true) -- klient pokazuje pekniecie
	task.delay(0.3, model.Destroy, model)
end

-- jak w nosie: niewidzialna kula z HP, a wyglad (tag NosWirus) dorysowuje NosWalkaKlient
local function stworz(rodzaj, ziemia, teraz)
	local cfg = if rodzaj == "zoladkowy" then Dane.ZOLADKOWY else Nos.WIRUSY[rodzaj]
	local r = cfg.Srednica / 2
	local model = Instance.new("Model")
	model.Name = if rodzaj == "zoladkowy" then "Stomach virus" else "Stomach bacteria " .. rodzaj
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
	hum.HealthChanged:Connect(function(hp)
		if hp <= 0 then peknij(model) end
	end)
	wrogowie[model] = {
		model = model, root = root, cfg = cfg, rodzaj = rodzaj, r = r,
		poz = root.Position, zPoz = root.Position, naPoz = ziemia + Vector3.new(0, r + 0.2, 0),
		strona = if los:NextNumber() < 0.5 then 1 else -1,
		start = teraz, nastepny = teraz + WYJSCIE + 1, sprawdz = teraz + 5, bylo = root.Position,
	}
	CollectionService:AddTag(model, "NosWirus")
	model.Parent = folder
end

-- cos leci lukiem i spada w kolo na podlodze
local function rzuc(rodzaj, skad, dokad, czas, r, trafienie)
	pokaz("Lob", rodzaj, skad, dokad, czas, r)
	task.delay(czas, function() trafienie(os.clock()) end)
end

local function pluj(w, cel, teraz)
	local P = Dane.PLUJE
	local ziemia = workspace:Raycast(cel.root.Position, Vector3.new(0, -12, 0), sciany)
	if not ziemia then return end
	w.nastepny = teraz + w.cfg.Przerwa
	w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
	local punkt = ziemia.Position
	rzuc("kwas", w.poz, punkt, P.CzasLotu, P.R, function(t)
		wKole(punkt, P.R, function(gracz, g) zran(gracz, g, P.Boli, t) end)
		table.insert(kaluze, { punkt = punkt, r = P.R, doKiedy = t + P.Kaluza, tyk = t + 0.5 })
		pokaz("Kaluza", punkt, P.R, P.Kaluza)
	end)
end

local function ruszaj(w, dt, teraz)
	local wyszedl = (teraz - w.start) / WYJSCIE
	if wyszedl < 1 then
		w.poz = w.zPoz:Lerp(w.naPoz, wyszedl)
		w.root.Position = w.poz
		return
	end
	local cel, dystans = nil, math.huge
	for _, g in gracze do
		local d = (g.root.Position - w.poz).Magnitude
		if d < dystans then cel, dystans = g, d end
	end
	if not cel then return end
	if w.zamachDo then -- gryzie
		if teraz < w.zamachDo then return end
		w.zamachDo = nil
		w.nastepny = teraz + w.cfg.Przerwa
		if dystans <= w.cfg.Zasieg + 1 then cel.hum:TakeDamage(Dane.WROGOWIE.Obrazenia[w.rodzaj]) end
		return
	end
	-- zgubiony albo zaklinowany znika, nastepny wyjdzie blizej gracza
	local blisko = if w.rodzaj == "zoladkowy" then Dane.PLUJE.Od else w.cfg.Zasieg
	if dystans > Dane.WROGOWIE.Zgubiony then return peknij(w.model) end
	if teraz >= w.sprawdz then
		if dystans > blisko + 2 and (w.poz - w.bylo).Magnitude < 3 then return peknij(w.model) end
		w.sprawdz, w.bylo = teraz + 5, w.poz
	end

	local celPoz = cel.root.Position
	local widzi = dystans <= blisko and not workspace:Raycast(w.poz, celPoz - w.poz, sciany)
	if widzi and w.rodzaj == "zoladkowy" then
		if teraz >= w.nastepny then pluj(w, cel, teraz) end
		return -- trzyma sie z daleka
	elseif widzi then
		if teraz >= w.nastepny then
			w.zamachDo = teraz + Nos.ZAMACH
			w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
			return
		end
		if dystans <= w.cfg.Zasieg * 0.8 then return end
	end
	Ruch.krok(w, celPoz + Vector3.new(0, w.r - 1.5, 0), dt, teraz, sciany)
	for _, inny in wrogowie do -- nie wchodza w siebie
		local od = (w.poz - inny.poz) * PLASKO
		local brak = w.r + inny.r + 0.5 - od.Magnitude
		if inny ~= w and brak > 0 and od.Magnitude > 0.01 and not workspace:Raycast(w.poz, od.Unit * (w.r + 0.5), sciany) then
			w.poz += od.Unit * math.min(brak, 6 * dt)
		end
	end
	w.root.Position = w.poz
end

local kolejny, nastepnyWrog = 0, 0
local function wypuszczaj(teraz)
	local W = Dane.WROGOWIE
	if faza == "koniec" or stan:GetAttribute("DeszczOd") or teraz < nastepnyWrog then return end
	local cele = {}
	for _, g in gracze do
		if teraz >= g.spokojDo then table.insert(cele, g) end
	end
	if #cele == 0 then return end
	local ile = 0
	for _ in wrogowie do ile += 1 end
	if ile >= W.Naraz + W.NaGracza * (ileGraczy() - 1) then
		nastepnyWrog = teraz + W.Co / 2 -- po zabiciu chwila oddechu
		return
	end
	local rodzaj = W.Kolejnosc[kolejny % #W.Kolejnosc + 1]
	local cfg = if rodzaj == "zoladkowy" then Dane.ZOLADKOWY else Nos.WIRUSY[rodzaj]
	local cel = cele[los:NextInteger(1, #cele)]
	local ziemia = Ruch.miejsce(cel.root.Position, cfg.Srednica, W.Od, W.Do, sciany, los, function(p)
		return Pluca.brzuch(p) ~= nil
	end)
	if not ziemia then return end -- ciasno: nastepna proba za chwile
	stworz(rodzaj, ziemia, teraz)
	kolejny += 1
	nastepnyWrog = teraz + W.Co
end

local function pilnujKaluz(teraz)
	for i = #kaluze, 1, -1 do
		local k = kaluze[i]
		if teraz > k.doKiedy then
			table.remove(kaluze, i)
		elseif teraz >= k.tyk then
			k.tyk = teraz + 0.5
			wKole(k.punkt, k.r - 0.6, function(_, g)
				if g.root.Position.Y - k.punkt.Y < 4 then g.hum:TakeDamage(Dane.PLUJE.KaluzaBoli) end
			end)
		end
	end
end

----------------------------------------------------------------- guma i wyjscie do jelit

local zwieracz = {} -- [kulka] = CFrame zamkniety
for _, k in brzuch["10 odzwiernik"].kulki:GetChildren() do
	if k.Name == "zwieracz" then zwieracz[k] = k.CFrame end
end
local OS = Vector3.new(0, -352, 88) -- srodek otworu do jelit
local function ustawZwieracz(otwarty)
	for k, cf in zwieracz do
		local p = cf.Position
		local bok = Vector3.new(0, p.Y - OS.Y, p.Z - OS.Z)
		bok = if bok.Magnitude > 0.1 then bok.Unit else Vector3.yAxis
		local cel = if otwarty then CFrame.new(Vector3.new(p.X, OS.Y, OS.Z) + bok * (9.5 + k.Size.X / 2)) else cf
		k.CanCollide = not otwarty
		TweenService:Create(k, TweenInfo.new(1.8, Enum.EasingStyle.Back), { CFrame = cel }):Play()
	end
end

local deszczBedzie, nastepnyBurger = nil, 0 -- deszczBedzie: od kiedy leca burgery

local function koniec()
	if faza == "koniec" then return end
	ustawFaze("koniec")
	deszczBedzie = nil
	stan:SetAttribute("DeszczOd", nil)
	guma:SetAttribute("Pekla", true) -- klient pokazuje wybuch
	local stara = guma
	task.delay(0.4, stara.Destroy, stara)
	ustawZwieracz(true)
	for _, w in table.clone(wrogowie) do peknij(w.model) end
	for gracz in gracze do gracz:SetAttribute("PrzeszedlBrzuch", true) end
	oglos(Dane.TEKST.Koniec)
end

local function postawGume()
	if level:FindFirstChild("Guma") then level.Guma:Destroy() end
	guma = wzorGumy:Clone()
	guma:SetAttribute("SuperObrazenia", Dane.GUMA.Obrazenia)
	local hum = guma:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = Dane.GUMA.HP
	hum.Health = Dane.GUMA.HP
	hum.HealthChanged:Connect(function(hp)
		if hp <= 0 then koniec() end
	end)
	guma.Parent = level
end

local nastepnyBalon = 0
local function gumaRzuca(teraz)
	local G = Dane.GUMA
	if faza ~= "guma" or teraz < nastepnyBalon then return end
	local cele = {}
	for _, g in gracze do
		if g.pokoj == 10 then table.insert(cele, g) end
	end
	if #cele == 0 then
		nastepnyBalon = teraz + G.Co
		return
	end
	nastepnyBalon = teraz + G.Co / (1 + 0.25 * (#cele - 1))
	local cel = cele[los:NextInteger(1, #cele)]
	local ziemia = workspace:Raycast(cel.root.Position, Vector3.new(0, -12, 0), sciany)
	if not ziemia then return end
	local punkt = ziemia.Position
	rzuc("guma", G.Miejsce, punkt, G.CzasLotu, G.R, function(t)
		wKole(punkt, G.R, function(gracz, g)
			if zran(gracz, g, G.Boli, t) then zdarzenie:FireClient(gracz, "Lepki", G.Klei) end
		end)
	end)
end

----------------------------------------------------------------- jezioro


local function zacznijDeszcz()
	if faza == "koniec" then return end
	deszczBedzie = os.clock() + Dane.DESZCZ.Ostrzezenie
	oglos(Dane.TEKST.Deszcz)
	stan:SetAttribute("DeszczOd", workspace:GetServerTimeNow() + Dane.DESZCZ.Ostrzezenie)
end
local function deszcz(teraz)
	if not deszczBedzie or teraz < deszczBedzie then return end
	if teraz > deszczBedzie + Dane.DESZCZ.Trwa then
		deszczBedzie = nil
		stan:SetAttribute("DeszczOd", nil)
		nastepnyWrog = teraz + 5
		if faza == "gra" then oglos(Dane.TEKST.PoDeszczu) end
		return
	end
	if teraz < nastepnyBurger then return end
	nastepnyBurger = teraz + Dane.DESZCZ.Co
	for _, g in gracze do zrzucKolo(g, "burger", Dane.DESZCZ) end
end

local function wlej(nr)
	if stan:GetAttribute("S" .. nr) then return end
	stan:SetAttribute("S" .. nr, true)
	skladniki[nr].prompt.Enabled = false
	if skladniki[nr].model then skladniki[nr].model.Parent = nil end
	local ile = (stan:GetAttribute("Ile") or 0) + 1
	stan:SetAttribute("Ile", ile)
	pokaz("Wlane", nr)
	TweenService:Create(kwas, TweenInfo.new(1.5), { Color = Dane.SKLADNIKI[nr].kolor }):Play()
	if ile < #Dane.SKLADNIKI then
		if ile == Dane.DESZCZ.PoSkladniku then task.delay(4, zacznijDeszcz) end
		oglos({ string.upper(Dane.SKLADNIKI[nr].nazwa) .. " ADDED!", ("%d of %d ingredients in the lake"):format(ile, #Dane.SKLADNIKI) })
		return
	end
	-- wszystko w jeziorze: super kwas
	ustawFaze("guma")
	local hum = guma:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = Dane.GUMA.HP + Dane.GUMA.NaGracza * math.max(ileGraczy() - 1, 0)
	hum.Health = hum.MaxHealth
	task.delay(1.6, function()
		if faza ~= "guma" then return end
		kwas.Material = Enum.Material.Neon
		TweenService:Create(kwas, TweenInfo.new(1), { Color = Dane.SUPER_KOLOR }):Play()
	end)
	oglos(Dane.TEKST.Gotowe)
end

local jezioro = niewidzialna("Jezioro", Dane.JEZIORO)
-- klient pokazuje ten przycisk tylko temu, kto cos niesie, a drugi tylko, gdy super kwas jest gotowy
przycisk(jezioro, "Wlej", "Pour in", "Acid lake", 0.5, Dane.JEZIORO_R).Triggered:Connect(function(gracz)
	local root, hum = zywy(gracz)
	if faza ~= "gra" or not root or not niesie[gracz] or (root.Position - Dane.JEZIORO).Magnitude > Dane.JEZIORO_R + 8 then return end
	local nr = zabierz(gracz)
	hum.Health = hum.MaxHealth -- nagroda za doniesienie
	wlej(nr)
end)
przycisk(jezioro, "Nabierz", "Fill up", "Super acid", 0.8, Dane.JEZIORO_R).Triggered:Connect(function(gracz)
	local root = zywy(gracz)
	if faza ~= "guma" or not root or (root.Position - Dane.JEZIORO).Magnitude > Dane.JEZIORO_R + 8 then return end
	gracz:SetAttribute("SuperKwas", Dane.LADUNKI) -- zuzywa go NosWalkaSerwer
end)

----------------------------------------------------------------- start, reset, petla

local function reset()
	for gracz in table.clone(niesie) do zabierz(gracz) end
	for _, w in table.clone(wrogowie) do peknij(w.model) end
	table.clear(kaluze)
	table.clear(powitani)
	deszczBedzie = nil
	stan:SetAttribute("DeszczOd", nil)
	stan:SetAttribute("Ile", 0)
	for nr, s in skladniki do
		stan:SetAttribute("S" .. nr, false)
		if s.model then s.model.Parent = nil end
		s.prompt.Enabled = not s.cfg.gdzie
		s.spadl = false
	end
	for _, gracz in Players:GetPlayers() do gracz:SetAttribute("SuperKwas", nil) end
	kwas.Color, kwas.Material = kwasKolor, kwasMaterial
	ustawZwieracz(false)
	postawGume()
	ustawFaze("gra")
end
reset()

local pustoOd
local function sprawdzGraczy(teraz)
	for _, gracz in Players:GetPlayers() do
		local root, hum = zywy(gracz)
		local pokoj = root and Pluca.brzuch(root.Position)
		local g = gracze[gracz]
		if not pokoj then
			gracze[gracz] = nil
			if niesie[gracz] then upusc(gracz) end -- zginal albo wyszedl
			continue
		end
		if not g or g.root ~= root then
			g = { root = root, hum = hum, spokojDo = teraz + Dane.WROGOWIE.Spokoj }
			gracze[gracz] = g
			if not powitani[gracz] and faza == "gra" then
				powitani[gracz] = true
				task.delay(5, function() -- najpierw nazwa obszaru z ObszaryKlient
					if gracze[gracz] then powiedz(gracz, Dane.TEKST.Start) end
				end)
			end
		end
		g.pokoj = pokoj
	end
	-- jedzenie do wziecia spada, gdy ktos pierwszy raz wejdzie do pokoju
	if faza == "gra" then
		for _, s in skladniki do
			if s.cfg.gdzie and not s.spadl then
				for _, g in gracze do
					if g.pokoj == s.cfg.pokoj then
						s.spadl = true
						polozJedzenie(s)
						break
					end
				end
			end
		end
	end
	if next(gracze) then
		pustoOd = nil
		return
	end
	pustoOd = pustoOd or teraz
	if teraz - pustoOd > 2 and next(wrogowie) then
		for _, w in table.clone(wrogowie) do peknij(w.model) end
	end
	if faza == "koniec" and teraz - pustoOd > Dane.RESET then reset() end
end

local slabeOd = 0
stan:GetAttributeChangedSignal("Slabe"):Connect(function() -- ustawia NosWalkaSerwer: zwykly strzal w gume
	if os.clock() < slabeOd then return end
	slabeOd = os.clock() + 6
	for gracz, g in gracze do
		if g.pokoj == 10 and faza ~= "koniec" then powiedz(gracz, Dane.TEKST.Slabe) end
	end
end)

Players.PlayerRemoving:Connect(function(gracz)
	upusc(gracz)
	gracze[gracz], powitani[gracz], nietykalnyDo[gracz] = nil, nil, nil
end)

-- SKIP ROOM / PHASE z panelu tworcy (TeleportSerwer): najpierw gotowy super kwas, potem koniec gumy.
local pomin = Instance.new("BindableFunction")
pomin.Name = "PominBrzuch"
pomin.OnInvoke = function()
	if faza == "koniec" then return false end
	if faza == "guma" then
		koniec()
		return true
	end
	for gracz in table.clone(niesie) do zabierz(gracz) end
	for nr in skladniki do wlej(nr) end
	return true
end
pomin.Parent = ServerStorage

local zapas, sprawdzOd, jedzenieOd = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.15
		sprawdzGraczy(teraz)
		wypuszczaj(teraz)
		pilnujKaluz(teraz)
		gumaRzuca(teraz)
		deszcz(teraz)
		if teraz >= jedzenieOd then
			jedzenieOd = teraz + Dane.JEDZENIE.Co
			if faza ~= "koniec" and not stan:GetAttribute("DeszczOd") then
				for _, g in gracze do
					if teraz >= g.spokojDo then zrzucKolo(g, Dane.JEDZENIE.Wzory[los:NextInteger(1, #Dane.JEDZENIE.Wzory)], Dane.JEDZENIE) end
				end
			end
		end
	end
	zapas += dt
	if zapas < 1 / 30 then return end
	local krok = math.min(zapas, 0.1)
	zapas = 0
	for _, w in wrogowie do ruszaj(w, krok, teraz) end
end)
