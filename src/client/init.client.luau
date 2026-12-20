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

local function reset()
	table.clear(pressed)
	round = Simulation.new(level)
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

local function status(): (string, string)
	if round.mode == "complete" then
		return "배송 완료", "R 키 또는 버튼으로 다시 시작할 수 있어요."
	elseif round.mode == "blocked" then
		return "벽에 걸렸어요", "같이 물러서거나, 한쪽을 고정하고 각도를 바꿔보세요."
	elseif round.mode == "mismatch" then
		return "두 방향이 달라요", "한 방향으로 맞추거나 한 사람이 키를 놓으세요."
	elseif round.anchor then
		local anchor = if round.anchor == 1 then "A" else "B"
		local title = if round.mode == "turn" then anchor .. " 끝을 중심으로 회전 중" else anchor .. " 끝을 고정했어요"
		return title, "움직이는 쪽은 소파 길이와 직각에 가까운 방향으로 미세요."
	elseif math.abs(math.cos(round.pose.angle)) < 0.32 then
		return "세로로 돌렸어요", "W와 ↑를 함께 눌러 배송 구역으로 들어가세요."
	elseif round.pose.x >= level.turnMarker.x - 0.4 then
		return "여기서 소파를 돌려보세요", "A는 키를 놓고, B만 ↑를 길게 눌러보세요."
	else
		return "두 사람이 함께 밀어요", "D와 →를 함께 눌러 바닥의 회전 표시까지 이동하세요."
	end
end

local currentCamera: Camera? = nil
local currentViewport = Vector2.zero
local function updateCamera()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	if viewport.Y <= 0 or viewport.X <= 0 then return end
	if camera ~= currentCamera or viewport ~= currentViewport or camera.CameraType ~= Enum.CameraType.Scriptable then
		local fov = 25
		local vertical = math.max(level.view.depth / 0.61, level.view.width / (0.86 * viewport.X / viewport.Y))
		local height = vertical / (2 * math.tan(math.rad(fov / 2)))
		local focus = Vector3.new(level.view.x, 0, level.view.z + vertical * 0.045)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = fov
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, height, 0), focus, Vector3.new(0, 0, -1))
		camera.Focus = CFrame.new(focus)
		currentCamera, currentViewport = camera, viewport
	end
end

local function held(code: Enum.KeyCode): boolean
	return pressed[code] == true
end

local function axis(positive: boolean, negative: boolean): number
	return (if positive then 1 else 0) - (if negative then 1 else 0)
end

renderBoard(round.pose.x, round.pose.z, round.pose.angle, nil, nil)
RunService:BindToRenderStep("SofaRound", Enum.RenderPriority.Camera.Value + 1, function(dt)
	updateCamera()
	local a, w, s, d = held(key.A), held(key.W), held(key.S), held(key.D)
	local left, up, down, right = held(key.Left), held(key.Up), held(key.Down), held(key.Right)
	Simulation.step(round, level, { x = axis(d, a), z = axis(s, w) }, { x = axis(right, left), z = axis(down, up) }, dt)
	local pose = round.pose
	renderBoard(pose.x, pose.z, pose.angle, round.wall, round.anchor)
	hud.first(a, w, s, d, round.anchor == 1)
	hud.second(left, up, down, right, round.anchor == 2)
	local title, hint = status()
	hud.update(title, hint, round.elapsed, round.mode == "blocked", round.mode == "complete")
end)
