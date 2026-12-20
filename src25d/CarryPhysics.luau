--!strict

local Contacts = require("./PlanarContacts")

export type Vector = { x: number, z: number }
export type Pose = { x: number, z: number, angle: number }
export type Level = {
	start: Pose,
	read sofa: { read halfLength: number, read halfDepth: number },
	read carry: { read carrierOffset: number, read carrierRadius: number },
	walls: { Contacts.Rect },
	goal: Contacts.Rect,
	goalAngle: number,
	finishCheck: ((Pose) -> boolean)?,
}
export type Mode = "idle" | "hold" | "move" | "turn" | "steer" | "slide" | "blocked" | "complete"
export type Impact = { wall: number, speed: number, sofa: boolean, fresh: boolean, x: number, z: number, pointX: number, pointZ: number }
export type Round = {
	pose: Pose, mode: Mode, anchor: number?, wall: number?, elapsed: number, bumps: number,
	drift: Contacts.Velocity, radius: number, started: boolean, impact: Impact?,
}

local Physics = {}
local ZERO = { x = 0, z = 0, spin = 0 }
local WALK_SPEED = 6.2
local STEP = 1 / 120
local MAX_FRAME = 0.12
local MASS = 3
local GOAL_ANGLE = math.cos(math.rad(9))
local DRIFT_DECAY = 5.5

local function finite(value: number): boolean
	return value == value and math.abs(value) < math.huge
end

local function bounded(velocity: Contacts.Velocity): Contacts.Velocity
	local speed = math.sqrt(velocity.x ^ 2 + velocity.z ^ 2)
	local scale = if speed > 8 then 8 / speed else 1
	return { x = velocity.x * scale, z = velocity.z * scale, spin = math.clamp(velocity.spin, -7, 7) }
end

local function surfaces(movers: { Contacts.Collider }?): { Contacts.Collider }?
	if not movers or #movers == 0 then return nil end
	local clean = {}
	for _, mover in movers do
		if finite(mover.x) and finite(mover.z) and finite(mover.halfX) and finite(mover.halfZ)
			and mover.halfX > 0 and mover.halfZ > 0 and finite(mover.vx) and finite(mover.vz) then
			local speed = math.sqrt(mover.vx ^ 2 + mover.vz ^ 2)
			local scale = if speed > 11 then 11 / speed else 1
			table.insert(clean, { x = mover.x, z = mover.z, halfX = mover.halfX, halfZ = mover.halfZ, vx = mover.vx * scale, vz = mover.vz * scale })
		end
	end
	return if #clean > 0 then clean else nil
end

function Physics.new(level: Level): Round
	return {
		pose = table.clone(level.start), radius = level.carry.carrierOffset, mode = "idle",
		elapsed = 0, bumps = 0, drift = ZERO, started = false,
	}
end

function Physics.carrier(pose: Pose, radius: number, slot: number): Vector
	local sign = if slot == 1 then -1 else 1
	return { x = pose.x + sign * math.cos(pose.angle) * radius, z = pose.z + sign * math.sin(pose.angle) * radius }
end

-- Impulse is mass * studs/s, applied in the same XZ plane as the contact solver.
-- An off-center application contributes angular momentum through r cross impulse.
function Physics.applyImpulse(round: Round, impulse: Vector, point: Vector?)
	if round.mode == "complete" or not finite(impulse.x) or not finite(impulse.z) then return end
	local spin = round.drift.spin
	if point and finite(point.x) and finite(point.z) then
		local rx, rz = point.x - round.pose.x, point.z - round.pose.z
		spin += (rx * impulse.z - rz * impulse.x) / (MASS * round.radius)
	end
	local x, z = round.drift.x + impulse.x / MASS, round.drift.z + impulse.z / MASS
	if not finite(x) or not finite(z) or not finite(spin) then return end
	round.drift = bounded({ x = x, z = z, spin = spin })
end

function Physics.applyForce(round: Round, force: Vector, dt: number, point: Vector?)
	if not finite(dt) or dt <= 0 then return end
	local interval = math.min(dt, MAX_FRAME)
	Physics.applyImpulse(round, { x = force.x * interval, z = force.z * interval }, point)
end

local function shape(pose: Pose, level: Level): Contacts.Body
	return {
		x = pose.x, z = pose.z, c = math.cos(pose.angle), s = math.sin(pose.angle),
		halfLength = level.sofa.halfLength, halfDepth = level.sofa.halfDepth,
		radius = level.carry.carrierOffset, footRadius = level.carry.carrierRadius,
	}
end

function Physics.blockingWall(level: Level, pose: Pose): number?
	return Contacts.overlap(shape(pose, level), level.walls)
end

local function wants(input: Vector): (number, number, number)
	local magnitude = math.sqrt(input.x ^ 2 + input.z ^ 2)
	if not finite(magnitude) or magnitude < 0.001 then return 0, 0, 0 end
	local scale = WALK_SPEED / math.max(1, magnitude)
	return input.x * scale, input.z * scale, 1
end

local function motor(pose: Pose, radius: number, ax: number, az: number, aw: number,
	bx: number, bz: number, bw: number, dt: number): Contacts.Velocity
	if aw + bw == 0 then return ZERO end
	local a = Physics.carrier(pose, radius, 1)
	local b = Physics.carrier(pose, radius, 2)
	local x1, z1, x2, z2 = a.x + ax * dt, a.z + az * dt, b.x + bx * dt, b.z + bz * dt
	local dx, dz = x2 - x1, z2 - z1
	local length = math.sqrt(dx ^ 2 + dz ^ 2)
	local correction = (length - 2 * radius) / (length * (aw + bw))
	-- Only the moving feet yield to the distance correction. A planted foot yields to environmental contacts instead.
	local x = (x1 + x2 + dx * correction * (aw - bw)) / 2
	local z = (z1 + z2 + dz * correction * (aw - bw)) / 2
	local angle = math.atan2(dz, dx) - pose.angle
	return { x = (x - pose.x) / dt, z = (z - pose.z) / dt, spin = math.atan2(math.sin(angle), math.cos(angle)) * radius / dt }
end

local function advance(pose: Pose, level: Level, velocity: Contacts.Velocity, dt: number): (Pose, number?)
	local dx, dz = velocity.x * dt, velocity.z * dt
	local da = velocity.spin * dt / level.carry.carrierOffset
	local function candidate(fraction: number): Pose
		return { x = pose.x + dx * fraction, z = pose.z + dz * fraction, angle = pose.angle + da * fraction }
	end
	local full = candidate(1)
	local wall = Physics.blockingWall(level, full)
	if not wall then return full, nil end
	-- A finite rotation can differ slightly from its linearized contact. Advance only as far as safe.
	local low, high, best = 0, 1, pose
	for _ = 1, 8 do
		local fraction = (low + high) / 2
		local test = candidate(fraction)
		if Physics.blockingWall(level, test) then high = fraction else low, best = fraction, test end
	end
	return best, wall
end

function Physics.inGoal(level: Level, pose: Pose): boolean
	if math.cos(pose.angle - level.goalAngle) < GOAL_ANGLE then return false end
	local goal, sofa = level.goal, level.sofa
	local c, s = math.abs(math.cos(pose.angle)), math.abs(math.sin(pose.angle))
	return math.abs(pose.x - goal.x) + sofa.halfLength * c + sofa.halfDepth * s <= goal.halfX
		and math.abs(pose.z - goal.z) + sofa.halfLength * s + sofa.halfDepth * c <= goal.halfZ
		and (level.finishCheck == nil or level.finishCheck(pose))
end

local function classify(distance: number, turn: number, driven: boolean, wall: number?): Mode
	local moving, rotating = distance > 0.002, turn > 0.0015
	if wall then return if moving or rotating then "slide" else "blocked" end
	if rotating then return if moving then "steer" else "turn" end
	if moving then return "move" end
	return if driven then "hold" else "idle"
end

function Physics.step(round: Round, level: Level, first: Vector, second: Vector, dt: number, movers: { Contacts.Collider }?)
	round.impact = nil
	if round.mode == "complete" or not finite(dt) or dt <= 0 then return end
	local ax, az, aw = wants(first)
	local bx, bz, bw = wants(second)
	local driven = aw + bw > 0
	local previousWall = round.wall
	local start = round.pose
	local moving = surfaces(movers)
	local elapsed, remaining = 0, math.min(dt, MAX_FRAME)
	local activeWall: number? = nil
	while remaining > 0.000001 do
		local h = math.min(remaining, STEP)
		local pose = round.pose
		local drive = motor(pose, round.radius, ax, az, aw, bx, bz, bw, h)
		local decay = math.exp(-DRIFT_DECAY * h)
		local drift = round.drift
		local carried = math.abs(drift.x) + math.abs(drift.z) + math.abs(drift.spin) > 0.002
		local total = if carried then { x = drive.x + drift.x * decay, z = drive.z + drift.z * decay, spin = drive.spin + drift.spin * decay } else drive
		if not driven and not carried and not moving then break end
		local rows = Contacts.gather(shape(pose, level), level.walls, moving, elapsed, h)
		local velocity, wall, impact = Contacts.project(total, rows, true)
		local previous = round.impact
		if impact and (not previous or (impact.fresh and not previous.fresh) or (impact.fresh == previous.fresh and impact.speed > previous.speed + 0.001)) then
			round.impact = { wall = impact.wall, speed = impact.speed, sofa = impact.sofa, fresh = impact.fresh,
				x = pose.x, z = pose.z, pointX = impact.pointX, pointZ = impact.pointZ }
		end
		if carried or moving then
			local motorOnly = Contacts.project(drive, rows, false)
			-- Store external momentum and moving-surface reaction without storing the motors' own wall reaction.
			round.drift = bounded({ x = velocity.x - motorOnly.x, z = velocity.z - motorOnly.z, spin = velocity.spin - motorOnly.spin })
		else
			round.drift = ZERO
		end
		local speed = math.sqrt(velocity.x ^ 2 + velocity.z ^ 2)
		local scale = 15 / math.max(15, speed, math.abs(velocity.spin))
		if scale < 1 then velocity = { x = velocity.x * scale, z = velocity.z * scale, spin = velocity.spin * scale } end
		local nextPose, clipped = advance(pose, level, velocity, h)
		activeWall = wall or clipped or activeWall
		round.pose = nextPose
		elapsed += h
		remaining -= h
		if Physics.inGoal(level, nextPose) then
			round.mode, round.anchor, round.wall, round.drift = "complete", nil, nil, ZERO
			round.elapsed += elapsed
			return
		end
	end
	local distance = math.sqrt((round.pose.x - start.x) ^ 2 + (round.pose.z - start.z) ^ 2)
	local turn = math.abs(round.pose.angle - start.angle)
	round.started = round.started or driven or distance > 0.002 or turn > 0.0015
	if round.started then round.elapsed += math.min(dt, MAX_FRAME) end
	round.wall = activeWall
	if activeWall and activeWall ~= previousWall then round.bumps += 1 end
	round.mode = classify(distance, turn, driven, activeWall)
	round.anchor = nil
	if aw ~= bw and not activeWall then
		local slot = if aw == 0 then 1 else 2
		local before, after = Physics.carrier(start, round.radius, slot), Physics.carrier(round.pose, round.radius, slot)
		if math.abs(before.x - after.x) + math.abs(before.z - after.z) < 0.004 then round.anchor = slot end
	end
end

return Physics
