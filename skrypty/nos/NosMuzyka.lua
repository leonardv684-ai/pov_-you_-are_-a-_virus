-- StarterPlayer.StarterPlayerScripts.NosMuzyka (LocalScript)
-- Muzyka walki w nosie: gra od poczatku walki do pokonania ostatniej fazy. Kazdy slyszy ja tylko u siebie.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local stan = ReplicatedStorage:WaitForChild("NosWalkaStan")
local gracz = Players.LocalPlayer

local GLOSNOSC = 0.35
local WEJSCIE, WYJSCIE = 1.5, 3 -- sekundy pojawiania sie i cichniecia
-- walka trwa kilka minut, wiec utwory graja jeden po drugim i od nowa (APM Music, darmowe w Roblox)
local UTWORY = {
	"rbxassetid://9044585438", -- Everything About to Be Lost (A)
	"rbxassetid://9044582090", -- Hit Them With Everything We've Got (B)
	"rbxassetid://9044584995", -- Underworld Fighters (B)
}

local folder = Instance.new("Folder")
folder.Name = "NosMuzyka"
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

local gra = false
local numer = 0
local utwor = 1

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

local function sprawdz()
	local ma = stan:GetAttribute("Walka") == true and gracz:GetAttribute("WNosie") == true
	if ma == gra then return end
	gra = ma
	numer += 1
	local moj = numer
	if ma then
		if not odtwarzacz.IsPlaying then
			utwor = 1
			pusc()
		end
		TweenService:Create(odtwarzacz, TweenInfo.new(WEJSCIE), { Volume = GLOSNOSC }):Play()
	else
		TweenService:Create(odtwarzacz, TweenInfo.new(WYJSCIE), { Volume = 0 }):Play()
		task.delay(WYJSCIE, function()
			if moj == numer then odtwarzacz:Stop() end -- gracz mogl zdazyc wrocic
		end)
	end
end
stan:GetAttributeChangedSignal("Walka"):Connect(sprawdz)
gracz:GetAttributeChangedSignal("WNosie"):Connect(sprawdz)
sprawdz()
