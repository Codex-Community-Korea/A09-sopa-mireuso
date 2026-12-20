local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local pipe = ReplicatedStorage:WaitForChild("StorySmoke", 25)
if not pipe then return end
local hud = player.PlayerGui:WaitForChild("TopdownDeliveryHud")
local fx = player.PlayerGui:WaitForChild("SofaImpactFX", 15)
local virtual = UserInputService:CreateVirtualInput()
local state = ReplicatedStorage:WaitForChild("TopdownRound")
local sawImpact = false
local sawSevereDamage = false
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
		pipe:FireServer("Receipt", receipt.Visible and receipt.SofaType.Text == "패브릭 3인용" and receipt.Durability.Text:find("%%") ~= nil
			and receipt.BossEnding.Text:find("드론", 1, true) ~= nil and sawImpact and sawSevereDamage and camera.CFrame.LookVector.Y < -0.92)
	end
end)
local started = os.clock()
while workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable and os.clock() - started < 8 do task.wait() end
pipe:FireServer("Ready", fx ~= nil and workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable)
