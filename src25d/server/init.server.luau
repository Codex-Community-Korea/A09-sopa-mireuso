--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("Carry25Rules")
local Physics = require(shared.CarryPhysics)
local Route = require(shared.Route)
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
local solo = false
local proxy: Model? = nil
local round = Physics.new(Route)
local lastPose: Physics.Pose? = nil
local lastWall: number? = nil
local lastComplete = false
local INPUT_TIMEOUT = 0.65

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
	if round.mode == "complete" then return end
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
	round = Physics.new(Route)
	reconcile()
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
		if solo or round.mode == "complete" then
			reset()
		else
			votes[slot] = now + 5
			if (votes[3 - slot] or 0) > now then reset() end
		end
	elseif action == "Move" and round.mode ~= "complete" then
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
	if typeof(impulse) ~= "Vector2" then return end
	local point = if typeof(worldPoint) == "Vector2" then { x = worldPoint.X, z = worldPoint.Y } else nil
	Physics.applyImpulse(round, { x = impulse.X, z = impulse.Y }, point)
end)
push.Parent = script

local function current(slot: number, now: number): Physics.Vector
	local sample = samples[slot]
	return if now - sample.at <= INPUT_TIMEOUT then sample.value else ZERO
end

scene.render(round.pose.x, round.pose.z, round.pose.angle, nil, false)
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
	if ready then Physics.step(round, Route, first, second, frameTime) end
	local pose = round.pose
	local complete = round.mode == "complete"
	if lastPose ~= pose or lastWall ~= round.wall or lastComplete ~= complete then
		scene.render(pose.x, pose.z, pose.angle, round.wall, complete)
		lastPose, lastWall, lastComplete = pose, round.wall, complete
	end
	for slot = 1, 2 do
		local actor = actors[slot]
		if actor then actor.place(pose.x, pose.z, pose.angle, frameTime) end
	end
	if complete and (actors[1] or actors[2]) then
		dropActor(1)
		dropActor(2)
		clearControls()
	end
	set("Mode", if ready or complete then round.mode else "waiting")
	set("Anchor", round.anchor or 0)
	set("Elapsed", math.floor(round.elapsed * 10) / 10)
	set("Bumps", round.bumps)
	set("AX", first.x)
	set("AZ", first.z)
	set("BX", second.x)
	set("BZ", second.z)
	local voteA, voteB = (votes[1] or 0) > now, (votes[2] or 0) > now
	set("ResetVote", if voteA then 1 elseif voteB then 2 else 0)
end)
