-- StarterPlayer.StarterPlayerScripts.BrzuchKlient (LocalScript)
-- Level w brzuchu "The Gum", strona gracza: przepis, znaczniki, spadajace jedzenie, kwas i balony z gumy, licznik burgerow.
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

----------------------------------------------------------------- spadajace jedzenie i rzuty

local spada, leci = {}, {}
local trzesie = 0
local wBrzuchu = false

local KOLOR_JEDZENIA = {
	burger = Color3.fromRGB(214, 146, 72), winogrono = Color3.fromRGB(120, 50, 150), pizza = Color3.fromRGB(250, 200, 85),
	paczek = Color3.fromRGB(255, 130, 180), jablko = Color3.fromRGB(210, 35, 40), cytryna = Color3.fromRGB(255, 232, 60),
	papryczka = Color3.fromRGB(225, 30, 20), cola = Color3.fromRGB(120, 40, 25),
}

local function zacznijSpadac(wzor, punkt, wys, czas, r, zostaje)
	local model = wzory:WaitForChild(wzor):Clone()
	local pol = model:GetExtentsSize().Y / 2
	model:PivotTo(CFrame.new(punkt + Vector3.new(0, wys, 0)))
	model.Parent = efekty
	table.insert(spada, {
		model = model, punkt = punkt, wys = wys, czas = czas, r = r, pol = pol, zostaje = zostaje, wzor = wzor, t = 0,
		obrot = CFrame.Angles(0, math.random() * 6, 0), krec = (math.random() - 0.5) * 5,
		cien = krag(punkt, 0.4, Color3.fromRGB(70, 0, 10), 0.35), obrys = krag(punkt - Vector3.new(0, 0.05, 0), r, Color3.fromRGB(255, 60, 40), 0.75),
	})
end

local function ruszajSpadajace(dt)
	for i = #spada, 1, -1 do
		local s = spada[i]
		s.t += dt
		local a = s.t / s.czas
		if a < 1 then
			local d = 0.8 + (s.r * 2 - 0.8) * a
			s.cien.Size = Vector3.new(0.15, d, d)
			local y = s.pol + s.wys * (1 - a * a)
			s.model:PivotTo(CFrame.new(s.punkt + Vector3.new(0, y, 0)) * s.obrot * CFrame.Angles(s.krec * (1 - a), 0, 0))
		elseif not s.lezy then
			s.lezy = true
			s.cien:Destroy()
			s.obrys:Destroy()
			s.model:PivotTo(CFrame.new(s.punkt + Vector3.new(0, s.pol - 0.3, 0)) * s.obrot)
			rozprysk(s.punkt + Vector3.new(0, 0.5, 0), KOLOR_JEDZENIA[s.wzor] or ZIELONY, 6, s.r, 0.7)
			dzwSpadl(0.7, 0.7 + math.random() * 0.2, s.punkt)
			local root = mojaPostac()
			if root then trzesie = math.max(trzesie, 0.35 * math.clamp(1 - (root.Position - s.punkt).Magnitude / 25, 0, 1)) end
			if s.zostaje then -- lezacy skladnik pokazuje juz serwer
				s.model:Destroy()
				table.remove(spada, i)
			end
		elseif s.t > s.czas + 2.5 then -- wsiaka w podloge
			local w = (s.t - s.czas - 2.5) / 0.7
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
			dzwPlusk(0.6, if l.rodzaj == "guma" then 0.6 else 1.2, l.dokad)
			l.kula:Destroy()
			l.obrys:Destroy()
			table.remove(leci, i)
		else
			l.kula.Position = l.skad:Lerp(l.dokad, a) + Vector3.new(0, math.sin(a * math.pi) * l.luk, 0)
		end
	end
end

local function kaluza(punkt, r, czas)
	local k = krag(punkt, r, ZIELONY, 0.25)
	TweenService:Create(k, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, math.max(czas - 0.4, 0)), { Transparency = 1 }):Play()
	task.delay(czas, k.Destroy, k)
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
panel.Size = UDim2.fromOffset(236, 38 + WIERSZ * #Dane.SKLADNIKI)
panel.BackgroundColor3 = Color3.fromRGB(45, 10, 18)
panel.BackgroundTransparency = 0.35
panel.BorderSizePixel = 0
panel.Parent = gui
local rog = Instance.new("UICorner")
rog.CornerRadius = UDim.new(0, 12)
rog.Parent = panel
local skala = Instance.new("UIScale")
skala.Parent = panel
napis(panel, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 6), 20).Text = "SUPER ACID RECIPE"
local wiersze = {}
for nr, s in Dane.SKLADNIKI do
	local y = 32 + (nr - 1) * WIERSZ
	local kropka = Instance.new("Frame")
	kropka.Size, kropka.Position = UDim2.fromOffset(16, 16), UDim2.fromOffset(12, y + 4)
	kropka.BackgroundColor3 = s.kolor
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
	wiersze[nr] = l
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
local znaczniki = {}
for nr, s in Dane.SKLADNIKI do znaczniki[nr] = znacznik(string.upper(s.nazwa), s.kolor:Lerp(Color3.new(1, 1, 1), 0.3), false, 90) end
local doJeziora = znacznik("POUR IT HERE", Color3.fromRGB(255, 240, 120), true, 1000)
local doGumy = znacznik("SHOOT THE GUM", ROZOWY, true, 1000)

-- pasek HP gumy
local pasekGumy = Instance.new("BillboardGui")
pasekGumy.Size = UDim2.fromScale(14, 1.2)
pasekGumy.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
pasekGumy.MaxDistance = 120
pasekGumy.ResetOnSpawn = false
pasekGumy.Enabled = false
local tlo = Instance.new("Frame")
tlo.Size, tlo.BackgroundColor3, tlo.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(60, 10, 35), 0
tlo.Parent = pasekGumy
local hpGumy = Instance.new("Frame")
hpGumy.Size, hpGumy.BackgroundColor3, hpGumy.BorderSizePixel = UDim2.fromScale(1, 1), ROZOWY, 0
hpGumy.Parent = tlo
pasekGumy.Parent = gracz.PlayerGui

----------------------------------------------------------------- guma: im mniej HP, tym wiekszy balon

local balon -- { czesc, d }
local function rysujGume(dt)
	local guma = level:FindFirstChild("Guma")
	local srodek = guma and guma.PrimaryPart
	local hum = guma and guma:FindFirstChildOfClass("Humanoid")
	local walka = stan:GetAttribute("Faza") == "guma" and srodek ~= nil and hum ~= nil
	pasekGumy.Enabled = walka
	if not walka then
		if balon then
			balon.czesc:Destroy()
			balon = nil
		end
		return
	end
	local ile = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
	pasekGumy.Adornee = srodek
	hpGumy.Size = UDim2.fromScale(ile, 1)
	balon = balon or { czesc = czesc(Enum.PartType.Ball, Vector3.one, CFrame.new(srodek.Position), ROZOWY:Lerp(Color3.new(1, 1, 1), 0.25), 0.3), d = 1 }
	local cel = 2 + (1 - ile) * 9 + math.sin(os.clock() * 3) * 0.4
	balon.d += (cel - balon.d) * (1 - math.exp(-5 * dt))
	balon.czesc.Size = Vector3.one * balon.d
	balon.czesc.Position = srodek.Position + Vector3.new(-srodek.Size.X / 2 - balon.d * 0.35, 1, 0)
end

local function pilnujGumy(guma)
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

local lepkiDo = 0
zdarzenie.OnClientEvent:Connect(function(co, a, b, c, d, e, f)
	if co == "Spada" then
		zacznijSpadac(a, b, c, d, e, f)
	elseif co == "Lob" then
		local kolor = if a == "guma" then ROZOWY else ZIELONY
		table.insert(leci, {
			rodzaj = a, skad = b, dokad = c, czas = d, r = e, t = 0, kolor = kolor, luk = math.clamp((c - b).Magnitude * 0.3, 2, 9),
			kula = czesc(Enum.PartType.Ball, Vector3.one * (if a == "guma" then 3.4 else 1.8), CFrame.new(b), kolor, 0.1),
			obrys = krag(c, e, kolor, 0.6),
		})
	elseif co == "Kaluza" then
		kaluza(a, b, c)
	elseif co == "Trafiony" then
		trzesie = 0.9
	elseif co == "Lepki" then
		lepkiDo = os.clock() + a
	elseif co == "Wlane" then
		local s = Dane.SKLADNIKI[a]
		dzwPlusk(1, 0.7, Dane.JEZIORO)
		for i = 0, 4 do
			task.delay(i * 0.25, function()
				rozprysk(Dane.JEZIORO + Vector3.new(math.random(-14, 14), 0, math.random(-14, 14)), s.kolor, 10, 9, 1.8)
			end)
		end
	end
end)

----------------------------------------------------------------- co chwile: napisy, znaczniki, przyciski

local function odswiez()
	local root = mojaPostac()
	if root then wBrzuchu = Pluca.brzuch(root.Position) ~= nil end
	gui.Enabled = wBrzuchu
	local faza = stan:GetAttribute("Faza")
	local niose = gracz:GetAttribute("NiesieSkladnik")
	local ladunki = gracz:GetAttribute("SuperKwas") or 0

	local jezioro = level:FindFirstChild("Jezioro")
	if jezioro then
		local wlej, nabierz = jezioro:FindFirstChild("Wlej"), jezioro:FindFirstChild("Nabierz")
		if wlej then wlej.Enabled = niose ~= nil and faza == "gra" end
		if nabierz then nabierz.Enabled = faza == "guma" and ladunki < Dane.LADUNKI end
	end
	doJeziora.Adornee = jezioro
	doJeziora.Enabled = wBrzuchu and jezioro ~= nil and ((faza == "gra" and niose ~= nil) or (faza == "guma" and ladunki == 0))
	doJeziora:FindFirstChildOfClass("TextLabel").Text = if faza == "guma" then "FILL UP HERE" else "POUR IT HERE"
	local guma = level:FindFirstChild("Guma")
	doGumy.Adornee = guma and guma.PrimaryPart
	doGumy.Enabled = wBrzuchu and guma ~= nil and faza == "guma" and ladunki > 0
	for nr, z in znaczniki do
		local miejsce = level:FindFirstChild("Skladnik " .. nr)
		local pr = miejsce and miejsce:FindFirstChild("Wez")
		z.Adornee = miejsce
		z.Enabled = wBrzuchu and pr ~= nil and pr.Enabled and faza == "gra"
	end
	if not wBrzuchu then return end

	local ekran = workspace.CurrentCamera.ViewportSize
	skala.Scale = math.clamp(ekran.Y / 850, 0.6, 1)
	panel.Visible = faza == "gra"
	for nr, l in wiersze do
		local s = Dane.SKLADNIKI[nr]
		local jest = stan:GetAttribute("S" .. nr) == true
		l.Text = if jest then s.nazwa .. ": done" elseif niose == nr then s.nazwa .. ": in your hands" else s.nazwa .. " (" .. s.skad .. ")"
		l.TextColor3 = if jest then Color3.fromRGB(130, 255, 130) elseif niose == nr then Color3.fromRGB(255, 240, 120) else Color3.new(1, 1, 1)
	end
	if faza == "gra" then
		zadanie.Text = if niose then "Carry it to the acid lake and pour it in"
			else "Find the ingredients. You can carry only one at a time"
	elseif faza == "guma" then
		zadanie.Text = if ladunki > 0 then ("Super acid shots: %d. Shoot the gum at the exit!"):format(ladunki) else "Fill up with super acid at the lake"
	else
		zadanie.Text = "Go through the open exit to the intestines"
	end
	local od = stan:GetAttribute("DeszczOd")
	local a = od and (workspace:GetServerTimeNow() - od) / Dane.DESZCZ.Trwa
	licznik.Text = if a then Dane.TEKST.Licznik:format(math.floor(math.clamp(a, 0, 1) * Dane.DESZCZ.Ile), Dane.DESZCZ.Ile) else ""
end

local odswiezOd = 0
-- po kamerze, zeby uderzenie moglo nia potrzasnac
RunService:BindToRenderStep("BrzuchKlient", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if os.clock() > odswiezOd then
		odswiezOd = os.clock() + 0.15
		odswiez()
	end
	ruszajSpadajace(dt)
	if not wBrzuchu then return end
	rysujGume(dt)
	if trzesie > 0.02 then
		trzesie *= math.exp(-5 * dt)
		workspace.CurrentCamera.CFrame *= CFrame.new((math.random() - 0.5) * trzesie, (math.random() - 0.5) * trzesie, 0)
	end
end)

-- guma na nogach: gracz ledwo idzie
RunService.PreSimulation:Connect(function()
	if os.clock() > lepkiDo then return end
	local root = mojaPostac()
	if not root or root.Anchored then return end
	local v = root.AssemblyLinearVelocity
	local bok = v * PLASKO
	if bok.Magnitude > 4 then root.AssemblyLinearVelocity = bok.Unit * 4 + Vector3.new(0, math.min(v.Y, 12), 0) end
end)
