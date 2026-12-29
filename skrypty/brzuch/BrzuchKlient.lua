-- StarterPlayer.StarterPlayerScripts.BrzuchKlient (LocalScript)
-- Level w brzuchu "The Gum", strona gracza: przepis, znaczniki, spadajace jedzenie, wydarzenia, kwas, topnienie gumy, licznik burgerow.
-- Obrazenia i postep liczy BrzuchSerwer. Liczby i teksty: ReplicatedStorage.BrzuchDane.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("BrzuchDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local stan = ReplicatedStorage:WaitForChild("BrzuchStan")
local zdarzenie = ReplicatedStorage:WaitForChild("BrzuchZdarzenie")
local wzory = ReplicatedStorage:WaitForChild("BrzuchWzory")
local level = workspace:WaitForChild("BrzuchLevel")
local gracz = Players.LocalPlayer
local PLASKO = Vector3.new(1, 0, 1)
local LEZY = CFrame.Angles(0, 0, math.pi / 2)
local WODA = Color3.fromRGB(95, 175, 235)
local ZIELONY, ROZOWY = Color3.fromRGB(140, 255, 60), Color3.fromRGB(255, 120, 185)

local efekty = Instance.new("Folder")
efekty.Name = "BrzuchEfekty"
efekty.Parent = workspace

local function mojaPostac()
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return root end
	return nil
end

local function czesc(ksztalt, rozmiar, cf, kolor, przezroczystosc)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color = ksztalt, rozmiar, cf, kolor
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = przezroczystosc or 0
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Parent = efekty
	return p
end
local function krag(punkt, r, kolor, przezroczystosc)
	return czesc(Enum.PartType.Cylinder, Vector3.new(0.15, r * 2, r * 2), CFrame.new(punkt + Vector3.new(0, 0.12, 0)) * LEZY, kolor, przezroczystosc)
end

----------------------------------------------------------------- dzwiek, ciszej z daleka

local glosnik = Instance.new("AudioDeviceOutput")
glosnik.Name = "BrzuchDzwiek"
glosnik.Parent = efekty
local function dzwiek(plik)
	local a = Instance.new("AudioPlayer")
	a.Asset = plik
	a.Parent = efekty
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = a, glosnik
	w.Parent = a
	return function(glosnosc, szybkosc, miejsce)
		local root = mojaPostac()
		if miejsce and root then glosnosc *= math.clamp(1 - (root.Position - miejsce).Magnitude / 70, 0, 1) end
		if glosnosc < 0.03 then return end
		a.Volume, a.PlaybackSpeed, a.TimePosition = glosnosc, szybkosc, 0
		a:Play()
	end
end
local dzwSpadl = dzwiek("rbxasset://sounds/splat.wav")
local dzwPlusk = dzwiek("rbxasset://sounds/impact_water.mp3")
local dzwPeka = dzwiek(Pluca.ROZWALENIE)

local function rozprysk(punkt, kolor, ile, zasieg, rozmiar)
	for _ = 1, ile do
		local p = czesc(Enum.PartType.Ball, Vector3.one * rozmiar * (0.6 + math.random() * 0.8), CFrame.new(punkt), kolor)
		local kierunek = Vector3.new(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5) * zasieg * 2
		TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = punkt + kierunek, Size = Vector3.one * 0.05 }):Play()
		task.delay(0.6, p.Destroy, p)
	end
end

----------------------------------------------------------------- odrzut, wiatr i spowolnienie wlasnego gracza

local wBrzuchu = false
local trzesie = 0
local rzutV, rzutDo = Vector3.zero, 0
local wiatrV, wiatrDo = Vector3.zero, 0
local lepkiDo = 0

local function rzuc(v)
	local root = mojaPostac()
	if not root or root.Anchored then return end
	root.Parent:FindFirstChildOfClass("Humanoid"):ChangeState(Enum.HumanoidStateType.Jumping) -- inaczej BezSlizgania zatrzyma lot
	rzutV, rzutDo = v, os.clock() + 0.12
end

RunService.PreSimulation:Connect(function()
	local teraz = os.clock()
	if teraz > rzutDo and teraz > wiatrDo then return end
	local root = mojaPostac()
	if not root or root.Anchored then return end
	if teraz < rzutDo then
		root.AssemblyLinearVelocity = rzutV
	else
		local ruch = root.Parent:FindFirstChildOfClass("Humanoid").MoveDirection * 9
		root.AssemblyLinearVelocity = Vector3.new(wiatrV.X + ruch.X, root.AssemblyLinearVelocity.Y, wiatrV.Z + ruch.Z)
	end
end)

-- wolniejszy krok: klej, lod i zalana podloga. Szybszy: cukierki.
local zwolniony -- { hum, baza, nasza }
local function ustawTempo(ile)
	if zwolniony then
		local z = zwolniony
		if z.ile == ile and z.hum.Parent and z.hum.WalkSpeed == z.nasza then return end
		if z.hum.WalkSpeed == z.nasza then z.hum.WalkSpeed = z.baza end -- potka mogla ja zmienic
		zwolniony = nil
	end
	local root = mojaPostac()
	if ile == 1 or not root then return end
	local hum = root.Parent:FindFirstChildOfClass("Humanoid")
	zwolniony = { hum = hum, baza = hum.WalkSpeed, nasza = hum.WalkSpeed * ile, ile = ile }
	hum.WalkSpeed = zwolniony.nasza
	zwolniony.nasza = hum.WalkSpeed
end

----------------------------------------------------------------- spadajace jedzenie i rzuty

local spada, leci, kawalki = {}, {}, {}
local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { workspace:WaitForChild("Brzuch"), level }
sciany.RespectCanCollide = true

local function zacznijSpadac(wzor, punkt, wys, czas, skala, r)
	local model = wzory:WaitForChild(wzor):Clone()
	model:ScaleTo(skala)
	local pol = model:GetExtentsSize().Y / 2
	model:PivotTo(CFrame.new(punkt + Vector3.new(0, wys, 0)))
	model.Parent = efekty
	table.insert(spada, {
		model = model, punkt = punkt, wys = wys, czas = czas, r = r, pol = pol, t = 0,
		obrot = CFrame.Angles(0, math.random() * 6, 0), krec = (math.random() - 0.5) * 6,
	})
end

-- po upadku odpryskuja prawdziwe kawalki tego jedzenia
local function odprysnij(s)
	local czesci = s.model:GetChildren()
	for _ = 1, 7 do
		local wzor = czesci[math.random(#czesci)]
		if #kawalki >= 70 or not wzor:IsA("BasePart") then continue end
		local c = wzor:Clone()
		local najw = math.max(c.Size.X, c.Size.Y, c.Size.Z)
		c.Size *= math.min(0.4, 1.6 / najw)
		c.Position = s.punkt + Vector3.new(0, 1.5, 0)
		c.Parent = efekty
		local kat = math.random() * 6.28
		local bok = Vector3.new(math.cos(kat), 0, math.sin(kat))
		local sciana = workspace:Raycast(c.Position, bok * 22, sciany)
		local szybko = math.min(10 + math.random() * 14, if sciana then math.max(sciana.Distance - 1.5, 0) / 0.9 else 24) -- nie wleci w sciane
		table.insert(kawalki, { czesc = c, dol = s.punkt.Y + 0.3, t = 0,
			v = bok * szybko + Vector3.new(0, 20 + math.random() * 18, 0) })
	end
end
local function ruszajKawalki(dt)
	for i = #kawalki, 1, -1 do
		local k = kawalki[i]
		k.t += dt
		if k.t > 1.4 then
			k.czesc:Destroy()
			table.remove(kawalki, i)
		elseif k.czesc.Position.Y > k.dol or k.v.Y > 0 then
			k.v -= Vector3.new(0, 95 * dt, 0)
			k.czesc.CFrame = (k.czesc.CFrame + k.v * dt) * CFrame.Angles(7 * dt, 4 * dt, 0)
		end
	end
end

local function ruszajSpadajace(dt)
	for i = #spada, 1, -1 do
		local s = spada[i]
		s.t += dt
		local a = s.t / s.czas
		if a < 1 then
			local y = s.pol + s.wys * (1 - a * a)
			s.model:PivotTo(CFrame.new(s.punkt + Vector3.new(0, y, 0)) * s.obrot * CFrame.Angles(s.krec * (1 - a), 0, 0))
		elseif not s.lezy then
			s.lezy = true
			s.model:PivotTo(CFrame.new(s.punkt + Vector3.new(0, s.pol - 0.3, 0)) * s.obrot)
			odprysnij(s)
			dzwSpadl(0.9, 0.5 + math.random() * 0.15, s.punkt)
			local root = mojaPostac()
			if root then trzesie = math.max(trzesie, 0.6 * math.clamp(1 - (root.Position - s.punkt).Magnitude / 25, 0, 1)) end
		elseif s.t > s.czas + 0.9 then -- wsiaka w podloge
			local w = (s.t - s.czas - 0.9) / 0.5
			if w >= 1 then
				s.model:Destroy()
				table.remove(spada, i)
			else
				s.model:PivotTo(CFrame.new(s.punkt + Vector3.new(0, s.pol - 0.3 - w * (s.pol * 2 + 1), 0)) * s.obrot)
			end
		end
	end
	for i = #leci, 1, -1 do
		local l = leci[i]
		l.t += dt
		local a = l.t / l.czas
		if a >= 1 then
			rozprysk(l.dokad + Vector3.new(0, 0.5, 0), l.kolor, 9, l.r, 0.8)
			dzwPlusk(0.6, 1.2, l.dokad)
			l.kula:Destroy()
			table.remove(leci, i)
		else
			l.kula.Position = l.skad:Lerp(l.dokad, a) + Vector3.new(0, math.sin(a * math.pi) * l.luk, 0)
		end
	end
end

local function kaluza(punkt, r, czas, rodzaj)
	local ogien = rodzaj == "ogien"
	local k = krag(punkt, r, if ogien then Color3.fromRGB(255, 110, 20) else ZIELONY, if ogien then 0.45 else 0.25)
	if ogien then
		k.Material = Enum.Material.Neon
		local f = Instance.new("Fire")
		f.Size, f.Heat = r * 1.6, 6
		f.Parent = k
	end
	TweenService:Create(k, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, math.max(czas - 0.4, 0)), { Transparency = 1 }):Play()
	task.delay(czas, k.Destroy, k)
end

----------------------------------------------------------------- wydarzenia

local function slup(punkt, r, wys, kolor, przezr)
	return czesc(Enum.PartType.Cylinder, Vector3.new(wys, r * 2, r * 2), CFrame.new(punkt + Vector3.new(0, wys / 2, 0)) * LEZY, kolor, przezr)
end

-- woda leci z sufitu slupem i leje sie jeszcze chwile
local function wodospad(punkt, wys, czas, r, mleko)
	local kolor = if mleko then Color3.fromRGB(255, 252, 240) else WODA
	local s = slup(punkt + Vector3.new(0, wys - 1, 0), r * 0.8, 1, kolor, 0.3)
	local rdzen = slup(punkt + Vector3.new(0, wys - 1, 0), r * 0.45, 1, Color3.fromRGB(205, 235, 255), 0.35)
	for _, p in { s, rdzen } do
		TweenService:Create(p, TweenInfo.new(czas, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(wys, p.Size.Y, p.Size.Z), Position = punkt + Vector3.new(0, wys / 2, 0),
		}):Play()
		task.delay(czas + 1, function()
			TweenService:Create(p, TweenInfo.new(0.35), { Size = Vector3.new(1, p.Size.Y, p.Size.Z), Position = punkt, Transparency = 1 }):Play()
			task.delay(0.35, p.Destroy, p)
		end)
	end
	task.delay(czas, function()
		dzwPlusk(1, 0.6, punkt)
		rozprysk(punkt + Vector3.new(0, 1, 0), kolor, 10, r * 1.6, 1.2)
	end)
end

-- czlowiek spi: robi sie ciemno, a wirus gracza troche swieci
local noc = Instance.new("ColorCorrectionEffect")
noc.Name, noc.Enabled = "BrzuchNoc", false
noc.Parent = game:GetService("Lighting")
local lampka -- ginie razem z postacia, wtedy robi sie nowa
local jestNoc = false
local function ustawNoc(ma, root)
	if lampka and not (ma and lampka.Parent == root) then
		lampka:Destroy()
		lampka = nil
	end
	if ma and root and not lampka then
		lampka = Instance.new("PointLight")
		lampka.Range, lampka.Brightness, lampka.Color = 26, 2.5, Color3.fromRGB(255, 225, 170)
		lampka.Parent = root
	end
	if ma == jestNoc then return end
	jestNoc = ma
	noc.Enabled = true
	TweenService:Create(noc, TweenInfo.new(1), if ma then { Brightness = -0.22, TintColor = Color3.fromRGB(120, 130, 190) } else { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
end

local function gejzer(punkt, czas, r, kolor) -- bez koloru: cola
	local babelki = kolor or Color3.fromRGB(150, 85, 45)
	for i = 0, 5 do -- najpierw bulgocze pod nogami
		task.delay(i * czas / 6, rozprysk, punkt + Vector3.new((math.random() - 0.5) * r, 0.2, (math.random() - 0.5) * r), babelki, 2, 1.5, 0.7)
	end
	task.delay(czas, function()
		local s = slup(punkt, r * 0.6, 2, babelki, 0.25)
		TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(18, r * 1.2, r * 1.2), Position = punkt + Vector3.new(0, 9, 0) }):Play()
		task.delay(0.35, function()
			TweenService:Create(s, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			task.delay(0.4, s.Destroy, s)
		end)
		rozprysk(punkt + Vector3.new(0, 3, 0), Color3.fromRGB(245, 225, 195), 10, r * 1.5, 1.4)
		dzwPlusk(0.9, 1.3, punkt)
	end)
end

local function smugi(v, czas) -- zielone smugi pokazuja, w ktora strone wieje
	for i = 0, 11 do
		task.delay(i * czas / 12, function()
			local root = mojaPostac()
			if not root then return end
			local od = root.Position - v.Unit * 16 + Vector3.new(math.random(-14, 14), math.random(0, 9), math.random(-14, 14))
			local p = czesc(Enum.PartType.Block, Vector3.new(0.25, 0.25, 7), CFrame.lookAlong(od, v.Unit), Color3.fromRGB(190, 225, 120), 0.45)
			TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Linear), { CFrame = p.CFrame + v.Unit * 40, Transparency = 1 }):Play()
			task.delay(0.5, p.Destroy, p)
		end)
	end
end

local function fala(punkt, kolor) -- krag leku rozchodzi sie po podlodze
	local k = krag(punkt - Vector3.new(0, 4, 0), 4, kolor, 0.4)
	TweenService:Create(k, TweenInfo.new(1.2), { Size = Vector3.new(0.15, 130, 130), Transparency = 1 }):Play()
	task.delay(1.2, k.Destroy, k)
end

-- zalany pokoj: woda podnosi sie w pokoju, w ktorym stoi gracz
local powodz = czesc(Enum.PartType.Block, Vector3.one, CFrame.new(0, -1000, 0), WODA, 1)
powodz.Name = "Powodz"
local poziom = 0
local function rysujPowodz(dt)
	local cel = if stan:GetAttribute("Zdarzenie") == "woda" then Dane.WYDARZENIA.woda.Wysoko else 0
	poziom += math.clamp(cel - poziom, -1.2 * dt, 0.8 * dt)
	local root = mojaPostac()
	local nr = root and Pluca.brzuch(root.Position)
	if poziom < 0.05 or not nr then
		powodz.Transparency = 1
		return
	end
	local b = Pluca.BRZUCH[nr]
	powodz.Transparency = 0.45
	powodz.Size = Vector3.new(b.x1 - b.x0, 0.2, b.z1 - b.z0)
	powodz.Position = Vector3.new((b.x0 + b.x1) / 2, Dane.PODLOGA[nr] + poziom + math.sin(os.clock() * 2) * 0.12, (b.z0 + b.z1) / 2)
end

-- kwas leci z buzi do jeziora
local function wyplujDoJeziora(od, cel, nr)
	local kolor = Dane.KWASY[nr].kolor
	for i = 0, 17 do
		task.delay(i * 0.02, function()
			local p = czesc(Enum.PartType.Ball, Vector3.one * (0.6 + math.random() * 0.8), CFrame.new(od), kolor)
			local t, koniec = 0, cel + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 4
			local polaczenie
			polaczenie = RunService.RenderStepped:Connect(function(dt)
				t += dt / 0.55
				if t >= 1 then
					polaczenie:Disconnect()
					p:Destroy()
				else
					p.Position = od:Lerp(koniec, t) + Vector3.new(0, math.sin(t * math.pi) * 5, 0)
				end
			end)
		end)
	end
	task.delay(0.6, function()
		dzwPlusk(1, 0.7, cel)
		for i = 0, 3 do task.delay(i * 0.2, rozprysk, cel, kolor, 9, 8, 1.6) end
	end)
end

----------------------------------------------------------------- ekran

local gui = Instance.new("ScreenGui")
gui.Name = "BrzuchGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Enabled = false

local function napis(rodzic, rozmiar, pozycja, maks)
	local l = Instance.new("TextLabel")
	l.Size, l.Position = rozmiar, pozycja
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Text = ""
	local o = Instance.new("UIStroke")
	o.Thickness, o.Color = 2, Color3.fromRGB(60, 5, 15)
	o.Parent = l
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maks
	limit.Parent = l
	l.Parent = rodzic
	return l
end
local zadanie = napis(gui, UDim2.fromScale(0.7, 0.045), UDim2.fromScale(0.15, 0.062), 24)
local licznik = napis(gui, UDim2.fromScale(0.6, 0.06), UDim2.fromScale(0.2, 0.11), 34)
licznik.TextColor3 = Color3.fromRGB(255, 205, 70)

local WIERSZ = 27
local panel = Instance.new("Frame")
panel.Name = "Przepis"
panel.AnchorPoint = Vector2.new(0, 0.5)
panel.Position = UDim2.new(0, 12, 0.42, 0)
panel.Size = UDim2.fromOffset(236, 38 + WIERSZ * Dane.NA_RUNDE)
panel.BackgroundColor3 = Color3.fromRGB(45, 10, 18)
panel.BackgroundTransparency = 0.35
panel.BorderSizePixel = 0
panel.Parent = gui
local rog = Instance.new("UICorner")
rog.CornerRadius = UDim.new(0, 12)
rog.Parent = panel
local skala = Instance.new("UIScale")
skala.Parent = panel
local tytul = napis(panel, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 6), 20)
local wiersze = {}
for nr = 1, Dane.NA_RUNDE do
	local y = 32 + (nr - 1) * WIERSZ
	local kropka = Instance.new("Frame")
	kropka.Size, kropka.Position = UDim2.fromOffset(16, 16), UDim2.fromOffset(12, y + 4)
	kropka.BorderSizePixel = 0
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0.5, 0)
	r.Parent = kropka
	local ob = Instance.new("UIStroke")
	ob.Color, ob.Thickness = Color3.new(1, 1, 1), 1.5
	ob.Parent = kropka
	kropka.Parent = panel
	local l = napis(panel, UDim2.new(1, -44, 0, 22), UDim2.fromOffset(36, y + 1), 16)
	l.TextXAlignment = Enum.TextXAlignment.Left
	wiersze[nr] = { l = l, kropka = kropka }
end
gui.Parent = gracz:WaitForChild("PlayerGui")

-- znacznik w swiecie, widoczny przez sciany tylko wtedy, gdy trzeba tam isc
local function znacznik(tekst, kolor, zawsze, zasieg)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(170, 34)
	g.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	g.AlwaysOnTop = zawsze
	g.MaxDistance = zasieg
	g.ResetOnSpawn = false
	g.Enabled = false
	local l = napis(g, UDim2.fromScale(1, 1), UDim2.new(), 24)
	l.Text, l.TextColor3 = tekst, kolor
	g.Parent = gracz.PlayerGui
	return g
end
-- gdy dlugo nikt nic nie znalazl, swieci najblizsza kaluza kazdego brakujacego koloru. Widac ja przez sciany.
local swiatla = {}
for i = 1, Dane.NA_RUNDE do
	local plama = krag(Vector3.zero, 2.6, Color3.new(1, 1, 1), 1)
	local slup = czesc(Enum.PartType.Cylinder, Vector3.new(12, 2.4, 2.4), CFrame.new(), Color3.new(1, 1, 1), 1)
	plama.Material, slup.Material = Enum.Material.Neon, Enum.Material.Neon
	local h = Instance.new("Highlight")
	h.Adornee, h.DepthMode, h.Enabled = plama, Enum.HighlightDepthMode.AlwaysOnTop, false
	h.FillTransparency, h.OutlineColor = 0.1, Color3.new(1, 1, 1)
	h.Parent = plama
	TweenService:Create(h, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { FillTransparency = 0.7 }):Play()
	local l = znacznik("", Color3.new(1, 1, 1), true, 1000)
	l.Adornee = plama
	swiatla[i] = { plama = plama, slup = slup, h = h, l = l }
end
local function zaswiec(s, punkt, kwas) -- bez punktu gasi
	s.h.Enabled, s.l.Enabled = punkt ~= nil, punkt ~= nil
	s.plama.Transparency, s.slup.Transparency = if punkt then 0.2 else 1, if punkt then 0.65 else 1
	if not punkt then return end
	s.plama.CFrame = CFrame.new(punkt + Vector3.new(0, 0.3, 0)) * LEZY
	s.slup.CFrame = CFrame.new(punkt + Vector3.new(0, 6, 0)) * LEZY
	s.plama.Color, s.slup.Color, s.h.FillColor = kwas.kolor, kwas.kolor, kwas.kolor
	local napisKaluzy = s.l:FindFirstChildOfClass("TextLabel")
	napisKaluzy.Text, napisKaluzy.TextColor3 = string.upper(kwas.nazwa), kwas.kolor:Lerp(Color3.new(1, 1, 1), 0.35)
end
local doJeziora = znacznik("SPIT IT HERE", Color3.fromRGB(255, 240, 120), true, 1000)
local doGumy = znacznik("POUR IT ON THE GUM", ROZOWY, true, 1000)
local doTabletki = znacznik("SHOOT THE PILL", Color3.fromRGB(255, 120, 120), true, 1000)

----------------------------------------------------------------- guma

local function pilnujGumy(guma)
	guma:GetAttributeChangedSignal("Topi"):Connect(function() -- syczy i babelkuje
		local srodek = guma.PrimaryPart
		while wBrzuchu and srodek and srodek.Parent and not guma:GetAttribute("Pekla") do
			local r = srodek.Size.X / 2
			local bok = Vector3.new(math.random() - 0.5, math.random() * 0.6, math.random() - 0.5).Unit
			rozprysk(srodek.Position + bok * r, if math.random() < 0.5 then ROZOWY else Dane.SUPER_KOLOR, 6, 5, 1.2)
			dzwPlusk(0.5, 1.4 + math.random() * 0.4, srodek.Position)
			task.wait(0.25)
		end
	end)
	guma:GetAttributeChangedSignal("Pekla"):Connect(function()
		if not wBrzuchu then return end
		local p = guma:GetPivot().Position
		rozprysk(p, ROZOWY, 45, 16, 3)
		dzwPeka(1, 0.6)
		trzesie = 1
	end)
end
level.ChildAdded:Connect(function(d) if d.Name == "Guma" then pilnujGumy(d) end end)
if level:FindFirstChild("Guma") then pilnujGumy(level.Guma) end

----------------------------------------------------------------- zdarzenia z serwera

zdarzenie.OnClientEvent:Connect(function(co, a, b, c, d, e, f)
	if co == "Spada" then
		zacznijSpadac(a, b, c, d, e, f)
	elseif co == "Lob" then
		table.insert(leci, {
			skad = b, dokad = c, czas = d, r = e, t = 0, kolor = ZIELONY, luk = math.clamp((c - b).Magnitude * 0.3, 2, 9),
			kula = czesc(Enum.PartType.Ball, Vector3.one * 1.8, CFrame.new(b), ZIELONY, 0.1),
		})
	elseif co == "Kaluza" then
		kaluza(a, b, c, d)
	elseif co == "Trafiony" then
		trzesie = 0.9
		if a then lepkiDo = os.clock() + a end
	elseif co == "Rzut" then
		trzesie = 0.6
		rzuc(a)
	elseif co == "Wodospad" then
		wodospad(a, b, c, d, e)
	elseif co == "Popcorn" then
		rozprysk(a + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 240, 190), 16, 9, 1.5)
		dzwPeka(0.8, 1.7, a)
	elseif co == "Krok" then
		trzesie = 1
		dzwSpadl(0.7, 0.35)
		rzuc(a)
	elseif co == "Gejzer" then
		gejzer(a, b, c, d)
	elseif co == "Wiatr" then
		wiatrV, wiatrDo = a, os.clock() + b
		trzesie = 0.7
		smugi(a, b)
		dzwPeka(0.7, 0.35)
	elseif co == "Czkawka" then
		trzesie = 0.8
		dzwPeka(0.6, 1.5)
		rzuc(Vector3.new((math.random() - 0.5) * 24, a, (math.random() - 0.5) * 24))
	elseif co == "Lek" then
		fala(a, Color3.fromRGB(235, 255, 255))
	elseif co == "Pekla" then
		rozprysk(a, Color3.new(1, 1, 1), 22, 12, 2)
		dzwPeka(0.9, 0.9, a)
	elseif co == "Wypluj" then
		wyplujDoJeziora(a, b, c)
	end
end)

----------------------------------------------------------------- pasek HP sciany do jelit

local pasekSciany = znacznik("", Color3.new(1, 1, 1), true, 90)
pasekSciany.Size, pasekSciany.StudsOffsetWorldSpace = UDim2.fromOffset(260, 58), Vector3.new(-5, 5.5, 0)
local napisSciany = pasekSciany:FindFirstChildOfClass("TextLabel")
napisSciany.Size = UDim2.fromScale(1, 0.5)
local tloSciany = Instance.new("Frame")
tloSciany.Size, tloSciany.Position = UDim2.fromScale(1, 0.38), UDim2.fromScale(0, 0.58)
tloSciany.BackgroundColor3, tloSciany.BorderSizePixel = Color3.fromRGB(45, 15, 20), 0
Instance.new("UICorner").Parent = tloSciany
local pelnaSciana = Instance.new("Frame")
pelnaSciana.Size, pelnaSciana.BorderSizePixel = UDim2.fromScale(1, 1), 0
pelnaSciana.BackgroundColor3 = Color3.fromRGB(255, 60, 55)
Instance.new("UICorner").Parent = pelnaSciana
pelnaSciana.Parent = tloSciany
tloSciany.Parent = pasekSciany

local bylaSciana, byloHP
local function pokazHPSciany(root)
	local brzuch = workspace:FindFirstChild("Brzuch")
	local model = brzuch and brzuch:FindFirstChild("Sciana do jelit")
	local sciana = model and model.PrimaryPart
	pasekSciany.Adornee = sciana
	pasekSciany.Enabled = wBrzuchu and sciana ~= nil and gracz:GetAttribute("PrzeszedlOczy") == true
	if not sciana then return end
	local hp = model:GetAttribute("HP") or Dane.ZAPORA_HP
	if model == bylaSciana and hp < byloHP then -- trafiona
		local blisko = root and (root.Position - sciana.Position).Magnitude < 45
		if blisko then trzesie = math.max(trzesie, 0.35) end
		dzwPeka(0.6, 1.2 + (1 - hp / Dane.ZAPORA_HP) * 0.5, sciana.Position)
		tloSciany.BackgroundColor3 = Color3.new(1, 1, 1)
		TweenService:Create(tloSciany, TweenInfo.new(0.25), { BackgroundColor3 = Color3.fromRGB(45, 15, 20) }):Play()
	end
	if model ~= bylaSciana or hp ~= byloHP then
		napisSciany.Text = ("WALL: %d / %d HP"):format(hp, Dane.ZAPORA_HP)
		TweenService:Create(pelnaSciana, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.clamp(hp / Dane.ZAPORA_HP, 0, 1), 1) }):Play()
	end
	bylaSciana, byloHP = model, hp
end

----------------------------------------------------------------- co chwile: napisy, znaczniki, przyciski

local function odswiez()
	local root = mojaPostac()
	if root then wBrzuchu = Pluca.brzuch(root.Position) ~= nil end
	gui.Enabled = wBrzuchu
	pokazHPSciany(root)
	local faza = stan:GetAttribute("Faza")
	local niose = gracz:GetAttribute("NiesieSkladnik")
	local ladunki = gracz:GetAttribute("SuperKwas") or 0

	local jezioro = level:FindFirstChild("Jezioro")
	if jezioro then
		local wlej, nabierz = jezioro:FindFirstChild("Wlej"), jezioro:FindFirstChild("Nabierz")
		if wlej then wlej.Enabled = niose ~= nil and faza == "gra" end
		if nabierz then nabierz.Enabled = faza == "guma" and ladunki < Dane.LADUNKI and not (level:FindFirstChild("Guma") and level.Guma:GetAttribute("Topi")) end
	end
	local teraz = workspace:GetServerTimeNow()
	local co = stan:GetAttribute("Zdarzenie")
	ustawTempo(if not wBrzuchu then 1 elseif os.clock() < lepkiDo then 0.35 elseif co == "woda" then Dane.WYDARZENIA.woda.Wolniej elseif co == "cukierki" then Dane.WYDARZENIA.cukierki.Szybciej else 1)
	ustawNoc(wBrzuchu and co == "sen", root)
	doJeziora.Adornee = jezioro
	doJeziora.Enabled = wBrzuchu and jezioro ~= nil and ((faza == "gra" and niose ~= nil) or (faza == "guma" and ladunki == 0))
	doJeziora:FindFirstChildOfClass("TextLabel").Text = if faza == "guma" then "FILL UP HERE" else "SPIT IT HERE"
	local guma = level:FindFirstChild("Guma")
	local topi = guma ~= nil and guma:GetAttribute("Topi") == true
	if topi then doJeziora.Enabled = false end
	doGumy.Adornee = guma and guma.PrimaryPart
	doGumy.Enabled = wBrzuchu and guma ~= nil and faza == "guma" and ladunki > 0 and not topi
	local wylej = guma and guma.PrimaryPart and guma.PrimaryPart:FindFirstChild("Wylej")
	if wylej then wylej.Enabled = doGumy.Enabled end
	local tabletka = level:FindFirstChild("Tabletka")
	doTabletki.Adornee = tabletka and tabletka.PrimaryPart
	doTabletki.Enabled = wBrzuchu and tabletka ~= nil
	local pierwszy = ((stan:GetAttribute("Runda") or 1) - 1) * Dane.NA_RUNDE
	local swieci = root ~= nil and wBrzuchu and faza == "gra" and not niose and teraz > (stan:GetAttribute("PodpowiedzOd") or math.huge)
	for i, s in swiatla do
		local nr = pierwszy + i
		local punkt, najblizej = nil, math.huge
		if swieci and not stan:GetAttribute("S" .. nr) then
			for k, m in Dane.KALUZE do
				local d = (m.p - root.Position).Magnitude
				if stan:GetAttribute("K" .. k) == nr and d < najblizej then punkt, najblizej = m.p, d end
			end
		end
		zaswiec(s, punkt, Dane.KWASY[nr])
	end
	if not wBrzuchu then return end

	local ekran = workspace.CurrentCamera.ViewportSize
	skala.Scale = math.clamp(ekran.Y / 850, 0.6, 1)
	panel.Visible = faza == "gra"
	tytul.Text = ("RECIPE %d OF %d"):format(stan:GetAttribute("Runda") or 1, Dane.RUNDY)
	for i, w in wiersze do
		local nr = pierwszy + i
		local s = Dane.KWASY[nr]
		if not s then continue end
		local jest = stan:GetAttribute("S" .. nr) == true
		w.kropka.BackgroundColor3 = s.kolor
		w.l.Text = if jest then s.nazwa .. ": done" elseif niose == nr then s.nazwa .. ": in your mouth" else s.nazwa
		w.l.TextColor3 = if jest then Color3.fromRGB(130, 255, 130) elseif niose == nr then Color3.fromRGB(255, 240, 120) else Color3.new(1, 1, 1)
	end
	-- znak na scianie do jelit: kto przeszedl oczy, ma ja rozwalic czerwonym pluciem. Znak znika razem ze sciana.
	local znak = level:FindFirstChild("Znak do nosa")
	local poOczach = gracz:GetAttribute("PrzeszedlOczy")
	local tablica = znak and poOczach and znak:FindFirstChildOfClass("SurfaceGui")
	if tablica then
		for _, l in tablica:GetChildren() do
			if l:IsA("TextLabel") then l.Text = if l.Position.Y.Scale < 0.3 then "SPIT HERE!" else "Red spit breaks this wall" end
		end
	end
	if faza == "gra" then
		zadanie.Text = if niose then "Your mouth is full! Spit it into the big acid lake"
			elseif swieci then "The missing puddles are glowing. Follow the light!"
			else "Find the small hidden puddles with these colors"
	elseif faza == "wrzenie" then
		zadanie.Text = ("The acid is boiling. Survive! %d"):format(math.max(math.ceil((stan:GetAttribute("WrzenieDo") or teraz) - teraz), 0))
	elseif faza == "guma" then
		zadanie.Text = if topi then "The gum is melting!"
			elseif ladunki > 0 then "Pour the super stomach acid on the gum at the exit!"
			else "Take one mouthful of super stomach acid at the lake"
	else
		zadanie.Text = if not gracz:GetAttribute("PrzeszedlBrzuch") then "The gum is gone. Go through the tunnel"
			elseif not znak then "The way to the intestines is open. Go to the end of the tunnel"
			elseif poOczach then "Go to the end of the tunnel and break the wall with your red spit"
			else "The intestines are closed. Go to the top of the nose and break the way to the eyes"
	end
	local od = stan:GetAttribute("BurgeryOd")
	local a = od and (teraz - od) / Dane.BURGERY.Trwa
	licznik.Text = if a then Dane.TEKST.Licznik:format(math.floor(math.clamp(a, 0, 1) * Dane.BURGERY.Ile), Dane.BURGERY.Ile) else ""
end

local odswiezOd = 0
-- po kamerze, zeby uderzenie moglo nia potrzasnac
RunService:BindToRenderStep("BrzuchKlient", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if os.clock() > odswiezOd then
		odswiezOd = os.clock() + 0.15
		odswiez()
	end
	ruszajSpadajace(dt)
	ruszajKawalki(dt)
	rysujPowodz(dt)
	if not wBrzuchu then return end
	if trzesie > 0.02 then
		trzesie *= math.exp(-5 * dt)
		workspace.CurrentCamera.CFrame *= CFrame.new((math.random() - 0.5) * trzesie, (math.random() - 0.5) * trzesie, 0)
	end
end)
