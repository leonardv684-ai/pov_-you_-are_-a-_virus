-- ServerScriptService.OczySerwer (Script)
-- Level w oczach "Make them see things": czopki, wrogowie, mrugniecia, straszenie, lzy, odrodzenie i otwarcie jelit.
-- Liczby i teksty: ReplicatedStorage.OczyLevelDane. Wyglad i napisy: OczyKlient.
-- Fazy: kolory (etapy 1-3) -> strasz -> lzy -> koniec.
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
-- atrybuty dla klienta: Faza, Etap, Wyrwane, C1-C4 (gdzie stoja czopki), PodpowiedzOd, Mrugniecie, LzyOd (czas serwera)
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

----------------------------------------------------------------- wrogowie

local wrogowie = {} -- [model] = dane
local WYJSCIE = 0.6 -- tyle sekund wrog wychodzi z podlogi
local BOKI = {}
for i = 1, 8 do BOKI[i] = Vector3.new(math.cos(i * math.pi / 4), 0, math.sin(i * math.pi / 4)) end

local function peknij(model)
	if not wrogowie[model] then return end
	wrogowie[model] = nil
	model:SetAttribute("Martwy", true) -- klient pokazuje pekniecie
	task.delay(0.3, model.Destroy, model)
end
local function wyczyscWrogow()
	for model in table.clone(wrogowie) do peknij(model) end
end

-- jak w nosie i brzuchu: niewidzialna kula z HP, a wyglad (tag NosWirus) dorysowuje NosWalkaKlient
local function stworz(rodzaj, ziemia, teraz)
	local cfg = table.clone(Dane.WIRUSY[rodzaj])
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
	local cel, celGracz, dystans = nil, nil, math.huge
	for gracz, g in gracze do
		local d = (g.root.Position - w.poz).Magnitude
		if d < dystans then cel, celGracz, dystans = g, gracz, d end
	end
	if not cel then return end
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
		if (celPoz - w.poz).Magnitude <= w.cfg.Zasieg then
			cel.hum:TakeDamage(w.cfg.Obrazenia)
			if w.cfg.Rozmazuje then zdarzenie:FireClient(celGracz, "Rozmaz", w.cfg.Rozmazuje) end
		end
		return
	end
	-- zgubiony albo zaklinowany znika, nastepny wyjdzie blizej gracza
	if dystans > Dane.WROGOWIE.Zgubiony then return peknij(w.model) end
	if teraz >= w.sprawdz then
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
	w.root.Position = w.poz
end

local kolejny, nastepnyWrog = 0, 0
local function wypuszczaj(teraz)
	local W = Dane.WROGOWIE
	if (faza ~= "kolory" and faza ~= "strasz") or teraz < nastepnyWrog then return end
	local cele, ilu = {}, 0
	for _, g in gracze do
		ilu += 1
		if teraz >= g.spokojDo then table.insert(cele, g) end
	end
	if #cele == 0 then return end
	local ile = 0
	for _ in wrogowie do ile += 1 end
	if ile >= W.Naraz[etap] + W.NaGracza * (ilu - 1) then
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

local function podpowiedzZa() stan:SetAttribute("PodpowiedzOd", serwer() + Dane.PODPOWIEDZ) end
local function usunCzopki()
	for nr, model in table.clone(czopki) do
		czopki[nr] = nil
		model:Destroy()
	end
	for nr = 1, 4 do stan:SetAttribute("C" .. nr, nil) end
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
	straszenieOd = os.clock() + 5
	oglos(Dane.TEKST.Strasz)
end

function koniecEtapu()
	oglos(Dane.TEKST.Kradziez[etap])
	if etap >= #Dane.KOLORY then
		stan:SetAttribute("Etap", #Dane.KOLORY + 1) -- klient: swiat jest juz szary
		return zacznijStraszenie()
	end
	zacznijEtap(etap + 1)
	oglos(napisEtapu()) -- czeka, az zniknie poprzedni napis
end

----------------------------------------------------------------- mrugniecie

local mrugnieOd = math.huge -- odlicza sie od wejscia pierwszego gracza
local function nastepneMrugniecie(teraz) mrugnieOd = teraz + los:NextNumber(Dane.MRUGNIECIE.CoOd, Dane.MRUGNIECIE.CoDo) end

local function mrugnij(teraz)
	local M = Dane.MRUGNIECIE
	nastepneMrugniecie(teraz)
	oglos(Dane.TEKST.Mrugniecie)
	stan:SetAttribute("Mrugniecie", serwer() + M.Ostrzega)
	task.delay(M.Ostrzega + M.Zamyka + 0.45, function() -- wszyscy maja juz zamkniete powieki
		if faza ~= "kolory" and faza ~= "strasz" then return end
		wyczyscWrogow()
		local pokoje = {}
		for _, p in Oczy.POKOJE do
			if not Dane.BEZ_CZOPKOW[p.id] then table.insert(pokoje, p) end
		end
		los:Shuffle(pokoje)
		local nr = 0
		for gracz, g in gracze do
			if os.clock() < g.spokojDo then continue end -- dopiero wszedl albo sie odrodzil
			nr += 1
			przenies(gracz, pokoje[(nr - 1) % #pokoje + 1].srodek + Vector3.new(0, 4, 0))
			g.spokojDo = os.clock() + 3
		end
	end)
end

----------------------------------------------------------------- straszenie, lzy, koniec

-- Droga do jelit jest otwarta dla wszystkich na serwerze. BrzuchSerwer stawia te sciane na starcie gry.
local function otworzJelita()
	local brzuch = workspace:FindFirstChild("Brzuch")
	local zapora = brzuch and brzuch:FindFirstChild("zapora do jelit")
	if zapora then zapora:Destroy() end
end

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
			gracz:SetAttribute("PrzeszedlOczy", true)
			powiedz(gracz, Dane.TEKST.Koniec)
		end
	end
	for gracz in zginal do gracz:SetAttribute("PrzeszedlOczy", true) end -- kto akurat zginal, tez przeszedl
	otworzJelita()
	ustawFaze("koniec")
end

local function pilnujSwiatla(teraz)
	if faza ~= "strasz" or teraz < straszenieOd then return end
	for _, g in gracze do
		for _, s in Dane.SWIATLA do
			local d = g.root.Position - s
			if (d * PLASKO).Magnitude < Dane.SWIATLO_R and d.Y > -3 and d.Y < 25 then
				task.spawn(zacznijLzy)
				return
			end
		end
	end
end

----------------------------------------------------------------- odrodzenie w oczach

local function poOdrodzeniu(gracz, postac)
	if not zginal[gracz] then return end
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
	gracze[gracz], powitani[gracz], zginal[gracz] = nil, nil, nil
end)

----------------------------------------------------------------- start, reset, petla

local function reset()
	numerLez += 1
	wyczyscWrogow()
	ustawSwiatlo(false)
	table.clear(powitani)
	kolejny, nastepnyWrog, mrugnieOd = 0, 0, math.huge
	stan:SetAttribute("LzyOd", nil)
	stan:SetAttribute("Mrugniecie", nil)
	zacznijEtap(1)
end
reset()

local function sprawdzGraczy(teraz)
	for _, gracz in Players:GetPlayers() do
		local root, hum = zywy(gracz)
		local g = gracze[gracz]
		if not root or not Oczy.wOczach(root.Position) then
			if g and not root then zginal[gracz] = true end
			gracze[gracz] = nil
			continue
		end
		if g and g.root == root then continue end
		-- skonczony level zaczyna sie od nowa dla kogos, kto go jeszcze nie przeszedl i wchodzi do pustych oczu
		if faza == "koniec" and not next(gracze) and not next(zginal) and not gracz:GetAttribute("PrzeszedlOczy") then reset() end
		gracze[gracz] = { root = root, hum = hum, spokojDo = teraz + Dane.WROGOWIE.Spokoj }
		if mrugnieOd == math.huge then nastepneMrugniecie(teraz) end
		if powitani[gracz] or faza == "koniec" or faza == "lzy" then continue end
		if not next(powitani) then podpowiedzZa() end
		powitani[gracz] = true
		task.delay(4, function() -- najpierw nazwa obszaru z ObszaryKlient
			if not gracze[gracz] then return end
			powiedz(gracz, Dane.TEKST.Start)
			if faza == "kolory" then powiedz(gracz, napisEtapu()) elseif faza == "strasz" then powiedz(gracz, Dane.TEKST.Strasz) end
		end)
	end
	if next(gracze) then return end
	if next(wrogowie) then wyczyscWrogow() end
	mrugnieOd = math.huge
end

-- SKIP ROOM / PHASE z panelu tworcy (TeleportSerwer): koniec etapu, potem straszenie. false, gdy nie ma juz czego pomijac.
local pomin = Instance.new("BindableFunction")
pomin.Name = "PominOczy"
pomin.OnInvoke = function()
	if faza == "kolory" then
		koniecEtapu()
	elseif faza == "strasz" then
		task.spawn(zacznijLzy)
	else
		return faza == "lzy"
	end
	return true
end
pomin.Parent = ServerStorage

-- SKIP THIS LEVEL: gracz idzie do jelit, wiec droga tez ma byc otwarta
local function sprawdzPrzejscie(gracz)
	gracz:GetAttributeChangedSignal("PrzeszedlOczy"):Connect(function()
		if gracz:GetAttribute("PrzeszedlOczy") then otworzJelita() end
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
		if teraz >= mrugnieOd and faza == "kolory" then mrugnij(teraz) end -- przy straszeniu juz nie, bo odrzucalo od oka
	end
	zapas += dt
	if zapas < 1 / 30 then return end
	local krok = math.min(zapas, 0.1)
	zapas = 0
	for _, w in wrogowie do ruszaj(w, krok, teraz) end
end)
