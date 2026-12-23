-- ServerScriptService.TeleportSerwer (Script)
-- Przenosi do leveli z zakladki Teleport w panelu admina (AdminService).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local Nos = require(ReplicatedStorage:WaitForChild("NosWalkaDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local Oczy = require(ReplicatedStorage:WaitForChild("OczyDane"))

local function zywy(gracz)
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return postac, root end
	return nil
end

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
}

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
