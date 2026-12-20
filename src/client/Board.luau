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
type Level = {
	start: { x: number, z: number },
	sofa: { halfLength: number, halfDepth: number, gripOffset: number },
	goal: Rect,
	walls: { Rect },
	floors: { Rect },
	turnMarker: { x: number, z: number },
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

function Board.create(level: Level)
	local scenery = Instance.new("Folder")
	scenery.Name = "SofaBoard"
	scenery.Parent = workspace

	part(scenery, "Backdrop", Vector3.new(600, 1, 600), CFrame.new(0, -0.89, 0), Color3.fromRGB(234, 239, 241))
	for line = -36, 36, 3 do
		part(scenery, "Grid", Vector3.new(0.025, 0.02, 84), CFrame.new(line, -0.375, -9), GRID)
		part(scenery, "Grid", Vector3.new(84, 0.02, 0.025), CFrame.new(0, -0.375, line - 9), GRID)
	end

	for index, rect in level.floors do
		tile(scenery, "Floor edge", rect, -0.17, 0.34, Color3.fromRGB(182, 173, 150))
		tile(scenery, "Floor", rect, -0.045, 0.10, if index % 2 == 0 then TILE else Color3.fromRGB(244, 234, 210))
	end

	local wallCaps: { Part } = {}
	for index, rect in level.walls do
		tile(scenery, "Wall", rect, 0.7, 1.4, INK)
		wallCaps[index] = tile(scenery, "Wall cap", rect, 1.42, 0.10, Color3.fromRGB(82, 103, 122))
	end

	local goal = level.goal
	tile(scenery, "Delivery mat", goal, 0.022, 0.028, Color3.fromRGB(183, 223, 204))
	outline(scenery, goal, 0.055, 0.047, MINT)
	textOnTop(tile(scenery, "Delivery sign", { x = goal.x, z = goal.z - 2.95, halfX = 1.72, halfZ = 0.4 }, 0.07, 0.025, MINT), "도착 구역", WHITE)
	local start = level.start
	outline(scenery, { x = start.x, z = start.z, halfX = level.sofa.halfLength, halfZ = level.sofa.halfDepth }, 0.04, 0.025, Color3.fromRGB(179, 157, 124))
	textOnTop(tile(scenery, "Start sign", { x = start.x, z = start.z + 2.05, halfX = 1.0, halfZ = 0.31 }, 0.06, 0.03, INK), "출발", WHITE)
	local marker = level.turnMarker
	outline(scenery, { x = marker.x, z = marker.z, halfX = level.sofa.halfLength, halfZ = level.sofa.halfDepth }, 0.04, 0.03, MINT)
	textOnTop(tile(scenery, "Turn sign", { x = marker.x, z = marker.z + 2.05, halfX = 1.57, halfZ = 0.34 }, 0.06, 0.03, MINT), "여기서 회전", WHITE)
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
	local wallColor = Color3.fromRGB(82, 103, 122)
	local function update(x: number, z: number, angle: number, blockedWall: number?, anchor: number?)
		sofa:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, -angle, 0))
		if blockedWall ~= shownWall then
			if shownWall then wallCaps[shownWall].Color = wallColor end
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
