-- StarterPlayer.StarterPlayerScripts.NosWalkaKlient (LocalScript)
-- Przycisk ATTACK i plucie w calej grze oraz walka w nosie: wyglad wirusow, napisy faz, znaczniki potek.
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

local efekty = Instance.new("Folder")
efekty.Name = "NosEfekty"
efekty.Parent = workspace

local sciany = RaycastParams.new()
sciany.FilterType = Enum.RaycastFilterType.Include
sciany.FilterDescendantsInstances = { workspace:WaitForChild("Nos") }
sciany.RespectCanCollide = true

local function wNosie() return gracz:GetAttribute("WNosie") == true end

-- w nosie zaslaniaja tylko jego sciany, gdzie indziej wszystko, co twarde (tak samo liczy serwer)
local function przeszkody(model)
	if wNosie() then return sciany end
	local pomijane = { efekty }
	if model then table.insert(pomijane, model) end
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(pomijane, p.Character) end
	end
	local krwiobieg = workspace:FindFirstChild("Krwiobieg")
	local zapory = krwiobieg and krwiobieg:FindFirstChild("Zapory") -- niewidzialne
	if zapory then table.insert(pomijane, zapory) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = pomijane
	params.RespectCanCollide = true
	return params
end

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
		patrzy = Vector3.zAxis, 
	}

	-- pasek HP nad malym wirusem, widoczny od pierwszego trafienia
	local pasek = Instance.new("BillboardGui")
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
	local pelny = Instance.new("Frame")
	pelny.Size = UDim2.fromScale(1, 1)
	pelny.BackgroundColor3 = ZIELONY
	pelny.BorderSizePixel = 0
	pelny.Parent = tlo
	pasek.Parent = wyglad

	local hp = hum.Health
	hum.HealthChanged:Connect(function(nowe)
		if nowe < hp then
			blysk.Enabled = true
			task.delay(0.12, function() blysk.Enabled = false end)
		end
		hp = nowe
		pasek.Enabled = nowe > 0 and nowe < hum.MaxHealth
		pelny.Size = UDim2.fromScale(math.clamp(nowe / hum.MaxHealth, 0, 1), 1)
	end)
	wirusy[model] = w
end

local function usunWirusa(model)
	local w = wirusy[model]
	if not w then return end
	wirusy[model] = nil
	if model:GetAttribute("Martwy") then
		rozprysk(w.poz, ZIELONY, 9, w.rozmiar * 0.9, w.rozmiar * 0.18)
		dzwiek("rbxasset://sounds/splat.wav", w.poz, 0.7, 1.1)
	end
	w.wyglad:Destroy()
end

CollectionService:GetInstanceAddedSignal("NosWirus"):Connect(dodajWirusa)
CollectionService:GetInstanceRemovedSignal("NosWirus"):Connect(usunWirusa)
for _, model in CollectionService:GetTagged("NosWirus") do task.spawn(dodajWirusa, model) end

local function najblizszaPostac(pozycja)
	local cel, dystans = nil, 150
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and p.Character:GetAttribute("AdminInvisible") then continue end -- Invisibility z panelu admina: nikt na niego nie patrzy
		local d = root and (root.Position - pozycja).Magnitude
		if d and d < dystans then cel, dystans = root, d end
	end
	return cel
end

local function rysujWirusy(dt)
	local t = os.clock()
	local teraz = workspace:GetServerTimeNow()
	for model, w in wirusy do
		w.poz = w.poz:Lerp(w.root.Position, 1 - math.exp(-14 * dt))
		local cel = not model:GetAttribute("Krazy") and najblizszaPostac(w.poz)
		if cel then
			local d = (cel.Position - w.poz) * Vector3.new(1, 0, 1)
			if d.Magnitude > 0.5 then w.patrzy = w.patrzy:Lerp(d.Unit, 1 - math.exp(-8 * dt)) end
		else -- nikogo nie widzi: patrzy tam, gdzie leci
			local d = (w.root.Position - w.poz) * Vector3.new(1, 0, 1)
			if d.Magnitude > 0.05 then w.patrzy = w.patrzy:Lerp(d.Unit, 1 - math.exp(-5 * dt)) end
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
	if workspace:Raycast(root.Position, ruch.Unit * (ruch.Magnitude + 1.9), przeszkody()) then return end -- nie w sciane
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

-- wrogowie spoza nosa: kazdy model z Humanoidem, ktory nie jest graczem
local inni = {} -- [model] = { root, hum, poz, rozmiar }
local function dodajInnego(hum)
	if not hum:IsA("Humanoid") then return end
	task.wait() -- model moze jeszcze nie miec wszystkich czesci
	local model = hum.Parent
	if not (model and model:IsA("Model")) or CollectionService:HasTag(model, "NosWirus") or Players:GetPlayerFromCharacter(model) then return end
	inni[model] = { hum = hum, poz = model:GetPivot().Position, rozmiar = 4 }
end
workspace.DescendantAdded:Connect(dodajInnego)
for _, d in workspace:GetDescendants() do
	if d:IsA("Humanoid") then task.spawn(dodajInnego, d) end
end

local function sledzInnych()
	for model, w in inni do
		local root = model.PrimaryPart
		if not model:IsDescendantOf(workspace) or Players:GetPlayerFromCharacter(model) then
			inni[model] = nil
		elseif root then
			w.poz, w.rozmiar = root.Position, root.Size.X
		end
	end
end

-- Plucie to strumien zielonej wody (po przejsciu oczu czerwonej): wiele wydluzonych kropel leci jedna za druga.
-- Pierwsza kropla leci z predkoscia z NosWalkaDane, wiec dolatuje wtedy, gdy serwer zadaje obrazenia.
local STRUMIEN = { Krople = 12, Odstep = 0.016, Dlugosc = 2.5, Gruby = 0.8, Cienki = 0.35 }
local CZERWONY = Color3.fromRGB(255, 45, 40)

local pociski = {} -- krople strumienia
local krople = {} -- luzne kropelki, spadaja w dol

-- Invisibility z panelu admina: swoj strzal widzi tylko admin, lekko i z bialym obrysem jak siebie (jeden obrys na caly strumien)
local duch = Instance.new("Model")
duch.Name = "PlucieNiewidzialnego"
duch.Parent = efekty
local obrysDucha = Instance.new("Highlight")
obrysDucha.FillTransparency = 1
obrysDucha.OutlineColor = Color3.new(1, 1, 1)
obrysDucha.OutlineTransparency = 0.2
obrysDucha.DepthMode = Enum.HighlightDepthMode.Occluded
obrysDucha.Enabled = false
obrysDucha.Parent = duch

local function woda(grubosc, dlugosc, pozycja, kolor, jakDuch)
	local p = kula(1, if math.random() < 0.3 then kolor:Lerp(Color3.new(1, 1, 1), 0.35) else kolor, pozycja)
	p.Shape = Enum.PartType.Block -- kulisty ksztalt daje siatka, dzieki niej kropla moze byc dluga
	p.Size = Vector3.new(grubosc, grubosc, dlugosc)
	p.Transparency = if jakDuch then 0.7 else 0.2
	p.Reflectance = 0.12
	if jakDuch then p.Parent = duch end
	local siatka = Instance.new("SpecialMesh")
	siatka.MeshType = Enum.MeshType.Sphere
	siatka.Parent = p
	return p
end

local function kropelki(pozycja, ped, ile, rozrzut, kolor, jakDuch)
	for _ = 1, ile do
		local r = 0.16 + math.random() * 0.22
		table.insert(krople, {
			czesc = woda(r, r * 1.5, pozycja, kolor, jakDuch),
			v = ped + Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * rozrzut,
			zycie = 0.35 + math.random() * 0.25,
		})
	end
end

-- strzelec: czesc, z ktorej leci woda, zeby strumien szedl z ust takze w biegu
local function wypluj(od, kierunek, model, strzelec, kolor, jakDuch)
	local cel = model and (wirusy[model] or inni[model])
	if not cel then
		local zasieg = Dane.PLUCIE.Zasieg
		local sciana = workspace:Raycast(od, kierunek * zasieg, przeszkody(model))
		cel = { poz = od + kierunek * (if sciana then sciana.Distance else zasieg), rozmiar = 0 }
	end
	for i = 1, STRUMIEN.Krople do
		table.insert(pociski, {
			nr = i, czekaj = (i - 1) * STRUMIEN.Odstep,
			od = od, strzelec = strzelec, przesuniecie = strzelec and od - strzelec.Position,
			cel = cel, przebyte = 0, kolor = kolor, jakDuch = jakDuch,
			grubosc = STRUMIEN.Gruby + (STRUMIEN.Cienki - STRUMIEN.Gruby) * (i - 1) / (STRUMIEN.Krople - 1),
			drganie = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.35,
		})
	end
	dzwiek("rbxasset://sounds/splat.wav", od, 0.35, 1.8)
end

-- dwie plujki leca obok siebie i schodza sie na celu
local function wyplujStrzal(od, kierunek, model, strzelec, podwojnie, czerwone, jakDuch)
	local kolor = if czerwone then CZERWONY else ZIELONY
	if not podwojnie then return wypluj(od, kierunek, model, strzelec, kolor, jakDuch) end
	local bok = kierunek:Cross(Vector3.yAxis)
	bok = if bok.Magnitude > 0.05 then bok.Unit else Vector3.xAxis
	wypluj(od + bok, kierunek, model, strzelec, kolor, jakDuch)
	wypluj(od - bok, kierunek, model, strzelec, kolor, jakDuch)
end

-- kropla wychodzi z ust; zwraca false, gdy nie ma juz dokad leciec
local function wypuscKrople(p)
	local od = if p.strzelec and p.strzelec.Parent then p.strzelec.Position + p.przesuniecie else p.od
	local d = p.cel.poz - od
	if d.Magnitude < 0.1 then return false end
	p.poz = od + d.Unit * math.min(2, d.Magnitude)
	p.czesc = woda(p.grubosc, STRUMIEN.Dlugosc, p.poz, p.kolor, p.jakDuch)
	if p.nr % 4 == 1 then kropelki(p.poz, d.Unit * 14, 1, 7, p.kolor, p.jakDuch) end
	return true
end

local function ruszajPociski(dt)
	for i = #pociski, 1, -1 do
		local p = pociski[i]
		p.czekaj -= dt
		if p.czekaj <= 0 then
			if not p.czesc and not wypuscKrople(p) then
				table.remove(pociski, i)
				continue
			end
			local d = p.cel.poz - p.poz
			local kierunek = if d.Magnitude > 0.01 then d.Unit else Vector3.yAxis
			local zostalo = d.Magnitude - p.cel.rozmiar * 0.4
			local droga = Dane.PLUCIE.Predkosc * math.min(dt, -p.czekaj)
			if droga >= zostalo then
				-- pierwsza kropla robi duzy plusk, reszta strumienia tylko dolewa
				local ile = if p.nr == 1 then 7 elseif p.nr % 3 == 0 then 2 else 0
				kropelki(p.poz + kierunek * math.max(zostalo, 0), kierunek * -4, ile, 16, p.kolor, p.jakDuch)
				p.czesc:Destroy()
				table.remove(pociski, i)
			else
				p.poz += kierunek * droga
				p.przebyte += droga
				-- lekki luk, jak prawdziwa woda; na koncu trafia prosto w cel
				local calosc = p.przebyte + zostalo - droga
				local a = p.przebyte / calosc
				local luk = math.min(calosc * 0.05, 1.5)
				local widac = p.poz + Vector3.new(0, luk * math.sin(a * math.pi), 0) + p.drganie * a
				local pochylenie = Vector3.new(0, luk * math.pi / calosc * math.cos(a * math.pi), 0)
				p.czesc.CFrame = CFrame.lookAlong(widac, kierunek + pochylenie)
			end
		end
	end
	for i = #krople, 1, -1 do
		local k = krople[i]
		k.zycie -= dt
		if k.zycie <= 0 then
			k.czesc:Destroy()
			table.remove(krople, i)
		else
			k.v -= Vector3.new(0, 45 * dt, 0)
			local poz = k.czesc.Position + k.v * dt
			k.czesc.CFrame = if k.v.Magnitude > 0.1 then CFrame.lookAlong(poz, k.v) else CFrame.new(poz)
		end
	end
	obrysDucha.Enabled = duch:FindFirstChildOfClass("Part") ~= nil
end

plucie.OnClientEvent:Connect(function(od, kierunek, model, podwojnie, czerwone)
	local strzelec = najblizszaPostac(od)
	if strzelec and (strzelec.Position - od).Magnitude > 8 then strzelec = nil end
	wyplujStrzal(od, kierunek, model, strzelec, podwojnie, czerwone)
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

-- przycisk ma osobny ekran, bo widac go w calej grze, a napisy walki tylko w nosie
local guiAtaku = Instance.new("ScreenGui")
guiAtaku.Name = "AttackGui"
guiAtaku.ResetOnSpawn = false
guiAtaku.Parent = gracz.PlayerGui

local przycisk = Instance.new("TextButton")
przycisk.Name = "Attack"
przycisk.AnchorPoint = Vector2.new(1, 1)
przycisk.Size = UDim2.fromOffset(104, 104)
przycisk.BackgroundColor3 = Color3.fromRGB(60, 170, 35)
przycisk.Font = Enum.Font.FredokaOne
przycisk.TextColor3 = Color3.new(1, 1, 1)
przycisk.TextSize = 22
przycisk.Parent = guiAtaku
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
	gui.Enabled = wNosie()
	local faza = stan:GetAttribute("Faza") or 0
	local zostalo = stan:GetAttribute("Zostalo")
	if walka and faza > 0 and zostalo then
		licznik.Text = ("Phase %d/%d   %d good bacteria left"):format(faza, #Dane.FAZY, zostalo)
	else
		licznik.Text = if walka then "Get ready..." else ""
	end
end

local numerNapisu = 0
local function ogloszenie()
	if not gui.Enabled or gracz:GetAttribute("CzytaInstrukcje") then return end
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

gracz:GetAttributeChangedSignal("WNosie"):Connect(odswiez)
odswiez()

local function myszNaPrzycisku(m)
	local p, r = przycisk.AbsolutePosition, przycisk.AbsoluteSize
	return m.X >= p.X and m.Y >= p.Y and m.X <= p.X + r.X and m.Y <= p.Y + r.Y
end

-- klikanie w inne przyciski na ekranie nie strzela
local function klikaEkran()
	local m = gracz:GetMouse()
	for _, obiekt in gracz.PlayerGui:GetGuiObjectsAtPosition(m.X, m.Y) do
		if obiekt:IsA("GuiButton") and obiekt ~= przycisk then return true end
	end
	return false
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
	local najlepszyCel = nil
	local function sprawdz(model, w)
		local d = w.poz - root.Position
		local dystans = d.Magnitude - w.rozmiar / 2
		if dystans < Dane.PLUCIE.Zasieg then
			local kat = (w.poz - kamera.CFrame.Position):Angle(gdzie)
			local ocena = if zMyszy then kat else dystans
			if kat < math.rad(if zMyszy then 22 else 60) and ocena < wynik then
				local sciana = workspace:Raycast(root.Position, d, przeszkody(model))
				if not sciana or sciana.Distance >= dystans - 1 then najlepszy, najlepszyCel, wynik = model, w, ocena end
			end
		end
	end
	for model, w in wirusy do
		if not model:GetAttribute("Martwy") then sprawdz(model, w) end
	end
	for model, w in inni do
		if w.hum.Health > 0 then sprawdz(model, w) end
	end
	if najlepszy then return (najlepszyCel.poz - root.Position).Unit, najlepszy end
	return gdzie, nil
end

local nastepny = 0
local strzaly = 0 -- od ostatniego podwojnego
local chceDo = 0 -- krotkie stukniecie tez strzela, nawet tuz przed koncem przerwy
atak.Pressed:Connect(function() chceDo = os.clock() + Dane.PLUCIE.Przerwa end)

local function sprobujAtak()
	if os.clock() < nastepny then return end
	local root = mojRoot()
	if not root then return end
	-- z mieczem albo potka w rece lewy przycisk myszy nalezy do narzedzia
	local narzedzie = gracz.Character:FindFirstChildOfClass("Tool")
	if not (os.clock() < chceDo or atak:GetState() or (klik:GetState() and not narzedzie and not klikaEkran())) then return end
	chceDo = 0
	nastepny = os.clock() + Dane.PLUCIE.Przerwa
	local kierunek, model = wybierzCel(root)
	strzaly += 1
	local czerwone = gracz:GetAttribute("PrzeszedlOczy") == true -- ulepszenie za level w oczach: zawsze podwojnie
	local podwojnie = czerwone or (gracz:GetAttribute("PodwojnePlucie") == true and strzaly >= Dane.PLUCIE.PodwojneCo)
	if podwojnie then strzaly = 0 end
	wyplujStrzal(root.Position, kierunek, model, root, podwojnie, czerwone, gracz.Character:GetAttribute("AdminInvisible") == true)
	plucie:FireServer(kierunek, model, podwojnie)
	skalaPrzycisku.Scale = 0.85
	TweenService:Create(skalaPrzycisku, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

RunService.RenderStepped:Connect(function(dt)
	rysujWirusy(dt)
	odpychaj()
	sledzInnych()
	sprobujAtak()
	ruszajPociski(dt)
end)
