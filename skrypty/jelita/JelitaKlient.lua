-- StarterPlayer.StarterPlayerScripts.JelitaKlient (LocalScript)
-- Level w jelitach "Poop Ride", strona gracza: panel, sterowanie kupa, efekty i dzwieki.
-- Postep, jazde i obrazenia liczy JelitaSerwer. Liczby i teksty: ReplicatedStorage.JelitaLevelDane.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Dane = require(ReplicatedStorage:WaitForChild("JelitaLevelDane"))
local Pokoje = require(ReplicatedStorage:WaitForChild("JelitaDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local stan = ReplicatedStorage:WaitForChild("JelitaStan")
local zdarzenie = ReplicatedStorage:WaitForChild("JelitaZdarzenie")
local ruch = ReplicatedStorage:WaitForChild("JelitaRuch")
local wzory = ReplicatedStorage:WaitForChild("JelitaWzory")
local level = workspace:WaitForChild("JelitaLevel")
local gracz = Players.LocalPlayer
local rgb = Color3.fromRGB
local BRAZ, GAZ = rgb(176, 112, 66), rgb(160, 235, 80)
local TECZA = { rgb(255, 110, 120), rgb(255, 180, 70), rgb(255, 235, 90), rgb(130, 225, 110), rgb(100, 190, 255), rgb(190, 130, 255) }

local efekty = Instance.new("Folder")
efekty.Name = "JelitaEfekty"
efekty.Parent = workspace

local function mojaPostac()
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return root, hum end
	return nil
end
local function kupa() return level:FindFirstChild("Kupa") end
local function gdzieKupa()
	local k = kupa()
	return k and k.PrimaryPart and k.PrimaryPart.Position
end

----------------------------------------------------------------- dzwieki

local glosnik = Instance.new("AudioDeviceOutput")
glosnik.Name = "JelitaDzwiek"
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
		if miejsce and root then glosnosc *= math.clamp(1 - (root.Position - miejsce).Magnitude / 80, 0, 1) end
		if glosnosc < 0.03 then return end
		a.Volume, a.PlaybackSpeed, a.TimePosition = glosnosc, szybkosc, 0
		a:Play()
	end
end
local dzwBak = dzwiek("rbxassetid://91851573572106")
local dzwPlask = dzwiek("rbxasset://sounds/splat.wav")
local dzwPeka = dzwiek(Pluca.ROZWALENIE)
local dzwNuta = dzwiek("rbxasset://sounds/electronicpingshort.wav")

----------------------------------------------------------------- efekty

local trzesie = 0
local function czesc(rozmiar, poz, kolor)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Position, p.Color = Enum.PartType.Ball, Vector3.one * rozmiar, poz, kolor
	p.Material, p.Anchored = Enum.Material.SmoothPlastic, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Parent = efekty
	return p
end
local function rozprysk(punkt, kolory, ile, zasieg, rozmiar, czas)
	czas = czas or 0.7
	for _ = 1, ile do
		local p = czesc(rozmiar * (0.6 + math.random() * 0.8), punkt, kolory[math.random(#kolory)])
		local kier = Vector3.new(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5) * zasieg * 2
		TweenService:Create(p, TweenInfo.new(czas, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = punkt + kier, Size = Vector3.one * 0.05 }):Play()
		task.delay(czas, p.Destroy, p)
	end
end
local function chmura(punkt, r, ile)
	for _ = 1, ile do
		local p = czesc(r * (0.4 + math.random() * 0.4), punkt + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * r, GAZ)
		p.Transparency = 0.45
		TweenService:Create(p, TweenInfo.new(1.1), { Position = p.Position + Vector3.new(0, 3 + math.random() * 3, 0), Size = p.Size * 1.8, Transparency = 1 }):Play()
		task.delay(1.1, p.Destroy, p)
	end
end

local lecace = {} -- jedzenie leci lukiem do kupy
local function lot(wzor, skad)
	local m = wzory:FindFirstChild(wzor)
	if not m or #lecace > 20 then return end
	m = m:Clone()
	m:PivotTo(CFrame.new(skad))
	m.Parent = efekty
	table.insert(lecace, { m = m, skad = skad, t = 0 })
end

local poslancy = {} -- [part] = { wyglad, poz }
local function dodajPoslanca(p)
	if poslancy[p] or not p:IsDescendantOf(workspace) then return end
	local m = wzory.poslaniec:Clone()
	m:PivotTo(p.CFrame)
	m.Parent = efekty
	poslancy[p] = { m = m, poz = p.Position, patrzy = Vector3.zAxis }
end
CollectionService:GetInstanceAddedSignal("JelitaPoslaniec"):Connect(dodajPoslanca)
CollectionService:GetInstanceRemovedSignal("JelitaPoslaniec"):Connect(function(p)
	if poslancy[p] then poslancy[p].m:Destroy() end
	poslancy[p] = nil
end)
for _, p in CollectionService:GetTagged("JelitaPoslaniec") do dodajPoslanca(p) end

local rzeczy = {} -- [model] = CFrame na starcie
CollectionService:GetInstanceAddedSignal("JelitaRzecz"):Connect(function(m) rzeczy[m] = m:GetPivot() end)
CollectionService:GetInstanceRemovedSignal("JelitaRzecz"):Connect(function(m) rzeczy[m] = nil end)
for _, m in CollectionService:GetTagged("JelitaRzecz") do rzeczy[m] = m:GetPivot() end

----------------------------------------------------------------- panel

local gui = Instance.new("ScreenGui")
gui.Name = "JelitaGui"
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
	o.Thickness, o.Color = 2, rgb(70, 30, 10)
	o.Parent = l
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maks
	limit.Parent = l
	l.Parent = rodzic
	return l
end
local function ramka(rodzic, rozmiar, pozycja, kolor, przezr)
	local f = Instance.new("Frame")
	f.Size, f.Position, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = rozmiar, pozycja, kolor, przezr or 0, 0
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(1, 0)
	r.Parent = f
	f.Parent = rodzic
	return f
end
local zadanie = napis(gui, UDim2.fromScale(0.7, 0.045), UDim2.fromScale(0.15, 0.062), 24)
local pasek = ramka(gui, UDim2.fromScale(0.26, 0.02), UDim2.fromScale(0.37, 0.112), rgb(60, 28, 14), 0.25)
local pelny = ramka(pasek, UDim2.fromScale(0, 1), UDim2.new(), rgb(255, 205, 70))
local rozmiar = napis(gui, UDim2.fromScale(0.2, 0.035), UDim2.new(0, 12, 0.4, 0), 22)
rozmiar.TextXAlignment = Enum.TextXAlignment.Left
local droga = napis(gui, UDim2.fromScale(0.2, 0.03), UDim2.new(0, 12, 0.44, 0), 18)
droga.TextXAlignment = Enum.TextXAlignment.Left
-- pasek zakazenia calych jelit i komorki na tym przystanku
local zakaz = napis(gui, UDim2.fromScale(0.5, 0.035), UDim2.fromScale(0.25, 0.138), 20)
zakaz.TextColor3 = rgb(255, 150, 200)
local jelitaTekst = napis(gui, UDim2.fromScale(0.24, 0.035), UDim2.new(0, 12, 0.36, 0), 22)
jelitaTekst.TextXAlignment = Enum.TextXAlignment.Left
jelitaTekst.TextColor3 = rgb(170, 255, 90)
local wielki = napis(gui, UDim2.fromScale(0.3, 0.2), UDim2.fromScale(0.35, 0.28), 130)
wielki.TextColor3 = rgb(255, 215, 70)

local blysk = Instance.new("Frame")
blysk.Size, blysk.BackgroundColor3, blysk.BackgroundTransparency, blysk.BorderSizePixel = UDim2.fromScale(1, 1), rgb(255, 252, 235), 1, 0
blysk.ZIndex = 5
blysk.Parent = gui
gui.Parent = gracz:WaitForChild("PlayerGui")

local znacznik = Instance.new("BillboardGui")
znacznik.Name = "JelitaZnacznik"
znacznik.Size, znacznik.StudsOffsetWorldSpace = UDim2.fromOffset(170, 34), Vector3.new(0, 8, 0)
znacznik.AlwaysOnTop, znacznik.MaxDistance, znacznik.ResetOnSpawn, znacznik.Enabled = true, 250, false, false
local znacznikTekst = napis(znacznik, UDim2.fromScale(1, 1), UDim2.new(), 26)
znacznik.Parent = gracz.PlayerGui

----------------------------------------------------------------- jazda: skret

local wJelitach = false
local function naKupie() return gracz:GetAttribute("NaKupie") == true end
gracz:GetAttributeChangedSignal("NaKupie"):Connect(function()
	local _, hum = mojaPostac()
	if hum then hum.PlatformStand = naKupie() end
end)

local sterowanie
task.spawn(function()
	local ok, m = pcall(function() return require(gracz:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)) end)
	if ok and m then sterowanie = m:GetControls() end
end)
local wyslany, wyslanyO = 0, 0
local function steruj(teraz)
	local x = 0
	if sterowanie then x = sterowanie:GetMoveVector().X end
	if UserInputService:GetFocusedTextBox() then x = 0 end
	-- kamera moze patrzec do tylu: wtedy lewo i prawo sa odwrotnie niz dla kupy
	local k = kupa()
	if k and k.PrimaryPart and k.PrimaryPart.CFrame.RightVector:Dot(workspace.CurrentCamera.CFrame.RightVector) < 0 then x = -x end
	x = math.round(math.clamp(x, -1, 1) * 10) / 10
	if (x ~= wyslany and teraz - wyslanyO > 0.05) or teraz - wyslanyO > 0.5 then
		wyslany, wyslanyO = x, teraz
		ruch:FireServer("Ster", x)
	end
end

----------------------------------------------------------------- zdarzenia

local NUTY = { 0.75, 0.94, 1.12, 1.5 }
local PRZEGLAD = TweenInfo.new(0.45, Enum.EasingStyle.Quad)
local function pokazTekst(tekst, kolor)
	wielki.Text, wielki.TextColor3, wielki.TextTransparency = tekst, kolor, 0
	task.delay(0.8, function()
		if wielki.Text == tekst then wielki.Text = "" end
	end)
end
local akcje = {
	Lot = function(wzor, skad)
		lot(wzor, skad)
		dzwNuta(0.35, 1.3 + math.random() * 0.3, skad)
	end,
	Pierd = function(punkt, glosnosc, szybkosc)
		dzwBak(glosnosc, szybkosc * (0.92 + math.random() * 0.16), punkt)
		if punkt then chmura(punkt, 4, 7) else trzesie = 0.8 end
	end,
	Plask = function(punkt)
		dzwPlask(1, 0.8, punkt)
		rozprysk(punkt, { rgb(255, 150, 190), GAZ }, 14, 7, 1.2)
		pokazTekst(("SPLAT! +%d"):format(Dane.JAZDA.Plask), rgb(255, 150, 190))
	end,
	Bonk = function()
		trzesie = 1.3
		dzwPeka(0.8, 0.5)
		local p = gdzieKupa()
		if p then rozprysk(p, { BRAZ }, 14, 8, 1.2) end
	end,
	Au = function(punkt)
		trzesie = 0.9
		dzwPlask(0.9, 0.5, punkt)
		rozprysk(punkt, { rgb(96, 88, 104), rgb(255, 120, 80) }, 8, 6, 1)
		rozprysk(punkt, { BRAZ, rgb(120, 70, 40) }, 16, 9, 2, 1) -- odpada kawalek kupy
		pokazTekst(("OUCH! %d"):format(Dane.JAZDA.Pestka), rgb(255, 90, 80))
	end,
	Rozpad = function()
		trzesie = 1.6
		dzwPeka(1, 0.6)
		dzwPlask(1, 0.4)
		local p = gdzieKupa()
		if p then rozprysk(p, { BRAZ, rgb(120, 70, 40), rgb(255, 214, 60), rgb(120, 205, 70) }, 45, 14, 2.4, 1.2) end
		pokazTekst("SPLAT!", rgb(255, 90, 80))
	end,
	Zryw = function()
		dzwBak(0.8, 1.35)
		local p = gdzieKupa()
		if p then chmura(p, 6, 10) end
	end,
	Rozwal = function(punkt, r)
		trzesie = 1
		dzwPeka(1, 0.7)
		dzwPlask(1, 0.5)
		rozprysk(punkt, { BRAZ, rgb(120, 70, 40), rgb(255, 214, 60), rgb(120, 205, 70) }, 45, r * 1.5, 3, 1.1)
	end,
	Zakazona = function(punkt)
		dzwPlask(0.9, 0.7, punkt)
		dzwNuta(0.5, 0.6, punkt)
		rozprysk(punkt + Vector3.new(0, 1.5, 0), { rgb(150, 235, 60), rgb(90, 180, 40), rgb(190, 90, 220) }, 20, 7, 1)
		pokazTekst("INFECTED!", rgb(170, 255, 90))
	end,
	Nerw = function(punkt)
		dzwNuta(0.8, 0.5, punkt)
		dzwPlask(0.7, 0.8, punkt)
		rozprysk(punkt + Vector3.new(0, 2, 0), { rgb(255, 225, 70), rgb(255, 250, 190), rgb(120, 200, 60) }, 20, 7, 0.7)
		trzesie = math.max(trzesie, 0.4)
		pokazTekst("NERVE INFECTED!", rgb(170, 255, 90))
	end,
	Brawo = function()
		for i = 0, 3 do task.delay(i * 0.12, dzwNuta, 0.7, NUTY[i + 1]) end
		local p = gdzieKupa()
		if p then rozprysk(p + Vector3.new(0, 4, 0), TECZA, 30, 12, 0.8, 1.2) end
	end,
	Szarza = function(punkt, kier, dl, czas, r) -- jelitowy sie nadyma: pas na podlodze pokazuje, ktoredy popedzi
		local p = czesc(1, punkt, GAZ)
		p.Shape = Enum.PartType.Block
		p.Material, p.Transparency = Enum.Material.Neon, 0.75
		local start = CFrame.lookAlong(punkt + Vector3.new(0, 0.25, 0), kier)
		p.Size, p.CFrame = Vector3.new(r * 2, 0.15, 0.2), start
		TweenService:Create(p, TweenInfo.new(czas * 0.8), { Size = Vector3.new(r * 2, 0.15, dl), CFrame = start * CFrame.new(0, 0, -dl / 2), Transparency = 0.5 }):Play()
		task.delay(czas + dl / Dane.SZARZA.Predkosc, function()
			TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			task.delay(0.25, p.Destroy, p)
		end)
		for i = 0, 3 do task.delay(i * czas / 4, dzwNuta, 0.3, 0.4 + i * 0.15, punkt) end -- nadyma sie coraz wyzej
	end,
	Chmura = function(punkt, r, czas)
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			local p = czesc(r * 0.9, punkt + Vector3.new(math.cos(a) * r * 0.6, 0.7, math.sin(a) * r * 0.6), GAZ)
			p.Transparency = 0.5
			TweenService:Create(p, TweenInfo.new(czas, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * r * 1.3, Position = p.Position + Vector3.new(0, 1, 0), Transparency = 1 }):Play()
			task.delay(czas, p.Destroy, p)
		end
	end,
	Trzes = function(ile) trzesie = math.max(trzesie, ile) end,
	Wystrzal = function()
		pokazTekst("PFFFFFFT!", GAZ)
		trzesie = 2
		local kamera = workspace.CurrentCamera
		local bylo = kamera.FieldOfView
		TweenService:Create(kamera, TweenInfo.new(1), { FieldOfView = 100 }):Play()
		task.delay(4.5, function() TweenService:Create(kamera, TweenInfo.new(0.8), { FieldOfView = bylo }):Play() end)
		for i = 1, 14 do
			task.delay(i * 0.25, function()
				local p = gdzieKupa()
				if p then chmura(p, 7, 4) end
			end)
		end
	end,
	Final = function()
		blysk.BackgroundTransparency = 0
		TweenService:Create(blysk, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
		dzwPlask(1, 0.35)
		for i = 0, 8 do
			task.delay(i * 0.35, function()
				local p = gdzieKupa()
				if not p then return end
				rozprysk(p + Vector3.new(math.random(-12, 12), 9, math.random(-12, 12)), TECZA, 22, 12, 0.9, 1.4)
				dzwNuta(0.7, NUTY[i % 4 + 1])
			end)
		end
	end,
}
zdarzenie.OnClientEvent:Connect(function(co, ...)
	if akcje[co] then akcje[co](...) end
end)

----------------------------------------------------------------- co chwile

local ostatniaLiczba
local function odswiez()
	local root = mojaPostac()
	if root then wJelitach = naKupie() or Pokoje.pokoj(root.Position) ~= nil end
	gui.Enabled = wJelitach
	if not wJelitach then
		znacznik.Enabled = false
		return
	end
	local faza, etap = stan:GetAttribute("Faza"), stan:GetAttribute("Etap") or 1
	local e = Dane.PRZYSTANKI[etap]
	local cel, zrobione = stan:GetAttribute("Cel") or 0, stan:GetAttribute("Zrobione") or 0
	local odjazd = stan:GetAttribute("OdjazdO")
	local zostalo = odjazd and math.max(math.ceil(odjazd - workspace:GetServerTimeNow()), 0)
	local niesie = gracz:GetAttribute("NiesieKupa")
	pasek.Visible = faza == "zadanie" and cel > 0
	pelny.Size = UDim2.fromScale(if cel > 0 then math.clamp(zrobione / cel, 0, 1) else 0, 1)
	if faza == "zadanie" and cel > 0 and zrobione >= cel then
		zadanie.Text = "Now infect the pink cells!"
	elseif faza == "zadanie" and cel > 0 then
		zadanie.Text = if niesie then "Bring it to the poop!"
			elseif e.typ == "korek" or e.typ == "final" or e.typ == "kolonie" then ("%s: %d%%"):format(e.Zadanie, zrobione)
			else ("%s: %d / %d"):format(e.Zadanie, zrobione, cel)
	elseif faza == "wsiadaj" then
		zadanie.Text = if naKupie() then ("Leaving in %d..."):format(zostalo or 0) else ("Hop on the poop! It leaves in %d"):format(zostalo or 0)
	elseif faza == "jazda" then
		zadanie.Text = "Steer! Hit pink cells and food, avoid the spiky stones"
	elseif faza == "final" then
		zadanie.Text = "WEEEEEE!"
	elseif faza == "koniec" then
		zadanie.Text = "You infected the whole intestines!"
	else
		zadanie.Text = ""
	end
	local celZ, maZ = stan:GetAttribute("CelZakaz") or 0, stan:GetAttribute("Zakazone") or 0
	zakaz.Visible = faza == "zadanie" and celZ > 0
	zakaz.Text = if maZ >= celZ then "Cells infected!" else ("Infect the pink cells: %d / %d"):format(maZ, celZ)
	zakaz.TextColor3 = if maZ >= celZ then rgb(170, 255, 90) else rgb(255, 150, 200)
	jelitaTekst.Text = ("INTESTINES INFECTED: %d%%"):format(stan:GetAttribute("Zakazenie") or 0)
	local duza = stan:GetAttribute("Punkty") or 0
	rozmiar.Text = ("POOP SIZE: %d / %d"):format(duza, Dane.KUPA.Final) -- tyle musi miec na koncu
	rozmiar.TextColor3 = if duza >= Dane.KUPA.Final then rgb(130, 255, 130) elseif duza <= 14 then rgb(255, 90, 80) else Color3.new(1, 1, 1)
	droga.Text = ("STOP %d OF %d"):format(etap, #Dane.PRZYSTANKI)
	droga.Visible = faza ~= "koniec"

	-- 3, 2, 1 przed odjazdem
	if faza == "wsiadaj" and zostalo and zostalo > 0 and zostalo <= 3 then
		if ostatniaLiczba ~= zostalo then
			ostatniaLiczba = zostalo
			pokazTekst(tostring(zostalo), rgb(255, 215, 70))
			dzwNuta(0.7, 0.9)
		end
	else
		ostatniaLiczba = nil
	end

	local k = kupa()
	znacznik.Adornee = k and k.PrimaryPart
	znacznik.Enabled = k ~= nil and not naKupie() and (faza == "wsiadaj" or niesie == true)
	znacznikTekst.Text = if niesie then "BRING IT HERE" else "HOP ON"
end

local odswiezOd = 0
RunService:BindToRenderStep("JelitaKlient", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local teraz = os.clock()
	if teraz > odswiezOd then
		odswiezOd = teraz + 0.12
		odswiez()
	end
	local cel = gdzieKupa()
	for i = #lecace, 1, -1 do
		local l = lecace[i]
		l.t += dt / 0.55
		if l.t >= 1 or not cel then
			l.m:Destroy()
			table.remove(lecace, i)
		else
			l.m:PivotTo(CFrame.new(l.skad:Lerp(cel + Vector3.new(0, 3, 0), l.t) + Vector3.new(0, math.sin(l.t * math.pi) * 5, 0)) * CFrame.Angles(l.t * 8, l.t * 5, 0))
		end
	end
	if not wJelitach then
		return
	end
	for m, cf in rzeczy do
		m:PivotTo(cf * CFrame.new(0, math.sin(teraz * 3 + cf.X) * 0.3, 0) * CFrame.Angles(0, teraz * 1.5, 0))
	end
	for p, z in poslancy do
		local nowa = z.poz:Lerp(p.Position, 1 - math.exp(-14 * dt))
		local d = (nowa - z.poz) * Vector3.new(1, 0, 1)
		if d.Magnitude > 0.02 then z.patrzy = z.patrzy:Lerp(d.Unit, 0.2) end
		z.poz = nowa
		local hop = math.abs(math.sin(teraz * 11)) * (if d.Magnitude > 0.02 then 0.9 else 0.15)
		z.m:PivotTo(CFrame.lookAlong(nowa + Vector3.new(0, hop, 0), z.patrzy + Vector3.new(0, 0.001, 0)) * CFrame.Angles(0, 0, math.sin(teraz * 11) * 0.2))
	end
	if naKupie() then steruj(teraz) end
	if trzesie > 0.02 then
		trzesie *= math.exp(-4 * dt)
		workspace.CurrentCamera.CFrame *= CFrame.new((math.random() - 0.5) * trzesie, (math.random() - 0.5) * trzesie, 0)
	end
end)
