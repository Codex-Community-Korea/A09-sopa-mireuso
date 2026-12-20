--!strict

local Board = {}

local INK = Color3.fromRGB(35, 48, 64)
local GRID = Color3.fromRGB(218, 226, 229)
local TILE = Color3.fromRGB(248, 242, 225)
local MINT = Color3.fromRGB(17, 132, 111)
local CORAL = Color3.fromRGB(205, 66, 44)
local WOOD = Color3.fromRGB(101, 54, 48)
local FABRIC = Color3.fromRGB(190, 83, 51)
local CUSHION = Color3.fromRGB(239, 139, 89)
local WHITE = Color3.fromRGB(255, 250, 235)
local ALERT = Color3.fromRGB(231, 104, 66)

type Rect = { x: number, z: number, halfX: number, halfZ: number }
type Point = { x: number, z: number }
type Level = {
	start: Point,
	sofa: { halfLength: number, halfDepth: number, gripOffset: number },
	goal: Rect,
	walls: { Rect },
	firstParcel: number,
	floors: { Rect },
	turnMarker: Point,
	lastTurn: Point,
	firstDetour: Point,
	secondDetour: Point,
}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local object = Instance.new("Part")
	object.Name = name
	object.Size = size
	object.CFrame = cf
	object.Color = color
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	object.Anchored = true
	object.CanCollide = false
	object.CanTouch = false
	object.CanQuery = false
	object.CastShadow = false
	object.Parent = parent
	return object
end

local function tile(parent: Instance, name: string, rect: Rect, y: number, height: number, color: Color3): Part
	return part(parent, name, Vector3.new(rect.halfX * 2, height, rect.halfZ * 2), CFrame.new(rect.x, y, rect.z), color)
end

local function outline(parent: Instance, rect: Rect, y: number, stroke: number, color: Color3)
	for _, sign in { -1, 1 } do
		tile(parent, "Marking", { x = rect.x, z = rect.z + rect.halfZ * sign, halfX = rect.halfX, halfZ = stroke }, y, 0.025, color)
		tile(parent, "Marking", { x = rect.x + rect.halfX * sign, z = rect.z, halfX = stroke, halfZ = rect.halfZ }, y, 0.025, color)
	end
end

local function textOnTop(surface: Part, caption: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(400, 100)
	gui.LightInfluence = 0
	gui.Parent = surface
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBold
	label.Text = caption
	label.TextScaled = true
	label.Parent = gui
end

local function sign(parent: Instance, x: number, z: number, width: number, caption: string, color: Color3)
	textOnTop(tile(parent, "Floor sign", { x = x, z = z, halfX = width / 2, halfZ = 0.38 }, 0.067, 0.025, color), caption, WHITE)
end

function Board.create(level: Level)
	local scenery = Instance.new("Folder")
	scenery.Name = "SofaBoard"
	scenery.Parent = workspace

	part(scenery, "Backdrop", Vector3.new(600, 1, 600), CFrame.new(0, -0.89, 0), Color3.fromRGB(234, 239, 241))
	for line = -51, 51, 3 do
		part(scenery, "Grid", Vector3.new(0.025, 0.02, 110), CFrame.new(line, -0.375, -22), GRID)
		part(scenery, "Grid", Vector3.new(110, 0.02, 0.025), CFrame.new(0, -0.375, line - 22), GRID)
	end

	for index, rect in level.floors do
		tile(scenery, "Floor edge", rect, -0.17, 0.34, Color3.fromRGB(182, 173, 150))
		tile(scenery, "Floor", rect, -0.045, 0.10, if index % 2 == 0 then TILE else Color3.fromRGB(244, 234, 210))
	end

	local wallCaps: { Part } = {}
	local wallColors: { Color3 } = {}
	for index, rect in level.walls do
		local isParcel = index >= level.firstParcel
		local base = if isParcel then Color3.fromRGB(139, 92, 53) else INK
		local cap = if isParcel then Color3.fromRGB(204, 151, 85) else Color3.fromRGB(82, 103, 122)
		tile(scenery, if isParcel then "Parcel stack" else "Wall", rect, 0.7, 1.4, base)
		wallColors[index] = cap
		wallCaps[index] = tile(scenery, "Contact surface", rect, 1.42, 0.10, cap)
		if isParcel then
			for stripe = -1, 1 do
				tile(scenery, "Packing tape", { x = rect.x + stripe * rect.halfX * 0.64, z = rect.z, halfX = 0.10, halfZ = rect.halfZ }, 1.478, 0.014, Color3.fromRGB(247, 213, 144))
			end
		end
	end

	local truck = { x = -13.2, z = 0, halfX = 3.8, halfZ = 2.82 }
	tile(scenery, "Truck bed", truck, 0.03, 0.05, Color3.fromRGB(208, 225, 230))
	outline(scenery, truck, 0.064, 0.052, Color3.fromRGB(100, 126, 141))
	part(scenery, "Truck cab", Vector3.new(2.65, 1.45, 5.54), CFrame.new(-18.9, 0.57, 0), Color3.fromRGB(49, 111, 139))
	part(scenery, "Windscreen", Vector3.new(0.65, 0.12, 4.8), CFrame.new(-19.66, 1.33, 0), Color3.fromRGB(160, 202, 213))
	for _, z in { -2.91, 2.91 } do
		for _, x in { -19.1, -15.45 } do
			part(scenery, "Truck wheel", Vector3.new(1.22, 0.42, 0.54), CFrame.new(x, 0.07, z), INK)
		end
	end

	local goal = level.goal
	tile(scenery, "Delivery mat", goal, 0.022, 0.028, Color3.fromRGB(183, 223, 204))
	outline(scenery, goal, 0.055, 0.047, MINT)
	sign(scenery, goal.x, goal.z - 2.24, 4.0, "소파 자리 · TV 방향 ↑", MINT)
	part(scenery, "TV cabinet", Vector3.new(7.0, 0.72, 0.73), CFrame.new(goal.x, 0.58, -49.55), WOOD)
	local tv = part(scenery, "TV", Vector3.new(5.3, 0.19, 0.86), CFrame.new(goal.x, 1.54, -49.55), INK)
	textOnTop(tv, "TV", WHITE)
	for _, offset in { -3.15, 3.15 } do
		part(scenery, "Speaker", Vector3.new(0.57, 0.28, 0.65), CFrame.new(goal.x + offset, 1.58, -49.55), Color3.fromRGB(82, 103, 122))
	end
	local start = level.start
	sign(scenery, start.x, start.z + 2.03, 3.65, "소파 미르소 · 이삿짐 트럭", INK)
	local marker = level.turnMarker
	outline(scenery, { x = marker.x, z = marker.z, halfX = level.sofa.halfLength, halfZ = level.sofa.halfDepth }, 0.04, 0.03, MINT)
	sign(scenery, marker.x, marker.z + 2.05, 3.15, "B 쪽을 돌려요", MINT)
	local lastTurn = level.lastTurn
	outline(scenery, { x = lastTurn.x, z = lastTurn.z, halfX = level.sofa.halfDepth, halfZ = level.sofa.halfLength }, 0.04, 0.03, MINT)
	sign(scenery, lastTurn.x + 3.04, lastTurn.z + 0.06, 3.2, "A 쪽을 돌려요", MINT)
	local detour = level.firstDetour
	sign(scenery, detour.x, detour.z, 2.8, "오른쪽으로 →", MINT)
	detour = level.secondDetour
	sign(scenery, detour.x, detour.z, 2.8, "← 왼쪽으로", MINT)
	local dash = Color3.fromRGB(185, 173, 149)
	for x = -7.3, -2.0, 1.35 do
		tile(scenery, "Lane marking", { x = x, z = 0, halfX = 0.29, halfZ = 0.035 }, 0.04, 0.028, dash)
	end
	for z = -15.8, -4.3, 1.4 do
		tile(scenery, "Lane marking", { x = -0.5, z = z, halfX = 0.035, halfZ = 0.29 }, 0.04, 0.028, dash)
	end

	local sofa = Instance.new("Model")
	sofa.Name = "Sofa"
	local fullLength, fullDepth = level.sofa.halfLength * 2, level.sofa.halfDepth * 2
	local body = part(sofa, "Body", Vector3.new(fullLength, 0.52, fullDepth), CFrame.new(0, 0.44, 0), WOOD)
	body.PivotOffset = CFrame.new(0, -0.44, 0)
	sofa.PrimaryPart = body
	part(sofa, "Seat base", Vector3.new(fullLength - 0.08, 0.42, fullDepth - 0.06), CFrame.new(0, 0.79, 0), FABRIC)
	part(sofa, "Back", Vector3.new(fullLength - 0.1, 0.70, 0.49), CFrame.new(0, 1.17, -level.sofa.halfDepth + 0.27), FABRIC)
	for seat = -1, 1 do
		local seatWidth = (fullLength - 1.28) / 3
		part(sofa, "Seat cushion", Vector3.new(seatWidth - 0.055, 0.26, fullDepth - 0.66), CFrame.new(seat * seatWidth, 1.09, 0.23), CUSHION)
		part(sofa, "Back cushion", Vector3.new(seatWidth - 0.06, 0.36, 0.36), CFrame.new(seat * seatWidth, 1.36, -0.62), CUSHION)
	end
	local grips: { Part } = {}
	for index, sign in { -1, 1 } do
		part(sofa, "Armrest", Vector3.new(0.61, 0.62, fullDepth - 0.12), CFrame.new(sign * (level.sofa.halfLength - 0.36), 1.13, 0), FABRIC)
		local color = if index == 1 then CORAL else MINT
		local x = sign * level.sofa.gripOffset
		grips[index] = part(sofa, "Grip " .. index, Vector3.new(0.84, 0.12, 0.76), CFrame.new(x, 1.53, 0), color)
		textOnTop(grips[index], if index == 1 then "A" else "B", WHITE)
	end
	sofa.Parent = scenery

	local shownWall: number? = nil
	local shownAnchor: number? = nil
	local shownPose: CFrame? = nil
	local function update(x: number, z: number, angle: number, blockedWall: number?, anchor: number?)
		local pose = CFrame.new(x, 0, z) * CFrame.Angles(0, -angle, 0)
		if pose ~= shownPose then
			sofa:PivotTo(pose)
			shownPose = pose
		end
		if blockedWall ~= shownWall then
			if shownWall then wallCaps[shownWall].Color = wallColors[shownWall] end
			if blockedWall then wallCaps[blockedWall].Color = ALERT end
			shownWall = blockedWall
		end
		if anchor ~= shownAnchor then
			if shownAnchor then grips[shownAnchor].Material = Enum.Material.SmoothPlastic end
			if anchor then grips[anchor].Material = Enum.Material.Neon end
			shownAnchor = anchor
		end
	end

	return update
end

return Board
