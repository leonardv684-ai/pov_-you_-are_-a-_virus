-- StarterPlayer.StarterPlayerScripts.OczyMuzyka (LocalScript)
-- Muzyka oczu: spokojna i cicha, bez napiecia jak przed walka. Gra wszedzie w oczach (OczyDane.wOczach). Kazdy slyszy ja tylko u siebie.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Dane = require(ReplicatedStorage:WaitForChild("OczyDane"))
local gracz = Players.LocalPlayer

local GLOSNOSC = 0.16
local WEJSCIE, WYJSCIE = 1.5, 2 -- sekundy pojawiania sie i cichniecia
-- graja na zmiane, jeden utwor gra w kolko (darmowe w Roblox)
local UTWORY = {
	"rbxassetid://9046434583", -- Gentle Wonder: miekki, rowny, prawie bez naglych skokow glosnosci (3:49)
}

local folder = Instance.new("Folder")
folder.Name = "OczyMuzyka"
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
		local ma = Dane.wOczach(root.Position)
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
