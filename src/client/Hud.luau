--!strict

local Hud = {}

local INK = Color3.fromRGB(28, 43, 58)
local MUTED = Color3.fromRGB(76, 95, 110)
local PAPER = Color3.fromRGB(250, 251, 249)
local EDGE = Color3.fromRGB(201, 213, 219)
local WHITE = Color3.fromRGB(255, 255, 255)
local CORAL = Color3.fromRGB(182, 58, 40)
local MINT = Color3.fromRGB(17, 111, 92)

local function round(gui: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui
end

local function label(parent: Instance, text: string, size: number, color: Color3, bold: boolean): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	item.TextColor3 = color
	item.TextSize = size
	item.Text = text
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Parent = parent
	return item
end

local function panel(parent: Instance, position: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = PAPER
	frame.Parent = parent
	round(frame, 14)
	local edge = Instance.new("UIStroke")
	edge.Color = EDGE
	edge.Parent = frame
	return frame
end

local function controls(parent: Instance, position: UDim2, size: UDim2, who: string, keys: { string }, accent: Color3)
	local frame = panel(parent, position, size)
	local name = label(frame, who, 15, accent, true)
	name.Position = UDim2.fromOffset(12, 7)
	name.Size = UDim2.new(1, -24, 0, 21)

	local keysBox = Instance.new("Frame")
	keysBox.BackgroundTransparency = 1
	keysBox.Size = UDim2.new(1, -24, 0, 28)
	keysBox.Position = UDim2.fromOffset(12, 31)
	keysBox.Parent = frame
	local keyLabels = {}
	for index, key in keys do
		local cap = label(keysBox, key, 16, INK, true)
		cap.BackgroundTransparency = 0
		cap.BackgroundColor3 = Color3.fromRGB(233, 238, 240)
		cap.TextXAlignment = Enum.TextXAlignment.Center
		cap.Size = UDim2.new(0.25, -4, 1, 0)
		cap.Position = UDim2.fromScale((index - 1) / 4, 0)
		round(cap, 6)
		keyLabels[index] = cap
	end
	return function(left: boolean, up: boolean, down: boolean, right: boolean, anchor: boolean)
		for index, downNow in { left, up, down, right } do
			local cap = keyLabels[index]
			cap.BackgroundColor3 = if downNow then accent else Color3.fromRGB(233, 238, 240)
			cap.TextColor3 = if downNow then WHITE else INK
		end
		name.Text = if anchor then who .. " · 고정 중" else who
	end
end

local function button(parent: Instance, text: string, color: Color3, callback: () -> ()): TextButton
	local item = Instance.new("TextButton")
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Text = text
	item.Font = Enum.Font.GothamBold
	item.TextColor3 = WHITE
	item.TextSize = 15
	item.Selectable = false
	item.Parent = parent
	item.Activated:Connect(callback)
	round(item, 9)
	return item
end

local function timeText(elapsed: number): string
	local seconds = math.floor(elapsed)
	return string.format("%02d:%02d.%d", seconds // 60, seconds % 60, math.floor((elapsed % 1) * 10))
end

function Hud.create(parent: Instance, reset: () -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "SofaHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = parent

	local title = label(gui, "소파 좀 돌려봐!", 30, INK, true)
	title.Position = UDim2.fromOffset(20, 13)
	title.Size = UDim2.new(1, -228, 0, 37)
	local stage = label(gui, "", 14, MUTED, true)
	stage.Position = UDim2.fromOffset(22, 51)
	stage.Size = UDim2.new(1, -110, 0, 21)

	local timer = label(gui, "00:00.0", 20, INK, true)
	timer.TextXAlignment = Enum.TextXAlignment.Right
	timer.Position = UDim2.new(1, -220, 0, 18)
	timer.Size = UDim2.fromOffset(91, 34)
	local restart = button(gui, "R  재시작", INK, reset)
	restart.Position = UDim2.new(1, -114, 0, 18)
	restart.Size = UDim2.fromOffset(94, 34)

	local footer = Instance.new("Frame")
	footer.BackgroundTransparency = 1
	footer.AnchorPoint = Vector2.new(0.5, 1)
	footer.Position = UDim2.new(0.5, 0, 1, -15)
	footer.Size = UDim2.new(1, -40, 0, 134)
	footer.Parent = gui
	local footerSize = Instance.new("UISizeConstraint")
	footerSize.MaxSize = Vector2.new(660, 134)
	footerSize.Parent = footer
	local status = panel(footer, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 54))
	local headline = label(status, "", 16, INK, true)
	headline.Position = UDim2.fromOffset(12, 6)
	headline.Size = UDim2.new(1, -24, 0, 22)
	local hint = label(status, "", 13, MUTED, false)
	hint.Position = UDim2.fromOffset(12, 28)
	hint.Size = UDim2.new(1, -24, 0, 18)
	local first = controls(footer, UDim2.fromOffset(0, 64), UDim2.new(0.5, -5, 0, 70), "A  주황 손잡이", { "A", "W", "S", "D" }, CORAL)
	local second = controls(footer, UDim2.new(0.5, 5, 0, 64), UDim2.new(0.5, -5, 0, 70), "B  초록 손잡이", { "←", "↑", "↓", "→" }, MINT)

	local win = panel(gui, UDim2.new(0.5, 0, 0.44, 0), UDim2.new(1, -40, 0, 156))
	win.Name = "DeliveryComplete"
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Visible = false
	win.ZIndex = 3
	local winSize = Instance.new("UISizeConstraint")
	winSize.MaxSize = Vector2.new(320, 156)
	winSize.Parent = win
	local winTitle = label(win, "배송 완료!", 27, MINT, true)
	winTitle.Position = UDim2.fromOffset(18, 15)
	winTitle.Size = UDim2.new(1, -36, 0, 40)
	winTitle.ZIndex = 4
	local winTime = label(win, "", 16, INK, false)
	winTime.Position = UDim2.fromOffset(19, 60)
	winTime.Size = UDim2.new(1, -38, 0, 24)
	winTime.ZIndex = 4
	local again = button(win, "R  다시 옮기기", MINT, reset)
	again.Position = UDim2.fromOffset(18, 101)
	again.Size = UDim2.new(1, -36, 0, 36)
	again.ZIndex = 4

	return {
		first = first,
		second = second,
		update = function(stageText: string, titleText: string, hintText: string, elapsed: number, blocked: boolean, complete: boolean, bumps: number)
			stage.Text = stageText
			headline.Text = titleText
			headline.TextColor3 = if blocked then CORAL else INK
			hint.Text = hintText
			local formatted = timeText(elapsed)
			timer.Text = formatted
			win.Visible = complete
			if complete then winTime.Text = string.format("%s   ·   쿵 %d회", formatted, bumps) end
		end,
	}
end

return Hud
