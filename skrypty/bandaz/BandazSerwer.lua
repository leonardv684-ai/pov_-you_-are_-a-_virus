-- ServerScriptService.BandazSerwer (Script)
-- Bandaz (ReplicatedStorage.Bandage) odradza zmarlego gracza za darmo: SmiercSerwer.
-- Raz, na starcie gry, jest SZANSA, ze gdzies w ciele lezy jeden. Potem juz sie nie losuje, a eventy tej szansy nie zmieniaja.
-- Drugi sposob na bandaz to tabletka w brzuchu: BrzuchSerwer (szansa: BrzuchDane, tabletka.Bandaz). Admin moze go tez dac w panelu (Give).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local Oczy = require(ReplicatedStorage:WaitForChild("OczyDane"))
local Rece = require(ReplicatedStorage:WaitForChild("ReceDane"))

local SZANSA = 0.1 -- 10% na cala gre
local ROZRZUT = 12 -- tyle najdalej od srodka pokoju

local function p(x, y, z) return Vector3.new(x, y, z) end
local los = Random.new()

-- Najpierw losuje sie czesc ciala, a potem miejsce w niej, wiec kazda czesc ma rowne szanse. Punkty sa troche nad podloga.
local CZESCI = {
	{ -- usta
		p(-189.5, 15.5, 47.2), p(-71.8, 15.5, 139.8), p(-162.9, 34.9, 138.6), p(-108.6, 15.5, 62.7), p(-134.0, 15.5, -3.8),
		p(-119.9, 15.5, 155.7), p(-203.4, 15.5, 77.8), p(-95.2, 18.4, 150.7),
	},
	{ -- krwiobieg
		p(-274.4, 25.3, 122.2), p(-368.6, 32.5, 102.6), p(-427.8, 38.0, 25.7), p(-580.8, 50.8, 158.7), p(-491.0, 49.8, 197.9),
		p(-381.7, 42.1, 202.4), p(-264.7, 34.0, 158.5),
	},
	{ -- nos
		p(-194.4, 53.3, 267.6), p(-101.9, 113.2, 362.5), p(-184.3, 26.1, 389.6), p(-81.7, 26.1, 291.6), p(-227.6, 113.7, 351.3),
		p(-160.3, 101.2, 217.1), p(-165.3, 76.0, 336.1), p(-138.3, 26.1, 259.9),
	},
	{ -- pluco 1
		p(-149.7, -139.4, 154.2), p(-131.5, -202.4, 130.4), p(-120.3, -173.0, 163.2), p(-162.4, -172.4, 131.1), p(-115.1, -139.4, 137.6),
	},
	{ -- pluco 2
		p(-149.6, -139.4, 41.8), p(-110.9, -193.0, 24.9), p(-139.3, -172.4, 8.3), p(-117.0, -139.4, 28.0), p(-166.6, -172.4, 23.4),
	},
}

-- brzuch, jelita, oczy i obie rece maja pokoje z rowna podloga
local function zPokoi(ile, srodek)
	local punkty = { pokoje = true }
	for i = 1, ile do punkty[i] = srodek(i) end
	table.insert(CZESCI, punkty)
end
zPokoi(#Pluca.BRZUCH, function(i) return Pluca.BRZUCH[i].odrodzenie end)
zPokoi(#Pluca.JELITA.POKOJE, function(i) return Pluca.JELITA.POKOJE[i].odrodzenie end)
zPokoi(#Oczy.POKOJE, function(i) return Oczy.POKOJE[i].srodek + Vector3.new(0, 4, 0) end)
for nr = 1, #Rece.RECE do
	zPokoi(#Rece.POKOJE, function(i) return Rece.srodek(nr, i, 4) end)
end

-- gdzies obok srodka pokoju, ale nie za sciana i nie w dziurze
local function rozrzuc(srodek)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	for _ = 1, 10 do
		local kat = los:NextNumber(0, 2 * math.pi)
		local kierunek = Vector3.new(math.cos(kat), 0, math.sin(kat))
		local daleko = los:NextNumber(0, ROZRZUT)
		if workspace:Raycast(srodek, kierunek * (daleko + 2), params) then continue end
		local punkt = srodek + kierunek * daleko
		local podloga = workspace:Raycast(punkt, Vector3.new(0, -6, 0), params)
		if podloga then return punkt end
	end
	return srodek
end

-- panel admina, zakladka Give: bandaz od razu do reki
task.spawn(function()
	ServerStorage:WaitForChild("PanelDaj"):WaitForChild("Bandage").OnInvoke = function(gracz)
		local hum = gracz.Character and gracz.Character:FindFirstChildOfClass("Humanoid")
		local root = gracz.Character and gracz.Character:FindFirstChild("HumanoidRootPart")
		local plecak = gracz:FindFirstChildOfClass("Backpack")
		if not (hum and hum.Health > 0 and root and plecak) then return end
		local bandaz = ReplicatedStorage.Bandage:Clone()
		bandaz.Handle.Weld.Part1 = root -- wirus nie ma dloni, bez tego bandaz wypada przez podloge
		bandaz.Parent = plecak
		hum:EquipTool(bandaz)
	end
end)

if los:NextNumber() < SZANSA then
	local czesc = CZESCI[los:NextInteger(1, #CZESCI)]
	local punkt = czesc[los:NextInteger(1, #czesc)]
	if czesc.pokoje then punkt = rozrzuc(punkt) end
	-- na ziemi kladzie go UpuszczanieSerwer, tak jak kazda upuszczona rzecz
	ServerStorage:WaitForChild("PolozPrzedmiot"):Fire(ReplicatedStorage:WaitForChild("Bandage"):Clone(), punkt)
end
