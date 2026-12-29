-- PRZEJSCIE Z OCZU W GORE DO USZU. Uruchamiane raz w Studio (Edit) po BudowaOczu.lua i WygladOczu.lua. To nie jest skrypt gry.
-- Z zachodniej sciany pokoju 05 (The dark room) tunel idzie w gore. Na szczycie stoi Workspace.KamienUszy (kopia KamienOczy, skrobak poziomu 3),
-- a za nim jest zamknieta komora. Tam kiedys dolaczymy uszy.
local V, rgb, TK = Vector3.new, Color3.fromRGB, "Sciana naczynia"
local Dane = loadstring(game.ReplicatedStorage.OczyDane.Source)()
local F, Z, WYZEJ, OS = Dane.PODLOGA, 303, 24, 5.5 -- podloga oczu, os tunelu, o tyle wyzej jest szczyt, os nad podloga
local KOLOR, POD = rgb(232, 160, 136), rgb(214, 134, 116)
local function czesc(ksztalt, rozmiar, cf, kolor, nazwa, rodzic)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Anchored, p.Color, p.Name = ksztalt, rozmiar, cf, true, kolor, nazwa
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.MaterialVariant = Enum.Material.SmoothPlastic, TK
	p.CustomPhysicalProperties = PhysicalProperties.new(1, 2, 0, 100, 1)
	p.Parent = rodzic
	return p
end
local function walec(a, b, r, rodzic)
	return czesc(Enum.PartType.Cylinder, V((b - a).Magnitude, r * 2, r * 2), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), KOLOR, "Kulka", rodzic)
end
local function kula(c, r, rodzic) return czesc(Enum.PartType.Ball, Vector3.one * r * 2, CFrame.new(c), KOLOR, "Kulka", rodzic) end
local function odejmij(a, noze)
	local u = a:SubtractAsync(noze, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise)
	u.Name, u.UsePartColor, u.Color, u.Anchored, u.SmoothingAngle = a.Name, true, a.Color, true, 40
	u.Material, u.MaterialVariant, u.CustomPhysicalProperties, u.CastShadow = a.Material, a.MaterialVariant, a.CustomPhysicalProperties, a.CastShadow
	for _, n in noze do n:Destroy() end
	return u
end
local o = {}
if workspace.Oczy:FindFirstChild("przejscie do uszu") then workspace.Oczy["przejscie do uszu"]:Destroy() end
if workspace:FindFirstChild("KamienUszy") then workspace.KamienUszy:Destroy() end
local m = Instance.new("Model")
m.Name, m.Parent = "przejscie do uszu", workspace.Oczy

local p0, p1, p2 = V(-726, F + OS, Z), V(-743, F + OS, Z), V(-793, F + WYZEJ + OS, Z)
local kam, komora = V(-803, F + WYZEJ, Z), V(-822, F + WYZEJ + 9, Z)
-- otwor w scianie pokoju
local pokoj = workspace.Oczy.pokoje["05 ciemnia"]
if not pokoj.sciana:GetAttribute("OtworDoUszu") then
	local stara = pokoj.sciana
	local nowa = odejmij(stara, { walec(p0, V(-740, p0.Y, Z), 7, workspace) })
	nowa:SetAttribute("OtworDoUszu", true)
	nowa.Parent = pokoj
	stara:Destroy()
end
for _, c in pokoj.ozdoby:GetDescendants() do
	if c:IsA("BasePart") and c.Position.X < -728 and V(0, c.Position.Y - p0.Y, c.Position.Z - Z).Magnitude < 7 + c.Size.Y / 2 then table.insert(o, "ozdoba w otworze " .. tostring(c.Position)) c:Destroy() end
end
-- bryla z wycietym tunelem i komora
local blok = czesc(Enum.PartType.Block, V(106, 66, 36), CFrame.new(-787, F + 25, Z), KOLOR, "tunel", workspace)
local tunel = odejmij(blok, {
	walec(p0, p1, 7, workspace), kula(p1, 7, workspace), walec(p1, p2, 7, workspace), kula(p2, 7, workspace),
	walec(p2, V(-800, p2.Y, Z), 7, workspace), walec(V(-799, p2.Y, Z), V(-812, p2.Y, Z), 6, workspace), kula(komora, 13, workspace),
})
blok:Destroy()
tunel.Parent = m
-- podlogi: rampa i szczyt (na dole lezy wspolna podloga oczu)
local a, b = V(-742, F, Z), V(-793, F + WYZEJ, Z)
local rampa = czesc(Enum.PartType.Block, V(16, 3, (b - a).Magnitude + 0.6), CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -1.5, 0), POD, "podloga", m)
czesc(Enum.PartType.Block, V(46, 3, 30), CFrame.new(-815.8, F + WYZEJ - 1.5, Z), POD, "podloga", m)
-- pierscienie z kulek i swiatlo, zeby bylo widac droge w gore
local ozdoby = Instance.new("Model")
ozdoby.Name, ozdoby.Parent = "ozdoby", m
local function pierscien(c, kier, r, gr, kolor)
	local bok = V(0, 0, 1)
	local gora = bok:Cross(kier).Unit
	if gora.Y < 0 then gora = -gora end
	local prev
	for i = 0, 16 do
		local kat = math.rad(-48 + i * 276 / 16)
		local q = c + bok * math.cos(kat) * r + gora * math.sin(kat) * r
		for _, k in { kula(q, gr, ozdoby), prev and walec(prev, q, gr, ozdoby) or nil } do
			k.Color, k.CanCollide, k.CanTouch, k.CanQuery, k.CastShadow = kolor, false, false, false, false
		end
		prev = q
	end
end
pierscien(V(-732, p0.Y, Z), V(-1, 0, 0), 7.6, 1.5, rgb(240, 176, 150))
for i = 1, 4 do pierscien(p1:Lerp(p2, (i - 0.4) / 4.2), (p2 - p1).Unit, 7.2, 0.7, rgb(222, 132, 116)) end
for _, q in { p1 + V(0, 3, 0), p1:Lerp(p2, 0.5) + V(0, 4, 0), p2 + V(0, 4, 0), komora } do
	local s = czesc(Enum.PartType.Ball, Vector3.one, CFrame.new(q), KOLOR, "swiatlo", ozdoby)
	s.Transparency, s.CanCollide, s.CanTouch, s.CanQuery, s.CastShadow = 1, false, false, false, false
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows = 24, 0.9, rgb(255, 226, 205), false
	l.Parent = s
end
-- kamien
local k = workspace.KamienOczy:Clone()
k.Name = "KamienUszy"
k:SetAttribute("Poziom", 3)
k:PivotTo(CFrame.new(kam))
for _, c in k:GetDescendants() do
	if c:IsA("BasePart") and c.Parent.Name == "Kawalki" then c.Color = rgb(120, 40, 190):Lerp(rgb(70, 20, 130), math.random()) elseif c:IsA("Light") then c.Color = rgb(190, 120, 255) end
end
-- otwor jest szerszy niz w nosie, wiec kawalki sa wieksze i bardziej rozsuniete
for _, p in k.Kawalki:GetChildren() do
	local d = p.Position - kam
	p.Size *= 1.22
	p.Position = kam + V(d.X, d.Y * 0.88 + 0.2, d.Z * 1.5)
end
k.Parent = workspace

-- kontrola
local rp = RaycastParams.new()
rp.RespectCanCollide = true
local zle, dol = 0, {}
for x = -715, -800, -1 do for _, z in { -3, 0, 3 } do
	local ziemia = if x > -742 then F elseif x > -793 then F + WYZEJ * (x + 742) / -51 else F + WYZEJ
	local h = workspace:Raycast(V(x, ziemia + 4, Z + z), V(0, -8, 0), rp)
	if not h or math.abs(h.Position.Y - ziemia) > 0.6 then zle += 1 table.insert(dol, x) end
	local g = workspace:Raycast(V(x, ziemia + 1, Z + z), V(0, 7, 0), rp)
	if g then zle += 1 table.insert(dol, "sufit " .. x .. " " .. g.Instance.Name) end
end end
table.insert(o, "zle miejsca " .. zle .. " " .. table.concat(dol, ","))
local h = workspace:Spherecast(V(-794, F + WYZEJ + 4.2, Z), 2, V(-40, 0, 0), rp)
table.insert(o, "na szczycie: " .. (h and h.Instance:GetFullName() or "nic"))
rp.FilterDescendantsInstances = { k }
h = workspace:Spherecast(V(-794, F + WYZEJ + 4.2, Z), 2, V(-60, 0, 0), rp)
table.insert(o, "bez kamienia: " .. (h and h.Instance.Name .. " " .. math.floor(h.Position.X) or "nic"))
local uc = 0
for i = 1, 500 do if not workspace:Raycast(komora, Random.new(i):NextUnitVector() * 80, rp) then uc += 1 end if not workspace:Raycast(p1:Lerp(p2, i / 500), Random.new(i):NextUnitVector() * 150, rp) then uc += 1 end end
table.insert(o, "dziury " .. uc)
return table.concat(o, "\n")
