local Rules = require("../srcfinal/challenge/ChallengeRules")
local Physics = require("../src25d/CarryPhysics")
local Driver = require("./story/Driver")
local ZERO = { x = 0, z = 0 }

assert(Rules.Course.width == 5.6)
assert(not Rules.Configure(6.606, 2.3) and not Rules.Configure(4.6, 4.8) and not Rules.Configure(0 / 0, 2))
assert(Rules.Configure(4.6, 1.6) and Rules.Configure(10.2, 4.8))
for _, preset in Rules.Presets do
	local config = assert(Rules.ConfigForPreset(preset.id))
	local level = Rules.Level(config)
	assert(not Physics.blockingWall(level, level.start), "invalid starting footprint " .. preset.id)
	assert(#level.walls == 6 and level.carry.carrierOffset == config.length / 2 + 0.53)
	assert(Rules.IsDelivered(config, { x = 0, z = -17, angle = -math.pi / 2 }))
	assert(not Rules.IsDelivered(config, { x = 0, z = -17, angle = math.pi / 2 }))
end

local function run(length, width)
	local config = assert(Rules.Configure(length, width))
	local level = Rules.Level(config)
	level.finishCheck = function(pose) return Rules.IsDelivered(config, pose) end
	local round = Physics.new(level)
	local targets = { { x = -1.9, z = 0, angle = 0 } }
	for i = 1, 12 do
		local t = i / 12
		table.insert(targets, { x = -1.9 + 2.05 * t, z = -1.82 * t, angle = -math.pi * t / 2 })
	end
	table.insert(targets, { x = 0, z = -17, angle = -math.pi / 2 })
	for _, target in targets do
		for tick = 1, 480 do
			local a, b = Driver.motion(round.pose, target, round.radius)
			if not a or round.mode == "complete" then break end
			Physics.step(round, level, a, b, 1 / 60)
			assert(tick < 480, "route got stuck")
		end
	end
	assert(round.mode == "complete")
	local result = assert(Rules.Result(config, round.pose, round.elapsed))
	assert(result.area100 == math.round(length * width * 100))
	return result
end

local warmup, custom = run(5.8, 2), run(6.5, 2.1)
assert(Rules.IsBetter(custom, warmup) and not Rules.IsBetter(warmup, custom))
local faster = table.clone(custom)
faster.elapsedMs -= 1
assert(Rules.IsBetter(faster, custom) and not Rules.IsBetter(custom, faster))
assert(not Rules.IsBetter(custom, custom))
print("PASS five supported presets, dimension boundaries, both carriers, preset/custom completion and area-time ordering")

local level = {
	start = { x = 0, z = 0, angle = 0 }, sofa = { halfLength = 3.3, halfDepth = 1.15 },
	carry = { carrierOffset = 3.83, carrierRadius = 0.48 }, walls = {},
	goal = { x = 99, z = 99, halfX = 4, halfZ = 4 }, goalAngle = 0,
}
local function gust(sign)
	local round = Physics.new(level)
	for _ = 1, 60 do
		local pose = round.pose
		Physics.applyForce(round, { x = 0, z = sign * 16.836 }, 1 / 60,
			{ x = pose.x + 1.8 * math.cos(pose.angle), z = pose.z + 1.8 * math.sin(pose.angle) })
		Physics.step(round, level, ZERO, ZERO, 1 / 60)
	end
	assert(sign * round.pose.z > 0.6 and sign * round.pose.angle > 0.08)
	local a, b = Physics.carrier(round.pose, round.radius, 1), Physics.carrier(round.pose, round.radius, 2)
	assert(math.abs(math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) - 7.66) < 0.0001)
end
gust(1)
gust(-1)
print("PASS strong gust translation, reversed torque, maintained handhold spacing")
