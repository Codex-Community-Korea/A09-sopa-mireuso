--!strict

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SofaGame")
local level = require(shared.Corridor)
local Simulation = require(shared.Simulation)
local Board = require(script.Board)
local Hud = require(script.Hud)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
Lighting.GlobalShadows = false
Lighting.Ambient = Color3.fromRGB(144, 144, 144)
Lighting.OutdoorAmbient = Color3.fromRGB(144, 144, 144)
Lighting.ClockTime = 14
Lighting.Brightness = 1.6

local key = Enum.KeyCode
local pressed: { [Enum.KeyCode]: boolean } = {}
local round = Simulation.new(level)
local renderBoard = Board.create(level)
local cameraCenter: Vector3? = nil

local function reset()
	table.clear(pressed)
	round = Simulation.new(level)
	cameraCenter = nil
end

local hud = Hud.create(playerGui, reset)

local function inputAction(_: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if state == Enum.UserInputState.Cancel then
		table.clear(pressed)
	elseif state == Enum.UserInputState.End then
		pressed[input.KeyCode] = nil
	end
	if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		if input.KeyCode == key.R then
			reset()
		else
			pressed[input.KeyCode] = true
		end
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindActionAtPriority(
	"MoveSofa", inputAction, false, Enum.ContextActionPriority.High.Value,
	key.A, key.W, key.S, key.D, key.Left, key.Up, key.Down, key.Right, key.R
)
UserInputService.WindowFocusReleased:Connect(function()
	table.clear(pressed)
end)
UserInputService.TextBoxFocused:Connect(function()
	table.clear(pressed)
end)
GuiService.MenuOpened:Connect(function()
	table.clear(pressed)
end)

local IMPACT_LINES = {
	"쿵! 벽은 배송 목록에 없어요!",
	"쿵! 방금 건 문 두드린 거죠?",
	"쿵! 사장님한테는 비밀이에요.",
}

local function stageAt(pose: Simulation.Pose): string
	if pose.x >= level.livingRoom.x - 0.6 then
		return "고객의 거실"
	elseif pose.z < level.lastTurn.z + 3 then
		return "고객의 현관"
	elseif pose.z < -15.5 then
		return "상자 복도"
	end
	return "이삿짐 트럭"
end

local function status(stage: string, pose: Simulation.Pose): (string, string, boolean)
	if round.mode == "complete" then
		return "배송 완료", "고객님, 이제 앉으셔도 됩니다!", false
	elseif round.mode == "mismatch" then
		return "그쪽 말고, 제 오른쪽이요!", "두 사람의 키를 같은 화면 방향으로 맞추세요.", false
	elseif round.mode == "blocked" or (round.lastImpact and round.elapsed - round.lastImpact < 0.85) then
		local message = if round.wall and round.wall >= level.firstParcel
			then "쿵! 이 상자도 같이 주문하셨어요?"
			else IMPACT_LINES[(round.bumps - 1) % #IMPACT_LINES + 1]
		return message, "같이 물러서거나 한쪽을 고정해 각도를 바꾸세요.", true
	elseif round.anchor then
		local anchor = if round.anchor == 1 then "A" else "B"
		if round.mode == "turn" then
			return anchor .. " 손잡이 고정 · 회전 중", "원하는 각도가 되면 둘 다 같은 방향으로 미세요.", false
		end
		return anchor .. " 손잡이 고정", "지금 방향으로 회전이 멈췄어요. 이동하려면 둘 다 누르세요.", false
	elseif stage == "고객의 거실" then
		if math.abs(pose.x - level.goal.x) < 3 and pose.z > level.goal.z + 0.21 then
			return "TV 쪽으로 조금만 더!", "W와 ↑를 함께 짧게 눌러 소파를 위로 맞추세요.", false
		elseif math.abs(pose.x - level.goal.x) < 3 and pose.z < level.goal.z - 0.21 then
			return "TV에서 조금만 물러나요", "S와 ↓를 함께 짧게 눌러 소파를 아래로 맞추세요.", false
		end
		return "고객님: TV 정면이면 돼요!", "초록 자리 안에 소파 전체를 넣고 TV를 향하게 하세요.", false
	elseif stage == "고객의 현관" then
		if math.cos(pose.angle - level.goalAngle) > 0.96 then
			return "현관을 통과할 수 있어요", "D와 →를 함께 눌러 오른쪽 거실로 들어가세요.", false
		elseif pose.z <= level.lastTurn.z + 0.34 then
			return "이번엔 반대쪽 손잡이를 고정해요", "B는 키를 놓고 A만 D를 길게 눌러요.", false
		end
		return "현관 앞까지 같이 올라가요", "W와 ↑로 왼쪽 바닥의 회전 표시에 맞추세요.", false
	elseif stage == "상자 복도" then
		if pose.z <= level.secondDetour.z + 1.0 and pose.z > -34.7 and pose.x > level.secondDetour.x + 0.85 then
			return "이번 상자는 반대편으로!", "A 키와 ←를 함께 눌러 왼쪽으로 옮기세요.", false
		elseif pose.z <= level.firstDetour.z + 0.5 and pose.z > level.secondDetour.z + 1.0 and pose.x < level.firstDetour.x - 0.65 then
			return "큰 상자를 오른쪽으로 비켜가요", "D와 →를 함께 눌러 오른쪽으로 옮기세요.", false
		end
		return "서로 박자 맞춰 상자 사이를 지나가요", "W와 ↑를 함께 눌러 열린 통로로 올라가세요.", false
	elseif math.abs(math.cos(pose.angle)) < 0.32 then
		return "세로로 돌렸어요", "W와 ↑를 함께 눌러 좁은 복도를 통과하세요.", false
	elseif pose.x >= level.turnMarker.x - 0.4 then
		return "코너에서 손잡이 하나를 고정해요", "A는 키를 놓고 B만 ↑를 길게 눌러요.", false
	end
	return "트럭에서 소파를 내려요", "D와 →를 함께 눌러 바닥의 회전 표시까지 이동하세요.", false
end

local function updateCamera(pose: Simulation.Pose, dt: number)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	if viewport.Y <= 0 or viewport.X <= 0 then return end
	local fov = 25
	local vertical = math.max(level.view.depth / 0.58, level.view.width / (0.86 * viewport.X / viewport.Y))
	local height = vertical / (2 * math.tan(math.rad(fov / 2)))

	local focusX, focusZ = pose.x * 0.62, pose.z - 3.5
	if pose.z < level.lastTurn.z + 3 then
		local lookingTowardRoom = math.clamp((pose.x + 2) / 9, 0, 1)
		focusX = math.min(pose.x + 4.0 * lookingTowardRoom, level.goal.x)
		focusZ = math.max(pose.z - 3.5, level.livingRoom.z)
	end
	local target = Vector3.new(focusX, 0, focusZ + vertical * 0.053)
	local focus = if cameraCenter then cameraCenter:Lerp(target, 1 - math.exp(-6 * dt)) else target
	cameraCenter = focus
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = fov
	camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, height, 0), focus, Vector3.new(0, 0, -1))
	camera.Focus = CFrame.new(focus)
end

local function held(code: Enum.KeyCode): boolean
	return pressed[code] == true
end

local function axis(positive: boolean, negative: boolean): number
	return (if positive then 1 else 0) - (if negative then 1 else 0)
end

renderBoard(round.pose.x, round.pose.z, round.pose.angle, nil, nil)
RunService:BindToRenderStep("SofaRound", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local a, w, s, d = held(key.A), held(key.W), held(key.S), held(key.D)
	local left, up, down, right = held(key.Left), held(key.Up), held(key.Down), held(key.Right)
	Simulation.step(round, level, { x = axis(d, a), z = axis(s, w) }, { x = axis(right, left), z = axis(down, up) }, dt)
	local pose = round.pose
	updateCamera(pose, dt)
	renderBoard(pose.x, pose.z, pose.angle, round.wall, round.anchor)
	hud.first(a, w, s, d, round.anchor == 1)
	hud.second(left, up, down, right, round.anchor == 2)
	local stage = stageAt(pose)
	local title, hint, impact = status(stage, pose)
	hud.update(stage, title, hint, round.elapsed, impact, round.mode == "complete", round.bumps)
end)
