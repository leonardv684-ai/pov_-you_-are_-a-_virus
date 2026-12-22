-- KolizjeJezyka: uruchamiane recznie w Studio (Edit), miejsce "ludzkie cialo". Mozna powtarzac.
-- Buduje niewidzialne kolizje jezyka dokladnie wedlug ksztaltu siatki: jedna wypukla bryla na kosc.
-- Zwykle bloki byly wezsze od jezyka i wirus wchodzil w jego boki.
-- JezykSerwer przesuwa bryly razem z koscmi (atrybut Kosc), wiec nazwy i atrybuty musza zostac.
local AssetService = game:GetService("AssetService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local model = workspace["język"]
local siatka = model.JezykMesh
local folder = model.Kolizje

local KOSCI = { "Nasada", "Seg1", "Seg2", "Seg3", "Seg4", "Seg5", "Seg6", "Czubek" }
local ZAKLADKA = 0.6 -- sasiednie bryly zachodza na siebie, zeby po podniesieniu nie bylo szpar
local KROK_X = 2.5
local KROK_Z = 0.25
local SZEROKOSCI = { 0.25, 0.45, 0.62, 0.76, 0.87, 0.95, 0.99 } -- ulamki polowy szerokosci przekroju
local DALEKO = Vector3.new(0, 3000, 0) -- pomiar z dala od mapy

local poczatek = siatka.Position.X - siatka.Size.X / 2
local koniec = siatka.Position.X + siatka.Size.X / 2
local srodekZ = siatka.Position.Z

-- dokladna kopia siatki tylko do pomiaru
local wzor = AssetService:CreateMeshPartAsync(siatka.MeshContent, {
	CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition,
})
wzor.Size = siatka.Size
wzor.CFrame = siatka.CFrame + DALEKO
wzor.Anchored = true
wzor.Parent = workspace
task.wait(0.5)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { wzor }

local function gora(x, z)
	local h = workspace:Raycast(Vector3.new(x, 40, z) + DALEKO, Vector3.new(0, -40, 0), params)
	return h and h.Position.Y - DALEKO.Y
end
local function dol(x, z)
	local h = workspace:Raycast(Vector3.new(x, 0, z) + DALEKO, Vector3.new(0, 40, 0), params)
	return h and h.Position.Y - DALEKO.Y
end

-- cienkie plytki wypelniajace jeden przekroj jezyka
local function przekroj(x, plytki)
	local polowa = 0
	for dz = 0, siatka.Size.Z / 2, KROK_Z do
		if gora(x, srodekZ + dz) and gora(x, srodekZ - dz) then polowa = dz end
	end
	for _, u in SZEROKOSCI do
		local dz = polowa * u
		local g, d = gora(x, srodekZ + dz), dol(x, srodekZ + dz)
		if g and d and dz > 0.1 and g - d > 0.1 then
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = Vector3.new(0.1, g - d, dz * 2)
			p.Position = Vector3.new(x, (g + d) / 2, srodekZ)
			p.Parent = workspace
			table.insert(plytki, p)
		end
	end
end

local nowe = {}
local plytki = {}
local ok, blad = pcall(function()
	for i, nazwa in KOSCI do
		plytki = {}
		local od = if i == 1 then poczatek + 0.2 else poczatek + (i - 1) * 10 - ZAKLADKA
		local doX = if i == #KOSCI then koniec - 0.2 else poczatek + i * 10 + ZAKLADKA
		local ile = math.ceil((doX - od) / KROK_X)
		for n = 0, ile do
			przekroj(od + (doX - od) * n / ile, plytki)
		end
		local pierwsza = table.remove(plytki, 1)
		-- Hull: kolizja to wypukla otoczka wszystkich plytek, czyli pelny kawalek jezyka
		local bryla = pierwsza:UnionAsync(plytki, Enum.CollisionFidelity.Hull)
		pierwsza:Destroy()
		for _, p in plytki do p:Destroy() end
		plytki = {}
		bryla.Name = "Kolizja_" .. nazwa
		bryla:SetAttribute("Kosc", nazwa)
		bryla.Transparency = 1
		bryla.CastShadow = false
		bryla.Anchored = true
		bryla.CanCollide = true
		table.insert(nowe, bryla)
	end
end)
wzor:Destroy()
for _, p in plytki do p:Destroy() end
if not ok then
	for _, b in nowe do b:Destroy() end
	error(blad)
end

-- stare kolizje znikaja dopiero, gdy wszystkie nowe sa gotowe
ChangeHistoryService:SetWaypoint("Przed kolizjami jezyka")
for _, stara in folder:GetChildren() do
	stara:Destroy()
end
for _, b in nowe do
	b.Parent = folder
end
ChangeHistoryService:SetWaypoint("Kolizje jezyka wedlug siatki")
return "Kolizje jezyka: " .. #nowe
