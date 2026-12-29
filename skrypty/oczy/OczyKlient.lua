-- StarterPlayer.StarterPlayerScripts.OczyKlient (LocalScript)
-- Level w oczach u gracza: ekran w galce, znikajace kolory, powieki, napisy, znaczniki i fala lez.
-- Zasady liczy serwer (OczySerwer). Liczby i teksty: ReplicatedStorage.OczyLevelDane.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("OczyLevelDane"))
local Oczy = require(ReplicatedStorage:WaitForChild("OczyDane"))
local stan = ReplicatedStorage:WaitForChild("OczyStan")
local zdarzenie = ReplicatedStorage:WaitForChild("OczyZdarzenie")
local gracz = Players.LocalPlayer
local ekranGracza = gracz:WaitForChild("PlayerGui")
local WODA = Color3.fromRGB(90, 170, 235)
local ILE = Dane.NAJWIECEJ_CZOPKOW

local function mojRoot()
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	return if hum and hum.Health > 0 then postac:FindFirstChild("HumanoidRootPart") else nil
end

local function dzwiek(plik)
	local s = Instance.new("Sound")
	s.SoundId = plik
	s.Parent = SoundService
	return function(glosnosc, wysokosc)
		s.Volume, s.PlaybackSpeed = glosnosc, wysokosc
		s:Play()
	end
end
local dzwPlusk = dzwiek("rbxasset://sounds/impact_water.mp3")
local dzwMlask = dzwiek("rbxasset://sounds/splat.wav")

----------------------------------------------------------------- znikajace kolory i rozmazany obraz

local kolory = Instance.new("ColorCorrectionEffect")
kolory.Name = "OczyKolory"
kolory.Parent = Lighting
local mgla = Instance.new("BlurEffect")
mgla.Name = "OczyRozmazanie"
mgla.Size = 0
mgla.Parent = Lighting

local ustawione
local function odswiezKolory(wSrodku)
	local K = Dane.KOLORY[(stan:GetAttribute("Etap") or 1) - 1]
	local cel = if wSrodku and K then K else false
	if cel == ustawione then return end
	ustawione = cel
	TweenService:Create(kolory, TweenInfo.new(1.5), {
		TintColor = if cel then cel.tint else Color3.new(1, 1, 1),
		Saturation = if cel then cel.szaro else 0,
	}):Play()
end

----------------------------------------------------------------- napisy, powieki, woda na ekranie

local gui = Instance.new("ScreenGui")
gui.Name = "OczyGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Enabled = false
gui.Parent = ekranGracza
local function napis(wys, y, maks)
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Size, l.Position = UDim2.fromScale(0.7, wys), UDim2.fromScale(0.5, y)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Text = ""
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2.5
	obrys.Color = Color3.fromRGB(15, 25, 60)
	obrys.Parent = l
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maks
	limit.Parent = l
	l.Parent = gui
	return l
end
local licznik = napis(0.05, 0.01, 28)
local zadanie = napis(0.04, 0.062, 22)

-- pasek HP straznika
local pasek = Instance.new("Frame")
pasek.AnchorPoint, pasek.Position, pasek.Size = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.11), UDim2.fromScale(0.36, 0.022)
pasek.BackgroundColor3, pasek.BorderSizePixel, pasek.Visible = Color3.fromRGB(35, 10, 15), 0, false
pasek.Parent = gui
local pelny = Instance.new("Frame")
pelny.Size, pelny.BackgroundColor3, pelny.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(60, 190, 255), 0
pelny.Parent = pasek
for _, f in { pasek, pelny } do
	local rog = Instance.new("UICorner")
	rog.CornerRadius = UDim.new(0.5, 0)
	rog.Parent = f
end

local zaslona = Instance.new("ScreenGui")
zaslona.Name = "OczyPowieki"
zaslona.ResetOnSpawn = false
zaslona.IgnoreGuiInset = true
zaslona.DisplayOrder = 3 -- pod napisami, zeby bylo widac, co sie dzieje
zaslona.Parent = ekranGracza
local function plama(kolor)
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BorderSizePixel, f.Visible = kolor, 0, false
	f.Parent = zaslona
	return f
end
local gorna, dolna = plama(Color3.fromRGB(38, 8, 12)), plama(Color3.fromRGB(38, 8, 12))
gorna.Size, dolna.Size = UDim2.fromScale(1, 0.51), UDim2.fromScale(1, 0.51)
dolna.AnchorPoint = Vector2.new(0, 1)
local podWoda = plama(WODA)
podWoda.Size = UDim2.fromScale(1, 1)

-- 0 = oczy otwarte, 1 = zamkniete
local function powieki(ile)
	gorna.Visible, dolna.Visible = ile > 0, ile > 0
	gorna.Position = UDim2.fromScale(0, (ile - 1) * 0.51)
	dolna.Position = UDim2.fromScale(0, 1 + (1 - ile) * 0.51)
end
-- po naglym przeniesieniu do oczu (odrodzenie, teleport) sciany pojawiaja sie po chwili, wiec powieki otwieraja sie dopiero wtedy
local budziOd, budziPoz
local BUDZI = { Najmniej = 2.5, Najwiecej = 7, Otwiera = 0.6 }
local function rysujBudzenie(root, wSrodku, plynie)
	local poz = root and root.Position
	if poz and wSrodku and not plynie and (not budziPoz or (poz - budziPoz).Magnitude > 90) then budziOd = os.clock() end
	budziPoz = poz
	if not budziOd then return false end
	if not wSrodku then
		budziOd = nil
		return false
	end
	local t = os.clock() - budziOd
	if t < BUDZI.Najwiecej and (t < BUDZI.Najmniej or game:GetService("ContentProvider").RequestQueueSize > 0) then
		powieki(1)
		return true
	end
	if t < BUDZI.Najwiecej then budziOd = os.clock() - BUDZI.Najwiecej end -- wczytane: otwiera sie od teraz
	t = os.clock() - budziOd - BUDZI.Najwiecej
	if t >= BUDZI.Otwiera then
		budziOd = nil
		return false
	end
	powieki(1 - t / BUDZI.Otwiera)
	return true
end
local function rysujMrugniecie(wSrodku)
	local od = stan:GetAttribute("Mrugniecie")
	local t = od and workspace:GetServerTimeNow() - od
	local M = Dane.MRUGNIECIE
	if not wSrodku or not t or t < 0 or t > M.Zamyka + M.Ciemno + M.Otwiera then return powieki(0) end
	if t < M.Zamyka then return powieki(t / M.Zamyka) end
	t -= M.Zamyka + M.Ciemno
	powieki(if t < 0 then 1 else math.max(1 - t / M.Otwiera, 0))
end

----------------------------------------------------------------- znaczniki czopkow i swiatla

local kotwice = Instance.new("Folder")
kotwice.Name = "OczyEfekty"
kotwice.Parent = workspace
local znaczniki = {}
for i = 1, ILE do
	local p = Instance.new("Part")
	p.Name = "znacznik"
	p.Size, p.Transparency, p.Anchored = Vector3.one, 1, true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Parent = kotwice
	local b = Instance.new("BillboardGui")
	b.Size, b.AlwaysOnTop, b.Adornee, b.Enabled, b.ResetOnSpawn = UDim2.fromOffset(150, 56), true, p, false, false
	b.Parent = ekranGracza
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundTransparency, l.Font, l.TextSize = UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne, 22
	l.Parent = b
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Parent = l
	znaczniki[i] = { p = p, b = b, l = l }
end
local function znacznik(i, miejsce, tekst, kolor)
	local z = znaczniki[i]
	z.b.Enabled = miejsce ~= nil
	if not miejsce then return end
	z.p.Position = miejsce + Vector3.new(0, 10, 0)
	z.l.Text, z.l.TextColor3 = tekst, kolor
end

local ZOLTY = Color3.fromRGB(255, 240, 150)
local function odswiezNapisy(root)
	local faza, etap = stan:GetAttribute("Faza"), stan:GetAttribute("Etap") or 1
	gui.Enabled = root ~= nil
	local szefHP = faza == "straznik" and stan:GetAttribute("SzefHP")
	pasek.Visible = szefHP ~= nil and szefHP ~= false
	pelny.BackgroundColor3 = if faza == "strasz" then Color3.fromRGB(170, 60, 220) else Color3.fromRGB(60, 190, 255)
	if szefHP then pelny.Size = UDim2.fromScale(math.clamp(szefHP / (stan:GetAttribute("SzefMax") or szefHP), 0, 1), 1) end
	if root and (faza == "sygnal" or faza == "krople" or faza == "straznik") then
		for i = 1, ILE do znacznik(i) end
		if faza == "sygnal" then
			local niesie = gracz:GetAttribute("NiesieObraz")
			licznik.Text = ("Pictures swapped: %d/%d"):format(stan:GetAttribute("Sygnaly") or 0, Dane.SYGNAL.Ile)
			if niesie then
				local cel = Dane.SYGNAL.Gniazda[3 - niesie]
				zadanie.Text = ("Plug it into the %s eye"):format(if niesie == 1 then "left" else "right")
				znacznik(1, cel, ("PLUG IN\n%d m"):format((root.Position - cel).Magnitude), Dane.SYGNAL.Kolory[niesie])
			else
				zadanie.Text = "Take the glowing picture inside an eye"
				for i, p in Dane.SYGNAL.Zrodla do znacznik(i, p, ("PICTURE\n%d m"):format((root.Position - p).Magnitude), Dane.SYGNAL.Kolory[i]) end
			end
		elseif faza == "krople" then
			local konczy = stan:GetAttribute("KropleDo")
			licznik.Text = if konczy then ("Eye drops: %d s"):format(math.max(math.ceil(konczy - workspace:GetServerTimeNow()), 0)) else "Eye drops!"
			zadanie.Text = "Keep moving and stay out of the circles"
		else
			licznik.Text = "The eye guardian"
			local p = Dane.STRAZNIK.Miejsce
			local d = (root.Position - p).Magnitude
			zadanie.Text = if d > 75 then "It waits inside the right eye" else "Spit at it and stay out of the red circles"
			if d > 75 then znacznik(1, p, ("GUARDIAN\n%d m"):format(d), ZOLTY) end
		end
		return
	end
	if not root or (faza ~= "kolory" and faza ~= "strasz") then
		for i = 1, ILE do znacznik(i) end
		if faza == "lzy" then
			licznik.Text, zadanie.Text = "The human is crying!", "Let the tears carry you"
		else
			licznik.Text, zadanie.Text = "The eyes are broken!", "Go to the end of the stomach and break the wall with your red spit"
		end
		return
	end
	local K = Dane.KOLORY[etap]
	if faza == "strasz" or not K then
		local strach, wSwietle = stan:GetAttribute("Strach") or 0, false
		for _, s in Dane.SWIATLA do
			if ((root.Position - s) * Vector3.new(1, 0, 1)).Magnitude < Dane.SWIATLO_R then wSwietle = true end
		end
		pasek.Visible = true
		pelny.Size = UDim2.fromScale(strach, 1)
		licznik.Text = ("Scare the human: %d%%"):format(math.floor(strach * 100))
		zadanie.Text = if wSwietle then "Stay in the light! Your shadow on the screen is growing" else "Stand in the light inside an eye"
		for i = 1, ILE do
			local s = if wSwietle then nil else Dane.SWIATLA[i]
			znacznik(i, s, s and ("LIGHT\n%d m"):format((root.Position - s).Magnitude), ZOLTY)
		end
		return
	end
	local podpowiedz = workspace:GetServerTimeNow() > (stan:GetAttribute("PodpowiedzOd") or math.huge)
	local najblizszy, dystans = nil, math.huge
	for i = 1, ILE do
		local c = stan:GetAttribute("C" .. i)
		local d = c and (root.Position - c).Magnitude
		if d and d < dystans then najblizszy, dystans = c, d end
		znacznik(i, if podpowiedz then c else nil, d and ("CONE\n%d m"):format(d), K.kolor)
	end
	licznik.Text = ("%s cones: %d/%d"):format(K.nazwa:sub(1, 1) .. K.nazwa:sub(2):lower(), stan:GetAttribute("Wyrwane") or 0, K.ile)
	local nazwa = najblizszy and Oczy.gdzie(najblizszy)
	if nazwa and dystans < 26 then
		zadanie.Text = "A cone is right here. Hold to rip it out"
	elseif nazwa then
		zadanie.Text = ("You are in: %s   Closest cone: %s, %d m"):format(Oczy.gdzie(root.Position) or "a passage", nazwa, dystans)
	else
		zadanie.Text = ""
	end
end

----------------------------------------------------------------- ekran: to, co widzi czlowiek

local ekrany = {}
task.spawn(function()
	local level = workspace:WaitForChild("OczyLevel") -- Persistent, wiec jest u kazdego
	for i = 1, 2 do ekrany[i] = level:WaitForChild("ekran " .. i):WaitForChild("Widok") end
end)
-- cien wirusa: czarna kula z wypustkami, rogami i czerwonymi oczami, zlozona z ramek
local function zrobCien(g)
	local c = Instance.new("Frame")
	c.Name, c.AnchorPoint, c.BackgroundTransparency, c.ZIndex = "cien", Vector2.new(0.5, 0.5), 1, 8
	local kwadrat = Instance.new("UIAspectRatioConstraint")
	kwadrat.Parent = c
	local function f(x, y, w, h, obrot, kolor, z, okragle)
		local r = Instance.new("Frame")
		r.AnchorPoint, r.Position, r.Size, r.Rotation = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h), obrot
		r.BackgroundColor3, r.BorderSizePixel, r.ZIndex = kolor, 0, z
		if okragle then
			local rog = Instance.new("UICorner")
			rog.CornerRadius = UDim.new(0.5, 0)
			rog.Parent = r
		end
		r.Parent = c
	end
	local CZARNY, CZERWONY = Color3.fromRGB(12, 6, 16), Color3.fromRGB(255, 40, 30)
	f(0.5, 0.5, 0.62, 0.62, 0, CZARNY, 8, true)
	for i = 0, 9 do
		local a = math.rad(i * 36 + 18)
		local x, y = math.cos(a), math.sin(a)
		f(0.5 + x * 0.36, 0.5 + y * 0.36, 0.2, 0.06, math.deg(a), CZARNY, 8)
		f(0.5 + x * 0.45, 0.5 + y * 0.45, 0.1, 0.1, 0, CZARNY, 8, true)
	end
	f(0.36, 0.17, 0.08, 0.26, -24, CZARNY, 8)
	f(0.64, 0.17, 0.08, 0.26, 24, CZARNY, 8)
	f(0.39, 0.45, 0.15, 0.07, 18, CZERWONY, 9, true)
	f(0.61, 0.45, 0.15, 0.07, -18, CZERWONY, 9, true)
	f(0.5, 0.63, 0.26, 0.06, 0, CZERWONY, 9, true)
	c.Parent = g
	return c
end
local function rysujEkrany(czas)
	local strach = if stan:GetAttribute("Faza") == "strasz" then stan:GetAttribute("Strach") or 0 else 0
	local lzyOd = stan:GetAttribute("Faza") == "lzy" and stan:GetAttribute("LzyOd")
	local widok = Dane.WIDOKI[math.floor(workspace:GetServerTimeNow() / Dane.WIDOK_CO) % #Dane.WIDOKI + 1]
	for _, g in ekrany do
		local niebo, ziemia, potwor = g:FindFirstChild("niebo"), g:FindFirstChild("ziemia"), g:FindFirstChild("rzecz5")
		if not (niebo and ziemia and potwor) then continue end
		niebo.BackgroundColor3 = if lzyOd then Color3.fromRGB(150, 20, 20) else widok.niebo
		ziemia.BackgroundColor3 = if lzyOd then Color3.fromRGB(70, 8, 12) else widok.ziemia
		for n = 1, 4 do
			local l, r = g:FindFirstChild("rzecz" .. n), widok[n]
			if not l then continue end
			l.Visible = not lzyOd
			l.Text = r[1]
			-- czlowiek troche rusza glowa
			l.Position = UDim2.fromScale(r[2] + math.sin(czas * 0.7) * 0.015, r[3] + math.sin(czas * 1.6 + n) * 0.012)
			l.Size = UDim2.fromScale(r[4], r[4])
		end
		potwor.Visible = false
		local cien = g:FindFirstChild("cien") or zrobCien(g)
		cien.Visible = lzyOd or strach > 0
		if cien.Visible then
			local duzy = if lzyOd then 1.5 else 0.2 + strach * 1.0
			local drzy = if lzyOd then 0.012 else 0.004
			cien.Size = UDim2.fromScale(duzy, duzy)
			cien.Position = UDim2.fromScale(0.5 + math.sin(czas * 25) * drzy, 0.5 + math.cos(czas * 21) * drzy)
		end
	end
end

----------------------------------------------------------------- lzy

local woda -- wielka tafla, ktora sie podnosi
local splyw -- { od, start, koniec, czas }
local function rysujLzy(root, wSrodku, dt)
	local od = stan:GetAttribute("Faza") == "lzy" and stan:GetAttribute("LzyOd")
	local L = Dane.LZY
	local kamera = workspace.CurrentCamera
	if od and wSrodku and not splyw then
		if not woda then
			woda = Instance.new("Part")
			woda.Name = "lzy"
			woda.Anchored, woda.CanCollide, woda.CanTouch, woda.CanQuery, woda.CastShadow = true, false, false, false, false
			woda.Material, woda.Color, woda.Transparency = Enum.Material.SmoothPlastic, WODA, 0.4
			woda.Parent = kotwice
			dzwPlusk(0.8, 0.6)
		end
		local t = math.clamp((workspace:GetServerTimeNow() - od - 1.5) / (L.Rosnie - 1.5), 0, 1)
		local wys = math.max(L.Wysoko * t, 0.1)
		woda.Size = Vector3.new(480, wys, 820)
		woda.Position = Vector3.new(-535, Oczy.PODLOGA + wys / 2 + math.sin(os.clock() * 3) * 0.15, 303)
	elseif woda then
		woda:Destroy()
		woda = nil
	end
	if splyw then
		local t = (os.clock() - splyw.od) / splyw.czas
		if t >= 1 or not root then
			splyw = nil
			if root then root.AssemblyLinearVelocity = Vector3.new(15, 0, 0) end
		else
			local droga = splyw.koniec - splyw.start
			local p = splyw.start + droga * t + Vector3.new(0, math.sin(t * 26) * 0.8, 0)
			root.CFrame = CFrame.lookAlong(p, droga.Unit) * CFrame.Angles(0, 0, math.sin(t * 18) * 0.4)
			root.AssemblyLinearVelocity = droga / splyw.czas
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end
	local zalany = splyw ~= nil or (woda ~= nil and kamera.CFrame.Position.Y < woda.Position.Y + woda.Size.Y / 2)
	podWoda.Visible = zalany
	if zalany then podWoda.BackgroundTransparency = 0.5 + math.sin(os.clock() * 5) * 0.06 end
	if od and wSrodku then -- czlowiek placze i wszystko sie trzesie
		local r = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * 0.35
		kamera.CFrame *= CFrame.new(r)
	end
end

----------------------------------------------------------------- zdarzenia z serwera

local function kawalki(srodek, kolor)
	for _ = 1, 14 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * (0.4 + math.random() * 0.6)
		p.Color, p.Material = kolor, Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Position = srodek + Vector3.new(0, 4, 0)
		p.Parent = kotwice
		local kier = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 22
		TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = p.Position + kier, Size = Vector3.one * 0.05 }):Play()
		task.delay(0.7, p.Destroy, p)
	end
end
-- kolko na podlodze rosnie, a z gory spada kropla
local function kropla(punkt, czas, r, kolor)
	local function czesc(ksztalt, rozmiar, cf, przezroczyste)
		local p = Instance.new("Part")
		p.Shape, p.Size, p.CFrame, p.Color, p.Material, p.Transparency = ksztalt, rozmiar, cf, kolor, Enum.Material.Neon, przezroczyste
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Parent = kotwice
		return p
	end
	local PION = CFrame.Angles(0, 0, math.pi / 2)
	local obwod = czesc(Enum.PartType.Cylinder, Vector3.new(0.15, r * 2, r * 2), CFrame.new(punkt + Vector3.new(0, 0.25, 0)) * PION, 0.75)
	local srodek = czesc(Enum.PartType.Cylinder, Vector3.new(0.2, 0.5, 0.5), CFrame.new(punkt + Vector3.new(0, 0.3, 0)) * PION, 0.35)
	TweenService:Create(srodek, TweenInfo.new(czas, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, r * 2, r * 2) }):Play()
	local kula = czesc(Enum.PartType.Ball, Vector3.one * r * 0.9, CFrame.new(punkt + Vector3.new(0, 26, 0)), 0.2)
	TweenService:Create(kula, TweenInfo.new(czas, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = punkt + Vector3.new(0, 1, 0) }):Play()
	task.wait(czas)
	for _, p in { obwod, srodek, kula } do p:Destroy() end
	kawalki(punkt - Vector3.new(0, 3, 0), kolor)
	local root = mojRoot()
	if root and (root.Position - punkt).Magnitude < 40 then dzwPlusk(0.35, 1.3) end
end

-- czlowiek trze oko: na podlodze rosnie cien, a z sufitu wciska sie wielki palec i zaraz sie cofa
local trzesDo = 0
local function palec(punkt, czas, r, kolor)
	local PION = CFrame.Angles(0, 0, math.pi / 2)
	local function czesc(ksztalt, rozmiar, cf, barwa, przezroczyste)
		local p = Instance.new("Part")
		p.Shape, p.Size, p.CFrame, p.Color, p.Material, p.Transparency = ksztalt, rozmiar, cf, barwa, Enum.Material.SmoothPlastic, przezroczyste
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Parent = kotwice
		return p
	end
	local obwod = czesc(Enum.PartType.Cylinder, Vector3.new(0.15, r * 2, r * 2), CFrame.new(punkt + Vector3.new(0, 0.25, 0)) * PION, Color3.fromRGB(255, 70, 50), 0.6)
	obwod.Material = Enum.Material.Neon
	local cien = czesc(Enum.PartType.Cylinder, Vector3.new(0.2, 1, 1), CFrame.new(punkt + Vector3.new(0, 0.3, 0)) * PION, Color3.fromRGB(45, 12, 18), 0.35)
	TweenService:Create(cien, TweenInfo.new(czas, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, r * 2, r * 2) }):Play()
	local gr = r * 1.7 -- grubosc palca
	local obrot = CFrame.Angles(0, math.random() * 2 * math.pi, 0)
	local czesci = {
		{ czesc(Enum.PartType.Ball, Vector3.one * gr, CFrame.new(), kolor, 0), CFrame.new(0, gr / 2, 0) },
		{ czesc(Enum.PartType.Cylinder, Vector3.new(70, gr, gr), CFrame.new(), kolor, 0), CFrame.new(0, gr / 2 + 35, 0) * PION },
		{ czesc(Enum.PartType.Ball, Vector3.one, CFrame.new(), Color3.fromRGB(255, 226, 214), 0), CFrame.new(0, gr * 0.62, -gr * 0.42) }, -- paznokiec
	}
	local siatka = Instance.new("SpecialMesh")
	siatka.MeshType, siatka.Scale = Enum.MeshType.Sphere, Vector3.new(gr * 0.62, gr * 0.8, gr * 0.3)
	siatka.Parent = czesci[3][1]
	for k = 1, 2 do -- zgiecia palca
		table.insert(czesci, { czesc(Enum.PartType.Cylinder, Vector3.new(0.7, gr * 1.03, gr * 1.03), CFrame.new(), kolor:Lerp(Color3.fromRGB(150, 70, 60), 0.35), 0), CFrame.new(0, gr * (1.35 + k * 0.13), 0) * PION })
	end
	local function ustaw(wys, sekundy, styl, kierunek)
		local baza = CFrame.new(punkt + Vector3.new(0, wys, 0)) * obrot
		for _, c in czesci do
			if sekundy then TweenService:Create(c[1], TweenInfo.new(sekundy, styl, kierunek), { CFrame = baza * c[2] }):Play() else c[1].CFrame = baza * c[2] end
		end
	end
	ustaw(95)
	ustaw(0.2, czas, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)
	task.wait(czas)
	obwod:Destroy()
	cien:Destroy()
	local root = mojRoot()
	if root and (root.Position - punkt).Magnitude < 60 then
		trzesDo = os.clock() + 0.45
		dzwPlusk(0.8, 0.55)
	end
	task.wait(0.35)
	ustaw(95, 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.8)
	for _, c in czesci do c[1]:Destroy() end
end
local function rysujTrzesienie()
	local ile = (trzesDo - os.clock()) / 0.45
	if ile > 0 then workspace.CurrentCamera.CFrame *= CFrame.new((math.random() - 0.5) * ile * 1.4, (math.random() - 0.5) * ile * 1.4, 0) end
end

-- oko sie obraca: gracz zjezdza w bok, ale nie przez sciany
local pchniecie, pchajDo = Vector3.zero, 0
local SCIANY = RaycastParams.new()
SCIANY.FilterType = Enum.RaycastFilterType.Include
SCIANY.RespectCanCollide = true
local function rysujSpojrzenie(root, wSrodku, dt)
	if not root or not wSrodku or os.clock() > pchajDo then return end
	local oczy = workspace:FindFirstChild("Oczy")
	if not oczy then return end
	SCIANY.FilterDescendantsInstances = { oczy }
	local ruch = pchniecie * dt
	if not workspace:Raycast(root.Position, ruch.Unit * (ruch.Magnitude + 2.2), SCIANY) then root.CFrame += ruch end
	workspace.CurrentCamera.CFrame *= CFrame.Angles(0, 0, math.rad(9) * math.sin((pchajDo - os.clock()) * 4) * math.sign(pchniecie.X + pchniecie.Z))
end

-- oko lzawi: plytka woda na podlodze, a gracz slizga sie po niej szybciej
local kaluza
local function rysujFale(root, wSrodku, dt)
	local K = Dane.WYDARZENIA.fala
	local zostalo = (stan:GetAttribute("FalaDo") or 0) - workspace:GetServerTimeNow()
	if not wSrodku or zostalo <= 0 or stan:GetAttribute("Faza") ~= "kolory" then
		if kaluza then
			kaluza:Destroy()
			kaluza = nil
		end
		return
	end
	if not kaluza then
		kaluza = Instance.new("Part")
		kaluza.Name = "fala"
		kaluza.Anchored, kaluza.CanCollide, kaluza.CanTouch, kaluza.CanQuery, kaluza.CastShadow = true, false, false, false, false
		kaluza.Material, kaluza.Color, kaluza.Transparency = Enum.Material.SmoothPlastic, WODA, 0.35
		kaluza.Parent = kotwice
		dzwPlusk(0.8, 0.7)
	end
	local wys = math.max(K.Wysoko * math.clamp(math.min(K.Trwa - zostalo, zostalo), 0, 1), 0.1)
	kaluza.Size = Vector3.new(480, wys, 820)
	kaluza.Position = Vector3.new(-535, Oczy.PODLOGA + wys / 2 + math.sin(os.clock() * 4) * 0.12, 303)
	local hum = root.Parent:FindFirstChildOfClass("Humanoid")
	local oczy = workspace:FindFirstChild("Oczy")
	local kier = hum and hum.MoveDirection * Vector3.new(1, 0, 1)
	if not kier or not oczy or kier.Magnitude < 0.1 then return end
	SCIANY.FilterDescendantsInstances = { oczy }
	local ruch = kier.Unit * K.Szybciej * dt
	if not workspace:Raycast(root.Position, ruch.Unit * (ruch.Magnitude + 2.2), SCIANY) then root.CFrame += ruch end
end

local numerRozmazania = 0
zdarzenie.OnClientEvent:Connect(function(co, a, b, c, d)
	if co == "Wyrwany" then
		kawalki(a, b)
		dzwMlask(0.8, 0.7)
	elseif co == "Rozmaz" then -- ugryzla bakteria oka
		numerRozmazania += 1
		local moj = numerRozmazania
		mgla.Size = 22
		task.wait(a * 0.4)
		if moj == numerRozmazania then TweenService:Create(mgla, TweenInfo.new(a * 0.6), { Size = 0 }):Play() end
	elseif co == "Kropla" then
		kropla(a, b, c, d)
	elseif co == "Palec" then
		palec(a, b, c, d)
	elseif co == "Spojrz" then
		pchniecie, pchajDo = a, os.clock() + b
	elseif co == "Splyw" then
		splyw = { od = os.clock(), start = a, koniec = b, czas = c }
		dzwPlusk(1, 0.8)
	end
end)

----------------------------------------------------------------- petla

local odswiezOd, bylo = 0, false
RunService.RenderStepped:Connect(function(dt)
	local root = mojRoot()
	local wSrodku = root ~= nil and Oczy.wOczach(root.Position)
	if not rysujBudzenie(root, wSrodku, splyw ~= nil or stan:GetAttribute("Faza") == "lzy") then rysujMrugniecie(wSrodku) end
	rysujTrzesienie()
	rysujFale(root, wSrodku, dt)
	rysujSpojrzenie(root, wSrodku, dt)
	rysujLzy(root, wSrodku, dt)
	local teraz = os.clock()
	if teraz < odswiezOd then return end
	odswiezOd = teraz + 0.1
	if root then odswiezKolory(wSrodku) end -- po smierci swiat zostaje taki, jaki byl
	if wSrodku or bylo then odswiezNapisy(if wSrodku then root else nil) end
	bylo = wSrodku
	if wSrodku then rysujEkrany(teraz) end
end)
