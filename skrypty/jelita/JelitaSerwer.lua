-- ServerScriptService.JelitaSerwer (Script)
-- Level w jelitach "Poop Ride": wspolna jazda na kupie, zatory, 10 zadan, wrogowie, wydarzenia i wystrzal na koncu.
-- Liczby i teksty: ReplicatedStorage.JelitaLevelDane. Wyglad i napisy: JelitaKlient. Odrodzenie w jelitach: PlucaSerwer.
-- Fazy: start -> wsiadaj -> jazda -> bonk -> zadanie -> wsiadaj -> jazda ... -> final (wystrzal) -> koniec.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("JelitaLevelDane"))
local Pokoje = require(ReplicatedStorage:WaitForChild("JelitaDane"))
local Nos = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Ruch = require(ServerScriptService:WaitForChild("BakterieRuch"))
-- atrybuty dla klienta: Faza, Etap, Zrobione, Cel, Punkty, Zakazone, CelZakaz, Zakazenie (procent calych jelit)
local stan = ReplicatedStorage:WaitForChild("JelitaStan")
local zdarzenie = ReplicatedStorage:WaitForChild("JelitaZdarzenie") -- do gracza: efekty
local ruch = ReplicatedStorage:WaitForChild("JelitaRuch") -- od gracza: skret
local brzuchEfekty = ReplicatedStorage:WaitForChild("BrzuchZdarzenie") -- spadajace rzeczy, gaz, wiatr i podrzut rysuje BrzuchKlient
local napisy = ReplicatedStorage:WaitForChild("PlucaZdarzenie")
local wzory = ReplicatedStorage:WaitForChild("JelitaWzory")
local jelita = workspace:WaitForChild("Jelita")
local level = workspace:WaitForChild("JelitaLevel")
local PLASKO = Vector3.new(1, 0, 1)
local J = Dane.JAZDA
local los = Random.new()

local folder = Instance.new("Folder")
folder.Name = "JelitaWrogowie"
folder.Parent = workspace
local rzeczy = Instance.new("Folder")
rzeczy.Name = "Rzeczy"
rzeczy.Parent = level
local komorki = Instance.new("Folder") -- komorki jelita, zakazone zostaja do konca levelu
komorki.Name = "Komorki"
komorki.Parent = level

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { jelita, level:WaitForChild("Zatory") }
sciany.RespectCanCollide = true

local faza, etap = "start", 1
local function ustawFaze(nowa)
	faza = nowa
	stan:SetAttribute("Faza", nowa)
end
local function przystanek() return Dane.PRZYSTANKI[etap] end

----------------------------------------------------------------- gracze

local gracze = {} -- [gracz] = { root, hum, postac, pokoj, spokojDo, siedzi, ster }, tylko zywi w jelitach
local powitani, zginal = {}, {}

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
local function efekt(...)
	for gracz in gracze do brzuchEfekty:FireClient(gracz, ...) end
end

local nietykalnyDo = {}
local function zran(gracz, g, ile, teraz)
	if g.hum.Health <= 0 or teraz < (nietykalnyDo[gracz] or 0) then return false end
	nietykalnyDo[gracz] = teraz + Dane.NIETYKALNY
	g.hum:TakeDamage(ile)
	return true
end
local function wKole(punkt, r, funkcja)
	for gracz, g in gracze do
		local d = g.root.Position - punkt
		if (d * PLASKO).Magnitude < r + 1 and d.Y > -3 and d.Y < 8 then funkcja(gracz, g) end
	end
end

----------------------------------------------------------------- miejsca na podlodze (jak w BrzuchSerwer)

local BOKI = {}
for i = 1, 8 do BOKI[i] = Vector3.new(math.cos(i * math.pi / 4), 0, math.sin(i * math.pi / 4)) end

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
local function obok(g, rozrzut)
	local kat, od = los:NextNumber(0, 2 * math.pi), math.sqrt(los:NextNumber()) * rozrzut
	local start, d = g.root.Position + Vector3.new(0, 2, 0), Vector3.new(math.cos(kat) * od, 0, math.sin(kat) * od)
	if d.Magnitude > 0.1 and workspace:Raycast(start, d, sciany) then return nil end
	local ziemia = workspace:Raycast(start + d, Vector3.new(0, -25, 0), sciany)
	return if ziemia and ziemia.Normal.Y > 0.5 then ziemia.Position else nil
end
local function wolneMiejsce(punkt, r)
	if not punkt then return nil end
	local luz
	for proba = 1, 4 do
		luz = r
		local pchnij = Vector3.zero
		for _, bok in BOKI do
			local h = workspace:Raycast(punkt + Vector3.new(0, 3, 0), bok * r, sciany)
			if h then
				luz = math.min(luz, h.Distance)
				pchnij -= bok * (r - h.Distance) * 0.5
			end
		end
		if luz >= r or proba == 4 then break end
		if pchnij.Magnitude > 4 then pchnij = pchnij.Unit * 4 end
		punkt += pchnij
	end
	local ziemia = workspace:Raycast(punkt + Vector3.new(0, 4, 0), Vector3.new(0, -8, 0), sciany)
	if luz < math.min(r, 2.5) or not ziemia or ziemia.Normal.Y < 0.8 then return nil end
	return ziemia.Position, luz
end
local function podSufit(punkt)
	local sufit = workspace:Raycast(punkt + Vector3.new(0, 1, 0), Vector3.new(0, 80, 0), sciany)
	return math.clamp((if sufit then sufit.Distance else 40) - 8, 6, 45)
end
-- losowe wolne miejsce w pokoju tego zadania. zKad: od ktorego punktu szukac, zwykle od kupy.
local function miejsceWPokoju(r, zKad, od, dalej)
	local e = przystanek()
	local punkt = Ruch.miejsce(zKad or (e.stoj + Vector3.new(0, 2, 0)), r * 2, od or 9, dalej or 40, sciany, los, function(q)
		return Pokoje.pokoj(q + Vector3.new(0, 1, 0)) == e.pokoj and ((q - e.stoj) * PLASKO).Magnitude > 8
	end)
	return (wolneMiejsce(punkt, r + 0.8))
end

----------------------------------------------------------------- kupa

local kupa, baza, prowadz, obracaj
local s, u, v, uv = 0, 0, 0, 0 -- miejsce na trasie, przesuniecie w bok i ich predkosci
local punkty = 0
local WYS = 1.05 -- srodek bazy nad podloga
local ROSNA = {} -- { czesc, spoina, c0, rozmiar }
local SIEDZENIA = { Vector3.new(0, 0, 3.5), Vector3.new(-3.2, 0, 1.9), Vector3.new(3.2, 0, 1.9), Vector3.new(-3.7, 0, -1.3), Vector3.new(3.7, 0, -1.3), Vector3.new(0, 0, -4.2) }

local szerokosc = {} -- co 4 kratki: { ile mozna w lewo, ile w prawo }
do
	for i = 0, math.ceil(Dane.DLUGOSC / 4) do
		local rama = Dane.rama(i * 4)
		local boki = {}
		for k, strona in { -1, 1 } do
			local d = 14
			for _, wys in { 2.5, 7 } do
				local h = workspace:Raycast(rama.Position + Vector3.new(0, wys, 0), rama.RightVector * strona * 14, sciany)
				if h and h.Instance:IsDescendantOf(jelita) then d = math.min(d, h.Distance) end
			end
			boki[k] = math.max(d - 5.2, 0)
		end
		szerokosc[i] = boki
	end
end
local function granice(gdzie)
	local b = szerokosc[math.clamp(math.floor(gdzie / 4 + 0.5), 0, #szerokosc)]
	return -b[1], b[2]
end

local function skala()
	local R = Dane.ROZMIAR
	return R.Od + (R.Do - R.Od) * math.clamp(punkty / R.Punkty, 0, 1)
end
local function rosnij()
	local k, srodek = skala(), wzory.Kupa:GetAttribute("Srodek")
	for _, c in ROSNA do
		c.czesc.Size = c.rozmiar * k
		c.spoina.C0 = (c.c0 - c.c0.Position) + srodek + (c.c0.Position - srodek) * k
	end
end
local function dodajPunkty(ile)
	punkty = math.max(punkty + ile, 0)
	stan:SetAttribute("Punkty", math.floor(punkty))
	rosnij()
end

local function celKupy()
	local rama = Dane.rama(s)
	return rama * CFrame.new(u, WYS, 0) * CFrame.Angles(0, -uv / J.Skret * J.Obrot, -uv / J.Skret * 0.12)
end
local function ustawKupe()
	local cel = celKupy()
	prowadz.Position = cel.Position
	obracaj.CFrame = cel.Rotation
	if (baza.Position - cel.Position).Magnitude > 9 then
		kupa:PivotTo(cel)
		baza.AssemblyLinearVelocity = Vector3.zero
	end
end

local function zbudujKupe()
	if kupa then kupa:Destroy() end
	kupa = wzory.Kupa:Clone()
	baza = kupa.PrimaryPart
	baza.RootPriority = 127
	table.clear(ROSNA)
	for _, c in kupa:GetChildren() do
		if c == baza then continue end
		local spoina = Instance.new("Weld")
		spoina.Part0, spoina.Part1, spoina.C0 = baza, c, baza.CFrame:ToObjectSpace(c.CFrame)
		spoina.Parent = c
		c.Massless, c.Anchored = true, false
		if c:GetAttribute("Rosnie") then table.insert(ROSNA, { czesc = c, spoina = spoina, c0 = spoina.C0, rozmiar = c.Size }) end
	end
	local a = Instance.new("Attachment")
	a.Parent = baza
	prowadz = Instance.new("AlignPosition")
	prowadz.Mode, prowadz.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, a
	prowadz.RigidityEnabled = true
	obracaj = Instance.new("AlignOrientation")
	obracaj.Mode, obracaj.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, a
	obracaj.RigidityEnabled = true
	local cel = celKupy()
	kupa:PivotTo(cel)
	prowadz.Position, obracaj.CFrame = cel.Position, cel.Rotation
	prowadz.Parent, obracaj.Parent = baza, baza
	baza.Anchored = false
	kupa.Parent = level
	baza:SetNetworkOwner(nil)
	rosnij()
end

----------------------------------------------------------------- wsiadanie

-- jadacy gracz przenika przez sciany i kosmki, inaczej kupa by sie szarpala
local GRUPA = "JelitaJazda"
if not PhysicsService:IsCollisionGroupRegistered(GRUPA) then PhysicsService:RegisterCollisionGroup(GRUPA) end
local function ustawKolizje(g, jedzie)
	if jedzie then
		for _, x in PhysicsService:GetRegisteredCollisionGroups() do PhysicsService:CollisionGroupSetCollidable(GRUPA, x.name, false) end
		g.grupy = {}
		for _, c in g.postac:GetDescendants() do
			if c:IsA("BasePart") then
				g.grupy[c] = c.CollisionGroup
				c.CollisionGroup = GRUPA
			end
		end
	elseif g.grupy then
		for c, stara in g.grupy do c.CollisionGroup = stara end
		g.grupy = nil
	end
end

local miejsca = {} -- [nr siedzenia] = gracz
local function usiadz(gracz)
	local g = gracze[gracz]
	if not g or g.siedzi or g.hum.Health <= 0 then return end
	local nr = 1
	while miejsca[nr] do nr += 1 end
	miejsca[nr] = gracz
	g.siedzi = nr
	g.ster = 0
	local S = SIEDZENIA[(nr - 1) % #SIEDZENIA + 1] + Vector3.new(0, (nr - 1) // #SIEDZENIA * 3, 0) -- siodmy siada na glowie pierwszego
	g.hum.Sit = false
	g.hum.PlatformStand = true
	g.root.AssemblyLinearVelocity = Vector3.zero
	local spoina = Instance.new("Weld")
	spoina.Name = "KupaSpoina"
	spoina.Part0, spoina.Part1 = baza, g.root
	spoina.C0 = CFrame.new(S + Vector3.new(0, 0.7 + math.max(g.hum.HipHeight, 0) + g.root.Size.Y / 2, 0))
	spoina.Parent = g.root
	g.spoina = spoina
	ustawKolizje(g, true)
	pcall(function() baza:SetNetworkOwner(nil) end)
	gracz:SetAttribute("NaKupie", true)
end
local function zsiadz(gracz, g, zostaje)
	if not g.siedzi then return end
	miejsca[g.siedzi] = nil
	g.siedzi = nil
	if g.spoina then g.spoina:Destroy() end
	g.spoina = nil
	gracz:SetAttribute("NaKupie", nil)
	ustawKolizje(g, false)
	if not zostaje or not g.root.Parent then return end
	g.hum.PlatformStand = false
	-- odstawia obok kupy, zeby nikt nie stal w srodku
	local bok = (g.root.Position - baza.Position) * PLASKO
	bok = if bok.Magnitude > 0.5 then bok.Unit else -baza.CFrame.LookVector
	local punkt = wolneMiejsce(baza.Position + bok * 8 - Vector3.new(0, WYS, 0), 2) or baza.Position
	g.root.AssemblyLinearVelocity = Vector3.zero
	g.postac:PivotTo(CFrame.new(punkt + Vector3.new(0, 1 + math.max(g.hum.HipHeight, 0) + g.root.Size.Y / 2, 0)) * baza.CFrame.Rotation)
	pcall(function() g.root:SetNetworkOwner(gracz) end)
end
local function wsadzWszystkich()
	for gracz, g in gracze do -- kto wlasnie sie odrodzil albo sie teleportuje, wsiada za chwile sam (sprawdzGraczy)
		if not g.wrocO and os.clock() >= (g.bezKupyDo or 0) and not gracz:GetAttribute("PlucoWraca") then usiadz(gracz) end
	end
end
local function ktosSiedzi() return next(miejsca) ~= nil end
local function doKupy(gracz, g)
	if faza == "jazda" or faza == "final" then return usiadz(gracz) end
	local punkt = wolneMiejsce(baza.Position - baza.CFrame.LookVector * 9 - Vector3.new(0, WYS, 0), 2) or baza.Position
	g.root.AssemblyLinearVelocity = Vector3.zero
	g.postac:PivotTo(CFrame.new(punkt + Vector3.new(0, 4, 0)) * baza.CFrame.Rotation)
end

----------------------------------------------------------------- wrogowie (jak w brzuchu: niewidzialna kula z HP, wyglad rysuje NosWalkaKlient)

local wrogowie, chmury = {}, {}
local WYJSCIE = 0.6
local dodaj -- postep zadania, nizej

local function peknij(model)
	if not wrogowie[model] then return end
	wrogowie[model] = nil
	model:SetAttribute("Martwy", true)
	task.delay(0.3, model.Destroy, model)
end
local function wyczyscWrogow()
	for model in table.clone(wrogowie) do peknij(model) end
	table.clear(chmury)
end

local function stworz(rodzaj, ziemia, teraz)
	local cfg = table.clone(Dane.WIRUSY[rodzaj])
	local r = cfg.Srednica / 2
	local model = Instance.new("Model")
	model.Name = if rodzaj == "jelitowy" then "Gut bacteria" else "Intestine bacteria " .. rodzaj
	model:SetAttribute("Rodzaj", rodzaj)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.one * cfg.Srednica
	root.Position = ziemia - Vector3.new(0, r, 0)
	root.Transparency, root.Anchored = 1, true
	root.CanCollide, root.CanTouch = false, false
	root.Parent = model
	model.PrimaryPart = root
	local hum = Instance.new("Humanoid")
	hum.EvaluateStateMachine, hum.RequiresNeck, hum.BreakJointsOnDeath = false, false, false
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.MaxHealth, hum.Health = cfg.HP, cfg.HP
	hum.Parent = model
	hum.HealthChanged:Connect(function(hp)
		if hp > 0 or not wrogowie[model] then return end
		peknij(model)
		if faza == "zadanie" and przystanek().typ == "fala" then dodaj(1) end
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

local function zacznijSzarze(w, cel)
	local Z = Dane.SZARZA
	local punkt = przewidz(cel, Z.Nadyma * 0.6) or cel.root.Position
	local d = (punkt - w.poz) * PLASKO
	if d.Magnitude < 1 then return false end
	local kier, dl = d.Unit, math.min(d.Magnitude + Z.Dalej, Z.Maks)
	local sciana = workspace:Raycast(w.poz, kier * (dl + w.r), sciany)
	if sciana then dl = sciana.Distance - w.r end
	if dl < 4 then return false end
	w.szarza = { kier = kier, dl = dl, s = 0, gazO = Z.CoChmura / 2, rusza = os.clock() + Z.Nadyma, trafieni = {} }
	w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
	pokaz("Szarza", w.poz - Vector3.new(0, w.r, 0), kier, dl, Z.Nadyma, w.r)
	return true
end
local function szarzuj(w, dt, teraz)
	local Z, sz = Dane.SZARZA, w.szarza
	if teraz < sz.rusza then return end
	if sz.s >= sz.dl then -- wypuscil caly gaz i chwile odpoczywa
		if teraz > sz.koniec + Z.Odpoczynek then
			w.szarza = nil
			w.nastepny, w.sprawdz, w.bylo = teraz + w.cfg.Przerwa, teraz + 5, w.poz
		end
		return
	end
	if sz.s == 0 then pokaz("Pierd", w.poz, 0.8, 1.5) end
	local krok = math.min(Z.Predkosc * dt, sz.dl - sz.s)
	sz.s += krok
	w.poz += sz.kier * krok
	local ziemia = workspace:Raycast(w.poz + Vector3.new(0, 1, 0), Vector3.new(0, -w.r - 6, 0), sciany)
	if ziemia then w.poz = Vector3.new(w.poz.X, ziemia.Position.Y + w.r + 0.2, w.poz.Z) end
	w.root.Position = w.poz
	for gracz, g in gracze do
		local d = g.root.Position - w.poz
		if sz.trafieni[gracz] or niewidzialny(g) or (d * PLASKO).Magnitude > w.r + 1.5 or math.abs(d.Y) > w.r + 2.5 then continue end
		sz.trafieni[gracz] = true
		if zran(gracz, g, Z.Boli, teraz) then
			local bok = Vector3.new(-sz.kier.Z, 0, sz.kier.X)
			if d:Dot(bok) < 0 then bok = -bok end
			brzuchEfekty:FireClient(gracz, "Rzut", (bok + sz.kier * 0.5).Unit * Z.Odrzut + Vector3.new(0, 16, 0))
		end
	end
	if ziemia and sz.s >= sz.gazO then
		sz.gazO += Z.CoChmura
		table.insert(chmury, { punkt = ziemia.Position, r = Z.R, doKiedy = teraz + Z.Chmura, tyk = teraz + 0.5 })
		pokaz("Chmura", ziemia.Position, Z.R, Z.Chmura)
	end
	if sz.s >= sz.dl then sz.koniec = teraz end
end
local function pilnujChmur(teraz)
	for i = #chmury, 1, -1 do
		local c = chmury[i]
		if teraz > c.doKiedy then
			table.remove(chmury, i)
		elseif teraz >= c.tyk then
			c.tyk = teraz + 0.5
			wKole(c.punkt, c.r - 0.6, function(_, g)
				if g.root.Position.Y - c.punkt.Y < 4 and not niewidzialny(g) then g.hum:TakeDamage(Dane.SZARZA.ChmuraBoli) end
			end)
		end
	end
end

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
	if faza == "jazda" then
		local d = w.poz - baza.Position
		if v > 7 and (d * PLASKO).Magnitude < 5 + w.r and math.abs(d.Y) < 8 then -- rozjechany
			pokaz("Plask", w.poz)
			dodajPunkty(J.Plask)
			return peknij(w.model)
		end
		if d:Dot(baza.CFrame.LookVector) < -25 then return peknij(w.model) end
	end
	if not cel or (dystans > Dane.WROGOWIE.Zgubiony and doNiewidzialnego <= Dane.WROGOWIE.Zgubiony) then -- obok jest tylko niewidzialny: krazy
		if w.szarza then return szarzuj(w, dt, teraz) end -- konczy zaczeta szarze
		w.zamachDo, w.cfg.Predkosc = nil, w.bieg
		w.sprawdz, w.bylo = teraz + 5, w.poz
		if odKogo then
			w.pokoj = w.pokoj or Pokoje.pokoj(w.poz) -- zostaje w swoim pokoju
			Ruch.krazy(w, odKogo, dt, teraz, sciany, los, function(p)
				return Pokoje.pokoj(p + Vector3.new(0, 1, 0)) == w.pokoj
			end, wrogowie)
			odScian(w)
			w.root.Position = w.poz
		end
		return
	end
	w.pokoj = nil
	Ruch.dosc(w)
	local celPoz = cel.root.Position
	if w.zamachDo then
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
	if w.szarza then return szarzuj(w, dt, teraz) end
	local blisko = w.cfg.Zasieg
	if dystans > Dane.WROGOWIE.Zgubiony then return peknij(w.model) end
	if teraz >= w.sprawdz then
		if dystans > blisko + 2 and (w.poz - w.bylo).Magnitude < 3 then return peknij(w.model) end
		w.sprawdz, w.bylo = teraz + 5, w.poz
	end
	local widzi = dystans <= blisko and not workspace:Raycast(w.poz, celPoz - w.poz, sciany)
	if widzi and w.rodzaj == "jelitowy" then
		if teraz >= w.nastepny and zacznijSzarze(w, cel) then return end
		if dystans < 12 then return end
	elseif widzi then
		if teraz >= w.nastepny then
			w.zamachDo = teraz + Nos.ZAMACH
			w.model:SetAttribute("Zamach", workspace:GetServerTimeNow())
			return
		end
		if dystans <= w.r + 2.5 then return end
	end
	Ruch.krok(w, celPoz + Vector3.new(0, w.r - 1.5, 0), dt, teraz, sciany)
	for _, inny in wrogowie do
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
	if (faza ~= "zadanie" and faza ~= "jazda") or teraz < nastepnyWrog then return end
	local typ = przystanek().typ
	local cfg = if faza == "jazda" then W.Jazda elseif typ == "fala" then W.Fala elseif typ == "final" then W.Final else W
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
	for _ in wrogowie do ile += 1 end
	if ile >= cfg.Naraz + W.NaGracza * (ilu - 1) then
		nastepnyWrog = teraz + cfg.Co / 2
		return
	end
	local rodzaj = W.Kolejnosc[kolejny % #W.Kolejnosc + 1]
	local r = Dane.WIRUSY[rodzaj].Srednica / 2
	local ziemia
	if faza == "jazda" then
		local tam = s + W.Jazda.Przed
		if tam > przystanek().sZator - 15 then return end
		local lewo, prawo = granice(tam)
		local h = workspace:Raycast((Dane.rama(tam) * CFrame.new(los:NextNumber(lewo, prawo), 5, 0)).Position, Vector3.new(0, -10, 0), sciany)
		ziemia = h and h.Position
		if rodzaj == "jelitowy" then rodzaj = "3" end -- na trasie nie ma miejsca na szarze
	else
		ziemia = miejsceWPokoju(r, cele[los:NextInteger(1, #cele)].root.Position, W.Od, W.Do)
	end
	if not ziemia then return end
	stworz(rodzaj, ziemia, teraz)
	kolejny += 1
	nastepnyWrog = teraz + cfg.Co
end

----------------------------------------------------------------- rzeczy na podlodze i na trasie

local lezace = {} -- [model] = { rodzaj, punkt, znika, s, u }
local function poloz(wzor, punkt, wys, dane)
	local m = wzory[wzor]:Clone()
	for _, c in m:GetDescendants() do
		if c:IsA("BasePart") then c.Anchored = true end
	end
	m:PivotTo(CFrame.new(punkt + Vector3.new(0, wys, 0)) * CFrame.Angles(0, los:NextNumber(0, 6), 0))
	CollectionService:AddTag(m, "JelitaRzecz") -- klient kreci i podskakuje
	dane.punkt, dane.wzor = punkt, wzor
	lezace[m] = dane
	m.Parent = rzeczy
	return m
end
local function zabierz(m)
	lezace[m] = nil
	m:Destroy()
end
local function wyczyscRzeczy()
	table.clear(lezace)
	rzeczy:ClearAllChildren()
end
local function ileLezy(wzor)
	local n = 0
	for _, d in lezace do
		if not wzor or d.wzor == wzor then n += 1 end
	end
	return n
end

local RESZTKI = { "kukurydza", "groszek", "fasola", "marchew" }
local function rozlozTrase(od, dokad)
	wyczyscRzeczy()
	zTrasy = 0
	local n = od + 24
	local komorkaO = n + Dane.ZAKAZANIE.CoTrasy / 2
	while n < dokad - 16 do
		local lewo, prawo = granice(n)
		lewo, prawo = math.max(lewo, -9), math.min(prawo, 9)
		local rama = Dane.rama(n)
		local function daj(wzor, uu, wys)
			local h = workspace:Raycast((rama * CFrame.new(uu, 5, 0)).Position, Vector3.new(0, -10, 0), sciany)
			if h then poloz(wzor, h.Position, wys, { s = n, u = uu, rodzaj = if wzor == "pestka" or wzor == "komorka" then wzor else "resztka" }) end
		end
		local a = los:NextNumber(lewo, prawo)
		if n >= komorkaO then
			komorkaO += Dane.ZAKAZANIE.CoTrasy
			daj("komorka", a, 0)
		elseif los:NextNumber() < J.Resztek or prawo - lewo < 7 then
			daj(RESZTKI[los:NextInteger(1, #RESZTKI)], a, 1.6)
		else -- pestka z jednej strony, jedzenie z drugiej
			local srodek = (lewo + prawo) / 2
			daj("pestka", a, 2.4)
			if los:NextNumber() < J.ObokPestki then daj(RESZTKI[los:NextInteger(1, #RESZTKI)], if a > srodek then lewo else prawo, 1.6) end
		end
		n += J.Co
	end
end

----------------------------------------------------------------- spadajaca fasola

local function zrzuc(g, wzor, cfg)
	local punkt, luz
	if los:NextNumber() < cfg.Celnie then punkt = przewidz(g, cfg.Czas) else punkt = obok(g, cfg.Rozrzut) end
	punkt, luz = wolneMiejsce(punkt, cfg.R + 1)
	if not punkt then return end
	local mniej = luz / (cfg.R + 1)
	local r = cfg.R * mniej
	efekt("Spada", wzor, punkt, podSufit(punkt), cfg.Czas, cfg.Skala * mniej, r)
	task.delay(cfg.Czas, function()
		wKole(punkt, r, function(gracz, gg)
			if zran(gracz, gg, cfg.Boli, os.clock()) then pokaz("Trzes", 0.8) end
		end)
	end)
end

----------------------------------------------------------------- zadania

local zad -- { typ, cel, zrobione, ... } tylko w fazie "zadanie"
local zatory = {} -- [nr] = kopia modelu
for _, z in level.Zatory:GetChildren() do zatory[tonumber(z.Name)] = z:Clone() end
local koniecZadania -- nizej

local zTrasy = 0 -- komorki zakazone w czasie tej jazdy
local function pokazZakazenie()
	local z = zad
	stan:SetAttribute("Zakazone", z and z.zakazone or 0)
	stan:SetAttribute("CelZakaz", z and z.celZakaz or 0)
	-- caly pasek jelit: kazdy przystanek to rowna czesc
	local czesc = if z then z.zakazone / z.celZakaz elseif stan:GetAttribute("Zaliczony") then 1 else 0
	stan:SetAttribute("Zakazenie", math.floor((etap - 1 + czesc) / #Dane.PRZYSTANKI * 100 + 0.5))
end
local function chora(punkt)
	local m = wzory.komorkaChora:Clone()
	m:PivotTo(CFrame.new(punkt) * CFrame.Angles(0, los:NextNumber(0, 6), 0))
	m.Parent = komorki
	pokaz("Zakazona", punkt)
end
local sprawdzKoniec -- nizej
local function polozKomorke(punkt)
	local Z = Dane.ZAKAZANIE
	local m = wzory.komorka:Clone()
	local patrzy = (baza.Position - punkt) * PLASKO
	m:PivotTo(if patrzy.Magnitude > 1 then CFrame.lookAlong(punkt, patrzy) else CFrame.new(punkt))
	m.Parent = komorki
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText = "Infect", "Healthy cell"
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = Z.Trzymaj, Z.Zasieg, false
	pr.Parent = m.PrimaryPart
	pr.Triggered:Connect(function(gracz)
		if not m.Parent or not zad or not gracze[gracz] then return end
		m:Destroy()
		chora(punkt)
		zad.zakazone += 1
		pokazZakazenie()
		if zad.zakazone >= zad.celZakaz then
			if zad.gotowe then sprawdzKoniec() else oglos(Dane.TEKST.Zakazone) end
		end
	end)
end
local function pilnujKomorek(teraz) -- najwyzej 2 naraz (wiecej, gdy graczy jest wiecej)
	if zad.polozone >= zad.celZakaz or teraz < zad.komorkaO then return end
	local Z = Dane.ZAKAZANIE
	if zad.polozone - zad.zakazone >= Z.Naraz + ileGraczy() - 1 then
		zad.komorkaO = teraz + Z.Co
		return
	end
	zad.komorkaO = teraz + 1
	local punkt = miejsceWPokoju(2.4, nil, Z.Od, Z.Do)
	if not punkt then return end
	for _, m in komorki:GetChildren() do
		if (m:GetPivot().Position - punkt).Magnitude < 7 then return end
	end
	polozKomorke(punkt)
	zad.polozone += 1
end

local function pokazPostep()
	stan:SetAttribute("Zrobione", zad and math.floor(zad.zrobione) or 0)
	stan:SetAttribute("Cel", zad and zad.cel or 0)
end
function dodaj(ile)
	if not zad or zad.gotowe then return end
	zad.zrobione = math.min(zad.zrobione + ile, zad.cel)
	pokazPostep()
	if zad.zrobione >= zad.cel then
		zad.gotowe = true
		sprawdzKoniec()
	end
end

local function nakarm(m, d) -- rzecz leci do kupy
	pokaz("Lot", d.wzor, m:GetPivot().Position)
	zabierz(m)
	dodajPunkty(1)
	dodaj(1)
end
local function coChwile(teraz, ile, wzor) -- dokladanie rzeczy: najwyzej Naraz, co Odstep sekund
	local e = przystanek()
	if ileLezy(wzor) >= math.min(e.Naraz + ileGraczy() - 1, ile or math.huge) or teraz < (zad.nastepna or 0) then return false end
	zad.nastepna = teraz + e.Odstep
	return true
end
local function dotyka(d, r)
	for gracz, g in gracze do
		local x = g.root.Position - d.punkt
		if (x * PLASKO).Magnitude < r and x.Y > -2 and x.Y < 9 then return gracz, g end
	end
	return nil
end

local function oddajNiesione(gracz)
	local g = gracze[gracz]
	if g and g.niesie then g.niesie:Destroy() end
	if g then g.niesie = nil end
	gracz:SetAttribute("NiesieKupa", nil)
end

local ZDROWA, CHORA = Color3.fromRGB(110, 200, 255), Color3.fromRGB(120, 200, 60)
local zacznij = { -- raz, na poczatku zadania
	kolonie = function()
		zad.kolonie = {}
		local rama = Dane.rama(przystanek().s)
		for k, q in { Vector3.new(-9, 3, 10), Vector3.new(9, 3, 10), Vector3.new(-9, 3, -12), Vector3.new(9, 3, -12) } do
			local srodek = (rama * CFrame.new(q)).Position
			local h = workspace:Raycast(srodek, Vector3.new(0, -10, 0), sciany)
			local m = wzory.kolonia:Clone()
			m.Name = "Kolonia" .. k
			m:PivotTo(CFrame.new(if h then h.Position else srodek - Vector3.new(0, 3, 0)))
			m.Parent = rzeczy
			zad.kolonie[k] = { m = m, punkt = m:GetPivot().Position, ile = 0 }
		end
	end,
	korek = function()
		local e, z = przystanek(), level.Zatory[tostring(etap)]
		local hum = Instance.new("Humanoid")
		hum.EvaluateStateMachine, hum.RequiresNeck, hum.BreakJointsOnDeath = false, false, false
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.MaxHealth = (e.HP + e.HPNaGracza * (ileGraczy() - 1)) * (1 - zad.bonus)
		hum.Health = hum.MaxHealth
		hum.Parent = z
		zad.hum = hum
		hum.HealthChanged:Connect(function(hp)
			if zad and zad.hum == hum then dodaj((1 - math.max(hp, 0) / hum.MaxHealth) * zad.cel - zad.zrobione) end
		end)
	end,
}

local tyk = { -- co 0,1 s
	zbierz = function(teraz)
		local e = przystanek()
		if coChwile(teraz, zad.cel - zad.zrobione) then
			local punkt = miejsceWPokoju(1.2)
			if punkt then poloz(e.Wzory[los:NextInteger(1, #e.Wzory)], punkt, 1.6, {}) else zad.nastepna = 0 end
		end
		for m, d in table.clone(lezace) do
			if zad and not zad.gotowe and dotyka(d, 3.6) then nakarm(m, d) end
		end
	end,
	nies = function(teraz)
		local e = przystanek()
		if coChwile(teraz) then
			local punkt = miejsceWPokoju(1.2, nil, 18, 45)
			if punkt then poloz(e.Wzory[1], punkt, 1.6, {}) else zad.nastepna = 0 end
		end
		for m, d in table.clone(lezace) do
			local gracz, g = dotyka(d, 3.6)
			if not gracz or g.niesie then continue end
			zabierz(m)
			local n = wzory[d.wzor]:Clone()
			n:ScaleTo(0.8)
			for _, c in n:GetChildren() do
				local spoina = Instance.new("Weld")
				spoina.Part0, spoina.Part1, spoina.C0 = g.root, c, CFrame.new(0, 3.4, 0) * c.CFrame
				spoina.Parent = c
				c.Massless, c.Anchored = true, false
			end
			n.Name = "Niesie"
			n.Parent = g.postac
			g.niesie = n
			gracz:SetAttribute("NiesieKupa", true)
		end
		for gracz, g in gracze do
			if g.niesie and zad and ((g.root.Position - baza.Position) * PLASKO).Magnitude < 9 then
				pokaz("Lot", e.Wzory[1], g.root.Position + Vector3.new(0, 3, 0))
				oddajNiesione(gracz)
				g.hum.Health = math.min(g.hum.Health + 10, g.hum.MaxHealth)
				dodajPunkty(1)
				dodaj(1)
			end
		end
	end,
	nerwy = function(teraz)
		if not coChwile(teraz, zad.cel - zad.zrobione) then return end
		local e = przystanek()
		local punkt = miejsceWPokoju(2, nil, 14, 45)
		if not punkt then zad.nastepna = 0 return end
		local m = poloz("nerw", punkt, 1.8, {})
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText, pr.ObjectText = "Infect", "Nerve"
		pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = e.Trzymaj, 9, false
		pr.Parent = m.PrimaryPart
		pr.Triggered:Connect(function(gracz)
			if not lezace[m] or not gracze[gracz] then return end
			pokaz("Nerw", punkt)
			zabierz(m)
			dodaj(1)
		end)
	end,
	babelki = function(teraz)
		local e = przystanek()
		if coChwile(teraz, nil, "babelek") then
			local punkt = miejsceWPokoju(2)
			if punkt then poloz("babelek", punkt, 2.8, { znika = teraz + e.Znika }) else zad.nastepna = 0 end
		end
		for m, d in table.clone(lezace) do
			local gracz = d.wzor == "babelek" and dotyka(d, 4)
			if gracz and zad then
				pokaz("Pierd", d.punkt, 0.9, 1)
				zabierz(m)
				brzuchEfekty:FireClient(gracz, "Rzut", Vector3.new(0, 62, 0))
				dodaj(e.NaBabelek or 1)
			elseif d.znika and teraz > d.znika then
				zabierz(m)
			end
		end
	end,
	poslaniec = function(teraz)
		local e = przystanek()
		if zad.model or teraz < (zad.nastepna or 0) then return end
		local punkt = miejsceWPokoju(1.5, nil, 14, 40)
		if not punkt then return end
		local m = Instance.new("Part") -- niewidzialny srodek, wyglad plynnie rysuje klient
		m.Name, m.Shape, m.Size = "Poslaniec", Enum.PartType.Ball, Vector3.one * 3
		m.Position = punkt + Vector3.new(0, 1.8, 0)
		m.Transparency, m.Anchored, m.CanCollide, m.CanTouch, m.CanQuery = 1, true, false, false, false
		CollectionService:AddTag(m, "JelitaPoslaniec")
		m.Parent = rzeczy
		zad.model = m
		zad.ucieka = { poz = m.Position, r = 1.5, cfg = { Predkosc = e.Predkosc }, strona = 1, utknelaOd = teraz, bylo = m.Position }
	end,
	kolonie = function()
		local suma = 0
		for _, k in zad.kolonie do
			if k.ile < 1 and dotyka(k, 5) then
				k.ile = math.min(k.ile + 0.1 / przystanek().Stoj, 1)
				for _, c in k.m:GetChildren() do
					if c.Name == "skora" then c.Color = ZDROWA:Lerp(CHORA, k.ile) end
				end
				k.m.napis.tekst.Text = if k.ile < 1 then math.floor(k.ile * 100) .. "%" else "INFECTED"
				if k.ile >= 1 then pokaz("Zakazona", k.punkt) end
			end
			suma += k.ile
		end
		if suma >= 3.999 then dodaj(zad.cel) else dodaj(suma / 4 * zad.cel - zad.zrobione) end
	end,
}
tyk.final = function(teraz)
	if punkty >= Dane.KUPA.Final then tyk.babelki(teraz) end -- babelki przyspieszaja gaz, wiec za mala kupa ich nie dostaje
	if zad and not zad.gotowe then dodaj(przystanek().NaSekunde * 0.1) end
end
-- za mala kupa: w ostatnim pokoju lezy jedzenie, takze gdy gaz jest juz zebrany, a zostaly komorki
local function karmPrzedWystrzalem(teraz)
	local zaMala = punkty < Dane.KUPA.Final
	local jedzenia = 0
	for m, d in table.clone(lezace) do
		if d.wzor == "babelek" then continue end
		jedzenia += 1
		if dotyka(d, 3.6) then
			pokaz("Lot", d.wzor, d.punkt + Vector3.new(0, 1.6, 0))
			zabierz(m)
			dodajPunkty(Dane.KUPA.Resztka)
		end
	end
	if zaMala and punkty >= Dane.KUPA.Final then return oglos(Dane.TEKST.Dosc) end
	if zaMala and jedzenia < 3 and teraz > (zad.jedzenieO or 0) then
		zad.jedzenieO = teraz + 1.5
		local punkt = miejsceWPokoju(1.2)
		if punkt then poloz(RESZTKI[los:NextInteger(1, #RESZTKI)], punkt, 1.6, {}) end
	end
end

-- biala komorka z wiadomoscia ucieka od najblizszego gracza
local function uciekaj(dt, teraz)
	local w, e = zad.ucieka, przystanek()
	if not w or not zad.model or not zad.model.Parent then return end
	local blisko, naj = nil, math.huge
	for _, g in gracze do
		local d = (g.root.Position - w.poz).Magnitude
		if d < naj then blisko, naj = g, d end
	end
	if not blisko then return end
	if ((blisko.root.Position - w.poz) * PLASKO).Magnitude < 4.2 and naj < 8 then
		pokaz("Zakazona", w.poz)
		zad.model:Destroy()
		zad.model, zad.ucieka, zad.nastepna = nil, nil, teraz + 1.5
		return dodaj(1)
	end
	if naj > e.Ucieka then return end
	local od = (w.poz - blisko.root.Position) * PLASKO
	od = if od.Magnitude > 0.1 then od.Unit else Vector3.xAxis
	local cel = w.poz + od * 9
	local h = workspace:Raycast(w.poz, od * 7, sciany)
	if h then cel = w.poz + (od + h.Normal * PLASKO * 0.9 + Vector3.new(-od.Z, 0, od.X) * w.strona).Unit * 9 end -- skreca przy scianie
	if teraz - w.utknelaOd > 1 then
		if (w.poz - w.bylo).Magnitude < 3 then w.strona = -w.strona end
		w.utknelaOd, w.bylo = teraz, w.poz
	end
	local stare = w.poz
	Ruch.krok(w, cel, dt, teraz, sciany)
	odScian(w)
	-- biega tylko po podlodze: z gorki spada, a na sciane ani wysoki prog nie wejdzie
	w.poz = Vector3.new(w.poz.X, math.min(w.poz.Y, stare.Y + 1), w.poz.Z)
	local ziemia = workspace:Raycast(w.poz + Vector3.new(0, 1.5, 0), Vector3.new(0, -40, 0), sciany)
	local wys = ziemia and ziemia.Position.Y + w.r + 0.2
	if not wys or wys > stare.Y + 2 or ziemia.Normal.Y < 0.5 or Pokoje.pokoj(w.poz) ~= e.pokoj then
		w.poz = stare
		w.strona = -w.strona
	else
		w.poz = Vector3.new(w.poz.X, math.max(wys, w.poz.Y - 40 * dt), w.poz.Z)
	end
	zad.model.Position = w.poz
end

----------------------------------------------------------------- wydarzenia

local wydarzenie, nastepneWydarzenie = nil, math.huge
local worek = {}
local tykWydarzenia = {
	gaz = function(cfg)
		local kat = los:NextNumber(0, 2 * math.pi)
		pokaz("Pierd", nil, 1, 0.7)
		efekt("Wiatr", Vector3.new(math.cos(kat), 0, math.sin(kat)) * cfg.Sila, cfg.Dmucha)
	end,
	jedzenie = function(cfg)
		for _, g in gracze do zrzuc(g, "fasola", cfg) end
	end,
	alarm = function()
		local W = Dane.WROGOWIE
		local ktory = {}
		for _, g in gracze do table.insert(ktory, g) end
		if #ktory == 0 then return end
		local rodzaj = if los:NextNumber() < 0.25 then "4" else "3"
		local ziemia = miejsceWPokoju(Dane.WIRUSY[rodzaj].Srednica / 2, ktory[los:NextInteger(1, #ktory)].root.Position, W.Od, W.Do)
		if ziemia then stworz(rodzaj, ziemia, os.clock()) end
	end,
	wybuchy = function(cfg)
		for _, g in gracze do
			local punkt, r = wolneMiejsce(przewidz(g, cfg.Czas), cfg.R)
			if not punkt then continue end
			efekt("Gejzer", punkt, cfg.Czas, r, Color3.fromRGB(160, 235, 80))
			task.delay(cfg.Czas, function()
				wKole(punkt, r, function(gracz, gg)
					if zran(gracz, gg, cfg.Boli, os.clock()) then brzuchEfekty:FireClient(gracz, "Rzut", Vector3.new(0, cfg.Wyrzut, 0)) end
				end)
			end)
		end
	end,
}
local function pilnujWydarzen(teraz)
	if faza ~= "zadanie" then
		wydarzenie = nil
		return
	end
	if wydarzenie then
		local cfg = Dane.WYDARZENIA[wydarzenie.nazwa]
		if teraz > wydarzenie.doKiedy then
			wydarzenie = nil
			nastepneWydarzenie = teraz + los:NextNumber(Dane.PRZERWA[1], Dane.PRZERWA[2])
		elseif teraz >= wydarzenie.tyk then
			wydarzenie.tyk = teraz + cfg.Co
			tykWydarzenia[wydarzenie.nazwa](cfg)
		end
	elseif teraz >= nastepneWydarzenie then
		if #worek == 0 then
			for nazwa in Dane.WYDARZENIA do table.insert(worek, nazwa) end
			los:Shuffle(worek)
		end
		local nazwa = table.remove(worek)
		wydarzenie = { nazwa = nazwa, doKiedy = teraz + Dane.WYDARZENIA[nazwa].Trwa, tyk = teraz + 1 }
		oglos(Dane.WYDARZENIA[nazwa].Napis)
	end
end

----------------------------------------------------------------- potki

local wzoryPotek = {} -- kopie od razu na starcie, bo podniesiona potka znika z ziemi
for _, skad in { "Potki", "Boksy z potkami" } do -- dluzsze wersje stoja w boksach na arenie
	local m = workspace:WaitForChild(skad, 10)
	for _, potka in if m then m:GetDescendants() else {} do
		if potka:IsA("Model") and potka:GetAttribute("Moc") then wzoryPotek[potka.Name] = potka:Clone() end
	end
end
local potki = {} -- [potka] = true, leza na podlodze
local potkiNa = {} -- [nr przystanku] = true, gdy dochodzi tam nowa potka
local czekaPotek, potkaOd = 0, nil

local function losujWage(lista)
	local suma = 0
	for _, x in lista do suma += x[2] end
	local traf = los:NextNumber() * suma
	for _, x in lista do
		traf -= x[2]
		if traf <= 0 then return x[1] end
	end
	return lista[#lista][1]
end
local function zabierzPotki() -- niepodniesione czekaja na nastepny przystanek
	for potka in potki do
		if potka.Parent then
			czekaPotek += 1
			potka:Destroy()
		end
	end
	table.clear(potki)
	potkaOd = nil
end
local function nowePotki()
	zabierzPotki()
	czekaPotek = 0
	table.clear(potkiNa)
	local nr = {}
	for i = 1, #Dane.PRZYSTANKI do nr[i] = i end
	los:Shuffle(nr)
	for i = 1, Dane.POTKI.Ile do potkiNa[nr[i]] = true end
end
local function pilnujPotek(teraz)
	local P = Dane.POTKI
	if czekaPotek <= 0 then return end
	potkaOd = potkaOd or teraz + los:NextNumber(P.CoOd, P.CoDo)
	if teraz < potkaOd then return end
	local punkt = miejsceWPokoju(2.5, nil, 10, 36)
	if not punkt then
		potkaOd = teraz + 2 -- ciasno: nastepna proba za chwile
		return
	end
	potkaOd = nil
	czekaPotek -= 1
	local moc, poziom = P.Moce[los:NextInteger(1, #P.Moce)], losujWage(P.Poziomy)
	local nazwa = "Potka" .. moc .. poziom
	local wzor, dluzej = wzoryPotek[nazwa], ""
	if moc ~= "Health" and los:NextNumber() < P.Dluzej then -- Health leczy od razu, wiec nie ma dluzszej wersji
		local czas = losujWage(P.Czasy)
		local dlugi = wzoryPotek[nazwa .. "_" .. czas .. "s"]
		if dlugi then wzor, dluzej = dlugi, (" (%d SECONDS)"):format(czas) end
	end
	if not wzor then return warn("JelitaSerwer: brak potki " .. nazwa) end
	local potka = wzor:Clone()
	potka:SetAttribute("Odnowienie", 1e9) -- po podniesieniu nie wraca
	potka:PivotTo(CFrame.new(punkt + Vector3.new(0, 0.34 + 1.26 * wzor:GetScale(), 0)) * wzor:GetPivot().Rotation)
	potki[potka] = true
	potka.Parent = folder
	local T, pokoj = Dane.TEKST.Potka, Pokoje.POKOJE and Pokoje.POKOJE[przystanek().pokoj]
	oglos({ T[1]:format(moc:upper(), poziom, dluzej), T[2]:format(pokoj and pokoj.nazwa or "this room"), T[3] })
end

----------------------------------------------------------------- przebieg

local zacznijZadanie -- nizej
local odS, odPunkty = 14, Dane.KUPA.Start -- skad i z iloma punktami ruszyla ostatnia jazda
local odjazdO, bonkDo, bonkOd, zrywDo
local finalDo

local function wsiadajcie(ile, bezNapisu)
	ustawFaze("wsiadaj")
	odjazdO = os.clock() + ile
	wsadzWszystkich()
	if not bezNapisu then oglos(Dane.TEKST.Gotowe) end
end

local function rozbij(nr)
	local z = level.Zatory:FindFirstChild(tostring(nr))
	if not z then return end
	pokaz("Rozwal", z.PrimaryPart.Position, z:GetExtentsSize().Y / 2)
	z:Destroy()
end

local zwieracz = {} -- [kulka] = CFrame zamkniety
for _, d in jelita["23 odbytnica"]:GetDescendants() do
	if d.Name == "zwieracz" and d:IsA("BasePart") then zwieracz[d] = d.CFrame end
end
local function ustawZwieracz(otwarty)
	for k, cf in zwieracz do
		local bok = Vector3.new(0, cf.Y + 403, cf.Z - 78)
		bok = if bok.Magnitude > 0.1 then bok.Unit else Vector3.yAxis
		local cel = if otwarty then CFrame.new(Vector3.new(cf.X, -403, 78) + bok * (12 + k.Size.Y / 2)) else cf
		k.CanCollide = not otwarty
		TweenService:Create(k, TweenInfo.new(0.6, Enum.EasingStyle.Back), { CFrame = cel }):Play()
	end
end

-- przystanek jest skonczony, gdy zrobione jest zadanie i zakazone sa komorki
function sprawdzKoniec()
	if zad.zakazone >= zad.celZakaz then return koniecZadania() end
	wyczyscRzeczy()
	for gracz in gracze do oddajNiesione(gracz) end
	oglos(Dane.TEKST.Zakaz)
end

-- kupa sie rozpada: gina wszyscy, a po chwili jest nowa
local function rozpad(tekst, potem)
	ustawFaze("rozpad")
	v, uv, zrywDo = 0, 0, nil
	wyczyscRzeczy()
	wyczyscWrogow()
	pokaz("Rozpad")
	oglos(tekst)
	for gracz, g in table.clone(gracze) do
		oddajNiesione(gracz)
		zsiadz(gracz, g, true)
		g.hum.Health = 0
	end
	local ta = kupa
	ta.Parent = nil -- rozpadla sie, wiec na chwile znika
	task.delay(Dane.KUPA.Wraca, function()
		if kupa ~= ta then return end -- w tym czasie level zaczal sie od nowa
		ta.Parent = level
		baza:SetNetworkOwner(nil)
		if faza == "rozpad" then potem() end
	end)
end

function koniecZadania()
	local typ = zad.typ
	if typ == "final" and punkty < Dane.KUPA.Final then
		zad, wydarzenie = nil, nil
		pokazPostep()
		return rozpad(Dane.TEKST.Mala, function() zacznijZadanie(true) end)
	end
	stan:SetAttribute("Zaliczony", true)
	zad = nil
	pokazPostep()
	pokazZakazenie()
	wydarzenie = nil
	wyczyscRzeczy()
	wyczyscWrogow()
	zabierzPotki()
	for gracz in gracze do oddajNiesione(gracz) end
	pokaz("Brawo")
	if typ == "korek" then
		rozbij(etap)
		oglos(Dane.TEKST.Rozbity)
		task.wait(1.5)
		if faza ~= "zadanie" then return end
	end
	wsiadajcie(if typ == "final" then J.PrzedWystrzalem else J.Wsiadanie, typ == "final" or typ == "korek")
	if typ == "final" then oglos(Dane.TEKST.Final) end
end

function zacznijZadanie(znowu) -- znowu: komorki sa juz zakazone
	local e, teraz = przystanek(), os.clock()
	local bonus = Dane.BONUS * math.clamp(punkty / Dane.ROZMIAR.Punkty, 0, 1)
	if e.typ == "final" or e.typ == "kolonie" then bonus = 0 end
	local ile = e.Ile + e.NaGracza * (ileGraczy() - 1)
	zad = { typ = e.typ, zrobione = 0, bonus = bonus, cel = if e.typ == "korek" then ile else math.max(math.ceil(ile * (1 - bonus)), 1) }
	local Z = Dane.ZAKAZANIE
	zad.celZakaz = math.max(Z.Ile + Z.NaGracza * (ileGraczy() - 1) - math.min(zTrasy, Z.ZTrasy), 1)
	zad.zakazone, zad.polozone, zad.komorkaO = 0, 0, teraz + 2
	if znowu then zad.zakazone, zad.polozone = zad.celZakaz, zad.celZakaz end
	if e.typ == "final" then -- od razu wiadomo, czy kupa jest dosc duza
		local ta, napis = zad, if punkty < Dane.KUPA.Final then Dane.TEKST.Uwaga else Dane.TEKST.Dosc
		task.delay(5, function()
			if zad == ta then oglos(napis) end
		end)
	end
	zTrasy = 0
	if potkiNa[etap] then
		potkiNa[etap] = nil
		czekaPotek += 1
	end
	ustawFaze("zadanie")
	pokazPostep()
	pokazZakazenie()
	oglos(e.Napis)
	nastepnyWrog = teraz + 4
	nastepneWydarzenie = teraz + 15
	if zacznij[e.typ] then zacznij[e.typ](teraz) end
end

local function odjazd()
	wsadzWszystkich()
	for _, g in gracze do
		if g.hum.Health > 0 then g.hum.Health = g.hum.MaxHealth end
	end
	v, uv = 0, 0
	odS, odPunkty = s, math.max(punkty, Dane.KUPA.Start)
	if faza == "wsiadaj" and etap == #Dane.PRZYSTANKI and stan:GetAttribute("Wystrzal") then
		ustawFaze("final")
		ustawZwieracz(true)
		pokaz("Pierd", nil, 1.6, 0.45)
		pokaz("Wystrzal")
		return
	end
	ustawFaze("jazda")
	nastepnyWrog = os.clock() + 4
	rozlozTrase(s, przystanek().sZator)
end

-- jazda dojechala do nastepnego zatoru: odbija sie i cofa na przystanek
local function bonk()
	ustawFaze("bonk")
	wyczyscRzeczy()
	wyczyscWrogow()
	pokaz("Bonk")
	oglos(Dane.TEKST.Bonk)
	bonkOd, bonkDo = s, os.clock() + 1.6
end

-- Nagroda raz na gracza: skrobak poziomu 3 (daje i ulepsza KamienSerwer) i troche mocniejsze plucie (NosWalkaSerwer).
-- Atrybuty sa na graczu, wiec nagroda nie znika po smierci.
local function nagrodz(gracz)
	if gracz:GetAttribute("PrzeszedlJelita") then return end
	gracz:SetAttribute("PrzeszedlJelita", true)
	gracz:SetAttribute("PoziomSkrobaka", math.max(gracz:GetAttribute("PoziomSkrobaka") or 1, 3))
	powiedz(gracz, Dane.TEKST.Skrobak)
	powiedz(gracz, Dane.TEKST.Wirus)
end

local function koniec()
	ustawFaze("koniec")
	v, uv = 0, 0
	for gracz, g in gracze do zsiadz(gracz, g, true) end
	pokaz("Final")
	oglos(Dane.TEKST.Koniec)
	for gracz in gracze do nagrodz(gracz) end
	for gracz in zginal do nagrodz(gracz) end -- kto akurat zginal, tez przeszedl
end

local pokojJazdy
local function jedz(dt, teraz)
	if faza == "bonk" then
		local a = 1 - math.clamp((bonkDo - teraz) / 1.6, 0, 1)
		s = bonkOd + (przystanek().s - bonkOd) * (1 - (1 - a) ^ 3)
		u *= math.exp(-3 * dt)
		uv = 0
		if a >= 1 then
			for gracz, g in gracze do zsiadz(gracz, g, true) end
			zacznijZadanie()
		end
	elseif faza == "jazda" or faza == "final" then
		if not ktosSiedzi() then v = 0 return end
		local final = faza == "final"
		local pokojTeraz = Dane.POKOJE_JAZDY[pokojJazdy or 0] or {}
		local chce = if final then J.Wystrzal else J.Predkosc + math.min(punkty * J.NaPunkt, J.NaPunktMaks)
		if zrywDo and teraz < zrywDo then chce *= J.Zryw end
		v += (chce - v) * (1 - math.exp(-(if final then 1.2 else 1.6) * dt))
		local ster, ile = 0, 0
		for _, gracz in miejsca do
			local g = gracze[gracz]
			if g then ster += g.ster or 0 ile += 1 end
		end
		ster = if ile > 0 then ster / ile else 0
		uv += (ster * J.Skret - uv) * (1 - math.exp(-(if pokojTeraz.slisko then 1.6 else 7) * dt))
		s += v * dt
		local lewo, prawo = granice(s)
		local nowe = math.clamp(u + uv * dt, math.min(lewo, u), math.max(prawo, u))
		-- w waskim miejscu kupa sama wraca na srodek
		if nowe < lewo then nowe = math.min(nowe + 12 * dt, lewo) elseif nowe > prawo then nowe = math.max(nowe - 12 * dt, prawo) end
		u = nowe
		if final then
			if s >= Dane.DLUGOSC - 14 then koniec() end
		elseif s >= przystanek().sZator - 9 then
			bonk()
		else
			for m, d in table.clone(lezace) do
				if d.s < s - 14 then
					zabierz(m)
				elseif math.abs(d.s - s) < 4 and math.abs(d.u - u) < (if d.rodzaj == "pestka" then 4.6 elseif d.rodzaj == "resztka" then J.ZasiegResztki else 5.4) then
					if d.rodzaj == "pestka" then
						dodajPunkty(J.Pestka)
						if punkty <= 0 then
							return rozpad(Dane.TEKST.Rozpad, function()
								s, u = odS, 0
								dodajPunkty(odPunkty)
								wsiadajcie(J.Wsiadanie, true)
							end)
						end
						v *= 0.35
						zrywDo = nil
						pokaz("Au", d.punkt)
						zabierz(m)
					elseif d.rodzaj == "komorka" then
						zTrasy += 1
						zabierz(m)
						chora(d.punkt)
						dodajPunkty(1)
						zrywDo = teraz + J.ZrywTrwa
						pokaz("Zryw")
					else
						pokaz("Lot", d.wzor, d.punkt + Vector3.new(0, 1.6, 0))
						dodajPunkty(J.Resztka)
						zabierz(m)
					end
				end
			end
		end
	end
end

----------------------------------------------------------------- start, reset, petla

local function reset()
	for gracz, g in gracze do
		zsiadz(gracz, g, true)
		oddajNiesione(gracz)
	end
	table.clear(miejsca)
	zad, wydarzenie, zrywDo = nil, nil, nil
	pokazPostep()
	wyczyscRzeczy()
	wyczyscWrogow()
	komorki:ClearAllChildren()
	level.Zatory:ClearAllChildren()
	for _, z in zatory do z:Clone().Parent = level.Zatory end
	ustawZwieracz(false)
	table.clear(powitani)
	etap, punkty = 1, Dane.KUPA.Start
	s, u, v, uv = 14, 0, 0, 0
	stan:SetAttribute("Etap", 1)
	stan:SetAttribute("Wystrzal", nil)
	stan:SetAttribute("Ruszyl", nil)
	zbudujKupe()
	nowePotki()
	dodajPunkty(0)
	zTrasy = 0
	stan:SetAttribute("Zaliczony", nil)
	pokazZakazenie()
	ustawFaze("start")
end
reset()

ruch.OnServerEvent:Connect(function(gracz, co, ile)
	local g = gracze[gracz]
	if not g or not g.siedzi then return end
	if co == "Ster" and typeof(ile) == "number" and ile == ile then
		g.ster = math.clamp(ile, -1, 1)
	end
end)

local function rozbijAlboStrzelaj() -- koniec odliczania
	if etap == #Dane.PRZYSTANKI then
		if stan:GetAttribute("Zaliczony") then stan:SetAttribute("Wystrzal", true) end
		odjazd()
		return
	end
	if stan:GetAttribute("Ruszyl") and stan:GetAttribute("Zaliczony") then
		rozbij(etap)
		etap += 1
		stan:SetAttribute("Etap", etap)
		stan:SetAttribute("Zaliczony", nil)
		pokazZakazenie()
	end
	stan:SetAttribute("Ruszyl", true)
	odjazd()
end

-- SKIP PHASE z panelu admina (TeleportSerwer): czekanie -> jazda -> zadanie na przystanku, i tak do konca.
-- false, gdy level jest juz przejechany.
local pomin = Instance.new("BindableFunction")
pomin.Name = "PominJelita"
pomin.OnInvoke = function()
	if faza == "wsiadaj" then -- odjazd od razu
		odjazdO = os.clock()
	elseif faza == "jazda" then -- kupa jest juz przy zatorze i odbija sie na przystanek
		s, u, uv, zrywDo = przystanek().sZator - 9, 0, 0, nil
		dodajPunkty(Dane.KUPA.Pominieta) -- mniej wiecej tyle zbiera sie w czasie jazdy i zadania
		ustawKupe()
		bonk()
	elseif faza == "zadanie" then
		if zad then
			if zad.typ == "final" and punkty < Dane.KUPA.Final then dodajPunkty(Dane.KUPA.Final - punkty) end -- za mala kupa by sie rozpadla
			zad.gotowe, zad.zakazone = true, zad.celZakaz
			task.spawn(koniecZadania)
		end
	elseif faza == "final" then
		s, u, uv = Dane.DLUGOSC - 14, 0, 0
		ustawKupe()
		koniec()
	else
		return faza == "bonk" or faza == "rozpad"
	end
	return true
end
pomin.Parent = ServerStorage

-- Teleport i SKIP ORGAN z panelu admina: kto siedzi, musi najpierw zejsc, bo jest przyczepiony do kupy.
local zejdz = Instance.new("BindableFunction")
zejdz.Name = "ZejdzZKupy"
zejdz.OnInvoke = function(gracz)
	local g = gracze[gracz]
	if g then
		g.bezKupyDo = os.clock() + 3
		zsiadz(gracz, g, true)
	end
end
zejdz.Parent = ServerStorage

local pustoOd
local function sprawdzGraczy(teraz)
	for _, gracz in Players:GetPlayers() do
		local root, hum, postac = zywy(gracz)
		local pokoj = root and Pokoje.pokoj(root.Position)
		local g = gracze[gracz]
		if g and g.siedzi and root == g.root then pokoj = pokoj or g.pokoj end -- w czasie jazdy moze byc tuz za granica pokoju
		if not pokoj then
			if g then
				if not root then zginal[gracz] = teraz end
				oddajNiesione(gracz)
				zsiadz(gracz, g, root ~= nil and root == g.root)
				gracze[gracz] = nil
			end
			continue
		end
		if not g or g.root ~= root then
			if g then
				oddajNiesione(gracz)
				zsiadz(gracz, g, false)
			end
			g = { root = root, hum = hum, postac = postac, spokojDo = teraz + Dane.WROGOWIE.Spokoj, ster = 0, bezKupyDo = teraz + 1 }
			gracze[gracz] = g
			if zginal[gracz] then g.wrocO = teraz + 1.5 end
			zginal[gracz] = nil
			if not powitani[gracz] and faza ~= "koniec" then
				powitani[gracz] = true
				task.delay(3.5, function() if gracze[gracz] then powiedz(gracz, Dane.TEKST.Start) end end)
				task.delay(9, function() if gracze[gracz] then powiedz(gracz, Dane.TEKST.Start2) end end)
			end
			if faza == "start" then wsiadajcie(J.PierwszeWsiadanie, true) end
		end
		g.pokoj = pokoj
		if g.siedzi or faza == "koniec" or gracz:GetAttribute("PlucoWraca") then continue end
		local daleko = (root.Position - baza.Position).Magnitude
		if g.wrocO then -- po smierci wraca do kupy
			if teraz > g.wrocO then
				g.wrocO = nil
				if faza == "jazda" or faza == "final" or daleko > 60 then doKupy(gracz, g) end
			end
		elseif faza == "wsiadaj" or faza == "jazda" or faza == "final" then -- nikt nie wsiada sam: kazdy od razu siedzi
			if teraz >= g.bezKupyDo then
				usiadz(gracz)
				if daleko > 90 then powiedz(gracz, Dane.TEKST.Dogon) end
			end
		elseif daleko > 90 and Dane.najblizej(root.Position) < s - 70 then -- zostal z tylu
			g.zTyluOd = g.zTyluOd or teraz
			if teraz - g.zTyluOd > 4 then
				g.zTyluOd = nil
				doKupy(gracz, g)
				powiedz(gracz, Dane.TEKST.Dogon)
			end
		else
			g.zTyluOd = nil
		end
	end
	for gracz, kiedy in zginal do
		if gracz:GetAttribute("OdrodzenieDo") then
			zginal[gracz] = teraz -- moze sie jeszcze odrodzic za Robuxy
		elseif teraz - kiedy > 20 then
			zginal[gracz] = nil
		end
	end
	-- skonczony level zaczyna sie od nowa dla kogos, kto go jeszcze nie przeszedl, takze gdy inni jeszcze tu sa
	if faza == "koniec" then
		for gracz in gracze do
			if gracz:GetAttribute("PrzeszedlJelita") then continue end
			reset()
			table.clear(gracze) -- za chwile wejda na nowo i zobacza zadanie
			return
		end
	end
	if next(gracze) then
		pustoOd = nil
		return
	end
	pustoOd = pustoOd or teraz
	if teraz - pustoOd > 2 and next(wrogowie) then wyczyscWrogow() end
	if teraz - pustoOd > 25 and faza ~= "start" and faza ~= "koniec" then reset() end
end

Players.PlayerRemoving:Connect(function(gracz)
	local g = gracze[gracz]
	if g then zsiadz(gracz, g, false) end
	gracze[gracz], powitani[gracz], nietykalnyDo[gracz], zginal[gracz] = nil, nil, nil, nil
end)

local zapas, sprawdzOd = 0, 0
RunService.Heartbeat:Connect(function(dt)
	local teraz = os.clock()
	if teraz >= sprawdzOd then
		sprawdzOd = teraz + 0.1
		sprawdzGraczy(teraz)
		if faza == "wsiadaj" and next(gracze) then
			if teraz >= odjazdO and ktosSiedzi() then rozbijAlboStrzelaj() end
		elseif faza == "zadanie" and next(gracze) then
			local robi = zad and not zad.gotowe and tyk[zad.typ] -- fala i korek ida same
			if zad and zad.typ == "final" then karmPrzedWystrzalem(teraz) end
			if robi then robi(teraz) end
			if zad then pilnujKomorek(teraz) end
			if zad then pilnujPotek(teraz) end
		elseif faza == "jazda" then
			pokojJazdy = Pokoje.pokoj(baza.Position)
			local kruszy = (Dane.POKOJE_JAZDY[pokojJazdy or 0] or {}).kruszy
			if kruszy and punkty > 5 then dodajPunkty(-kruszy * 0.1) end
		end
		if zad or faza ~= "zadanie" then
			pilnujWydarzen(teraz)
			wypuszczaj(teraz)
		end
		pilnujChmur(teraz)
	end
	if not next(gracze) then return end
	jedz(math.min(dt, 0.1), teraz)
	ustawKupe()
	zapas += dt
	if zapas < 1 / 30 then return end
	local krok = math.min(zapas, 0.1)
	zapas = 0
	for _, w in wrogowie do ruszaj(w, krok, teraz) end
	if zad and zad.typ == "poslaniec" and not zad.gotowe then uciekaj(krok, teraz) end
end)
