--!strict

local Actors = {}

export type Carrier = {
	root: BasePart,
	place: (number, number, number, number) -> (),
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

function Actors.mount(character: Model, slot: number, grips: { Attachment }, tint: Color3, offset: number): Carrier?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	if not root or not root:IsA("BasePart") or not humanoid or not head or humanoid.Health <= 0 then return nil end
	local existing = { root.Anchored, humanoid.AutoRotate }
	local walkSpeed, display = humanoid.WalkSpeed, humanoid.DisplayDistanceType
	local collision: { [BasePart]: boolean } = {}
	local animate: { [BaseScript]: boolean } = {}
	local function prepare(object: Instance)
		if object:IsA("BasePart") then
			collision[object] = object.CanCollide
			object.CanCollide = false
		elseif object.Name == "Animate" and object:IsA("BaseScript") then
			animate[object] = object.Enabled
			object.Enabled = false
		end
	end
	local added = character.DescendantAdded:Connect(prepare)
	for _, object in character:GetDescendants() do prepare(object) end
	root.Anchored = true
	humanoid.WalkSpeed, humanoid.AutoRotate = 0, false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	character:SetAttribute("CarrySide", slot)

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
	local signed = if slot == 1 then -offset else offset
	local last: CFrame? = nil
	local stride = 0
	local function place(x: number, z: number, angle: number, dt: number)
		local at = Vector3.new(x + math.cos(angle) * signed, rootY, z + math.sin(angle) * signed)
		local cf = CFrame.lookAt(at, Vector3.new(x, rootY, z))
		local velocity = if last and dt > 0 then (last.Position - at).Magnitude / dt else 0
		if cf ~= last then character:PivotTo(cf) end
		last = cf
		local nextStride = math.clamp(math.floor(velocity + 0.5), 0, 10)
		if nextStride ~= stride or character:GetAttribute("CarryWalk") == nil then
			stride = nextStride
			character:SetAttribute("CarryWalk", stride)
		end
	end

	local function release()
		added:Disconnect()
		for _, hand in hands do hand:Destroy() end
		badge:Destroy()
		for part, solid in collision do if part.Parent then part.CanCollide = solid end end
		for scriptObject, enabled in animate do if scriptObject.Parent then scriptObject.Enabled = enabled end end
		if humanoid.Parent then
			humanoid.WalkSpeed, humanoid.DisplayDistanceType = walkSpeed, display
			humanoid.AutoRotate = existing[2]
		end
		if root.Parent then root.Anchored = existing[1] end
		character:SetAttribute("CarrySide", nil)
		character:SetAttribute("CarryWalk", nil)
	end

	return { root = root, place = place, release = release }
end

return Actors
