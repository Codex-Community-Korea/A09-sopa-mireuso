local Gimmicks = {}
local WindRig = require(script.Parent.WindRig)

local function interpolate(keys, time, value, blend)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if time <= b.t then return blend(value(a), value(b), (time - a.t) / (b.t - a.t)) end
	end
	return value(keys[#keys])
end

local function scalar(a, b, alpha)
	return a + (b - a) * alpha
end

local function vector(a, b, alpha)
	return a:Lerp(b, alpha)
end

local function path(keys, time)
	return interpolate(keys, time, function(key) return Vector2.new(key.p[1], key.p[2]) end, vector)
end

local function angle(keys, time)
	return interpolate(keys, time, function(key) return key.angle end, scalar)
end

local function rotate(x, z, radians)
	local c, s = math.cos(radians), math.sin(radians)
	return x * c - z * s, x * s + z * c
end

local function visibility(model)
	local parts = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then parts[part] = part.Transparency end
	end
	local previous
	return function(show)
		if show == previous then return end
		previous = show
		for part, original in parts do part.Transparency = if show then original else 1 end
	end
end

local HAZARD_RISK = {
	StreetChild = 0.74, StreetDrunk = 0.8, AlleyDoor = 0.78, LiftDeck = 0.85,
	ShortcutRotor = 1.23, PivotColumn = 0.95, FinalRotor = 1.12, FinalShuttle = 1.05,
	ShortcutDrop = 1.27, FinalDrop = 1.2,
}
-- Keep the wind effects and ambient audio on their existing intensity scale.
local WIND_FEEDBACK_SCALE = 1 / 3
local TRAVEL_SECONDS = 4.6

function Gimmicks.create(course, layout, level, physics, cue, enhanced)
	local data = layout.Data
	local actors = course.Actors
	local pivot = course:GetPivot()
	local function localPose(round)
		local pose = round.pose
		return pivot:PointToObjectSpace(Vector3.new(pose.x, 0, pose.z))
	end
	local function conveyorGate()
		local part = Instance.new("Part")
		part.Name, part.Size = "사다리차 차단봉", Vector3.new(0.36, 1.2, 5.6)
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.Color, part.Material = Color3.fromRGB(248, 143, 42), Enum.Material.Metal
		part.Parent = actors
		return part
	end
	local nearRail, farRail = conveyorGate(), conveyorGate()
	local bindings = {}
	for index, spec in data.gimmicks do
		local model = actors:FindFirstChild(spec.id)
		local binding = { spec = spec, key = #level.walls + index, model = model, lastNear = -math.huge }
		if model then binding.home = model:GetPivot() end
		if spec.kind == "slidingDoor" then
			binding.doorAlpha = 0
		elseif spec.kind == "rotor" or spec.kind == "turntableColumn" then
			binding.drum = model[spec.visualPath or spec.rotatingPath]
			binding.drumHome = binding.drum:GetPivot()
		elseif spec.kind == "drop" then
			binding.showBody = visibility(model)
			binding.showWarning = visibility(actors[spec.warning])
		elseif spec.kind == "wind" then
			if enhanced then binding.windEffect = WindRig.create(course, layout, spec) end
			binding.flags = {}
			for _, id in spec.pennants do
				local flag = course:FindFirstChild(id, true)
				-- Keep the mast upright and turn the entire pennant around its own foot.
				if flag and flag:IsA("Model") then
					table.insert(binding.flags, { model = flag, home = flag:GetPivot() })
				end
			end
		end
		bindings[spec.id] = binding
	end
	local lift = bindings.LiftDeck
	local near, far = data.connections.LiftNear.position, data.connections.LiftFar.position
	local liftHeading = math.atan2(pivot.RightVector.Z, pivot.RightVector.X)
	local liftPhase, liftClock, deckX, liftY = "near", 0, near[1], 0
	local movers, sources = {}, {}
	local fallingHit
	local windActive, windStrength = false, 0
	local previousWind = false

	local function add(binding, x, z, halfX, halfZ, vx, vz)
		table.insert(movers, layout.WorldCollider(course, { x = x, z = z, halfX = halfX, halfZ = halfZ }, vx, vz))
		sources[#movers] = binding
	end

	local function rail(binding, part, x, elevation)
		part.CFrame = pivot * CFrame.new(x, 0.6 + elevation, near[3])
		add(binding, x, near[3], 0.18, 2.8, 0, 0)
	end

	local function updateLift(round, p, dt, active)
		local oldDeck = deckX
		local held = false
		local nearBoarded = math.abs(p.X - near[1]) <= 0.88 and math.abs(p.Z - near[3]) <= 1.12
			and math.abs(math.cos(round.pose.angle - liftHeading)) >= math.cos(math.rad(14))
		if liftPhase == "near" then
			liftClock = if active and nearBoarded then liftClock + dt else 0
			if liftClock >= 0.8 then
				liftPhase, liftClock = "crossing", 0
				cue("lift_start", lift.model:GetPivot().Position)
			end
		elseif liftPhase == "crossing" or liftPhase == "resetting" then
			local crossing = liftPhase == "crossing"
			held = crossing
			liftClock += dt
			local u = math.min(1, liftClock / TRAVEL_SECONDS)
			local ease = u * u * (3 - 2 * u)
			deckX = if crossing then scalar(near[1], far[1], ease) else scalar(far[1], near[1], ease)
			liftY = math.sin(u * math.pi) * 1.8
			if u >= 1 then
				liftPhase, liftClock, liftY = if crossing then "far" else "near", 0, 0
				if crossing then cue("lift_stop", lift.model:GetPivot().Position) end
			end
		elseif p.X > far[1] + 9 then
			-- Stay docked if the crew backs up while stepping onto the landing pier.
			liftPhase, liftClock = "resetting", 0
		end
		lift.model:PivotTo(lift.home + pivot:VectorToWorldSpace(Vector3.new(deckX - near[1], liftY, 0)))
		if liftPhase == "crossing" then
			rail(lift, nearRail, deckX - 5.45, liftY)
			rail(lift, farRail, deckX + 5.45, liftY)
		else
			rail(lift, nearRail, if liftPhase == "near" then near[1] + 5.45 else lift.spec.nearGate.x, 0)
			rail(lift, farRail, if liftPhase == "far" then far[1] - 5.45 else lift.spec.farGate.x, 0)
		end
		if held then
			local step = layout.WorldVector(course, deckX - oldDeck, 0)
			round.pose = { x = round.pose.x + step.x, z = round.pose.z + step.z, angle = round.pose.angle }
			round.drift = { x = 0, z = 0, spin = 0 }
			round.wall, round.impact = nil, nil
			round.mode = "idle"
		end
		return held
	end

	local function swing(binding, p, time, nextTime)
		local spec = binding.spec
		local heading, nextHeading = angle(spec.keys, time), angle(spec.keys, nextTime)
		local center = spec.center
		binding.drum:PivotTo(binding.drumHome * CFrame.Angles(0, -heading, 0))
		if math.abs(p.X - center[1]) > 11 or math.abs(p.Z - center[2]) > 11 then return end
		local function segment(x, z, halfX, halfZ)
			local dx, dz = rotate(x, z, heading)
			local nx, nz = rotate(x, z, nextHeading)
			local c, s = math.abs(math.cos(heading)), math.abs(math.sin(heading))
			local interval = binding.dt
			add(binding, center[1] + dx, center[2] + dz, c * halfX + s * halfZ, s * halfX + c * halfZ,
				(nx - dx) / interval, (nz - dz) / interval)
		end
		if spec.lugs then
			for _, lug in spec.lugs do segment(lug.x, lug.z, lug.halfX, lug.halfZ) end
		else
			local arm = spec.arms
			add(binding, center[1], center[2], arm.baseHalf, arm.baseHalf, 0, 0)
			for _, long in { true, false } do
				local half = if long then arm.longHalf else arm.shortHalf
				local segments = math.ceil((half - arm.baseHalf) / arm.spacing)
				for i = 1, segments do
					local distance = arm.baseHalf + (half - arm.patchHalf - arm.baseHalf) * i / segments
					for _, side in { -1, 1 } do
						segment(if long then distance * side else 0, if long then 0 else distance * side, arm.patchHalf, arm.patchHalf)
					end
				end
			end
		end
	end

	local gimmicks = {}
	function gimmicks.reset()
		liftPhase, liftClock, deckX, liftY = "near", 0, near[1], 0
		previousWind = false
		for _, binding in bindings do
			binding.lastNear = -math.huge
			binding.doorAlpha = 0
			binding.wasWarning = false
		end
	end

	function gimmicks.step(round, epoch, dt, active)
		table.clear(movers)
		table.clear(sources)
		fallingHit, windActive, windStrength = nil, false, 0
		local p = localPose(round)
		local held = updateLift(round, p, dt, active)
		for _, spec in data.gimmicks do
			local binding = bindings[spec.id]
			local time = (epoch + spec.epochOffset) % spec.period
			local nextTime = (time + dt) % spec.period
			binding.time = time
			local kind = spec.kind
			binding.dt = dt
			if kind == "npc" or kind == "shuttle" then
				local at, ahead = path(spec.path, time), path(spec.path, nextTime)
				local initial = spec.path[1].p
				local velocity = (ahead - at) / dt
				local drift = pivot:VectorToWorldSpace(Vector3.new(at.X - initial[1], 0, at.Y - initial[2]))
				binding.model:PivotTo(binding.home + drift)
				if math.abs(p.X - at.X) < 12 and math.abs(p.Z - at.Y) < 10 then
					add(binding, at.X, at.Y, spec.halfX, spec.halfZ, velocity.X, velocity.Y)
					if active and kind == "npc" and epoch - binding.lastNear > 5 and velocity.Magnitude > 1 then
						binding.lastNear = epoch
						cue(if spec.id == "StreetChild" then "npc_react_gasp" else "npc_react_confused", binding.model:GetPivot().Position)
						if spec.id == "StreetChild" then cue("car_horn_tap", binding.model:GetPivot().Position) end
					end
				end
			elseif kind == "slidingDoor" then
				local area = spec.keepOpenWhileOccupied
				local occupied = math.abs(p.X - area.x) <= area.halfX + 3.9 and math.abs(p.Z - area.z) <= area.halfZ + 1
				local target = if occupied then 1 else interpolate(spec.cycle, time, function(key) return key.alpha end, scalar)
				local before = binding.doorAlpha
				local after = before + math.clamp(target - before, -dt * 1.4, dt * 1.7)
				for _, leaf in spec.leaves do
					local closed = binding.model.PrimaryPart[leaf.closed].WorldCFrame
					local open = binding.model.PrimaryPart[leaf.opened].WorldCFrame
					local from, to = closed:Lerp(open, before), closed:Lerp(open, after)
					binding.model[leaf.name]:PivotTo(from)
					local at = pivot:PointToObjectSpace(from.Position)
					local velocity = pivot:VectorToObjectSpace((to.Position - from.Position) / dt)
					add(binding, at.X, at.Z, spec.leaf.halfZ, spec.leaf.halfX, velocity.X, velocity.Z)
				end
				binding.doorAlpha = after
			elseif kind == "rotor" or kind == "turntableColumn" then
				swing(binding, p, time, nextTime)
			elseif kind == "drop" then
				local visible = time >= spec.fallFrom and time < spec.clearAt
				local warning = time >= spec.warningFrom and time < spec.impactAt
				binding.showBody(visible)
				binding.showWarning(warning)
				if visible then
					local u = math.clamp((time - spec.fallFrom) / (spec.impactAt - spec.fallFrom), 0, 1)
					binding.model:PivotTo(binding.home + Vector3.new(0, scalar(spec.startY, spec.endY, u * u) - spec.startY, 0))
				end
				if warning and not binding.wasWarning and active and math.abs(p.X - spec.center[1]) < 13 then
					cue("lift_warning_double_beep", layout.WorldPoint(course, spec.center[1], 0, spec.center[2]))
				end
				binding.wasWarning = warning
				if time >= spec.impactAt and time < spec.clearAt then
					add(binding, spec.body.x, spec.body.z, spec.body.halfX, spec.body.halfZ, 0, 0)
					if active and time - dt < spec.impactAt then
						local spot = layout.WorldRect(course, spec.body)
						cue("site_metal_clang", Vector3.new(spot.x, 0.6, spot.z))
						local footprint = { sofa = level.sofa, carry = level.carry, walls = { spot } }
						if physics.blockingWall(footprint, round.pose) then
							local delta = Vector2.new(round.pose.x - spot.x, round.pose.z - spot.z)
							local direction = if delta.Magnitude > 0.1 then delta.Unit else Vector2.new(1, 0)
							physics.applyImpulse(round, { x = direction.X * 16, z = direction.Y * 16 }, spot)
							local impactSpeed = math.clamp((spec.startY - spec.endY) / (spec.impactAt - spec.fallFrom) * 0.9, 6, 10)
							fallingHit = { wall = binding.key, x = spot.x, z = spot.z, speed = impactSpeed, sofa = true, fresh = true, risk = HAZARD_RISK[spec.id] }
							round.bumps += 1
						end
					end
				end
			elseif kind == "wind" then
				local bands = spec.bands
				local band = bands[#bands]
				for _, candidate in bands do if time >= candidate.t then band = candidate end end
				local strength = band.force * spec.forceMultiplier
				local force = layout.WorldVector(course, band.direction[1] * strength, band.direction[2] * strength)
				local feedback = strength * WIND_FEEDBACK_SCALE
				if binding.windEffect then binding.windEffect(epoch, force.x, force.z, feedback) end
				for _, flag in binding.flags do
					flag.model:PivotTo(flag.home * CFrame.Angles(0, -math.atan2(band.direction[2], band.direction[1]), math.sin(epoch * 11) * feedback * 0.004))
				end
				local area = spec.area
				local edge = math.min(area.halfX - math.abs(p.X - area.x), area.halfZ - math.abs(p.Z - area.z))
				if active and edge > 0 and band.force > 0 and not held then
					local scale = math.clamp(edge / spec.edgeBlendStuds, 0, 1)
					local offset = spec.localOffset and spec.localOffset[1] or 0.8
					local pose = round.pose
					local point = { x = pose.x + offset * math.cos(pose.angle), z = pose.z + offset * math.sin(pose.angle) }
					physics.applyForce(round, { x = force.x * scale, z = force.z * scale }, dt, point)
					windActive, windStrength = true, math.max(windStrength, feedback * scale)
				end
			end
		end
		if windActive and not previousWind then cue("wind_gust_burst", Vector3.new(round.pose.x, 1, round.pose.z)) end
		previousWind = windActive
		return movers, held, held and liftY or 0, fallingHit
	end

	function gimmicks.contact(id)
		local source = sources[id - #level.walls]
		if source then return source.key, HAZARD_RISK[source.spec.id] or 1, source.spec.id end
		return id, 1, nil
	end

	function gimmicks.status()
		return liftPhase, windStrength
	end
	function gimmicks.windows()
		local shortcutRotor, finalRotor = bindings.ShortcutRotor, bindings.FinalRotor
		local shortcutDrop, finalDrop = bindings.ShortcutDrop, bindings.FinalDrop
		return {
			ShortcutRotor = (shortcutRotor.time or 0) < 1.3,
			FinalRotor = (finalRotor.time or 0) < 1.3,
			ShortcutDrop = (shortcutDrop.time or 0) >= shortcutDrop.spec.clearAt,
			FinalDrop = (finalDrop.time or 0) >= finalDrop.spec.clearAt,
		}
	end
	return gimmicks
end

return Gimmicks
