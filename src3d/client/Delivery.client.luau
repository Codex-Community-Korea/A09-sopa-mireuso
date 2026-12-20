--!strict

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("DeliveryRound")
local controls = state:WaitForChild("Controls") :: RemoteEvent
local gui = Instance.new("ScreenGui")
gui.Name = "CarryHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local INK = Color3.fromRGB(26, 41, 53)
local WHITE = Color3.fromRGB(255, 247, 222)
local LIGHT = Color3.fromRGB(211, 228, 229)
local TEAL = Color3.fromRGB(80, 222, 185)
local CORAL = Color3.fromRGB(255, 146, 109)
local YELLOW = Color3.fromRGB(255, 214, 127)

local function rounded(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function caption(parent: Instance, size: number, tint: Color3, bold: boolean): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	label.TextColor3 = tint
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = ""
	label.Parent = parent
	return label
end

local panel = Instance.new("Frame")
panel.Name = "DeliveryStatus"
panel.BackgroundColor3 = INK
panel.BackgroundTransparency = 0.04
panel.Position = UDim2.fromOffset(17, 13)
panel.Size = UDim2.new(1, -34, 0, 133)
panel.Parent = gui
rounded(panel, 14)
local size = Instance.new("UISizeConstraint")
size.MaxSize = Vector2.new(445, 133)
size.Parent = panel

local title = caption(panel, 20, WHITE, true)
title.Position, title.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -28, 0, 25)
local first = caption(panel, 14, CORAL, true)
first.Position, first.Size = UDim2.fromOffset(15, 38), UDim2.new(0.5, -17, 0, 20)
local second = caption(panel, 14, TEAL, true)
second.Position, second.Size = UDim2.new(0.5, 4, 0, 38), UDim2.new(0.5, -16, 0, 20)
local hint = caption(panel, 13, LIGHT, false)
hint.Position, hint.Size = UDim2.fromOffset(14, 61), UDim2.new(1, -28, 0, 33)
hint.TextWrapped = true
local keys = caption(panel, 12, WHITE, true)
keys.Position, keys.Size = UDim2.fromOffset(14, 105), UDim2.new(1, -28, 0, 18)
keys.Text = "WASD  이동    Space  점프    E  잡기/놓기    R  재시작"
keys.TextTruncate = Enum.TextTruncate.AtEnd

local callout = caption(gui, 19, YELLOW, true)
callout.Name = "CrewCallout"
callout.AnchorPoint = Vector2.new(0.5, 1)
callout.Position, callout.Size = UDim2.new(0.5, 0, 1, -24), UDim2.new(1, -26, 0, 42)
callout.BackgroundColor3, callout.BackgroundTransparency = INK, 0.07
callout.TextXAlignment = Enum.TextXAlignment.Center
callout.TextWrapped = true
rounded(callout, 11)
local calloutSize = Instance.new("UISizeConstraint")
calloutSize.MaxSize = Vector2.new(450, 42)
calloutSize.Parent = callout

local function holderCaption(name: string, holder: unknown): string
	if holder == player.UserId then return name .. " · 나" end
	if typeof(holder) == "number" then return name .. " · 동료" end
	return name .. " · 비어 있음"
end

local function redraw()
	local done = state:GetAttribute("Complete") == true
	local stage = state:GetAttribute("Stage")
	title.Text = if done then "배송 완료!" else string.format("소파 미르소 · %s", stage or "배송 준비")
	first.Text = holderCaption("A 주황", state:GetAttribute("A"))
	second.Text = holderCaption("B 초록", state:GetAttribute("B"))
	hint.Text = tostring(state:GetAttribute("Hint") or "")
	local status = if done then string.format("콤비 점프 %d번 · 쿵 %d번", state:GetAttribute("MatchedHops") or 0, state:GetAttribute("Bumps") or 0)
		else tostring(state:GetAttribute("Callout") or "")
	callout.Text, callout.Visible = status, status ~= ""
end

state.AttributeChanged:Connect(redraw)
redraw()

local function available(): boolean
	return not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen
end

local function onAction(actionName: string, input: Enum.UserInputState): Enum.ContextActionResult
	if not available() then return Enum.ContextActionResult.Pass end
	if input == Enum.UserInputState.Begin then controls:FireServer(actionName) end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindAction("Grip", onAction, false, Enum.KeyCode.E)
ContextActionService:BindAction("Restart", onAction, false, Enum.KeyCode.R)

local lastJumpAt = -math.huge
UserInputService.JumpRequest:Connect(function()
	local held = state:GetAttribute("A") == player.UserId or state:GetAttribute("B") == player.UserId
	if not held or not available() then return end
	local now = os.clock()
	if now - lastJumpAt < 0.23 then return end
	lastJumpAt = now
	controls:FireServer("Hop")
end)
