-- A09 · 90° sofa challenge. Pure Luau rules for the map, physics and scoring.
local Rules = {}

local function rect(id, x0, z0, x1, z1)
	return table.freeze({
		id = id, x = (x0 + x1) / 2, z = (z0 + z1) / 2,
		halfX = (x1 - x0) / 2, halfZ = (z1 - z0) / 2,
	})
end

local HALF_HALL = 2.8
local HALL_END = 24
local WALL = .32
local outer = HALF_HALL + WALL
local endOuter = HALL_END + WALL

Rules.Course = table.freeze({
	id = "A09_EqualCorner_v1",
	width = 2 * HALF_HALL,
	armLength = HALL_END + HALF_HALL,
	start = table.freeze({ x = -17, z = 0, angle = 0 }),
	goal = rect("Delivery", -2.55, -22.2, 2.55, -11.8),
	goalAngle = -math.pi / 2,
	goalTolerance = math.rad(9),
	passLineZ = -10.6,
	floors = table.freeze({
		rect("Inbound", -HALL_END, -HALF_HALL, HALF_HALL, HALF_HALL),
		rect("Outbound", -HALF_HALL, -HALL_END, HALF_HALL, -HALF_HALL),
	}),
	walls = table.freeze({
		rect("OuterSouth", -endOuter, HALF_HALL, outer, outer),
		rect("OuterEast", HALF_HALL, -endOuter, outer, HALF_HALL),
		rect("InboundEnd", -endOuter, -HALF_HALL, -HALL_END, HALF_HALL),
		rect("OutboundEnd", -HALF_HALL, -endOuter, HALF_HALL, -HALL_END),
		rect("InsideInbound", -endOuter, -outer, -HALF_HALL, -HALF_HALL),
		rect("InsideOutbound", -outer, -endOuter, -HALF_HALL, -HALF_HALL),
	}),
})

Rules.Limits = table.freeze({ minLength = 4.6, maxLength = 10.2, minWidth = 1.6, maxWidth = 4.8, step = .1 })
Rules.Presets = table.freeze({
	table.freeze({ id = "Warmup", label = "연습", length = 5.8, width = 2.0, finish = "Mint" }),
	table.freeze({ id = "Classic", label = "클래식", length = 6.6, width = 2.3, finish = "Terracotta" }),
	table.freeze({ id = "Long", label = "장축", length = 9.3, width = 2.9, finish = "Blue" }),
	table.freeze({ id = "Wide", label = "광폭", length = 7.4, width = 3.7, finish = "Ochre" }),
	table.freeze({ id = "Record", label = "기록 도전", length = 7.7, width = 3.9, finish = "Plum" }),
})

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function ticks(value)
	if not finite(value) then return nil end
	local decimal = value * 10
	local integral = math.round(decimal)
	return if math.abs(decimal - integral) <= 1e-6 then integral else nil
end

local FOOT_RADIUS = .48
local CARRIER_OVERHANG = .53
local GRIP_INSET = .65

function Rules.Configure(length, width)
	local length10, width10 = ticks(length), ticks(width)
	if not length10 or not width10 then return nil, "dimension_step" end
	local limits = Rules.Limits
	if length10 < limits.minLength * 10 or length10 > limits.maxLength * 10
		or width10 < limits.minWidth * 10 or width10 > limits.maxWidth * 10
		or width10 > length10 then
		return nil, "dimension_range"
	end

	local halfLength, halfDepth = length10 / 20, width10 / 20
	return table.freeze({
		length = length10 / 10, width = width10 / 10,
		length10 = length10, width10 = width10, area100 = length10 * width10,
		sofa = table.freeze({ halfLength = halfLength, halfDepth = halfDepth, gripOffset = halfLength - GRIP_INSET }),
		carry = table.freeze({ carrierOffset = halfLength + CARRIER_OVERHANG, carrierRadius = FOOT_RADIUS }),
	})
end

function Rules.ConfigForPreset(id)
	for _, preset in Rules.Presets do
		if preset.id == id then
			return Rules.Configure(preset.length, preset.width), preset
		end
	end
	return nil, "unknown_preset"
end

function Rules.Level(config)
	local course = Rules.Course
	local walls = table.create(#course.walls)
	for i, wall in course.walls do walls[i] = table.clone(wall) end
	return {
		start = table.clone(course.start),
		sofa = table.clone(config.sofa),
		carry = table.clone(config.carry),
		walls = walls,
		goal = table.clone(course.goal),
		goalAngle = course.goalAngle,
	}
end

function Rules.Carrier(config, pose, slot)
	assert(slot == 1 or slot == 2, "Carrier slot must be 1 or 2")
	local offset = config.carry.carrierOffset * (if slot == 1 then -1 else 1)
	return {
		x = pose.x + offset * math.cos(pose.angle),
		z = pose.z + offset * math.sin(pose.angle),
		radius = config.carry.carrierRadius,
	}
end

function Rules.IsDelivered(config, pose)
	if type(pose) ~= "table" or not finite(pose.x) or not finite(pose.z) or not finite(pose.angle) then return false end
	local course = Rules.Course
	if math.cos(pose.angle - course.goalAngle) < math.cos(course.goalTolerance) then return false end
	local c, s = math.abs(math.cos(pose.angle)), math.abs(math.sin(pose.angle))
	local goal, sofa = course.goal, config.sofa
	if math.abs(pose.x - goal.x) + sofa.halfLength * c + sofa.halfDepth * s > goal.halfX
		or math.abs(pose.z - goal.z) + sofa.halfLength * s + sofa.halfDepth * c > goal.halfZ then
		return false
	end
	local rearFootZ = pose.z + config.carry.carrierOffset * s + config.carry.carrierRadius
	return rearFootZ <= course.passLineZ
end

function Rules.Result(config, pose, elapsedSeconds)
	if not finite(elapsedSeconds) or elapsedSeconds < 0 or not Rules.IsDelivered(config, pose) then return nil end
	local elapsedMs = elapsedSeconds * 1000
	if not finite(elapsedMs) then return nil end
	return table.freeze({
		courseId = Rules.Course.id,
		length10 = config.length10, width10 = config.width10,
		area100 = config.area100, elapsedMs = math.round(elapsedMs),
	})
end

function Rules.IsBetter(candidate, incumbent)
	if not candidate or candidate.courseId ~= Rules.Course.id then return false end
	if not incumbent or incumbent.courseId ~= candidate.courseId then return true end
	if candidate.area100 ~= incumbent.area100 then return candidate.area100 > incumbent.area100 end
	return candidate.elapsedMs < incumbent.elapsedMs
end

return Rules
