--!strict
local Art = require(script.Parent.DamageArt)

local DamageAppearance = {}
DamageAppearance.__index = DamageAppearance

export type Surface = {
	part: BasePart,
	face: Enum.NormalId?,
	region: Rect?,
	mirror: boolean?,
}

type Layer = {stage: number, frame: Frame}
export type Thresholds = {number}
local DEFAULT_THRESHOLDS = table.freeze({95, 75, 50, 25})
type State = {layers: {Layer}, guis: {SurfaceGui}, stage: number, thresholds: Thresholds}

local function addSurface(parent: Instance, surface: Surface, layers: {Layer}): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SofaDamageSurface"
	gui.Adornee = surface.part
	gui.Face = surface.face or Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(400, 200)
	gui.LightInfluence = 0.25
	gui.ZOffset = 0.015
	gui.MaxDistance = 200

	local panel = Instance.new("Frame")
	panel.Name = "DamageRegion"
	panel.BackgroundTransparency = 1
	panel.Size = UDim2.fromScale(1, 1)
	if surface.region then
		local region = surface.region
		panel.Position = UDim2.fromScale(region.Min.X, region.Min.Y)
		panel.Size = UDim2.fromScale(region.Width, region.Height)
	end
	panel.Parent = gui

	for stage, marks in ipairs(Art.layers) do
		local frame = Instance.new("Frame")
		frame.Name = "Stage" .. stage
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.fromScale(1, 1)
		frame.Visible = false
		frame.ZIndex = stage
		frame.Parent = panel
		table.insert(layers, {stage = stage, frame = frame})

		for index, mark in ipairs(marks) do
			local x = if surface.mirror then 400 - mark.x else mark.x
			local shape = Instance.new("Frame")
			shape.AnchorPoint = Vector2.new(0.5, 0.5)
			shape.Position = UDim2.fromScale(x / 400, mark.y / 200)
			shape.Size = UDim2.fromScale(mark.width / 400, mark.height / 200)
			shape.Rotation = if surface.mirror then -mark.angle else mark.angle
			shape.BackgroundColor3 = Art.palette[mark.color]
			shape.BackgroundTransparency = 1 - mark.opacity
			shape.BorderSizePixel = 0
			shape.ZIndex = (stage - 1) * 100 + index
			if mark.round == 1 then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0.5, 0)
				corner.Parent = shape
			end
			shape.Parent = frame
		end
	end

	gui.Parent = parent
	return gui
end

function DamageAppearance.getStage(durability: number, thresholds: Thresholds?): number
	for stage = 4, 1, -1 do
		if durability <= (thresholds or DEFAULT_THRESHOLDS)[stage] then return stage end
	end
	return 0
end

function DamageAppearance.new(parent: Instance, surfaces: {Surface}, thresholds: Thresholds?)
	local limits = if thresholds then table.clone(thresholds) else DEFAULT_THRESHOLDS
	assert(#limits == 4 and limits[1] < 100 and limits[1] > limits[2]
		and limits[2] > limits[3] and limits[3] > limits[4] and limits[4] >= 0, "Expected four descending damage thresholds in [0, 100)")
	for _, surface in ipairs(surfaces) do
		assert(typeof(surface.part) == "Instance" and surface.part:IsA("BasePart"), "Damage surface requires a BasePart")
		local region = surface.region
		if region then
			assert(region.Min.X >= 0 and region.Min.Y >= 0 and region.Max.X <= 1
				and region.Max.Y <= 1 and region.Width > 0 and region.Height > 0, "Damage region must fit the normalized surface")
		end
	end
	local state: State = {layers = {}, guis = {}, stage = -1, thresholds = limits}
	local self = setmetatable(state, DamageAppearance)
	for _, surface in ipairs(surfaces) do
		table.insert(self.guis, addSurface(parent, surface, self.layers))
	end
	return self
end

function DamageAppearance.setDurability(self: State, durability: number): number
	local stage = DamageAppearance.getStage(durability, self.thresholds)
	if self.stage ~= stage then
		self.stage = stage
		for _, layer in ipairs(self.layers) do
			layer.frame.Visible = stage >= layer.stage
		end
		for _, gui in ipairs(self.guis) do
			gui.Enabled = stage > 0
		end
	end
	return stage
end

function DamageAppearance.destroy(self: State)
	for _, gui in ipairs(self.guis) do
		gui:Destroy()
	end
	table.clear(self.guis)
	table.clear(self.layers)
end

return DamageAppearance
