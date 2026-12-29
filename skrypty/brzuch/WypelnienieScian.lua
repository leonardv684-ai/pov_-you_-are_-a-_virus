-- WYPELNIENIE SCIAN I PODLOG BRZUCHA (Workspace.Brzuch.wypelnienie). Uruchamiane w Studio (Edit) na samym koncu, po PrzejsciaDoRak i LevelBudowa2.
-- Wyciete bryly (unie) maja w fizyce tylko cienka skorupe, a w srodku sa puste. Przy malej liczbie klatek wirus
-- przeskakiwal skorupe i zostawal w scianie. Tu za skorupa staja lite, niewidzialne klocki. Wyglad sie nie zmienia.
-- Mozna powtarzac: stare wypelnienie znika. Po kazdej zmianie scian, podlog albo przejsc trzeba uruchomic jeszcze raz.
local V = Vector3.new
local GORA, SRODEK, POL, DOL = -320, -346, -333, -358
local ZA = 0.15 -- o ile klocek jest schowany za powierzchnia
local WYSOKO = { [GORA] = 14, [POL] = 22, [SRODEK] = 34, [DOL] = 22 } -- do tej wysokosci nad podloga wypelniamy sciany (rampy schodza z wyzszych pokoi)
local PROG = 0.35 -- o tyle plaski klocek moze odstawac od okraglej sciany
local TARCIE = PhysicalProperties.new(1, 2, 0, 100, 1)
local brzuch = workspace.Brzuch
if brzuch:FindFirstChild("wypelnienie") then brzuch.wypelnienie:Destroy() end

-- wolna przestrzen, te same liczby co w BudowaBrzucha i PrzejsciaDoRak
local KULE = { -- x, y, z, promien, podloga
	{ 0, -308, 88, 27, GORA }, { 20, -308, 88, 27, GORA }, { 0, -310, 168, 47, POL }, { 0, -316, 8, 42, POL },
	{ 110, -326, 88, 56, SRODEK }, { 130, -326, 88, 56, SRODEK },
	{ 95, -330, 193, 42, SRODEK }, { 120, -330, 193, 42, SRODEK }, { 145, -330, 193, 42, SRODEK },
	{ 95, -330, -17, 42, SRODEK }, { 120, -330, -17, 42, SRODEK }, { 145, -330, -17, 42, SRODEK },
	{ 235, -342, 88, 42, DOL }, { 235, -346, 183, 32, DOL }, { 268, -352, 183, 10, DOL }, { 258, -352, 206, 10, DOL },
	{ 235, -352, 216, 10, DOL }, { 212, -352, 208, 10, DOL }, { 259, -352, 161, 10, DOL }, { 235, -344, -7, 37, DOL }, { 310, -347, 88, 26, DOL },
	{ 135, -340, 272, 13, SRODEK }, { 120, -340, -96, 13, SRODEK }, -- komory przy rekach
}
local WALCE = {} -- a, b, promien, najnizszy punkt
local function walec(a, b, r, dno) table.insert(WALCE, { a = a, b = b, r = r, dno = dno }) end
for _, t in {
	{ V(50, GORA, 88), Vector3.xAxis, 26, 58 }, { V(10, GORA, 118), Vector3.zAxis, 13, 28 }, { V(10, GORA, 58), -Vector3.zAxis, 13, 28 },
	{ V(50, POL, 190), Vector3.xAxis, 13, 28 }, { V(50, POL, -12), Vector3.xAxis, 13, 28 },
	{ V(120, SRODEK, 148), Vector3.zAxis, 0, 0 }, { V(120, SRODEK, 28), -Vector3.zAxis, 0, 0 },
	{ V(190, SRODEK, 88), Vector3.xAxis, 12, 28 }, { V(190, SRODEK, 188), Vector3.xAxis, 12, 28 }, { V(190, SRODEK, -12), Vector3.xAxis, 12, 28 },
	{ V(240, DOL, 138), Vector3.zAxis, 0, 0 }, { V(240, DOL, 38), -Vector3.zAxis, 0, 0 }, { V(280, DOL, 88), Vector3.xAxis, 0, 0 },
} do
	local s, os = t[1] + V(0, 6, 0), t[2]
	walec(s - os * 26, s + os * 26, 8, t[1].Y - t[3])
	if t[3] > 0 then walec(s - os * 2, s + os * t[4] - V(0, t[3], 0), 8, t[1].Y - t[3]) end
end
walec(V(-29, -314.5, 88), V(-10, -314.5, 88), 5.5, GORA) -- z przelyku
walec(V(328, -352, 88), V(390, -352, 88), 8.8, DOL) -- do jelit, korytarz konczy sie na X = 392
walec(V(135, -340, 222), V(135, -340, 272), 8, SRODEK) -- prawa reka
walec(V(120, -340, -46), V(120, -340, -96), 8, SRODEK) -- lewa reka

local kuleV = {}
for _, k in KULE do table.insert(kuleV, { V(k[1], k[2], k[3]), k[4] }) end
local function wolne(p) -- czy punkt jest w srodku pokoju albo przejscia
	for _, k in kuleV do if (p - k[1]).Magnitude < k[2] + ZA * 0.6 then return true end end
	for _, w in WALCE do
		local d = w.b - w.a
		local t = (p - w.a):Dot(d) / d:Dot(d)
		if t > -0.01 and t < 1.01 and (p - w.a - d * t).Magnitude < w.r + ZA * 0.6 then return true end
	end
	return false
end

local model = Instance.new("Model")
model.Name = "wypelnienie"
local function klocek(rozmiar, cf, nazwa)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Anchored = nazwa, rozmiar, cf, true
	p.Transparency, p.CastShadow, p.CanTouch, p.CustomPhysicalProperties = 1, false, false, TARCIE
	p.Parent = model
	return p
end

----------------------------------------------------------------- sciany: plaskie klocki styczne do kul i walcow
local function miesci(cf, r) -- zaden punkt klocka nie wystaje do pokoju
	local nx, ny, nz = math.ceil(r.X / 1.2), math.ceil(r.Y / 1.2), math.ceil(r.Z / 1.5)
	for i = 0, nx do for j = 0, ny do for k = 0, nz do
		if wolne(cf * V((i / nx - 0.5) * r.X, (j / ny - 0.5) * r.Y, (k / nz - 0.5) * r.Z)) then return false end
	end end end
	return true
end
local function plytka(f, u0, u1, v0, v1, dno, wys)
	local sr, n = f((u0 + u1) / 2, (v0 + v1) / 2)
	local a, b = f(u0, (v0 + v1) / 2), f(u1, (v0 + v1) / 2)
	local c, d = f((u0 + u1) / 2, v0), f((u0 + u1) / 2, v1)
	local sx, sy = (b - a).Magnitude, (d - c).Magnitude
	if sr.Y + sy / 2 < dno or sr.Y - sy / 2 > dno + wys then return end
	local bok = (b - a).Unit
	for _, grub in { 6, 3, 1.5 } do
		local cf = CFrame.fromMatrix(sr + n * (ZA + grub / 2), bok, n:Cross(bok), n)
		local r = V(sx * 1.04 + 0.1, sy * 1.04 + 0.1, grub)
		if miesci(cf, r) then klocek(r, cf, "sciana pelna") return end
	end
	if math.max(sx, sy) < 3 then return end -- mniejsza szpara nie przepusci wirusa
	local um, vm = (u0 + u1) / 2, (v0 + v1) / 2
	if sx > sy * 1.5 then
		plytka(f, u0, um, v0, v1, dno, wys) plytka(f, um, u1, v0, v1, dno, wys)
	elseif sy > sx * 1.5 then
		plytka(f, u0, u1, v0, vm, dno, wys) plytka(f, u0, u1, vm, v1, dno, wys)
	else
		plytka(f, u0, um, v0, vm, dno, wys) plytka(f, um, u1, v0, vm, dno, wys)
		plytka(f, u0, um, vm, v1, dno, wys) plytka(f, um, u1, vm, v1, dno, wys)
	end
end
for _, k in KULE do
	local s, r = V(k[1], k[2], k[3]), k[4]
	local function f(az, el)
		local n = V(math.cos(az) * math.cos(el), math.sin(el), math.sin(az) * math.cos(el))
		return s + n * r, n
	end
	local wys = WYSOKO[k[5]]
	local bok = math.sqrt(8 * r * PROG)
	local od = math.asin(math.clamp((k[5] - s.Y) / r, -1, 1))
	local do_ = math.min(math.asin(math.clamp((k[5] + wys - s.Y) / r, -1, 1)), 1.3)
	local rzedy = math.ceil((do_ - od) * r / bok)
	for i = 0, rzedy - 1 do
		local e0, e1 = od + (do_ - od) * i / rzedy, od + (do_ - od) * (i + 1) / rzedy
		local ile = math.max(6, math.ceil(2 * math.pi * r * math.cos((e0 + e1) / 2) / bok))
		for j = 0, ile - 1 do plytka(f, j / ile * 2 * math.pi, (j + 1) / ile * 2 * math.pi, e0, e1, k[5], wys) end
	end
	task.wait()
end
for _, w in WALCE do
	local d = w.b - w.a
	local os = d.Unit
	local x = os:Cross(Vector3.yAxis).Unit
	local y = x:Cross(os)
	local function f(t, kat)
		local n = x * math.cos(kat) + y * math.sin(kat)
		return w.a + d * t + n * w.r, n
	end
	local ile = math.ceil(d.Magnitude / 10)
	for i = 0, ile - 1 do
		for j = 0, 11 do plytka(f, i / ile, (i + 1) / ile, j / 12 * 2 * math.pi, (j + 1) / 12 * 2 * math.pi, w.dno, 40) end
	end
	task.wait()
end

----------------------------------------------------------------- podlogi: siatka co 3, sasiednie pola o tej samej wysokosci lacza sie w jeden klocek
for _, m in brzuch:GetChildren() do
	local pod = m:FindFirstChild("podloga")
	if not (pod and pod:IsA("UnionOperation")) then continue end
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { pod }
	local rog, gora = pod.Position - pod.Size / 2, pod.Position.Y + pod.Size.Y / 2
	local nx, nz = math.floor(pod.Size.X / 3), math.floor(pod.Size.Z / 3)
	local bx, bz = pod.Size.X / nx, pod.Size.Z / nz
	local pola = {}
	for i = 0, nx - 1 do
		pola[i] = {}
		for j = 0, nz - 1 do
			local y = gora
			for a = 0, 4 do for b = 0, 4 do
				local h = workspace:Raycast(V(rog.X + math.clamp((i + a / 4) * bx, 0.05, pod.Size.X - 0.05), gora + 5, rog.Z + math.clamp((j + b / 4) * bz, 0.05, pod.Size.Z - 0.05)), V(0, -30, 0), rp)
				y = math.min(y, h and h.Position.Y or rog.Y)
			end end
			pola[i][j] = math.floor((y - 0.1) * 4) / 4 -- co 0,25
			if gora - y < 0.02 then pola[i][j] = gora - 0.1 end
		end
	end
	for i = 0, nx - 1 do for j = 0, nz - 1 do
		local y = pola[i][j]
		if not y or y - rog.Y < 0.5 then continue end
		local dj, di = 1, 1
		while pola[i][j + dj] == y do dj += 1 end
		while i + di < nx do
			local ok = true
			for q = j, j + dj - 1 do if pola[i + di][q] ~= y then ok = false break end end
			if not ok then break end
			di += 1
		end
		for a = i, i + di - 1 do for q = j, j + dj - 1 do pola[a][q] = false end end
		klocek(V(di * bx, y - rog.Y, dj * bz), CFrame.new(rog.X + (i + di / 2) * bx, (y + rog.Y) / 2, rog.Z + (j + dj / 2) * bz), "podloga pelna")
	end end
	task.wait()
end
model.Parent = brzuch
task.wait()

----------------------------------------------------------------- kontrola promieniami z pokoi
-- Klocek trafiony jako pierwszy: w kaluzy albo w przelyku wystaje, wiec znika. W innym miejscu zatyka dziure w kolizji sciany i zostaje.
local rp = RaycastParams.new()
rp.FilterType, rp.FilterDescendantsInstances, rp.RespectCanCollide = Enum.RaycastFilterType.Include, { brzuch, workspace.Przelyk }, true
local los, usuniete, promieni, zatkane = Random.new(3), 0, 0, {}
local starty = {}
for _, k in KULE do for _ = 1, 25 do
	local p = V(k[1], k[2], k[3]) + los:NextUnitVector() * los:NextNumber(0, k[4] * 0.9)
	if p.Y > k[5] + 1.5 then table.insert(starty, { p, k[5] }) end
end end
for _, w in WALCE do for _ = 1, 25 do
	local p = w.a:Lerp(w.b, los:NextNumber()) + V(0, los:NextNumber(-2, 4), 0)
	if p.Y > w.dno + 1 then table.insert(starty, { p, w.dno }) end
end end
for x = -45, -30 do table.insert(starty, { V(x, -316, 88), GORA }) end
for i, s in starty do
	for _ = 1, 250 do
		promieni += 1
		local h = workspace:Raycast(s[1], los:NextUnitVector() * 200, rp)
		if h and h.Instance:IsDescendantOf(model) then
			local q = h.Position
			if q.Y < s[2] - 0.05 or q.X < -29 or wolne(q) then
				h.Instance:Destroy()
				usuniete += 1
			else
				zatkane[("%d,%d,%d"):format(q.X // 4 * 4, q.Y // 4 * 4, q.Z // 4 * 4)] = true
			end
		end
	end
	if i % 60 == 0 then task.wait() end
end
local lista = {}
for k in zatkane do table.insert(lista, k) end
return ("klocki %d, wystajace i usuniete %d, promieni %d, zatkane dziury: "):format(#model:GetChildren(), usuniete, promieni) .. table.concat(lista, " ")
