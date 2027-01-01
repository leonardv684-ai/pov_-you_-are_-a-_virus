-- ServerScriptService.WypadanieSerwer (Script)
-- Kto wypadnie poza mape, ginie jak po zwyklej smierci i dostaje ekran smierci (SmiercSerwer). Bez tego Roblox kasuje mu na dole (FallenPartsDestroyHeight)
-- czesc HumanoidRootPart, postac spada dalej z pelnym HP, a gracz utyka na zawsze i nawet reset nie dziala.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GRANICA = -440 -- najnizsze miejsca gry sa ok. -413, a Roblox kasuje czesci na -500
local BEZ_CIALA = 6 -- po tylu sekundach bez HumanoidRootPart gracz liczy sie jako martwy (sama postac moze juz nie umrzec)

local bezCiala = {} -- [gracz] = od kiedy
Players.PlayerRemoving:Connect(function(gracz) bezCiala[gracz] = nil end)

RunService.Heartbeat:Connect(function()
	local teraz = os.clock()
	for _, gracz in Players:GetPlayers() do
		local postac = gracz.Character
		local root = postac and postac:FindFirstChild("HumanoidRootPart")
		if root or not (postac and postac.Parent) or gracz:GetAttribute("Zginal") then
			bezCiala[gracz] = nil
			if root and root.Position.Y < GRANICA then
				local hum = postac:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then hum.Health = 0 end
			end
			continue
		end
		bezCiala[gracz] = bezCiala[gracz] or teraz
		if teraz - bezCiala[gracz] > BEZ_CIALA then
			bezCiala[gracz] = nil
			local hum = postac:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = 0 end
			gracz:SetAttribute("Zginal", true)
		end
	end
end)
