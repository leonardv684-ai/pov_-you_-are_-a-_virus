-- ServerScriptService.BrzuchSerwer (Script)
-- Level w brzuchu "The Gum": kaluze z kwasem, jezioro, wrogowie, spadajace jedzenie, wydarzenia, guma i wyjscie.
-- Liczby i teksty: ReplicatedStorage.BrzuchDane. Wyglad i napisy: BrzuchKlient. Odrodzenie w brzuchu: PlucaSerwer.
-- Fazy: gra (szukanie kwasow) -> wrzenie (przetrwac) -> nastepna runda ... -> guma -> koniec.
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
-- atrybuty dla klienta: Faza, Runda, S1-S12 (kwas wypluty do jeziora), K1-K35 (numer kwasu w kaluzy),
-- PodpowiedzOd, WrzenieDo, BurgeryOd, Zdarzenie
local stan = ReplicatedStorage:WaitForChild("BrzuchStan")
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
sciany.FilterDescendantsInstances = { brzuch, level:WaitForChild("Kaluze") } -- w Kaluze sa garby
sciany.RespectCanCollide = true

----------------------------------------------------------------- gracze

local gracze = {} -- [gracz] = { root, hum, pokoj, spokojDo }, tylko zywi w brzuchu
local powitani = {}
local zginal = {} -- [gracz] = { kiedy, pokoj }: przez chwile po smierci w brzuchu nie traci kwasu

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
local function niewidzialny(g) -- Invisibility z panelu admina: wrogowie wychodza jak zawsze, ale nie widza tego gracza
	return g.root.Parent ~= nil and g.root.Parent:GetAttribute("AdminInvisible") == true
end
local function powiedz(gracz, tekst) napisy:FireClient(gracz, "Napis", tekst[1], tekst[2], tekst[3]) end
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

-- punkt na podlodze, w ktorym gracz bedzie za "czas" sekund, albo nil
local function przewidz(g, czas)
	local v = g.root.AssemblyLinearVelocity * PLASKO
	if v.Magnitude > 24 then v = v.Unit * 24 end
	local start, d = g.root.Position + Vector3.new(0, 1, 0), v * czas
	if d.Magnitude > 0.5 then
		local sciana = workspace:Raycast(start, d.Unit * (d.Magnitude + 2), sciany)
		if sciana then d = d.Unit * math.max(sciana.Distance - 2, 0) end
	end
	local ziemia = workspace:Raycast(start + d, Vector3.new(0, -30, 0), sciany)
	return ziemia and ziemia.Position
end
-- losowy punkt na podlodze kolo gracza, widoczny dla niego, albo nil
local function obok(g, rozrzut)
	local kat, od = los:NextNumber(0, 2 * math.pi), math.sqrt(los:NextNumber()) * rozrzut
	local start, d = g.root.Position + Vector3.new(0, 2, 0), Vector3.new(math.cos(kat) * od, 0, math.sin(kat) * od)
	if d.Magnitude > 0.1 and workspace:Raycast(start, d, sciany) then return nil end
	local ziemia = workspace:Raycast(start + d, Vector3.new(0, -25, 0), sciany)
	return if ziemia and ziemia.Normal.Y > 0.5 then ziemia.Position else nil
end
local BOKI = {}
for i = 1, 8 do BOKI[i] = Vector3.new(math.cos(i * math.pi / 4), 0, math.sin(i * math.pi / 4)) end
-- Odsuwa punkt na podlodze od scian i garbow, zeby nic nie wchodzilo w sciane.
-- Zwraca nowy punkt i ile jest wokol niego miejsca (najwyzej r), albo nil, gdy jest za ciasno.
local KORYTARZ = 326 -- od tego X jest korytarz za guma: nic tam nie spada i nic sie nie pojawia
local function wolneMiejsce(punkt, r)
	if not punkt then return nil end
	local luz
	for proba = 1, 4 do
		luz = r
		local pchnij = Vector3.zero
		for _, bok in BOKI do
			for wys = 3, 8, 5 do
				local h = workspace:Raycast(punkt + Vector3.new(0, wys, 0), bok * r, sciany)
				if h then
					luz = math.min(luz, h.Distance)
					pchnij -= bok * (r - h.Distance) * 0.5
				end
			end
		end
		if luz >= r or proba == 4 then break end
		if pchnij.Magnitude > 4 then pchnij = pchnij.Unit * 4 end
		punkt += pchnij
	end
	local ziemia = workspace:Raycast(punkt + Vector3.new(0, 4, 0), Vector3.new(0, -8, 0), sciany)
	if punkt.X > KORYTARZ or punkt.Z > 234 or punkt.Z < -58 then return nil end -- tunele do rak tez sa puste
	if luz < 2.5 or not ziemia or ziemia.Normal.Y < 0.8 then return nil end
	return ziemia.Position, luz
end
local function podSufit(punkt, r)
	local wys = 40
	for i = 0, 8, 2 do
		local bok = if i == 0 then Vector3.zero else BOKI[i] * (r or 0)
		local sufit = workspace:Raycast(punkt + bok + Vector3.new(0, 1, 0), Vector3.new(0, 80, 0), sciany)
		if sufit then wys = math.min(wys, sufit.Distance) end
	end
	return math.clamp(wys - 8, 6, 45)
end

----------------------------------------------------------------- spadajace jedzenie

-- Klient rysuje model bez cienia, serwer sprawdza, kto pod nim stoi. poTym(punkt, teraz) dziala po upadku.
local function zrzuc(g, wzor, cfg, poTym)
	local punkt
	if los:NextNumber() < cfg.Celnie then punkt = przewidz(g, cfg.Czas) else punkt = obok(g, cfg.Rozrzut) end
	local chce = cfg.R + 1.5 -- tyle miejsca zajmuje cale jedzenie
	local luz
	punkt, luz = wolneMiejsce(punkt, chce)
	if not punkt then return end
	local mniej = luz / chce -- w ciasnym miejscu spada mniejsze
	local r = cfg.R * mniej
	pokaz("Spada", wzor, punkt, podSufit(punkt, r), cfg.Czas, cfg.Skala * mniej, r)
	task.delay(cfg.Czas, function()
		local teraz = os.clock()
		wKole(punkt, r, function(gracz, gg)
			if zran(gracz, gg, cfg.Boli, teraz) then zdarzenie:FireClient(gracz, "Trafiony", cfg.Klei) end
		end)
		if poTym then poTym(punkt, teraz) end
	end)
end
local function zrzucJedzenie(g)
	zrzuc(g, Dane.JEDZENIE.Wzory[los:NextInteger(1, #Dane.JEDZENIE.Wzory)], Dane.JEDZENIE)
end

----------------------------------------------------------------- wrogowie

local wrogowie = {} -- [model] = dane
local kaluze = {} -- parzace miejsca: { punkt, r, doKiedy, tyk, boli }
local WYJSCIE = 0.6 -- tyle sekund wrog wychodzi z podlogi

local function peknij(model)
	if not wrogowie[model] then return end
	wrogowie[model] = nil
	model:SetAttribute("Martwy", true) -- klient pokazuje pekniecie
	task.delay(0.3, model.Destroy, model)
end
local function wyczyscWrogow()
	for model in table.clone(wrogowie) do peknij(model) end
end

-- jak w nosie: niewidzialna kula z HP, a wyglad (tag NosWirus) dorysowuje NosWalkaKlient
local function stworz(rodzaj, ziemia, teraz)
	local cfg = table.clone(Dane.WIRUSY[rodzaj])
	local r = cfg.Srednica / 2
	local model = Instance.new("Model")
	model.Name = if rodzaj == "zoladkowy" then "Acid bacteria" else "Stomach bacteria " .. rodzaj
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
		model = model, root = root, cfg = cfg, rodzaj = rodzaj, r = r, bieg = cfg.Predkosc,
		poz = root.Position, zPoz = root.Position, naPoz = ziemia + Vector3.new(0, r + 0.2, 0),
		strona = if los:NextNumber() < 0.5 then 1 else -1,
		start = teraz, nastepny = teraz + WYJSCIE + 0.5, sprawdz = teraz + 5, bylo = root.Position,
	}
	CollectionService:AddTag(model, "NosWirus")
	model.Parent = folder
end

-- cos leci lukiem i spada w kolo na podlodze
local function rzuc(rodzaj, skad, dokad, czas, r, trafienie)
	pokaz("Lob", rodzaj, skad, dokad, czas, r)
	task.delay(czas, function() trafienie(os.clock()) end)
end

-- pierwsza kula leci tam, gdzie gracz bedzie, druga tam, gdzie stoi, reszta kolo niego
local function pluj(w, cel, teraz)
	local P = Dane.PLUJE
	w.nastepny = teraz + w.cfg.Przerwa
	w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
	for i = 1, P.Strzaly do
		local punkt = if i == 1 then przewidz(cel, P.CzasLotu) elseif i == 2 then przewidz(cel, 0) else obok(cel, 9)
		if not punkt then continue end
		rzuc("kwas", w.poz, punkt, P.CzasLotu, P.R, function(t)
			wKole(punkt, P.R, function(gracz, g)
				if not niewidzialny(g) then zran(gracz, g, P.Boli, t) end
			end)
			table.insert(kaluze, { punkt = punkt, r = P.R, doKiedy = t + P.Kaluza, tyk = t + 0.5, boli = P.KaluzaBoli, wroga = true })
			pokaz("Kaluza", punkt, P.R, P.Kaluza, "kwas")
		end)
	end
end

-- Ruch.krok patrzy tylko przed siebie, wiec bokiem wirus wchodzil w sciane
local function odScian(w)
	for _, bok in BOKI do
		local h = workspace:Raycast(w.poz, bok * (w.r + 0.3), sciany)
		if h then w.poz -= bok * (w.r + 0.3 - h.Distance) * 0.5 end
	end
end

local function ruszaj(w, dt, teraz)
	local wyszedl = (teraz - w.start) / WYJSCIE
	if wyszedl < 1 then
		w.poz = w.zPoz:Lerp(w.naPoz, wyszedl)
		w.root.Position = w.poz
		return
	end
	local cel, dystans, doNiewidzialnego, odKogo = nil, math.huge, math.huge, nil
	for _, g in gracze do
		local d = (g.root.Position - w.poz).Magnitude
		if niewidzialny(g) then
			if d < doNiewidzialnego then doNiewidzialnego, odKogo = d, g.root.Position end
		elseif d < dystans then
			cel, dystans = g, d
		end
	end
	if not cel or (dystans > Dane.WROGOWIE.Zgubiony and doNiewidzialnego <= Dane.WROGOWIE.Zgubiony) then -- obok jest tylko niewidzialny: krazy
		w.zamachDo, w.cfg.Predkosc = nil, w.bieg
		w.sprawdz, w.bylo = teraz + 5, w.poz
		if odKogo then
			Ruch.krazy(w, odKogo, dt, teraz, sciany, los, Pluca.brzuch, wrogowie)
			odScian(w)
			w.root.Position = w.poz
		end
		return
	end
	Ruch.dosc(w)
	local celPoz = cel.root.Position

	if w.zamachDo then -- rzuca sie na gracza i gryzie, gdy go dosiegnie
		if dystans > w.r + 1.5 then
			w.cfg.Predkosc = w.cfg.Skok
			Ruch.krok(w, celPoz, dt, teraz, sciany)
			odScian(w)
			w.root.Position = w.poz
		end
		if teraz < w.zamachDo then return end
		w.zamachDo = nil
		w.cfg.Predkosc = w.bieg
		w.nastepny = teraz + w.cfg.Przerwa
		if (celPoz - w.poz).Magnitude <= w.cfg.Zasieg then cel.hum:TakeDamage(w.cfg.Obrazenia) end
		return
	end
	-- zgubiony albo zaklinowany znika, nastepny wyjdzie blizej gracza
	local blisko = w.cfg.Zasieg
	if dystans > Dane.WROGOWIE.Zgubiony then return peknij(w.model) end
	if teraz >= w.sprawdz then
		if dystans > blisko + 2 and (w.poz - w.bylo).Magnitude < 3 then return peknij(w.model) end
		w.sprawdz, w.bylo = teraz + 5, w.poz
	end

	local widzi = dystans <= blisko and not workspace:Raycast(w.poz, celPoz - w.poz, sciany)
	if widzi and w.rodzaj == "zoladkowy" then
		if teraz >= w.nastepny then pluj(w, cel, teraz) end
		if dystans < 18 then return end -- trzyma sie z daleka
	elseif widzi then
		if teraz >= w.nastepny then
			w.zamachDo = teraz + Nos.ZAMACH
			w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
			return
		end
		if dystans <= w.r + 2.5 then return end
	end
	Ruch.krok(w, celPoz + Vector3.new(0, w.r - 1.5, 0), dt, teraz, sciany)
	for _, inny in wrogowie do -- nie wchodza w siebie
		local od = (w.poz - inny.poz) * PLASKO
		local brak = w.r + inny.r + 0.5 - od.Magnitude
		if inny ~= w and brak > 0 and od.Magnitude > 0.01 and not workspace:Raycast(w.poz, od.Unit * (w.r + 0.5), sciany) then
			w.poz += od.Unit * math.min(brak, 6 * dt)
		end
	end
	odScian(w)
	w.root.Position = w.poz
end

local faza, runda = "gra", 1

----------------------------------------------------------------- potki

local wzoryPotek = {} -- kopie od razu na starcie, bo podniesiona potka znika z ziemi
for _, skad in { "Boksy z potkami", "Potki" } do -- komplet stoi w boksach na arenie, a te z ust moga zniknac z mapy
	for _, potka in workspace:WaitForChild(skad):GetDescendants() do
		if potka:IsA("Model") and potka:GetAttribute("Moc") then wzoryPotek[potka.Name] = potka:Clone() end
	end
end
local potki = {} -- [potka] = kiedy znika
local potkaOd
local ilePotek = 0 -- ile juz sie pojawilo w tym levelu
local poziomyPotek = {} -- wylosowana kolejnosc poziomow

local function usunPotki()
	for potka in potki do potka:Destroy() end
	table.clear(potki)
	potkaOd = nil
	ilePotek = 0
	poziomyPotek = table.clone(Dane.POTKI.Poziomy)
	los:Shuffle(poziomyPotek)
end

local function pilnujPotek(teraz)
	local P, lezy = Dane.POTKI, 0
	for potka, znika in table.clone(potki) do
		if not potka.Parent then
			potki[potka] = nil -- ktos ja wzial
		elseif teraz > znika then
			potki[potka] = nil
			potka:Destroy()
		else
			lezy += 1
		end
	end
	if faza == "koniec" or not next(gracze) then return end
	local wolno = 0
	for i = 1, runda do wolno += P.WRundzie[i] or 0 end
	if ilePotek >= wolno then return end
	potkaOd = potkaOd or teraz + los:NextNumber(P.CoOd, P.CoDo)
	if teraz < potkaOd or lezy >= P.Naraz then return end
	local cele = {}
	for _, g in gracze do table.insert(cele, g) end
	local punkt = Ruch.miejsce(cele[los:NextInteger(1, #cele)].root.Position, 5, P.Od, P.Do, sciany, los, function(p)
		return Pluca.brzuch(p) ~= nil
	end)
	punkt = wolneMiejsce(punkt, 4)
	if not punkt then
		potkaOd = teraz + 2 -- ciasno: nastepna proba za chwile
		return
	end
	potkaOd = nil
	ilePotek += 1
	local moc, poziom = P.Moce[los:NextInteger(1, #P.Moce)], poziomyPotek[ilePotek] or 2
	local wzor = wzoryPotek["Potka" .. moc .. poziom]
	if not wzor then return end
	local potka = wzor:Clone()
	potka:SetAttribute("Odnowienie", 1e9) -- po podniesieniu nie wraca
	potka:PivotTo(CFrame.new(punkt + Vector3.new(0, 0.34 + 1.26 * wzor:GetScale(), 0)) * wzor:GetPivot().Rotation)
	potki[potka] = teraz + P.Lezy
	potka.Parent = folder
	local tekst, pokoj = Dane.TEKST.Potka, Pluca.brzuch(punkt)
	oglos({ tekst[1]:format(moc:upper(), poziom), tekst[2]:format(pokoj and Pluca.BRZUCH[pokoj].nazwa or "The stomach"), tekst[3] })
end

----------------------------------------------------------------- wypuszczanie wrogow

local kolejny, nastepnyWrog = 0, 0
local dodatkowi, tempo, tempoDo = 0, 0, 0 -- przez chwile wiecej wrogow (rojowisko, sen)
local function wiecejWrogow(ilu, co, naIle)
	dodatkowi, tempo, tempoDo = ilu, co, os.clock() + naIle
	nastepnyWrog = 0
end

local function wypuszczaj(teraz)
	local W = Dane.WROGOWIE
	if faza == "koniec" or teraz < nastepnyWrog then return end
	local cele, ilu, niewidzialni = {}, 0, {}
	for _, g in gracze do
		if niewidzialny(g) then
			table.insert(niewidzialni, g)
			continue
		end
		ilu += 1
		if teraz >= g.spokojDo then table.insert(cele, g) end
	end
	if ilu == 0 and niewidzialni[1] then cele, ilu = niewidzialni, 1 end
	if #cele == 0 then return end
	local szybko = teraz < tempoDo
	local ile = 0
	for _ in wrogowie do ile += 1 end
	local wrze = faza == "wrzenie"
	local co = if wrze then Dane.WRZENIE.Co elseif faza == "guma" then Dane.GUMA.Wychodzi else W.Co
	local naraz = if wrze then Dane.WRZENIE.Naraz[runda] elseif faza == "guma" then Dane.GUMA.Naraz else W.Naraz
	if stan:GetAttribute("BurgeryOd") then naraz = 2 end -- burgery i tak zajmuja graczy
	if ile >= naraz + W.NaGracza * (ilu - 1) + (if szybko then dodatkowi else 0) then
		nastepnyWrog = teraz + (if szybko then 1 else co / 2) -- po zabiciu chwila oddechu
		return
	end
	local rodzaj = W.Kolejnosc[kolejny % #W.Kolejnosc + 1]
	local cel = cele[los:NextInteger(1, #cele)]
	local srednica = Dane.WIRUSY[rodzaj].Srednica
	local ziemia = Ruch.miejsce(cel.root.Position, srednica, W.Od, W.Do, sciany, los, function(p)
		if not Pluca.brzuch(p) then return false end
		for _, bok in BOKI do -- caly musi sie zmiescic
			if workspace:Raycast(p + Vector3.new(0, srednica / 2, 0), bok * (srednica / 2 + 1), sciany) then return false end
		end
		return true
	end)
	if not ziemia then return end -- ciasno: nastepna proba za chwile
	stworz(rodzaj, ziemia, teraz)
	kolejny += 1
	nastepnyWrog = teraz + (if szybko then tempo else co)
end

local function pilnujKaluz(teraz)
	for i = #kaluze, 1, -1 do
		local k = kaluze[i]
		if teraz > k.doKiedy then
			table.remove(kaluze, i)
		elseif teraz >= k.tyk then
			k.tyk = teraz + 0.5
			wKole(k.punkt, k.r - 0.6, function(_, g)
				if g.root.Position.Y - k.punkt.Y < 4 and not (k.wroga and niewidzialny(g)) then g.hum:TakeDamage(k.boli) end
			end)
		end
	end
end

----------------------------------------------------------------- wydarzenia

local W = Dane.WYDARZENIA
local wydarzenie -- { nazwa, doKiedy, tyk }
local worek = {} -- wylosowana kolejnosc wydarzen z grupy tej rundy
local nastepneWydarzenie = math.huge
local tabletka

local function usunTabletke()
	if tabletka then tabletka:Destroy() end
	tabletka = nil
end

local start = { -- raz, na poczatku wydarzenia
	rojowisko = function(cfg) wiecejWrogow(cfg.Wrogowie, cfg.Co, cfg.Trwa) end,
	sen = function(cfg) wiecejWrogow(cfg.Wrogowie, cfg.Co, cfg.Trwa) end,
	tabletka = function(cfg)
		usunTabletke()
		local t = wzory.Tabletka:Clone()
		local hum = t:FindFirstChildOfClass("Humanoid")
		hum.MaxHealth = cfg.HP + cfg.NaGracza * math.max(ileGraczy() - 1, 0)
		hum.Health = hum.MaxHealth
		t:PivotTo(CFrame.new(cfg.Miejsce) * CFrame.Angles(0, 0.6, 0))
		t.Parent = level
		tabletka = t
		hum.HealthChanged:Connect(function(hp)
			if hp > 0 or tabletka ~= t then return end
			local punkt = t:GetPivot().Position
			pokaz("Pekla", punkt)
			usunTabletke()
			if los:NextNumber() < cfg.Bandaz then -- kladzie go UpuszczanieSerwer
				ServerStorage:WaitForChild("PolozPrzedmiot"):Fire(ReplicatedStorage.Bandage:Clone(), punkt)
			end
			for _, g in gracze do g.hum.Health = math.min(g.hum.Health + cfg.Leczy, g.hum.MaxHealth) end
			oglos(Dane.TEKST.Tabletka)
			if wydarzenie and wydarzenie.nazwa == "tabletka" then wydarzenie.doKiedy = 0 end
		end)
	end,
}
local strona = 1
local tyk = { -- co cfg.Co sekund
	woda = function(cfg)
		for _, g in gracze do
			local punkt, r = wolneMiejsce(przewidz(g, cfg.Czas + 0.3), cfg.R)
			if not punkt then continue end
			pokaz("Wodospad", punkt, podSufit(punkt), cfg.Czas, r)
			for i = 0, 2 do -- woda leje sie jeszcze chwile
				task.delay(cfg.Czas + i * 0.4, function()
					wKole(punkt, r, function(gracz, gg)
						if not zran(gracz, gg, cfg.Boli, os.clock()) then return end
						local bok = (gg.root.Position - punkt) * PLASKO
						bok = if bok.Magnitude > 0.2 then bok.Unit else Vector3.xAxis
						zdarzenie:FireClient(gracz, "Rzut", bok * 40 + Vector3.new(0, 30, 0))
					end)
				end)
			end
		end
	end,
	napoj = function(cfg)
		for _, g in gracze do
			local punkt, r = wolneMiejsce(przewidz(g, cfg.Czas), cfg.R)
			if not punkt then continue end
			pokaz("Gejzer", punkt, cfg.Czas, r)
			task.delay(cfg.Czas, function()
				wKole(punkt, r, function(gracz, gg)
					if zran(gracz, gg, cfg.Boli, os.clock()) then zdarzenie:FireClient(gracz, "Rzut", Vector3.new(0, cfg.Wyrzut, 0)) end
				end)
			end)
		end
	end,
	chili = function(cfg)
		for _, g in gracze do
			zrzuc(g, "papryczka", cfg, function(punkt, t)
				table.insert(kaluze, { punkt = punkt, r = cfg.R, doKiedy = t + cfg.Ogien, tyk = t + 0.6, boli = cfg.OgienBoli })
				pokaz("Kaluza", punkt, cfg.R, cfg.Ogien, "ogien")
			end)
		end
	end,
	bekniecie = function(cfg)
		local kat = los:NextNumber(0, 2 * math.pi)
		pokaz("Wiatr", Vector3.new(math.cos(kat), 0, math.sin(kat)) * cfg.Sila, cfg.Dmucha)
	end,
	czkawka = function(cfg) pokaz("Czkawka", cfg.Wyrzut) end,
	tabletka = function(cfg)
		if not tabletka then return end
		pokaz("Lek", tabletka:GetPivot().Position)
		for _, g in gracze do g.hum:TakeDamage(cfg.Boli) end
	end,
	obiad = function()
		for _, g in gracze do zrzucJedzenie(g) end
	end,
	lod = function(cfg)
		for _, g in gracze do zrzuc(g, "lod", cfg) end
	end,
	popcorn = function(cfg)
		for _, g in gracze do
			zrzuc(g, "popcorn", cfg, function(punkt)
				task.delay(cfg.Wybuch, function()
					pokaz("Popcorn", punkt)
					wKole(punkt, cfg.WybuchR, function(gracz) zdarzenie:FireClient(gracz, "Rzut", Vector3.new(0, cfg.Wyrzut, 0)) end)
				end)
			end)
		end
	end,
	bieganie = function(cfg) -- raz w jedna, raz w druga strone
		strona = -strona
		pokaz("Krok", Vector3.new(strona * cfg.Sila, cfg.Wyrzut, 0))
	end,
	cukierki = function(cfg)
		for _, g in gracze do zrzuc(g, "cukierek", cfg) end
	end,
	mleko = function(cfg)
		for _, g in gracze do
			local punkt, r = wolneMiejsce(obok(g, cfg.Rozrzut), cfg.R)
			if not punkt then continue end
			pokaz("Wodospad", punkt, podSufit(punkt), cfg.Czas, r, true)
			for i = 0, 2 do
				task.delay(cfg.Czas + i * 0.4, function()
					wKole(punkt, r, function(_, gg) gg.hum.Health = math.min(gg.hum.Health + cfg.Leczy, gg.hum.MaxHealth) end)
				end)
			end
		end
	end,
}

local function zakonczWydarzenie(teraz)
	if wydarzenie then
		wydarzenie = nil
		stan:SetAttribute("Zdarzenie", nil)
		usunTabletke()
	end
	nastepneWydarzenie = teraz + los:NextNumber(Dane.PRZERWA[1], Dane.PRZERWA[2])
end

-- Deszcz burgerow jest zawsze, raz na level: zaczyna go wlej() w rundzie BURGERY.Runda. Przerywa inne wydarzenie.
local burgeryDo, nastepnyBurger
local function zacznijBurgery(teraz)
	zakonczWydarzenie(teraz)
	oglos(Dane.TEKST.Burgery)
	nastepnyBurger = teraz
	burgeryDo = teraz + Dane.BURGERY.Trwa
	stan:SetAttribute("BurgeryOd", workspace:GetServerTimeNow())
end
local function koniecBurgerow()
	if burgeryDo then nastepneWydarzenie = os.clock() + Dane.PRZERWA[1] end
	burgeryDo = nil
	stan:SetAttribute("BurgeryOd", nil)
end
local function pilnujBurgerow(teraz)
	if not burgeryDo or teraz < nastepnyBurger then return end
	if teraz > burgeryDo then return koniecBurgerow() end
	nastepnyBurger = teraz + Dane.BURGERY.Co
	for _, g in gracze do zrzuc(g, "burger", Dane.BURGERY) end
end

-- nowa runda albo guma: stare wydarzenie sie konczy, a reszta jego grupy przepada
local function nowaGrupa(teraz)
	zakonczWydarzenie(teraz)
	table.clear(worek)
end

local function pilnujWydarzen(teraz)
	if wydarzenie then
		local cfg = W[wydarzenie.nazwa]
		if teraz > wydarzenie.doKiedy then
			zakonczWydarzenie(teraz)
		elseif teraz >= wydarzenie.tyk then
			wydarzenie.tyk = teraz + cfg.Co
			if tyk[wydarzenie.nazwa] then tyk[wydarzenie.nazwa](cfg) end
		end
		return
	end
	if burgeryDo or teraz < nastepneWydarzenie or (faza ~= "gra" and faza ~= "guma") or not next(gracze) then return end
	if #worek == 0 then
		worek = table.clone(Dane.GRUPY[if faza == "guma" then #Dane.GRUPY else runda])
		los:Shuffle(worek)
	end
	local nazwa = table.remove(worek)
	-- zaczyna sie razem z napisem
	wydarzenie = { nazwa = nazwa, doKiedy = teraz + W[nazwa].Trwa, tyk = teraz + W[nazwa].Co }
	oglos(W[nazwa].Napis)
	stan:SetAttribute("Zdarzenie", nazwa)
	if start[nazwa] then start[nazwa](W[nazwa]) end
	if tyk[nazwa] then tyk[nazwa](W[nazwa]) end
end

----------------------------------------------------------------- guma i wyjscie do jelit

local kwas = brzuch["05 jezioro kwasu"].kulki.kwas
local kwasKolor, kwasMaterial = kwas.Color, kwas.Material
local wzorGumy = level:WaitForChild("Guma"):Clone()
local guma

local function ustawFaze(nowa)
	faza = nowa
	stan:SetAttribute("Faza", nowa)
end

local zwieracz = {} -- [kulka] = CFrame zamkniety
for _, k in brzuch["10 odzwiernik"].kulki:GetChildren() do
	if k.Name == "zwieracz" then zwieracz[k] = k.CFrame end
end
local OS = Vector3.new(0, -352, 88) -- srodek otworu do jelit
local zapora = brzuch:WaitForChild("zapora do jelit")
if Dane.JELITA_OTWARTE then zapora:Destroy() end -- sciana na koncu korytarza za guma

-- Sciane rozwala tylko czerwone plucie, czyli ulepszenie za level w oczach (NosWalkaSerwer, atrybut TylkoCzerwone).
local function rozwalZapore(model)
	local srodek, kolor = zapora.Position, zapora.Color
	for _ = 1, 22 do -- kawalki leca w strone jelit
		local k = Instance.new("Part")
		k.Shape = Enum.PartType.Ball
		k.Size = Vector3.one * los:NextNumber(1.5, 4)
		k.Color, k.Material = kolor, zapora.Material
		k.Position = srodek + Vector3.new(los:NextNumber(-2, 2), los:NextNumber(-5, 6), los:NextNumber(-6, 6))
		k.CanCollide, k.CanQuery, k.CanTouch, k.CastShadow = false, false, false, false
		k.AssemblyLinearVelocity = Vector3.new(los:NextNumber(20, 55), los:NextNumber(5, 35), los:NextNumber(-20, 20))
		k.Parent = folder
		task.delay(1.5, k.Destroy, k)
	end
	local huk = Instance.new("Part")
	huk.Size, huk.Position, huk.Transparency = Vector3.one, srodek, 1
	huk.Anchored, huk.CanCollide, huk.CanQuery, huk.CanTouch = true, false, false, false
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.RollOffMaxDistance = "rbxasset://sounds/impact_explosion_03.mp3", 1, 160
	s.Parent = huk
	huk.Parent = folder
	s:Play()
	task.delay(4, huk.Destroy, huk)
	local znak = level:FindFirstChild("Znak do nosa")
	if znak then znak:Destroy() end
	model:Destroy()
	oglos(Dane.TEKST.Rozwalone)
end
-- Kazde trafienie odrywa kawalek: sciana robi sie ciensza, a w niej zostaje dziura z peknieciami.
local dziury = {} -- { czesc, obrot, y, z }
local tylSciany, grubosc = zapora.Position.X + zapora.Size.X / 2, zapora.Size.X
local function dodajDziure(rozmiar, y, z, obrot)
	local p = Instance.new("Part")
	p.Name = "dziura"
	p.Size, p.Color, p.Material = rozmiar, Color3.fromRGB(70, 12, 18), Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	if not obrot then p.Shape = Enum.PartType.Cylinder end
	table.insert(dziury, { czesc = p, obrot = obrot or CFrame.identity, y = y, z = z })
	return p
end
local function uszkodzZapore(model, czesc)
	local kat, od = los:NextNumber(0, 2 * math.pi), math.sqrt(los:NextNumber()) * 5.5
	local y, z = math.sin(kat) * od, math.cos(kat) * od
	local r = los:NextNumber(0.9, 1.7)
	dodajDziure(Vector3.new(0.3, r * 2, r * 2), y, z)
	local start = los:NextNumber(0, 2 * math.pi)
	for i = 1, 4 do -- pekniecia rozchodza sie od dziury, ale nie poza sciane
		local a = start + i * math.pi / 2 + los:NextNumber(-0.4, 0.4)
		local dl = math.min(los:NextNumber(2.5, 5), 8.3 - od)
		dodajDziure(Vector3.new(0.24, 0.28, dl), y + math.sin(a) * dl / 2, z + math.cos(a) * dl / 2, CFrame.Angles(-a, 0, 0))
	end
	local nowa = grubosc * (1 - czesc * 0.7)
	zapora.Size = Vector3.new(nowa, zapora.Size.Y, zapora.Size.Z)
	zapora.Position = Vector3.new(tylSciany - nowa / 2, zapora.Position.Y, zapora.Position.Z)
	local przod = tylSciany - nowa
	for _, d in dziury do
		d.czesc.CFrame = CFrame.new(przod, zapora.Position.Y + d.y, zapora.Position.Z + d.z) * d.obrot
		d.czesc.Parent = model
	end
	local znak = level:FindFirstChild("Znak do nosa")
	if znak then znak.Position = Vector3.new(przod - 0.4, znak.Position.Y, znak.Position.Z) end
	for _ = 1, 5 do -- odlamki leca w strone gracza
		local k = Instance.new("Part")
		k.Shape = Enum.PartType.Ball
		k.Size = Vector3.one * los:NextNumber(0.6, 1.8)
		k.Color, k.Material = zapora.Color, zapora.Material
		k.Position = Vector3.new(przod - 0.5, zapora.Position.Y + y, zapora.Position.Z + z)
		k.CanCollide, k.CanQuery, k.CanTouch, k.CastShadow = false, false, false, false
		k.AssemblyLinearVelocity = Vector3.new(-los:NextNumber(8, 24), los:NextNumber(8, 28), los:NextNumber(-14, 14))
		k.Parent = folder
		task.delay(1.2, k.Destroy, k)
	end
end
do
	if zapora.Parent then
		local model = Instance.new("Model")
		model.Name = "Sciana do jelit"
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		model:SetAttribute("TylkoCzerwone", true)
		model:SetAttribute("HP", Dane.ZAPORA_HP) -- pasek nad sciana rysuje BrzuchKlient
		local hum = Instance.new("Humanoid") -- dzieki niemu trafia ja przycisk ATTACK
		hum.EvaluateStateMachine, hum.RequiresNeck, hum.BreakJointsOnDeath = false, false, false
		hum.HealthDisplayType, hum.DisplayDistanceType = Enum.HumanoidHealthDisplayType.AlwaysOff, Enum.HumanoidDisplayDistanceType.None
		hum.MaxHealth, hum.Health = 1e6, 1e6 -- miecz i inne rzeczy nic jej nie robia, liczy sie tylko atrybut Czerwone
		hum.Parent = model
		zapora.Parent = model
		model.PrimaryPart = zapora
		model.Parent = brzuch
		local baza, zepsuta = zapora.Color, false
		hum.HealthChanged:Connect(function(hp)
			if hp < hum.MaxHealth then hum.Health = hum.MaxHealth end
		end)
		model:GetAttributeChangedSignal("Czerwone"):Connect(function() -- suma obrazen od czerwonego plucia
			if zepsuta then return end
			local czesc = model:GetAttribute("Czerwone") / Dane.ZAPORA_HP
			model:SetAttribute("HP", math.max(math.ceil(Dane.ZAPORA_HP * (1 - czesc)), 0))
			if czesc >= 1 then
				zepsuta = true
				return rozwalZapore(model)
			end
			zapora.Color = baza:Lerp(Color3.fromRGB(255, 30, 25), czesc) -- im slabsza, tym czerwiensza
			uszkodzZapore(model, czesc)
		end)
		local napisOd = 0
		model:GetAttributeChangedSignal("Slabe"):Connect(function() -- ktos pluje zielonym
			if os.clock() < napisOd then return end
			napisOd = os.clock() + 6
			for gracz, g in gracze do
				if not gracz:GetAttribute("PrzeszedlOczy") and (g.root.Position - zapora.Position).Magnitude < 60 then powiedz(gracz, Dane.TEKST.Zamkniete) end
			end
		end)
	end
end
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

-- Nagroda za brzuch: przemiana w wirusa z rogami i lepszy skrobak. Napisy ida po kolei.
local function nagrodz(gracz)
	local za = 0
	local function potem(tekst, ile)
		task.delay(za, function()
			if gracz.Parent then powiedz(gracz, tekst) end
		end)
		za += ile
	end
	if gracz:GetAttribute("PrzeszedlBrzuch") then
		potem(Dane.TEKST.Koniec, 3.5)
	else
		gracz:SetAttribute("PrzeszedlBrzuch", true) -- +15% HP (WirusPoNosie) i +15% obrazen (NosWalkaSerwer)
		potem(Dane.TEKST.Ulepszenie, Dane.TEKST.Ulepszenie[3])
	end
	if (gracz:GetAttribute("PoziomSkrobaka") or 1) < 2 then
		gracz:SetAttribute("PoziomSkrobaka", 2) -- skrobak daje i ulepsza KamienSerwer
		potem(Dane.TEKST.Skrobak, Dane.TEKST.Skrobak[3])
	end
	if zapora.Parent then potem(if gracz:GetAttribute("PrzeszedlOczy") then Dane.TEKST.Rozwal else Dane.TEKST.Zamkniete, 0) end
end

local function koniec()
	if faza == "koniec" then return end
	ustawFaze("koniec")
	table.clear(kaluze)
	koniecBurgerow()
	zakonczWydarzenie(os.clock())
	guma:SetAttribute("Pekla", true) -- klient pokazuje wybuch
	local stara = guma
	task.delay(0.4, stara.Destroy, stara)
	ustawZwieracz(true)
	wyczyscWrogow()
	local nagrodzeni = table.clone(gracze)
	for gracz in zginal do nagrodzeni[gracz] = true end -- kto akurat zginal, tez dostaje
	for gracz in nagrodzeni do nagrodz(gracz) end
end

-- kto przyszedl, gdy gumy juz nie bylo, dostaje nagrode zaraz za miejscem po gumie
local function sprawdzUlepszenie(gracz, root)
	if faza ~= "koniec" or root.Position.X < KORYTARZ or gracz:GetAttribute("PrzeszedlBrzuch") then return end
	nagrodz(gracz)
end

-- super kwas trafil w gume: maleje, zielenieje i splywa na podloge, potem droga jest wolna
local PODLOGA_GUMY = -357.6
local function rozpusc()
	if faza ~= "guma" or guma:GetAttribute("Topi") then return end
	local ta = guma
	ta:SetAttribute("Topi", true) -- klient pokazuje babelki
	oglos(Dane.TEKST.Topi)
	local info = TweenInfo.new(Dane.GUMA.Topi, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, c in ta:GetDescendants() do
		if c:IsA("BasePart") then
			TweenService:Create(c, info, {
				Size = c.Size * 0.12, Color = Dane.SUPER_KOLOR,
				Position = Vector3.new(c.Position.X, PODLOGA_GUMY, c.Position.Z),
			}):Play()
		end
	end
	task.delay(Dane.GUMA.Topi, function()
		if guma == ta then koniec() end
	end)
end

local function postawGume()
	if level:FindFirstChild("Guma") then level.Guma:Destroy() end
	guma = wzorGumy:Clone()
	guma:SetAttribute("SuperObrazenia", Dane.GUMA.HP) -- wystarczy raz
	local hum = guma:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = Dane.GUMA.HP
	hum.Health = Dane.GUMA.HP
	hum.HealthChanged:Connect(function(hp)
		if hp <= 0 and faza == "guma" then
			rozpusc()
		elseif hp < hum.MaxHealth and not guma:GetAttribute("Topi") then
			hum.Health = hum.MaxHealth -- miecz nic jej nie robi, liczy sie tylko super kwas (caly naraz)
		end
	end)
	-- przycisk widac tylko z super kwasem w buzi. Zwykle plucie w gume dziala tak samo (NosWalkaSerwer).
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText = "Wylej", "Pour the super stomach acid", "Gum"
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0.7, Dane.GUMA.Zasieg, false
	pr.Enabled = false
	pr.Triggered:Connect(function(gracz)
		local root = zywy(gracz)
		local cel = pr.Parent
		if not root or not cel or faza ~= "guma" or (gracz:GetAttribute("SuperKwas") or 0) < 1 then return end
		if (root.Position - cel.Position).Magnitude > Dane.GUMA.Zasieg + 6 then return end
		gracz:SetAttribute("SuperKwas", 0)
		rzuc("kwas", root.Position, cel.Position, 0.6, 6, function() hum.Health = 0 end)
	end)
	pr.Parent = guma.PrimaryPart
	guma.Parent = level
end

----------------------------------------------------------------- kwas w buzi

local SUPER = 0 -- "numer" super kwasu
local buzia = {} -- [gracz] = { nr, model, root }. Po smierci kwas zostaje i wraca do buzi nowej postaci.
local kaluzyModele = level:WaitForChild("Kaluze")
local wrzenieDo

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

local function potrzebny(nr)
	return faza == "gra" and math.ceil(nr / Dane.NA_RUNDE) == runda and not stan:GetAttribute("S" .. nr)
end

local function oproznij(gracz) -- buzia pusta; zwraca numer kwasu
	local b = buzia[gracz]
	if not b then return nil end
	buzia[gracz] = nil
	b.model:Destroy()
	gracz:SetAttribute("NiesieSkladnik", nil)
	if b.nr == SUPER then gracz:SetAttribute("SuperKwas", nil) end
	return b.nr
end

-- kwas w buzi, wypchane policzki i kapanie. Modele BuziaBrazowa i BuziaZielona robi LevelBudowa2.
local function napelnijBuzie(gracz, postac, root, nr)
	local kolor = if nr == SUPER then Dane.SUPER_KOLOR else Dane.KWASY[nr].kolor
	local rogaty = gracz:GetAttribute("PrzeszedlBrzuch") -- wirus z rogami ma buzie jak brazowy, tylko inny kolor skory
	local model = wzory[if rogaty or gracz:GetAttribute("PrzeszedlNos") then "BuziaBrazowa" else "BuziaZielona"]:Clone()
	model.Name = "KwasWBuzi"
	if rogaty then
		for _, c in model:GetChildren() do
			if c:IsA("BasePart") and c.Name == "policzek" then c.Color = Color3.fromRGB(96, 30, 22) end
		end
	end
	local kapie
	for _, c in model:GetChildren() do
		if c.Name == "plyn" then
			c.Color = kolor
			kapie = c -- ostatnia kropla na brodzie
		end
		local spoina = Instance.new("Weld")
		spoina.Part0, spoina.Part1, spoina.C0 = root, c, c.CFrame
		spoina.Parent = c
		c.Anchored = false
	end
	local krople = Instance.new("ParticleEmitter")
	krople.Color = ColorSequence.new(kolor)
	krople.Size = NumberSequence.new(0.13, 0.08)
	krople.Lifetime = NumberRange.new(0.5)
	krople.Rate = 2
	krople.Speed = NumberRange.new(0)
	krople.Acceleration = Vector3.new(0, -25, 0)
	krople.LightEmission = 0
	krople.Parent = kapie
	model.Parent = postac
	buzia[gracz] = { nr = nr, model = model, root = root }
end

local wLocie = {} -- [nr kwasu] = true: ktos go wlasnie wyplul i leci do jeziora
local kolorKaluzy = {} -- [nr kaluzy] = nr kwasu
local przyciski = {}
local function wezDoBuzi(gracz, k)
	local root, _, postac = zywy(gracz)
	local nr = kolorKaluzy[k]
	if not root or not gracze[gracz] or not nr or not potrzebny(nr) then return end
	if buzia[gracz] then return powiedz(gracz, Dane.TEKST.Buzia) end
	if wLocie[nr] then return end
	for _, b in buzia do
		if b.nr == nr then return powiedz(gracz, Dane.TEKST.Kolega) end
	end
	napelnijBuzie(gracz, postac, root, nr)
	gracz:SetAttribute("NiesieSkladnik", nr)
end
for k in Dane.KALUZE do
	local model = kaluzyModele:WaitForChild(("%02d"):format(k))
	przyciski[k] = przycisk(model.PrimaryPart, "Wez", "Take in your mouth", "Acid", 0.7, 9)
	przyciski[k].Triggered:Connect(function(gracz) wezDoBuzi(gracz, k) end)
end

-- widac tylko kaluze z kwasami, ktorych brakuje w obecnym przepisie. Reszta czeka niewidoczna.
local WSIAKANIE = TweenInfo.new(1.2)
local widoczna = {} -- [nr kaluzy] = true/false
local function odswiezKaluze()
	for k, pr in przyciski do
		local nr = kolorKaluzy[k]
		local tak = nr ~= nil and potrzebny(nr)
		pr.Enabled = tak
		if widoczna[k] == tak then continue end
		widoczna[k] = tak
		for _, c in kaluzyModele[("%02d"):format(k)]:GetChildren() do
			if c:IsA("BasePart") and c.Name ~= "garb" then -- garby stoja zawsze, wiec nie zdradzaja, gdzie jest kwas
				TweenService:Create(c, WSIAKANIE, { Transparency = if tak then 0 else 1 }):Play()
			end
		end
	end
end
-- kazdy kolor rundy dostaje kaluze w roznych pokojach, zeby zaden nie byl tylko w jednym trudnym miejscu
local W_POKOJU = 5
local function losujKaluze()
	table.clear(kolorKaluzy)
	local pokoje = {}
	for i = 1, #Dane.KALUZE / W_POKOJU do pokoje[i] = i end
	for nr = (runda - 1) * Dane.NA_RUNDE + 1, runda * Dane.NA_RUNDE do
		los:Shuffle(pokoje)
		for i = 1, Dane.NA_KOLOR do
			local k
			repeat k = (pokoje[i] - 1) * W_POKOJU + los:NextInteger(1, W_POKOJU) until not kolorKaluzy[k]
			kolorKaluzy[k] = nr
			przyciski[k].ObjectText = Dane.KWASY[nr].nazwa
			for _, c in kaluzyModele[("%02d"):format(k)]:GetChildren() do
				if c.Name == "plyn" then c.Color = Dane.KWASY[nr].kolor
				elseif c.Name == "babel" then c.Color = Dane.KWASY[nr].kolor:Lerp(Color3.new(1, 1, 1), 0.45) end
			end
		end
	end
	for k in Dane.KALUZE do stan:SetAttribute("K" .. k, kolorKaluzy[k] or 0) end
end
local function podpowiedzZa() stan:SetAttribute("PodpowiedzOd", workspace:GetServerTimeNow() + Dane.PODPOWIEDZ) end

local function zacznijRunde(nowa)
	runda = nowa
	stan:SetAttribute("Runda", nowa)
	ustawFaze("gra")
	podpowiedzZa()
	losujKaluze()
	odswiezKaluze()
end

local function superKwas()
	ustawFaze("guma")
	odswiezKaluze()
	wyczyscWrogow() -- zostaly po wrzeniu
	kwas.Material = Enum.Material.Neon
	TweenService:Create(kwas, TweenInfo.new(1), { Color = Dane.SUPER_KOLOR }):Play()
	oglos(Dane.TEKST.Gotowe)
	nastepneWydarzenie = os.clock() + 40
end

local function zacznijWrzenie()
	local cfg, teraz = Dane.WRZENIE, os.clock()
	local trwa = math.min(cfg.Trwa + cfg.NaGracza * math.max(ileGraczy() - 1, 0), cfg.Najwyzej)
	ustawFaze("wrzenie")
	for gracz in table.clone(buzia) do oproznij(gracz) end
	odswiezKaluze()
	nowaGrupa(teraz)
	tempoDo, nastepnyWrog = 0, 0 -- roj sie konczy, zaczynaja sie wirusy wrzenia
	wrzenieDo = teraz + trwa
	stan:SetAttribute("WrzenieDo", workspace:GetServerTimeNow() + trwa)
	oglos(Dane.TEKST.Wrzenie)
end
local function koniecWrzenia()
	wrzenieDo = nil
	stan:SetAttribute("WrzenieDo", nil)
	koniecBurgerow()
	if runda >= Dane.RUNDY then return superKwas() end
	zacznijRunde(runda + 1)
	oglos({ Dane.TEKST.Runda[1]:format(runda, Dane.RUNDY), Dane.TEKST.Runda[2] })
	nastepneWydarzenie = os.clock() + 25
end

local function wlej(nr)
	wLocie[nr] = nil
	if not potrzebny(nr) then return end
	stan:SetAttribute("S" .. nr, true)
	TweenService:Create(kwas, TweenInfo.new(1.5), { Color = Dane.KWASY[nr].kolor }):Play()
	podpowiedzZa()
	odswiezKaluze()
	local brak = 0
	for i in Dane.KWASY do
		if potrzebny(i) then brak += 1 end
	end
	if brak == 0 then return zacznijWrzenie() end
	if runda == Dane.BURGERY.Runda and brak == Dane.NA_RUNDE - 1 then return zacznijBurgery(os.clock()) end
	oglos({ string.upper(Dane.KWASY[nr].nazwa) .. " ADDED!", if brak == 1 then "One more for this recipe" else brak .. " more for this recipe" })
end

local function blisko(gracz)
	local root, hum = zywy(gracz)
	if not root or (root.Position - Dane.JEZIORO).Magnitude > Dane.JEZIORO_R + 6 then return nil end
	return root, hum
end
local function wypluj(gracz)
	local root, hum = blisko(gracz)
	if not root or not buzia[gracz] or buzia[gracz].nr == SUPER then return end -- super kwas jest na gume
	local nr = oproznij(gracz)
	hum.Health = hum.MaxHealth -- nagroda za doniesienie
	local doSrodka = (Dane.JEZIORO - root.Position) * PLASKO
	local cel = if doSrodka.Magnitude > 14 then root.Position * PLASKO + doSrodka.Unit * math.max(14, doSrodka.Magnitude - 22) else Dane.JEZIORO * PLASKO
	pokaz("Wypluj", root.Position, cel + Vector3.new(0, kwas.Position.Y, 0), nr)
	wLocie[nr] = true
	task.delay(0.9, wlej, nr)
end

local jezioro = Instance.new("Part")
jezioro.Name = "Jezioro"
jezioro.Size, jezioro.Position = Vector3.one, Dane.JEZIORO
jezioro.Transparency, jezioro.Anchored = 1, true
jezioro.CanCollide, jezioro.CanTouch, jezioro.CanQuery = false, false, false
jezioro.Parent = level
-- klient pokazuje ten przycisk tylko temu, kto ma pelna buzie, a drugi tylko, gdy super kwas jest gotowy
przycisk(jezioro, "Wlej", "Spit out", "Acid lake", 0.4, Dane.JEZIORO_R).Triggered:Connect(wypluj)
przycisk(jezioro, "Nabierz", "Take a mouthful", "Super stomach acid", 0.8, Dane.JEZIORO_R).Triggered:Connect(function(gracz)
	if faza ~= "guma" or guma:GetAttribute("Topi") or buzia[gracz] or not blisko(gracz) then return end
	local root, _, postac = zywy(gracz)
	napelnijBuzie(gracz, postac, root, SUPER)
	gracz:SetAttribute("SuperKwas", Dane.LADUNKI) -- zuzywa go przycisk przy gumie albo NosWalkaSerwer, wtedy sprawdzGraczy oproznia buzie
end)
-- zwykly przycisk plucia przy jeziorze tez wypluwa kwas z buzi
ReplicatedStorage:WaitForChild("NosPlucie").OnServerEvent:Connect(wypluj)

----------------------------------------------------------------- start, reset, petla

local function reset()
	for gracz in table.clone(buzia) do oproznij(gracz) end
	wyczyscWrogow()
	usunPotki()
	table.clear(kaluze)
	table.clear(powitani)
	koniecBurgerow()
	nowaGrupa(os.clock())
	nastepneWydarzenie = math.huge -- odlicza sie od wejscia pierwszego gracza
	wrzenieDo = nil
	stan:SetAttribute("WrzenieDo", nil)
	for nr in Dane.KWASY do stan:SetAttribute("S" .. nr, false) end
	for _, gracz in Players:GetPlayers() do gracz:SetAttribute("SuperKwas", nil) end
	kwas.Color, kwas.Material = kwasKolor, kwasMaterial
	ustawZwieracz(false)
	postawGume()
	zacznijRunde(1)
end
reset()

local pustoOd
-- Guma nie odrasta sama. Level zaczyna sie od nowa tylko dla gracza, ktory jeszcze jej nie rozpuscil i wchodzi do pustego brzucha.
local function maZaSoba(gracz) return (gracz:GetAttribute("PoziomSkrobaka") or 1) >= 2 end
local function wszyscyMaja()
	for _, gracz in Players:GetPlayers() do
		if not maZaSoba(gracz) then return false end
	end
	return #Players:GetPlayers() > 0
end
local POWROT = 15
local function sprawdzGraczy(teraz)
	for _, gracz in Players:GetPlayers() do
		local root, hum, postac = zywy(gracz)
		local pelna = buzia[gracz]
		if pelna and pelna.nr == SUPER and (faza ~= "guma" or (gracz:GetAttribute("SuperKwas") or 0) < 1) then oproznij(gracz) end
		local pokoj = root and Pluca.brzuch(root.Position)
		local g = gracze[gracz]
		if not pokoj then
			if g and not root then zginal[gracz] = { kiedy = teraz, pokoj = g.pokoj } end
			gracze[gracz] = nil
			local z = zginal[gracz]
			if z and gracz:GetAttribute("OdrodzenieDo") then z.kiedy = teraz end -- moze sie jeszcze odrodzic za Robuxy
			if not z then
				oproznij(gracz) -- wyszedl z brzucha
			elseif teraz - z.kiedy > POWROT then
				zginal[gracz] = nil
			elseif root and teraz - z.kiedy > 8 and not gracz:GetAttribute("PlucoWraca") then
				-- PlucaSerwer odstawia po smierci do tego samego pokoju. Gdyby sie nie udalo, robimy to tutaj.
				postac:PivotTo(CFrame.new(Pluca.BRZUCH[z.pokoj].odrodzenie))
			end
			continue
		end
		if not g or g.root ~= root then
			if faza == "koniec" and not next(gracze) and not next(zginal) and not maZaSoba(gracz) then reset() end
			zginal[gracz] = nil
			for model, w in table.clone(wrogowie) do -- nikt nie czeka przy odrodzeniu
				if (w.poz - root.Position).Magnitude < 40 and ileGraczy() == 0 then peknij(model) end
			end
			local b = buzia[gracz]
			if b and b.root ~= root then
				b.model:Destroy()
				napelnijBuzie(gracz, postac, root, b.nr)
			end
			g = { root = root, hum = hum, spokojDo = teraz + Dane.WROGOWIE.Spokoj }
			gracze[gracz] = g
			if not powitani[gracz] and (faza == "gra" or faza == "wrzenie") then
				powitani[gracz] = true
				if nastepneWydarzenie == math.huge then
					nastepneWydarzenie = teraz + 25
					podpowiedzZa()
				end
				task.delay(4, function() -- najpierw nazwa obszaru z ObszaryKlient
					if gracze[gracz] then powiedz(gracz, Dane.TEKST.Start) end
				end)
				task.delay(8.5, function()
					if gracze[gracz] then powiedz(gracz, Dane.TEKST.Start2) end
				end)
			end
		end
		g.pokoj = pokoj
		sprawdzUlepszenie(gracz, root)
	end
	if faza ~= "koniec" and wszyscyMaja() then koniec() end -- np. po SKIP THIS LEVEL: guma tez ma zniknac
	if next(gracze) then
		pustoOd = nil
		return
	end
	pustoOd = pustoOd or teraz
	if teraz - pustoOd > 2 and next(wrogowie) then wyczyscWrogow() end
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
	oproznij(gracz)
	gracze[gracz], powitani[gracz], nietykalnyDo[gracz], zginal[gracz] = nil, nil, nil, nil
end)

-- SKIP ROOM / PHASE z panelu tworcy (TeleportSerwer): koniec rundy, potem koniec wrzenia, na koncu guma.
local pomin = Instance.new("BindableFunction")
pomin.Name = "PominBrzuch"
pomin.OnInvoke = function()
	if faza == "koniec" then return false end
	if faza == "guma" then
		koniec()
	elseif faza == "wrzenie" then
		koniecWrzenia()
	else
		for gracz in table.clone(buzia) do oproznij(gracz) end
		for nr in Dane.KWASY do wlej(nr) end
	end
	return true
end
pomin.Parent = ServerStorage

local zapas, sprawdzOd, jedzenieOd = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.1
		sprawdzGraczy(teraz)
		if faza == "wrzenie" and wrzenieDo and teraz > wrzenieDo then koniecWrzenia() end
		wypuszczaj(teraz)
		pilnujKaluz(teraz)
		pilnujBurgerow(teraz)
		pilnujWydarzen(teraz)
		pilnujPotek(teraz)
		if teraz >= jedzenieOd then
			jedzenieOd = teraz + Dane.JEDZENIE.Co
			if faza ~= "koniec" and not burgeryDo and not wydarzenie then
				for _, g in gracze do
					if teraz >= g.spokojDo then zrzucJedzenie(g) end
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
