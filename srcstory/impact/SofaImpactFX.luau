--!strict
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local DamageAppearance = require(script.Parent.DamageAppearance)
local Motion = require(script.Parent.ImpactMotion)

local SofaImpactFX = {}
SofaImpactFX.__index = SofaImpactFX

local INK = Color3.fromRGB(54, 26, 27)
local WHITE = Color3.fromRGB(255, 246, 216)
local DAMAGE = Color3.fromRGB(255, 112, 104)
local MAX_POPUPS = 6
local MAX_PULSES = 6
local MIN_INTENSITY = 0.02

export type Surface = DamageAppearance.Surface
export type Options = {
	playerGui: PlayerGui,
	surfaces: {Surface}?,
	durability: number?,
	damageThresholds: DamageAppearance.Thresholds?,
	shakeScale: number?,
	displayOrder: number?,
}

type Particle = {
	frame: Frame, dx: number, dy: number, spin: number,
	size: number, stretch: number,
}
type Ray = {frame: Frame, angle: number, direction: Vector2, length: number}
type Popup = {
	root: Frame, scale: UIScale, core: Frame, world: Vector3, started: number, duration: number,
	word: TextLabel, wordStroke: UIStroke, wordSize: number,
	damage: TextLabel?, damageStroke: UIStroke?,
	rays: {Ray}, particles: {Particle}, power: number, tilt: number,
}
type State = {
	gui: ScreenGui, effects: Frame, appearance: typeof(DamageAppearance.new(Instance.new("Folder"), {})),
	random: Random, popups: {Popup}, pulses: {Motion.Pulse}, durability: number,
	shakeScale: number, binding: string, destroyed: boolean,
}
export type Controller = typeof(setmetatable({} :: State, SofaImpactFX))

local function finite(value: number): boolean
	return type(value) == "number" and value > -math.huge and value < math.huge
end

local function valueInRange(value: number, low: number, high: number, label: string): number
	assert(finite(value), label .. " must be a finite number")
	return math.clamp(value, low, high)
end

local function frame(parent: Instance, color: Color3?, z: number): Frame
	local node = Instance.new("Frame")
	node.AnchorPoint = Vector2.new(0.5, 0.5)
	node.BorderSizePixel = 0
	node.ZIndex = z
	node.Size = UDim2.fromOffset(1, 1)
	if color then
		node.BackgroundColor3 = color
	else
		node.BackgroundTransparency = 1
	end
	node.Parent = parent
	return node
end

local function textLabel(parent: Instance, caption: string, color: Color3, size: number, z: number): (TextLabel, UIStroke)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(242, 80)
	label.BackgroundTransparency = 1
	label.Text = caption
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBlack
	label.TextSize = size
	label.ZIndex = z
	label.Parent = parent

	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = if z == 4 then 3 else 4.5
	stroke.Parent = label
	return label, stroke
end

local function spawnPopup(self: Controller, position: Vector3, intensity: number, damage: number, now: number): Popup
	local style = Motion.style(intensity)
	local color = Color3.fromHex(string.format("%06x", style.color))
	local accent = Color3.fromHex(string.format("%06x", style.accent))
	local random = self.random
	local root = frame(self.effects, nil, 1)
	root.Name = "Impact"
	root.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local core = frame(root, WHITE, 2)
	core.Rotation = 45
	local coreStroke = Instance.new("UIStroke")
	coreStroke.Color, coreStroke.Thickness, coreStroke.Parent = accent, 2, core
	local word, wordStroke = textLabel(root, style.word, color, style.size, 3)
	local damageText, damageStroke
	if damage > 0 then
		local caption = string.format("%.1f", damage):gsub("%.0$", "")
		local label = if caption == "0" then "<0.1%" else "−" .. caption .. "%"
		damageText, damageStroke = textLabel(root, label, DAMAGE, 22 + math.floor(intensity * 8), 4)
	end

	local rays: {Ray} = {}
	local spokeStart = random:NextNumber(0, math.pi * 2)
	for i = 1, style.rays do
		local angle = spokeStart + (i - 1) * math.pi * 2 / style.rays + random:NextNumber(-0.15, 0.15)
		table.insert(rays, {
			frame = frame(root, if i % 3 == 0 then accent else color, 2),
			angle = angle,
			direction = Vector2.new(math.cos(angle), math.sin(angle)),
			length = random:NextNumber(9, 23) * (0.75 + intensity * 0.55),
		})
	end

	local particles: {Particle} = {}
	for i = 1, style.particles do
		local angle = (i - 1) * math.pi * 2 / style.particles + random:NextNumber(-0.22, 0.22)
		local distance = random:NextNumber(37, 86) * (0.58 + intensity * 0.85)
		local chipColor = if i % 3 == 0 then WHITE elseif i % 3 == 1 then color else accent
		table.insert(particles, {
			frame = frame(root, chipColor, 2),
			dx = math.cos(angle) * distance, dy = math.sin(angle) * distance,
			spin = random:NextNumber(-170, 170),
			size = random:NextNumber(3, 8),
			stretch = if i % 2 == 0 then 0.6 else 1,
		})
	end

	return {
		root = root, scale = scale, core = core, world = position, started = now, duration = style.duration,
		word = word, wordStroke = wordStroke, wordSize = style.size, damage = damageText, damageStroke = damageStroke,
		rays = rays, particles = particles, power = intensity, tilt = random:NextNumber(-13, -6),
	}
end

local function paint(popup: Popup, camera: Camera, t: number)
	local projected, onScreen = camera:WorldToViewportPoint(popup.world)
	popup.root.Visible = onScreen and projected.Z > 0
	if not popup.root.Visible then return end

	local viewport = camera.ViewportSize
	local scale = math.clamp(math.min(viewport.X, viewport.Y) / 680, 0.56, 1.12)
	popup.scale.Scale = scale
	popup.root.Position = UDim2.fromOffset(projected.X, projected.Y)
	local side = if projected.X > viewport.X - 126 * scale then -1 elseif projected.X < 126 * scale then 1 else 0
	local captionX = side * 75
	local captionY = if projected.Y < 78 * scale then 38 else -37
	local pop = math.min(t * 11, 1)
	local overshoot = 1 - (1 - pop)^3 + 0.25 * math.sin(math.pi * pop)
	local fade = math.clamp((t - 0.53) / 0.47, 0, 1)
	popup.word.Position = UDim2.fromOffset(captionX, captionY - t * 19)
	popup.word.TextSize = math.max(1, popup.wordSize * overshoot)
	popup.word.Rotation = popup.tilt * (1 - t * 0.5)
	popup.word.TextTransparency, popup.wordStroke.Transparency = fade, fade
	local damageText, damageStroke = popup.damage, popup.damageStroke
	if damageText and damageStroke then
		local damageFade = math.max(math.clamp(1 - t * 17, 0, 1), math.clamp((t - 0.65) / 0.35, 0, 1))
		local direction = if projected.Y > viewport.Y - 72 * scale then -1 else 1
		damageText.Position = UDim2.fromOffset(captionX - 10, direction * 25 - t * 22)
		damageText.Rotation = -popup.tilt * 0.35
		damageText.TextTransparency, damageStroke.Transparency = damageFade, damageFade
	end

	local radial = 1 - (1 - t)^3
	local rayFade = math.clamp(t * 2.5, 0, 1)
	local flash = t < 0.16
	popup.core.Visible = flash
	if flash then
		local size = (7 + popup.power * 13) * (1 + t * 4)
		popup.core.Size = UDim2.fromOffset(size, size)
		popup.core.BackgroundTransparency = t / 0.16
	end
	for _, ray in ipairs(popup.rays) do
		local center = ray.direction * (13 + radial * (20 + popup.power * 24))
		ray.frame.Position = UDim2.fromOffset(center.X, center.Y)
		ray.frame.Size = UDim2.fromOffset(ray.length * (1 - rayFade * 0.7), 1.5 + popup.power * 2.4)
		ray.frame.Rotation = math.deg(ray.angle)
		ray.frame.BackgroundTransparency = rayFade
	end
	for _, chip in ipairs(popup.particles) do
		local size = chip.size * (1 - t * 0.55)
		chip.frame.Position = UDim2.fromOffset(chip.dx * radial, chip.dy * radial + 31 * t^2)
		chip.frame.Size = UDim2.fromOffset(size, size * chip.stretch)
		chip.frame.Rotation = 45 + chip.spin * t
		chip.frame.BackgroundTransparency = math.clamp((t - 0.26) / 0.74, 0, 1)
	end
end

local function render(self: Controller)
	local now = os.clock()
	local camera = workspace.CurrentCamera
	for index = #self.popups, 1, -1 do
		local popup = self.popups[index]
		local t = (now - popup.started) / popup.duration
		if t >= 1 then
			popup.root:Destroy()
			table.remove(self.popups, index)
		elseif camera then
			paint(popup, camera, t)
		else
			popup.root.Visible = false
		end
	end
	for index = #self.pulses, 1, -1 do
		local pulse = self.pulses[index]
		if now - pulse.started >= Motion.duration(pulse.power) then
			table.remove(self.pulses, index)
		end
	end
end

function SofaImpactFX.new(options: Options): Controller
	assert(RunService:IsClient(), "SofaImpactFX.new must run on the client")
	local durability = valueInRange(options.durability or 100, 0, 100, "durability")
	local shakeScale = valueInRange(options.shakeScale or 1, 0, 1, "shakeScale")

	local gui = Instance.new("ScreenGui")
	gui.Name = "SofaImpactFX"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	gui.DisplayOrder = options.displayOrder or 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

	local effects = frame(gui, nil, 1)
	effects.AnchorPoint = Vector2.zero
	effects.Size = UDim2.fromScale(1, 1)
	local ok, appearance = pcall(DamageAppearance.new, options.playerGui, options.surfaces or {}, options.damageThresholds)
	if not ok then
		gui:Destroy()
		error(appearance)
	end
	appearance:setDurability(durability)
	gui.Parent = options.playerGui
	local binding = "SofaImpactFX_" .. HttpService:GenerateGUID(false)
	local state: State = {
		gui = gui, effects = effects, appearance = appearance, random = Random.new(),
		popups = {}, pulses = {}, durability = durability, shakeScale = shakeScale, binding = binding, destroyed = false,
	}
	local self: Controller = setmetatable(state, SofaImpactFX)
	RunService:BindToRenderStep(binding, Enum.RenderPriority.Last.Value, function() render(self) end)
	return self
end

function SofaImpactFX.SetDurability(self: Controller, durability: number): number
	assert(not self.destroyed, "SofaImpactFX has been destroyed")
	self.durability = valueInRange(durability, 0, 100, "durability")
	return self.appearance:setDurability(self.durability)
end

function SofaImpactFX.PlayImpact(self: Controller, worldPosition: Vector3, intensity: number, durability: number, damageDelta: number?): number
	assert(typeof(worldPosition) == "Vector3" and finite(worldPosition.X)
		and finite(worldPosition.Y) and finite(worldPosition.Z), "worldPosition must be a finite Vector3")
	local power = valueInRange(intensity, 0, 1, "intensity")
	local loss = if damageDelta ~= nil then valueInRange(damageDelta, 0, 100, "damageDelta")
		else math.max(0, self.durability - valueInRange(durability, 0, 100, "durability"))
	local stage = self:SetDurability(durability)
	if power < MIN_INTENSITY then return stage end

	local now = os.clock()
	if #self.popups >= MAX_POPUPS then
		local oldest = table.remove(self.popups, 1)
		if oldest then oldest.root:Destroy() end
	end
	table.insert(self.popups, spawnPopup(self, worldPosition, power, loss, now))
	if self.shakeScale > 0 then
		if #self.pulses >= MAX_PULSES then table.remove(self.pulses, 1) end
		table.insert(self.pulses, {started = now, power = power, phase = self.random:NextNumber(0, math.pi * 2)})
	end
	return stage
end

function SofaImpactFX.GetShakeOffset(self: Controller): CFrame
	if self.destroyed or self.shakeScale == 0 or #self.pulses == 0 then return CFrame.identity end
	local x, y, roll = Motion.sample(self.pulses, os.clock())
	local gain = self.shakeScale
	return CFrame.new(x * gain, y * gain, 0) * CFrame.Angles(0, 0, roll * gain)
end

function SofaImpactFX.ClearImpacts(self: Controller)
	for _, popup in ipairs(self.popups) do popup.root:Destroy() end
	table.clear(self.popups)
	table.clear(self.pulses)
end

function SofaImpactFX.Destroy(self: Controller)
	if self.destroyed then return end
	self.destroyed = true
	RunService:UnbindFromRenderStep(self.binding)
	self:ClearImpacts()
	self.appearance:destroy()
	self.gui:Destroy()
end

return SofaImpactFX
