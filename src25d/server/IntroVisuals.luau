--!strict

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("Carry25Rules")
local Route = require(shared.Route)

local IntroVisuals = {}

local function clone(id: string, where: CFrame, parent: Instance): Model
	local library = ServerStorage:WaitForChild("A09Visuals"):WaitForChild("Base")
	local stock = library:FindFirstChild(id)
	assert(stock and stock:IsA("Model"), id .. " is missing from the visual library")
	local model = stock:Clone()
	assert(model.PrimaryPart, id .. " has no primary pivot")
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
		end
	end
	model:PivotTo(where)
	model.Parent = parent
	return model
end

local function socket(model: Model, name: string): Attachment
	local pivot = assert(model.PrimaryPart)
	local attachment = pivot:FindFirstChild(name)
	assert(attachment and attachment:IsA("Attachment"), model.Name .. " has no socket " .. name)
	return attachment
end

local function panel(parent: Instance, name: string, size: Vector3, pose: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = name, size, pose, color
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

function IntroVisuals.create(world: Instance, couch: Model, story: boolean)
	local layer = Instance.new("Folder")
	layer.Name, layer.Parent = "IntroVisuals", world
	local truckFacing = CFrame.Angles(0, -math.pi / 2, 0)
	local truck = clone("MovingTruck", truckFacing, layer)
	local rampAt = Vector3.new(Route.intro.ramp.x, 0, Route.intro.ramp.z)
	truck:PivotTo(truck:GetPivot() + (rampAt - socket(truck, "RampFoot").WorldPosition))
	local dock = Route.walls[Route.intro.dockStop]
	local width = dock.x - dock.halfX - rampAt.X
	panel(layer, "Ramp landing", Vector3.new(width, 0.06, 2.95), CFrame.new(rampAt.X + width / 2, -0.031, rampAt.Z), Color3.fromRGB(114, 136, 143))
	local customer = Route.intro.customer
	panel(layer, "Customer pavement", Vector3.new(4.55, 0.16, 2.7), CFrame.new(customer.x, -0.085, customer.z), Color3.fromRGB(182, 196, 197))
	local npc = clone("AngryCustomer", CFrame.new(customer.x, 0, customer.z), layer)
	local balloon = Instance.new("BillboardGui")
	balloon.Name, balloon.Size = "CustomerName", UDim2.fromOffset(90, 28)
	balloon.LightInfluence, balloon.AlwaysOnTop, balloon.MaxDistance = 0, true, 85
	balloon.Parent = socket(npc, "Speech")
	local name = Instance.new("TextLabel")
	name.Text, name.Font, name.TextSize = "고객님", Enum.Font.GothamBold, 17
	name.TextColor3, name.BackgroundColor3, name.Size = Color3.fromRGB(255, 249, 229), Color3.fromRGB(96, 44, 49), UDim2.fromScale(1, 1)
	name.Parent = balloon
	local curve = Instance.new("UICorner")
	curve.CornerRadius, curve.Parent = UDim.new(0, 8), name

	local tagMount = CFrame.new(0, 1.515, -0.26)
	local tag = clone("PriceTag", couch:GetPivot() * tagMount, couch)
	local dirt = Color3.fromRGB(103, 52, 45)
	local scratches = {
		panel(couch, "Scuff 1", Vector3.new(0.65, 0.025, 0.08), CFrame.new(-1.93, 2.051, 0.88) * CFrame.Angles(0, -0.14, 0), dirt),
		panel(couch, "Scuff 2", Vector3.new(0.37, 0.025, 0.08), CFrame.new(0.83, 2.051, 0.92) * CFrame.Angles(0, 0.23, 0), dirt),
		panel(couch, "Scuff 3", Vector3.new(0.19, 0.025, 0.60), CFrame.new(2.98, 1.814, -0.58) * CFrame.Angles(0, -0.15, 0), dirt),
	}
	local function damage(amount: number)
		for index, mark in scratches do mark.Transparency = if not story and amount >= index * 9 then 0 else 1 end
	end
	damage(0)
	local function showReveal(revealed: boolean)
		local id = if revealed then "FreeShareTag" else "PriceTag"
		if tag.Name ~= id then
			tag:Destroy()
			tag = clone(id, couch:GetPivot() * tagMount, couch)
		end
	end
	return { damage = damage, showReveal = showReveal }
end

return IntroVisuals
