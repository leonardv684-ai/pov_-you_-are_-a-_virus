-- StarterPlayer.StarterPlayerScripts.KrwiobiegDzwiek (LocalScript)
-- Bulgotanie w krwiobiegu: gra od wejscia do sali wejsciowej az do wyjscia do nosa.
-- Kazdy slyszy je tylko u siebie, gdy sam jest w srodku.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local gracz = Players.LocalPlayer

local GLOSNOSC = 0.6
local WEJSCIE, WYJSCIE = 1, 1.5 -- sekundy pojawiania sie i cichniecia
local CO_ILE = 0.2
-- dwa nagrania o roznej dlugosci naraz: nie slychac, gdzie sie zapetlaja
local NAGRANIA = {
	{ plik = "rbxassetid://9112752570", szybkosc = 0.8 }, -- Bubbles Dribble Small Bloops 1 (Pro Sound Effects)
	{ plik = "rbxassetid://9112752575", szybkosc = 0.65 }, -- Bubbles Dribble Small Bloops 3
}
-- sala wejsciowa za kamieniem nazebnym (Workspace.Krwiobieg."Sala wejsciowa")
local SALA_MIN, SALA_MAX = Vector3.new(-253, 5, 66), Vector3.new(-215, 35, 106)

local folder = Instance.new("Folder")
folder.Name = "KrwiobiegDzwiek"
folder.Parent = SoundService
local glosnik = Instance.new("AudioDeviceOutput")
glosnik.Parent = folder

local odtwarzacze = {}
for i, n in NAGRANIA do
	local a = Instance.new("AudioPlayer")
	a.Name = "bulgotanie" .. i
	a.Asset = n.plik
	a.PlaybackSpeed = n.szybkosc
	a.Looping = true
	a.Volume = 0
	a.Parent = folder
	local w = Instance.new("Wire")
	w.SourceInstance = a
	w.TargetInstance = glosnik
	w.Parent = a
	odtwarzacze[i] = a
end

local function wKrwiobiegu(p)
	if gracz:GetAttribute("WNosie") then return false end
	if p:Max(SALA_MIN) == p and p:Min(SALA_MAX) == p then return true end
	local s, odl = Krew.Najblizszy(p)
	return Krew.Strefa(s) ~= "rynna" and odl < Krew.Promien(s) + 3
end

local gra = false
local numer = 0
local function przelacz(wlacz)
	gra = wlacz
	numer += 1
	local moj = numer
	local info = TweenInfo.new(wlacz and WEJSCIE or WYJSCIE)
	for _, a in odtwarzacze do
		if wlacz and not a.IsPlaying then a:Play() end
		TweenService:Create(a, info, { Volume = wlacz and GLOSNOSC or 0 }):Play()
	end
	if not wlacz then
		task.delay(WYJSCIE, function()
			if moj ~= numer then return end -- gracz zdazyl wrocic
			for _, a in odtwarzacze do a:Stop() end
		end)
	end
end

while true do
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	local w = root ~= nil and hum ~= nil and hum.Health > 0 and wKrwiobiegu(root.Position)
	if w ~= gra then przelacz(w) end
	task.wait(CO_ILE)
end
