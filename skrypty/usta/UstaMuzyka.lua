-- StarterPlayer.StarterPlayerScripts.UstaMuzyka (LocalScript)
-- Spokojna muzyka w ustach, w stylu tej z pluc. Cichnie po wejsciu do krwiobiegu, nosa, pluc i przelyku.
-- Kazdy slyszy ja tylko u siebie.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Krew = require(ReplicatedStorage:WaitForChild("KrwiobiegDane"))
local Pluca = require(ReplicatedStorage:WaitForChild("PlucaDane"))
local gracz = Players.LocalPlayer

local GLOSNOSC = 0.3
local WEJSCIE, WYJSCIE = 1.5, 2 -- sekundy pojawiania sie i cichniecia
-- graja na zmiane (APM Music, darmowe w Roblox)
local UTWORY = {
	"rbxassetid://1839949260", -- I Spy: tajemnicza, zabawna, lekka
	Pluca.MUZYKA, -- Sneaky Peek, ta sama co w plucach
}
-- wnetrze ust, tak jak w BakterieRuch
local USTA_MIN, USTA_MAX = Vector3.new(-212, 5, -10), Vector3.new(-62, 70, 182)

local folder = Instance.new("Folder")
folder.Name = "UstaMuzyka"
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

local function wUstach(p)
	if gracz:GetAttribute("WNosie") or p:Max(USTA_MIN) ~= p or p:Min(USTA_MAX) ~= p then return false end
	if Pluca.gdzie(p) or Pluca.wPrzelyku(p) then return false end -- tam gra muzyka pluc
	local s, odl = Krew.Najblizszy(p)
	return Krew.Strefa(s) == "rynna" or odl >= Krew.Promien(s) + 1
end

while true do
	local postac = gracz.Character
	local hum = postac and postac:FindFirstChildOfClass("Humanoid")
	local root = postac and postac:FindFirstChild("HumanoidRootPart")
	if root and hum and hum.Health > 0 then -- po smierci gra dalej, az gracz sie odrodzi
		local ma = wUstach(root.Position)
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
