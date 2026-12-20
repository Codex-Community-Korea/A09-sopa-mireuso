local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "CarryIntegration" then return end

local pipe = Instance.new("RemoteEvent")
pipe.Name = "DeliverySmoke"
local ready = {}
pipe.OnServerEvent:Connect(function(player)
	ready[player] = true
end)
pipe.Parent = ReplicatedStorage

local function untilTrue(timeout, condition, message)
	local limit = os.clock() + timeout
	repeat
		if condition() then return end
		task.wait(0.03)
	until os.clock() >= limit
	error(message)
end

local function exercise()
	local round = assert(ReplicatedStorage:WaitForChild("DeliveryRound", 10), "server did not initialize")
	local scene = workspace.DeliverySet
	local sofa = scene.DeliverySofa
	local hull = sofa.PrimaryPart
	assert(hull.CanCollide and not hull.Anchored and hull:GetNetworkOwner() == nil, "invalid physical sofa")
	local shared = ReplicatedStorage.CarryShared
	local route = require(shared.Route)
	local motion = require(shared.CarryMotion)
	untilTrue(30, function()
		local players = Players:GetPlayers()
		return #players == 2 and ready[players[1]] and ready[players[2]] and players[1].Character and players[2].Character
	end, "two players did not load the real HUD")
	local players = Players:GetPlayers()
	local a, b = players[1], players[2]
	a.Character:PivotTo(CFrame.new(hull.Position.X - 4.6, 3.45, 0))
	b.Character:PivotTo(CFrame.new(hull.Position.X + 4.6, 3.45, 0))
	task.wait(0.55)
	pipe:FireAllClients("Grip")
	untilTrue(5, function() return round:GetAttribute("A") == a.UserId and round:GetAttribute("B") == b.UserId end, "players did not claim opposite ends")
	assert(hull["Carry tether 1"].Attachment1.Parent == a.Character.HumanoidRootPart)
	assert(hull["Carry tether 2"].Attachment1.Parent == b.Character.HumanoidRootPart)
	local beginX = hull.Position.X
	pipe:FireAllClients("Walk", Vector3.xAxis)
	untilTrue(4, function() return hull.Position.X > beginX + 1.4 end, "two moving characters did not drag the sofa")
	pipe:FireAllClients("Walk", Vector3.zero)
	task.wait(0.7)
	pipe:FireClient(a, "Hop")
	untilTrue(2, function() return hull.AssemblyAngularVelocity.Magnitude > 0.22 end, "a solo jump did not rotate the sofa")
	assert(round:GetAttribute("MatchedHops") == 0, "solo hop unexpectedly got a combo")
	task.wait(1.6)
	local beforeY = hull.Position.Y
	pipe:FireAllClients("Hop", workspace:GetServerTimeNow() + 0.3)
	untilTrue(2, function() return round:GetAttribute("MatchedHops") == 1 end, "synchronized client jumps did not reach server")
	untilTrue(2, function() return hull.Position.Y > beforeY + 0.65 end, "synchronized jump did not lift the physical sofa")
	pipe:FireAllClients("Grip")
	untilTrue(3, function() return not round:GetAttribute("A") and not round:GetAttribute("B") end, "two clients did not release")
	assert(not hull:FindFirstChild("Carry tether 1") and not hull:FindFirstChild("Carry tether 2"), "release left a physics tether")
	a.Character:PivotTo(CFrame.new(-16, 3.45, -4.5))
	b.Character:PivotTo(CFrame.new(-16, 3.45, 4.5))
	sofa:PivotTo(CFrame.new(route.sillX - 4.4, motion.halfHeight + 0.04, 0))
	hull.AssemblyLinearVelocity, hull.AssemblyAngularVelocity = Vector3.new(13, 0, 0), Vector3.zero
	task.wait(0.55)
	assert(hull.Position.X < route.sillX - 3.4, "the real threshold failed to stop a grounded sofa")
	local ramp = workspace:Raycast(Vector3.new(20, 12, 0), Vector3.new(0, -15, 0))
	assert(ramp and ramp.Instance.Name == "Loading ramp" and ramp.Position.Y > 0.9 and ramp.Normal.X < -0.15, "loading ramp isn't a sloped physical surface")
	local obstacleStart = route.sillX - 4.65
	sofa:PivotTo(CFrame.new(obstacleStart, motion.halfHeight + 0.06, 0))
	hull.AssemblyLinearVelocity, hull.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	a.Character:PivotTo(CFrame.new(obstacleStart - 4.65, 3.45, 0))
	b.Character:PivotTo(CFrame.new(obstacleStart + 4.4, 4.6, 0))
	task.wait(0.6)
	pipe:FireAllClients("Grip")
	untilTrue(4, function() return round:GetAttribute("A") == a.UserId and round:GetAttribute("B") == b.UserId end, "players could not regrip at the threshold")
	pipe:FireAllClients("Walk", Vector3.xAxis)
	for _ = 1, 4 do
		pipe:FireAllClients("Hop", workspace:GetServerTimeNow() + 0.24)
		task.wait(0.85)
		if hull.Position.X > route.sillX + 4.1 then break end
	end
	pipe:FireAllClients("Walk", Vector3.zero)
	assert(hull.Position.X > route.sillX + 4.1, string.format("cooperative jumps did not clear the threshold with the whole sofa: x=%.2f", hull.Position.X))
	pipe:FireAllClients("Grip")
	untilTrue(3, function() return not round:GetAttribute("A") and not round:GetAttribute("B") end, "could not release after the threshold")
	local goal = route.goal
	sofa:PivotTo(CFrame.new(goal.x, goal.y + motion.halfHeight + 0.06, goal.z) * CFrame.Angles(0, goal.yaw, 0))
	hull.AssemblyLinearVelocity, hull.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	untilTrue(5, function() return round:GetAttribute("Complete") == true end, "settled sofa did not complete delivery")
	pipe:FireClient(a, "Restart")
	untilTrue(4, function()
		if round:GetAttribute("Complete") then return false end
		local offset = (hull.Position - Vector3.new(route.start.x, route.start.y, route.start.z)).Magnitude
		assert(offset < 0.55, string.format("reset cleared completion but parked sofa %.2f studs from the start", offset))
		return true
	end, "restart command did not clear the completed round")
end

local ok, message = pcall(exercise)
if ok then
	print("PASS carry3d server: real E/Space/R, two players walked, solo hop, combo, full threshold crossing, delivery, reset")
else
	warn(message)
end
StudioTestService:EndTest(if ok then "PASS" else tostring(message))
