-- StarterPlayer.StarterPlayerScripts.NosWalkaKlient (LocalScript)
-- Walka w nosie u gracza: przycisk ATTACK i plucie, wyglad wirusow, napisy faz, pasek bossa.
-- Obrazenia liczy serwer (NosWalkaSerwer).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Dane = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local stan = ReplicatedStorage:WaitForChild("NosWalkaStan")
local plucie = ReplicatedStorage:WaitForChild("NosPlucie")
local wzory = ReplicatedStorage:WaitForChild("NosWzory")
local gracz = Players.LocalPlayer

local BAZA = 8 -- srednica modeli w NosWzory
local ZIELONY = Color3.fromRGB(110, 235, 60)
local CZERWONY = Color3.fromRGB(255, 60, 60)

local efekty = Instance.new("Folder")
efekty.Name = "NosEfekty"
efekty.Parent = workspace

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { workspace:WaitForChild("Nos") }
sciany.RespectCanCollide = true

local function kula(srednica, kolor, pozycja)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * srednica
	p.Color = kolor
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Position = pozycja
	p.Parent = efekty
	return p
end

local function dzwiek(id, pozycja, glosnosc, wysokosc)
	local punkt = Instance.new("Attachment")
	punkt.WorldPosition = pozycja
	punkt.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = glosnosc
	s.PlaybackSpeed = wysokosc
	s.RollOffMaxDistance = 120
	s.Parent = punkt
	s:Play()
	task.delay(3, punkt.Destroy, punkt)
end

local function rozprysk(pozycja, kolor, ile, zasieg, rozmiar)
	for _ = 1, ile do
		local p = kula(rozmiar * (0.6 + math.random() * 0.8), kolor, pozycja)
		local kierunek = Vector3.new(math.random() - 0.5, math.random() - 0.2, math.random() - 0.5)
		TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = pozycja + kierunek * zasieg * 2,
			Size = Vector3.one * 0.05,
		}):Play()
		task.delay(0.45, p.Destroy, p)
	end
end

local function mojRoot()
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then return postac:FindFirstChild("HumanoidRootPart") end
	return nil
end

----------------------------------------------------------------- wyglad wirusow

local wirusy = {} -- [model serwera] = wyglad

local function dodajWirusa(model)
	if wirusy[model] or not model:IsDescendantOf(workspace) then return end
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local hum = model:WaitForChild("Humanoid", 10)
	local wzor = wzory:FindFirstChild(tostring(model:GetAttribute("Rodzaj")))
	if not (root and hum and wzor) or wirusy[model] or not model.Parent then return end

	local wyglad = wzor:Clone()
	wyglad:ScaleTo(root.Size.X / BAZA)
	wyglad.Parent = efekty

	local blysk = Instance.new("Highlight")
	blysk.FillColor = Color3.new(1, 1, 1)
	blysk.FillTransparency = 0.25
	blysk.OutlineTransparency = 1
	blysk.DepthMode = Enum.HighlightDepthMode.Occluded
	blysk.Enabled = false
	blysk.Parent = wyglad

	local w = {
		root = root, wyglad = wyglad, poz = root.Position, rozmiar = root.Size.X, faza = math.random() * 6,
		patrzy = Vector3.zAxis, kolor = wyglad.PrimaryPart.Color, boss = model:GetAttribute("Rodzaj") == "Boss",
	}

	-- pasek HP nad malym wirusem, widoczny od pierwszego trafienia (boss ma duzy pasek u gory ekranu)
	local pasek, pelny
	if not w.boss then
		pasek = Instance.new("BillboardGui")
		pasek.Size = UDim2.fromScale(root.Size.X * 1.1, 0.5)
		pasek.StudsOffsetWorldSpace = Vector3.new(0, root.Size.X * 0.75 + 0.5, 0)
		pasek.MaxDistance = 90
		pasek.Adornee = wyglad.PrimaryPart
		pasek.Enabled = false
		local tlo = Instance.new("Frame")
		tlo.Size = UDim2.fromScale(1, 1)
		tlo.BackgroundColor3 = Color3.fromRGB(35, 10, 15)
		tlo.BorderSizePixel = 0
		tlo.Parent = pasek
		pelny = Instance.new("Frame")
		pelny.Size = UDim2.fromScale(1, 1)
		pelny.BackgroundColor3 = ZIELONY
		pelny.BorderSizePixel = 0
		pelny.Parent = tlo
		pasek.Parent = wyglad
	end

	local hp = hum.Health
	hum.HealthChanged:Connect(function(nowe)
		if nowe < hp then
			blysk.Enabled = true
			task.delay(0.12, function() blysk.Enabled = false end)
		end
		hp = nowe
		if pasek then
			pasek.Enabled = nowe > 0 and nowe < hum.MaxHealth
			pelny.Size = UDim2.fromScale(math.clamp(nowe / hum.MaxHealth, 0, 1), 1)
		end
	end)
	wirusy[model] = w
end

local function usunWirusa(model)
	local w = wirusy[model]
	if not w then return end
	wirusy[model] = nil
	if model:GetAttribute("Martwy") then
		local kolor = if w.boss then CZERWONY else ZIELONY
		rozprysk(w.poz, kolor, if w.boss then 40 else 9, w.rozmiar * 0.9, w.rozmiar * 0.18)
		dzwiek("rbxasset://sounds/splat.wav", w.poz, if w.boss then 1.5 else 0.7, if w.boss then 0.5 else 1.1)
	end
	if w.kolo then w.kolo:Destroy() end
	w.wyglad:Destroy()
end

CollectionService:GetInstanceAddedSignal("NosWirus"):Connect(dodajWirusa)
CollectionService:GetInstanceRemovedSignal("NosWirus"):Connect(usunWirusa)
for _, model in CollectionService:GetTagged("NosWirus") do task.spawn(dodajWirusa, model) end

local function najblizszaPostac(pozycja)
	local cel, dystans = nil, 150
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local d = root and (root.Position - pozycja).Magnitude
		if d and d < dystans then cel, dystans = root, d end
	end
	return cel
end

-- kamera trzesie sie, gdy boss laduje blisko
local wstrzasDo = 0
local function wstrzas()
	local hum = gracz.Character and gracz.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local zostalo = wstrzasDo - os.clock()
	if zostalo > 0 then
		local sila = zostalo * 1.6
		hum.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * sila
	elseif wstrzasDo > 0 then
		wstrzasDo = 0
		hum.CameraOffset = Vector3.zero
	end
end

-- czerwony slup pokazuje, gdzie boss zaraz uderzy
local function koloBossa(model, w, teraz)
	local koniec = model:GetAttribute("Uderzenie")
	local zostalo = koniec and koniec - teraz or -1
	if zostalo > 0 then
		if not w.kolo then
			w.kolo = kula(1, CZERWONY, w.poz)
			w.kolo.Shape = Enum.PartType.Cylinder
			w.kolo.Material = Enum.Material.Neon
		end
		local gdzie = model:GetAttribute("UderzenieGdzie") or w.poz
		local d = Dane.BOSS.UderzeniePromien * 2
		w.kolo.Size = Vector3.new(16, d, d)
		w.kolo.CFrame = CFrame.new(gdzie) * CFrame.Angles(0, 0, math.pi / 2)
		w.kolo.Transparency = 0.6 + 0.25 * math.abs(math.sin(zostalo * 9))
	elseif w.kolo then
		w.kolo:Destroy()
		w.kolo = nil
		rozprysk(w.poz - Vector3.new(0, w.rozmiar / 2 - 1, 0), CZERWONY, 24, 16, 1.4)
		dzwiek("rbxasset://sounds/bass.wav", w.poz, 1.2, 0.8)
		local root = mojRoot()
		if root and (root.Position - w.poz).Magnitude < 70 then wstrzasDo = os.clock() + 0.5 end
	end
end

local function rysujWirusy(dt)
	local t = os.clock()
	local teraz = workspace:GetServerTimeNow()
	for model, w in wirusy do
		if math.abs(w.root.Size.X - w.rozmiar) > 0.05 then
			w.rozmiar = w.root.Size.X
			w.wyglad:ScaleTo(w.rozmiar / BAZA)
		end
		local stara = w.poz
		w.poz = w.poz:Lerp(w.root.Position, 1 - math.exp(-14 * dt))
		local cel = najblizszaPostac(w.poz)
		if cel then
			local d = (cel.Position - w.poz) * Vector3.new(1, 0, 1)
			-- boss patrzy na gracza tylko wtedy, gdy atakuje, a tak to przed siebie
			if w.boss and teraz > (model:GetAttribute("Uderzenie") or 0) and teraz > (model:GetAttribute("Celuje") or 0) + 0.8 then
				d = (w.poz - stara) / math.max(dt, 0.001) * Vector3.new(1, 0, 1)
			end
			if d.Magnitude > 0.5 then w.patrzy = w.patrzy:Lerp(d.Unit, 1 - math.exp(-8 * dt)) end
		end
		-- przed ugryzieniem cofa sie, potem skacze do przodu
		local skok = 0
		local zamach = model:GetAttribute("Zamach")
		local a = zamach and teraz - zamach or 9
		if a < Dane.ZAMACH then
			skok = -1.2 * a / Dane.ZAMACH
		elseif a < Dane.ZAMACH + 0.25 then
			skok = 1.8 * math.sin((a - Dane.ZAMACH) / 0.25 * math.pi)
		end
		local kierunek = if w.patrzy.Magnitude > 0.01 then w.patrzy.Unit else Vector3.zAxis
		local hustanie = math.sin(t * 5 + w.faza)
		w.wyglad:PivotTo(
			CFrame.lookAlong(w.poz + kierunek * skok + Vector3.new(0, hustanie * 0.05 * w.rozmiar, 0), kierunek)
				* CFrame.Angles(0, 0, math.sin(t * 3 + w.faza) * 0.12)
		)
		if w.boss then koloBossa(model, w, teraz) end
	end
end

-- Wirusy sa twarde: gracz nie przejdzie przez nie, tylko zostaje odepchniety.
local function odpychaj()
	local root = mojRoot()
	if not root or root.Anchored then return end
	local ruch = Vector3.zero
	for model, w in wirusy do
		if not model:GetAttribute("Martwy") then
			local d = root.Position - w.poz
			local promien = w.rozmiar / 2 + 1.5
			if math.abs(d.Y) < promien then
				local bok = Vector3.new(d.X, 0, d.Z)
				local brak = math.sqrt(promien * promien - d.Y * d.Y) - bok.Magnitude
				if brak > 0 then
					ruch += (if bok.Magnitude > 0.05 then bok.Unit else Vector3.xAxis) * brak
				end
			end
		end
	end
	if ruch.Magnitude < 0.01 then return end
	ruch = ruch.Unit * math.min(ruch.Magnitude, 0.7)
	if workspace:Raycast(root.Position, ruch.Unit * (ruch.Magnitude + 1.9), sciany) then return end -- nie w sciane
	root.CFrame += ruch
end

----------------------------------------------------------------- znacznik nad potka

local znaczniki = {}
local function dodajZnacznik(potka)
	if not (potka.Parent and potka.Parent.Name == "NosWirusy") or znaczniki[potka] then return end
	local szklo = potka:WaitForChild("Szklo", 10)
	if not szklo then return end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(110, 30)
	g.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	g.AlwaysOnTop = true
	g.MaxDistance = 160
	g.ResetOnSpawn = false
	g.Adornee = szklo
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextSize = 22
	l.TextColor3 = Color3.fromRGB(255, 240, 130)
	l.Text = "POTION"
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Parent = l
	l.Parent = g
	g.Parent = gracz:WaitForChild("PlayerGui")
	znaczniki[potka] = g
end
CollectionService:GetInstanceAddedSignal("Potka"):Connect(dodajZnacznik)
CollectionService:GetInstanceRemovedSignal("Potka"):Connect(function(potka)
	if znaczniki[potka] then znaczniki[potka]:Destroy() end
	znaczniki[potka] = nil
end)
for _, potka in CollectionService:GetTagged("Potka") do task.spawn(dodajZnacznik, potka) end

----------------------------------------------------------------- pociski (sam wyglad)

local pociski = {}

local function wypluj(od, kierunek, model)
	local zasieg = Dane.PLUCIE.Zasieg
	local sciana = workspace:Raycast(od, kierunek * zasieg, sciany)
	table.insert(pociski, {
		czesc = kula(1.1, ZIELONY, od + kierunek * 2), kolor = ZIELONY,
		v = kierunek * Dane.PLUCIE.Predkosc, zostalo = (if sciana then sciana.Distance else zasieg) - 2,
		cel = model and wirusy[model],
	})
	dzwiek("rbxasset://sounds/splat.wav", od, 0.35, 1.8)
end

local function ruszajPociski(dt)
	for i = #pociski, 1, -1 do
		local p = pociski[i]
		local droga = p.v.Magnitude * dt
		if p.cel then
			local d = p.cel.poz - p.czesc.Position
			p.zostalo = d.Magnitude - p.cel.rozmiar * 0.4
			if d.Magnitude > 0.1 then p.v = d.Unit * p.v.Magnitude end
		end
		if droga >= p.zostalo then
			rozprysk(p.czesc.Position + p.v.Unit * math.max(p.zostalo, 0), p.kolor, 5, 2.2, 0.45)
			p.czesc:Destroy()
			table.remove(pociski, i)
		else
			p.zostalo -= droga
			p.czesc.Position += p.v * dt
		end
	end
end

plucie.OnClientEvent:Connect(function(kto, od, v, dodatek)
	if kto == "Boss" then
		local czesc = kula(Dane.BOSS.KulaPromien * 2, CZERWONY, od)
		czesc.Material = Enum.Material.Neon
		table.insert(pociski, { czesc = czesc, kolor = CZERWONY, v = v, zostalo = v.Magnitude * dodatek })
	else
		wypluj(od, v, dodatek)
	end
end)

----------------------------------------------------------------- ekran

local gui = Instance.new("ScreenGui")
gui.Name = "NosWalkaGui"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = gracz:WaitForChild("PlayerGui")

local function napis(nazwa, rozmiar, pozycja, maks)
	local l = Instance.new("TextLabel")
	l.Name = nazwa
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Size = rozmiar
	l.Position = pozycja
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Text = ""
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2.5
	obrys.Color = Color3.fromRGB(60, 5, 15)
	obrys.Parent = l
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maks
	limit.Parent = l
	l.Parent = gui
	return l, obrys
end

local licznik = napis("Licznik", UDim2.fromScale(0.5, 0.05), UDim2.fromScale(0.5, 0.01), 28)
local tytul, tytulObrys = napis("Tytul", UDim2.fromScale(0.8, 0.13), UDim2.fromScale(0.5, 0.2), 90)
local podtytul, podtytulObrys = napis("Podtytul", UDim2.fromScale(0.8, 0.06), UDim2.fromScale(0.5, 0.335), 36)
tytul.TextColor3 = Color3.fromRGB(255, 225, 90)

local pasekBossa = Instance.new("Frame")
pasekBossa.Name = "PasekBossa"
pasekBossa.AnchorPoint = Vector2.new(0.5, 0)
pasekBossa.Position = UDim2.fromScale(0.5, 0.075)
pasekBossa.Size = UDim2.fromScale(0.45, 0.035)
pasekBossa.BackgroundColor3 = Color3.fromRGB(40, 5, 15)
pasekBossa.Visible = false
pasekBossa.Parent = gui
local wypelnienie = Instance.new("Frame")
wypelnienie.Size = UDim2.fromScale(1, 1)
wypelnienie.BackgroundColor3 = Color3.fromRGB(225, 40, 60)
wypelnienie.Parent = pasekBossa
for _, ramka in { pasekBossa, wypelnienie } do
	local rog = Instance.new("UICorner")
	rog.CornerRadius = UDim.new(0.5, 0)
	rog.Parent = ramka
end

local przycisk = Instance.new("TextButton")
przycisk.Name = "Attack"
przycisk.AnchorPoint = Vector2.new(1, 1)
przycisk.Size = UDim2.fromOffset(104, 104)
przycisk.BackgroundColor3 = Color3.fromRGB(60, 170, 35)
przycisk.Font = Enum.Font.FredokaOne
przycisk.TextColor3 = Color3.new(1, 1, 1)
przycisk.TextSize = 22
przycisk.Parent = gui
local kolko = Instance.new("UICorner")
kolko.CornerRadius = UDim.new(0.5, 0)
kolko.Parent = przycisk
local obwodka = Instance.new("UIStroke")
obwodka.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
obwodka.Thickness = 4
obwodka.Color = Color3.fromRGB(190, 255, 130)
obwodka.Parent = przycisk
local skalaPrzycisku = Instance.new("UIScale")
skalaPrzycisku.Parent = przycisk

local function ustawPrzycisk()
	local tryb = UserInputService.PreferredInput
	if tryb == Enum.PreferredInput.Touch then
		przycisk.Position = UDim2.new(1, -185, 1, -35) -- obok przycisku skoku
		przycisk.Text = "ATTACK"
	else
		przycisk.Position = UDim2.new(1, -30, 1, -140) -- nad licznikiem potek
		przycisk.Text = if tryb == Enum.PreferredInput.Gamepad then "ATTACK\n[R2]" else "ATTACK\n[F]"
	end
end
ustawPrzycisk()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ustawPrzycisk)

local function odswiez()
	local walka = stan:GetAttribute("Walka") == true
	local wNosie = gracz:GetAttribute("WNosie") == true
	gui.Enabled = wNosie
	przycisk.Visible = walka
	local faza = stan:GetAttribute("Faza") or 0
	local zostalo = stan:GetAttribute("Zostalo")
	local hp, maks = stan:GetAttribute("BossHP"), stan:GetAttribute("BossMax")
	pasekBossa.Visible = hp ~= nil
	if hp and maks then
		wypelnienie.Size = UDim2.fromScale(math.clamp(hp / maks, 0, 1), 1)
		licznik.Text = "GIANT VIRUS"
	elseif walka and faza > 0 and zostalo then
		licznik.Text = ("Phase %d/%d   Viruses left: %d"):format(faza, #Dane.FAZY, zostalo)
	else
		licznik.Text = if walka then "Get ready..." else ""
	end
end

local numerNapisu = 0
local function ogloszenie()
	if not gui.Enabled then return end
	numerNapisu += 1
	local moj = numerNapisu
	tytul.Text = stan:GetAttribute("Tytul") or ""
	podtytul.Text = stan:GetAttribute("Napis") or ""
	local info = TweenInfo.new(0.35)
	for _, l in { tytul, podtytul } do
		l.TextTransparency = 1
		TweenService:Create(l, info, { TextTransparency = 0 }):Play()
	end
	for _, o in { tytulObrys, podtytulObrys } do
		o.Transparency = 1
		TweenService:Create(o, info, { Transparency = 0 }):Play()
	end
	task.wait(3)
	if moj ~= numerNapisu then return end
	for _, l in { tytul, podtytul } do TweenService:Create(l, info, { TextTransparency = 1 }):Play() end
	for _, o in { tytulObrys, podtytulObrys } do TweenService:Create(o, info, { Transparency = 1 }):Play() end
end

stan.AttributeChanged:Connect(function(nazwa)
	odswiez()
	if nazwa == "Ogloszenie" then ogloszenie() end
end)

----------------------------------------------------------------- atak

local kontekst = Instance.new("InputContext")
kontekst.Name = "NosWalka"
kontekst.Enabled = false
local function akcja(nazwa, klawisze, guzik)
	local a = Instance.new("InputAction")
	a.Name = nazwa
	a.Type = Enum.InputActionType.Bool
	for _, klawisz in klawisze do
		local b = Instance.new("InputBinding")
		b.KeyCode = klawisz
		b.Parent = a
	end
	if guzik then
		local b = Instance.new("InputBinding")
		b.UIButton = guzik
		b.Parent = a
	end
	a.Parent = kontekst
	return a
end
local atak = akcja("Attack", { Enum.KeyCode.F, Enum.KeyCode.ButtonR2 }, przycisk)
local klik = akcja("AttackClick", { Enum.KeyCode.MouseLeftButton })
kontekst.Parent = ReplicatedStorage

local function wlaczAtak()
	kontekst.Enabled = stan:GetAttribute("Walka") == true and gracz:GetAttribute("WNosie") == true
end
stan:GetAttributeChangedSignal("Walka"):Connect(wlaczAtak)
gracz:GetAttributeChangedSignal("WNosie"):Connect(function()
	odswiez()
	wlaczAtak()
end)
odswiez()
wlaczAtak()

local function myszNaPrzycisku(m)
	local p, r = przycisk.AbsolutePosition, przycisk.AbsoluteSize
	return m.X >= p.X and m.Y >= p.Y and m.X <= p.X + r.X and m.Y <= p.Y + r.Y
end

-- Mysz: wirus najblizej kursora. Telefon, pad i klikniety przycisk: najblizszy wirus przed kamera.
local function wybierzCel(root)
	local kamera = workspace.CurrentCamera
	local gdzie = kamera.CFrame.LookVector
	local zMyszy = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	if zMyszy then
		local m = gracz:GetMouse()
		zMyszy = not myszNaPrzycisku(m)
		if zMyszy then gdzie = kamera:ScreenPointToRay(m.X, m.Y).Direction end
	end
	local najlepszy, wynik = nil, math.huge
	for model, w in wirusy do
		local d = w.poz - root.Position
		local dystans = d.Magnitude - w.rozmiar / 2
		if dystans < Dane.PLUCIE.Zasieg and not model:GetAttribute("Martwy") then
			local kat = (w.poz - kamera.CFrame.Position):Angle(gdzie)
			local ocena = if zMyszy then kat else dystans
			if kat < math.rad(if zMyszy then 22 else 60) and ocena < wynik then
				local sciana = workspace:Raycast(root.Position, d, sciany)
				if not sciana or sciana.Distance >= dystans - 1 then najlepszy, wynik = model, ocena end
			end
		end
	end
	if najlepszy then return (wirusy[najlepszy].poz - root.Position).Unit, najlepszy end
	return gdzie, nil
end

local nastepny = 0
local chceDo = 0 -- krotkie stukniecie tez strzela, nawet tuz przed koncem przerwy
atak.Pressed:Connect(function() chceDo = os.clock() + Dane.PLUCIE.Przerwa end)

local function sprobujAtak()
	if not kontekst.Enabled or os.clock() < nastepny then return end
	local root = mojRoot()
	if not root then return end
	-- z mieczem albo potka w rece lewy przycisk myszy nalezy do narzedzia
	local narzedzie = gracz.Character:FindFirstChildOfClass("Tool")
	if not (os.clock() < chceDo or atak:GetState() or (klik:GetState() and not narzedzie)) then return end
	chceDo = 0
	nastepny = os.clock() + Dane.PLUCIE.Przerwa
	local kierunek, model = wybierzCel(root)
	wypluj(root.Position, kierunek, model)
	plucie:FireServer(kierunek, model)
	skalaPrzycisku.Scale = 0.85
	TweenService:Create(skalaPrzycisku, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

RunService.RenderStepped:Connect(function(dt)
	rysujWirusy(dt)
	odpychaj()
	wstrzas()
	sprobujAtak()
	ruszajPociski(dt)
end)
