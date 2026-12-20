local Panels = {}
local PAPER = Color3.fromRGB(253, 235, 200)
local INK = Color3.fromRGB(48, 34, 35)
local RED = Color3.fromRGB(153, 53, 39)
local WHITE = Color3.fromRGB(255, 251, 240)

local function plate(parent, name, width, height)
	local backdrop = Instance.new("Frame")
	backdrop.Name, backdrop.Size = name, UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3, backdrop.BackgroundTransparency, backdrop.ZIndex = INK, 0.25, 12
	backdrop.Parent, backdrop.Visible = parent, false
	local card = Instance.new("Frame")
	card.Size, card.AnchorPoint = UDim2.new(1, -32, 1, -32), Vector2.new(0.5, 0.5)
	card.Position, card.BackgroundColor3, card.ZIndex = UDim2.fromScale(0.5, 0.5), PAPER, 13
	card.Parent = backdrop
	local limits = Instance.new("UISizeConstraint")
	limits.MaxSize, limits.Parent = Vector2.new(width, height), card
	local corners = Instance.new("UICorner")
	corners.CornerRadius, corners.Parent = UDim.new(0, 10), card
	return backdrop, card
end

local function caption(card, id, content, scaleY, height, size, color)
	local label = Instance.new("TextLabel")
	label.Name, label.Text, label.Font, label.TextSize = id, content, Enum.Font.GothamBold, size
	label.TextWrapped, label.TextColor3, label.BackgroundTransparency = true, color, 1
	label.Size, label.Position, label.ZIndex = UDim2.new(1, -28, height, 0), UDim2.new(0, 14, scaleY, 0), 15
	label.Parent = card
	return label
end

local function action(card, label, invoked)
	local button = Instance.new("TextButton")
	button.Name, button.Text = "Action", label
	button.Size, button.Position = UDim2.new(1, -40, 0, 42), UDim2.new(0, 20, 1, -57)
	button.BackgroundColor3, button.TextColor3, button.ZIndex = RED, WHITE, 15
	button.TextSize, button.Font, button.Parent = 16, Enum.Font.GothamBold, card
	local corners = Instance.new("UICorner")
	corners.CornerRadius, corners.Parent = UDim.new(0, 7), button
	button.Activated:Connect(invoked)
	return button
end

function Panels.create(gui, customer, retry)
	local failure, card = plate(gui, "ContractCancelled", 455, 411)
	caption(card, "Heading", "계약 취소", 0.02, 0.12, 27, RED)
	local portrait = Instance.new("ViewportFrame")
	portrait.Name, portrait.BackgroundColor3, portrait.ZIndex = "AngryPortrait", Color3.fromRGB(254, 194, 132), 14
	portrait.Size, portrait.Position, portrait.Parent = UDim2.new(1, -40, 0.44, 0), UDim2.new(0, 20, 0.15, 0), card
	portrait.Ambient, portrait.LightColor = Color3.fromRGB(195, 164, 146), WHITE
	local rig = Instance.new("WorldModel")
	rig.Parent = portrait
	if customer then
		local model = customer:Clone()
		model.Parent = rig
		model:PivotTo(CFrame.identity)
		local camera = Instance.new("Camera")
		local faceAt = Vector3.new(0, 2.89, 0.35)
		camera.CFrame, camera.FieldOfView = CFrame.lookAt(faceAt + Vector3.new(-0.14, 0.10, 3.27), faceAt), 34
		camera.Parent, portrait.CurrentCamera = portrait, camera
	end
	local speech = caption(card, "CustomerSpeech", "“소파를 갖다 달랬지,\n쿠션이랑 나무를 따로 달랬어요?!”", 0.60, 0.13, 17, INK)
	speech.BackgroundTransparency, speech.BackgroundColor3 = 0, WHITE
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius, rounded.Parent = UDim.new(0, 12), speech
	caption(card, "Reason", "소파 내구도가 0%에 도달해 배송 계약이 취소됐습니다.", 0.74, 0.10, 13, RED)
	action(card, "주문 다시 받기", retry)
	local note, sheet = plate(gui, "FreeSharePaper", 356, 285)
	caption(sheet, "Heading", "무료 나눔 · ₩0", 0.06, 0.21, 27, RED)
	caption(sheet, "PaperBody", "낡은 패브릭 3인용 소파\n\n직접 가져가실 분께 드려요.\n오른쪽 팔걸이 얼룩 있음.", 0.27, 0.43, 17, INK)
	action(sheet, "종이 접기", function() note.Visible = false end)
	return {
		setFailed = function(show) failure.Visible = show end,
		showNote = function() note.Visible = true end,
		hideNote = function() note.Visible = false end,
		confirm = function()
			if failure.Visible then retry(); return true end
			if note.Visible then note.Visible = false; return true end
			return false
		end,
	}
end

return Panels
