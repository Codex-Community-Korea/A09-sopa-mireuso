--!strict

export type Vector = { x: number, z: number }
export type Pose = { x: number, z: number, angle: number }
type Rect = { x: number, z: number, halfX: number, halfZ: number }
type Sofa = { halfLength: number, halfDepth: number, gripOffset: number }
export type Level = { start: Pose, sofa: Sofa, goal: Rect, goalAngle: number, walls: { Rect } }
export type CarryRules = { carrierOffset: number, carrierRadius: number, opposedPivot: boolean }
export type Mode = "idle" | "mismatch" | "move" | "turn" | "hold" | "blocked" | "complete"
export type Round = {
	pose: Pose,
	mode: Mode,
	anchor: number?,
	wall: number?,
	started: boolean,
	elapsed: number,
	bumps: number,
	lastImpact: number?,
}

local Simulation = {}
local SPEED = 5.4
local TURN_SPEED = math.rad(112)
local MAX_SUBSTEP = 1 / 120
local MAX_FRAME = 0.1
local GOAL_ANGLE_TOLERANCE = math.cos(math.rad(9))

function Simulation.new(level: Level): Round
	return {
		pose = table.clone(level.start),
		mode = "idle",
		started = false,
		elapsed = 0,
		bumps = 0,
	}
end

function Simulation.grip(pose: Pose, sofa: Sofa, endIndex: number): Vector
	local offset = if endIndex == 1 then -sofa.gripOffset else sofa.gripOffset
	return { x = pose.x + math.cos(pose.angle) * offset, z = pose.z + math.sin(pose.angle) * offset }
end

-- Separating axes are the two world axes and the sofa's length and depth axes.
function Simulation.blockingWall(level: Level, pose: Pose, carry: CarryRules?): number?
	local length, depth = level.sofa.halfLength, level.sofa.halfDepth
	local c, s = math.cos(pose.angle), math.sin(pose.angle)
	local ac, as = math.abs(c), math.abs(s)
	local extentX = length * ac + depth * as
	local extentZ = length * as + depth * ac
	for index, wall in level.walls do
		local dx, dz = wall.x - pose.x, wall.z - pose.z
		if math.abs(dx) < extentX + wall.halfX and math.abs(dz) < extentZ + wall.halfZ
			and math.abs(dx * c + dz * s) < length + wall.halfX * ac + wall.halfZ * as
			and math.abs(-dx * s + dz * c) < depth + wall.halfX * as + wall.halfZ * ac then
			return index
		end
		if carry then
			for _, side in { -1, 1 } do
				local gapX = math.max(0, math.abs(dx - c * carry.carrierOffset * side) - wall.halfX)
				local gapZ = math.max(0, math.abs(dz - s * carry.carrierOffset * side) - wall.halfZ)
				if gapX * gapX + gapZ * gapZ < carry.carrierRadius * carry.carrierRadius then return index end
			end
		end
	end
	return nil
end

function Simulation.inGoal(level: Level, pose: Pose): boolean
	if math.cos(pose.angle - level.goalAngle) < GOAL_ANGLE_TOLERANCE then
		return false
	end
	local c, s = math.abs(math.cos(pose.angle)), math.abs(math.sin(pose.angle))
	local goal, sofa = level.goal, level.sofa
	return math.abs(pose.x - goal.x) + sofa.halfLength * c + sofa.halfDepth * s <= goal.halfX
		and math.abs(pose.z - goal.z) + sofa.halfLength * s + sofa.halfDepth * c <= goal.halfZ
end

function Simulation.step(round: Round, level: Level, first: Vector, second: Vector, dt: number, carry: CarryRules?)
	if round.mode == "complete" or dt <= 0 then
		return
	end
	local firstActive = first.x ~= 0 or first.z ~= 0
	local secondActive = second.x ~= 0 or second.z ~= 0
	local previousWall = round.wall
	round.started = round.started or firstActive or secondActive
	round.anchor = nil
	round.wall = nil
	round.mode = "idle"
	local remaining = math.min(dt, MAX_FRAME)
	if round.started then
		round.elapsed += dt
	end
	if not firstActive and not secondActive then
		return
	end
	local both = firstActive and secondActive
	local centerTurn = carry ~= nil and carry.opposedPivot and both and first.x == -second.x and first.z == -second.z
	if both and not centerTurn and (first.x ~= second.x or first.z ~= second.z) then
		round.mode = "mismatch"
		return
	end

	local input = if centerTurn or not firstActive then second else first
	local magnitude = math.sqrt(input.x * input.x + input.z * input.z)
	local dx, dz = input.x / magnitude, input.z / magnitude
	local anchorIndex = if both then nil elseif firstActive then 2 else 1
	local pivot = if centerTurn then round.pose elseif anchorIndex then Simulation.grip(round.pose, level.sofa, anchorIndex) else nil
	local offset = if centerTurn then 0 elseif anchorIndex == 1 then -level.sofa.gripOffset else level.sofa.gripOffset
	round.anchor = anchorIndex
	while remaining > 0 do
		local step = math.min(remaining, MAX_SUBSTEP)
		local pose = round.pose
		local candidate: Pose
		if pivot then
			local tangent = (dx * math.sin(pose.angle) - dz * math.cos(pose.angle)) * (if centerTurn then -1 else math.sign(offset))
			if math.abs(tangent) < 0.01 then
				round.mode = if centerTurn then "mismatch" else "hold"
				return
			end
			local angle = pose.angle + TURN_SPEED * tangent * step
			candidate = { x = pivot.x - math.cos(angle) * offset, z = pivot.z - math.sin(angle) * offset, angle = angle }
			round.mode = "turn"
		else
			candidate = { x = pose.x + dx * SPEED * step, z = pose.z + dz * SPEED * step, angle = pose.angle }
			round.mode = "move"
		end
		local wall = Simulation.blockingWall(level, candidate, carry)
		if wall then
			round.wall = wall
			round.mode = "blocked"
			if previousWall ~= wall then
				round.bumps += 1
				round.lastImpact = round.elapsed
			end
			return
		end
		round.pose = candidate
		if Simulation.inGoal(level, candidate) then
			round.mode = "complete"
			round.anchor = nil
			return
		end
		remaining -= step
	end
end

return Simulation
