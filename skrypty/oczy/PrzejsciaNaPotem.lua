-- DWA ZAMKNIETE PRZEJSCIA W OCZACH (na potem). Uruchamiane raz w Studio (Edit) po BudowaOczu.lua i WygladOczu.lua. To nie jest skrypt gry.
-- Kazde to krotki slepy tunel w scianie pokoju, zatkany modelem "zatyczka". Zeby otworzyc przejscie, wystarczy usunac zatyczke.
local V, rgb, TK = Vector3.new, Color3.fromRGB, "Sciana naczynia"
local Dane = loadstring(game.ReplicatedStorage.OczyDane.Source)()
local PCD, PREC = Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise
local WYS, PROM, DLUGI = 7, 10, 34 -- os tunelu nad podloga, promien, dlugosc
local o = {}
local function czesc(ksztalt, rozmiar, cf, kolor, nazwa, rodzic)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Anchored, p.Color, p.Name = ksztalt, rozmiar, cf, true, kolor, nazwa
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.MaterialVariant = Enum.Material.SmoothPlastic, TK
	p.CustomPhysicalProperties = PhysicalProperties.new(1, 2, 0, 100, 1)
	p.Parent = rodzic
	return p
end
local function walec(a, b, r, kolor, nazwa, rodzic)
	return czesc(Enum.PartType.Cylinder, V((b - a).Magnitude, r * 2, r * 2), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), kolor, nazwa, rodzic)
end
local function odejmij(a, noze)
	local u = a:SubtractAsync(noze, PCD, PREC)
	u.Name, u.UsePartColor, u.Color, u.Anchored, u.SmoothingAngle = a.Name, true, a.Color, true, 40
	u.Material, u.MaterialVariant, u.CustomPhysicalProperties, u.CastShadow = a.Material, a.MaterialVariant, a.CustomPhysicalProperties, a.CastShadow
	for _, n in noze do n:Destroy() end
	return u
end

local stare = workspace.Oczy:FindFirstChild("przejscia na potem")
if stare then stare:Destroy() end
local calosc = Instance.new("Model")
calosc.Name, calosc.Parent = "przejscia na potem", workspace.Oczy
local los = Random.new(5)
for nr, id in { "16 perly", "21 cisza" } do
	local p
	for _, q in Dane.POKOJE do if q.id == id then p = q end end
	local pokoj = workspace.Oczy.pokoje[id]
	local m = Instance.new("Model")
	m.Name, m.Parent = "przejscie na potem " .. nr, calosc
	local x0 = math.sqrt((p.r - 1) ^ 2 - (p.r * 0.36 - WYS) ^ 2)
	local a, d = p.srodek + V(-x0, WYS, 0), V(-1, 0, 0) -- wylot tunelu na zachodniej scianie pokoju
	-- otwor w scianie pokoju
	if not pokoj.sciana:GetAttribute("OtworNaPotem") then
		local stara = pokoj.sciana
		local nowa = odejmij(stara, { walec(a - d * 7, a + d * 7, PROM, stara.Color, "noz", workspace) })
		nowa:SetAttribute("OtworNaPotem", true)
		nowa.Parent = pokoj
		stara:Destroy()
	end
	-- ozdoby, ktore wisialyby w otworze
	local ile = 0
	for _, c in pokoj.ozdoby:GetDescendants() do
		if c:IsA("BasePart") and c.Position.X < a.X + 4 and V(0, c.Position.Y - a.Y, c.Position.Z - a.Z).Magnitude < PROM + 1 then c:Destroy() ile += 1 end
	end
	table.insert(o, id .. " usuniete ozdoby: " .. ile)
	-- slepy tunel
	local kolor = rgb(205, 105, 98)
	local rura = odejmij(walec(a + d * 0.4, a + d * DLUGI, PROM + 1.6, kolor, "tunel", workspace), { walec(a - d * 4, a + d * (DLUGI + 4), PROM, kolor, "noz", workspace) })
	rura.Parent = m
	for _, w in workspace:GetChildren() do if w.Name == "tunel" and w:IsA("Part") then w:Destroy() end end
	walec(a + d * (DLUGI - 1), a + d * (DLUGI + 1.6), PROM + 1.6, kolor, "koniec tunelu", m)
	local xp = -762
	local konc = a.X - DLUGI - 1
	czesc(Enum.PartType.Block, V(xp - konc, 8, 24), CFrame.new((xp + konc) / 2, Dane.PODLOGA - 4, a.Z), kolor, "podloga", m)
	-- zatyczka: gruba blona i strup z kulek
	local z = Instance.new("Model")
	z.Name, z.Parent = "zatyczka", m
	z.PrimaryPart = walec(a + d * 5, a + d * 8, PROM + 0.6, rgb(150, 34, 44), "blona", z)
	for i = 0, 30 do
		local r, kat = math.sqrt((i + 0.5) / 31) * (PROM - 0.8), i * 2.39996
		local y, w = math.sin(kat) * r, math.cos(kat) * r
		if y < -WYS then continue end
		local s = los:NextNumber(4.2, 6.4)
		czesc(Enum.PartType.Ball, Vector3.one * s, CFrame.new(a + d * los:NextNumber(4.4, 5.6) + V(0, y, w)), rgb(176, 44, 50):Lerp(rgb(236, 120, 104), los:NextNumber()), "Kulka", z)
	end
	local lampa = Instance.new("PointLight")
	lampa.Color, lampa.Range, lampa.Brightness, lampa.Shadows = rgb(255, 90, 80), 20, 1.4, false
	local zrodlo = czesc(Enum.PartType.Ball, Vector3.one * 0.5, CFrame.new(a - d * 1), rgb(255, 90, 80), "swiatlo", z)
	zrodlo.Transparency, zrodlo.CanCollide, zrodlo.CanQuery, zrodlo.CanTouch = 1, false, false, false
	lampa.Parent = zrodlo
	task.wait()
end
-- sprawdzenie: kula wielkosci gracza z pokoju zatrzymuje sie na zatyczce, a bez niej dochodzi do konca tunelu; zadnych zapor
local rp = RaycastParams.new()
rp.RespectCanCollide = true
for nr, m in calosc:GetChildren() do
	local a = m.zatyczka.PrimaryPart.Position
	for _, w in { -5, 0, 5 } do
		local start = V(a.X + 30, Dane.PODLOGA + 4.2, a.Z + w)
		rp.FilterDescendantsInstances = {}
		local h = workspace:Spherecast(start, 2, V(-70, 0, 0), rp)
		rp.FilterDescendantsInstances = { m.zatyczka }
		local h2 = workspace:Spherecast(start, 2, V(-70, 0, 0), rp)
		table.insert(o, m.Name .. " z" .. w .. ": " .. (h and h.Instance.Name .. " " .. math.floor(h.Distance) or "NIC") .. " | bez zatyczki: " .. (h2 and h2.Instance.Name .. " " .. math.floor(h2.Distance) or "NIC"))
	end
end
return table.concat(o, "\n")
