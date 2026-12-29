-- Dwa przejscia z brzucha do rak (Workspace.Brzuch."przejscia do rak"). Uruchamiane raz w Studio (Edit), po FaldyBrzucha i WykonczenieBrzucha.
-- Wycina otwor w scianie sali 02 i 03, dostawia tunel z zamknieta komora na koncu. Mozna powtarzac: zaczyna od scian z kopii.
-- Tam, gdzie konczy sie komora, dolaczymy kiedys rece. Kopia scian sprzed zmian: ServerStorage."Sciany brzucha przed rekami (kopia)".
local V, rgb = Vector3.new, Color3.fromRGB
local X, DOL, R, NAD = 10, -333, 8, 6 -- os tunelu, podloga, promien, srodek nad podloga
local DLUGOSC, KOMORA = 34, 13 -- od granicy pokoju do srodka komory, promien komory
local TARCIE = PhysicalProperties.new(1, 2, 0, 100, 1)
local WARGA = rgb(196, 98, 86)
local brzuch = workspace.Brzuch
local STRONY = {
	{ nazwa = "reka 1", pokoj = "02 dno zoladka", z = 218, os = 1, falda = rgb(196, 92, 92) },
	{ nazwa = "reka 2", pokoj = "03 gruczoly", z = -42, os = -1, falda = rgb(206, 112, 88) },
}

local function czesc(rozmiar, cf, ksztalt)
	local p = Instance.new("Part")
	p.Shape = ksztalt or Enum.PartType.Block
	p.Size, p.CFrame, p.Anchored = rozmiar, cf, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.CustomPhysicalProperties = Enum.Material.SmoothPlastic, TARCIE
	return p
end
local function walec(a, b, r)
	return czesc(V((b - a).Magnitude, r * 2, r * 2), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
end
local function kula(s, r) return czesc(Vector3.one * r * 2, CFrame.new(s), Enum.PartType.Ball) end
local function wytnij(z, noze)
	for _, n in noze do n.Parent = workspace end
	z.Parent = workspace
	local ok, u = pcall(z.SubtractAsync, z, noze, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise)
	for _, n in noze do n:Destroy() end
	if not ok then z:Destroy() error(u) end
	u.Name, u.UsePartColor, u.Color, u.Anchored = "sciana", true, z.Color, true
	u.Material, u.MaterialVariant, u.Reflectance = z.Material, z.MaterialVariant, z.Reflectance
	u.CustomPhysicalProperties, u.CastShadow = TARCIE, z.CastShadow
	for _, t in u:GetChildren() do if t:IsA("Texture") then t:Destroy() end end
	for _, t in z:GetChildren() do if t:IsA("Texture") then t:Clone().Parent = u end end
	z:Destroy()
	return u
end
local function wyglad(p, wzor) -- kolor i tekstura ciala jak w pokoju
	p.Color, p.Reflectance, p.CastShadow = wzor.Color, wzor.Reflectance, wzor.CastShadow
	for _, t in wzor:GetChildren() do if t:IsA("Texture") then t:Clone().Parent = p end end
	return p
end
local function miekkie(p, kolor, nazwa, rodzic)
	p.Material, p.Color, p.Name = Enum.Material.Leather, kolor, nazwa
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Parent = rodzic
end
local function luk(punkty, r, kolor, nazwa, rodzic)
	for i, p in punkty do
		miekkie(kula(p, r), kolor, nazwa, rodzic)
		if i > 1 and (p - punkty[i - 1]).Magnitude < 7 then miekkie(walec(punkty[i - 1], p, r), kolor, nazwa, rodzic) end
	end
end

local magazyn = game:GetService("ServerStorage")
local kopia = magazyn:FindFirstChild("Sciany brzucha przed rekami (kopia)")
if not kopia then
	kopia = Instance.new("Folder")
	kopia.Name = "Sciany brzucha przed rekami (kopia)"
	for _, S in STRONY do
		local m = Instance.new("Model")
		m.Name = S.pokoj
		brzuch[S.pokoj].sciana:Clone().Parent = m
		brzuch[S.pokoj].faldy:Clone().Parent = m
		m.Parent = kopia
	end
	kopia.Parent = magazyn
end
if brzuch:FindFirstChild("przejscia do rak") then brzuch["przejscia do rak"]:Destroy() end
local rece = Instance.new("Model")
rece.Name = "przejscia do rak"
rece.Parent = brzuch

local o = {}
for _, S in STRONY do
	local pokoj, stare = brzuch[S.pokoj], kopia[S.pokoj]
	local m = Instance.new("Model")
	m.Name = S.nazwa
	local function pkt(w, x, y) return V(X + (x or 0), DOL + NAD + (y or 0), S.z + S.os * w) end -- w: ile za granica pokoju
	local koniec = pkt(DLUGOSC)

	-- otwor w scianie pokoju
	local sciana = wytnij(stare.sciana:Clone(), { walec(pkt(-16), pkt(4), R) })
	pokoj.sciana:Destroy()
	sciana.Parent = pokoj

	-- tunel z komora i podloga
	local dl = DLUGOSC + KOMORA + 3
	local blok = wyglad(czesc(V(34, 24, dl), CFrame.new(X, DOL + 12, S.z + S.os * dl / 2)), sciana)
	wytnij(blok, { walec(pkt(-4), koniec, R), kula(koniec, KOMORA) }).Parent = m
	local pod = wyglad(czesc(V(34, 12, dl), CFrame.new(X, DOL - 6, S.z + S.os * dl / 2)), pokoj.podloga)
	pod.Name = "podloga"
	pod.Parent = m

	-- faldy, ktore zaslanialy otwor; uciete konce dostaja kulke
	pokoj.faldy:Destroy()
	local faldy = stare.faldy:Clone()
	faldy.Parent = pokoj
	local usuniete = {}
	for _, f in faldy:GetChildren() do
		local p, r = f.Position, f.Size.Y / 2
		if (p.Z - S.z) * S.os > -20 and V(p.X - X, p.Y - DOL - NAD, 0).Magnitude < R + 4 + r then
			table.insert(usuniete, p)
			f:Destroy()
		end
	end
	local konce = {}
	for _, f in faldy:GetChildren() do
		if f.Shape == Enum.PartType.Cylinder then
			for _, strona in { -1, 1 } do table.insert(konce, f.CFrame * V(strona * f.Size.X / 2, 0, 0)) end
		end
	end
	for _, f in faldy:GetChildren() do -- samotne kulki po usunietych faldach
		if f.Shape ~= Enum.PartType.Ball then continue end
		local sama = true
		for _, k in konce do if (k - f.Position).Magnitude < 0.5 then sama = false break end end
		if not sama then continue end
		for _, u in usuniete do if (u - f.Position).Magnitude < 9 then f:Destroy() break end end
	end
	for _, f in faldy:GetChildren() do
		if f.Shape ~= Enum.PartType.Cylinder then continue end
		for _, strona in { -1, 1 } do
			local k = f.CFrame * V(strona * f.Size.X / 2, 0, 0)
			for _, u in usuniete do
				if (u - k).Magnitude < 5 then miekkie(kula(k, f.Size.Y / 2), f.Color, "falda", faldy) break end
			end
		end
	end

	-- warga dookola wejscia, na scianie pokoju
	local ozdoby = Instance.new("Model")
	ozdoby.Name = "ozdoby"
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { sciana }
	local obwod = {}
	for i = 0, 20 do
		local kat = math.rad(-40 + i * 13)
		local h = workspace:Raycast(pkt(-34, math.cos(kat) * (R + 1.2), math.sin(kat) * (R + 1.2)), V(0, 0, S.os * 40), rp)
		if h then table.insert(obwod, h.Position) end
	end
	luk(obwod, 1.7, WARGA, "warga", ozdoby)
	-- niskie pierscienie w tunelu
	for k = 1, 4 do
		local punkty = {}
		for i = 0, 14 do
			local kat = math.rad(-46 + i * 272 / 14)
			table.insert(punkty, pkt(k * 6 - 4 + math.sin(kat * 3 + k) * 0.5, math.cos(kat) * (R + 0.25), math.sin(kat) * (R + 0.25)))
		end
		luk(punkty, 0.9, S.falda, "falda", ozdoby)
	end
	for _, w in { 6, DLUGOSC } do
		local c = czesc(Vector3.one, CFrame.new(pkt(w, 0, 3)))
		c.Name, c.Transparency, c.CanCollide, c.CanTouch, c.CanQuery, c.CastShadow = "swiatlo", 1, false, false, false, false
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Shadows = 30, 0.6, rgb(255, 232, 220), false
		l.Parent = c
		c.Parent = ozdoby
	end
	ozdoby.Parent = m
	m.Parent = rece
	task.wait()

	-- kontrola: podloga, prosta droga na wysokosci gracza, zamkniety koniec
	local rk = RaycastParams.new()
	rk.RespectCanCollide = true
	local dziury = 0
	for w = -30, DLUGOSC + 8, 1 do
		for _, x in { -3, 0, 3 } do
			local h = workspace:Raycast(pkt(w, x, -1), V(0, -20, 0), rk)
			if not h or math.abs(h.Position.Y - DOL) > 2 then dziury += 1 end
		end
	end
	local przod = workspace:Raycast(pkt(-30), V(0, 0, S.os * 200), rk)
	local op = OverlapParams.new()
	op.RespectCanCollide = true
	local uciekly = 0
	for i = 1, 600 do -- z komory nie widac niczego na zewnatrz
		local kier = Random.new(i):NextUnitVector()
		if not workspace:Raycast(koniec, kier * 60, rk) then uciekly += 1 end
	end
	table.insert(o, S.nazwa .. ": zle miejsca podlogi " .. dziury .. ", droga do Z " .. (przod and przod.Position.Z or "BRAK") .. ", dziury na zewnatrz " .. uciekly .. ", usuniete faldy " .. #usuniete .. ", warga " .. #obwod)
end
return table.concat(o, "\n")
