-- StarterPlayerScripts.KrwiobiegKlient (LocalScript)
-- Krwinki, zastawki, tratwy, prad krwi, biala krwinka i swiatlo. Wszystko liczone lokalnie,
-- ruchome przeszkody wynikaja z czasu serwera, wiec kazdy gracz widzi je tak samo.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local D = require(RS:WaitForChild("KrwiobiegDane"))
local wzory = RS:WaitForChild("KrwiobiegWzory")
local W_KRWINKA = wzory:WaitForChild("krwinka")
local W_PLYTKA = wzory:WaitForChild("plytka")
local W_LIMFOCYT = wzory:WaitForChild("limfocyt")
local W_PLATEK = wzory:WaitForChild("platek zastawki")
local W_BIALA = wzory:WaitForChild("biala krwinka")

local folder = Instance.new("Folder")
folder.Name = "Krwiobieg (lokalne)"
folder.Parent = workspace

local OKNO = 170 -- krwinki istnieja tylko tyle studow od gracza wzdluz naczynia
local ILE = UserInputService.PreferredInput == Enum.PreferredInput.Touch and 90 or 170
local DALEKO = CFrame.new(0, -400, 0)
-- krwinki wyplywaja z rury na podjazd w sali wejsciowej i gasna, zanim dotra do podlogi
local GASNIE_OD, GASNIE_DO = 112, 97
local JASNA, CIEMNA = Color3.fromRGB(205, 30, 26), Color3.fromRGB(122, 16, 28) -- z tlenem / bez tlenu
local kapDol, kapGora = D.Znacznik.kapilaraDol, D.Znacznik.kapilaraGora
local rng = Random.new()

local function klon(wzor)
	local c = wzor:Clone()
	for _, p in (c:IsA("BasePart") and { c } or c:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		end
	end
	c.Parent = folder
	return c
end

-- KRWINKI ------------------------------------------------------------------
local czesci, stan, cele = {}, {}, {}
for i = 1, ILE do
	local rodzaj = i % 45 == 0 and "limfocyt" or i % 9 == 0 and "plytka" or "krwinka"
	local c = klon(rodzaj == "limfocyt" and W_LIMFOCYT or rodzaj == "plytka" and W_PLYTKA or W_KRWINKA)
	if rodzaj == "krwinka" then c.Size *= rng:NextNumber(0.88, 1.1) end
	czesci[i] = c
	stan[i] = {
		s = rng:NextNumber(-OKNO, OKNO), okno = true,
		ro = math.sqrt(rng:NextNumber()) * 0.95, kat = rng:NextNumber(0, math.pi * 2),
		obrot = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
		os = rng:NextUnitVector(), tempo = rng:NextNumber(0.4, 1.5),
		polowa = c.Size.Magnitude / 3, los = rng:NextNumber(), czerwona = rodzaj == "krwinka", rodzaj = rodzaj,
		-- najdalszy punkt od srodka: tyle miejsca krwinka zajmuje przy kazdym obrocie
		zasieg = rodzaj == "limfocyt" and c.Size.X / 2 or Vector2.new(c.Size.X, c.Size.Y).Magnitude / 2,
	}
end

-- Kapilara: krwinki ida gesiego, kazda wypelnia prawie cale naczynie
local KOLEJKA, ODSTEP = 16, 10
local kolejka, kolejkaCF = {}, {}
for i = 1, KOLEJKA do
	local c = klon(W_KRWINKA)
	c.Size = Vector3.new(6.6, 2, 6.6)
	kolejka[i] = c
end

-- 0 = bez tlenu (zyla), 1 = z tlenem (tetnica); krwinka oddaje tlen w kapilarze
local function tlen(s)
	return math.clamp((s - kapDol) / (kapGora - kapDol), 0, 1)
end

-- krwinki oplywaja gracza i kamere zamiast przez nie przenikac
local function odsun(p, od, r)
	local d = p - od
	local m = d.Magnitude
	return (m < r and m > 0.05) and od + d / m * r or p
end

-- wysokosc podlogi wzgledem srodka naczynia, mierzona raz na kazdy stud trasy
local promienDna = RaycastParams.new()
promienDna.FilterType = Enum.RaycastFilterType.Include
promienDna.FilterDescendantsInstances = { workspace:WaitForChild("Krwiobieg"):WaitForChild("Podloga") }
local dnoCache = {}
local function dnoY(s, r)
	local i = math.round(s)
	local y = dnoCache[i]
	if not y then
		local rama = D.Rama(i)
		local hit = workspace:Raycast(rama * Vector3.new(0, r * 0.8, 0), -rama.UpVector * r * 2, promienDna)
		if not hit then return -0.74 * r end
		y = rama:PointToObjectSpace(hit.Position).Y
		dnoCache[i] = y
	end
	return y
end

-- brzegi bocznych wnek wystaja do srodka naczynia: strona 1 = prawo, -1 = lewo
local WNEKI = { { s = D.Znacznik.wneka1, strona = 1 }, { s = D.Znacznik.wneka2, strona = -1 } }
local WNEKA_DL, WNEKA_X = 15, 3.8

-- trzyma krwinke w swietle naczynia: nad podloga i z dala od scian
local function wNaczyniu(s, x, y, zasieg)
	local r = D.Promien(s)
	local lim = math.max(r - zasieg - (r < 5 and 0.7 or 0.3), 0)
	local dol = r > 12 and -lim or dnoY(s, r) + zasieg + 0.1
	y = math.clamp(y, math.min(dol, lim), lim)
	local bok = math.sqrt(math.max(lim * lim - y * y, 0))
	x = math.clamp(x, -bok, bok)
	for _, w in WNEKI do
		if math.abs(s - w.s) < WNEKA_DL then x = w.strona * math.min(x * w.strona, WNEKA_X - zasieg) end
	end
	return x, y
end

-- odepchniecie od gracza i kamery, ale nigdy w sciane. Gdy brakuje miejsca, krwinka blednie.
-- Zwraca pozycje i przezroczystosc
local function omin(p, s, zasieg, kam, rKam, root, rRoot)
	local q = odsun(p, kam, rKam)
	if root then q = odsun(q, root.Position, rRoot) end
	if q == p then return p, 0 end
	local lok = D.Rama(s):PointToObjectSpace(q)
	local s2 = math.clamp(s - lok.Z, 0, D.DLUGOSC)
	local x, y = wNaczyniu(s2, lok.X, lok.Y, zasieg)
	q = D.Rama(s2) * Vector3.new(x, y, 0)
	local v = math.clamp((rKam - (q - kam).Magnitude) / (rKam * 0.4), 0, 1)
	if root then v = math.max(v, math.clamp((rRoot - (q - root.Position).Magnitude) / (rRoot * 0.4), 0, 1)) end
	return q, math.round(v * 20) / 20
end

-- krwinka miedzy kamera a graczem robi sie przezroczysta
local przezr = {}
local function odslon(czesc, p, promien, kam, root, blado, s)
	local v = blado
	if s then -- blednie na obu koncach trasy, zamiast nagle znikac
		local konce = math.max((GASNIE_OD - s) / (GASNIE_OD - GASNIE_DO), (s - (D.DLUGOSC - 18)) / 16)
		v = math.max(v, math.round(math.clamp(konce, 0, 1) * 20) / 20)
	end
	if root then
		local ab = root.Position - kam
		local u = math.clamp((p - kam):Dot(ab) / math.max(ab:Dot(ab), 0.01), 0, 1)
		if u < 0.95 and (kam + ab * u - p).Magnitude < promien + 1 then v = math.max(v, 0.8) end
	end
	if przezr[czesc] ~= v then
		przezr[czesc] = v
		czesc.LocalTransparencyModifier = v
	end
end

-- biale komorki nie omijaja gracza: dotkniecie zabiera HP
local trafienie = RS:WaitForChild("KrwiobiegTrafienie")
local ostatnieTrafienie = 0
local function niewidzialny(root) -- Invisibility z panelu admina: krwinki go nie dotykaja
	return root.Parent ~= nil and root.Parent:GetAttribute("AdminInvisible") == true
end
local function dotknij(k, p, root)
	if niewidzialny(root) then return end
	if (p - root.Position).Magnitude > k.polowa + 2 or os.clock() - ostatnieTrafienie < 0.9 then return end
	ostatnieTrafienie = os.clock()
	trafienie:FireServer(k.rodzaj)
	k.s -= OKNO -- komorka po trafieniu znika i wraca daleko od gracza
end

local kolejkaFaza = 0
local function ruszKrwinki(dt, t, sGracz, kam, root)
	local puls = D.Puls(t)
	for i, k in stan do
		if k.okno then
			k.s += sGracz
			k.okno = false
		end
		local strefa = D.Strefa(k.s)
		-- srodkiem naczynia krew plynie najszybciej, przy scianie prawie stoi
		k.s -= D.STREFY[strefa].krew * (0.35 + 1.1 * (1 - k.ro * k.ro)) * (0.6 + 1.1 * puls) * dt
		k.s = sGracz - OKNO + (k.s - sGracz + OKNO) % (2 * OKNO)
		local s = k.s
		local r = D.Promien(s)
		if s <= GASNIE_DO or s >= D.DLUGOSC - 2 or strefa == "kapilara" or k.los > math.max((r / 9) ^ 2, 0.25) then
			cele[i] = DALEKO
		else
			local zasieg = math.max(r - k.polowa - 0.4, 0) * k.ro
			local x, y = math.cos(k.kat) * zasieg, math.sin(k.kat) * zasieg
			if s < 112 then y = math.min(y, 1.5) end -- podjazd w sali wejsciowej
			x, y = wNaczyniu(s, x, y, k.zasieg)
			local p = D.Rama(s) * Vector3.new(x, y, 0)
			if r > 12 and p.Y > D.OSOCZE_Y - 1.2 then
				p = Vector3.new(p.X, D.OSOCZE_Y - 1 - k.los * 4, p.Z)
			end
			local blado
			p, blado = omin(p, s, k.zasieg, kam, 5, k.czerwona and root or nil, 3.6)
			if root and not k.czerwona then dotknij(k, p, root) end
			k.obrot = CFrame.fromAxisAngle(k.os, k.tempo * (0.5 + puls) * dt) * k.obrot
			cele[i] = CFrame.new(p) * k.obrot
			odslon(czesci[i], p, k.polowa, kam, root, blado, s)
		end
		if k.czerwona then
			local stopien = math.round(tlen(s) * 4)
			if k.stopien ~= stopien then
				k.stopien = stopien
				czesci[i].Color = CIEMNA:Lerp(JASNA, stopien / 4)
			end
		end
	end
	workspace:BulkMoveTo(czesci, cele, Enum.BulkMoveMode.FireCFrameChanged)

	local blisko = sGracz > kapDol - OKNO and sGracz < kapGora + OKNO
	kolejkaFaza = (kolejkaFaza + (4 + 8 * puls) * dt) % (KOLEJKA * ODSTEP)
	for i, c in kolejka do
		local s = kapGora - (kolejkaFaza + i * ODSTEP) % (KOLEJKA * ODSTEP)
		if blisko and s > kapDol then
			local rama = D.Rama(s)
			local p, blado = omin(rama * Vector3.new(0, 1.2, 0), s, 3.5, kam, 6, root, 5)
			kolejkaCF[i] = CFrame.new(p) * rama.Rotation
				* CFrame.Angles(math.pi / 2 + math.sin(t + i) * 0.35, 0, math.cos(t * 0.8 + i * 2) * 0.3)
			c.Color = CIEMNA:Lerp(JASNA, tlen(s))
			odslon(c, p, 3.3, kam, root, blado)
		else
			kolejkaCF[i] = DALEKO
		end
	end
	workspace:BulkMoveTo(kolejka, kolejkaCF, Enum.BulkMoveMode.FireCFrameChanged)
end

-- ZASTAWKI -----------------------------------------------------------------
local zastawki = {}
for i, s in D.ZASTAWKI do
	local r = D.Promien(s)
	local rama = D.Rama(s)
	local z = { rama = rama, r = r, platki = {} }
	for strona = 1, 2 do
		local p = klon(W_PLATEK)
		p.Size = Vector3.new(r, 2 * r, r * 0.8)
		z.platki[strona] = p
	end
	local blokada = Instance.new("Part")
	blokada.Name = "blokada zastawki"
	blokada.Anchored, blokada.CanQuery, blokada.Transparency = true, false, 1
	blokada.Size = Vector3.new(2 * r, 2 * r, 1.5)
	blokada.CFrame = rama
	blokada.Parent = folder
	z.blokada = blokada
	zastawki[i] = z
end

local function ruszZastawki(t)
	for i, z in zastawki do
		local o = D.Otwarcie(i, t)
		for strona, p in z.platki do
			local bok = strona == 1 and 1 or -1
			-- zawias na scianie; platek odchyla sie z pradem i przywiera do sciany
			local zawias = z.rama * CFrame.new(bok * z.r, 0, 0) * CFrame.Angles(0, bok * math.rad(62) * o, 0)
			local obrot = strona == 1 and CFrame.identity or CFrame.Angles(0, 0, math.pi)
			p.CFrame = zawias * CFrame.new(-bok * z.r / 2, 0, z.r * 0.4) * obrot
		end
		z.blokada.CanCollide = o < 0.15
	end
end

-- TRATWY: wielkie krwinki niesione przez osocze -------------------------------
local tratwy = {}
local TORY, NA_TOR, T_PREDKOSC = { -8.5, 0, 8.5 }, 6, 2.5
for tor, x in TORY do
	for n = 1, NA_TOR do
		local c = klon(W_KRWINKA)
		c.Size = Vector3.new(12.5, 3, 12.5)
		c.CanCollide = true
		c.Color = CIEMNA:Lerp(JASNA, 0.25)
		c.Name = "tratwa"
		table.insert(tratwy, { czesc = c, x = x, faza = (n - 1) / NA_TOR + tor / NA_TOR / 3 })
	end
end
local zDol, zGora = D.ZATOKA.dol + 12, D.ZATOKA.gora - 6
local function ruszTratwy(t)
	local L = zGora - zDol
	for i, w in tratwy do
		local f = (w.faza + t * T_PREDKOSC / L) % 1
		local s = zGora - f * L
		local rama = D.Rama(s)
		local dir = rama.LookVector * Vector3.new(1, 0, 1)
		local zanurz = math.max(0, 0.06 - math.min(f, 1 - f)) / 0.06 * 5
		local waskie = math.clamp((D.Promien(s) - 6) / 14, 0, 1)
		local p = rama * Vector3.new(w.x * waskie, 0, 0)
		w.czesc.CFrame = CFrame.lookAlong(Vector3.new(p.X, D.OSOCZE_Y + 0.3 - zanurz + math.sin(t * 1.3 + i) * 0.25, p.Z), dir)
		w.czesc.AssemblyLinearVelocity = -dir.Unit * T_PREDKOSC
		w.czesc.CanCollide = zanurz < 2.5 -- zatopiona tratwa nie blokuje wyjscia z osocza
	end
end

-- PRAD: podloga stoi w miejscu (gracz sie nie slizga). Porywa tylko osocze w zatoce,
-- kto do niego wpadnie, tego znosi na poczatek zatoki -------------------------------
local dno = {}
local function dodajDno(p)
	dno[p] = p:GetAttribute("s")
end
CollectionService:GetInstanceAddedSignal("KrwiobiegDno"):Connect(dodajDno)
CollectionService:GetInstanceRemovedSignal("KrwiobiegDno"):Connect(function(p) dno[p] = nil end)
for _, p in CollectionService:GetTagged("KrwiobiegDno") do dodajDno(p) end

local function ruszPrad(t, sGracz)
	for p, s in dno do
		if math.abs(s - sGracz) < 30 then
			local v = 0
			if D.Pozycja(s).Y - D.Promien(s) < D.OSOCZE_Y - 3 then v = 22 end
			p.AssemblyLinearVelocity = -D.Rama(s).LookVector * v
		end
	end
end

-- BIALA KRWINKA ---------------------------------------------------------------
local biala = klon(W_BIALA)
local ostatniOdrzut = 0
local function ruszBiala(t, root)
	local cf, s = D.BialaKrwinka(t)
	biala:PivotTo(cf * CFrame.Angles(-(s / D.BIALA.promien), 0, 0))
	if root and not niewidzialny(root) and (root.Position - cf.Position).Magnitude < D.BIALA.promien + 1.8 and os.clock() - ostatniOdrzut > 1.2 then
		ostatniOdrzut = os.clock()
		local kier = (root.Position - cf.Position) * Vector3.new(1, 0, 1)
		kier = kier.Magnitude > 0.1 and kier.Unit or -cf.LookVector
		root:ApplyImpulse((kier * 18 + Vector3.yAxis * 12) * root.AssemblyMass)
	end
end

-- SWIATLO: w zamknietym naczyniu nie ma nieba, tylko cieply poblask ------------------
local atmosfera = Lighting:FindFirstChildOfClass("Atmosphere")
local zapis -- wartosci sprzed wejscia do naczynia
local sila = 0
local function ruszSwiatlo(dt, t, s, odl)
	local strefa = D.Strefa(s)
	local wSrodku = strefa ~= "rynna" and odl < D.Promien(s) + 3
	if wSrodku and not zapis then
		zapis = {
			ambient = Lighting.Ambient, dyfuzja = Lighting.EnvironmentDiffuseScale, odbicie = Lighting.EnvironmentSpecularScale,
			gestosc = atmosfera and atmosfera.Density,
		}
	end
	if not zapis then return end
	sila = math.clamp(sila + (wSrodku and dt or -dt) / 1.2, 0, 1)
	local cel = D.STREFY[strefa].kolor:Lerp(Color3.fromRGB(255, 225, 215), 0.6)
	local moc = 0.3 + 0.05 * D.Puls(t)
	cel = Color3.new(cel.R * moc, cel.G * moc, cel.B * moc)
	Lighting.Ambient = zapis.ambient:Lerp(cel, sila)
	Lighting.EnvironmentDiffuseScale = zapis.dyfuzja * (1 - sila)
	Lighting.EnvironmentSpecularScale = zapis.odbicie * (1 - 0.8 * sila)
	if atmosfera then atmosfera.Density = zapis.gestosc * (1 - sila) end
	if sila == 0 then zapis = nil end
end

-- PETLA -----------------------------------------------------------------------
local sGracz = D.Najblizszy(workspace.CurrentCamera.CFrame.Position)
local doPelnego = 0
RunService.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local t = workspace:GetServerTimeNow()
	local kam = workspace.CurrentCamera.CFrame.Position
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

	doPelnego -= dt
	local s, odl = D.Najblizszy(root and root.Position or kam, doPelnego > 0 and sGracz or nil)
	if doPelnego <= 0 then doPelnego = 1 end
	sGracz = s

	ruszSwiatlo(dt, t, s, odl)
	if odl > 130 then -- gracz w innej czesci ciala: nic nie liczymy
		folder.Parent = nil
		return
	end
	folder.Parent = workspace
	ruszKrwinki(dt, t, s, kam, root)
	ruszZastawki(t)
	ruszTratwy(t)
	ruszPrad(t, s)
	ruszBiala(t, root)
end)
