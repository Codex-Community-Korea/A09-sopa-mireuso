--!strict

local Physics = require("../src25d/CarryPhysics")
local route = require("../src25d/Route")
local Contacts = require("../src25d/PlanarContacts")
local STOP, RIGHT, LEFT, UP, DOWN = { x = 0, z = 0 }, { x = 1, z = 0 }, { x = -1, z = 0 }, { x = 0, z = -1 }, { x = 0, z = 1 }
local DIAGONAL = { x = 1, z = -1 }
local DT = 1 / 60

local open: Physics.Level = {
	start = { x = 0, z = 0, angle = 0 }, sofa = route.sofa, carry = route.carry,
	walls = {}, goal = { x = 100, z = 100, halfX = 3, halfZ = 6 }, goalAngle = -math.pi / 2,
}

local function drive(round: Physics.Round, level: Physics.Level, a: Physics.Vector, b: Physics.Vector, frames: number)
	for _ = 1, frames do
		Physics.step(round, level, a, b, DT)
		assert(not Physics.blockingWall(level, round.pose), "a static wall was penetrated")
		local aFoot, bFoot = Physics.carrier(round.pose, round.radius, 1), Physics.carrier(round.pose, round.radius, 2)
		local gap = math.sqrt((bFoot.x - aFoot.x) ^ 2 + (bFoot.z - aFoot.z) ^ 2)
		assert(math.abs(gap - round.radius * 2) < 0.000001, "carrier distance changed")
	end
end

local round = Physics.new(open)
drive(round, open, RIGHT, RIGHT, 60)
assert(math.abs(round.pose.x - 6.2) < 0.00001 and math.abs(round.pose.angle) < 0.00001)
round = Physics.new(open)
drive(round, open, RIGHT, LEFT, 30)
assert(math.abs(round.pose.x) < 0.00001 and math.abs(round.pose.angle) < 0.00001)
drive(round, open, DOWN, UP, 18)
assert(math.abs(round.pose.x) < 0.00001 and math.abs(round.pose.z) < 0.00001 and round.pose.angle < -0.3)
round = Physics.new(open)
drive(round, open, RIGHT, UP, 18)
assert(round.pose.x > 0.6 and round.pose.z < -0.6 and round.pose.angle < -0.15 and round.mode == "steer")
print("PASS equal intents, opposed axial intents, opposed sideways intents, and continuous mixed steering")

round = Physics.new(open)
drive(round, open, STOP, RIGHT, 20)
assert(math.abs(round.pose.x) < 0.000001)
local anchor = Physics.carrier(round.pose, round.radius, 1)
drive(round, open, STOP, UP, 60)
local after = Physics.carrier(round.pose, round.radius, 1)
assert(math.abs(after.x - anchor.x) + math.abs(after.z - anchor.z) < 0.00001)
assert(round.pose.angle < -0.55 and round.anchor == 1)
print("PASS planted player is the pivot and lone axial intent cannot tow")

local sideWall = table.clone(open)
sideWall.walls = { { x = 5.2, z = 0, halfX = 0.5, halfZ = 20 } }
round = Physics.new(sideWall)
drive(round, sideWall, DIAGONAL, DIAGONAL, 45)
assert(round.pose.x > 0.32 and round.pose.x < 0.4 and round.pose.z < -3.1 and round.mode == "slide")
round = Physics.new(sideWall)
round.pose.angle = 0.5
drive(round, sideWall, RIGHT, RIGHT, 60)
assert(math.abs(round.pose.angle - 0.5) > 0.1, "off-center wall contact should turn the body")
assert(round.bumps > 0)
local corner = table.clone(sideWall)
corner.walls = { sideWall.walls[1], { x = 0, z = -3, halfX = 20, halfZ = 0.5 } }
round = Physics.new(corner)
drive(round, corner, DIAGONAL, DIAGONAL, 80)
assert(round.mode == "blocked")
drive(round, corner, LEFT, LEFT, 20)
assert(round.pose.x < -1.4 and round.mode == "move")
print("PASS wall-parallel motion, contact torque, corner arrest, and corner recovery")

round = Physics.new(open)
Physics.applyImpulse(round, { x = 12, z = 0 })
drive(round, open, STOP, STOP, 12)
assert(round.pose.x > 0.4 and math.abs(round.pose.angle) < 0.001)
Physics.applyForce(round, { x = 0, z = -60 }, 0.12, Physics.carrier(round.pose, round.radius, 2))
drive(round, open, STOP, STOP, 20)
assert(round.pose.z < -0.15 and round.pose.angle < -0.06)
drive(round, open, STOP, STOP, 260)
assert(round.mode == "idle" and math.abs(round.drift.spin) < 0.005)
round = Physics.new(sideWall)
Physics.applyImpulse(round, { x = 27, z = -12 })
drive(round, sideWall, STOP, STOP, 24)
assert(round.pose.x < 0.4 and round.pose.z < -0.5)
round = Physics.new(open)
for index = 0, 14 do
	local obstacle: Contacts.Collider = { x = 4.9 - index * DT * 2, z = 0, halfX = 0.5, halfZ = 1, vx = -2, vz = 0 }
	Physics.step(round, open, STOP, STOP, DT, { obstacle })
end
assert(round.pose.x < -0.34 and math.abs(round.pose.angle) < 0.001)
Physics.applyImpulse(round, { x = math.huge, z = 2 })
drive(round, open, STOP, STOP, 12)
assert(math.abs(round.pose.x) < 3)
print("PASS external translation, torque, damping, wall response, moving contact, and invalid impulse rejection")

round = Physics.new(route)
drive(round, route, RIGHT, RIGHT, 190)
assert(round.mode == "blocked" and round.pose.x > 2.7)
drive(round, route, DIAGONAL, DIAGONAL, 10)
assert(round.mode == "slide" and round.pose.z < -0.65)
drive(round, route, STOP, UP, 310)
assert(round.pose.angle < -1.51 and round.anchor == 1)
drive(round, route, UP, UP, 275)
assert(round.mode == "complete", string.format("%s at %.2f, %.2f, angle %.2f", round.mode, round.pose.x, round.pose.z, round.pose.angle))
print("PASS production corridor, rotating recovery, and delivery")

local directions = { STOP, RIGHT, UP, DOWN, LEFT, DIAGONAL, { x = -1, z = 1 }, { x = 1, z = 1 } }
round = Physics.new(route)
for index = 1, 260 do
	if index % 13 == 0 then
		local side = if index % 2 == 0 then 1 else -1
		Physics.applyImpulse(round, { x = 100000 * side, z = 100000 }, Physics.carrier(round.pose, round.radius, 2))
	end
	Physics.step(round, route, directions[index % #directions + 1], directions[(index // 3) % #directions + 1], if index % 7 == 0 then 0.5 else DT)
	assert(math.abs(round.pose.x) < 30 and math.abs(round.pose.z) < 30 and math.abs(round.pose.angle) < 30)
	assert(not Physics.blockingWall(route, round.pose), "repeated extreme impulses must not tunnel through the static course")
end
print("PASS bounded repeated impulses and long-frame contact safety")
