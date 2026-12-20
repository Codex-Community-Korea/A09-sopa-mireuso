--!strict

export type Rect = { x: number, z: number, halfX: number, halfZ: number }
export type Collider = { x: number, z: number, halfX: number, halfZ: number, vx: number, vz: number }
export type Body = { x: number, z: number, c: number, s: number, halfLength: number, halfDepth: number, radius: number, footRadius: number }
export type Velocity = { x: number, z: number, spin: number }
export type Contact = { nx: number, nz: number, lever: number, limit: number, surface: number, wall: number, sofa: boolean, gap: number, dt: number, x: number, z: number }
export type Impact = { wall: number, speed: number, sofa: boolean, fresh: boolean, pointX: number, pointZ: number }

local Contacts = {}
local MARGIN = 0.31
local SKIN = 0.012
local FACE_EPSILON = 0.00001

-- A face contributes its tangent interval. A corner contributes a single point.
local function feature(x: number, z: number, c: number, s: number, hx: number, hz: number,
	nx: number, nz: number, sign: number): (number, number)
	local tx, tz = -nz, nx
	local a, b = nx * c + nz * s, -nx * s + nz * c
	local ta, tb = tx * c + tz * s, -tx * s + tz * c
	local middle, span = tx * x + tz * z, 0
	if math.abs(a) < FACE_EPSILON then span += hx * math.abs(ta) else middle += sign * math.sign(a) * hx * ta end
	if math.abs(b) < FACE_EPSILON then span += hz * math.abs(tb) else middle += sign * math.sign(b) * hz * tb end
	return middle - span, middle + span
end

local function append(rows: { Contact }, nx: number, nz: number, lever: number, gap: number,
	vx: number, vz: number, wall: number, dt: number, sofa: boolean, x: number, z: number)
	table.insert(rows, {
		nx = nx, nz = nz, lever = lever, wall = wall, sofa = sofa, gap = gap, dt = dt, x = x, z = z,
		limit = math.min(8, (SKIN - gap) / dt), surface = vx * nx + vz * nz,
	})
end

local function boxGap(body: Body, wall: Rect, margin: number): (number?, number, number)
	local dx, dz = body.x - wall.x, body.z - wall.z
	local c, s = body.c, body.s
	local best, nx, nz = -math.huge, 0, 0
	local axes = { 1, 0, 0, 1, c, s, -s, c }
	for i = 1, 8, 2 do
		local ax, az = axes[i], axes[i + 1]
		local center = dx * ax + dz * az
		local extent = body.halfLength * math.abs(ax * c + az * s) + body.halfDepth * math.abs(-ax * s + az * c)
			+ wall.halfX * math.abs(ax) + wall.halfZ * math.abs(az)
		local gap = math.abs(center) - extent
		if gap > margin then return nil, 0, 0 end
		if gap > best + FACE_EPSILON then
			local direction = if center < 0 then -1 else 1
			best, nx, nz = gap, ax * direction, az * direction
		end
	end
	return best, nx, nz
end

local function box(rows: { Contact }, body: Body, wall: Rect, index: number, dt: number, vx: number, vz: number)
	local best, nx, nz = boxGap(body, wall, MARGIN)
	if best == nil then return end
	local c, s = body.c, body.s
	local a, b = feature(body.x, body.z, c, s, body.halfLength, body.halfDepth, nx, nz, -1)
	local u, v = feature(wall.x, wall.z, 1, 0, wall.halfX, wall.halfZ, nx, nz, 1)
	local low, high = math.max(a, u), math.min(b, v)
	local center = -nz * body.x + nx * body.z
	local edge = nx * body.x + nz * body.z
		- body.halfLength * math.abs(nx * c + nz * s) - body.halfDepth * math.abs(-nx * s + nz * c)
	if high - low > 0.025 then
		append(rows, nx, nz, (center - low) / body.radius, best, vx, vz, index, dt, true, nx * edge - nz * low, nz * edge + nx * low)
		append(rows, nx, nz, (center - high) / body.radius, best, vx, vz, index, dt, true, nx * edge - nz * high, nz * edge + nx * high)
	else
		local tangent = math.clamp((low + high) / 2, a, b)
		append(rows, nx, nz, (center - tangent) / body.radius, best, vx, vz, index, dt, true, nx * edge - nz * tangent, nz * edge + nx * tangent)
	end
end

local function footGap(body: Body, side: number, wall: Rect): (number, number, number, number)
	local rx, rz = body.c * body.radius * side, body.s * body.radius * side
	local dx, dz = body.x + rx - wall.x, body.z + rz - wall.z
	local nearX, nearZ = math.clamp(dx, -wall.halfX, wall.halfX), math.clamp(dz, -wall.halfZ, wall.halfZ)
	local nx, nz = dx - nearX, dz - nearZ
	local length = math.sqrt(nx * nx + nz * nz)
	local gap = length - body.footRadius
	if length > FACE_EPSILON then
		nx, nz = nx / length, nz / length
	elseif wall.halfX - math.abs(dx) < wall.halfZ - math.abs(dz) then
		nx, nz, gap = if dx < 0 then -1 else 1, 0, math.abs(dx) - wall.halfX - body.footRadius
	else
		nx, nz, gap = 0, if dz < 0 then -1 else 1, math.abs(dz) - wall.halfZ - body.footRadius
	end
	return gap, nx, nz, (rx * nz - rz * nx) / body.radius
end

local function near(body: Body, wall: Rect, margin: number): boolean
	local reach = math.max(body.radius + body.footRadius, math.sqrt(body.halfLength ^ 2 + body.halfDepth ^ 2)) + margin
	return math.abs(body.x - wall.x) <= wall.halfX + reach and math.abs(body.z - wall.z) <= wall.halfZ + reach
end

local function gather(rows: { Contact }, body: Body, wall: Rect, index: number, dt: number, vx: number, vz: number)
	if not near(body, wall, MARGIN) then return end
	box(rows, body, wall, index, dt, vx, vz)
	for side = -1, 1, 2 do
		local gap, nx, nz, lever = footGap(body, side, wall)
		if gap <= MARGIN then
			append(rows, nx, nz, lever, gap, vx, vz, index, dt, false,
				body.x + side * body.c * body.radius - nx * body.footRadius,
				body.z + side * body.s * body.radius - nz * body.footRadius)
		end
	end
end

function Contacts.gather(body: Body, walls: { Rect }, movers: { Collider }?, time: number, dt: number): { Contact }
	local rows = {}
	for index, wall in walls do gather(rows, body, wall, index, dt, 0, 0) end
	if movers then
		for index, mover in movers do
			local wall = { x = mover.x + mover.vx * time, z = mover.z + mover.vz * time, halfX = mover.halfX, halfZ = mover.halfZ }
			gather(rows, body, wall, #walls + index, dt, mover.vx, mover.vz)
		end
	end
	return rows
end

function Contacts.overlap(body: Body, walls: { Rect }): number?
	for index, wall in walls do
		if near(body, wall, 0) then
			local box = boxGap(body, wall, 0)
			if (box and box < 0) or footGap(body, -1, wall) < 0 or footGap(body, 1, wall) < 0 then return index end
		end
	end
	return nil
end

-- Project onto the contact half-spaces with nonnegative normal impulses.
-- The spin coordinate is radius * angular velocity, so the lever has no length units.
function Contacts.project(goal: Velocity, rows: { Contact }, movingSurfaces: boolean): (Velocity, number?, Impact?)
	if #rows == 0 then return goal, nil, nil end
	local impulse = table.create(#rows, 0)
	local x, z, spin = goal.x, goal.z, goal.spin
	for _ = 1, 9 do
		local largest = 0
		for index, row in rows do
			local limit = row.limit + (if movingSurfaces then row.surface else 0)
			local current = row.nx * x + row.nz * z + row.lever * spin
			local nextImpulse = math.max(0, impulse[index] + (limit - current) / (1 + row.lever * row.lever))
			local change = nextImpulse - impulse[index]
			impulse[index] = nextImpulse
			x += change * row.nx
			z += change * row.nz
			spin += change * row.lever
			largest = math.max(largest, math.abs(change))
		end
		if largest < 0.00005 then break end
	end
	local wall, strongest = nil, 0.025
	local impact: Impact? = nil
	for index, strength in impulse do
		local row = rows[index]
		if strength > strongest then wall, strongest = row.wall, strength end
		if movingSurfaces and strength > 0.025 then
			local closing = row.surface - (row.nx * goal.x + row.nz * goal.z + row.lever * goal.spin)
			-- Report an imminent contact, using the normal speed before projection.
			if closing > 0.2 and row.gap <= SKIN + closing * row.dt + 0.002 then
				local fresh = row.gap > SKIN + 0.0001
				if not impact or (fresh and not impact.fresh) or (fresh == impact.fresh and closing > impact.speed + 0.001) then
					impact = { wall = row.wall, speed = closing, sofa = row.sofa, fresh = fresh, pointX = row.x, pointZ = row.z }
				end
			end
		end
	end
	return { x = x, z = z, spin = spin }, wall, impact
end

return Contacts
