--!strict

local Sim = require("../src/shared/Simulation")
local route = require("../src25d/Route")
local stop, right, left = { x = 0, z = 0 }, { x = 1, z = 0 }, { x = -1, z = 0 }
local up, down = { x = 0, z = -1 }, { x = 0, z = 1 }
local legacy = { carrierOffset = route.carry.carrierOffset, carrierRadius = route.carry.carrierRadius, opposedPivot = true }

local function drive(round: Sim.Round, a: Sim.Vector, b: Sim.Vector, frames: number)
	for _ = 1, frames do
		Sim.step(round, route, a, b, 1 / 60, legacy)
		assert(not Sim.blockingWall(route, round.pose, legacy), "accepted a wall or carrier intersection")
	end
end

local round = Sim.new(route)
drive(round, right, left, 12)
assert(round.mode == "mismatch" and round.pose.x == route.start.x)
drive(round, down, up, 10)
assert(round.mode == "turn" and not round.anchor and round.pose.x == route.start.x and round.pose.angle < -0.2)
print("PASS opposing input cancellation and center rotation")

local stance = { x = 3.36, z = 0, angle = 0 }
assert(not Sim.blockingWall(route, stance) and Sim.blockingWall(route, stance, legacy), "avatar clearance should stop the sofa first")
round = Sim.new(route)
drive(round, right, stop, 16)
assert(round.mode == "hold" and round.pose.x == route.start.x)
drive(round, right, right, 210)
assert(round.mode == "blocked" and round.bumps == 1)
local anchor = Sim.grip(round.pose, route.sofa, 1)
drive(round, stop, up, 180)
local after = Sim.grip(round.pose, route.sofa, 1)
assert(math.abs(after.x - anchor.x) < 0.00001 and math.abs(after.z - anchor.z) < 0.00001)
assert(math.abs(round.pose.angle + math.pi / 2) < 0.02)
print("PASS carrier clearance, wall recovery, and fixed end pivot")

drive(round, up, up, 250)
assert(round.mode == "complete", string.format("%s at %.3f %.3f", round.mode, round.pose.x, round.pose.z))
local finished = round.elapsed
drive(round, down, down, 20)
assert(round.elapsed == finished)
round = Sim.new(route)
assert(round.pose.x == route.start.x and round.elapsed == 0 and round.bumps == 0)
print("PASS full route, delivery lock, and new round")
