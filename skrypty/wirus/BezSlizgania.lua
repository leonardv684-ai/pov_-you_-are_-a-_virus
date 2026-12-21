-- StarterPlayer.StarterCharacterScripts.BezSlizgania (LocalScript)
-- Hamulec wirusa: bez klawiszy stoi w miejscu, z klawiszami idzie dokladnie tam, gdzie gracz chce.
-- Nie dziala w powietrzu, na ruchomej podlodze (tratwy, osocze, prad) i chwile po odrzucie.
local RunService = game:GetService("RunService")
local postac = script.Parent
local hum = postac:WaitForChild("Humanoid")
local root = postac:WaitForChild("HumanoidRootPart")

local PLASKO = Vector3.new(1, 0, 1)
local ODRZUT = 8 -- nagly przyrost predkosci ponad te wartosc to uderzenie, nie slizganie
local params = RaycastParams.new()
params.FilterDescendantsInstances = { postac }
params.RespectCanCollide = true

local ostatnia = nil -- predkosc ustawiona w poprzedniej klatce
local wolneDo = 0
local podloga, punkt = nil, nil -- miejsce postoju, liczone wzgledem podlogi

RunService.PreSimulation:Connect(function()
	local stan = hum:GetState()
	local hit = stan == Enum.HumanoidStateType.Running and not hum.Sit and not root.Anchored
		and workspace:Raycast(root.Position, Vector3.new(0, -4, 0), params)
	if not hit or hit.Normal.Y < 0.5 or hit.Instance.AssemblyLinearVelocity.Magnitude > 0.1 then
		ostatnia, podloga = nil, nil
		return
	end

	local v = root.AssemblyLinearVelocity
	local bok = v * PLASKO
	if ostatnia and (bok.Magnitude > ostatnia.Magnitude + ODRZUT or (bok:Dot(ostatnia) < 0 and bok.Magnitude > 1)) then
		wolneDo = os.clock() + 0.5
	end
	if os.clock() < wolneDo then
		ostatnia, podloga = nil, nil
		return
	end

	local cel
	if hum.MoveDirection.Magnitude > 0.05 then
		podloga = nil
		cel = hum.MoveDirection * PLASKO * hum.WalkSpeed
	else
		if podloga ~= hit.Instance then
			podloga = hit.Instance
			punkt = podloga.CFrame:PointToObjectSpace(root.Position)
		end
		local brak = (podloga.CFrame:PointToWorldSpace(punkt) - root.Position) * PLASKO
		if brak.Magnitude > 2 then -- ktos przeniosl gracza
			podloga, brak = nil, Vector3.zero
		end
		cel = brak * 10
		v = Vector3.new(0, math.min(v.Y, 2), 0)
	end
	root.AssemblyLinearVelocity = Vector3.new(cel.X, v.Y, cel.Z)
	ostatnia = cel
end)
