--!strict

local outline = {
	{ -17.2, 3.2 }, { -17.2, -3.2 }, { -2.65, -3.2 }, { -2.65, -15.5 },
	{ -4.9, -15.5 }, { -4.9, -25.5 }, { 4.9, -25.5 }, { 4.9, -15.5 },
	{ 2.65, -15.5 }, { 2.65, -7.8 }, { 6.2, -7.8 }, { 6.2, 3.2 },
}

local function rectangle(left: number, top: number, right: number, bottom: number)
	return {
		x = (left + right) / 2,
		z = (top + bottom) / 2,
		halfX = (right - left) / 2,
		halfZ = (bottom - top) / 2,
	}
end

local thickness = 0.52
local walls = {}
for index, point in outline do
	local before = outline[(index - 2) % #outline + 1]
	local after = outline[index % #outline + 1]
	local dx, dz = math.sign(after[1] - point[1]), math.sign(after[2] - point[2])
	local previousX, previousZ = math.sign(point[1] - before[1]), math.sign(point[2] - before[2])
	local offsetX, offsetZ = dz * thickness, -dx * thickness
	table.insert(walls, rectangle(
		math.min(point[1], after[1]) + math.min(0, offsetX),
		math.min(point[2], after[2]) + math.min(0, offsetZ),
		math.max(point[1], after[1]) + math.max(0, offsetX),
		math.max(point[2], after[2]) + math.max(0, offsetZ)
	))

	-- Fill the outside square at convex corners without reducing the walkable floor.
	if previousX * dz - previousZ * dx > 0 then
		local cornerX, cornerZ = (dz + previousZ) * thickness, -(dx + previousX) * thickness
		table.insert(walls, rectangle(
			point[1] + math.min(0, cornerX), point[2] + math.min(0, cornerZ),
			point[1] + math.max(0, cornerX), point[2] + math.max(0, cornerZ)
		))
	end
end

return {
	start = { x = -12, z = 0, angle = 0 },
	sofa = { halfLength = 3.3, halfDepth = 1.15, gripOffset = 2.65 },
	goal = rectangle(-2.3, -24.7, 2.3, -16.6),
	walls = walls,
	floors = {
		rectangle(-17.2, -3.2, -2.65, 3.2),
		rectangle(-2.65, -7.8, 6.2, 3.2),
		rectangle(-2.65, -15.5, 2.65, -7.8),
		rectangle(-4.9, -25.5, 4.9, -15.5),
	},
	turnMarker = { x = 2.15, z = 0 },
	view = { x = -5.5, z = -11.15, width = 25, depth = 30.2 },
}
