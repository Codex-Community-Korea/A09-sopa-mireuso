--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("Carry25Rules")
local Physics = require(shared.CarryPhysics)
local Route = require(shared.Route)
local Contract = require(shared.Contract)
local Scene = require(script.Scene)
local Actors = require(script.Actors)
local storyModule = script:FindFirstChild("StoryCourse")
local finalModule = script:FindFirstChild("FinalModes")
local modes: any = nil

local state = Instance.new("Folder")
state.Name = "TopdownRound"
local controls = Instance.new("RemoteEvent")
controls.Name, controls.Parent = "Controls", state
local effects = Instance.new("RemoteEvent")
effects.Name, effects.Parent = "Effects", state
local scene = Scene.create(storyModule ~= nil)
local story = if storyModule and storyModule:IsA("ModuleScript") then require(storyModule).create(scene, Route, Physics,
	function(key: string, position: Vector3) effects:FireAllClients("Cue", key, position) end, finalModule ~= nil) else nil
local ending = if finalModule and story then require(finalModule.Ending).create(scene, story, Route, effects) else nil
local level: Physics.Level = if story then story.level else Route
local models: { ObjectValue } = {}
for slot = 1, 2 do
	local object = Instance.new("ObjectValue")
	object.Name, object.Parent = "Carrier" .. slot, state
	models[slot] = object
end

local ZERO: Physics.Vector = { x = 0, z = 0 }
local slots: { [number]: Player? } = {}
local waiting: { Player } = {}
local actors: { [number]: Actors.Carrier? } = {}
local samples = { { value = ZERO, at = 0 }, { value = ZERO, at = 0 } }
local votes: { [number]: number? } = {}
local accepted: { [number]: boolean? } = {}
local solo = false
local proxy: Model? = nil
local round = Physics.new(level)
local contract = Contract.new()
local random = Random.new()
local placementAt: number? = nil
local freeWalk = false
local lastPose: Physics.Pose? = nil
local lastWall: number? = nil
local lastLowering = -1
local lastElevation = 0
local elevation = 0
local stageClock = 0
local galleryVisited: { [Player]: boolean } = {}
local returningModels: { [Player]: Model } = {}
local INPUT_TIMEOUT = 0.65
local SET_DOWN_TIME = 0.46
local RELEASE_CLEARANCE = 0.54
local testDrive = if RunService:IsStudio() then script:FindFirstChild("StoryTestDrive") else nil
local testSamples: { Physics.Vector }? = nil
if testDrive and testDrive:IsA("BindableEvent") then
	testDrive.Event:Connect(function(first, second)
		testSamples = if first and second then { first, second } else nil
	end)
end

local function set(name: string, value: string | number | boolean)
	if state:GetAttribute(name) ~= value then state:SetAttribute(name, value) end
end

local function clearControls()
	testSamples = nil
	for _, sample in samples do sample.value, sample.at = ZERO, 0 end
	table.clear(votes)
end

local function slotOf(player: Player): number?
	if slots[1] == player then return 1 end
	if slots[2] == player then return 2 end
	return nil
end

local function dropActor(slot: number)
	local actor = actors[slot]
	if actor then actor.release() end
	actors[slot] = nil
	models[slot].Value = nil
end

local function clearProxy()
	if not proxy then return end
	for slot = 1, 2 do
		if models[slot].Value == proxy then dropActor(slot) end
	end
	proxy:Destroy()
	proxy = nil
end

local function updateRoster()
	local nextSolo = RunService:IsStudio() and (slots[1] == nil) ~= (slots[2] == nil)
	if solo ~= nextSolo then clearProxy() end
	solo = nextSolo
	set("Solo", solo)
	for slot = 1, 2 do
		local player = slots[slot]
		set("Seat" .. slot, if player then player.UserId else 0)
	end
	if contract.phase == "briefing" then table.clear(accepted) end
	clearControls()
	if modes then modes.roster() end
end

local function join(player: Player)
	for slot = 1, 2 do
		if not slots[slot] then
			slots[slot] = player
			updateRoster()
			return
		end
	end
	table.insert(waiting, player)
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	galleryVisited[player], returningModels[player] = nil, nil
	local queued = table.find(waiting, player)
	if queued then table.remove(waiting, queued) end
	local slot = slotOf(player)
	if slot then
		dropActor(slot)
		slots[slot] = if #waiting > 0 then table.remove(waiting, 1) else nil
		updateRoster()
	end
end)
for _, player in Players:GetPlayers() do join(player) end

local function reconcile()
	local attempt = modes and modes.attempt()
	if modes and not attempt and not modes.storyPlaying() then return end
	if not attempt and (contract.phase == "returning" or contract.phase == "settled") then return end
	local container = if attempt then attempt.world else scene.world
	local grips = if attempt then attempt.grips else scene.grips
	local offset = if attempt then attempt.level.carry.carrierOffset else Route.carry.carrierOffset
	local source = slots[1] or slots[2]
	if solo and not proxy and source and source.Character and source.Character:FindFirstChild("Head") then
		proxy = Actors.partner(source.Character, container)
	end
	for slot = 1, 2 do
		local owner = slots[slot]
		local model = if owner then owner.Character else proxy
		local actor = actors[slot]
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if actor and (actor.root.Parent ~= model or not humanoid or humanoid.Health <= 0) then
			dropActor(slot)
			clearControls()
		end
		if model and not actors[slot] then
			local mounted = Actors.mount(model, slot, grips[slot], Scene.colors[slot], offset, finalModule ~= nil)
			if mounted then actors[slot], models[slot].Value = mounted, model end
		end
	end
end

local function reset(switching: boolean?)
	clearControls()
	table.clear(accepted)
	round = Physics.new(level)
	contract = Contract.new()
	placementAt, freeWalk = nil, false
	stageClock, elevation = 0, 0
	table.clear(galleryVisited)
	table.clear(returningModels)
	if story then
		story.gimmicks.reset()
		story.setReturn(false)
	end
	scene.damage(0)
	scene.reveal(false)
	if ending then ending.reveal(false); ending.receipt(nil) end
	scene.checkout(false)
	if not switching then reconcile() end
	effects:FireAllClients("Reset")
end

if finalModule and finalModule:IsA("ModuleScript") then
	modes = require(finalModule).create(state, slots, function() return solo end, function()
		dropActor(1)
		dropActor(2)
		clearProxy()
		reset(true)
	end, Physics)
end

local function atCheckout(player: Player?): boolean
	if story and (not player or not galleryVisited[player]) then return false end
	local character = if player then player.Character else nil
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return false end
	local position, spot = root.Position, Route.checkout
	return math.abs(position.X - spot.x) <= spot.halfX and math.abs(position.Z - spot.z) <= spot.halfZ
		and math.abs(position.Y - spot.y) <= spot.heightTolerance
end

local function returned(): (number, number)
	local required = if solo then 1 else 2
	if not freeWalk or contract.phase ~= "returning" then return 0, required end
	return (if atCheckout(slots[1]) then 1 else 0) + (if atCheckout(slots[2]) then 1 else 0), required
end

local function axis(value: unknown): number?
	if value == -1 then return -1 end
	if value == 0 then return 0 end
	if value == 1 then return 1 end
	return nil
end

controls.OnServerEvent:Connect(function(player, action, x, z, partnerX, partnerZ)
	local slot = slotOf(player)
	if not slot then return end
	local now = os.clock()
	local isChallenge = modes and modes.mode == "challenge" and modes.screen == "play"
	if modes and not isChallenge and not modes.storyPlaying() then return end
	if isChallenge and action ~= "Move" then return end
	if action == "Restart" then
		if solo or contract.phase == "settled" or contract.phase == "failed" or contract.phase == "briefing" then
			reset()
		else
			votes[slot] = now + 5
			if (votes[3 - slot] or 0) > now then reset() end
		end
	elseif action == "Accept" and contract.phase == "briefing" then
		accepted[slot] = true
	elseif action == "Confirm" and contract.phase == "returning" and freeWalk and atCheckout(player) then
		local count, required = returned()
		if count == required then
			Contract.confirm(contract, now)
			if ending then ending.receipt(contract.receipt) end
			scene.checkout(false)
		end
	elseif action == "Move" and (isChallenge or contract.phase == "active") then
		local dx, dz = axis(x), axis(z)
		if dx == nil or dz == nil then return end
		samples[slot].value, samples[slot].at = { x = dx, z = dz }, now
		if solo then
			local bx, bz = axis(partnerX), axis(partnerZ)
			if bx ~= nil and bz ~= nil then samples[3 - slot].value, samples[3 - slot].at = { x = bx, z = bz }, now end
		end
	end
end)

local push = Instance.new("BindableEvent")
push.Name = "ApplyPlanarImpulse"
push.Event:Connect(function(impulse, worldPoint)
	if modes and not modes.storyPlaying() then return end
	if typeof(impulse) ~= "Vector2" or contract.phase ~= "active" then return end
	local point = if typeof(worldPoint) == "Vector2" then { x = worldPoint.X, z = worldPoint.Y } else nil
	Physics.applyImpulse(round, { x = impulse.X, z = impulse.Y }, point)
end)
push.Parent = script

local function current(slot: number, now: number): Physics.Vector
	local override = testSamples
	if override then return override[slot] end
	local sample = samples[slot]
	return if now - sample.at <= INPUT_TIMEOUT then sample.value else ZERO
end

scene.render(round.pose.x, round.pose.z, round.pose.angle, nil, 0, 0)
set("Phase", "briefing")
set("Durability", 100)
set("Story", story ~= nil)
set("CustomerLine", Contract.introLine)
state.Parent = ReplicatedStorage

local pending = 0
local function observeImpact(hit: Physics.Impact, id: number, risk: number, position: Vector3, now: number, source: string?)
	local corner = hit.x >= Route.corner.nearX and hit.z >= Route.corner.upperZ and hit.z <= Route.corner.lowerZ
		and hit.x <= Route.turnMarker.x + 7
	local loss = Contract.observe(contract, { wall = id, speed = hit.speed, sofa = hit.sofa, fresh = hit.fresh },
		now, if corner then Route.corner.impactRisk else risk, corner, random:NextNumber())
	if loss > 0 then
		scene.damage(contract.damage / 10)
		local intensity = math.clamp(hit.speed / 10 * math.sqrt(risk), 0.12, 1)
		effects:FireAllClients("Impact", position, intensity, Contract.durability(contract), loss, source)
	end
end

RunService.Heartbeat:Connect(function(dt)
	pending += dt
	if pending < 1 / 40 then return end
	local frameTime = pending
	pending = 0
	reconcile()
	local now = os.clock()
	local ready = actors[1] ~= nil and actors[2] ~= nil
	local first, second = current(1, now), current(2, now)
	if modes and not modes.storyPlaying() then
		local attempt = modes.attempt()
		if attempt then
			modes.update(ready, first, second, frameTime)
			local pose = attempt.round.pose
			for _, actor in actors do actor.place(pose.x, pose.z, pose.angle, frameTime, 0, 0, 0, false) end
			set("Elapsed", math.floor(attempt.elapsed * 10) / 10)
			set("Mode", if ready then attempt.round.mode else "waiting")
		end
		set("Phase", if attempt and modes.screen == "play" and ready then "active" else "menu")
		set("FreeWalk", false)
		set("WindStrength", 0)
		set("LiftMoving", false)
		set("CustomerLine", "")
		return
	end
	local riding = false
	if ready and contract.phase == "briefing" and (if solo then accepted[1] or accepted[2] else accepted[1] and accepted[2]) then
		Contract.accept(contract, now)
	end
	if ready and contract.phase == "active" then
		local movers, drop
		if story then
			local stepTime = math.min(frameTime, 0.12)
			stageClock += stepTime
			movers, riding, elevation, drop = story.gimmicks.step(round, stageClock, stepTime, true)
		end
		if not riding then
			Physics.step(round, level, first, second, frameTime, movers)
			if drop then
				observeImpact(drop, drop.wall, drop.risk, Vector3.new(drop.x, 1.05, drop.z), now, "Drop")
			end
			local hit = round.impact
			if hit then
				local id, risk, source = hit.wall, 1, nil
				if story then id, risk, source = story.gimmicks.contact(hit.wall) end
				observeImpact(hit, id, risk, Vector3.new(hit.pointX, 1.05 + elevation, hit.pointZ), now, source)
			end
		end
		if round.mode == "complete" and contract.phase == "active" then
			Contract.place(contract, round.bumps)
			placementAt = now
			clearControls()
		end
	elseif story and contract.phase == "briefing" then
		story.gimmicks.step(round, 0, math.min(frameTime, 0.12), false)
	elseif story and contract.phase == "returning" then
		local stepTime = math.min(frameTime, 0.12)
		stageClock += stepTime
		story.gimmicks.step(round, stageClock, stepTime, false)
	end
	local pose = round.pose
	local placement = placementAt
	local progress = if placement then math.clamp((now - placement) / SET_DOWN_TIME, 0, 1) else 0
	local lowering = progress * progress * (3 - 2 * progress)
	if lastPose ~= pose or lastWall ~= round.wall or lastLowering ~= lowering or lastElevation ~= elevation then
		scene.render(pose.x, pose.z, pose.angle, round.wall, lowering, elevation)
		lastPose, lastWall, lastLowering, lastElevation = pose, round.wall, lowering, elevation
	end
	for slot = 1, 2 do
		local actor = actors[slot]
		if actor then
			-- Step clear of the newly solid couch before handing control back to the humanoid.
			actor.place(pose.x, pose.z, pose.angle, frameTime, lowering, if progress >= 1 then RELEASE_CLEARANCE else 0, elevation, riding)
		end
	end
	if placement and progress >= 1 and not freeWalk then
		Contract.finishPlacement(contract, now)
		scene.reveal(true)
		if ending then ending.reveal(true) end
		if story then story.setReturn(true) end
		for slot, player in slots do
			if player and player.Character then returningModels[player] = player.Character end
		end
		dropActor(1)
		dropActor(2)
		clearProxy()
		clearControls()
		freeWalk = true
		scene.checkout(true)
	end
	if story and freeWalk and contract.phase == "returning" then
		for slot, player in slots do
			local character = player and player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if player and character and root and root:IsA("BasePart") then
				if returningModels[player] ~= character or root.Position.Y < -6 then
					returningModels[player] = character
					character:PivotTo(CFrame.new(story.recover(slot)))
					root.AssemblyLinearVelocity = Vector3.zero
				elseif story.visitedGallery(root.Position) then
					galleryVisited[player] = true
				end
			end
		end
	end
	local count, required = returned()
	local receipt = contract.receipt
	set("AtCheckout", count)
	set("CheckoutRequired", required)
	set("FreeWalk", freeWalk)
	set("ReceiptTime", if receipt then receipt.elapsed else 0)
	set("ReceiptDurability", if receipt then receipt.durability else 0)
	set("ReceiptSofa", if receipt then receipt.sofaType else Contract.sofaType)
	set("ReceiptBumps", if receipt then receipt.bumps else 0)
	set("ReceiptPayout", if receipt then receipt.payout else 0)
	set("ReceiptScore", if receipt then receipt.score else 0)
	set("ReceiptReview", if receipt then receipt.review else "")
	set("Phase", contract.phase)
	set("Mode", if contract.phase == "failed" then "failed" elseif contract.phase == "settled" then "settled"
		elseif contract.phase == "returning" then (if freeWalk then "returning" else "lowering") elseif ready then round.mode else "waiting")
	local area, areaTitle
	if story then
		local stage, title, hint, view = story.area(pose)
		area, areaTitle = stage, title
		local liftStage, windStrength = story.gimmicks.status()
		set("Area", stage)
		set("AreaHint", hint)
		set("ViewWidth", view)
		set("LiftMoving", liftStage == "crossing" and contract.phase == "active")
		set("WindStrength", if contract.phase == "active" then windStrength else 0)
		for hazard, clear in story.gimmicks.windows() do set(hazard .. "Clear", clear) end
	end
	set("Progress", if contract.phase == "briefing" then "계약 확인" elseif contract.phase == "settled" then "계약 종료"
		elseif contract.phase == "returning" then (if freeWalk then "고객에게 복귀" else "소파 배치")
		elseif contract.phase == "failed" then "계약 취소" elseif area and area ~= "Tutorial" then areaTitle
		elseif pose.z < -6.8 then (if story then "동네 골목 입구" else "거실까지 이동")
		elseif pose.x >= Route.corner.nearX then "첫 90도 코너" else "트럭 하차 구역")
	set("ReadyA", accepted[1] == true)
	set("ReadyB", accepted[2] == true)
	set("Durability", Contract.durability(contract))
	set("DamageDelta", if now - contract.lastDamageAt < 1.8 then contract.lastGain / 10 else 0)
	set("CustomerLine", if contract.phase == "briefing" then Contract.introLine
		elseif contract.phase == "active" and now < contract.cornerUntil then Contract.cornerLine
		elseif not finalModule and contract.phase == "returning" and freeWalk and placement and now - placement < 8 then Contract.revealLine else "")
	set("Anchor", round.anchor or 0)
	set("Elapsed", math.floor(Contract.elapsed(contract, now) * 10) / 10)
	set("Bumps", round.bumps)
	set("AX", first.x)
	set("AZ", first.z)
	set("BX", second.x)
	set("BZ", second.z)
	local voteA, voteB = (votes[1] or 0) > now, (votes[2] or 0) > now
	set("ResetVote", if voteA then 1 elseif voteB then 2 else 0)
end)
