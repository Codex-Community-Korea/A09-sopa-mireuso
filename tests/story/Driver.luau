local Driver = {}

local waitAt = {
	["shortcut/3"] = "ShortcutRotor", ["shortcut/4"] = "ShortcutDrop",
	["pillar/32"] = "FinalRotor", ["final/6"] = "FinalDrop",
}

function Driver.targets(course, layout, branch)
	local points = {
		{ x = 2.42, z = 0, angle = 0, name = "tutorial approach" },
		{ x = 2.42, z = -1.28, angle = -math.pi / 2, name = "tutorial turn" },
		{ x = 0, z = -1.28, angle = -math.pi / 2, name = "tutorial align" },
	}
	local stages = { "alley", "wind", branch, "pillar", "final" }
	for _, id in stages do
		local path = layout.Data.reviewPaths[id]
		for i, point in path do
			-- The ladder truck carries the rig between authored dock positions.
			if id ~= "wind" or i ~= 3 then
				local world = layout.WorldPose(course, { x = point[1], z = point[2], angle = point[3] })
				world.name = id .. "/" .. i
				world.board = id == "wind" and i == 2
				world.waitFor = waitAt[world.name]
				table.insert(points, world)
			end
		end
	end
	return points
end

function Driver.motion(pose, goal, radius)
	local dx, dz = goal.x - pose.x, goal.z - pose.z
	local angle = math.atan2(math.sin(goal.angle - pose.angle), math.cos(goal.angle - pose.angle))
	if math.abs(dx) < 0.14 and math.abs(dz) < 0.14 and math.abs(angle) < 0.035 then
		return nil
	end
	local vx, vz = dx * 6, dz * 6
	local spin = math.clamp(angle * 6, -1.42, 1.42)
	local nx, nz = -math.sin(pose.angle) * spin * radius, math.cos(pose.angle) * spin * radius
	local first, second = { x = vx - nx, z = vz - nz }, { x = vx + nx, z = vz + nz }
	local scale = 1 / math.max(6.2, math.sqrt(first.x ^ 2 + first.z ^ 2), math.sqrt(second.x ^ 2 + second.z ^ 2))
	first.x, first.z, second.x, second.z = first.x * scale, first.z * scale, second.x * scale, second.z * scale
	return first, second
end

return Driver
