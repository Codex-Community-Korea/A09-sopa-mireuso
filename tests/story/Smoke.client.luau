local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local player = Players.LocalPlayer
local pipe = ReplicatedStorage:WaitForChild("StorySmoke", 25)
if not pipe then return end
local hud = player.PlayerGui:WaitForChild("TopdownDeliveryHud")
local fx = player.PlayerGui:WaitForChild("SofaImpactFX", 15)
local virtual = UserInputService:CreateVirtualInput()
local state = ReplicatedStorage:WaitForChild("TopdownRound")
local lobby = state:FindFirstChild("LobbyControl")
local front = if lobby then player.PlayerGui:WaitForChild("SopaFrontEndGui", 12) else nil
local sawImpact = false
local sawSevereDamage = false
local heardWind = false
if lobby then
	RunService.Heartbeat:Connect(function()
		local wind = SoundService:FindFirstChild("강풍")
		if wind and wind:IsA("Sound") and wind.IsLoaded and wind.IsPlaying then heardWind = true end
	end)
end
state.Effects.OnClientEvent:Connect(function(kind, position, _, durability, loss)
	if kind ~= "Impact" or typeof(position) ~= "Vector3" or durability >= 100 or loss <= 0 then return end
	task.defer(function()
		sawImpact = sawImpact or fx:FindFirstChild("Impact", true) ~= nil
		local surface = player.PlayerGui:FindFirstChild("SofaDamageSurface")
		if surface and surface.Enabled and surface.DamageRegion.Stage4.Visible then sawSevereDamage = true end
	end)
end)
pipe.OnClientEvent:Connect(function(kind, data, extra)
	if kind == "Key" then
		virtual:SendKey(extra, Enum.KeyCode[data], false)
	elseif kind == "Lobby" then
		lobby:FireServer(data[1], state:GetAttribute("LobbyVersion"), data[2], data[3], data[4])
	elseif kind == "RetryOrder" then
		local root = hud:WaitForChild("ContractCancelled")
		local button = root:FindFirstChild("Action", true)
		pipe:FireServer("Failure", root.Visible and button.Text == "주문 다시 받기")
		local position = button.AbsolutePosition + button.AbsoluteSize / 2
		local inset = GuiService:GetGuiInset()
		for _, offset in { Vector2.zero, inset, -inset } do
			if state:GetAttribute("Phase") ~= "failed" then break end
			virtual:SendMouseButton(position + offset, Enum.UserInputType.MouseButton1, true, 0)
			task.wait(0.09)
			virtual:SendMouseButton(position + offset, Enum.UserInputType.MouseButton1, false, 0)
			task.wait(0.24)
		end
		if state:GetAttribute("Phase") == "failed" then
			virtual:SendKey(true, Enum.KeyCode.Return, false)
			task.wait(0.09)
			virtual:SendKey(false, Enum.KeyCode.Return, false)
		end
	elseif kind == "CheckChallenge" then
		local result = front.Backdrop.Scroller.Stage.Body.Paper.Result
		local expected = if data then "운반 성공!" else "운반 실패"
		pipe:FireServer(if data then "ChallengeWin" else "ChallengeLoss",
			front.Enabled and result.Visible and result.Title.Text == expected)
	elseif kind == "Walk" then
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		local i, at, peak = 1, os.clock(), root.Position.Y
		RunService:BindToRenderStep("StorySmokeWalk", Enum.RenderPriority.Last.Value, function()
			local target = data[i]
			local delta = if target then Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z) else Vector3.zero
			peak = math.max(peak, root.Position.Y)
			if target and delta.Magnitude < 0.39 then
				i += 1
				at = os.clock()
			elseif not target or os.clock() - at > 16 then
				humanoid:Move(Vector3.zero, false)
				RunService:UnbindFromRenderStep("StorySmokeWalk")
				pipe:FireServer("Walk", target == nil and peak > 11, string.format("point %d peak %.2f at %s", i, peak, tostring(root.Position)))
			else
				humanoid:Move(delta.Unit * math.min(1, delta.Magnitude * 1.5), false)
			end
		end)
	elseif kind == "Receipt" then
		local receipt = hud:FindFirstChild("DeliveryReceipt")
		local camera = workspace.CurrentCamera
		local cameraValid = if lobby then camera.CameraType == Enum.CameraType.Custom else camera.CFrame.LookVector.Y < -0.92
		pipe:FireServer("Receipt", receipt.Visible and receipt.SofaType.Text == "패브릭 3인용" and receipt.Durability.Text:find("%%") ~= nil
			and receipt.BossEnding.Text:find("드론", 1, true) ~= nil and sawImpact and sawSevereDamage and cameraValid,
			heardWind)
	end
end)
local started = os.clock()
while not lobby and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable and os.clock() - started < 8 do task.wait() end
pipe:FireServer("Ready", fx ~= nil and (if lobby then front and front.Enabled else workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable))
