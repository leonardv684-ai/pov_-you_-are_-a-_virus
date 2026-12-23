-- ServerScriptService.TeleportSerwer (Script)
-- Panel "TELEPORT TO LEVELS" do testowania: przenosi do leveli i pomija je.
-- Panel (dziecko TeleportGui) dostaja tylko konta z listy WLASCICIELE. Inni gracze nie maja ani okna, ani zdarzenia.
-- Pominiecie dotyczy tylko tego gracza: dostaje nagrody i idzie dalej, a level dla innych trwa bez zmian.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WLASCICIELE = {
	[8499878493] = true, -- tworca gry
}

local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local Nos = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local Oczy = require(ReplicatedStorage:WaitForChild("OczyDane"))
local wymienPotki = ServerStorage:WaitForChild("WymienPotki") -- slucha PotkiSerwer
local wzorGui = script:WaitForChild("TeleportGui")
local los = Random.new()

-- kopie od razu na starcie, bo potki z podlogi znikaja po podniesieniu
local wzoryPotek = {}
for _, potka in workspace:WaitForChild("Potki"):GetChildren() do
	wzoryPotek[potka.Name] = potka:Clone()
end

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return postac, root end
	return nil
end

----------------------------------------------------------------- nagrody za pominiety level

-- wirus nie ma dloni, wiec narzedzie trzyma sie HumanoidRootPart
local function dajNarzedzie(gracz, nazwa)
	local postac, root = zywy(gracz)
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	if not (postac and plecak) or postac:FindFirstChild(nazwa) or plecak:FindFirstChild(nazwa) then return end
	local tool = ReplicatedStorage[nazwa]:Clone()
	tool.Handle.Weld.Part1 = root
	tool.Parent = plecak
end

local function poUstach(gracz)
	gracz:SetAttribute("ZnalazlSkrobak", true) -- bakterie w ustach daja spokoj
	dajNarzedzie(gracz, "Dental Scraper")
end

local function poNosie(gracz)
	dajNarzedzie(gracz, "Toothpick")
	if gracz:GetAttribute("PrzeszedlNos") then return end -- reszta tylko raz
	gracz:SetAttribute("PrzeszedlNos", true) -- brazowy wirus, +10% HP, mocniejszy strzal
	local nazwy, nowe = table.clone(Nos.POTKI_NAGRODA), {}
	los:Shuffle(nazwy)
	for i = 1, Nos.POTKI_PO_WALCE do table.insert(nowe, wzoryPotek[nazwy[i]]) end
	wymienPotki:Fire(gracz, nowe)
end

local function poPlucach(gracz)
	gracz:SetAttribute("BylWPlucach", true)
	gracz:SetAttribute("PodwojnySkok", true)
	gracz:SetAttribute("PodwojnePlucie", true)
end

local function poBrzuchu(gracz)
	gracz:SetAttribute("PrzeszedlBrzuch", true)
	gracz:SetAttribute("PoziomSkrobaka", 2) -- skrobak daje i ulepsza KamienSerwer
end

local function poOczach(gracz)
	gracz:SetAttribute("PrzeszedlOczy", true) -- OczySerwer otwiera wtedy droge do jelit
end

----------------------------------------------------------------- levele

-- cel: gdzie postawic gracza, nastepny: dokad idzie po pominieciu, nagroda: co wtedy dostaje.
-- Nowy level: dopisac go tutaj, w funkcji gdzie() i na liscie w TeleportKlient.
local LEVELE = {
	usta = {
		cel = function()
			return CFrame.new(workspace:FindFirstChildWhichIsA("SpawnLocation", true).Position + Vector3.new(0, 5, 0))
		end,
		nastepny = "krwiobieg", nagroda = poUstach,
	},
	krwiobieg = {
		cel = function() -- kawalek za wejsciem do naczynia, przodem pod prad
			local rama = Krew.Rama(Krew.Znacznik.start + 12)
			return CFrame.lookAlong(rama.Position, rama.LookVector * Vector3.new(1, 0, 1))
		end,
		nastepny = "nos",
	},
	nos = {
		cel = function() return CFrame.lookAlong(Nos.ODRODZENIE, Vector3.zAxis) end,
		nastepny = "pluco1", nagroda = poNosie,
	},
	pluco1 = {
		cel = function() return CFrame.new(Pluca.lustro(1, Pluca.ODRODZENIA[1])) end,
		nastepny = "pluco2",
	},
	pluco2 = {
		cel = function() return CFrame.new(Pluca.lustro(2, Pluca.ODRODZENIA[1])) end,
		nastepny = "przelyk", nagroda = poPlucach, -- jak w grze: po obu plucach jest droga do brzucha
	},
	przelyk = {
		cel = function() return CFrame.new(Pluca.PRZELYK_START) end,
		nastepny = "brzuch",
	},
	brzuch = {
		cel = function() return CFrame.lookAlong(Pluca.BRZUCH[1].odrodzenie, Vector3.xAxis) end,
		nastepny = "oczy", nagroda = poBrzuchu, -- skrobak poziomu 2 otwiera droge do oczu
	},
	oczy = {
		cel = function() return CFrame.lookAlong(Oczy.ODRODZENIE, -Vector3.xAxis) end,
		nastepny = "jelita", nagroda = poOczach,
	},
	jelita = {
		cel = function() return CFrame.lookAlong(Pluca.JELITA.POKOJE[1].odrodzenie, Vector3.xAxis) end,
		nastepny = "usta", -- dalszych leveli jeszcze nie ma
	},
}

local function gdzie(gracz, p)
	if gracz:GetAttribute("WNosie") then return "nos" end -- ustawia NosWalkaSerwer
	if Oczy.wOczach(p) then return "oczy" end
	local nr = Pluca.gdzie(p)
	if nr then return "pluco" .. nr end
	if Pluca.brzuch(p) then return "brzuch" end
	if Pluca.JELITA.pokoj(p) then return "jelita" end
	if Pluca.wPrzelyku(p) then return "przelyk" end
	local s, odl = Krew.Najblizszy(p)
	if s >= Krew.Znacznik.start and odl < Krew.Promien(s) + 1 then return "krwiobieg" end
	return "usta"
end

local function przenies(gracz, nazwa)
	local cel = LEVELE[nazwa].cel()
	pcall(function() gracz:RequestStreamAroundAsync(cel.Position, 5) end)
	local postac, root = zywy(gracz) -- mogl zginac w czasie wczytywania
	if not postac then return end
	postac:PivotTo(cel)
	root.AssemblyLinearVelocity = Vector3.zero
end

-- Zakladka Teleport w panelu admina (AdminService). Zwraca false, gdy sie nie udalo.
task.spawn(function()
	ServerStorage:WaitForChild("PanelTeleport").OnInvoke = function(gracz, nazwa)
		if not LEVELE[nazwa] or not zywy(gracz) then return false end
		przenies(gracz, nazwa)
		return zywy(gracz) ~= nil
	end
end)

local function pominLevel(gracz, nazwa)
	local level = LEVELE[nazwa]
	if level.nagroda then level.nagroda(gracz) end
	przenies(gracz, level.nastepny)
end

----------------------------------------------------------------- pomijanie kawalka levelu

local function maNarzedzie(gracz, nazwa)
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	return (gracz.Character and gracz.Character:FindFirstChild(nazwa)) or (plecak and plecak:FindFirstChild(nazwa))
end

-- Funkcje tworza skrypty leveli. Zwracaja false, gdy w levelu nie ma juz czego pomijac.
local function wywolaj(funkcja, gracz)
	local f = ServerStorage:FindFirstChild(funkcja)
	return f ~= nil and f:Invoke(gracz)
end

-- pokoj w plucach, faza w nosie, a w ustach po kolei: hak, potem kamien nazebny.
-- W odroznieniu od calego levelu pokoj, faza i kamien koncza sie dla wszystkich na serwerze.
local function pominEtap(gracz, nazwa)
	if nazwa == "pluco1" or nazwa == "pluco2" then return wywolaj("PominPokoj", gracz) end
	if nazwa == "nos" then return wywolaj("PominFaze", gracz) end
	if nazwa == "brzuch" then return wywolaj("PominBrzuch", gracz) end
	if nazwa == "oczy" then return wywolaj("PominOczy", gracz) end
	if nazwa == "usta" then
		if not maNarzedzie(gracz, "Dental Scraper") then
			poUstach(gracz)
			return true
		end
		return wywolaj("PominKamien", gracz)
	end
	return false
end

----------------------------------------------------------------- panel

local zajety = {}

local function obsluz(gracz, co, nazwa)
	local _, root = zywy(gracz)
	if not root then return end
	if co == "Idz" then
		if type(nazwa) == "string" and LEVELE[nazwa] then przenies(gracz, nazwa) end
	elseif co == "Pomin" then
		pominLevel(gracz, gdzie(gracz, root.Position))
	elseif co == "PominEtap" then
		local gdzieJest = gdzie(gracz, root.Position)
		if not pominEtap(gracz, gdzieJest) then pominLevel(gracz, gdzieJest) end
	end
end

local function dodaj(gracz)
	if not WLASCICIELE[gracz.UserId] then return end
	local gui = wzorGui:Clone()
	local zdarzenie = Instance.new("RemoteEvent")
	zdarzenie.Name = "Teleport"
	zdarzenie.Parent = gui
	zdarzenie.OnServerEvent:Connect(function(kto, co, nazwa)
		if kto ~= gracz or zajety[gracz] then return end
		zajety[gracz] = true
		local ok, blad = pcall(obsluz, gracz, co, nazwa)
		zajety[gracz] = nil
		if not ok then warn("TeleportSerwer: " .. tostring(blad)) end
	end)
	gui.Parent = gracz:WaitForChild("PlayerGui")
end
Players.PlayerAdded:Connect(dodaj)
for _, gracz in Players:GetPlayers() do task.spawn(dodaj, gracz) end
