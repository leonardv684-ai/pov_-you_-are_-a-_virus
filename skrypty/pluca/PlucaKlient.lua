-- StarterPlayer.StarterPlayerScripts.PlucaKlient (LocalScript)
-- Level w plucach, strona gracza: wiatr w gore (droga powrotna), oddech, sluz, skurcz tunelu, kaszel, wyglad wrogow, napisy, podwojny skok.
-- Obrazenia i postep liczy PlucaSerwer. Liczby: ReplicatedStorage.PlucaDane.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Dane = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local stanAll = ReplicatedStorage:WaitForChild("PlucaStan")
local stany = { stanAll:WaitForChild("1"), stanAll:WaitForChild("2") }
local zdarzenie = ReplicatedStorage:WaitForChild("PlucaZdarzenie")
local wzory = ReplicatedStorage:WaitForChild("PlucaWzory")
local pluca = workspace:WaitForChild("Pluca")
local level = pluca:WaitForChild("level")
local gracz = Players.LocalPlayer
local PLASKO = Vector3.new(1, 0, 1)
local STUDNIA = Vector3.new(-134, -400, 88) -- tu czekaja nieuzywane czesci

local efekty = Instance.new("Folder")
efekty.Name = "PlucaEfekty"
efekty.Parent = workspace

local function mojaPostac()
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return root, hum end
	return nil
end

local function czesc(rozmiar, kolor, ksztalt)
	local p = Instance.new("Part")
	p.Shape = ksztalt or Enum.PartType.Ball
	p.Size = rozmiar
	p.Color = kolor
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Position = STUDNIA
	p.Parent = efekty
	return p
end

----------------------------------------------------------------- dzwiek (bez miejsca w swiecie)

local glosnik = Instance.new("AudioDeviceOutput")
glosnik.Name = "PlucaDzwiek"
glosnik.Parent = efekty
local function dzwiek(plik)
	local a = Instance.new("AudioPlayer")
	a.Asset = plik
	a.Parent = efekty
	local w = Instance.new("Wire")
	w.SourceInstance = a
	w.TargetInstance = glosnik
	w.Parent = a
	return function(glosnosc, szybkosc, od)
		a.Volume = glosnosc
		a.PlaybackSpeed = szybkosc
		a.TimePosition = od or 0
		a:Play()
	end
end
local dzwPowietrze = dzwiek("rbxasset://sounds/action_falling.ogg")
local dzwKaszel = dzwiek(Dane.KICHNIECIE)
local dzwKomorka = dzwiek(Dane.ROZWALENIE)
local dzwPlusk = dzwiek("rbxasset://sounds/impact_water.mp3")

-- zakazona komorka pęka z mlasnieciem: slyszy je kazdy, kto jest w tym plucu
for nr, stan in stany do
	for pokoj = 1, 5 do
		local ile = stan:GetAttribute("Z" .. pokoj) or 0
		stan:GetAttributeChangedSignal("Z" .. pokoj):Connect(function()
			local teraz = stan:GetAttribute("Z" .. pokoj) or 0
			local root = teraz > ile and mojaPostac()
			ile = teraz
			if root and Dane.gdzie(root.Position) == nr then dzwKomorka(1, 0.95 + math.random() * 0.15) end
		end)
	end
end

-- muzyka gra w plucach i w przejsciu do brzucha, cichnie po wyjsciu. Brzuch ma wlasna: BrzuchMuzyka
local muzyka = Instance.new("AudioPlayer")
muzyka.Name = "PlucaMuzyka"
muzyka.Asset = Dane.MUZYKA
muzyka.Looping = true
muzyka.Volume = 0
muzyka.Parent = efekty
local kabelMuzyki = Instance.new("Wire")
kabelMuzyki.SourceInstance = muzyka
kabelMuzyki.TargetInstance = glosnik
kabelMuzyki.Parent = muzyka
task.spawn(function()
	local gra, cicho = false, 0
	while true do
		local root = mojaPostac()
		if root then -- po smierci gra dalej, az gracz sie odrodzi
			local wSrodku = Dane.gdzie(root.Position) ~= nil or (Dane.przelyk(root.Position) or 99) <= 10 -- nie w brzuchu i nie w jelitach
			if wSrodku ~= gra then
				gra = wSrodku
				cicho = os.clock() + 2
				if gra and not muzyka.IsPlaying then muzyka:Play() end
				TweenService:Create(muzyka, TweenInfo.new(1.5), { Volume = if gra then Dane.MUZYKA_GLOSNOSC else 0 }):Play()
			end
		end
		if not gra and muzyka.IsPlaying and os.clock() > cicho then muzyka:Stop() end
		task.wait(0.25)
	end
end)

----------------------------------------------------------------- popychanie, zawsze w bok

local pchniecie, pchajDo = Vector3.zero, 0
local function pchnij(v, czas)
	pchniecie = v * PLASKO
	pchajDo = os.clock() + czas
end

----------------------------------------------------------------- ekran

local gui = Instance.new("ScreenGui")
gui.Name = "PlucaGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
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
local licznik = napis("Licznik", UDim2.fromScale(0.6, 0.05), UDim2.fromScale(0.5, 0.01), 28)
local zadanie = napis("Zadanie", UDim2.fromScale(0.7, 0.04), UDim2.fromScale(0.5, 0.062), 22)
local oddechNapis = napis("Oddech", UDim2.fromScale(0.4, 0.04), UDim2.fromScale(0.5, 0.105), 22)
local tytul, tytulObrys = napis("Tytul", UDim2.fromScale(0.8, 0.12), UDim2.fromScale(0.5, 0.2), 80)
local podtytul, podtytulObrys = napis("Podtytul", UDim2.fromScale(0.8, 0.06), UDim2.fromScale(0.5, 0.325), 34)
tytul.TextColor3 = Color3.fromRGB(130, 215, 255)
local leczenie, leczenieObrys = napis("Leczenie", UDim2.fromScale(0.3, 0.05), UDim2.fromScale(0.5, 0.15), 32)
leczenie.TextColor3 = Color3.fromRGB(120, 255, 120)

local numerLeczenia = 0
local function pokazLeczenie()
	numerLeczenia += 1
	local moj = numerLeczenia
	leczenie.Text = "NEW ROOM: FULL HP!"
	leczenie.TextTransparency, leczenieObrys.Transparency = 0, 0
	task.wait(2.5)
	if moj ~= numerLeczenia then return end
	local info = TweenInfo.new(0.5)
	TweenService:Create(leczenie, info, { TextTransparency = 1 }):Play()
	TweenService:Create(leczenieObrys, info, { Transparency = 1 }):Play()
end

local numerNapisu = 0
local waznyDo = 0 -- do tej chwili widac wazny napis (z podanym czasem), nastepne czekaja
local function ogloszenie(a, b, ile)
	while os.clock() < waznyDo do task.wait(0.1) end
	if ile then waznyDo = os.clock() + ile end
	numerNapisu += 1
	local moj = numerNapisu
	tytul.Text, podtytul.Text = a, b
	local function widac(cel)
		local info = TweenInfo.new(0.35)
		for _, l in { tytul, podtytul } do TweenService:Create(l, info, { TextTransparency = cel }):Play() end
		for _, o in { tytulObrys, podtytulObrys } do TweenService:Create(o, info, { Transparency = cel }):Play() end
	end
	widac(0)
	task.wait(ile or 3.5)
	if moj == numerNapisu then widac(1) end
end

zdarzenie.OnClientEvent:Connect(function(co, a, b, c)
	if co == "Napis" then
		ogloszenie(a, b, c)
	elseif co == "Pchnij" then
		pchnij(a, 0.45)
		dzwPlusk(0.7, 0.7)
	elseif co == "Leczenie" then
		task.spawn(pokazLeczenie)
	elseif co == "Wloski" then
		dzwPlusk(0.4, 1.7)
	end
end)

-- bez narzedzia Cell Infector nie da sie zakazac (pilnuje PlucaSerwer)
local function maInfektor()
	local postac, plecak = gracz.Character, gracz:FindFirstChildOfClass("Backpack")
	return (postac and postac:FindFirstChild("Cell Infector") or plecak and plecak:FindFirstChild("Cell Infector")) ~= nil
end

local WSKAZOWKI = {
	"Hold INFECT at the yellow dots. Blue dots: jump up and hold it in the air",
	"Jump over the mucus waves and keep off the red hairs. Both hurt!",
	"The macrophage hears movement. Stand still or hide behind a vessel",
	"Look for the cells around the pipes",
	"Infect the air sacs. White blood cells will come",
}
local DALEJ = {
	"Drop through the hole in the floor",
	"Go through the round door",
	"Drop through the hole. The macrophage guards it",
	"Run through the tunnel while the lung breathes out",
}
local function odswiezNapisy(nr, pokoj, f)
	gui.Enabled = true
	if not nr then
		licznik.Text, zadanie.Text, oddechNapis.Text = "", "", ""
		return
	end
	local s = stany[nr]
	local faza = s:GetAttribute("Faza")
	local ile, cale = s:GetAttribute("Z" .. pokoj) or 0, s:GetAttribute("N" .. pokoj) or 0
	if faza == "wyjscie" then
		licznik.Text = "Lung infected!"
		zadanie.Text = if stanAll:GetAttribute("DrogaDoBrzucha") then "Climb into the torn hole and drop down to the stomach" else "Climb into the torn hole. It leads to lung 2"
	elseif faza == "kaszel" then
		licznik.Text, zadanie.Text = "The body is sneezing!", ""
	else
		licznik.Text = ("Room %d/5   Infected: %d/%d"):format(pokoj, ile, cale)
		zadanie.Text = if ile >= cale then DALEJ[pokoj] or ""
			elseif not maInfektor() then (if pokoj == 1 then "Pick up the CELL INFECTOR first" else "You need the CELL INFECTOR from the first room")
			else WSKAZOWKI[pokoj]
	end
	oddechNapis.Text = if f > 0 then "BREATHING OUT" else "BREATHING IN"
	oddechNapis.TextColor3 = if f > 0 then Color3.fromRGB(170, 235, 255) else Color3.fromRGB(255, 170, 160)
end

----------------------------------------------------------------- znaczniki nad komorkami w moim pokoju

local znaczniki = {} -- [czesc] = BillboardGui
local poswiaty = {} -- [czesc] = Highlight, nie swieci przez sciany
local function znacznik(c, widac)
	local g = znaczniki[c]
	if not g then
		if not widac then return end
		g = Instance.new("BillboardGui")
		g.Size = UDim2.fromOffset(18, 18)
		g.AlwaysOnTop = true
		g.ResetOnSpawn = false
		g.Adornee = c
		local kropka = Instance.new("Frame")
		kropka.Size = UDim2.fromScale(1, 1)
		-- niebieska: trzeba do niej podskoczyc
		kropka.BackgroundColor3 = if c:GetAttribute("Skok") then Color3.fromRGB(90, 200, 255) else Color3.fromRGB(255, 220, 90)
		kropka.Parent = g
		local okragla = Instance.new("UICorner")
		okragla.CornerRadius = UDim.new(0.5, 0)
		okragla.Parent = kropka
		local obrys = Instance.new("UIStroke")
		obrys.Thickness = 2
		obrys.Color = Color3.fromRGB(60, 5, 15)
		obrys.Parent = kropka
		g.Parent = gracz.PlayerGui
		znaczniki[c] = g
		local h = Instance.new("Highlight")
		h.FillColor = kropka.BackgroundColor3
		h.FillTransparency = 0.55
		h.OutlineColor = Color3.new(1, 1, 1)
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = c
		h.Parent = efekty
		poswiaty[c] = h
	end
	g.Enabled = widac
	poswiaty[c].Enabled = widac
end

local function odswiezZnaczniki(nr, pokoj)
	for c, g in znaczniki do
		if not c.Parent then
			g:Destroy()
			poswiaty[c]:Destroy()
			znaczniki[c], poswiaty[c] = nil, nil
		end
	end
	-- lezacy Cell Infector: kto juz ma swoj, nie widzi przycisku ani napisu, a kto stoi przy nim bez narzedzia, widzi tylko jego przycisk
	local ma, przyNim = maInfektor(), false
	local root = mojaPostac()
	local infektory = workspace:FindFirstChild("Infektory")
	for _, model in if infektory then infektory:GetChildren() else {} do
		local glowna = model:FindFirstChild("Handle")
		local przycisk = glowna and glowna:FindFirstChildOfClass("ProximityPrompt")
		if not przycisk then continue end
		przycisk.Enabled = not ma
		local znak = glowna:FindFirstChild("Znak")
		if znak then znak.Enabled = not ma end
		if not ma and root and (root.Position - glowna.Position).Magnitude < przycisk.MaxActivationDistance then przyNim = true end
	end
	local moje = {}
	for numer = 1, 2 do
		local gra = numer == nr and stany[numer]:GetAttribute("Faza") == "gra"
		for _, zrodlo in { pluca:FindFirstChild("puco " .. numer .. " pokoje"), level:FindFirstChild("komorki " .. numer) } do
			for _, c in zrodlo:GetChildren() do
				local prompt = c:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					local jego = if c.Name == "Kulka" then 5 else c:GetAttribute("Pokoj")
					local moja = gra and jego == pokoj and not c:GetAttribute("Zakazona")
					-- przycisk tylko w moim pokoju, zeby nic nie bylo widac przez sciane
					prompt.Enabled = moja and not przyNim
					prompt.ActionText = if ma then "Infect" else "Needs Cell Infector"
					if moja then
						moje[c] = true
						znacznik(c, true)
					end
				end
			end
		end
	end
	for c in znaczniki do
		if not moje[c] then znacznik(c, false) end
	end
end

----------------------------------------------------------------- oddech: sila, swiatlo, kurz

local sila, punktSily -- VectorForce na mojej postaci
local function ustawSile(root, przyspieszenie)
	if sila and sila.Parent ~= root then
		sila:Destroy()
		punktSily:Destroy()
		sila = nil
	end
	if not root then return end
	if not sila then
		if przyspieszenie == 0 then return end
		punktSily = Instance.new("Attachment")
		punktSily.Name = "OddechPunkt"
		punktSily.Parent = root
		sila = Instance.new("VectorForce")
		sila.Name = "OddechPluc"
		sila.Attachment0 = punktSily
		sila.RelativeTo = Enum.ActuatorRelativeTo.World
		sila.ApplyAtCenterOfMass = true
		sila.Parent = root
	end
	-- masa co klatke, zeby schowanie mlotka nie zmienilo oddechu w armate
	sila.Force = Vector3.new(0, przyspieszenie * root.AssemblyMass, 0)
end

local swiatla = {} -- [PointLight] = { nr, jasnosc }
local function zbierzSwiatla(nr)
	local model = pluca:FindFirstChild("puco " .. nr .. " pokoje")
	if not model then return end
	for _, c in model:GetChildren() do
		local l = c.Name == "swiatlo" and c:FindFirstChildOfClass("PointLight")
		if l and not swiatla[l] then
			swiatla[l] = { nr = nr, jasnosc = l.Brightness }
			if Dane.PLUCA[nr].Palacz then l.Color = l.Color:Lerp(Color3.fromRGB(190, 120, 60), 0.5) end
		end
	end
end
local function swiecenie(nr, f)
	for l, s in swiatla do
		if s.nr == nr then
			l.Brightness = s.jasnosc * (if Dane.PLUCA[nr].Palacz then 0.6 else 1) * (1 + 0.45 * f)
		end
	end
end

local kurzCzesc = czesc(Vector3.new(50, 24, 50), Color3.new(1, 1, 1), Enum.PartType.Block)
kurzCzesc.Transparency = 1
local function emiter(kolor, rozmiar, przezr, ile, zycie)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(kolor)
	e.Size = NumberSequence.new(rozmiar)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, przezr), NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(zycie * 0.7, zycie)
	e.Rate = ile
	e.Speed = NumberRange.new(0.3, 1)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.Enabled = false
	e.Parent = kurzCzesc
	return e
end
local kurz = emiter(Color3.fromRGB(255, 240, 225), 0.22, 0.3, 45, 3)
kurz.LightEmission = 0.4
local dym = emiter(Color3.fromRGB(45, 38, 33), 13, 0.82, 12, 5)
dym.Texture = "rbxasset://textures/particles/smoke_main.dds"

----------------------------------------------------------------- pokoj 2: fale sluzu i rzeski

local FALA_POL = 24 -- pol szerokosci fali
local SLUZ, SMOLA = Color3.fromRGB(196, 214, 120), Color3.fromRGB(58, 44, 30)
local fale = {}
for i = -5, 5 do
	local p = czesc(Vector3.new(4.6, Dane.FALA_WYSOKOSC * 2, 6.6), SLUZ, Enum.PartType.Block)
	local siatka = Instance.new("SpecialMesh")
	siatka.MeshType = Enum.MeshType.Sphere
	siatka.Parent = p
	p.Transparency = 0.15
	p.Reflectance = 0.12
	fale[i] = p
end

local function rysujFale(nr, czas, dziala)
	local u = Dane.fala(nr, czas)
	local kier, bok = Dane.os(nr), Dane.wzdluz(nr)
	local start = Dane.lustro(nr, Dane.SCIANA) * PLASKO + Vector3.new(0, Dane.CHODZENIE, 0)
	-- fala wyrasta przy scianie i opada na koncu pokoju
	local wzrost = math.clamp(math.min(Dane.FALA_OD - u, u - Dane.FALA_DO) / 2.5, 0.05, 1)
	for i, p in fale do
		if dziala then
			p.Color = if Dane.PLUCA[nr].Palacz then SMOLA else SLUZ
			p.Size = Vector3.new(4.6, Dane.FALA_WYSOKOSC * 2 * wzrost * (1 + 0.12 * math.sin(czas * 5 + i * 1.7)), 6.6)
			p.CFrame = CFrame.fromMatrix(start + kier * u + bok * (i * FALA_POL / 5.5), kier, Vector3.yAxis)
		else
			p.Position = STUDNIA
		end
	end
	for _, r in level["rzeski " .. nr]:GetChildren() do
		local stoi = r:GetAttribute("Stoi")
		local d = Dane.odSciany(nr, stoi) - u
		local kat = 0.15 * math.sin(czas * 3 + stoi.X) + (if dziala then 0.9 * math.exp(-d * d / 12) else 0)
		-- rzeska obraca sie wokol podstawy i kladzie sie tam, dokad idzie fala
		r.CFrame = CFrame.new(stoi) * CFrame.fromAxisAngle(bok, if nr == 1 then kat else -kat)
			* CFrame.new(0, r.Size.X / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end
end

local falaOd = 0
local function sluz(root, nr, u)
	local v = root.AssemblyLinearVelocity
	if v.Y > Dane.SLUZ_SKOK then root.AssemblyLinearVelocity = Vector3.new(v.X, Dane.SLUZ_SKOK, v.Z) end
	local nisko = root.Position.Y - 1.7 < Dane.CHODZENIE + Dane.FALA_WYSOKOSC
	if nisko and u < Dane.FALA_OD - 1 and u > Dane.FALA_DO + 1
		and math.abs(Dane.odSciany(nr, root.Position) - u) < 2.6 and os.clock() > falaOd then
		falaOd = os.clock() + 0.5
		pchnij(-Dane.os(nr) * Dane.FALA_PCHA, 0.4)
		dzwPlusk(0.5, 1)
		zdarzenie:FireServer("Fala")
	end
end

----------------------------------------------------------------- pokoj 4: tunel ze zwieraczami

local W_PIERSCIENIU = 10
local zwieracze = {}
for i in Dane.PIERSCIENIE do
	local z = { kulki = {}, korek = czesc(Vector3.new(1.6, 18, 18), Color3.new(), Enum.PartType.Cylinder) }
	z.korek.Transparency = 1
	for k = 1, W_PIERSCIENIU do
		local p = wzory.Kulka:Clone()
		p.Size = Vector3.one * 5.4
		p.Position = STUDNIA
		p.Parent = efekty
		z.kulki[k] = p
	end
	zwieracze[i] = z
end

local tunelNr
local skurczOd = 0
local function tunel(root, nr, czas)
	if nr ~= tunelNr then
		tunelNr = nr
		local kolor = if nr and Dane.PLUCA[nr].Palacz then Color3.fromRGB(110, 88, 76) else Color3.fromRGB(235, 150, 145)
		for _, z in zwieracze do
			for _, p in z.kulki do
				p.Position = STUDNIA
				p.Color = kolor
				for _, t in p:GetChildren() do
					if t:IsA("Texture") then t.Color3 = kolor end
				end
			end
			z.korek.CanCollide = false
			z.korek.Position = STUDNIA
		end
	end
	if not nr then return end
	local kier, bok, srodek = Dane.os(nr), Dane.wzdluz(nr), Dane.lustro(nr, Dane.TUNEL)
	for i, u in Dane.PIERSCIENIE do
		local z = zwieracze[i]
		local s = Dane.scisk(i, czas)
		local miejsce = srodek + kier * u
		-- otwarte kulki chowaja sie w sciance tunelu, zamkniete spotykaja sie w srodku
		local promien = Dane.TUNEL_R + 1.6 - s * 6.6
		for k, p in z.kulki do
			local kat = k / W_PIERSCIENIU * math.pi * 2
			p.Position = miejsce + (bok * math.cos(kat) + Vector3.yAxis * math.sin(kat)) * promien
		end
		z.korek.CFrame = CFrame.fromMatrix(miejsce, kier, Vector3.yAxis)
		local d = if root then root.Position - miejsce else Vector3.one * 99
		local odKorka = d:Dot(kier)
		local wSrodku = math.abs(odKorka) < 2.9 and (d - kier * odKorka).Magnitude < Dane.TUNEL_R
		if s > 0.6 and wSrodku and os.clock() > skurczOd then
			skurczOd = os.clock() + 1
			pchnij(kier * (if odKorka >= 0 then 26 else -26), 0.3)
			dzwPlusk(0.6, 0.8)
			zdarzenie:FireServer("Skurcz")
		end
		-- twardy dopiero, gdy gracz jest poza nim: inaczej fizyka wystrzelilaby gracza
		z.korek.CanCollide = s > 0.6 and not wSrodku
	end
end

----------------------------------------------------------------- kaszel i wyjscie

local ostatniKaszel = {}
local function kaszlanie(root, nr, pokoj, czas)
	local od = stany[nr]:GetAttribute("Kaszel")
	if not od then return 0 end
	local t = czas - od
	local trzesie = if t >= 0 and t < Dane.PODMUCHY[1] then 0.15 * t / Dane.PODMUCHY[1] else 0
	for i, start in Dane.PODMUCHY do
		local a = t - start
		if a >= 0 and a < Dane.PODMUCH_TRWA then
			trzesie = 0.6 * (1 - a / Dane.PODMUCH_TRWA)
			if ostatniKaszel[nr] ~= od + i then
				ostatniKaszel[nr] = od + i
				dzwKaszel(2.5, 1, 0.3) -- samo kichniecie, bez szumu wiatru
				local d = pokoj == 5 and (Dane.lustro(nr, Dane.WYJSCIE) - root.Position) * PLASKO
				if d and d.Magnitude > 8 then
					pchnij(d.Unit * Dane.PODMUCH_SILA, math.min(Dane.PODMUCH_TRWA, (d.Magnitude - 6) / Dane.PODMUCH_SILA))
				end
			end
		end
	end
	return trzesie
end

local bylaBlona = { true, true }
local function rysujWyjscie(nr) -- strzepy, gdy kaszel rozrywa sciane. Otwiera ja serwer.
	local model = level["wyjscie " .. nr]
	local otwarte = stany[nr]:GetAttribute("Faza") == "wyjscie"
	if otwarte and bylaBlona[nr] then
		for _ = 1, 16 do
			local p = czesc(Vector3.one * (0.6 + math.random()), model.blona.Color)
			p.Position = model.blona.Position
			local lot = Vector3.new(math.random() - 0.5, math.random() - 0.4, math.random() - 0.5) * 22
			TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = p.Position + lot, Size = Vector3.one * 0.05,
			}):Play()
			task.delay(0.7, p.Destroy, p)
		end
		dzwPlusk(0.8, 1)
	end
	bylaBlona[nr] = not otwarte
end

----------------------------------------------------------------- wyglad makrofaga i obroncow

-- pasek HP nad biala krwinka
local function pasekHP(hum, wyglad)
	local g = Instance.new("BillboardGui")
	g.Name = "HP"
	g.Size = UDim2.fromOffset(96, 18)
	g.StudsOffsetWorldSpace = Vector3.new(0, Dane.OBRONCA_R + 1.4, 0)
	g.AlwaysOnTop = true
	g.Adornee = wyglad:FindFirstChildWhichIsA("BasePart", true)
	local tlo = Instance.new("Frame")
	tlo.Size = UDim2.fromScale(1, 1)
	tlo.BackgroundColor3 = Color3.fromRGB(35, 10, 15)
	tlo.BorderSizePixel = 0
	tlo.Parent = g
	local pelny = Instance.new("Frame")
	pelny.BackgroundColor3 = Color3.fromRGB(235, 60, 60)
	pelny.BorderSizePixel = 0
	pelny.Parent = tlo
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextSize = 15
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Parent = tlo
	local function odswiez()
		local hp = math.max(hum.Health, 0)
		pelny.Size = UDim2.fromScale(math.clamp(hp / hum.MaxHealth, 0, 1), 1)
		l.Text = ("%d / %d HP"):format(math.ceil(hp), hum.MaxHealth)
	end
	hum.HealthChanged:Connect(odswiez)
	odswiez()
	g.Parent = wyglad
end

local wrogowie = {} -- [model serwera] = { root, wyglad, poz, faza }
local function dodajWroga(model)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local wzor = wzory:FindFirstChild(model:GetAttribute("Wyglad") or "")
	if not (wzor and root and model.Parent) or wrogowie[model] then return end
	local wyglad = wzor:Clone()
	wyglad.Parent = efekty
	if model:GetAttribute("Wyglad") == "Obronca" then
		task.spawn(function()
			local hum = model:WaitForChild("Humanoid", 5)
			if hum and wyglad.Parent then pasekHP(hum, wyglad) end
		end)
	end
	wrogowie[model] = { root = root, wyglad = wyglad, poz = root.Position, faza = math.random() * 6, patrzy = Vector3.zAxis }
end
task.spawn(function()
	local folder = workspace:WaitForChild("PlucaWrogowie")
	folder.ChildAdded:Connect(dodajWroga)
	folder.ChildRemoved:Connect(function(model)
		local w = wrogowie[model]
		wrogowie[model] = nil
		if not w then return end
		if model:GetAttribute("Martwy") then dzwPlusk(0.6, 1.4) end
		w.wyglad:Destroy()
	end)
	for _, model in folder:GetChildren() do task.spawn(dodajWroga, model) end
end)

local SPOKOJNE, ZLE = Color3.fromRGB(60, 30, 80), Color3.fromRGB(255, 45, 35)
local function rysujWrogow(dt, czas)
	for model, w in wrogowie do
		if not w.root:IsDescendantOf(workspace) then -- wyszedl poza wczytany swiat
			local nowy = model:FindFirstChild("HumanoidRootPart")
			if nowy then w.root = nowy end
			continue
		end
		local stare = w.poz
		w.poz = if (w.root.Position - stare).Magnitude > 25 then w.root.Position else stare:Lerp(w.root.Position, 1 - math.exp(-12 * dt))
		local ruch = (w.poz - stare) * PLASKO
		if ruch.Magnitude > 0.01 then w.patrzy = w.patrzy:Lerp(ruch.Unit, 1 - math.exp(-5 * dt)) end
		local przod = if w.patrzy.Magnitude > 0.05 then w.patrzy.Unit else Vector3.zAxis
		local galaretka = math.sin(czas * 2.5 + w.faza)
		w.wyglad:PivotTo(CFrame.lookAlong(w.poz + Vector3.yAxis * galaretka * 0.25, przod) * CFrame.Angles(0, 0, galaretka * 0.07))
		local kolor = if model:GetAttribute("Zly") then ZLE else SPOKOJNE
		if w.kolor ~= kolor then
			w.kolor = kolor
			for _, c in w.wyglad:GetChildren() do
				if c.Name == "oko" then c.Color = kolor end
			end
		end
	end
end

----------------------------------------------------------------- wiatr w gore: droga powrotna do ust

-- Lot ma stala predkosc i prowadzi po punktach srodkiem rur, z dala od scian.
-- Zatyczki na trasie otwieraja sie na czas lotu tylko u lecacego gracza.
-- Pod jezykiem wiatr czeka, az serwer podniesie jezyk, i wylatuje pod nim do ust.
local jazda -- { postac, root, hum, punkty, i, doKiedy, kolizje }

local function zatyczkiNaTrasie(wLocie)
	local przelyk = workspace:FindFirstChild("Przelyk")
	for _, b in { level:FindFirstChild("zejscie") or false, level:FindFirstChild("rura 2 zamknieta") or false, przelyk and przelyk:FindFirstChild("dno") or false } do
		if not b then continue end
		local zamknieta = not wLocie and b:GetAttribute("Zamknieta") == true
		b.CanCollide = zamknieta
		b.Transparency = if zamknieta then 0 else 1
		for _, c in b:GetChildren() do
			if c:IsA("Texture") then
				c.Transparency = b.Transparency
			elseif c:IsA("BillboardGui") then
				c.Enabled = zamknieta
			end
		end
	end
end

local function koniecLotu()
	local j = jazda
	jazda = nil
	zatyczkiNaTrasie(false)
	for c, bylo in j.kolizje do c.CanCollide = bylo end
	if j.root.Parent then
		j.root.AssemblyLinearVelocity = Vector3.zero
		j.root.AssemblyAngularVelocity = Vector3.zero
	end
	j.hum.PlatformStand = false
end

local function lec(root, hum, punkty, i)
	local kolizje = {}
	for _, c in root.Parent:GetDescendants() do
		if c:IsA("BasePart") then kolizje[c] = c.CanCollide end
	end
	local droga, od = 0, root.Position
	for k = i, #punkty do
		droga += (punkty[k] - od).Magnitude
		od = punkty[k]
	end
	jazda = {
		postac = root.Parent, root = root, hum = hum, punkty = punkty, i = i, kolizje = kolizje,
		doKiedy = os.clock() + droga / Dane.WIATR_PREDKOSC + 3,
		slad = { workspace.CurrentCamera.CFrame.Position, root.Position }, gora = workspace.CurrentCamera.CFrame.UpVector,
	}
	zatyczkiNaTrasie(true)
	pchajDo = 0
	hum.PlatformStand = true
	dzwPowietrze(0.6, 1.3)
	if table.find(punkty, Dane.POD_JEZYKIEM) then
		jazda.doKiedy += Dane.JEZYK_MAKS_CZEKANIE
		zdarzenie:FireServer("Jezyk")
	end
end

local function jezykOtwarty()
	local od = stanAll:GetAttribute("JezykOtwartyOd")
	return od ~= nil and workspace:GetServerTimeNow() >= od
end

local function krokLotu(dt)
	local j = jazda
	if not j.root.Parent or j.hum.Health <= 0 then return koniecLotu() end
	if os.clock() > j.doKiedy then -- cos go zatrzymalo: stawiamy na koncu drogi
		j.postac:PivotTo(CFrame.new(j.punkty[#j.punkty]) * j.postac:GetPivot().Rotation)
		return koniecLotu()
	end
	local d = j.punkty[j.i] - j.root.Position
	while d.Magnitude < Dane.WIATR_PREDKOSC * dt + 0.5 do
		if j.punkty[j.i] == Dane.POD_JEZYKIEM and not jezykOtwarty() then break end -- unosi sie pod jezykiem
		j.i += 1
		if j.i > #j.punkty then return koniecLotu() end
		d = j.punkty[j.i] - j.root.Position
	end
	local przenika = j.root.Position.Y < Dane.PRZENIKA_PONIZEJ
	for c, bylo in j.kolizje do c.CanCollide = bylo and not przenika end
	j.root.AssemblyLinearVelocity = if d.Magnitude > 0.01 then d.Unit * math.min(Dane.WIATR_PREDKOSC, d.Magnitude / dt) else Vector3.zero
	j.root.AssemblyAngularVelocity = Vector3.zero
end

-- Kamera leci po sladzie gracza, kawalek za nim, wiec jest zawsze w srodku rury i nie wchodzi w sciany.
local function kameraLotu()
	local j = jazda
	local slad, p = j.slad, j.root.Position
	if (p - slad[#slad]).Magnitude > 0.5 then table.insert(slad, p) end
	local zostalo, od, cel = Dane.WIATR_KAMERA, p, slad[1]
	for i = #slad, 1, -1 do
		local d = slad[i] - od
		if d.Magnitude >= zostalo then
			cel = od + d.Unit * zostalo
			break
		end
		zostalo -= d.Magnitude
		od = slad[i]
	end
	local patrzy = p - cel
	if patrzy.Magnitude < 0.5 then return end
	if math.abs(patrzy.Unit:Dot(j.gora)) > 0.98 then j.gora = workspace.CurrentCamera.CFrame.LookVector end
	local cf = CFrame.lookAt(cel, p, j.gora)
	j.gora = cf.UpVector
	workspace.CurrentCamera.CFrame = cf
end

local function smugaOtwarta(nr, s)
	if s.doDrogi and stanAll:GetAttribute("DrogaDoBrzucha") then return false end
	if not s.blona then return true end
	local b = level:FindFirstChild("blona " .. nr .. " " .. s.blona)
	return b ~= nil and not b.CanCollide
end

local smugi = {} -- wyglad: { nr, smuga, emiter, napis, przycisk }
for nr, lista in Dane.SMUGI do
	for _, s in lista do
		local wys = s.punkty[1].Y - s.dol
		local c = czesc(Vector3.new(Dane.WIATR_R * 1.7, 1, Dane.WIATR_R * 1.7), Color3.new(1, 1, 1), Enum.PartType.Block)
		c.Transparency = 1
		c.Position = Vector3.new(s.punkty[1].X, s.dol + 0.5, s.punkty[1].Z)
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(Color3.fromRGB(190, 240, 255))
		e.LightEmission = 0.6
		e.Size = NumberSequence.new(0.45)
		e.Squash = NumberSequence.new(2.2)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(1, 1),
		})
		e.EmissionDirection = Enum.NormalId.Top
		e.SpreadAngle = Vector2.zero
		e.Speed = NumberRange.new(20)
		e.Lifetime = NumberRange.new(wys / 20)
		e.Rate = 40
		e.Enabled = false
		e.Parent = c
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromScale(8, 3)
		g.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
		g.LightInfluence = 0
		g.ResetOnSpawn = false
		g.Adornee = c
		g.Enabled = false
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = Color3.fromRGB(190, 240, 255)
		l.TextScaled = true
		l.Text = s.napis
		l.Parent = g
		local obrys = Instance.new("UIStroke")
		obrys.Thickness = 2
		obrys.Color = Color3.fromRGB(20, 40, 70)
		obrys.Parent = l
		g.Parent = gracz.PlayerGui
		-- leci tylko ten, kto przytrzyma przycisk. Inny klawisz niz Infect, zeby sie nie pomylic.
		local przycisk = Instance.new("ProximityPrompt")
		przycisk.ActionText = s.akcja
		przycisk.ObjectText = "Wind"
		przycisk.KeyboardKeyCode = Enum.KeyCode.R
		przycisk.GamepadKeyCode = Enum.KeyCode.ButtonY
		przycisk.HoldDuration = 0.6
		przycisk.MaxActivationDistance = (s.r or Dane.WIATR_R) + 2
		przycisk.RequiresLineOfSight = false
		przycisk.Enabled = false
		przycisk.Parent = c
		przycisk.Triggered:Connect(function()
			local root, hum = mojaPostac()
			if root and not jazda and not root.Parent:GetAttribute("Lata") then lec(root, hum, s.punkty, 1) end
		end)
		table.insert(smugi, { nr = nr, smuga = s, emiter = e, napis = g, przycisk = przycisk })
	end
end
local function odswiezSmugi(nr, pokoj)
	for _, w in smugi do
		local widac = w.nr == nr and w.smuga.pokoj == pokoj and smugaOtwarta(nr, w.smuga)
		w.emiter.Enabled = widac
		w.napis.Enabled = widac
		w.przycisk.Enabled = widac and jazda == nil
	end
end

----------------------------------------------------------------- podwojny skok (nagroda za oba pluca)

local ostatniaProsba, wPowietrzuOd, uzyty = 0, nil, false
UserInputService.JumpRequest:Connect(function()
	local teraz = os.clock()
	local noweNacisniecie = teraz - ostatniaProsba > 0.12 -- trzymany przycisk wysyla prosbe caly czas
	ostatniaProsba = teraz
	if not noweNacisniecie or uzyty or not gracz:GetAttribute("PodwojnySkok") then return end
	local root, hum = mojaPostac()
	if not root or not wPowietrzuOd or teraz - wPowietrzuOd < 0.15 then return end
	uzyty = true
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * workspace.Gravity * hum.JumpHeight), v.Z)
	dzwPowietrze(0.25, 1.8)
end)

----------------------------------------------------------------- petla

RunService.PreSimulation:Connect(function(dt)
	if jazda then
		krokLotu(dt)
		if jazda then
			ustawSile(jazda.root, 0)
			return
		end
	end
	local root, hum = mojaPostac()
	if not root then return end
	if hum.FloorMaterial == Enum.Material.Air then
		wPowietrzuOd = wPowietrzuOd or os.clock()
	else
		wPowietrzuOd, uzyty = nil, false
	end
	local nr, pokoj = Dane.gdzie(root.Position)
	local czas = workspace:GetServerTimeNow()
	ustawSile(root, if nr then Dane.silaOddechu(nr, stany[nr]:GetAttribute("Z5") or 0, czas) else 0)
	if not nr then return end
	if pokoj == 2 and stany[nr]:GetAttribute("Faza") ~= "wyjscie" then sluz(root, nr, Dane.fala(nr, czas)) end
	if os.clock() < pchajDo then
		root.AssemblyLinearVelocity = pchniecie + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
	end
end)

local bylo -- w ktorym plucu bylem
local wydech = false
local odswiezOd = 0
local bylPrzelyk -- czesc przelyku, w ktorej bylem
-- po kamerze, zeby kaszel mogl nia potrzasnac
RunService:BindToRenderStep("PlucaKlient", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if jazda and jazda.root.Parent then kameraLotu() end
	local root = mojaPostac()
	local nr, pokoj
	if root then nr, pokoj = Dane.gdzie(root.Position) end
	local czas = workspace:GetServerTimeNow()
	local f = Dane.oddech(czas)

	if nr ~= bylo then
		if bylo then rysujFale(bylo, czas, false) end
		bylo = nr
		kurz.Enabled = nr ~= nil
		dym.Enabled = nr ~= nil and Dane.PLUCA[nr].Palacz == true
		if nr then
			if stany[nr]:GetAttribute("Faza") == "gra" then
				task.spawn(ogloszenie, Dane.PLUCA[nr].Tytul, Dane.PLUCA[nr].Napis)
			end
		else
			pchajDo = 0
			odswiezNapisy(nil)
			odswiezZnaczniki(nil)
			odswiezSmugi(nil)
			tunel(nil, nil, czas)
		end
	end
	local przelyk = if root and not nr then Dane.przelyk(root.Position) else nil
	if przelyk ~= bylPrzelyk then
		bylPrzelyk = przelyk
		if not nr then
			odswiezSmugi(nil)
			odswiezNapisy(nil)
		end
	end
	if przelyk and os.clock() > odswiezOd then
		odswiezOd = os.clock() + 0.25
		odswiezSmugi(Dane.PRZELYK, przelyk)
		if przelyk == 2 and not stanAll:GetAttribute("DrogaDoBrzucha") then
			licznik.Text = "Between the lungs"
			zadanie.Text = "Hold the button and the wind lifts you to lung 2"
		else
			licznik.Text = if przelyk > 100 then Dane.JELITA.POKOJE[przelyk - 100].nazwa elseif przelyk > 10 then Dane.BRZUCH[przelyk - 10].nazwa else "The way to the stomach"
			zadanie.Text = ""
		end
	end
	if not nr then return end

	if os.clock() > odswiezOd then
		odswiezOd = os.clock() + 0.25
		zbierzSwiatla(nr)
		odswiezNapisy(nr, pokoj, f)
		odswiezZnaczniki(nr, pokoj)
		odswiezSmugi(nr, pokoj)
	end
	swiecenie(nr, f)
	kurzCzesc.Position = root.Position
	kurz.Acceleration = Vector3.new(0, f * 9, 0)
	dym.Acceleration = Vector3.new(0, f * 3, 0)
	if (f > 0) ~= wydech then
		wydech = f > 0
		dzwPowietrze(0.12, if wydech then 0.8 else 0.6)
	end
	rysujFale(nr, czas, stany[nr]:GetAttribute("Faza") ~= "wyjscie")
	tunel(root, nr, czas)
	rysujWrogow(dt, czas)
	rysujWyjscie(nr)
	local trzesie = kaszlanie(root, nr, pokoj, czas)
	if trzesie > 0 then
		local r = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * trzesie * 2
		workspace.CurrentCamera.CFrame *= CFrame.new(r) * CFrame.Angles(0, 0, r.X * 0.03)
	end
end)
