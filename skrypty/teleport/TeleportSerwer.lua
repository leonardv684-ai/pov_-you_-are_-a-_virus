-- ServerScriptService.TeleportSerwer (Script)
-- Przenosi do leveli z zakladki Teleport w panelu admina (AdminService) i pomija fazy i organy (SKIP w zakladce Main).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local Nos = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local Oczy = require(ReplicatedStorage:WaitForChild("OczyDane"))
local Rece = require(ReplicatedStorage:WaitForChild("ReceDane"))

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return postac, root end
	return nil
end

-- StarterCharacter nie ma PrimaryPart, wiec PivotTo doliczalo droge przebyta od ostatniego przeniesienia i gracz ladowal pod podloga.
-- Naprawia to kazde PivotTo gracza, tez w skryptach leveli.
local function ustawSrodek(postac)
	local root = postac:WaitForChild("HumanoidRootPart", 10)
	if root then postac.PrimaryPart = root end
end
local function dodajGracza(gracz)
	gracz.CharacterAdded:Connect(ustawSrodek)
	if gracz.Character then task.spawn(ustawSrodek, gracz.Character) end
end
Players.PlayerAdded:Connect(dodajGracza)
for _, gracz in Players:GetPlayers() do dodajGracza(gracz) end

----------------------------------------------------------------- levele

-- cel: gdzie postawic gracza.
-- Nowy level: dopisac go tutaj i na liscie LEVELS w AdminPanelClient.
local LEVELE = {
	usta = {
		cel = function()
			return CFrame.new(workspace:FindFirstChildWhichIsA("SpawnLocation", true).Position + Vector3.new(0, 5, 0))
		end,
	},
	krwiobieg = {
		cel = function() -- kawalek za wejsciem do naczynia, przodem pod prad
			local rama = Krew.Rama(Krew.Znacznik.start + 12)
			return CFrame.lookAlong(rama.Position, rama.LookVector * Vector3.new(1, 0, 1))
		end,
	},
	nos = {
		cel = function() return CFrame.lookAlong(Nos.ODRODZENIE, Vector3.zAxis) end,
	},
	pluco1 = {
		cel = function() return CFrame.new(Pluca.lustro(1, Pluca.ODRODZENIA[1])) end,
	},
	pluco2 = {
		cel = function() return CFrame.new(Pluca.lustro(2, Pluca.ODRODZENIA[1])) end,
	},
	przelyk = {
		cel = function() return CFrame.new(Pluca.PRZELYK_START) end,
	},
	brzuch = {
		cel = function() return CFrame.lookAlong(Pluca.BRZUCH[1].odrodzenie, Vector3.xAxis) end,
	},
	oczy = {
		cel = function() return CFrame.lookAlong(Oczy.ODRODZENIE, -Vector3.xAxis) end,
	},
	jelita = {
		cel = function() return CFrame.lookAlong(Pluca.JELITA.POKOJE[1].odrodzenie, Vector3.xAxis) end,
	},
	lewaReka = {
		cel = function() return CFrame.lookAlong(Rece.odrodzenie(Rece.LEWA), Rece.RECE[Rece.LEWA].os) end,
	},
	prawaReka = {
		cel = function() return CFrame.lookAlong(Rece.odrodzenie(Rece.PRAWA), Rece.RECE[Rece.PRAWA].os) end,
	},
}

local ostatnie = setmetatable({}, { __mode = "k" }) -- [gracz] = cel ostatniego przeniesienia
local function przenies(gracz, nazwa)
	local cel = LEVELE[nazwa].cel()
	pcall(function() gracz:RequestStreamAroundAsync(cel.Position, 5) end)
	local postac, root = zywy(gracz) -- mogl zginac w czasie wczytywania
	if not postac then return end
	local zejdz = gracz:GetAttribute("NaKupie") and ServerStorage:FindFirstChild("ZejdzZKupy")
	if zejdz then
		zejdz:Invoke(gracz)
		task.wait(0.25) -- fizyka gracza musi najpierw wrocic od kupy do niego, inaczej przeniesienie ginie
		if not postac.Parent then return end
	end
	postac:PivotTo(cel)
	root.AssemblyLinearVelocity = Vector3.zero
	ostatnie[gracz] = cel
	if zejdz then -- tuz po zejsciu gra umie cofnac gracza do kupy, wiec przez chwile pilnujemy
		task.spawn(function()
			for _ = 1, 8 do
				task.wait(0.15)
				if ostatnie[gracz] ~= cel or not postac.Parent or not root.Parent then return end
				if (root.Position - cel.Position).Magnitude > 60 then
					postac:PivotTo(cel)
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end)
	end
	gracz:SetAttribute("WNosie", nazwa == "nos" or nil) -- NosWalkaSerwer sprawdza to dopiero po chwili, a SKIP mozna kliknac od razu
end

-- Zakladka Teleport w panelu admina (AdminService). Zwraca false, gdy sie nie udalo.
task.spawn(function()
	ServerStorage:WaitForChild("PanelTeleport").OnInvoke = function(gracz, nazwa)
		if not LEVELE[nazwa] or not zywy(gracz) then return false end
		przenies(gracz, nazwa)
		return zywy(gracz) ~= nil
	end
end)

----------------------------------------------------------------- SKIP ORGAN: nagrody jak za przejscie

local los = Random.new()
local wymienPotki = ServerStorage:WaitForChild("WymienPotki") -- slucha PotkiSerwer
-- kopie od razu na starcie, bo potki z podlogi znikaja po podniesieniu. Miejsca te same co w NosWalkaSerwer.
local wzoryPotek = {}
for _, skad in { "Boksy z potkami", "Potki" } do
	for _, potka in workspace:WaitForChild(skad):GetDescendants() do
		if potka:IsA("Model") and potka:GetAttribute("Moc") then wzoryPotek[potka.Name] = potka:Clone() end
	end
end

local function maNarzedzie(gracz, nazwa)
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	return (gracz.Character and gracz.Character:FindFirstChild(nazwa)) or (plecak and plecak:FindFirstChild(nazwa))
end

-- wirus nie ma dloni, wiec narzedzie trzyma sie HumanoidRootPart
local function dajNarzedzie(gracz, nazwa)
	local postac, root = zywy(gracz)
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	if not (postac and plecak) or maNarzedzie(gracz, nazwa) then return end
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
	gracz:SetAttribute("PodwojnePlucie", true)
end

local function poBrzuchu(gracz)
	gracz:SetAttribute("PrzeszedlBrzuch", true)
	gracz:SetAttribute("PoziomSkrobaka", math.max(gracz:GetAttribute("PoziomSkrobaka") or 1, 2)) -- skrobak daje i ulepsza KamienSerwer
end

local function poOczach(gracz)
	gracz:SetAttribute("PrzeszedlOczy", true) -- OczySerwer otwiera wtedy droge do jelit
end

local function poLewejRece(gracz) gracz:SetAttribute("PrzeszedlLewaReka", true) end -- reszte robi ReceSerwer

-- nazwa w panelu, dokad idzie gracz po pominieciu, co wtedy dostaje. Po jelitach i prawej rece nie ma na razie dalszego organu.
local ORGANY = {
	usta = { "Mouth", "krwiobieg", poUstach },
	krwiobieg = { "Bloodstream", "nos" },
	nos = { "Nose", "pluco1", poNosie },
	pluco1 = { "Lung 1", "pluco2" },
	pluco2 = { "Lung 2", "przelyk", poPlucach }, -- jak w grze: po obu plucach jest droga do brzucha
	przelyk = { "Esophagus", "brzuch" },
	brzuch = { "Stomach", "oczy", poBrzuchu }, -- skrobak poziomu 2 otwiera droge do oczu
	oczy = { "Eyes", "jelita", poOczach },
	jelita = { "Intestines" },
	lewaReka = { "Left arm", "prawaReka", poLewejRece },
	prawaReka = { "Right arm" },
}

local function gdzie(gracz, p)
	if gracz:GetAttribute("WNosie") then return "nos" end -- ustawia NosWalkaSerwer
	if Oczy.wOczach(p) then return "oczy" end
	local nr = Pluca.gdzie(p)
	if nr then return "pluco" .. nr end
	if Pluca.brzuch(p) then return "brzuch" end
	if Pluca.JELITA.pokoj(p) then return "jelita" end
	if Pluca.wPrzelyku(p) then return "przelyk" end
	local reka = Rece.gdzie(p)
	if reka then return if reka == Rece.LEWA then "lewaReka" else "prawaReka" end
	local s, odl = Krew.Najblizszy(p)
	if s >= Krew.Znacznik.start and odl < Krew.Promien(s) + 1 then return "krwiobieg" end
	return "usta"
end

-- Tylko ten gracz dostaje nagrody i idzie dalej, a organ dla innych trwa bez zmian.
local function pominOrgan(gracz, nazwa)
	local organ = ORGANY[nazwa]
	if not organ[2] then return false, organ[1] .. " is the last organ for now." end
	if organ[3] then organ[3](gracz) end
	przenies(gracz, organ[2])
	return true, "Skipped: " .. organ[1] .. ". Now: " .. ORGANY[organ[2]][1] .. "."
end

----------------------------------------------------------------- SKIP PHASE: faza konczy sie dla wszystkich na serwerze

-- Funkcje tworza skrypty leveli. Zwracaja false, gdy nie ma juz czego pomijac.
local FAZY = { nos = "PominFaze", pluco1 = "PominPokoj", pluco2 = "PominPokoj", brzuch = "PominBrzuch", oczy = "PominOczy", jelita = "PominJelita", lewaReka = "PominRece", prawaReka = "PominRece", usta = "PominKamien" }

local function pominFaze(gracz, nazwa)
	local organ = ORGANY[nazwa][1]
	if nazwa == "usta" and not maNarzedzie(gracz, "Dental Scraper") then -- w ustach najpierw hak, potem kamien nazebny
		poUstach(gracz)
		return true, "Skipped a phase: " .. organ .. "."
	end
	local f = FAZY[nazwa] and ServerStorage:FindFirstChild(FAZY[nazwa])
	if f and f:Invoke(gracz) then return true, "Skipped a phase: " .. organ .. "." end
	return false, "No phase to skip here (" .. organ .. "). Use SKIP ORGAN."
end

local zajety = {}
task.spawn(function()
	ServerStorage:WaitForChild("PanelSkip").OnInvoke = function(gracz, co)
		local _, root = zywy(gracz)
		if not root then return false, "Your character isn't loaded." end
		if zajety[gracz] then return false, "Please wait..." end
		zajety[gracz] = true
		local ok, udalo, tekst = pcall(if co == "organ" then pominOrgan else pominFaze, gracz, gdzie(gracz, root.Position))
		zajety[gracz] = nil
		if not ok then
			warn("TeleportSerwer: " .. tostring(udalo))
			return false, "Something went wrong."
		end
		return udalo, tekst
	end
end)
