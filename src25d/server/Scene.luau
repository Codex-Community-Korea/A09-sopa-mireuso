--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local shared = ReplicatedStorage:WaitForChild("Carry25Rules")
local Route = require(shared.Route)
local IntroVisuals = require(script.Parent.IntroVisuals)

local Scene = {}
Scene.colors = { Color3.fromRGB(213, 101, 38), Color3.fromRGB(18, 131, 109) }
local INK = Color3.fromRGB(39, 53, 66)
local RIM = Color3.fromRGB(93, 113, 127)
local CREAM = Color3.fromRGB(243, 230, 203)
local WHITE = Color3.fromRGB(255, 251, 238)

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, solid: boolean): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = name, size, cf, color
	part.Anchored, part.CanCollide, part.CanTouch = true, solid, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function floorSign(parent: Instance, x: number, z: number, width: number, text: string, color: Color3)
	local plate = block(parent, text, Vector3.new(width, 0.04, 0.73), CFrame.new(x, 0.052, z), color, false)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.CanvasSize, gui.LightInfluence = Enum.NormalId.Top, Vector2.new(360, 90), 0
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.TextColor3, label.TextScaled = 1, WHITE, true
	label.Font, label.Text, label.Size = Enum.Font.GothamBold, text, UDim2.fromScale(1, 1)
	label.Parent = gui
	return plate, gui
end

function Scene.create(story: boolean)
	Lighting.ClockTime = 15
	Lighting.Brightness = 1.8
	Lighting.Ambient = Color3.fromRGB(145, 145, 145)
	Lighting.OutdoorAmbient = Color3.fromRGB(137, 137, 137)
	local world = Instance.new("Folder")
	world.Name, world.Parent = "TopdownDelivery", workspace
	block(world, "Backdrop", Vector3.new(200, 0.6, 180), CFrame.new(0, -0.84, 0), Color3.fromRGB(218, 228, 231), true)
	for index = -14, 14 do
		local offset = index * 3
		local color = Color3.fromRGB(207, 219, 222)
		block(world, "Grid", Vector3.new(0.021, 0.013, 90), CFrame.new(offset, -0.528, -9), color, false)
		block(world, "Grid", Vector3.new(90, 0.013, 0.021), CFrame.new(0, -0.528, offset - 9), color, false)
	end
	for index, area in Route.floors do
		local color = if index == #Route.floors then Color3.fromRGB(230, 203, 165) else CREAM
		block(world, "Floor", Vector3.new(area.halfX * 2, 0.35, area.halfZ * 2), CFrame.new(area.x, -0.175, area.z), color, true)
	end
	local wallTops: { Part } = {}
	local walls = table.clone(Route.walls)
	local gateIndex: number? = nil
	if story then
		local function rect(x: number, z: number, halfX: number, halfZ: number)
			return { x = x, z = z, halfX = halfX, halfZ = halfZ }
		end
		walls[7] = rect(-4.05, -25.76, 0.85, 0.26)
		table.insert(walls, rect(4.31, -25.76, 1.11, 0.26))
		walls[3] = rect(-16.1, -3.46, 1.1, 0.26)
		table.insert(walls, rect(-7.525, -3.46, 4.875, 0.26))
		table.insert(walls, rect(-13.7, -3.46, 1.3, 0.26))
		gateIndex = #walls
	end
	local returnGate: Part? = nil
	for index, area in walls do
		local dock = index == Route.intro.dockStop
		local height = if dock then 0.34 else 1.65
		local wall = block(world, if dock then "Loading stop" else "Wall", Vector3.new(area.halfX * 2, height, area.halfZ * 2), CFrame.new(area.x, height / 2, area.z), INK, true)
		wall:SetAttribute("CollisionWallIndex", index)
		local cap = block(world, "Wall cap", Vector3.new(area.halfX * 2, 0.11, area.halfZ * 2), CFrame.new(area.x, height + 0.01, area.z), if dock then Color3.fromRGB(196, 142, 69) else RIM, false)
		wallTops[index] = cap
		cap:SetAttribute("FloorStop", dock)
		if index == gateIndex then returnGate = wall end
	end
	local goal = Route.goal
	if not story then
		block(world, "Delivery rug", Vector3.new(goal.halfX * 2, 0.036, goal.halfZ * 2), CFrame.new(goal.x, 0.02, goal.z), Color3.fromRGB(164, 214, 193), false)
		for _, side in { -1, 1 } do
			block(world, "Rug seam", Vector3.new(0.10, 0.02, goal.halfZ * 2), CFrame.new(goal.x + side * (goal.halfX - 0.08), 0.046, goal.z), Scene.colors[2], false)
			block(world, "Rug seam", Vector3.new(goal.halfX * 2, 0.02, 0.10), CFrame.new(goal.x, 0.046, goal.z + side * (goal.halfZ - 0.08)), Scene.colors[2], false)
		end
		floorSign(world, goal.x, goal.z - 3.05, 2.95, "배송 위치", Scene.colors[2])
	end
	floorSign(world, Route.start.x, 2.12, 3.28, "소파 미르소", INK)
	floorSign(world, Route.turnMarker.x, 2.05, 2.95, "여기서 회전", Scene.colors[2])
	for x = -8.1, 1.3, 1.32 do
		block(world, "Lane dash", Vector3.new(0.56, 0.018, 0.09), CFrame.new(x, 0.014, 0), Color3.fromRGB(170, 143, 103), false)
	end

	local couch = Instance.new("Model")
	couch.Name, couch.Parent = "DeliverySofa", world
	local frame = block(couch, "Sofa frame", Vector3.new(6.6, 0.43, 2.30), CFrame.new(0, 0.79, 0), Color3.fromRGB(95, 51, 42), false)
	frame.PivotOffset = CFrame.new(0, -0.79, 0)
	couch.PrimaryPart = frame
	local fabric, cushion = Color3.fromRGB(185, 75, 50), Color3.fromRGB(231, 127, 83)
	block(couch, "Seat base", Vector3.new(6.43, 0.47, 2.19), CFrame.new(0, 1.06, 0), fabric, false)
	block(couch, "Back", Vector3.new(6.47, 1.03, 0.49), CFrame.new(0, 1.53, 0.89), fabric, false)
	for seat = -1, 1 do
		block(couch, "Seat cushion", Vector3.new(1.73, 0.24, 1.67), CFrame.new(seat * 1.77, 1.39, -0.12), cushion, false)
		block(couch, "Back cushion", Vector3.new(1.73, 0.65, 0.26), CFrame.new(seat * 1.77, 1.61, 0.65), cushion, false)
	end
	local grips: { { Attachment } } = {}
	for slot, side in { -1, 1 } do
		block(couch, "Armrest", Vector3.new(0.59, 0.7, 2.16), CFrame.new(side * 2.98, 1.45, 0), fabric, false)
		local handle = block(couch, "Grip " .. slot, Vector3.new(0.49, 0.16, 1.07), CFrame.new(side * Route.sofa.gripOffset, 1.95, 0), Scene.colors[slot], false)
		local hands = {}
		for hand, offset in { 0.38, -0.38 } do
			local grip = Instance.new("Attachment")
			grip.Position = Vector3.new(0, 0.10, offset * side)
			grip.Parent = handle
			hands[hand] = grip
		end
		grips[slot] = hands
	end
	local intro = IntroVisuals.create(world, couch, story)
	local checkoutArea = Route.checkout
	local counter = block(world, "Checkout area", Vector3.new(checkoutArea.halfX * 2, 0.035, checkoutArea.halfZ * 2),
		CFrame.new(checkoutArea.x, 0.022, checkoutArea.z), Color3.fromRGB(167, 217, 186), false)
	local counterSign, counterText = floorSign(world, checkoutArea.x, checkoutArea.z, 3.75, "고객 확인 · E", Scene.colors[2])
	local function showCheckout(visible: boolean)
		counter.Transparency, counterSign.Transparency = if visible then 0.15 else 1, if visible then 0 else 1
		counterText.Enabled = visible
	end
	local function openReturn(open: boolean)
		if returnGate and gateIndex then
			returnGate.CanCollide, returnGate.Transparency = not open, if open then 1 else 0
			wallTops[gateIndex].Transparency = returnGate.Transparency
		end
	end
	showCheckout(false)
	local deliveredBody = block(world, "Delivered sofa collider", Vector3.new(Route.sofa.halfLength * 2, 1.5, Route.sofa.halfDepth * 2),
		CFrame.identity, INK, false)
	deliveredBody.Transparency, deliveredBody.CanQuery = 1, false
	local activeWall: number? = nil
	local function render(x: number, z: number, angle: number, wall: number?, lowering: number, elevation: number)
		local rotation = CFrame.Angles(0, -angle, 0)
		couch:PivotTo(CFrame.new(x, elevation - 0.55 * lowering, z) * rotation)
		local placed = lowering >= 1
		if placed then deliveredBody.CFrame = CFrame.new(x, elevation + 0.75, z) * rotation end
		deliveredBody.CanCollide = placed
		deliveredBody.CanQuery = placed
		if wall ~= activeWall then
			if activeWall and wallTops[activeWall] then
				local cap = wallTops[activeWall]
				cap.Color = if cap:GetAttribute("FloorStop") then Color3.fromRGB(196, 142, 69) else RIM
			end
			if wall and wallTops[wall] then wallTops[wall].Color = Scene.colors[1] end
			activeWall = wall
		end
	end
	return { world = world, model = couch, grips = grips, walls = walls, render = render, damage = intro.damage,
		reveal = intro.showReveal, checkout = showCheckout, openReturn = openReturn }
end

return Scene
