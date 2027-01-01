-- StarterPlayer.StarterPlayerScripts.BandazKlient (LocalScript)
-- Przycisk przy ciele zmarlego (stawia go SmiercSerwer, tag Bandaz): kto ma bandaz, leczy za darmo, a kto nie ma, widzi cene.
-- Przycisku nie widzi ten, kto sam nie zyje albo nie ma bandaza i juz raz kogos uratowal za Robuxy.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local gracz = Players.LocalPlayer
local prosba = ReplicatedStorage:WaitForChild("OdrodzenieZaRobuxy")
local cena = 30 -- na wypadek, gdyby Roblox nie odpowiedzial; prawdziwa cena jest z produktu
task.spawn(function()
	local ok, info = pcall(function() return MarketplaceService:GetProductInfoAsync(prosba:GetAttribute("Bandaz"), Enum.InfoType.Product) end)
	if ok and info and info.PriceInRobux then cena = info.PriceInRobux end
end)

local function maBandaz()
	local plecak = gracz:FindFirstChildOfClass("Backpack")
	return (gracz.Character and gracz.Character:FindFirstChild("Bandage")) or (plecak and plecak:FindFirstChild("Bandage"))
end

while true do
	local przyciski = CollectionService:GetTagged("Bandaz")
	if #przyciski > 0 then
		local ma = maBandaz()
		local widac = not gracz:GetAttribute("Zginal") and (ma ~= nil or not gracz:GetAttribute("BandazUzyty"))
		local tekst = if ma then "Use bandage"
			elseif gracz:GetAttribute("MaBandaz") then "Heal (paid)"
			else "Heal  " .. utf8.char(0xE002) .. cena -- znak Robuxa
		for _, prompt in przyciski do
			prompt.Enabled, prompt.ActionText = widac, tekst
		end
	end
	task.wait(0.2)
end
