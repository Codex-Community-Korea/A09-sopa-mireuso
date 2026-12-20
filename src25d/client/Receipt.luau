--!strict

local Receipt = {}
local INK = Color3.fromRGB(31, 47, 60)
local MUTED = Color3.fromRGB(71, 91, 105)
local PAPER = Color3.fromRGB(250, 248, 237)
local TEAL = Color3.fromRGB(16, 113, 95)

local function rounded(object: GuiObject, pixels: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, pixels), object
end

local function label(parent: Instance, name: string, x: number, y: number, width: UDim2, size: number, color: Color3, bold: boolean): TextLabel
	local text = Instance.new("TextLabel")
	text.Name, text.Position, text.Size = name, UDim2.fromOffset(x, y), width
	text.BackgroundTransparency, text.TextColor3, text.TextSize = 1, color, size
	text.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	text.TextXAlignment, text.TextYAlignment, text.Text = Enum.TextXAlignment.Left, Enum.TextYAlignment.Center, ""
	text.Parent = parent
	return text
end

function Receipt.money(amount: number): string
	local reversed = string.reverse(tostring(math.floor(amount)))
	local grouped = string.gsub(reversed, "(%d%d%d)", "%1,")
	return "₩" .. (string.reverse(grouped):gsub("^,", ""))
end

function Receipt.create(gui: ScreenGui, bossLine: string, restart: () -> ())
	local card = Instance.new("Frame")
	card.Name, card.AnchorPoint, card.Position = "DeliveryReceipt", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	card.Size, card.BackgroundColor3, card.ZIndex = UDim2.new(1, -34, 0, 373), PAPER, 4
	card.Visible, card.Parent = false, gui
	rounded(card, 14)
	local size = Instance.new("UISizeConstraint")
	size.MaxSize, size.Parent = Vector2.new(455, 373), card
	local bar = Instance.new("UIStroke")
	bar.Color, bar.Thickness, bar.Parent = TEAL, 2, card
	local function text(name: string, x: number, y: number, size_: UDim2, px: number, color: Color3, bold: boolean): TextLabel
		local result = label(card, name, x, y, size_, px, color, bold)
		result.ZIndex = 5
		return result
	end
	text("Heading", 19, 10, UDim2.new(1, -38, 0, 36), 24, INK, true).Text = "배송 영수증"
	local names = { { "SofaType", "소파 종류" }, { "Durability", "남은 내구도" }, { "Time", "운반 시간" },
		{ "Collisions", "충돌 횟수" }, { "Payout", "지급 배송비" }, { "Score", "배송 점수" } }
	local values: { [string]: TextLabel } = {}
	for index, entry in names do
		local key, title = entry[1], entry[2]
		local y = 56 + (index - 1) * 23
		text(key .. "Label", 20, y, UDim2.fromOffset(111, 22), 14, MUTED, false).Text = title
		local value = text(key, 130, y, UDim2.new(1, -150, 0, 22), 15, if index >= 5 then TEAL else INK, true)
		value.TextXAlignment = Enum.TextXAlignment.Right
		values[key] = value
	end
	local review = text("CustomerReview", 20, 203, UDim2.new(1, -40, 0, 55), 14, INK, true)
	local boss = text("BossEnding", 20, 257, UDim2.new(1, -40, 0, 51), 14, MUTED, false)
	review.TextWrapped, boss.TextWrapped = true, true
	boss.Text = bossLine
	local replay = Instance.new("TextButton")
	replay.Name, replay.Position, replay.Size = "Replay", UDim2.fromOffset(20, 319), UDim2.new(1, -40, 0, 38)
	replay.Font, replay.TextSize, replay.Text, replay.ZIndex = Enum.Font.GothamBold, 15, "R 새 계약", 5
	replay.TextColor3, replay.BackgroundColor3, replay.Parent = Color3.new(1, 1, 1), TEAL, card
	rounded(replay, 8)
	replay.Activated:Connect(restart)

	return function(visible: boolean, durability: number, elapsed: number, collisions: number, payout: number, score: number, evaluation: string, sofaType: string)
		card.Visible = visible
		if not visible then return end
		values.SofaType.Text = sofaType
		values.Durability.Text = string.format("%.1f%%", durability)
		values.Time.Text = string.format("%02d:%02d", elapsed // 60, elapsed % 60)
		values.Collisions.Text = string.format("%d회", collisions)
		values.Payout.Text = Receipt.money(payout)
		values.Score.Text = string.format("%d점 / 1,000점", score)
		review.Text = evaluation
	end
end

return Receipt
