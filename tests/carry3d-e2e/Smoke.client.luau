local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("DeliveryRound", 25)
local pipe = ReplicatedStorage:WaitForChild("DeliverySmoke", 25)
local hud = player:WaitForChild("PlayerGui"):WaitForChild("CarryHud", 25)
if not state or not pipe or not hud then return end
local virtualInput = UserInputService:CreateVirtualInput()

local movement = Vector3.zero
RunService:BindToRenderStep("SmokeWalk", Enum.RenderPriority.Input.Value + 1, function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid:Move(movement, false) end
end)
local keys = { Grip = Enum.KeyCode.E, Hop = Enum.KeyCode.Space, Restart = Enum.KeyCode.R }
pipe.OnClientEvent:Connect(function(action, direction)
	if action == "Walk" then
		movement = direction
	else
		if typeof(direction) == "number" then
			task.wait(math.max(0, direction - workspace:GetServerTimeNow()))
		end
		local key = keys[action]
		virtualInput:SendKey(true, key, false)
		task.wait(0.065)
		virtualInput:SendKey(false, key, false)
	end
end)
pipe:FireServer()
