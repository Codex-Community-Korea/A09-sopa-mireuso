local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local StudioTestService = game:GetService("StudioTestService")
local mode = StudioTestService:GetTestArgs()
if mode ~= "TopdownSolo" and mode ~= "TopdownDuo" then return end

local solo = mode == "TopdownSolo"
local pipe = Instance.new("RemoteEvent")
pipe.Name = "TopdownSmoke"
local ready, gait, receipts, walks = {}, {}, {}, {}
pipe.OnServerEvent:Connect(function(player, kind, ok, id, at)
	if kind == "Ready" then ready[player] = ok == true end
	if kind == "Gait" then gait[player] = ok == true end
	if kind == "Receipt" then receipts[player] = ok == true end
	if kind == "WalkTo" then walks[player] = { id = id, ok = ok, at = at } end
end)
pipe.Parent = ReplicatedStorage

local function await(timeout, condition, message)
	local deadline = os.clock() + timeout
	repeat
		if condition() then return end
		task.wait(0.035)
	until os.clock() >= deadline
	error(message)
end

local function exercise()
	local state = assert(ReplicatedStorage:WaitForChild("TopdownRound", 10))
	local world = workspace.TopdownDelivery
	local couch = world.DeliverySofa
	local rules = ReplicatedStorage.Carry25Rules
	local route, contract = require(rules.Route), require(rules.Contract)
	local assets = ServerStorage.A09Visuals
	assert(#assets.Base:GetChildren() == 18 and #assets.Addons:GetChildren() == 4, "imported visual inventory is incomplete")
	local visuals = world.IntroVisuals
	local truck, customer = visuals.MovingTruck, visuals.AngryCustomer
	assert(couch.PriceTag:IsA("Model") and customer.PrimaryPart.Speech:FindFirstChild("CustomerName"), "missing story visuals")
	local rampAt = truck.PrimaryPart.RampFoot.WorldPosition
	assert((rampAt - Vector3.new(route.intro.ramp.x, 0, route.intro.ramp.z)).Magnitude < 0.03, "the truck ramp is misaligned with the loading bay")
	for _, model in { truck, customer, couch.PriceTag } do
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				assert(part.Anchored and not part.CanTouch and not part.CanCollide and not part.CanQuery, "a visual unexpectedly participates in physics")
				if model == truck then
					local cf, size = part.CFrame, part.Size
					local xExtent = (math.abs(cf.RightVector.X) * size.X + math.abs(cf.UpVector.X) * size.Y + math.abs(cf.LookVector.X) * size.Z) / 2
					local dock = route.walls[route.intro.dockStop]
					assert(part.Position.X + xExtent <= dock.x + dock.halfX + 0.05, "visual truck intrudes into the walkable lane")
				end
			end
		end
	end
	local wallCount = 0
	for _, object in world:GetChildren() do
		local index = object:GetAttribute("CollisionWallIndex")
		if index then
			local wall = route.walls[index]
			assert(object.CanCollide and math.abs(object.Position.X - wall.x) < 0.01 and math.abs(object.Position.Z - wall.z) < 0.01)
			assert(math.abs(object.Size.X - wall.halfX * 2) < 0.01 and math.abs(object.Size.Z - wall.halfZ * 2) < 0.01)
			wallCount += 1
		end
	end
	assert(wallCount == #route.walls, "the visible wall layout differs from the collision data")
	await(25, function()
		local players = Players:GetPlayers()
		return #players == (if solo then 1 else 2) and ready[players[1]] and (solo or ready[players[2]])
			and state.Carrier1.Value and state.Carrier2.Value and state:GetAttribute("Mode") == "idle"
	end, "both endpoints or the fixed camera did not initialize")
	assert(state:GetAttribute("Solo") == solo)
	local function find(slot)
		local id = state:GetAttribute("Seat" .. slot)
		for _, player in Players:GetPlayers() do if player.UserId == id then return player end end
		return nil
	end
	local a = assert(find(1))
	local b = if solo then a else assert(find(2))
	local secondCarrier = state.Carrier2.Value
	assert(state.Carrier1.Value == a.Character and state.Carrier1.Value.HumanoidRootPart.Anchored)
	if solo then
		assert(state.Carrier2.Value.Name == "StudioPartner")
	else
		assert(state.Carrier2.Value == b.Character and state.Carrier2.Value.HumanoidRootPart.Anchored)
	end
	for slot = 1, 2 do
		local humanoid = state["Carrier" .. slot].Value:FindFirstChildOfClass("Humanoid")
		if humanoid.RigType == Enum.HumanoidRigType.R15 then
			assert(humanoid.CarryHandLeft.Target.Parent == couch["Grip " .. slot])
			assert(humanoid.CarryHandRight.Target.Parent == couch["Grip " .. slot])
		end
	end
	local function first(key, down) pipe:FireClient(a, key, down) end
	local function second(key, arrow, down) pipe:FireClient(b, if solo then arrow else key, down) end
	local function tap(player, key)
		pipe:FireClient(player, key, true)
		task.wait(0.12)
		pipe:FireClient(player, key, false)
	end
	local function atStart()
		return state:GetAttribute("Phase") == "briefing" and math.abs(couch:GetPivot().X - route.start.x) < 0.06
	end
	local function neutral()
		return state:GetAttribute("Mode") == "idle" and state:GetAttribute("AX") == 0 and state:GetAttribute("AZ") == 0
			and state:GetAttribute("BX") == 0 and state:GetAttribute("BZ") == 0
	end
	local function acceptContract()
		assert(state:GetAttribute("Phase") == "briefing" and state:GetAttribute("CustomerLine") == contract.introLine)
		tap(a, "E")
		if not solo then
			await(4, function() return state:GetAttribute("ReadyA") end, "first mover could not accept the contract")
			assert(state:GetAttribute("Phase") == "briefing", "both movers must accept their contract")
			tap(b, "E")
		end
		await(4, function() return state:GetAttribute("Phase") == "active" end, "keyboard acceptance did not start the contract")
	end
	first("D", true)
	second("D", "Right", true)
	task.wait(0.3)
	assert(math.abs(couch:GetPivot().X - route.start.x) < 0.02 and state:GetAttribute("Phase") == "briefing")
	first("D", false)
	second("D", "Right", false)
	acceptContract()
	first("D", true)
	await(4, function() return state:GetAttribute("Mode") == "hold" end, "one player could not hold the far end")
	assert(math.abs(couch:GetPivot().X - route.start.x) < 0.04, "single input translated the couch")
	for _ = 1, 3 do
		second("A", "Left", true)
		task.wait(0.35)
		if state:GetAttribute("AX") == 1 and state:GetAttribute("BX") == -1 then break end
		-- Studio opening a game viewport can briefly change focus and clear a held key.
		second("A", "Left", false)
		first("D", false)
		task.wait(0.16)
		first("D", true)
		task.wait(0.16)
	end
	assert(state:GetAttribute("Mode") == "hold" and math.abs(couch:GetPivot().X - route.start.x) < 0.05,
		string.format("opposed axial input failed: A=%s B=%s mode=%s", tostring(state:GetAttribute("AX")), tostring(state:GetAttribute("BX")), tostring(state:GetAttribute("Mode"))))
	second("A", "Left", false)
	second("W", "Up", true)
	await(4, function()
		local cf = couch:GetPivot()
		return state:GetAttribute("Mode") == "steer" and cf.X > route.start.x + 0.4 and cf.Z < -0.35 and cf.RightVector.Z < -0.09
	end, "different movement intents did not translate and rotate together")
	pipe:FireClient(a, "InspectGait")
	await(3, function() return gait[a] == true end, "the moving carrier's visible hip joint did not animate")
	first("D", false)
	second("W", "Up", false)
	await(4, neutral, "mixed movement intents did not release")
	tap(a, "R")
	if not solo then
		await(4, function() return state:GetAttribute("ResetVote") == 1 end, "shared round did not wait for the partner to reset")
		tap(b, "R")
	end
	await(4, atStart, "could not restart after mixed movement")
	acceptContract()
	first("D", true)
	second("D", "Right", true)
	await(9, function() return state:GetAttribute("Mode") == "blocked" and couch:GetPivot().X > 2.7 end, "joint movement did not reach the corner stop")
	assert(state:GetAttribute("Progress") == "첫 90도 코너" and state:GetAttribute("Durability") < 100 and state:GetAttribute("Durability") > 85)
	assert(state:GetAttribute("CustomerLine") == "아니!!! 조심하라고 했잖아요!", "exact first corner line was missing")
	local wall = couch:GetPivot().X
	first("W", true)
	second("W", "Up", true)
	await(5, function()
		return state:GetAttribute("Mode") == "slide" and couch:GetPivot().Z < -0.56
	end, "diagonal inputs against the wall did not preserve movement along it")
	assert(couch:GetPivot().X < wall + 0.06, "wall slide penetrated the side wall")
	first("D", false)
	first("W", false)
	second("D", "Right", false)
	second("W", "Up", false)
	await(4, neutral, "released input did not stop the pair")
	-- Return to the open part of the landing before checking a free, wall-independent pivot.
	first("S", true)
	second("S", "Down", true)
	await(4, function() return couch:GetPivot().Z > -0.13 end, "pair could not follow the wall back to the turning bay")
	first("S", false)
	second("S", "Down", false)
	await(4, neutral, "pair did not settle in the turning bay")
	local root = a.Character.HumanoidRootPart
	local planted = root.Position
	second("W", "Up", true)
	await(4, function()
		return math.abs(a.Character:GetAttribute("CarryYaw") or 0) > 0.18
			and math.abs(a.Character:GetAttribute("CarryForward") or 0) < 0.1
			and math.abs(a.Character:GetAttribute("CarryLateral") or 0) < 0.1
	end, "turn-in-place pose did not receive actual rotation with stationary feet")
	await(10, function() return couch:GetPivot().RightVector.Z < -0.99985 end, "one-end pivot did not line up the sofa")
	local slip = (root.Position - planted).Magnitude
	assert(slip < 0.06, string.format("the planted carrier slid %.3f studs during the free turn", slip))
	for slot = 1, 2 do
		local character = state["Carrier" .. slot].Value
		local gap = character.HumanoidRootPart.Position - couch["Grip " .. slot].Position
		assert(math.abs(Vector2.new(gap.X, gap.Z).Magnitude - (route.carry.carrierOffset - route.sofa.gripOffset)) < 0.06,
			"carrier lost their fixed relation to the handle")
	end
	first("W", true)
	await(12, function() return state:GetAttribute("Phase") == "returning" and state:GetAttribute("FreeWalk") == true end, "pair could not lower the sofa and regain independent movement")
	first("W", false)
	second("W", "Up", false)
	assert(not a.Character.HumanoidRootPart.Anchored, "delivery should release the real character")
	if solo then assert(not secondCarrier.Parent, "the solo test partner should leave after placement")
	else assert(not secondCarrier.HumanoidRootPart.Anchored, "delivery should release the other carrier") end
	assert(world["Delivered sofa collider"].CanCollide and math.abs(couch:GetPivot().Y + 0.55) < 0.01)
	assert(state:GetAttribute("ReceiptPayout") == 0, "placement alone should not settle the contract")
	tap(a, "E")
	assert(state:GetAttribute("Phase") == "returning", "delivery could be confirmed away from the customer")
	local function position(player) return player.Character.HumanoidRootPart.Position end
	local walkId = 0
	local function walk(player, key, axis, goal, sign, message)
		walkId += 1
		pipe:FireClient(player, "WalkTo", { id = walkId, key = key, axis = axis, goal = goal, sign = sign })
		await(9, function() return walks[player] and walks[player].id == walkId end, message)
		assert(walks[player].ok, string.format("%s at %s", message, tostring(walks[player].at)))
		task.wait(0.25)
	end
	task.wait(0.35)
	local bStart = position(b)
	walk(a, "S", "Z", -1.45, 1, "A could not walk independently back down the corridor")
	walk(a, "A", "X", -12.65, -1, "A could not reach the customer marker")
	await(3, function() return state:GetAttribute("AtCheckout") == 1 end, "the customer marker did not register A at " .. tostring(position(a)))
	if not solo then
		local stationary = position(b) - bStart
		assert(Vector2.new(stationary.X, stationary.Z).Magnitude < 0.55, "B drifted after settling: " .. tostring(stationary))
		tap(a, "E")
		assert(state:GetAttribute("Phase") == "returning", "the customer accepted confirmation while B was away")
		walk(b, "D", "X", 1.45, 1, "B could not step around the deposited sofa")
		walk(b, "S", "Z", -1.45, 1, "B could not walk independently through the corridor")
		walk(b, "A", "X", -12.65, -1, "B could not reach the customer marker")
		await(3, function() return state:GetAttribute("AtCheckout") == 2 end, "the customer marker did not register B at " .. tostring(position(b)))
	end
	tap(a, "E")
	await(4, function() return state:GetAttribute("Phase") == "settled" end, "customer did not confirm the returned movers")
	local durability = state:GetAttribute("ReceiptDurability")
	local expectedFee = math.floor(contract.baseFee * durability / 100 + 0.5)
	assert(state:GetAttribute("ReceiptPayout") == expectedFee and state:GetAttribute("ReceiptScore") > 0)
	assert(state:GetAttribute("ReceiptTime") > 0 and state:GetAttribute("ReceiptBumps") > 0)
	assert(couch:FindFirstChild("FreeShareTag"), "the ending did not reveal the sofa's price")
	pipe:FireClient(a, "InspectReceipt")
	if not solo then pipe:FireClient(b, "InspectReceipt") end
	await(5, function() return receipts[a] == true and (solo or receipts[b] == true) end, "the receipt, review, or drone line did not reach the clients")
	tap(a, "R")
	await(4, atStart, "restart did not restore the truck pose")
	assert(a.Character.HumanoidRootPart.Anchored, "restart did not reconnect the carrier")
	acceptContract()
	for _ = 1, 14 do
		local before = state:GetAttribute("Durability")
		first("S", true)
		second("S", "Down", true)
		await(5, function() return state:GetAttribute("Durability") < before end, "a fresh wall hit did not decrease durability")
		first("S", false)
		second("S", "Down", false)
		if state:GetAttribute("Phase") == "failed" then break end
		first("W", true)
		second("W", "Up", true)
		await(4, function() return couch:GetPivot().Z < 0.48 end, "could not back away and separate from the wall")
		first("W", false)
		second("W", "Up", false)
		await(4, neutral, "the sofa did not settle before the next collision")
	end
	assert(state:GetAttribute("Phase") == "failed" and state:GetAttribute("Durability") == 0, "zero durability should cancel delivery")
	assert(couch["Scuff 3"].Transparency == 0, "heavy damage did not appear on the sofa")
	tap(a, "R")
	await(4, atStart, "failed contract did not restart")
	assert(state:GetAttribute("Durability") == 100 and couch["Scuff 3"].Transparency == 1, "retry failed to restore durability and clear scuffs")
	acceptContract()
	local origin = couch:GetPivot().Position
	local push = ServerScriptService.Carry25Server.ApplyPlanarImpulse
	push:Fire(Vector2.new(0, -12), Vector2.new(origin.X + 3.83, origin.Z))
	await(4, function()
		local cf = couch:GetPivot()
		return cf.Z < origin.Z - 0.26 and cf.RightVector.Z < -0.075
	end, "server-side impulse did not translate and spin the couch")
	assert(math.abs(couch:GetPivot().Y - origin.Y) < 0.001, "planar impulse changed elevation")
end

local ok, message = pcall(exercise)
if ok then print("PASS " .. mode .. " moving and turning pose, set-down, free walking, customer confirmation, receipt, ending, damage, retry, planar impulse") else warn(message) end
StudioTestService:EndTest(if ok then "PASS" else tostring(message))
