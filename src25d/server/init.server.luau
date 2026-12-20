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
local scene = Scene.create()

local state = Instance.new("Folder")
state.Name = "TopdownRound"
local controls = Instance.new("RemoteEvent")
controls.Name, controls.Parent = "Controls", state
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
local round = Physics.new(Route)
local contract = Contract.new()
local random = Random.new()
local placementAt: number? = nil
local freeWalk = false
local lastPose: Physics.Pose? = nil
local lastWall: number? = nil
local lastLowering = -1
local INPUT_TIMEOUT = 0.65
local SET_DOWN_TIME = 0.46
local RELEASE_CLEARANCE = 0.54

local function set(name: string, value: string | number | boolean)
	if state:GetAttribute(name) ~= value then state:SetAttribute(name, value) end
end

local function clearControls()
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
	if contract.phase == "returning" or contract.phase == "settled" then return end
	local source = slots[1] or slots[2]
	if solo and not proxy and source and source.Character and source.Character:FindFirstChild("Head") then
		proxy = Actors.partner(source.Character, scene.world)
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
			local mounted = Actors.mount(model, slot, scene.grips[slot], Scene.colors[slot], Route.carry.carrierOffset)
			if mounted then actors[slot], models[slot].Value = mounted, model end
		end
	end
end

local function reset()
	clearControls()
	table.clear(accepted)
	round = Physics.new(Route)
	contract = Contract.new()
	placementAt, freeWalk = nil, false
	scene.damage(0)
	scene.reveal(false)
	scene.checkout(false)
	reconcile()
end

local function atCheckout(player: Player?): boolean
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
			scene.reveal(true)
			scene.checkout(false)
		end
	elseif action == "Move" and contract.phase == "active" then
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
	if typeof(impulse) ~= "Vector2" or contract.phase ~= "active" then return end
	local point = if typeof(worldPoint) == "Vector2" then { x = worldPoint.X, z = worldPoint.Y } else nil
	Physics.applyImpulse(round, { x = impulse.X, z = impulse.Y }, point)
end)
push.Parent = script

local function current(slot: number, now: number): Physics.Vector
	local sample = samples[slot]
	return if now - sample.at <= INPUT_TIMEOUT then sample.value else ZERO
end

scene.render(round.pose.x, round.pose.z, round.pose.angle, nil, 0)
set("Phase", "briefing")
set("Damage", 0)
set("DamageLimit", Contract.limit / 10)
set("CustomerLine", Contract.introLine)
state.Parent = ReplicatedStorage

local pending = 0
RunService.Heartbeat:Connect(function(dt)
	pending += dt
	if pending < 1 / 40 then return end
	local frameTime = pending
	pending = 0
	reconcile()
	local now = os.clock()
	local ready = actors[1] ~= nil and actors[2] ~= nil
	local first, second = current(1, now), current(2, now)
	if ready and contract.phase == "briefing" and (if solo then accepted[1] or accepted[2] else accepted[1] and accepted[2]) then
		Contract.accept(contract, now)
	end
	if ready and contract.phase == "active" then
		Physics.step(round, Route, first, second, frameTime)
		local hit = round.impact
		if hit then
			local corner = hit.x >= Route.corner.nearX and hit.z >= Route.corner.upperZ and hit.z <= Route.corner.lowerZ
			local risk = if hit.wall > #Route.walls then 1.32 elseif corner then Route.corner.impactRisk else 1
			local before = contract.damage
			Contract.observe(contract, hit, now, risk, corner, random:NextNumber())
			if contract.damage ~= before then scene.damage(contract.damage / 10) end
		end
		if round.mode == "complete" and contract.phase == "active" then
			Contract.place(contract, round.bumps)
			placementAt = now
			clearControls()
		end
	end
	local pose = round.pose
	local placement = placementAt
	local progress = if placement then math.clamp((now - placement) / SET_DOWN_TIME, 0, 1) else 0
	local lowering = progress * progress * (3 - 2 * progress)
	if lastPose ~= pose or lastWall ~= round.wall or lastLowering ~= lowering then
		scene.render(pose.x, pose.z, pose.angle, round.wall, lowering)
		lastPose, lastWall, lastLowering = pose, round.wall, lowering
	end
	for slot = 1, 2 do
		local actor = actors[slot]
		if actor then
			-- Step clear of the newly solid couch before handing control back to the humanoid.
			actor.place(pose.x, pose.z, pose.angle, frameTime, lowering, if progress >= 1 then RELEASE_CLEARANCE else 0)
		end
	end
	if placement and progress >= 1 and not freeWalk then
		dropActor(1)
		dropActor(2)
		clearProxy()
		clearControls()
		freeWalk = true
		scene.checkout(true)
	end
	local count, required = returned()
	local receipt = contract.receipt
	set("AtCheckout", count)
	set("CheckoutRequired", required)
	set("FreeWalk", freeWalk)
	set("ReceiptTime", if receipt then receipt.elapsed else 0)
	set("ReceiptDamage", if receipt then receipt.damage / 10 else 0)
	set("ReceiptBumps", if receipt then receipt.bumps else 0)
	set("ReceiptPayout", if receipt then receipt.payout else 0)
	set("ReceiptScore", if receipt then receipt.score else 0)
	set("ReceiptReview", if receipt then receipt.review else "")
	set("Phase", contract.phase)
	set("Mode", if contract.phase == "failed" then "failed" elseif contract.phase == "settled" then "settled"
		elseif contract.phase == "returning" then (if freeWalk then "returning" else "lowering") elseif ready then round.mode else "waiting")
	set("Progress", if contract.phase == "briefing" then "계약 확인" elseif contract.phase == "settled" then "계약 종료"
		elseif contract.phase == "returning" then (if freeWalk then "고객에게 복귀" else "소파 배치")
		elseif contract.phase == "failed" then "계약 취소" elseif pose.z < -6.8 then "거실까지 이동"
		elseif pose.x >= Route.corner.nearX then "첫 90도 코너" else "트럭 하차 구역")
	set("ReadyA", accepted[1] == true)
	set("ReadyB", accepted[2] == true)
	set("Damage", contract.damage / 10)
	set("DamageDelta", if now - contract.lastDamageAt < 1.8 then contract.lastGain / 10 else 0)
	set("CustomerLine", if contract.phase == "briefing" then Contract.introLine
		elseif contract.phase == "active" and now < contract.cornerUntil then Contract.cornerLine else "")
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
