-- Roblox placement and coordinates for the A09 delivery module.
local Data = require(script.Parent:WaitForChild("MapData"))
local MapLayout = { Data = Data }
local EPSILON = 0.0001

local function connectionFrame(connection)
	local p = connection.position
	local at = Vector3.new(p[1], p[2], p[3])
	return CFrame.lookAt(at, at + Vector3.new(math.cos(connection.heading), 0, math.sin(connection.heading)))
end

local function aligned(frame)
	local forward, up = frame.LookVector, frame.UpVector
	return up.Y > 1 - EPSILON and math.min(math.abs(forward.X), math.abs(forward.Z)) < EPSILON
end

function MapLayout.SetNativeCollision(model, enabled)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item:GetAttribute("A09NativeSolid") then
			item.CanCollide = enabled
		end
	end
end

function MapLayout.Place(template, entryWorld, parent, nativeCollision)
	assert(template:IsA("Model") and template.PrimaryPart, "An A09DeliveryCourse model is required")
	assert(aligned(entryWorld), "An upright, quarter-turn entry keeps branch wall rectangles axis-aligned")
	local model = template:Clone()
	model:PivotTo(entryWorld * connectionFrame(Data.connections.Entry):Inverse())
	MapLayout.SetNativeCollision(model, nativeCollision == true)
	model.Parent = parent
	return model
end

function MapLayout.Connection(model, id)
	local connection = assert(Data.connections[id], "Unknown A09 connector")
	return model:GetPivot() * connectionFrame(connection)
end

function MapLayout.WorldPoint(model, x, y, z)
	return model:GetPivot():PointToWorldSpace(Vector3.new(x, y, z))
end

function MapLayout.WorldVector(model, x, z)
	local v = model:GetPivot():VectorToWorldSpace(Vector3.new(x, 0, z))
	return { x = v.X, z = v.Z }
end

function MapLayout.WorldRect(model, region)
	local frame = model:GetPivot()
	assert(aligned(frame), "Only quarter-turn world rectangles match PlanarContacts")
	local center = frame * Vector3.new(region.x, 0, region.z)
	local longX = frame.RightVector
	local longZ = frame.ZVector
	return {
		x = center.X,
		z = center.Z,
		halfX = math.abs(longX.X) * region.halfX + math.abs(longZ.X) * region.halfZ,
		halfZ = math.abs(longX.Z) * region.halfX + math.abs(longZ.Z) * region.halfZ,
	}
end

local function worldAngle(model, angle)
	local forward = MapLayout.WorldVector(model, math.cos(angle), math.sin(angle))
	return math.atan2(forward.z, forward.x)
end

function MapLayout.WorldPose(model, pose)
	local p = MapLayout.WorldPoint(model, pose.x, 0, pose.z)
	return { x = p.X, z = p.Z, angle = worldAngle(model, pose.angle) }
end

function MapLayout.WorldCollider(model, region, vx, vz)
	local world = MapLayout.WorldRect(model, region)
	local velocity = MapLayout.WorldVector(model, vx or 0, vz or 0)
	world.vx, world.vz = velocity.x, velocity.z
	return world
end

-- Static input for CarryPhysics. The main session supplies active mover rectangles.
function MapLayout.PhysicsLevel(model)
	local walls = table.create(#Data.walls)
	for i, item in Data.walls do
		walls[i] = MapLayout.WorldRect(model, item.rect)
	end
	return {
		start = MapLayout.WorldPose(model, Data.start),
		sofa = table.clone(Data.sofa),
		carry = table.clone(Data.carry),
		walls = walls,
		goal = MapLayout.WorldRect(model, Data.goal),
		goalAngle = worldAngle(model, Data.goalAngle),
	}
end

return MapLayout
