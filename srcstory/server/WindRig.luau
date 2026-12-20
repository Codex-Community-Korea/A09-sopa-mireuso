local WindRig = {}
local WHITE = Color3.fromRGB(200, 244, 247)
local ORANGE = Color3.fromRGB(245, 138, 46)

local function part(parent, name, size, color, transparency)
	local object = Instance.new("Part")
	object.Name, object.Size, object.Color, object.Transparency = name, size, color, transparency
	object.Anchored, object.CanCollide, object.CanTouch, object.CanQuery, object.CastShadow = true, false, false, false, false
	object.Parent = parent
	return object
end

function WindRig.create(course, layout, spec)
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = spec.id .. "WindEffects", course
	local region = spec.area
	local strands = {}
	for i = 1, 10 do
		table.insert(strands, {
			strip = part(folder, "카툰 바람 선", Vector3.new(0.12, 0.075, 1), WHITE, 1),
			x = (i * 0.61803398875) % 1, z = (i * 0.41421356237) % 1,
			height = 0.7 + (i % 4) * 0.35,
		})
	end
	local foot = layout.WorldPoint(course, region.x - region.halfX + 0.75, 0, region.z - region.halfZ + 0.85)
	local pole = part(folder, "바람자루 기둥", Vector3.new(0.17, 3.6, 0.17), Color3.fromRGB(57, 73, 77), 0)
	pole.Position = foot + Vector3.new(0, 1.8, 0)
	local fabric = {}
	for i = 1, 4 do
		local segment = part(folder, "바람자루 천", Vector3.new(0.65 - i * 0.09, 0.57 - i * 0.08, 0.52),
			if i % 2 == 0 then WHITE else ORANGE, 0)
		table.insert(fabric, segment)
	end
	local vent = part(folder, "바람 입자 원점", Vector3.new(0.2, 0.2, 0.2), WHITE, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(WHITE)
	emitter.Size = NumberSequence.new(0.17)
	emitter.Lifetime, emitter.SpreadAngle = NumberRange.new(0.55, 0.95), Vector2.new(14, 12)
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.23), NumberSequenceKeypoint.new(1, 1) })
	emitter.EmissionDirection, emitter.Rate, emitter.Parent = Enum.NormalId.Front, 0, vent
	local direction = Vector3.xAxis
	local lastDraw, lastX, lastZ, lastForce = -1, 0, 0, -1
	return function(epoch, x, z, magnitude)
		if epoch >= lastDraw and epoch - lastDraw < 1 / 20 and x == lastX and z == lastZ and magnitude == lastForce then return end
		lastDraw, lastX, lastZ, lastForce = epoch, x, z, magnitude
		if magnitude > 0.02 then direction = Vector3.new(x, 0, z).Unit end
		local localDirection = course:GetPivot():VectorToObjectSpace(direction)
		local speed = magnitude * 0.7
		for _, item in strands do
			local u = (item.x + localDirection.X * epoch * speed / (2 * region.halfX)) % 1
			local v = (item.z + localDirection.Z * epoch * speed / (2 * region.halfZ)) % 1
			local at = layout.WorldPoint(course, region.x + (2 * u - 1) * region.halfX, item.height,
				region.z + (2 * v - 1) * region.halfZ)
			item.strip.CFrame = CFrame.lookAt(at, at + direction)
			item.strip.Size = Vector3.new(0.12, 0.075, 0.85 + speed * 0.33)
			local edge = math.min(2 * region.halfX * math.min(u, 1 - u), 2 * region.halfZ * math.min(v, 1 - v))
			local blend = math.clamp(edge / spec.edgeBlendStuds, 0, 1)
			item.strip.Transparency = if magnitude < 0.02 then 1 else 1 - blend * math.clamp(0.21 + magnitude * 0.023, 0.24, 0.67)
		end
		local tip = foot + Vector3.new(0, 3.46, 0)
		local taut = math.clamp(magnitude / 10, 0, 1)
		for i, segment in fabric do
			local sag = Vector3.new(0, -0.55 * (1 - taut) + math.sin(epoch * 10 + i) * 0.12 * taut, 0)
			local flow = (direction * (0.12 + 0.88 * taut) + sag).Unit
			local centre = tip + flow * 0.22
			segment.CFrame = CFrame.lookAt(centre, centre + flow, if math.abs(flow.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis)
			tip += flow * 0.44
		end
		local emitAt = layout.WorldPoint(course, region.x, 1.15, region.z) - direction * 2.8
		vent.CFrame = CFrame.lookAt(emitAt, emitAt + direction)
		emitter.Rate, emitter.Speed = math.floor(magnitude * 1.3), NumberRange.new(math.max(1, speed), math.max(2, speed + 2))
		folder:SetAttribute("Direction", direction)
		folder:SetAttribute("Force", magnitude)
	end
end

return WindRig
