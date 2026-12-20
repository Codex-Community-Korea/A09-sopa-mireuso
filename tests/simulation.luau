--!strict

local Simulation = require("../src/shared/Simulation")
local level = require("../src/shared/Corridor")

local STOP = { x = 0, z = 0 }
local RIGHT = { x = 1, z = 0 }
local LEFT = { x = -1, z = 0 }
local UP = { x = 0, z = -1 }
local DOWN = { x = 0, z = 1 }
local DT = 1 / 60

local function near(a: number, b: number)
	assert(math.abs(a - b) < 0.00001, string.format("expected %.6f, got %.6f", b, a))
end

local function drive(round: Simulation.Round, first: Simulation.Vector, second: Simulation.Vector, frames: number, dt: number?)
	for _ = 1, frames do
		Simulation.step(round, level, first, second, dt or DT)
		assert(Simulation.blockingWall(level, round.pose) == nil, "sofa should never be inside a wall")
	end
end

local function enterParcelHall(): Simulation.Round
	local round = Simulation.new(level)
	drive(round, RIGHT, RIGHT, 157)
	drive(round, STOP, UP, 180)
	assert(math.abs(round.pose.angle + math.pi / 2) < 0.02)
	drive(round, UP, UP, 187)
	return round
end

local tests: { [string]: () -> () } = {
	["matching input translates without turning"] = function()
		local round = Simulation.new(level)
		drive(round, RIGHT, RIGHT, 60)
		near(round.pose.x, level.start.x + 5.4)
		near(round.pose.z, level.start.z)
		near(round.pose.angle, 0)
	end,
	["idle and mismatched controls keep the sofa still"] = function()
		local round = Simulation.new(level)
		drive(round, STOP, STOP, 1)
		assert(round.mode == "idle" and round.elapsed == 0)
		drive(round, RIGHT, LEFT, 1)
		assert(round.mode == "mismatch")
		near(round.pose.x, level.start.x)
		drive(round, RIGHT, STOP, 1)
		assert(round.mode == "hold")
		near(round.pose.angle, 0)
	end,
	["either end can anchor while the other turns"] = function()
		for anchor = 1, 2 do
			local round = Simulation.new(level)
			local pivot = Simulation.grip(round.pose, level.sofa, anchor)
			drive(round, if anchor == 1 then STOP else UP, if anchor == 2 then STOP else UP, 8)
			assert(round.mode == "turn" and round.anchor == anchor)
			assert(if anchor == 1 then round.pose.angle < 0 else round.pose.angle > 0)
			local retained = Simulation.grip(round.pose, level.sofa, anchor)
			near(retained.x, pivot.x)
			near(retained.z, pivot.z)
		end
	end,
	["diagonal input has the same speed as cardinal input"] = function()
		local round = Simulation.new(level)
		local diagonal = { x = 1, z = 1 }
		drive(round, diagonal, diagonal, 12)
		local distance = math.sqrt((round.pose.x - level.start.x)^2 + (round.pose.z - level.start.z)^2)
		near(distance, 5.4 / 5)
	end,
	["translation and rotation stop at walls and can reverse"] = function()
		local round = Simulation.new(level)
		drive(round, DOWN, DOWN, 18, 0.1)
		assert(round.mode == "blocked" and round.wall)
		assert(round.pose.z <= 3.2 - level.sofa.halfDepth)
		drive(round, STOP, DOWN, 10, 0.1)
		assert(round.mode == "blocked" and round.wall and round.anchor == 1)
		drive(round, UP, UP, 1)
		assert(round.mode == "move" and round.wall == nil)
	end,
	["rotated sofa uses separating axes beyond the world bounds"] = function()
		local testLevel = table.clone(level)
		testLevel.walls = { { x = 2.7, z = -2.7, halfX = 0.2, halfZ = 0.2 } }
		local pose = { x = 0, z = 0, angle = math.pi / 4 }
		assert(Simulation.blockingWall(testLevel, pose) == nil)
		testLevel.walls[1].z = 2.1
		assert(Simulation.blockingWall(testLevel, pose) == 1)
	end,
	["only the entire sofa in the delivery zone counts"] = function()
		local goal = level.goal
		assert(not Simulation.inGoal(level, { x = goal.x, z = goal.z, angle = -math.pi / 2 }))
		assert(not Simulation.inGoal(level, { x = goal.x, z = goal.z + 0.4, angle = -math.pi }))
		assert(Simulation.inGoal(level, { x = goal.x, z = goal.z, angle = -math.pi }))
	end,
	["the sofa must face the television"] = function()
		local goal = level.goal
		assert(not Simulation.inGoal(level, { x = goal.x, z = goal.z, angle = 0 }))
		assert(Simulation.inGoal(level, { x = goal.x, z = goal.z, angle = math.pi }))
	end,
	["sustained contact counts as one bump until contact is broken"] = function()
		local round = Simulation.new(level)
		drive(round, DOWN, DOWN, 100)
		assert(round.bumps == 1 and round.lastImpact)
		drive(round, UP, UP, 5)
		drive(round, DOWN, DOWN, 30)
		assert(round.bumps == 2)
	end,
	["the two parcel barriers require different lanes"] = function()
		local round = enterParcelHall()
		drive(round, UP, UP, 90)
		assert(round.wall == level.firstParcel)
		round = enterParcelHall()
		drive(round, RIGHT, RIGHT, 34)
		drive(round, UP, UP, 250)
		assert(round.wall == level.firstParcel + 1)
	end,
	["both players can deliver through the full route and restart"] = function()
		local round = enterParcelHall()
		drive(round, RIGHT, RIGHT, 34)
		drive(round, UP, UP, 108)
		drive(round, LEFT, LEFT, 58)
		drive(round, UP, UP, 132)
		local pivot = Simulation.grip(round.pose, level.sofa, 2)
		drive(round, RIGHT, STOP, 180)
		local retained = Simulation.grip(round.pose, level.sofa, 2)
		near(retained.x, pivot.x)
		near(retained.z, pivot.z)
		assert(math.abs(round.pose.angle + math.pi) < 0.02)
		drive(round, RIGHT, RIGHT, 290)
		assert(round.mode == "complete", string.format("%s at %.2f, %.2f (%.2f rad)", round.mode, round.pose.x, round.pose.z, round.pose.angle))
		local finished = round.elapsed
		assert(finished > 0 and finished < 24 and round.bumps == 0)
		drive(round, DOWN, DOWN, 60)
		near(round.elapsed, finished)
		round = Simulation.new(level)
		assert(round.mode == "idle" and not round.started and round.bumps == 0)
		near(round.pose.x, level.start.x)
		near(round.pose.angle, 0)
		near(round.elapsed, 0)
	end,
}

local passed = 0
for name, test in tests do
	test()
	passed += 1
	print("PASS " .. name)
end
print(string.format("%d simulation tests passed", passed))
