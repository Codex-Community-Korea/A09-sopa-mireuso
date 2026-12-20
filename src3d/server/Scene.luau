--!strict

local Lighting = game:GetService("Lighting")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("CarryShared")
local Route = require(shared.Route)
local Motion = require(shared.CarryMotion)

local Scene = {}
local INK = Color3.fromRGB(33, 48, 62)
local BLUE = Color3.fromRGB(56, 109, 133)
local CREAM = Color3.fromRGB(248, 238, 214)
local SILL = Color3.fromRGB(245, 191, 68)
local WOOD = Color3.fromRGB(162, 110, 72)
local TEAL = Color3.fromRGB(32, 158, 130)
local CORAL = Color3.fromRGB(225, 94, 65)

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, solid: boolean): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Anchored = true
	p.CanCollide = solid
	p.CanTouch = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function banner(adornee: BasePart, message: string, tint: Color3, width: number, distance: number, y: number)
	local gui = Instance.new("BillboardGui")
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(width, 35)
	gui.StudsOffsetWorldSpace = Vector3.new(0, y, 0)
	gui.MaxDistance = distance
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Parent = adornee
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = tint
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.Size = UDim2.fromScale(1, 1)
	label.Text = message
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = label
end

function Scene.startFrame(): CFrame
	return CFrame.new(Route.start.x, Route.start.y, Route.start.z)
end

function Scene.create()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.1
	Lighting.Ambient = Color3.fromRGB(125, 125, 129)
	Lighting.OutdoorAmbient = Color3.fromRGB(142, 146, 149)

	local world = Instance.new("Folder")
	world.Name = "DeliverySet"
	world.Parent = workspace
	local blockers = Instance.new("Folder")
	blockers.Name = "SofaBlockers"
	blockers.Parent = world
	block(world, "Surroundings", Vector3.new(160, 1, 85), CFrame.new(4, -1.1, 0), Color3.fromRGB(170, 191, 194), true)
	block(world, "Truck bed", Vector3.new(16.5, 0.5, 14.6), CFrame.new(-17.1, -0.25, 0), BLUE, true)
	block(world, "Yard floor", Vector3.new(25, 0.5, 11), CFrame.new(3.5, -0.25, 0), CREAM, true)
	local ramp = Route.ramp
	local slope = math.atan2(ramp.rise, ramp.run)
	local rampFrame = CFrame.new(ramp.x + ramp.run / 2, ramp.rise / 2, 0)
		* CFrame.Angles(0, 0, slope) * CFrame.new(0, -0.26, 0)
	local rampLength = math.sqrt(ramp.run ^ 2 + ramp.rise ^ 2)
	block(world, "Loading ramp", Vector3.new(rampLength, 0.52, ramp.width), rampFrame, BLUE, true).Material = Enum.Material.DiamondPlate
	for _, z in { -4.9, 4.9 } do
		block(world, "Ramp trim", Vector3.new(rampLength, 0.045, 0.16), rampFrame * CFrame.new(0, 0.275, z), SILL, false)
	end
	block(world, "Living floor", Vector3.new(15.1, 0.5, 17.5), CFrame.new(31.55, 1.95, 0), Color3.fromRGB(222, 189, 151), true).Material = Enum.Material.WoodPlanks

	for _, spec in Route.blockers do
		local size = Vector3.new(spec.sx, spec.sy, spec.sz)
		local at = CFrame.new(spec.x, spec.y, spec.z)
		local material = if spec.kind == "sill" then SILL elseif spec.kind == "crate" then WOOD else INK
		local p = block(blockers, spec.name, size, at, material, true)
		p.CanTouch = true
		if spec.kind == "crate" then
			for z = -1, 1 do
				block(world, "Packing tape", Vector3.new(size.X + 0.025, 0.035, 0.21), at * CFrame.new(0, size.Y / 2, z * 1.35), CREAM, false)
			end
			banner(p, "이건 우리 짐 아닌데요?", INK, 171, 21, 1.95)
		elseif spec.kind == "sill" then
			for z = -4, 4 do
				block(world, "Caution stripe", Vector3.new(size.X, 0.022, 0.3), at * CFrame.new(0, size.Y / 2, z), INK, false)
			end
			banner(p, "셋에 같이 점프!", INK, 158, 21, 2.7)
		else
			block(world, "Wall cap", Vector3.new(size.X, 0.18, size.Z), at * CFrame.new(0, size.Y / 2 - 0.09, 0), BLUE, false)
		end
	end

	local goal = Route.goal
	local rug = block(world, "Placement Rug", Vector3.new(goal.halfX * 2, 0.055, goal.halfZ * 2), CFrame.new(goal.x, goal.y + 0.028, goal.z), TEAL, false)
	for _, side in { -1, 1 } do
		block(world, "Rug seam", Vector3.new(0.085, 0.025, goal.halfZ * 2), rug.CFrame * CFrame.new(side * (goal.halfX - 0.11), 0.035, 0), CREAM, false)
		block(world, "Rug seam", Vector3.new(goal.halfX * 2, 0.025, 0.085), rug.CFrame * CFrame.new(0, 0.035, side * (goal.halfZ - 0.11)), CREAM, false)
	end
	banner(rug, "고객님: 초록 러그에 내려주세요!", INK, 238, 24, 3.7)
	block(world, "Media console", Vector3.new(1.35, 0.9, 7.6), CFrame.new(37.05, 2.65, 0), WOOD, true)
	block(world, "Television shell", Vector3.new(0.25, 2.9, 5.6), CFrame.new(37.3, 4.75, 0), INK, true)
	block(world, "Television screen", Vector3.new(0.035, 2.6, 5.25), CFrame.new(37.15, 4.75, 0), BLUE, false)
	block(world, "Truck cab", Vector3.new(4.0, 5.3, 9.2), CFrame.new(-27.5, 2.34, 0), BLUE, true)
	local truckSign = block(world, "Truck sign", Vector3.new(0.18, 1.3, 7.2), CFrame.new(-25.955, 4.12, 0), INK, false)
	banner(truckSign, "소파 미르소 이삿짐센터", INK, 204, 40, 0.5)
	for x = -21, 14, 4 do
		if math.abs(x - Route.sillX) > 1.5 then
			block(world, "Floor stripe", Vector3.new(1.8, 0.02, 0.12), CFrame.new(x, 0.012, -4.1), SILL, false)
		end
	end

	local spawns: { SpawnLocation } = {}
	for slot, point in Route.spawn do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "MoverSpawn" .. slot
		spawn.Size = Vector3.new(3, 0.12, 3)
		spawn.CFrame = CFrame.lookAt(Vector3.new(point.x, 0.06, point.z), Vector3.new(point.x + 2, 0.06, point.z))
		spawn.Transparency, spawn.Anchored, spawn.CanCollide = 1, true, false
		spawn.Neutral, spawn.Duration = true, 0
		spawn.Parent = world
		spawns[slot] = spawn
	end

	local sofa = Instance.new("Model")
	sofa.Name = "DeliverySofa"
	local hull = block(sofa, "Physics hull", Vector3.new(Motion.halfLength * 2, Motion.halfHeight * 2, Motion.halfDepth * 2), CFrame.identity, INK, true)
	hull.Transparency = 1
	hull.CanTouch = true
	hull.CastShadow = false
	hull.CustomPhysicalProperties = PhysicalProperties.new(0.30, 0.26, 0.10, 3, 1)
	sofa.PrimaryPart = hull
	block(sofa, "Frame", Vector3.new(6.8, 0.59, 2.46), CFrame.new(0, -0.51, 0), Color3.fromRGB(108, 47, 41), false)
	local fabric = Color3.fromRGB(188, 73, 57)
	local cushion = Color3.fromRGB(237, 132, 96)
	block(sofa, "Back", Vector3.new(6.54, 1.64, 0.49), CFrame.new(0, 0.2, -0.96), fabric, false)
	for index = -1, 1 do
		block(sofa, "Cushion", Vector3.new(1.77, 0.36, 1.61), CFrame.new(index * 1.85, -0.04, 0.12), cushion, false)
		block(sofa, "Back cushion", Vector3.new(1.78, 1.06, 0.39), CFrame.new(index * 1.85, 0.34, -0.64), cushion, false)
	end
	local grips: { Attachment } = {}
	local handles: { Part } = {}
	for slot, sign in { -1, 1 } do
		block(sofa, "Armrest", Vector3.new(0.55, 0.98, 2.22), CFrame.new(sign * 3.11, 0.03, 0), fabric, false)
		for _, z in { -0.83, 0.83 } do
			block(sofa, "Sofa leg", Vector3.new(0.26, 0.34, 0.26), CFrame.new(sign * 2.93, -0.85, z), INK, false)
		end
		local color = if slot == 1 then CORAL else TEAL
		local handle = block(sofa, "Carry Handle " .. slot, Vector3.new(0.48, 0.23, 0.8), CFrame.new(sign * Motion.handleOffset, 0.18, 0), color, false)
		local grip = Instance.new("Attachment")
		grip.Name = "HandTarget"
		grip.Parent = handle
		banner(handle, if slot == 1 then "A · 주황 손잡이" else "B · 초록 손잡이", color, 127, 15, 1.05)
		handles[slot], grips[slot] = handle, grip
	end
	sofa.Parent = world
	sofa:PivotTo(Scene.startFrame())
	for _, child in sofa:GetChildren() do
		if child:IsA("BasePart") and child ~= hull then
			child.Massless, child.CanQuery = true, false
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = hull, child
			weld.Parent = hull
			child.Anchored = false
		end
	end
	hull.Anchored = false
	hull:SetNetworkOwner(nil)
	return { sofa = sofa, hull = hull, grips = grips, handles = handles, blockers = blockers, spawns = spawns, rug = rug }
end

return Scene
