local Players = game:GetService("Players")
local Storage = game:GetService("ServerStorage")
local Replicated = game:GetService("ReplicatedStorage")
local ServerScripts = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")
local mode = StudioTestService:GetTestArgs()
if mode ~= "StorySolo" and mode ~= "StoryDuo" then return end
local solo = mode == "StorySolo"
local driver = require(ServerScripts.StoryDriver)
local layout = require(Storage.CourseLayout.MapLayout)
local pipe = Instance.new("RemoteEvent")
pipe.Name = "StorySmoke"
local replies = {}
pipe.OnServerEvent:Connect(function(player, kind, ok, detail)
	if not replies[kind] then replies[kind] = {} end
	replies[kind][player] = { ok = ok, detail = detail }
end)
pipe.Parent = Replicated

local function waitFor(seconds, check, failure)
	local start = os.clock()
	repeat
		if check() then return end
		task.wait()
	until os.clock() - start > seconds
	error(failure)
end

local function clientsSaid(kind)
	if not replies[kind] then return false end
	for _, player in Players:GetPlayers() do
		local reply = replies[kind][player]
		if not reply then return false end
		assert(reply.ok, kind .. " failed " .. tostring(reply.detail))
	end
	return #Players:GetPlayers() == (if solo then 1 else 2)
end

local function tap(key)
	pipe:FireAllClients("Key", key, true)
	task.wait(0.16)
	pipe:FireAllClients("Key", key, false)
end

local function exercise()
	local state = Replicated:WaitForChild("TopdownRound", 25)
	local world = workspace:WaitForChild("TopdownDelivery")
	local course = world:WaitForChild("A09DeliveryCourse")
	assert(not course:FindFirstChild("HomeCustomer", true) and world.IntroVisuals:FindFirstChild("AngryCustomer"),
		"the house must be empty and the customer must stay at the truck")
	local couch = world.DeliverySofa
	local controls = ServerScripts.Carry25Server
	local final = state:FindFirstChild("LobbyControl") ~= nil
	local harness = controls.StoryTestDrive
	assert(controls:WaitForChild("ApplyPlanarImpulse", 8), "planar impulse API was not registered")
	waitFor(30, function() return clientsSaid("Ready") end, "clients or menu did not initialize")
	local function host()
		return Players:GetPlayerByUserId(state:GetAttribute("Seat1")) or Players:GetPlayers()[1]
	end
	local function lobby(mode, length, width)
		pipe:FireClient(host(), "Lobby", { "Select", mode, length, width })
		waitFor(5, function() return state:GetAttribute("MenuScreen") == "lobby" end, "server did not open lobby")
		pipe:FireAllClients("Lobby", { "Ready", true })
		waitFor(5, function() return state:GetAttribute("LobbyReady1") and (solo or state:GetAttribute("LobbyReady2")) end,
			"server did not record ready players")
		pipe:FireClient(host(), "Lobby", { "Start" })
		waitFor(5, function() return state:GetAttribute("MenuScreen") == "play" and state.Carrier1.Value and state.Carrier2.Value end,
			"server did not mount the crew or start the requested mode")
	end
	if final then lobby("story") end
	waitFor(8, function() return state.Carrier1.Value and state.Carrier2.Value end, "both carriers did not initialize")
	if final then
		local first = state.Carrier1.Value:FindFirstChild("SopaUniform")
		local second = state.Carrier2.Value:FindFirstChild("SopaUniform")
		assert(first and second and first["Work vest"].Color ~= second["Work vest"].Color, "carrier uniforms did not distinguish both seats")
	end
	assert(state:GetAttribute("Solo") == solo, "wrong roster")
	local function phase(value) return state:GetAttribute("Phase") == value end
	local function accept()
		tap("E")
		waitFor(4, function() return phase("active") end, "keyboard E did not accept the contract")
	end
	local ZERO = { x = 0, z = 0 }
	accept()
	local start = couch:GetPivot().X
	for _ = 1, 3 do
		pipe:FireAllClients("Key", "D", true)
		if solo then pipe:FireAllClients("Key", "Right", true) end
		task.wait(0.75)
		pipe:FireAllClients("Key", "D", false)
		if solo then pipe:FireAllClients("Key", "Right", false) end
		if couch:GetPivot().X > start + 2 then break end
		task.wait(0.2)
	end
	assert(couch:GetPivot().X > start + 2, "keyboard inputs did not combine")
	task.wait(0.3)
	tap("R")
	waitFor(4, function() return phase("briefing") end, "active retry failed")
	accept()
	-- Repeated impacts require withdrawal. The first sustained shove should only score once.
	local south, north = { x = 0, z = 1 }, { x = 0, z = -1 }
	harness:Fire(south, south)
	waitFor(3, function() return state:GetAttribute("Durability") < 100 end, "first wall impact did not score")
	local firstLoss = state:GetAttribute("Durability")
	task.wait(0.45)
	assert(state:GetAttribute("Durability") == firstLoss, "continuous wall pressure scored twice")
	for _ = 1, 21 do
		local before = state:GetAttribute("Durability")
		local wallZ = couch:GetPivot().Z
		harness:Fire(north, north)
		waitFor(2, function() return couch:GetPivot().Z < wallZ - 1.65 end, "test crew could not withdraw from the wall")
		task.wait(0.13)
		harness:Fire(south, south)
		local untilTime = os.clock() + 1.1
		repeat task.wait() until state:GetAttribute("Durability") < before or os.clock() > untilTime
		if phase("failed") then break end
		task.wait(0.3)
	end
	assert(phase("failed") and state:GetAttribute("Durability") == 0, "separate impacts did not reach a zero-durability cancellation")
	if final then
		tap("R")
		assert(phase("failed"), "failure was dismissed without the order button")
		pipe:FireAllClients("RetryOrder")
		waitFor(4, function() return clientsSaid("Failure") end, "customer portrait or retry button missing")
	else tap("R") end
	waitFor(4, function() return phase("briefing") and state:GetAttribute("Durability") == 100 end, "restart did not restore durability")
	accept()
	local branch = if solo then "detour" else "shortcut"
	local lifted = false
	local wind = false
	local lastTarget
	for _, target in driver.targets(course, layout, branch) do
		lastTarget = target.name
		local started = os.clock()
		repeat
			local cf = couch:GetPivot()
			local heading = cf.RightVector
			local pose = { x = cf.X, z = cf.Z, angle = math.atan2(heading.Z, heading.X) }
			local strength = state:GetAttribute("WindStrength") or 0
			local counter, lever = driver.wind(course, layout, pose, strength)
			local first, second, arrived = driver.motion(pose, target, 3.83, counter, lever)
			local moving = state:GetAttribute("LiftMoving") == true
			wind = wind or strength > 0
			lifted = lifted or moving
			harness:Fire(first or ZERO, second or ZERO)
			if target.board then
				if lifted and not moving then break end
			elseif (arrived and (not target.waitFor or state:GetAttribute(target.waitFor .. "Clear"))) or not phase("active") then
				break
			end
			if os.clock() - started > 20 then
				error("carrier route stalled at " .. target.name .. " at " .. tostring(course:GetPivot():PointToObjectSpace(cf.Position))
					.. " remaining " .. tostring(state:GetAttribute("Durability")))
			end
			task.wait()
		until false
		if not phase("active") then break end
	end
	waitFor(6, function() return phase("returning") and state:GetAttribute("FreeWalk") end,
		string.format("delivery did not release both players at %s phase=%s durability=%s pose=%s", tostring(lastTarget),
			tostring(state:GetAttribute("Phase")), tostring(state:GetAttribute("Durability")), tostring(couch:GetPivot().Position)))
	assert(lifted and couch:FindFirstChild("FreeShareTag") and world["Delivered sofa collider"].CanCollide, "lift, free tag or couch placement missing")
	assert(wind, "the rig never encountered a wind force")
	assert(not state.Carrier1.Value and not state.Carrier2.Value and course:FindFirstChild("ReturnWalk"), "players or gallery did not open")
	local placedElapsed = state:GetAttribute("Elapsed")
	if final then assert(course.DeliveryRoomDetails.FreeShareNote:FindFirstChild("ReadNote", true).Enabled) end
	tap("E")
	assert(phase("returning"), "customer confirmed before the crew returned")
	print(string.format("STORY %s placed %.1fs durability %.1f bumps %d", mode, placedElapsed, state:GetAttribute("Durability"), state:GetAttribute("Bumps")))
	local function worldPoint(x, y, z) return layout.WorldPoint(course, x, y, z) end
	for _, player in Players:GetPlayers() do
		local root = player.Character.HumanoidRootPart
		local localAt = course:GetPivot():PointToObjectSpace(root.Position)
		local path = {}
		if localAt.Z > -7.45 then
			table.insert(path, worldPoint(196.85, 0, localAt.Z))
			table.insert(path, worldPoint(197.1, 0, -12.2))
			table.insert(path, worldPoint(198.4, 0, -13.45))
		end
		for i, point in layout.Data.returnWalk.route do
			if i >= 2 then table.insert(path, worldPoint(point[1], point[2], point[3])) end
		end
		local endOfGallery = layout.Connection(course, "ReturnEnd").Position
		table.insert(path, Vector3.new(endOfGallery.X, 9.2, -37.5))
		table.insert(path, Vector3.new(-13.7, 9.2, -37.5))
		table.insert(path, Vector3.new(-13.7, 0, -5.1))
		local firstSeat = player.UserId == state:GetAttribute("Seat1")
		table.insert(path, Vector3.new(-13.7, 0, if firstSeat then -0.65 else -2.65))
		pipe:FireClient(player, "Walk", path)
	end
	waitFor(80, function() return clientsSaid("Walk") and state:GetAttribute("AtCheckout") == (if solo then 1 else 2) end, "crew did not reach checkout")
	assert(state:GetAttribute("Elapsed") == placedElapsed, "return walk changed the frozen delivery time")
	tap("E")
	waitFor(4, function() return phase("settled") end, "customer confirmation did not settle the contract")
	assert(state:GetAttribute("ReceiptTime") == math.floor(placedElapsed) and state:GetAttribute("ReceiptPayout") > 0)
	if final then assert(world.PrintedDeliveryReceipt.Transparency == 0, "world receipt wasn't printed") end
	pipe:FireAllClients("Receipt")
	waitFor(5, function() return clientsSaid("Receipt") end, "receipt, impact event or camera missing on a client")
	if final then
		for _, player in Players:GetPlayers() do
			assert(replies.Receipt[player].detail == true, "fallback wind audio never played")
		end
	end
	print("PASS STORY " .. mode .. " " .. branch .. " keyboard, cancellation, restart, full delivery, glass return, ending")
	if final then
		pipe:FireClient(host(), "Lobby", { "Menu" })
		waitFor(5, function() return state:GetAttribute("MenuScreen") == "menu" end, "story did not return to mode selection")
		local length, width = if solo then 5.8 else 6.5, if solo then 2 else 2.1
		lobby("challenge", length, width)
		waitFor(4, function() return phase("active") end, "challenge did not start")
		pipe:FireClient(host(), "Lobby", { "GiveUp" })
		waitFor(4, function() return state:GetAttribute("MenuScreen") == "result" end, "challenge did not show its failure")
		task.wait(0.5)
		pipe:FireAllClients("CheckChallenge", false)
		waitFor(4, function() return clientsSaid("ChallengeLoss") end, "failure did not render on both clients")
		lobby("challenge", length, width)
		waitFor(4, function() return phase("active") end, "challenge retry did not start")
		local sofa = state.ChallengeSofa.Value
		local range = length * 0.5 + 0.53
		local originX = 134
		local targets = { { x = originX - 1.9, z = 0, angle = 0 } }
		for i = 1, 12 do
			local t = i / 12
			table.insert(targets, { x = originX - 1.9 + 2.05 * t, z = -1.82 * t, angle = -math.pi * t / 2 })
		end
		table.insert(targets, { x = originX, z = -17, angle = -math.pi / 2 })
		for index, target in targets do
			local began = os.clock()
			while state:GetAttribute("MenuScreen") == "play" do
				local cf = sofa:GetPivot()
				local intentA, intentB = driver.motion({ x = cf.X, z = cf.Z,
					angle = math.atan2(cf.RightVector.Z, cf.RightVector.X) }, target, range)
				harness:Fire(intentA or ZERO, intentB or ZERO)
				if not intentA then break end
				assert(os.clock() - began < 8, "challenge stuck at target " .. index .. " " .. tostring(cf.Position))
				task.wait()
			end
		end
		waitFor(5, function() return state:GetAttribute("MenuScreen") == "result" end, "challenge did not reach its destination")
		assert(state:GetAttribute("ChallengeSucceeded") and state:GetAttribute("ChallengeTime") > 0, "challenge result was invalid")
		for _, player in Players:GetPlayers() do
			assert(player:GetAttribute("BestArea") == math.round(length * width * 100), "challenge area was not recorded")
		end
		task.wait(0.5)
		pipe:FireAllClients("CheckChallenge", true)
		waitFor(4, function() return clientsSaid("ChallengeWin") end, "challenge record did not render on both clients")
		pipe:FireClient(host(), "Lobby", { "Menu" })
		waitFor(5, function() return state:GetAttribute("MenuScreen") == "menu" and state.ChallengeSofa.Value == nil end,
			"challenge did not release its world on return to the menu")
		lobby("story")
		waitFor(5, function() return phase("briefing") and state:GetAttribute("Durability") == 100
			and math.abs(couch:GetPivot().X + 12) < 0.05 end, "story did not reset on re-entry")
		print("PASS FINAL " .. mode .. " story, challenge failure/retry/success, personal records and mode switch")
	end
end

task.defer(function()
	local success, message = xpcall(exercise, debug.traceback)
	if not success then warn("FAIL STORY " .. mode .. " " .. message) end
	StudioTestService:EndTest(if success then "PASS" else message)
end)
