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
local lobby = state:FindFirstChild("LobbyControl") :: RemoteEvent?
local challengeSofa = state:FindFirstChild("ChallengeSofa") :: ObjectValue?
local route = require(ReplicatedStorage:WaitForChild("Carry25Rules").Route)
local contractRules = require(ReplicatedStorage:WaitForChild("Carry25Rules").Contract)
local CarryAnimation = require(script.Parent:WaitForChild("CarryAnimation"))
local Receipt = require(script.Parent:WaitForChild("Receipt"))
local world = workspace:WaitForChild("TopdownDelivery")
local sofa = world:WaitForChild("DeliverySofa") :: Model
local carrierModels = { state:WaitForChild("Carrier1") :: ObjectValue, state:WaitForChild("Carrier2") :: ObjectValue }
local impactModules = ReplicatedStorage:FindFirstChild("StoryImpact")
local audioModule = ReplicatedStorage:FindFirstChild("StoryAudio")
local audio = if audioModule and audioModule:IsA("ModuleScript") then require(audioModule).create() else nil
local fx = if impactModules then require(impactModules.SofaImpactFX).new({
	playerGui = player:WaitForChild("PlayerGui"), surfaces = require(impactModules.DeliverySofaSurfaces)(sofa),
	durability = state:GetAttribute("Durability") or 100, shakeScale = 0.52,
}) else nil
local effects = state:WaitForChild("Effects") :: RemoteEvent
local panels
effects.OnClientEvent:Connect(function(event, a, b, c, d, e)
	if event == "Impact" then
		if fx then fx:PlayImpact(a, b, c, d) end
		if audio then audio.impact(a, b, c, e) end
	elseif event == "Cue" and audio then
		audio.cue(a, b)
	elseif event == "Reset" and fx then
		fx:ClearImpacts()
		fx:SetDurability(100)
		if panels then panels.hideNote() end
	elseif event == "ReadNote" and panels and state:GetAttribute("FreeWalk") then
		panels.showNote()
	end
end)
state:GetAttributeChangedSignal("Durability"):Connect(function()
	if fx then fx:SetDurability(state:GetAttribute("Durability") or 100) end
end)

local INK = Color3.fromRGB(31, 47, 60)
local MUTED = Color3.fromRGB(71, 91, 105)
local CREAM = Color3.fromRGB(251, 250, 242)
local CORAL = Color3.fromRGB(173, 62, 44)
local TEAL = Color3.fromRGB(15, 109, 91)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "TopdownDeliveryHud", false
gui.Parent = player:WaitForChild("PlayerGui")
if lobby then
	panels = require(script.Parent.StoryPanels).create(gui, world:WaitForChild("IntroVisuals"):FindFirstChild("AngryCustomer"), function()
		controls:FireServer("Restart")
	end)
end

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
local controlsLabel = label(gui, UDim2.fromOffset(20, 48), UDim2.new(1, -246, 0, 20), "", 13, MUTED, true)
local timer = label(gui, UDim2.new(1, -142, 0, 15), UDim2.fromOffset(122, 30), "00:00", 21, INK, true)
timer.TextXAlignment = Enum.TextXAlignment.Right

local damagePanel = Instance.new("Frame")
damagePanel.Name, damagePanel.BackgroundColor3 = "ContractStatus", CREAM
damagePanel.Position, damagePanel.Size = UDim2.new(1, -225, 0, 50), UDim2.fromOffset(206, 65)
damagePanel.Parent = gui
round(damagePanel, 10)
local progress = label(damagePanel, UDim2.fromOffset(11, 5), UDim2.new(1, -22, 0, 20), "계약 확인", 14, INK, true)
local damageCaption = label(damagePanel, UDim2.fromOffset(11, 25), UDim2.new(1, -22, 0, 17), "", 12, MUTED, true)
local damageTrack = Instance.new("Frame")
damageTrack.BackgroundColor3 = Color3.fromRGB(218, 221, 211)
damageTrack.Position, damageTrack.Size = UDim2.new(0, 11, 1, -16), UDim2.new(1, -22, 0, 7)
damageTrack.Parent = damagePanel
round(damageTrack, 4)
local damageFill = Instance.new("Frame")
damageFill.Name, damageFill.Size, damageFill.Parent = "DamageFill", UDim2.fromScale(0, 1), damageTrack
damageFill.BackgroundColor3, damageFill.BorderSizePixel = TEAL, 0
round(damageFill, 4)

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

local reply = Instance.new("TextButton")
reply.Name, reply.Text, reply.Font = "ContractAction", "E 계약 수락", Enum.Font.GothamBold
reply.TextSize, reply.TextColor3, reply.BackgroundColor3 = 14, Color3.fromRGB(255, 250, 239), TEAL
reply.AnchorPoint, reply.Position, reply.Size = Vector2.new(1, 0), UDim2.new(1, -11, 0, 8), UDim2.fromOffset(120, 32)
reply.Parent = footer
round(reply, 8)

local dialogue = Instance.new("Frame")
dialogue.Name, dialogue.BackgroundColor3 = "CustomerDialogue", INK
dialogue.AnchorPoint, dialogue.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -113)
dialogue.Size, dialogue.Parent = UDim2.new(1, -36, 0, 70), gui
local dialogueBound = Instance.new("UISizeConstraint")
dialogueBound.MaxSize, dialogueBound.Parent = Vector2.new(650, 70), dialogue
round(dialogue, 13)
label(dialogue, UDim2.fromOffset(13, 7), UDim2.new(1, -26, 0, 20), "고객님", 14, Color3.fromRGB(255, 190, 132), true)
local line = label(dialogue, UDim2.fromOffset(13, 27), UDim2.new(1, -26, 0, 32), "", 15, CREAM, true)
line.TextWrapped, line.TextTruncate = true, Enum.TextTruncate.None

local key = Enum.KeyCode
local pressed: { [Enum.KeyCode]: boolean? } = {}
local function seated(): boolean
	return state:GetAttribute("Seat1") == player.UserId or state:GetAttribute("Seat2") == player.UserId
end

local function play()
	return not lobby or state:GetAttribute("MenuScreen") == "play"
end

local function challenge()
	return lobby ~= nil and state:GetAttribute("MenuMode") == "challenge"
end

local function lobbyAction(action: string)
	if lobby then lobby:FireServer(action, state:GetAttribute("LobbyVersion")) end
end
local menuButton: TextButton? = nil
if lobby then
	local button = Instance.new("TextButton")
	button.Name, button.Text = "ModeMenu", "M 모드 선택"
	button.AnchorPoint, button.Position, button.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 15), UDim2.fromOffset(102, 28)
	button.BackgroundColor3, button.TextColor3, button.Font = CREAM, INK, Enum.Font.GothamBold
	button.TextSize, button.ZIndex, button.Parent = 13, 16, gui
	round(button, 7)
	button.Activated:Connect(function() lobbyAction("Menu") end)
	menuButton = button
end

local updateReceipt = Receipt.create(gui, contractRules.bossLine, function()
	if seated() then controls:FireServer("Restart") end
end)

local function axis(positive: Enum.KeyCode, negative: Enum.KeyCode): number
	return (if pressed[positive] then 1 else 0) - (if pressed[negative] then 1 else 0)
end

local function send()
	if not play() or not seated() or state:GetAttribute("Phase") ~= "active" then return end
	local ax, az = axis(key.D, key.A), axis(key.S, key.W)
	local bx, bz = axis(key.Right, key.Left), axis(key.Down, key.Up)
	if state:GetAttribute("Solo") then
		controls:FireServer("Move", ax, az, bx, bz)
	else
		controls:FireServer("Move", math.clamp(ax + bx, -1, 1), math.clamp(az + bz, -1, 1))
	end
end

reply.Activated:Connect(function()
	local phase = state:GetAttribute("Phase")
	if not seated() then return end
	if phase == "briefing" then controls:FireServer("Accept") end
	if phase == "returning" then controls:FireServer("Confirm") end
	if phase == "failed" then controls:FireServer("Restart") end
end)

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
	if input.KeyCode == key.Return then
		return if panels and inputState == Enum.UserInputState.Begin and panels.confirm()
			then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
	end
	if input.KeyCode == key.M then
		if lobby and inputState == Enum.UserInputState.Begin and play() then lobbyAction("Menu") end
		return if lobby then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
	end
	if not play() then return Enum.ContextActionResult.Pass end
	if input.KeyCode == key.R then
		if inputState == Enum.UserInputState.Begin then
			if challenge() then lobbyAction("GiveUp")
			elseif not panels or state:GetAttribute("Phase") ~= "failed" then controls:FireServer("Restart") end
		end
		return Enum.ContextActionResult.Sink
	end
	local phase = state:GetAttribute("Phase")
	if input.KeyCode == key.E then
		if inputState == Enum.UserInputState.Begin then
			if phase == "briefing" then controls:FireServer("Accept") end
			if phase == "returning" then controls:FireServer("Confirm") end
		end
		return Enum.ContextActionResult.Sink
	end
	if state:GetAttribute("FreeWalk") then return Enum.ContextActionResult.Pass end
	if phase ~= "active" then return Enum.ContextActionResult.Sink end
	if inputState == Enum.UserInputState.Begin then pressed[input.KeyCode] = true; send() end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindActionAtPriority("CarryTopdown", inputAction, false, Enum.ContextActionPriority.High.Value,
	key.W, key.A, key.S, key.D, key.Up, key.Left, key.Down, key.Right, key.R, key.E, key.M, key.Return)
UserInputService.WindowFocusReleased:Connect(clear)
UserInputService.TextBoxFocused:Connect(clear)
GuiService.MenuOpened:Connect(clear)
state:GetAttributeChangedSignal("Solo"):Connect(clear)
state:GetAttributeChangedSignal("Seat1"):Connect(clear)
state:GetAttributeChangedSignal("Seat2"):Connect(clear)
state:GetAttributeChangedSignal("Phase"):Connect(clear)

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
	gui.Enabled = play()
	if not gui.Enabled then
		if panels then panels.hideNote() end
		if audio then audio.update(state) end
		return
	end
	local mode = state:GetAttribute("Mode")
	local phase = state:GetAttribute("Phase")
	local anchor = state:GetAttribute("Anchor")
	local durability = state:GetAttribute("Durability") or 100
	local delta = state:GetAttribute("DamageDelta") or 0
	local atCounter, required = state:GetAttribute("AtCheckout") or 0, state:GetAttribute("CheckoutRequired") or 2
	local free = state:GetAttribute("FreeWalk") == true
	local readyA, readyB = state:GetAttribute("ReadyA") == true, state:GetAttribute("ReadyB") == true
	local accepted = if state:GetAttribute("Seat1") == player.UserId then readyA else readyB
	local fee = Receipt.money(contractRules.baseFee)
	local title, instruction = "두 사람이 같은 방향으로", "오른쪽으로 함께 밀어 회전 표시까지 가세요."
	if challenge() then
		title = if mode == "waiting" then "운반자를 기다리는 중" else "90도 면적 챌린지"
		instruction = if mode == "blocked" then "벽에 닿았어요. 한 명이 멈추고 다른 쪽부터 꺾어 보세요."
			else "5.60스터드 복도 · 청록 손잡이부터 배송 구역에 넣으세요 · R 포기"
	elseif phase == "briefing" then
		title = "배송 계약"
		instruction = if state:GetAttribute("Solo") then string.format("최대 %s · 내구도 0%%면 취소 · E로 수락", fee)
			else string.format("최대 %s · 내구도 0%%면 취소 · 두 사람 모두 E", fee)
	elseif phase == "failed" then
		title = "계약 취소"
		instruction = "소파 내구도가 0%예요. R로 트럭에서 다시 시작하세요."
	elseif phase == "returning" then
		if free then
			title = "고객에게 돌아가 배송을 확인받아요"
			instruction = if state:GetAttribute("Story") then string.format("유리 전망로를 따라 트럭으로 복귀  ·  도착 %d/%d", atCounter, required)
				else string.format("트럭 앞 초록 표식까지 이동하세요  ·  도착 %d/%d", atCounter, required)
		else
			title, instruction = "소파를 내려놓는 중", "배치가 끝나면 각자 움직일 수 있어요."
		end
	elseif phase == "settled" then
		title, instruction = "배송 확인 완료", "영수증을 확인하고 R로 새 계약을 시작하세요."
	elseif mode == "waiting" then
		title, instruction = "동료를 기다리는 중", "두 손잡이에 플레이어가 준비되면 운반을 시작합니다."
	elseif state:GetAttribute("LiftMoving") then
		title, instruction = "사다리차가 출발했어요", "건너편 발판에 도착하면 함께 내려요."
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
	elseif state:GetAttribute("Area") and state:GetAttribute("Area") ~= "Tutorial" then
		title, instruction = tostring(state:GetAttribute("Progress")), tostring(state:GetAttribute("AreaHint") or "")
	else
		local cf = sofa:GetPivot()
		if math.abs(cf.RightVector.Z) > 0.86 then
			title, instruction = "세로로 돌렸어요", if state:GetAttribute("Story") then "두 사람이 위로 이동해 골목에 들어가세요."
				else "두 사람이 위로 이동해 초록 배송 구역에 소파를 넣으세요."
		elseif cf.X >= route.turnMarker.x - 0.5 then
			title, instruction = "코너에서 한 사람이 키를 놓아요", "A가 멈추고 B만 위쪽으로 길게 밀어보세요."
		end
	end
	local vote = state:GetAttribute("ResetVote") or 0
	if vote ~= 0 and (phase == "active" or phase == "returning") then instruction = "재시작 요청 · 동료도 R을 누르면 트럭으로 돌아갑니다." end
	headline.Text, hint.Text = title, instruction
	headline.TextColor3 = if mode == "blocked" or mode == "slide" or phase == "failed" then CORAL elseif phase == "settled" then TEAL else INK
	reply.Visible = seated() and not challenge() and (phase == "briefing" or (phase == "failed" and not panels) or (phase == "returning" and free))
	reply.Text = if phase == "failed" then "R 다시 도전" elseif phase == "returning" then (if atCounter == required then "E 배송 확인" else "복귀 대기")
		elseif accepted then "수락 완료" else "E 계약 수락"
	reply.BackgroundColor3 = if phase == "failed" then CORAL elseif phase == "returning" and atCounter ~= required then MUTED else TEAL
	controlsLabel.Text = if state:GetAttribute("Solo") then "1인 테스트   WASD 내 손잡이 · 방향키 반대쪽 · R 재시작"
		else "WASD / 방향키 이동   ·   R 재시작"
	local a = if phase == "briefing" then (if readyA then "수락" else "대기") elseif free then "운반 완료" else arrow(state:GetAttribute("AX") or 0, state:GetAttribute("AZ") or 0)
	local b = if phase == "briefing" then (if readyB or (state:GetAttribute("Solo") and accepted) then "수락" else "대기") elseif free then "운반 완료" else arrow(state:GetAttribute("BX") or 0, state:GetAttribute("BZ") or 0)
	badgeA.Text, badgeB.Text = string.format("A  %s  ·  %s", ownership(1), a), string.format("B  %s  ·  %s", ownership(2), b)
	local seconds = math.floor(state:GetAttribute("Elapsed") or 0)
	timer.Text = string.format("%02d:%02d", seconds // 60, seconds % 60)
	progress.Text = tostring(state:GetAttribute("Progress") or "계약 확인")
	damageCaption.Text = string.format("내구도 %.1f%%%s", durability, if delta > 0 then string.format("  −%.1f", delta) else "")
	damageFill.Size = UDim2.fromScale(math.clamp(durability / 100, 0, 1), 1)
	damageFill.BackgroundColor3 = if durability <= 30 then CORAL elseif durability <= 60 then Color3.fromRGB(179, 118, 26) else TEAL
	local customer = tostring(state:GetAttribute("CustomerLine") or "")
	line.Text, dialogue.Visible = customer, customer ~= ""
	damagePanel.Visible = not challenge()
	if menuButton then menuButton.Visible = state:GetAttribute("Solo") == true or state:GetAttribute("Seat1") == player.UserId end
	if panels then panels.setFailed(not challenge() and phase == "failed") end
	updateReceipt(phase == "settled", state:GetAttribute("ReceiptDurability") or 0, state:GetAttribute("ReceiptTime") or 0,
		state:GetAttribute("ReceiptBumps") or 0, state:GetAttribute("ReceiptPayout") or 0,
		state:GetAttribute("ReceiptScore") or 0, tostring(state:GetAttribute("ReceiptReview") or ""), tostring(state:GetAttribute("ReceiptSofa") or ""))
	if audio then audio.update(state) end
end

local cameraDirection = Vector3.new(0, 1, 0.31).Unit
local sendAt = 0
local cameraFocus: Vector3? = nil
local cameraDistance: number? = nil
local nativeView = false
RunService:BindToRenderStep("CarryTopdownCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local freeCamera = lobby and (not play() or state:GetAttribute("FreeWalk") == true)
	if camera and freeCamera then
		if not nativeView then
			nativeView = true
			cameraFocus, cameraDistance = nil, nil
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, 67
			if humanoid then camera.CameraSubject = humanoid end
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and play() then
				local lookAt = root.Position + Vector3.new(0, 0.5, 0)
				camera.CFrame = CFrame.lookAt(lookAt - root.CFrame.LookVector * 7 + Vector3.new(0, 3.2, 0), lookAt)
				camera.Focus = CFrame.new(lookAt)
			end
		end
	elseif camera and camera.ViewportSize.Y > 0 and camera.ViewportSize.X > 0 then
		nativeView = false
		local viewport = camera.ViewportSize
		local view = if state:GetAttribute("Phase") == "briefing" then route.intro.view else route.view
		local focus = Vector3.new(view.x, 0, view.z + 0.28)
		local width, depth = view.width, view.depth
		if challenge() and challengeSofa and challengeSofa.Value and challengeSofa.Value:IsA("Model") then
			local pivot = challengeSofa.Value:GetPivot()
			focus = Vector3.new(126, 0, math.clamp(pivot.Position.Z - 5.2, -13, -7))
			width, depth = 32, 27
		elseif state:GetAttribute("FreeWalk") then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				focus = root.Position - Vector3.new(0, 2, 0)
				width, depth = 35, if root.Position.Y > 7 then 34 else 24
			end
		elseif state:GetAttribute("Story") and state:GetAttribute("Area") ~= "Tutorial" and state:GetAttribute("Phase") ~= "briefing" then
			local pivot = sofa:GetPivot()
			focus = pivot.Position + Vector3.new(0, 0, -2.3)
			width = state:GetAttribute("ViewWidth") or 36
			depth = width * 0.67
		end
		local vertical = math.max(depth / 0.68, width / (0.84 * viewport.X / viewport.Y))
		local distance = vertical / (2 * math.tan(math.rad(25 / 2)))
		local ease = 1 - math.exp(-5.2 * dt)
		local nextFocus = if cameraFocus then cameraFocus:Lerp(focus, ease) else focus
		local nextDistance = if cameraDistance then cameraDistance + (distance - cameraDistance) * ease else distance
		cameraFocus, cameraDistance = nextFocus, nextDistance
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 25
		camera.CFrame = CFrame.lookAt(nextFocus + cameraDirection * nextDistance, nextFocus) * (if fx then fx:GetShakeOffset() else CFrame.identity)
		camera.Focus = CFrame.new(nextFocus)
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
CarryAnimation.bind(carrierModels)
