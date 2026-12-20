--!strict

local Actors = {}

export type Carrier = {
	root: BasePart,
	place: (number, number, number, number, number, number, number, boolean) -> (),
	release: () -> (),
}

function Actors.partner(template: Model, parent: Instance): Model
	local saved = template.Archivable
	template.Archivable = true
	local clone = template:Clone()
	template.Archivable = saved
	clone.Name = "StudioPartner"
	for _, object in clone:GetDescendants() do
		if object:IsA("LuaSourceContainer") or object:IsA("IKControl") or object.Name == "CarryBadge" then object:Destroy() end
	end
	local root = clone:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then root.Anchored = false end
	clone.Parent = parent
	return clone
end

local function dress(character: Model, tint: Color3, slot: number)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local head = character:FindFirstChild("Head")
	if not torso or not torso:IsA("BasePart") or not head or not head:IsA("BasePart") then return end
	local old = character:FindFirstChild("SopaUniform")
	if old then old:Destroy() end
	local uniform = Instance.new("Folder")
	uniform.Name, uniform.Parent = "SopaUniform", character
	local function piece(name: string, base: BasePart, size: Vector3, offset: Vector3, color: Color3)
		local part = Instance.new("Part")
		part.Name, part.Size, part.Color, part.CFrame = name, size, color, base.CFrame * CFrame.new(offset)
		part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = base, part, part
		part.Parent = uniform
		return part
	end
	local cream = Color3.fromRGB(255, 229, 159)
	local ink = Color3.fromRGB(33, 44, 47)
	for _, side in { -1, 1 } do
		local z = side * (torso.Size.Z / 2 + 0.055)
		local vest = piece("Work vest", torso, Vector3.new(torso.Size.X * 0.94, torso.Size.Y * 0.88, 0.11),
			Vector3.new(0, 0, z), tint)
		for _, stripe in { -1, 1 } do
			piece("Reflective stripe", torso, Vector3.new(torso.Size.X * 0.12, torso.Size.Y * 0.84, 0.045),
				Vector3.new(stripe * torso.Size.X * 0.32, 0, z + side * 0.06), cream)
		end
		local patch = Instance.new("SurfaceGui")
		patch.Face = if side < 0 then Enum.NormalId.Front else Enum.NormalId.Back
		patch.CanvasSize, patch.LightInfluence, patch.Parent = Vector2.new(150, 110), 0.25, vest
		local letters = Instance.new("TextLabel")
		letters.BackgroundTransparency, letters.TextScaled, letters.Size = 1, true, UDim2.fromScale(0.46, 0.34)
		letters.Position, letters.Font = UDim2.fromScale(0.27, 0.13), Enum.Font.GothamBlack
		letters.Text, letters.TextColor3, letters.Parent = if slot == 1 then "A09 · A" else "A09 · B", cream, patch
	end
	piece("Crew cap", head, Vector3.new(head.Size.X * 1.04, 0.19, head.Size.Z * 1.04),
		Vector3.new(0, head.Size.Y * 0.48, 0), tint)
	piece("Crew cap brim", head, Vector3.new(head.Size.X * 0.86, 0.08, head.Size.Z * 0.63),
		Vector3.new(0, head.Size.Y * 0.42, -head.Size.Z * 0.44), ink)
end

function Actors.mount(character: Model, slot: number, grips: { Attachment }, tint: Color3, offset: number, uniform: boolean?): Carrier?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	if not root or not root:IsA("BasePart") or not humanoid or not head or humanoid.Health <= 0 then return nil end
	if uniform then dress(character, tint, slot) end
	local existing = { root.Anchored, humanoid.AutoRotate }
	local walkSpeed, display = humanoid.WalkSpeed, humanoid.DisplayDistanceType
	local collision: { [BasePart]: boolean } = {}
	local animate: { [BaseScript]: boolean } = {}
	local kinematic: { [AnimationConstraint]: boolean } = {}
	local function prepare(object: Instance)
		if object:IsA("BasePart") then
			collision[object] = object.CanCollide
			object.CanCollide = false
		elseif object.Name == "Animate" and object:IsA("BaseScript") then
			animate[object] = object.Enabled
			object.Enabled = false
		elseif object:IsA("AnimationConstraint") then
			kinematic[object] = object.IsKinematic
			object.IsKinematic = true
		end
	end
	local added = character.DescendantAdded:Connect(prepare)
	for _, object in character:GetDescendants() do prepare(object) end
	root.Anchored = true
	humanoid.WalkSpeed, humanoid.AutoRotate = 0, false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	character:SetAttribute("CarrySide", slot)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do track:Stop(0.09) end
	end

	local hands: { IKControl } = {}
	for index, side in { "Left", "Right" } do
		local upper, hand = character:FindFirstChild(side .. "UpperArm"), character:FindFirstChild(side .. "Hand")
		if upper and hand then
			local ik = Instance.new("IKControl")
			ik.Name = "CarryHand" .. side
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot, ik.EndEffector, ik.Target = upper, hand, grips[index]
			ik.SmoothTime, ik.Weight = 0.055, 1
			ik.Parent = humanoid
			table.insert(hands, ik)
		end
	end

	local badge = Instance.new("BillboardGui")
	badge.Name = "CarryBadge"
	badge.Size, badge.StudsOffsetWorldSpace = UDim2.fromOffset(24, 24), Vector3.new(0, 1.04, 0)
	badge.AlwaysOnTop, badge.LightInfluence = true, 0
	badge.Parent = head
	local mark = Instance.new("TextLabel")
	mark.Size, mark.BackgroundColor3 = UDim2.fromScale(1, 1), tint
	mark.Text, mark.TextColor3 = if slot == 1 then "A" else "B", Color3.new(1, 1, 1)
	mark.Font, mark.TextSize = Enum.Font.GothamBold, 14
	mark.Parent = badge
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = mark

	local rootY = math.max(root.Size.Y * 0.5 + humanoid.HipHeight, 2.95)
	local side = if slot == 1 then -1 else 1
	local last: CFrame? = nil
	local function motion(name: string, value: number)
		local step = math.round(value * 10) / 10
		if character:GetAttribute(name) ~= step then character:SetAttribute(name, step) end
	end
	local function place(x: number, z: number, angle: number, dt: number, lowering: number, clearance: number, elevation: number, riding: boolean)
		local signed = side * (offset + clearance)
		local height = rootY - lowering * 0.22 + elevation
		local at = Vector3.new(x + math.cos(angle) * signed, height, z + math.sin(angle) * signed)
		local cf = CFrame.lookAt(at, Vector3.new(x, height, z))
		local velocity, yaw = Vector3.zero, 0
		if last and dt > 0 and not riding then
			local delta = at - last.Position
			if delta.Magnitude < 1.5 then
				velocity = delta / dt
				local before, after = last.LookVector, cf.LookVector
				yaw = math.atan2(before.X * after.Z - before.Z * after.X, before:Dot(after)) / dt
			end
		end
		if cf ~= last then character:PivotTo(cf) end
		last = cf
		motion("CarryForward", math.clamp(velocity:Dot(cf.LookVector), -16, 16))
		motion("CarryLateral", math.clamp(velocity:Dot(cf.RightVector), -16, 16))
		motion("CarryYaw", math.clamp(yaw, -5, 5))
		motion("CarryLower", lowering)
	end

	local function release()
		added:Disconnect()
		for _, hand in hands do hand:Destroy() end
		badge:Destroy()
		for part, solid in collision do if part.Parent then part.CanCollide = solid end end
		for joint, enabled in kinematic do if joint.Parent then joint.IsKinematic = enabled end end
		for scriptObject, enabled in animate do if scriptObject.Parent then scriptObject.Enabled = enabled end end
		if humanoid.Parent then
			humanoid.WalkSpeed, humanoid.DisplayDistanceType = walkSpeed, display
			humanoid.AutoRotate = existing[2]
		end
		if root.Parent then
			root.Anchored = existing[1]
			root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end
		character:SetAttribute("CarrySide", nil)
		for _, name in { "CarryForward", "CarryLateral", "CarryYaw", "CarryLower" } do character:SetAttribute(name, nil) end
	end

	return { root = root, place = place, release = release }
end

return Actors
