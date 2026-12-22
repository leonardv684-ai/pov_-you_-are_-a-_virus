-- StarterPlayer.StarterPlayerScripts.BrzuchMuzyka (LocalScript)
-- Wlasna muzyka brzucha, inna niz w plucach. Gra tylko w pokojach zoladka (PlucaDane.BRZUCH). Kazdy slyszy ja tylko u siebie.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local gracz = Players.LocalPlayer

local GLOSNOSC = 0.5 -- nagrania sa cichsze niz to z pluc (tam 0.35)
local WEJSCIE, WYJSCIE = 1.5, 2 -- sekundy pojawiania sie i cichniecia
-- graja na zmiane (APM Music, darmowe w Roblox)
local UTWORY = {
	"rbxassetid://9044410283", -- Out After Dark (Strings Only): ciche, skradajace sie smyczki
	"rbxassetid://9044410290", -- Out After Dark (Underscore): to samo z mrocznym tlem
}

local folder = Instance.new("Folder")
folder.Name = "BrzuchMuzyka"
folder.Parent = SoundService
local glosnik = Instance.new("AudioDeviceOutput")
glosnik.Parent = folder
local odtwarzacz = Instance.new("AudioPlayer")
odtwarzacz.Volume = 0
odtwarzacz.Parent = folder
local kabel = Instance.new("Wire")
kabel.SourceInstance = odtwarzacz
kabel.TargetInstance = glosnik
kabel.Parent = odtwarzacz

local gra, cicho, utwor = false, 0, 1

local function pusc()
	odtwarzacz.Asset = UTWORY[utwor]
	odtwarzacz.TimePosition = 0
	odtwarzacz:Play()
end

odtwarzacz.Ended:Connect(function()
	if not gra then return end
	utwor = utwor % #UTWORY + 1
	pusc()
end)

while true do
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if root and hum and hum.Health > 0 then -- po smierci gra dalej, az gracz sie odrodzi
		local ma = Dane.brzuch(root.Position) ~= nil
		if ma ~= gra then
			gra = ma
			cicho = os.clock() + WYJSCIE
			if gra and not odtwarzacz.IsPlaying then pusc() end
			TweenService:Create(odtwarzacz, TweenInfo.new(if gra then WEJSCIE else WYJSCIE), { Volume = if gra then GLOSNOSC else 0 }):Play()
		end
	end
	if not gra and odtwarzacz.IsPlaying and os.clock() > cicho then odtwarzacz:Stop() end
	task.wait(0.25)
end
