--!strict

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("TopdownRound")
local controls = state:WaitForChild("Controls") :: RemoteEvent
local route = require(ReplicatedStorage:WaitForChild("Carry25Rules").Route)
local world = workspace:WaitForChild("TopdownDelivery")
local sofa = world:WaitForChild("DeliverySofa") :: Model
local carrierModels = { state:WaitForChild("Carrier1") :: ObjectValue, state:WaitForChild("Carrier2") :: ObjectValue }

local INK = Color3.fromRGB(31, 47, 60)
local MUTED = Color3.fromRGB(71, 91, 105)
local CREAM = Color3.fromRGB(251, 250, 242)
local CORAL = Color3.fromRGB(173, 62, 44)
local TEAL = Color3.fromRGB(15, 109, 91)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "TopdownDeliveryHud", false
gui.Parent = player:WaitForChild("PlayerGui")

local function round(guiObject: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = guiObject
end

local function label(parent: Instance, where: UDim2, size: UDim2, text: string, px: number, color: Color3, bold: boolean): TextLabel
	local object = Instance.new("TextLabel")
	object.Position, object.Size, object.BackgroundTransparency = where, size, 1
	object.Text, object.TextSize, object.TextColor3 = text, px, color
	object.TextXAlignment, object.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	object.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	object.Parent = parent
	return object
end

label(gui, UDim2.fromOffset(18, 11), UDim2.new(1, -160, 0, 35), "소파 좀 돌려봐!", 27, INK, true)
local controlsLabel = label(gui, UDim2.fromOffset(20, 48), UDim2.new(1, -40, 0, 20), "", 13, MUTED, true)
local timer = label(gui, UDim2.new(1, -142, 0, 15), UDim2.fromOffset(122, 30), "00:00", 21, INK, true)
timer.TextXAlignment = Enum.TextXAlignment.Right

local footer = Instance.new("Frame")
footer.Name, footer.BackgroundColor3 = "DeliveryFeedback", CREAM
footer.AnchorPoint, footer.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14)
footer.Size, footer.Parent = UDim2.new(1, -36, 0, 88), gui
round(footer, 13)
local bound = Instance.new("UISizeConstraint")
bound.MaxSize, bound.Parent = Vector2.new(650, 88), footer
local headline = label(footer, UDim2.fromOffset(13, 7), UDim2.new(1, -26, 0, 25), "", 17, INK, true)
local hint = label(footer, UDim2.fromOffset(13, 32), UDim2.new(1, -26, 0, 20), "", 13, MUTED, false)
local badgeA = label(footer, UDim2.fromOffset(13, 58), UDim2.new(0.5, -20, 0, 21), "", 14, CORAL, true)
local badgeB = label(footer, UDim2.new(0.5, 0, 0, 58), UDim2.new(0.5, -13, 0, 21), "", 14, TEAL, true)

local key = Enum.KeyCode
local pressed: { [Enum.KeyCode]: boolean? } = {}
local function seated(): boolean
	return state:GetAttribute("Seat1") == player.UserId or state:GetAttribute("Seat2") == player.UserId
end

local function axis(positive: Enum.KeyCode, negative: Enum.KeyCode): number
	return (if pressed[positive] then 1 else 0) - (if pressed[negative] then 1 else 0)
end

local function send()
	if not seated() then return end
	local ax, az = axis(key.D, key.A), axis(key.S, key.W)
	local bx, bz = axis(key.Right, key.Left), axis(key.Down, key.Up)
	if state:GetAttribute("Solo") then
		controls:FireServer("Move", ax, az, bx, bz)
	else
		controls:FireServer("Move", math.clamp(ax + bx, -1, 1), math.clamp(az + bz, -1, 1))
	end
end

local function clear()
	table.clear(pressed)
	send()
end

local function inputAction(_: string, inputState: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Cancel then
		clear()
	elseif inputState == Enum.UserInputState.End then
		pressed[input.KeyCode] = nil
		send()
	end
	if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen or not seated() then return Enum.ContextActionResult.Pass end
	if input.KeyCode == key.R then
		if inputState == Enum.UserInputState.Begin then controls:FireServer("Restart") end
		return Enum.ContextActionResult.Sink
	end
	if state:GetAttribute("Mode") == "complete" then return Enum.ContextActionResult.Pass end
	if inputState == Enum.UserInputState.Begin then pressed[input.KeyCode] = true; send() end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindActionAtPriority("CarryTopdown", inputAction, false, Enum.ContextActionPriority.High.Value,
	key.W, key.A, key.S, key.D, key.Up, key.Left, key.Down, key.Right, key.R)
UserInputService.WindowFocusReleased:Connect(clear)
UserInputService.TextBoxFocused:Connect(clear)
GuiService.MenuOpened:Connect(clear)
state:GetAttributeChangedSignal("Solo"):Connect(clear)
state:GetAttributeChangedSignal("Seat1"):Connect(clear)
state:GetAttributeChangedSignal("Seat2"):Connect(clear)
state:GetAttributeChangedSignal("Mode"):Connect(function()
	if state:GetAttribute("Mode") == "complete" then clear() end
end)

local function arrow(x: number, z: number): string
	if x == 0 and z == 0 then return "대기" end
	if z < 0 then return if x < 0 then "↖" elseif x > 0 then "↗" else "↑" end
	if z > 0 then return if x < 0 then "↙" elseif x > 0 then "↘" else "↓" end
	return if x < 0 then "←" else "→"
end

local function ownership(slot: number): string
	local owner = state:GetAttribute("Seat" .. slot)
	if owner == player.UserId then return "나" end
	if owner and owner ~= 0 then return "동료" end
	return if state:GetAttribute("Solo") then "1인 테스트 · 방향키" else "접속 대기"
end

local function feedback()
	local mode = state:GetAttribute("Mode")
	local anchor = state:GetAttribute("Anchor")
	local title, instruction = "두 사람이 같은 방향으로", "오른쪽으로 함께 밀어 회전 표시까지 가세요."
	if mode == "waiting" then
		title, instruction = "동료를 기다리는 중", "두 손잡이에 플레이어가 준비되면 운반을 시작합니다."
	elseif mode == "complete" then
		title, instruction = "배송 완료!", string.format("충돌 %d회 · R로 트럭에서 다시 시작", state:GetAttribute("Bumps") or 0)
	elseif mode == "blocked" then
		title, instruction = "쿵! 벽은 배송 목록에 없어요.", "같이 물러서거나 한 사람이 키를 놓아 각도를 바꿔요."
	elseif mode == "slide" then
		title, instruction = "벽을 따라 움직이는 중", "벽 쪽 힘이 막혔어요. 통로 쪽으로 밀거나 각도를 바꿔요."
	elseif mode == "turn" or mode == "steer" then
		title = if anchor == 1 then "A가 발을 고정했어요" elseif anchor == 2 then "B가 발을 고정했어요"
			elseif mode == "steer" then "밀면서 방향을 바꾸는 중" else "소파가 도는 중"
		instruction = "원하는 각도가 되면 두 사람이 같은 방향으로 이동하세요."
	elseif mode == "hold" then
		title, instruction = "지금 두 힘으로는 밀리지 않아요", "같은 방향으로 맞추거나 소파 길이에 직각으로 힘을 줘요."
	else
		local cf = sofa:GetPivot()
		if math.abs(cf.RightVector.Z) > 0.86 then
			title, instruction = "세로로 돌렸어요", "두 사람이 위로 이동해 초록 배송 구역에 소파를 넣으세요."
		elseif cf.X >= route.turnMarker.x - 0.5 then
			title, instruction = "코너에서 한 사람이 키를 놓아요", "A가 멈추고 B만 위쪽으로 길게 밀어보세요."
		end
	end
	local vote = state:GetAttribute("ResetVote") or 0
	if vote ~= 0 and mode ~= "complete" then instruction = "재시작 요청 · 동료도 R을 누르면 트럭으로 돌아갑니다." end
	headline.Text, hint.Text = title, instruction
	headline.TextColor3 = if mode == "blocked" or mode == "slide" then CORAL elseif mode == "complete" then TEAL else INK
	controlsLabel.Text = if state:GetAttribute("Solo") then "1인 테스트   WASD 내 손잡이 · 방향키 반대쪽 · R 재시작"
		else "WASD / 방향키 이동   ·   R 재시작"
	badgeA.Text = string.format("A  %s  ·  %s", ownership(1), arrow(state:GetAttribute("AX") or 0, state:GetAttribute("AZ") or 0))
	badgeB.Text = string.format("B  %s  ·  %s", ownership(2), arrow(state:GetAttribute("BX") or 0, state:GetAttribute("BZ") or 0))
	local seconds = math.floor(state:GetAttribute("Elapsed") or 0)
	timer.Text = string.format("%02d:%02d", seconds // 60, seconds % 60)
end

local cameraDirection = Vector3.new(0, 1, 0.31).Unit
local sendAt = 0
RunService:BindToRenderStep("CarryTopdownCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	if camera and camera.ViewportSize.Y > 0 and camera.ViewportSize.X > 0 then
		local viewport = camera.ViewportSize
		local vertical = math.max(route.view.depth / 0.68, route.view.width / (0.84 * viewport.X / viewport.Y))
		local focus = Vector3.new(route.view.x, 0, route.view.z + 0.28)
		local distance = vertical / (2 * math.tan(math.rad(25 / 2)))
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 25
		camera.CFrame, camera.Focus = CFrame.lookAt(focus + cameraDirection * distance, focus), CFrame.new(focus)
	end
	sendAt += dt
	if sendAt >= 0.18 then
		sendAt = 0
		send()
		feedback()
	end
end)
state.AttributeChanged:Connect(feedback)
feedback()

type Walk = { model: Instance?, left: Motor6D?, right: Motor6D?, leftArm: Motor6D?, rightArm: Motor6D?, phase: number, blend: number }
local animation: { Walk } = { { phase = 0, blend = 0 }, { phase = math.pi, blend = 0 } }

local function findJoint(model: Instance?, name: string, fallback: string?): Motor6D?
	if not model then return nil end
	local joint = model:FindFirstChild(name, true) or (fallback and model:FindFirstChild(fallback, true))
	return if joint and joint:IsA("Motor6D") then joint else nil
end

local function swingAt(joint: Motor6D?, angle: number)
	if joint then joint.Transform = CFrame.fromAxisAngle(joint.C0:VectorToObjectSpace(Vector3.xAxis), angle) end
end

RunService.PreSimulation:Connect(function(dt)
	for index, walk in animation do
		local model = carrierModels[index].Value
		if walk.model ~= model then
			swingAt(walk.left, 0)
			swingAt(walk.right, 0)
			swingAt(walk.leftArm, 0)
			swingAt(walk.rightArm, 0)
			walk.model = model
			walk.left, walk.right = findJoint(model, "LeftHip", "Left Hip"), findJoint(model, "RightHip", "Right Hip")
			walk.leftArm, walk.rightArm = findJoint(model, "Left Shoulder"), findJoint(model, "Right Shoulder")
			walk.blend = 0
		end
		local speed = if model then model:GetAttribute("CarryWalk") or 0 else 0
		walk.blend += (math.clamp(speed / 6, 0, 1) - walk.blend) * math.min(1, 13 * dt)
		walk.phase += (6 + speed) * dt
		local swing = math.sin(walk.phase) * walk.blend * 0.48
		swingAt(walk.left, swing)
		swingAt(walk.right, -swing)
		swingAt(walk.leftArm, math.rad(66))
		swingAt(walk.rightArm, math.rad(66))
	end
end)
