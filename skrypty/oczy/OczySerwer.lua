-- ServerScriptService.OczySerwer (Script)
-- Level w oczach "Make them see things": czopki, wrogowie, misje, wydarzenia, straszenie, lzy, nagroda i odrodzenie.
-- Liczby i teksty: ReplicatedStorage.OczyLevelDane. Wyglad i napisy: OczyKlient.
-- Fazy: kolory 1 -> sygnal -> kolory 2 -> krople -> kolory 3 -> straznik -> strasz -> lzy -> koniec.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("OczyLevelDane"))
local Oczy = require(ReplicatedStorage:WaitForChild("OczyDane"))
local Nos = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Ruch = require(ServerScriptService:WaitForChild("BakterieRuch"))
-- atrybuty dla klienta: Faza, Etap (skradzione kolory + 1), Wyrwane, C1-C5 (gdzie stoja czopki), PodpowiedzOd, Mrugniecie, LzyOd,
-- KropleDo i FalaDo (czas serwera), Strach (0-1, jak duzy jest cien), Sygnaly (ile przeniesiono), SzefHP, SzefMax. Atrybut gracza NiesieObraz: z ktorego oka niesie obraz (1 albo 2).
local stan = ReplicatedStorage:WaitForChild("OczyStan")
local zdarzenie = ReplicatedStorage:WaitForChild("OczyZdarzenie")
local napisy = ReplicatedStorage:WaitForChild("PlucaZdarzenie") -- duzy napis na ekranie rysuje PlucaKlient
local wzorCzopka = ReplicatedStorage:WaitForChild("OczyWzory"):WaitForChild("Czopek")
local oczy = workspace:WaitForChild("Oczy")
local level = workspace:WaitForChild("OczyLevel")
local PLASKO = Vector3.new(1, 0, 1)
local los = Random.new()

local folder = Instance.new("Folder")
folder.Name = "OczyWrogowie"
folder.Parent = workspace

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { oczy }
sciany.RespectCanCollide = true

local faza, etap = "kolory", 1
local function ustawFaze(nowa)
	faza = nowa
	stan:SetAttribute("Faza", nowa)
end
local function serwer() return workspace:GetServerTimeNow() end

----------------------------------------------------------------- gracze

local gracze = {} -- [gracz] = { root, hum, spokojDo }, tylko zywi w oczach
local powitani = {}
local zginal = {} -- [gracz] = true: zginal w oczach i ma tu wrocic

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return root, hum, postac end
	return nil
end
local function niewidzialny(g) -- Invisibility z panelu admina: wrogowie wychodza jak zawsze, ale nie widza tego gracza
	return g.root.Parent ~= nil and g.root.Parent:GetAttribute("AdminInvisible") == true
end
local function powiedz(gracz, tekst) napisy:FireClient(gracz, "Napis", tekst[1], tekst[2], tekst[3]) end
local function oglos(tekst)
	for gracz in gracze do powiedz(gracz, tekst) end
end
local function przenies(gracz, cel)
	local root, _, postac = zywy(gracz)
	if not root then return end
	postac:PivotTo(CFrame.new(cel) * postac:GetPivot().Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
end

----------------------------------------------------------------- krople: kolko na podlodze ostrzega, potem spada kropla

-- K: { Czas, R, Boli, Rozrzut, kolor }. celnie: tam, gdzie gracz bedzie, inaczej losowo kolo niego.
local function kropla(g, celnie, K, spadla)
	local start = g.root.Position + Vector3.new(0, 1, 0)
	local d
	if celnie then
		local v = g.root.AssemblyLinearVelocity * PLASKO
		d = (if v.Magnitude > 24 then v.Unit * 24 else v) * K.Czas
	else
		local kat = los:NextNumber(0, 2 * math.pi)
		d = Vector3.new(math.cos(kat), 0, math.sin(kat)) * math.sqrt(los:NextNumber()) * K.Rozrzut
	end
	if d.Magnitude > 0.5 then
		local sciana = workspace:Raycast(start, d.Unit * (d.Magnitude + 2), sciany)
		if sciana then d = d.Unit * math.max(sciana.Distance - 2, 0) end
	end
	local punkt = Vector3.new(start.X + d.X, Oczy.PODLOGA, start.Z + d.Z)
	for gracz in gracze do zdarzenie:FireClient(gracz, K.Rodzaj or "Kropla", punkt, K.Czas, K.R, K.kolor) end
	task.delay(K.Czas, function()
		local teraz = os.clock()
		for _, gg in gracze do
			if K == Dane.STRAZNIK.Plama and niewidzialny(gg) then continue end -- plamy robi straznik
			local od = gg.root.Position - punkt
			if (od * PLASKO).Magnitude < K.R + 0.8 and od.Y < 9 and teraz > (gg.nietykalnyDo or 0) then
				gg.nietykalnyDo = teraz + 1.2
				gg.hum:TakeDamage(K.Boli)
			end
		end
		if spadla then spadla(punkt) end
	end)
end

----------------------------------------------------------------- wrogowie

local szef -- model straznika
local poSmierciSzefa -- nizej
local wrogowie = {} -- [model] = dane
local WYJSCIE = 0.6 -- tyle sekund wrog wychodzi z podlogi
local BOKI = {}
for i = 1, 8 do BOKI[i] = Vector3.new(math.cos(i * math.pi / 4), 0, math.sin(i * math.pi / 4)) end

local function peknij(model)
	if not wrogowie[model] then return end
	wrogowie[model] = nil
	model:SetAttribute("Martwy", true) -- klient pokazuje pekniecie
	task.delay(0.3, model.Destroy, model)
	if model == szef then
		szef = nil
		poSmierciSzefa()
	end
end
local function wyczyscWrogow() -- straznik zostaje
	for model in table.clone(wrogowie) do
		if model ~= szef then peknij(model) end
	end
end

-- jak w nosie i brzuchu: niewidzialna kula z HP, a wyglad (tag NosWirus) dorysowuje NosWalkaKlient
local function stworz(rodzaj, ziemia, teraz, inne)
	local cfg = table.clone(inne or Dane.WIRUSY[rodzaj])
	local r = cfg.Srednica / 2
	local model = Instance.new("Model")
	model.Name = cfg.nazwa
	-- zawsze u kazdego gracza: inaczej klient, ktory byl daleko, nie doczeka sie czesci i bakteria jest niewidzialna
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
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
		model = model, root = root, cfg = cfg, r = r, bieg = cfg.Predkosc,
		poz = root.Position, zPoz = root.Position, naPoz = ziemia + Vector3.new(0, r + 0.2, 0),
		strona = if los:NextNumber() < 0.5 then 1 else -1,
		start = teraz, nastepny = teraz + WYJSCIE + 0.5, sprawdz = teraz + 5, bylo = root.Position,
	}
	CollectionService:AddTag(model, "NosWirus")
	model.Parent = folder
	return model
end

-- Ruch.krok patrzy tylko przed siebie, wiec bokiem bakteria wchodzilaby w sciane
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
	local cel, celGracz, dystans, doNiewidzialnego, odKogo = nil, nil, math.huge, math.huge, nil
	for gracz, g in gracze do
		local d = (g.root.Position - w.poz).Magnitude
		if niewidzialny(g) then
			if d < doNiewidzialnego then doNiewidzialnego, odKogo = d, g.root.Position end
		elseif d < dystans then
			cel, celGracz, dystans = g, gracz, d
		end
	end
	-- obok jest tylko niewidzialny: krazy, a straznik nie wychodzi ze swojego oka
	if not cel or (w.model ~= szef and dystans > Dane.WROGOWIE.Zgubiony and doNiewidzialnego <= Dane.WROGOWIE.Zgubiony) then
		w.zamachDo, w.cfg.Predkosc = nil, w.bieg
		w.sprawdz, w.bylo = teraz + 5, w.poz
		if odKogo then
			Ruch.krazy(w, odKogo, dt, teraz, sciany, los, function(p)
				local S = Dane.STRAZNIK
				return Oczy.wOczach(p) and (w.model ~= szef or ((p - S.Miejsce) * PLASKO).Magnitude < S.Promien)
			end, wrogowie)
			odScian(w)
			w.root.Position = w.poz
		end
		return
	end
	Ruch.dosc(w)
	local celPoz = cel.root.Position
	if w.model == szef then
		local S = Dane.STRAZNIK
		if ((celPoz - S.Miejsce) * PLASKO).Magnitude > S.Promien + 14 then return end -- czeka w swoim oku
		if teraz >= (w.strzelOd or w.start + 3) then -- patrzy na podloge i to miejsce wybucha
			w.strzelOd = teraz + S.Strzela
			for i = 1, S.Strzaly do kropla(cel, i == 1, S.Plama) end
		end
	end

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
		if (celPoz - w.poz).Magnitude <= w.cfg.Zasieg then
			cel.hum:TakeDamage(w.cfg.Obrazenia)
			if w.cfg.Rozmazuje then zdarzenie:FireClient(celGracz, "Rozmaz", w.cfg.Rozmazuje) end
		end
		return
	end
	-- zgubiony albo zaklinowany znika, nastepny wyjdzie blizej gracza
	if w.model ~= szef and dystans > Dane.WROGOWIE.Zgubiony then return peknij(w.model) end
	if w.model ~= szef and teraz >= w.sprawdz then
		if dystans > w.cfg.Zasieg + 2 and (w.poz - w.bylo).Magnitude < 3 then return peknij(w.model) end
		w.sprawdz, w.bylo = teraz + 5, w.poz
	end
	if dystans <= w.cfg.Zasieg and not workspace:Raycast(w.poz, celPoz - w.poz, sciany) then
		if teraz >= w.nastepny then
			w.zamachDo = teraz + Nos.ZAMACH
			w.model:SetAttribute("Zamach", serwer())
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
	if w.model == szef then -- nie wychodzi z oka
		local S = Dane.STRAZNIK
		local od = (w.poz - S.Miejsce) * PLASKO
		if od.Magnitude > S.Promien then w.poz -= od.Unit * (od.Magnitude - S.Promien) end
	end
	w.root.Position = w.poz
end

local WALCZA = { kolory = true, sygnal = true, krople = true, straznik = true, strasz = true }
local kolejny, nastepnyWrog = 0, 0
local function wypuszczaj(teraz)
	local W = Dane.WROGOWIE
	if not WALCZA[faza] or teraz < nastepnyWrog then return end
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
	local ile = 0
	for model in wrogowie do
		if model ~= szef then ile += 1 end
	end
	local naraz = if faza == "straznik" then Dane.STRAZNIK.Naraz else W.Naraz[etap]
	if ile >= naraz + W.NaGracza * (ilu - 1) then
		nastepnyWrog = teraz + W.Co / 2 -- po zabiciu chwila oddechu
		return
	end
	local rodzaj = W.Kolejnosc[kolejny % #W.Kolejnosc + 1]
	local srednica = Dane.WIRUSY[rodzaj].Srednica
	local ziemia = Ruch.miejsce(cele[los:NextInteger(1, #cele)].root.Position, srednica, W.Od, W.Do, sciany, los, function(p)
		if not Oczy.wOczach(p) then return false end
		for _, bok in BOKI do -- cala musi sie zmiescic
			if workspace:Raycast(p + Vector3.new(0, srednica / 2, 0), bok * (srednica / 2 + 1), sciany) then return false end
		end
		return true
	end)
	if not ziemia then return end -- ciasno: nastepna proba za chwile
	stworz(rodzaj, ziemia, teraz)
	kolejny += 1
	nastepnyWrog = teraz + W.Co
end

----------------------------------------------------------------- czopki

local czopki = {} -- [nr] = model
local wyrwane = 0
local straszenieOd -- os.clock, od kiedy mozna straszyc
local czekaWydarzenie, wydarzenieOd = nil, 0 -- odpowiedz oka na skradziony czopek (pilnujWydarzen)

local function podpowiedzZa() stan:SetAttribute("PodpowiedzOd", serwer() + Dane.PODPOWIEDZ) end
local function usunCzopki()
	for nr, model in table.clone(czopki) do
		czopki[nr] = nil
		model:Destroy()
	end
	for nr = 1, Dane.NAJWIECEJ_CZOPKOW do stan:SetAttribute("C" .. nr, nil) end
end
local function ustawSwiatlo(widac)
	for i = 1, 2 do
		level["swiatlo " .. i].Transparency = if widac then 0.25 else 1
		level["smuga " .. i].Transparency = if widac then 0.82 else 1
	end
end

local koniecEtapu -- nizej
local function wyrwij(nr, gracz)
	local model = czopki[nr]
	if not model or faza ~= "kolory" then return end
	czopki[nr] = nil
	stan:SetAttribute("C" .. nr, nil)
	wyrwane += 1
	stan:SetAttribute("Wyrwane", wyrwane)
	podpowiedzZa()
	local srodek = model:GetPivot().Position
	for g in gracze do zdarzenie:FireClient(g, "Wyrwany", srodek, Dane.KOLORY[etap].kolor) end
	for _, c in model:GetDescendants() do
		if c:IsA("BasePart") then
			TweenService:Create(c, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
				Position = srodek + Vector3.new(0, 9, 0) + (c.Position - srodek) * 0.1, Size = c.Size * 0.1,
			}):Play()
		elseif c:IsA("ProximityPrompt") then
			c:Destroy()
		end
	end
	task.delay(0.7, model.Destroy, model)
	local _, hum = nil, nil
	if gracz then _, hum = zywy(gracz) end
	if hum then hum.Health = math.min(hum.Health + Dane.LECZY, hum.MaxHealth) end
	local K, brak = Dane.KOLORY[etap], Dane.KOLORY[etap].ile - wyrwane
	if brak > 0 then
		local T = Dane.TEKST.Jeden
		oglos({ T[1]:format(K.nazwa), T[2]:format(brak) })
		czekaWydarzenie = Dane.WYDARZENIA.Kolejnosc[wyrwane]
		wydarzenieOd = math.max(wydarzenieOd, os.clock() + Dane.WYDARZENIA.Po)
	else
		koniecEtapu()
	end
end

local function postawCzopek(nr, miejsce, kolor)
	local model = wzorCzopka:Clone()
	for _, c in model:GetDescendants() do
		if c.Name == "kolor" then c.Color = kolor elseif c:IsA("PointLight") then c.Color = kolor end
	end
	model:PivotTo(CFrame.new(miejsce + Vector3.new(0, 0.6, 0)))
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText = "Wyrwij", "Rip out", Dane.KOLORY[etap].nazwa:sub(1, 1) .. Dane.KOLORY[etap].nazwa:sub(2):lower() .. " cone"
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 1.2, 11, false
	pr.Triggered:Connect(function(gracz)
		local root = zywy(gracz)
		if not root or not gracze[gracz] or (root.Position - miejsce).Magnitude > 20 then return end
		wyrwij(nr, gracz)
	end)
	pr.Parent = model.PrimaryPart
	czopki[nr] = model
	stan:SetAttribute("C" .. nr, miejsce)
	model.Parent = level -- level jest Persistent, wiec czopek od razu maja wszyscy
end

local function zacznijEtap(nowy)
	etap = nowy
	wyrwane = 0
	usunCzopki()
	stan:SetAttribute("Etap", nowy)
	stan:SetAttribute("Wyrwane", 0)
	ustawFaze("kolory")
	podpowiedzZa()
	-- pol z prawej strony i pol z lewej, kazdy w innym pokoju
	local strony = { {}, {} }
	for _, p in Oczy.POKOJE do
		if not Dane.BEZ_CZOPKOW[p.id] then table.insert(strony[if p.w > 0 or (p.w == 0 and los:NextNumber() < 0.5) then 1 else 2], p) end
	end
	los:Shuffle(strony[1])
	los:Shuffle(strony[2])
	for nr = 1, Dane.KOLORY[nowy].ile do
		local pokoj = table.remove(strony[nr % 2 + 1])
		postawCzopek(nr, Dane.miejsca(pokoj)[los:NextInteger(1, 4)], Dane.KOLORY[nowy].kolor)
	end
end

local function napisEtapu()
	local K, T = Dane.KOLORY[etap], Dane.TEKST.Etap
	return { T[1]:format(K.nazwa), T[2]:format(K.ile, K.nazwa:lower()), 4 }
end

local function zacznijStraszenie()
	usunCzopki()
	ustawFaze("strasz")
	podpowiedzZa()
	ustawSwiatlo(true)
	straszenieOd = os.clock() + 3
	stan:SetAttribute("Strach", 0)
	oglos(Dane.TEKST.Strasz)
end

local function poMisji()
	if etap >= #Dane.KOLORY then return zacznijStraszenie() end
	zacznijEtap(etap + 1)
	oglos(napisEtapu()) -- czeka, az zniknie poprzedni napis
end

----------------------------------------------------------------- misja 1: zamiana obrazow

local obrazy = {} -- modele zrodel i gniazd
local niesie = {} -- [gracz] = { oko, kula, postac }
local przeniesione = 0

local function odloz(gracz)
	local n = niesie[gracz]
	if not n then return end
	niesie[gracz] = nil
	n.kula:Destroy()
	gracz:SetAttribute("NiesieObraz", nil)
end
local function ozdoba(ksztalt, rozmiar, cf, kolor, material)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Material = ksztalt, rozmiar, cf, kolor, material
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	return p
end
local function usunSygnal()
	for _, m in obrazy do m:Destroy() end
	table.clear(obrazy)
	for gracz in table.clone(niesie) do odloz(gracz) end
end
local function koniecSygnalu()
	if faza ~= "sygnal" then return end
	usunSygnal()
	oglos(Dane.TEKST.SygnalKoniec)
	poMisji()
end
local function wezObraz(gracz, oko)
	local root, _, postac = zywy(gracz)
	if not root or not gracze[gracz] or faza ~= "sygnal" then return end
	if niesie[gracz] then return powiedz(gracz, Dane.TEKST.SygnalPelne) end
	local kula = ozdoba(Enum.PartType.Ball, Vector3.one * 2.2, root.CFrame * CFrame.new(0, 3.4, 0), Dane.SYGNAL.Kolory[oko], Enum.Material.Neon)
	kula.Name, kula.Massless, kula.Anchored = "Obraz", true, false
	local spoina = Instance.new("Weld")
	spoina.Part0, spoina.Part1, spoina.C0 = root, kula, CFrame.new(0, 3.4, 0)
	spoina.Parent = kula
	kula.Parent = postac
	niesie[gracz] = { oko = oko, kula = kula, postac = postac }
	gracz:SetAttribute("NiesieObraz", oko)
end
-- oko sie obraca i wszyscy zjezdzaja raz w jedna, raz w druga strone
local function zatocz(razy, sila)
	local S = Dane.WYDARZENIA.spojrzenie
	local kat, strona = los:NextNumber(0, 2 * math.pi), 1
	local bok = Vector3.new(math.cos(kat), 0, math.sin(kat))
	local start = faza
	task.spawn(function()
		for _ = 1, razy do
			if faza ~= start then return end
			strona = -strona
			for gracz in gracze do zdarzenie:FireClient(gracz, "Spojrz", bok * strona * (sila or S.Sila), S.Trwa) end
			task.wait(S.Co)
		end
	end)
end
local function wlozObraz(gracz, oko)
	local n = niesie[gracz]
	if not n or not gracze[gracz] or faza ~= "sygnal" then return end
	if n.oko == oko then return powiedz(gracz, Dane.TEKST.SygnalZle) end
	odloz(gracz)
	przeniesione += 1
	stan:SetAttribute("Sygnaly", przeniesione)
	podpowiedzZa()
	local _, hum = zywy(gracz)
	if hum then hum.Health = math.min(hum.Health + Dane.LECZY, hum.MaxHealth) end
	for g in gracze do zdarzenie:FireClient(g, "Wyrwany", Dane.SYGNAL.Gniazda[oko], Dane.SYGNAL.Kolory[3 - oko]) end
	if przeniesione >= Dane.SYGNAL.Ile then return koniecSygnalu() end
	local T = Dane.TEKST.SygnalJeden
	oglos({ T[1], T[2]:format(Dane.SYGNAL.Ile - przeniesione) })
	zatocz(2) -- czlowiekowi kreci sie w glowie
end
local function stanowisko(nazwa, punkt, kolor, akcja, obiekt, funkcja, pelne)
	local m = Instance.new("Model")
	m.Name = nazwa
	local PION = CFrame.Angles(0, 0, math.pi / 2)
	ozdoba(Enum.PartType.Cylinder, Vector3.new(0.5, 7, 7), CFrame.new(punkt + Vector3.new(0, 0.25, 0)) * PION, kolor, Enum.Material.Neon).Parent = m
	ozdoba(Enum.PartType.Cylinder, Vector3.new(3, 2.4, 2.4), CFrame.new(punkt + Vector3.new(0, 1.7, 0)) * PION, Color3.fromRGB(255, 226, 120), Enum.Material.Leather).Parent = m
	local gora = ozdoba(Enum.PartType.Ball, Vector3.one * (if pelne then 4 else 3), CFrame.new(punkt + Vector3.new(0, 5, 0)), if pelne then kolor else Color3.fromRGB(60, 45, 60), if pelne then Enum.Material.Neon else Enum.Material.SmoothPlastic)
	gora.Parent = m
	m.PrimaryPart = gora
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText = nazwa, akcja, obiekt
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 1, 11, false
	pr.Triggered:Connect(funkcja)
	pr.Parent = gora
	m.Parent = level
	table.insert(obrazy, m)
end
local function zacznijSygnal()
	local S = Dane.SYGNAL
	przeniesione = 0
	stan:SetAttribute("Sygnaly", 0)
	for oko, nazwa in { "right", "left" } do
		stanowisko("zrodlo " .. oko, S.Zrodla[oko], S.Kolory[oko], "Take the picture", "The " .. nazwa .. " eye", function(gracz) wezObraz(gracz, oko) end, true)
		stanowisko("gniazdo " .. oko, S.Gniazda[oko], S.Kolory[3 - oko], "Plug in the picture", "The " .. nazwa .. " eye", function(gracz) wlozObraz(gracz, oko) end, false)
	end
	ustawFaze("sygnal")
	podpowiedzZa()
	oglos(Dane.TEKST.Sygnal)
end

----------------------------------------------------------------- misja 2: krople do oczu

local kropleZostalo, kroplaOd = 0, 0
local function koniecKropli()
	if faza ~= "krople" then return end
	stan:SetAttribute("KropleDo", nil)
	oglos(Dane.TEKST.KropleKoniec)
	poMisji()
end
local function zacznijKrople()
	kropleZostalo, kroplaOd = Dane.KROPLE.Trwa, os.clock() + 6 -- najpierw napis
	ustawFaze("krople")
	oglos(Dane.TEKST.Krople)
end
local function pilnujKropli(teraz)
	if faza ~= "krople" or teraz < kroplaOd then return end
	local K, ktos = Dane.KROPLE, false
	kroplaOd = teraz + K.Co
	for _, g in gracze do
		ktos = true
		if teraz >= g.spokojDo then kropla(g, los:NextNumber() < K.Celnie, K) end
	end
	if not ktos then return stan:SetAttribute("KropleDo", nil) end -- nikogo nie ma, czas stoi
	kropleZostalo -= K.Co
	if kropleZostalo <= 0 then return koniecKropli() end
	stan:SetAttribute("KropleDo", serwer() + kropleZostalo)
end

----------------------------------------------------------------- misja 3: straznik

function poSmierciSzefa()
	if faza ~= "straznik" then return end
	stan:SetAttribute("SzefHP", nil)
	wyczyscWrogow()
	oglos(Dane.TEKST.StraznikKoniec)
	poMisji()
end
local function zacznijStraznika()
	local S = Dane.STRAZNIK
	local ilu = 0
	for _, g in gracze do
		if not niewidzialny(g) then ilu += 1 end
	end
	local cfg = table.clone(S.Cfg)
	cfg.HP = S.HP + S.NaGracza * math.max(ilu - 1, 0)
	wyczyscWrogow()
	ustawFaze("straznik")
	podpowiedzZa()
	szef = stworz("oczowa", S.Miejsce, os.clock(), cfg)
	stan:SetAttribute("SzefMax", cfg.HP)
	stan:SetAttribute("SzefHP", cfg.HP)
	szef:FindFirstChildOfClass("Humanoid").HealthChanged:Connect(function(hp)
		if hp > 0 then stan:SetAttribute("SzefHP", hp) end
	end)
	oglos(Dane.TEKST.Straznik)
end
local function usunStraznika()
	local model = szef
	szef = nil -- bez poSmierciSzefa
	if model then peknij(model) end
	stan:SetAttribute("SzefHP", nil)
end

local MISJE = { zacznijSygnal, zacznijKrople, zacznijStraznika } -- po czerwonym, zielonym i niebieskim
function koniecEtapu()
	oglos(Dane.TEKST.Kradziez[etap])
	usunCzopki()
	stan:SetAttribute("Etap", etap + 1) -- klient: ten kolor juz zniknal
	MISJE[etap]()
end

----------------------------------------------------------------- wydarzenia w czasie szukania czopkow


-- powtarza cos co chwile, dopoki trwa szukanie czopkow
local function powtarzaj(razy, co, funkcja)
	task.spawn(function()
		for _ = 1, razy do
			if faza ~= "kolory" then return end
			funkcja()
			task.wait(co)
		end
	end)
end

local wydarz = {}
-- oczy swedza i czlowiek je trze: z gory wciskaja sie wielkie palce. Zgniataja tez bakterie, oprocz straznika.
function wydarz.tarcie()
	local K = Dane.WYDARZENIA.tarcie
	oglos(Dane.TEKST.tarcie)
	local function zgniec(punkt)
		for model, w in table.clone(wrogowie) do
			if model ~= szef and ((w.poz - punkt) * PLASKO).Magnitude < K.R + w.r then peknij(model) end
		end
	end
	task.delay(2.5, function()
		powtarzaj(K.Palce, K.Co, function()
			for _, g in gracze do
				if os.clock() >= g.spokojDo then kropla(g, los:NextNumber() < K.Celnie, K, zgniec) end
			end
		end)
	end)
end
function wydarz.spojrzenie()
	oglos(Dane.TEKST.spojrzenie)
	task.delay(2, function()
		if faza == "kolory" then zatocz(Dane.WYDARZENIA.spojrzenie.Razy) end
	end)
end
-- plytka fala lez: bakterie znikaja, a gracze slizgaja sie po wodzie (OczyKlient)
function wydarz.fala()
	local K = Dane.WYDARZENIA.fala
	oglos(Dane.TEKST.fala)
	task.delay(1.5, function()
		if faza ~= "kolory" then return end
		stan:SetAttribute("FalaDo", serwer() + K.Trwa)
		wyczyscWrogow()
		nastepnyWrog = os.clock() + K.Trwa
	end)
end

function wydarz.mrugniecie()
	local M = Dane.MRUGNIECIE
	oglos(Dane.TEKST.Mrugniecie)
	stan:SetAttribute("Mrugniecie", serwer() + M.Ostrzega)
	task.delay(M.Ostrzega + M.Zamyka + 0.2, function() -- powieki sa zamkniete: bakterie uciekaja, a gracze zostaja tam, gdzie stali
		if faza ~= "kolory" then return end
		wyczyscWrogow()
		nastepnyWrog = os.clock() + M.Spokoj
	end)
end

local function pilnujWydarzen(teraz)
	if faza ~= "kolory" or not next(gracze) then
		czekaWydarzenie = nil
		return
	end
	if not czekaWydarzenie or teraz < wydarzenieOd then return end
	local co = czekaWydarzenie
	czekaWydarzenie = nil
	wydarzenieOd = teraz + Dane.WYDARZENIA.Odstep
	wydarz[co]()
end

----------------------------------------------------------------- nagroda: potki

-- kopie od razu na starcie, bo potki z podlogi znikaja po podniesieniu. Dluzsze wersje stoja w boksach na arenie.
local wzoryPotek = {}
for _, skad in { "Potki", "Boksy z potkami" } do
	local m = workspace:WaitForChild(skad, 10)
	for _, potka in if m then m:GetDescendants() else {} do
		if potka:IsA("Model") and potka:GetAttribute("Moc") then wzoryPotek[potka.Name] = potka:Clone() end
	end
end
-- losuje jedna rzecz z tabeli { rzecz, waga }
local function zWag(tabela)
	local suma = 0
	for _, c in tabela do suma += c[2] end
	local traf = los:NextNumber() * suma
	for _, c in tabela do
		traf -= c[2]
		if traf <= 0 then return c[1] end
	end
	return tabela[1][1]
end
-- zwykla potka albo czasem wersja z dluzszym czasem. Health leczy od razu, wiec nie ma dluzszej.
local function wzorPotki(moc, poziom)
	local nazwa = "Potka" .. moc .. poziom
	local wzor = wzoryPotek[nazwa]
	if moc ~= "Health" and los:NextNumber() < Dane.NAGRODA.Dluzej then wzor = wzoryPotek[nazwa .. "_" .. zWag(Dane.NAGRODA.Czasy) .. "s"] or wzor end
	if not wzor then warn("OczySerwer: brak potki " .. nazwa) end
	local pr = wzor and wzor:FindFirstChildWhichIsA("ProximityPrompt", true)
	return wzor, pr and pr.ObjectText or nazwa
end

-- potki na podlodze w czasie levelu
local potki, potkaOd = {}, nil
local function usunPotki()
	for potka in potki do potka:Destroy() end
	table.clear(potki)
	potkaOd = nil
end
local function pilnujPotek(teraz)
	local P, lezy = Dane.POTKI, 0
	for potka in table.clone(potki) do
		if potka.Parent then lezy += 1 else potki[potka] = nil end -- ktos ja wzial
	end
	if not next(gracze) or faza == "lzy" or faza == "koniec" then return end
	potkaOd = potkaOd or teraz + P.Pierwsza
	if teraz < potkaOd then return end
	if lezy >= P.Naraz then
		potkaOd = teraz + 10
		return
	end
	potkaOd = teraz + 2 -- gdy jest ciasno, nastepna proba za chwile
	local cele = {}
	for _, g in gracze do table.insert(cele, g) end
	local punkt = Ruch.miejsce(cele[los:NextInteger(1, #cele)].root.Position, 5, P.Od, P.Do, sciany, los, function(p)
		if not Oczy.gdzie(p) then return false end
		for _, bok in BOKI do
			if workspace:Raycast(p + Vector3.new(0, 2, 0), bok * 3, sciany) then return false end
		end
		return true
	end)
	if not punkt then return end
	local wzor, nazwa = wzorPotki(P.Moce[los:NextInteger(1, #P.Moce)], zWag(P.Poziomy))
	if not wzor then return end
	potkaOd = teraz + los:NextNumber(P.CoOd, P.CoDo)
	local potka = wzor:Clone()
	potka.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	potka:SetAttribute("Odnowienie", 1e9) -- po podniesieniu nie wraca
	potka:PivotTo(CFrame.new(punkt + Vector3.new(0, 0.34 + 1.26 * wzor:GetScale(), 0)) * wzor:GetPivot().Rotation)
	potki[potka] = true
	potka.Parent = folder
	local T = Dane.TEKST.Potka
	oglos({ T[1]:format(nazwa:upper()), T[2]:format(Oczy.gdzie(punkt)), T[3] })
end

local function dajNagrode(gracz)
	local N = Dane.NAGRODA
	local moce, dane, nazwy = table.clone(N.Moce), {}, {}
	los:Shuffle(moce)
	for i, poziom in { 3, 3, if los:NextNumber() < N.Piatka then 5 else 4 } do
		local wzor, nazwa = wzorPotki(moce[i], poziom)
		if not wzor then continue end
		table.insert(dane, wzor)
		table.insert(nazwy, nazwa)
	end
	ServerStorage:WaitForChild("DajPotki"):Fire(gracz, dane) -- robi z nich przedmioty PotkiSerwer
	local T = Dane.TEKST.Nagroda
	powiedz(gracz, { T[1], T[2]:format(table.concat(nazwy, ", ")), T[3] })
end

----------------------------------------------------------------- straszenie, lzy, koniec

local numerLez = 0
local function zacznijLzy()
	if faza ~= "strasz" then return end
	local L = Dane.LZY
	ustawFaze("lzy")
	numerLez += 1
	local moj = numerLez
	wyczyscWrogow()
	ustawSwiatlo(false)
	stan:SetAttribute("LzyOd", serwer())
	oglos(Dane.TEKST.Potwor)
	oglos(Dane.TEKST.Lzy)
	task.wait(L.Rosnie)
	if moj ~= numerLez then return end
	local kamien = workspace:FindFirstChild("KamienOczy")
	local stoi = kamien ~= nil and not kamien:GetAttribute("Zdjety")
	local koniec = if stoi then L.PrzedKamieniem else L.Koniec
	local plyna, nr = {}, 0
	for gracz in table.clone(gracze) do
		local bok = Vector3.new(0, 0, (nr % 3 - 1) * 3) -- nie jeden w drugim
		nr += 1
		plyna[gracz] = koniec + bok
		przenies(gracz, L.Start + bok)
		zdarzenie:FireClient(gracz, "Splyw", L.Start + bok, koniec + bok, L.Niesie)
	end
	task.wait(L.Niesie + 1)
	if moj ~= numerLez then return end
	for gracz, cel in plyna do
		local root = gracz.Parent and zywy(gracz)
		-- gdyby fala u kogos nie zadzialala, serwer sam go odstawia
		if root and Oczy.wOczach(root.Position) and (root.Position - cel).Magnitude > 25 then przenies(gracz, cel) end
		if gracz.Parent then
			powiedz(gracz, Dane.TEKST.Koniec)
			gracz:SetAttribute("PrzeszedlOczy", true) -- daje tez nagrode
		end
	end
	-- kto akurat zginal albo wlasnie sie odrodzil, tez przeszedl
	for gracz in powitani do
		if zginal[gracz] or gracze[gracz] then gracz:SetAttribute("PrzeszedlOczy", true) end
	end
	ustawFaze("koniec")
end

-- wolane co 0.1 s: cien rosnie, dopoki ktos stoi w swietle
local progCienia = 0
local function pilnujSwiatla(teraz)
	if faza ~= "strasz" then
		progCienia = 0
		return
	end
	if teraz < straszenieOd then return end
	local stoi = false
	for _, g in gracze do
		for _, s in Dane.SWIATLA do
			local d = g.root.Position - s
			if (d * PLASKO).Magnitude < Dane.SWIATLO_R and d.Y > -3 and d.Y < 25 then stoi = true end
		end
	end
	local C, byl = Dane.STRASZENIE, stan:GetAttribute("Strach") or 0
	local strach = math.clamp(byl + 0.1 / C.Trwa * (if stoi then 1 else -C.Maleje), 0, 1)
	if strach ~= byl then stan:SetAttribute("Strach", strach) end
	if strach >= 1 then
		task.spawn(zacznijLzy)
	elseif progCienia < 2 and strach >= (progCienia + 1) / 3 then
		progCienia += 1
		oglos(Dane.TEKST.Cien[progCienia])
		zatocz(1, 7) -- czlowiek sie wzdryga, ale nie wypycha gracza ze swiatla
	end
end

----------------------------------------------------------------- odrodzenie w oczach

local function poOdrodzeniu(gracz, postac)
	if not zginal[gracz] then return end
	if gracz:GetAttribute("WstajeTutaj") then -- uratowany bandazem wstaje przy swoim ciele
		zginal[gracz] = nil
		return
	end
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if root then
		task.wait(0.2)
		local tarcza = Instance.new("ForceField")
		tarcza.Parent = postac
		task.delay(6, tarcza.Destroy, tarcza)
		pcall(function() gracz:RequestStreamAroundAsync(Oczy.ODRODZENIE, 5) end)
		for _ = 1, 3 do -- czasem inny skrypt przestawia nowa postac na start
			if gracz.Character ~= postac or not zywy(gracz) then break end
			if Oczy.wOczach(root.Position) then break end
			przenies(gracz, Oczy.ODRODZENIE)
			task.wait(0.5)
		end
	end
	if gracz.Character == postac then zginal[gracz] = nil end
end
local function pilnuj(gracz)
	gracz.CharacterAdded:Connect(function(postac) poOdrodzeniu(gracz, postac) end)
end
Players.PlayerAdded:Connect(pilnuj)
for _, gracz in Players:GetPlayers() do pilnuj(gracz) end
Players.PlayerRemoving:Connect(function(gracz)
	odloz(gracz)
	gracze[gracz], powitani[gracz], zginal[gracz] = nil, nil, nil
end)

----------------------------------------------------------------- start, reset, petla

local function reset()
	numerLez += 1
	wyczyscWrogow()
	ustawSwiatlo(false)
	table.clear(powitani)
	usunSygnal()
	usunStraznika()
	usunPotki()
	kolejny, nastepnyWrog, wydarzenieOd, czekaWydarzenie = 0, 0, 0, nil
	stan:SetAttribute("KropleDo", nil)
	stan:SetAttribute("LzyOd", nil)
	stan:SetAttribute("Mrugniecie", nil)
	stan:SetAttribute("FalaDo", nil)
	stan:SetAttribute("Strach", nil)
	zacznijEtap(1)
end
reset()

local function sprawdzGraczy(teraz)
	for _, gracz in Players:GetPlayers() do
		local root, hum = zywy(gracz)
		local g = gracze[gracz]
		local n = niesie[gracz]
		if n and (not root or n.postac ~= gracz.Character or not Oczy.wOczach(root.Position)) then odloz(gracz) end -- obraz wraca do oka
		if not root or not Oczy.wOczach(root.Position) then
			if g and not root then zginal[gracz] = true end
			gracze[gracz] = nil
			continue
		end
		if g and g.root == root then continue end
		gracze[gracz] = { root = root, hum = hum, spokojDo = teraz + Dane.WROGOWIE.Spokoj }
		if powitani[gracz] or faza == "koniec" or faza == "lzy" then continue end
		if not next(powitani) then podpowiedzZa() end
		powitani[gracz] = true
		task.delay(4, function() -- najpierw nazwa obszaru z ObszaryKlient
			if not gracze[gracz] then return end
			powiedz(gracz, Dane.TEKST.Start)
			local T = Dane.TEKST
			local zadanie = if faza == "kolory" then napisEtapu() else ({ sygnal = T.Sygnal, krople = T.Krople, straznik = T.Straznik, strasz = T.Strasz })[faza]
			if zadanie then powiedz(gracz, zadanie) end
		end)
	end
	-- skonczony level zaczyna sie od nowa dla kogos, kto go jeszcze nie przeszedl, takze gdy inni jeszcze tu sa
	if faza == "koniec" then
		for gracz in gracze do
			if gracz:GetAttribute("PrzeszedlOczy") then continue end
			reset()
			table.clear(gracze) -- za chwile wejda na nowo i zobacza zadanie
			break
		end
	end
	if next(gracze) then return end
	if next(wrogowie) then wyczyscWrogow() end
end

-- SKIP PHASE z panelu admina (TeleportSerwer): konczy obecna faze. false, gdy nie ma juz czego pomijac.
local pomin = Instance.new("BindableFunction")
pomin.Name = "PominOczy"
pomin.OnInvoke = function()
	if faza == "kolory" then
		koniecEtapu()
	elseif faza == "sygnal" then
		koniecSygnalu()
	elseif faza == "krople" then
		koniecKropli()
	elseif faza == "straznik" then
		if szef then peknij(szef) end
	elseif faza == "strasz" then
		task.spawn(zacznijLzy)
	else
		return faza == "lzy"
	end
	return true
end
pomin.Parent = ServerStorage

-- Atrybut ustawia sie raz: po fali lez albo gdy admin pomija caly organ (TeleportSerwer). Wtedy sa potki i czerwone plucie, ktorym gracz
-- sam rozwala sciane z brzucha do jelit (BrzuchSerwer).
local function sprawdzPrzejscie(gracz)
	gracz:GetAttributeChangedSignal("PrzeszedlOczy"):Connect(function()
		if not gracz:GetAttribute("PrzeszedlOczy") then return end
		powiedz(gracz, Dane.TEKST.Ulepszenie) -- czerwone, zawsze podwojne plucie: NosWalkaSerwer i NosWalkaKlient czytaja ten sam atrybut
		dajNagrode(gracz)
	end)
end
Players.PlayerAdded:Connect(sprawdzPrzejscie)
for _, gracz in Players:GetPlayers() do sprawdzPrzejscie(gracz) end

local zapas, sprawdzOd = 0, 0
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.1
		sprawdzGraczy(teraz)
		wypuszczaj(teraz)
		pilnujSwiatla(teraz)
		pilnujKropli(teraz)
		pilnujWydarzen(teraz)
		pilnujPotek(teraz)
	end
	zapas += dt
	if zapas < 1 / 30 then return end
	local krok = math.min(zapas, 0.1)
	zapas = 0
	for _, w in wrogowie do ruszaj(w, krok, teraz) end
end)
