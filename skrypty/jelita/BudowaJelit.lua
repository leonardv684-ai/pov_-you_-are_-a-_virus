-- Budowa wnetrza jelit (Workspace.Jelita): sciany, podlogi, rampy. Uruchamiane raz w Studio (Edit), potem WygladJelit. To nie jest skrypt gry.
-- UWAGA: ponowne uruchomienie kasuje caly Workspace.Jelita razem z tym, co ktos tam dolozyl.
-- Kazdy pokoj to prostopadloscian z wycietym srodkiem (kule i rury). Pokoje stykaja sie scianami, wiec nie ma dziur na zewnatrz.
local V, rgb = Vector3.new, Color3.fromRGB
local Dane = loadstring(game.ReplicatedStorage.JelitaDane.Source)()
local TARCIE = PhysicalProperties.new(1, 2, 0, 100, 1)
local X, Z = Vector3.xAxis, Vector3.zAxis
-- kule: x, z, wysokosc srodka nad podloga, promien. rury: lamana x, z o promieniu R, srodek 6 nad podloga
local KSZTALT = {
	{ kule = { { 422, 88, 12, 27 } } },
	{ kule = { { 492, 88, 10, 38 } } },
	{ kule = { { 567, 88, 14, 32 } } },
	{ R = 12, rury = { { 602, 88, 672, 88 } }, kule = { { 637, 74, 6, 13 }, { 637, 102, 6, 13 } } },
	{ kule = { { 727, 88, 6, 42 } } },
	{ R = 12, rury = { { 727, 138, 727, 153 }, { 689, 153, 766, 153 }, { 689, 153, 689, 220 }, { 689, 220, 722, 220 }, { 722, 220, 722, 187 }, { 722, 187, 782, 187 }, { 754, 187, 754, 219 } } },
	{ R = 12, rury = { { 727, 38, 727, 23 }, { 689, 23, 766, 23 }, { 689, 23, 689, -44 }, { 689, -44, 722, -44 }, { 722, -44, 722, -11 }, { 722, -11, 782, -11 }, { 754, -11, 754, -43 } } },
	{ kule = { { 820, 187, 8, 36 }, { 854, 187, 8, 36 } } },
	{ kule = { { 820, 88, 8, 36 }, { 854, 88, 8, 36 } } },
	{ R = 12, rury = { { 782, -11, 872, -11 }, { 837, 38, 837, 22 }, { 837, 22, 806, 22 }, { 806, 22, 806, -44 }, { 872, -11, 872, -42 }, { 872, -42, 837, -42 }, { 837, -42, 837, -60 } } },
	{ kule = { { 852, -100, 12, 36 } } },
	{ R = 9, rury = { { 892, -100, 915, -100 }, { 915, -100, 915, -118 }, { 915, -118, 945, -118 }, { 945, -118, 945, -84 }, { 945, -84, 960, -84 } } },
	{ kule = { { 704, -100, 12, 29 }, { 727, -100, 12, 29 }, { 750, -100, 12, 29 } } },
	{ kule = { { 637, -76.33, 12, 29 }, { 637, -109, 12, 29 } } },
	{ kule = { { 637, -43.67, 12, 29 }, { 637, -11, 12, 29 }, { 637, 21.67, 12, 29 } } },
	{ kule = { { 637, 54.67, 12, 29 }, { 637, 88, 12, 29 }, { 637, 121.33, 12, 29 } } },
	{ kule = { { 637, 154.33, 12, 29 }, { 637, 187, 12, 29 }, { 637, 219.67, 12, 29 } } },
	{ kule = { { 637, 252.33, 12, 29 }, { 637, 285, 12, 29 } } },
	{ kule = { { 704, 276, 12, 29 }, { 727, 276, 12, 29 }, { 750, 276, 12, 29 } } },
	{ kule = { { 814, 276, 12, 29 }, { 837, 276, 12, 29 }, { 860, 276, 12, 29 } } },
	{ kule = { { 932, 282, 12, 30 }, { 932, 250, 12, 30 } } },
	{ kule = { { 932, 186, 12, 28 }, { 932, 156, 12, 28 } } },
	{ kule = { { 932, 84, 10, 36 }, { 954, 78, 10, 34 } } },
}
-- przejscia: z pokoju (0 = tunel z brzucha), do pokoju, srodek na granicy, os, spadek, dlugosc rampy, promien, wysokosc srodka
local PRZEJSCIA = {
	{ 0, 1, V(392, -358, 88), X, 0, 0, 8.5, 6 },
	{ 1, 2, V(452, -358, 88), X, 18, 42, 9, 6 },
	{ 2, 3, V(532, -376, 88), X, 26, 58, 9, 6 },
	{ 3, 4, V(602, -402, 88), X, 0, 0, 12, 6 },
	{ 4, 5, V(672, -402, 88), X, 0, 0, 12, 6 },
	{ 5, 6, V(727, -402, 138), Z, 0, 0, 11, 6 },
	{ 5, 7, V(727, -402, 38), -Z, 0, 0, 11, 6 },
	{ 6, 8, V(782, -402, 187), X, 0, 0, 11, 6 },
	{ 7, 10, V(782, -402, -11), X, 0, 0, 11, 6 },
	{ 8, 9, V(837, -402, 138), -Z, 0, 0, 11, 6 },
	{ 9, 10, V(837, -402, 38), -Z, 0, 0, 11, 6 },
	{ 10, 11, V(837, -402, -60), -Z, 0, 0, 9, 6 },
	{ 11, 12, V(892, -402, -100), X, 0, 0, 8, 5 },
	{ 13, 11, V(782, -377, -100), X, 25, 58, 13, 8 },
	{ 14, 13, V(672, -352, -100), X, 25, 58, 13, 8 },
	{ 18, 19, V(672, -352, 276), X, 25, 58, 13, 8 },
	{ 19, 20, V(782, -377, 276), X, 25, 58, 13, 8 },
	{ 20, 21, V(892, -402, 276), X, 0, 0, 14, 8 },
	{ 21, 22, V(932, -402, 216), -Z, 0, 0, 14, 8 },
	{ 22, 23, V(932, -402, 126), -Z, 12, 28, 13, 8 },
}

local function czesc(klasa, rozmiar, cf, kolor)
	local p = Instance.new(klasa)
	p.Size, p.CFrame, p.Anchored = rozmiar, cf, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Color = kolor or Color3.new(1, 1, 1)
	p.CustomPhysicalProperties = TARCIE
	return p
end
local function kula(srodek, r)
	local p = czesc("Part", Vector3.one * r * 2, CFrame.new(srodek))
	p.Shape = Enum.PartType.Ball
	return p
end
local function walec(a, b, r)
	local p = czesc("Part", V((b - a).Magnitude, r * 2, r * 2), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	p.Shape = Enum.PartType.Cylinder
	return p
end

if workspace:FindFirstChild("Jelita") then workspace.Jelita:Destroy() end
local jelita = Instance.new("Model")
jelita.Name = "Jelita"
jelita.Parent = workspace
local przejscia = Instance.new("Model")
przejscia.Name = "przejscia"
przejscia.Parent = jelita
local bledy = {}

for nr, P in Dane.POKOJE do
	local K = KSZTALT[nr]
	local noze = {}
	for _, k in K.kule or {} do table.insert(noze, kula(V(k[1], P.dol + k[3], k[2]), k[4])) end
	local konce = {}
	for _, r in K.rury or {} do
		local a, b = V(r[1], P.dol + 6, r[2]), V(r[3], P.dol + 6, r[4])
		table.insert(noze, walec(a, b, K.R))
		for _, k in { a, b } do
			local naSkraju = math.abs(k.X - P.x0) < 1 or math.abs(k.X - P.x1) < 1 or math.abs(k.Z - P.z0) < 1 or math.abs(k.Z - P.z1) < 1
			local klucz = k.X .. " " .. k.Z
			if not naSkraju and not konce[klucz] then
				konce[klucz] = true
				table.insert(noze, kula(k, K.R))
			end
		end
	end
	for _, t in PRZEJSCIA do
		if t[1] ~= nr and t[2] ~= nr then continue end
		local s, os = t[3] + V(0, t[8], 0), t[4]
		local glebiej = if K.R then 10 else 26 -- w zwojach krocej, zeby nie przebic sasiedniej petli
		table.insert(noze, walec(s - os * glebiej, s + os * glebiej, t[7]))
		if t[5] > 0 then table.insert(noze, walec(s - os * 2, s + os * t[6] - V(0, t[5], 0), t[7])) end
	end
	local blok = czesc("Part", V(P.x1 - P.x0, P.sufit - P.dol, P.z1 - P.z0), CFrame.new((P.x0 + P.x1) / 2, (P.sufit + P.dol) / 2, (P.z0 + P.z1) / 2), rgb(210, 130, 120))
	for _, n in noze do n.Parent = workspace end
	blok.Parent = workspace
	local ok, u = pcall(blok.SubtractAsync, blok, noze, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise)
	for _, n in noze do n:Destroy() end
	blok:Destroy()
	if not ok then table.insert(bledy, P.id .. ": " .. tostring(u)) continue end
	local m = Instance.new("Model")
	m.Name = P.id
	u.Name, u.UsePartColor, u.Color, u.Anchored, u.Material = "sciana", true, rgb(210, 130, 120), true, Enum.Material.SmoothPlastic
	u.CustomPhysicalProperties, u.CastShadow = TARCIE, false
	u.Parent = m
	local pod = czesc("Part", V(P.x1 - P.x0, 12, P.z1 - P.z0), CFrame.new((P.x0 + P.x1) / 2, P.dol - 6, (P.z0 + P.z1) / 2), rgb(200, 120, 110))
	pod.Name = "podloga"
	pod.Parent = m
	m.Parent = jelita
	task.wait()
end
for _, t in PRZEJSCIA do
	if t[5] > 0 then
		local w = czesc("WedgePart", V(t[7] * 2 + 2, t[5], t[6]), CFrame.lookAlong(t[3] + t[4] * t[6] / 2 - V(0, t[5] / 2, 0), t[4]), rgb(210, 130, 120))
		w.Name = "rampa " .. t[2]
		w.Parent = przejscia
	end
end
----------------------------------------------------------------- otwor na koncu tunelu z brzucha
local tunel = workspace.Brzuch["jelita wejscie"]
if not tunel.sciana:GetAttribute("Otwarty") then
	local stara = tunel.sciana
	local noz = walec(V(380, -352, 88), V(394, -352, 88), 8.5)
	noz.Parent = workspace
	local nowa = stara:SubtractAsync({ noz }, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise)
	noz:Destroy()
	nowa.Name, nowa.UsePartColor, nowa.Color, nowa.Anchored, nowa.Material, nowa.MaterialVariant = "sciana", true, stara.Color, true, stara.Material, stara.MaterialVariant
	nowa.CustomPhysicalProperties, nowa.CastShadow = stara.CustomPhysicalProperties, stara.CastShadow
	for _, t in stara:GetChildren() do
		if t:IsA("Texture") then t:Clone().Parent = nowa end
	end
	nowa:SetAttribute("Otwarty", true)
	stara:Destroy()
	nowa.Parent = tunel
end
local pod = tunel.podloga -- siega teraz do dwunastnicy
if pod.Size.X < 52 then pod.Size, pod.CFrame = V(52, 4, 16), CFrame.new(366, -360, 88) end
return #jelita:GetChildren() - 1 .. " pokoi, bledy: " .. table.concat(bledy, " | ")