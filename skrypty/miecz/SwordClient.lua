local tool = script.Parent
local UIS = game:GetService("UserInputService")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("SwordSwing")
local lastClick = 0

UIS.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if os.clock() - lastClick < 0.6 then return end
	lastClick = os.clock()
	remote:FireServer()
	-- Invisibility z panelu admina: serwer nie gra dzwieku, zeby inni go nie slyszeli
	if tool.Parent and tool.Parent:GetAttribute("AdminInvisible") then
		task.delay(0.15, function() if tool:FindFirstChild("hit") then tool.hit:Play() end end)
	end
end)
