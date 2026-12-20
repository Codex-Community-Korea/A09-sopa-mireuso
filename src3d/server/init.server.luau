--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("CarryShared")
local Motion = require(shared.CarryMotion)
local Route = require(shared.Route)
local Scene = require(script.Scene)
local CarryRig = require(script.CarryRig)

local scene = Scene.create()
local hull = scene.hull
local rig = CarryRig.new(hull, scene.grips)

local state = Instance.new("Folder")
state.Name = "DeliveryRound"
local controls = Instance.new("RemoteEvent")
controls.Name = "Controls"
controls.Parent = state

type Holder = { player: Player, root: BasePart, humanoid: Humanoid, groundedAt: number }
local held: { [number]: Holder? } = {}
local lastGripAt: { [Player]: number? } = {}
local complete = false
local partnered = false
local matchedHops, bumps = 0, 0
local hops = Motion.newHops()
local announcement, announcementUntil = "", 0
local lastBumpAt = -math.huge
local resetAt = -math.huge
local nextSpawn = 1

local function announce(text: string, now: number, duration: number)
	announcement, announcementUntil = text, now + duration
end

local function slotOf(player: Player): number?
	for slot = 1, 2 do
		local holder = held[slot]
		if holder and holder.player == player then return slot end
	end
	return nil
end

local function fallOff(slot: number)
	held[slot] = nil
	hops = Motion.newHops()
	rig.detach(slot)
end

local function assignSpawn(player: Player)
	player.RespawnLocation = scene.spawns[nextSpawn]
	nextSpawn = 3 - nextSpawn
	player.CharacterRemoving:Connect(function()
		local slot = slotOf(player)
		if slot then fallOff(slot) end
	end)
end

Players.PlayerAdded:Connect(assignSpawn)
for _, player in Players:GetPlayers() do assignSpawn(player) end
Players.PlayerRemoving:Connect(function(player)
	local slot = slotOf(player)
	if slot then fallOff(slot) end
	lastGripAt[player] = nil
end)

local function reset(now: number)
	resetAt = now
	fallOff(1)
	fallOff(2)
	rig.update()
	complete, partnered = false, false
	matchedHops, bumps = 0, 0
	lastBumpAt = -math.huge
	announcement, announcementUntil = "", 0
	hull.Anchored = true
	hull.CFrame = Scene.startFrame()
	hull.Anchored = false
	hull:SetNetworkOwner(nil)
	hull.AssemblyLinearVelocity, hull.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	for _, player in Players:GetPlayers() do
		local spawn = player.RespawnLocation
		local character = player.Character
		if spawn and character then
			character:PivotTo(spawn.CFrame + Vector3.new(0, 3.8, 0))
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			end
		end
	end
end

local function grip(player: Player, slot: number?, now: number)
	if complete or now - (lastGripAt[player] or -math.huge) < 0.25 then return end
	lastGripAt[player] = now
	if slot then
		fallOff(slot)
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return end
	local nearest: number? = nil
	local distance = 4.45
	for index = 1, 2 do
		local gap = (root.Position - scene.grips[index].WorldPosition).Magnitude
		if not held[index] and gap < distance then
			distance, nearest = gap, index
		end
	end
	if not nearest then return end
	rig.attach(nearest, root, humanoid)
	held[nearest] = { player = player, root = root, humanoid = humanoid, groundedAt = -math.huge }
	if held[1] and held[2] then
		partnered = true
		hops = Motion.newHops()
		announce("둘 다 잡았어요. 앞으로, 그리고 하나·둘·셋!", now, 2.25)
	end
end

controls.OnServerEvent:Connect(function(player, action)
	local now = os.clock()
	local slot = slotOf(player)
	if action == "Grip" then
		grip(player, slot, now)
	elseif action == "Restart" and now - resetAt > 2 and (slot or complete or (not held[1] and not held[2])) then
		reset(now)
	elseif action == "Hop" and slot and not complete then
		local holder = held[slot]
		if not holder or not (held[1] and held[2]) then return end
		if now - holder.groundedAt > 0.34 and holder.root.AssemblyLinearVelocity.Y < 15 then return end
		local accepted, synced = Motion.hop(hops, slot, now)
		if not accepted then return end
		rig.hop(slot, synced)
		if synced then
			matchedHops += 1
			announce("동시에 점프! 소파가 떴어요.", now, 1.65)
		else
			announce("앗, 내가 너무 빨랐나?", now, 0.95)
		end
	end
end)

local bumpsText = { "쿵! 손잡이 놓치지 마요!", "문턱도 이사 가는 줄 알았어요.", "괜찮아요, 고객님은 못 보셨어요." }
hull.Touched:Connect(function(obstacle)
	local now = os.clock()
	if complete or not held[1] or not held[2] or not obstacle:IsDescendantOf(scene.blockers) or now - lastBumpAt < 1.05 then return end
	lastBumpAt = now
	bumps += 1
	announce(bumpsText[(bumps - 1) % #bumpsText + 1], now, 1.4)
end)

local function publish(name: string, value: string | number | boolean | nil)
	if state:GetAttribute(name) ~= value then state:SetAttribute(name, value) end
end

local function updateStatus(now: number)
	local a, b = held[1], held[2]
	local x = hull.Position.X
	local stage = if x < Route.sillX - 4.0 then "트럭 하차" elseif x < Route.sillX + 4.8 then "첫 번째 점프"
		elseif x < Route.ramp.x - 1 then "상자와 팔레트" elseif x < Route.livingX + 1.5 then "오르막 경사로" else "고객의 거실"
	local hint: string
	if complete then
		hint = "배송 완료! R로 트럭에서 다시 시작하세요."
	elseif not a or not b then
		hint = if a or b then "동료가 반대쪽 손잡이를 잡을 때까지 기다려요." else "각자 다른 손잡이에 다가가 E를 눌러요."
	elseif stage == "고객의 거실" then
		hint = "러그 방향으로 소파를 맞추고 두 사람 모두 E를 눌러 내려놓아요."
	elseif stage == "첫 번째 점프" then
		hint = "서로 셋을 센 뒤 앞으로 가면서 Space를 같이 눌러요."
	elseif stage == "오르막 경사로" then
		hint = "경사로에서 멈추면 소파가 미끄러져요. 함께 올라가요."
	elseif stage == "상자와 팔레트" then
		hint = "엇갈린 상자 사이로 돌리거나, 박자를 맞춰 낮은 팔레트를 넘어요."
	else
		hint = "한 사람이 너무 앞서면 동료가 끌려와요. 같이 걸어요."
	end
	publish("Stage", stage)
	publish("Hint", hint)
	publish("Callout", if now < announcementUntil and not complete then announcement else "")
	publish("A", if a then a.player.UserId else nil)
	publish("B", if b then b.player.UserId else nil)
	publish("MatchedHops", matchedHops)
	publish("Bumps", bumps)
	publish("Complete", complete)
	for slot = 1, 2 do
		scene.handles[slot].Material = if held[slot] then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

local function updateGrounded(holder: Holder, now: number): boolean
	local character = holder.player.Character
	if not character or holder.root.Parent ~= character or holder.humanoid.Health <= 0 then return false end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { character, scene.sofa }
	ray.RespectCanCollide = true
	local reach = math.max(3.5, holder.humanoid.HipHeight + holder.root.Size.Y * 0.5 + 0.65)
	if workspace:Raycast(holder.root.Position, Vector3.new(0, -reach, 0), ray) then holder.groundedAt = now end
	return true
end

updateStatus(os.clock())
state.Parent = ReplicatedStorage
local heartbeat = 0
RunService.Heartbeat:Connect(function(dt)
	heartbeat += dt
	if heartbeat < 1 / 30 then return end
	heartbeat = 0
	local now = os.clock()
	for slot = 1, 2 do
		local holder = held[slot]
		if holder and not updateGrounded(holder, now) then fallOff(slot) end
	end
	rig.update()
	local position = hull.Position
	if position.X ~= position.X or position.Y ~= position.Y or position.Z ~= position.Z
		or position.Y < -6 or math.abs(position.Z) > 38 or position.X < -48 or position.X > 52 then
		reset(now)
	elseif not complete and partnered and not held[1] and not held[2]
		and hull.AssemblyLinearVelocity.Magnitude < 1.1 and hull.AssemblyAngularVelocity.Magnitude < 0.65 then
		local direction = hull.CFrame.RightVector
		local yaw = math.atan2(-direction.Z, direction.X)
		if Motion.delivered(position.X, position.Y, position.Z, yaw, hull.CFrame.UpVector.Y, Route.goal) then
			complete = true
			hull.Anchored = true
			scene.rug.Color = Color3.fromRGB(66, 196, 118)
		end
	end
	if not complete and scene.rug.Color.G > 0.68 then scene.rug.Color = Color3.fromRGB(32, 158, 130) end
	updateStatus(now)
end)
