--!strict

type Link = { root: BasePart, detach: () -> () }

local CarryRig = {}

function CarryRig.new(hull: BasePart, grips: { Attachment })
	local center = Instance.new("Attachment")
	center.Name = "Balance center"
	center.Parent = hull
	local support = Instance.new("VectorForce")
	support.Attachment0 = center
	support.RelativeTo = Enum.ActuatorRelativeTo.World
	support.ApplyAtCenterOfMass = true
	support.Parent = hull
	local balance = Instance.new("AlignOrientation")
	balance.Attachment0 = center
	balance.Mode = Enum.OrientationAlignmentMode.OneAttachment
	balance.MaxTorque = 1650
	balance.Responsiveness = 7
	balance.Enabled = false
	balance.Parent = hull

	local links: { [number]: Link? } = {}
	local function detach(slot: number)
		local link = links[slot]
		if link then
			links[slot] = nil
			link.detach()
		end
	end

	local function attach(slot: number, root: BasePart, humanoid: Humanoid?)
		detach(slot)
		local harness = Instance.new("Attachment")
		harness.Name = "CarryHarness"
		harness.Position = Vector3.new(0, -0.47, 0)
		harness.Parent = root
		local spring = Instance.new("SpringConstraint")
		spring.Name = "Carry suspension " .. slot
		spring.Attachment0, spring.Attachment1 = grips[slot], harness
		spring.FreeLength, spring.Stiffness, spring.Damping = 1.35, 940, 90
		spring.MaxForce = 1450
		spring.Parent = hull
		local rope = Instance.new("RopeConstraint")
		rope.Name = "Carry tether " .. slot
		rope.Attachment0, rope.Attachment1 = grips[slot], harness
		rope.Length, rope.Thickness, rope.Visible = 3.75, 0.075, true
		rope.Parent = hull

		local previousSpeed: number? = nil
		local ik: IKControl? = nil
		if humanoid then
			previousSpeed = humanoid.WalkSpeed
			humanoid.WalkSpeed = 13.5
			local character = humanoid.Parent
			local upperArm = character and character:FindFirstChild("RightUpperArm")
			local hand = character and character:FindFirstChild("RightHand")
			if upperArm and hand then
				local control = Instance.new("IKControl")
				control.Name = "CarryHand"
				control.Type = Enum.IKControlType.Position
				control.ChainRoot, control.EndEffector, control.Target = upperArm, hand, grips[slot]
				control.SmoothTime, control.Weight = 0.095, 0.85
				control.Parent = humanoid
				ik = control
			end
		end
		links[slot] = {
			root = root,
			detach = function()
				rope:Destroy()
				spring:Destroy()
				harness:Destroy()
				if ik then ik:Destroy() end
				if humanoid and humanoid.Parent and previousSpeed then humanoid.WalkSpeed = previousSpeed end
			end,
		}
		hull:SetNetworkOwner(nil)
	end

	local function update()
		local a, b = links[1], links[2]
		local fraction = if a and b then 0.42 elseif a or b then 0.16 else 0
		-- An anchored assembly reports infinite mass, so zero times mass is not safe.
		support.Force = if fraction == 0 or hull.Anchored then Vector3.zero else Vector3.new(0, fraction * hull.AssemblyMass * workspace.Gravity, 0)
		balance.Enabled = a ~= nil and b ~= nil and not hull.Anchored
		if a and b then
			local delta = b.root.Position - a.root.Position
			local planar = Vector2.new(delta.X, delta.Z)
			if planar.Magnitude > 2 then
				local yaw = math.atan2(-delta.Z, delta.X)
				local pitch = math.atan2(math.clamp(delta.Y, -3.3, 3.3), planar.Magnitude)
				balance.CFrame = CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, pitch)
			end
		end
	end

	local function hop(slot: number, synced: boolean)
		local vertical = hull.AssemblyLinearVelocity.Y
		local kick = math.clamp(11, 0, math.max(0, 41 - vertical))
		hull:ApplyImpulseAtPosition(Vector3.new(0, hull.AssemblyMass * kick, 0), grips[slot].WorldPosition)
		if synced then
			local boost = math.clamp(18, 0, math.max(0, 43 - vertical - kick))
			hull:ApplyImpulse(Vector3.new(0, hull.AssemblyMass * boost, 0))
		end
	end

	return { attach = attach, detach = detach, update = update, hop = hop }
end

return CarryRig
