local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pipe = ReplicatedStorage:WaitForChild("TopdownSmoke", 30)
local gui = player:WaitForChild("PlayerGui"):WaitForChild("TopdownDeliveryHud", 30)
if not pipe or not gui then return end
local virtual = UserInputService:CreateVirtualInput()
pipe.OnClientEvent:Connect(function(code, down)
	virtual:SendKey(down, Enum.KeyCode[code], false)
end)
local deadline = os.clock() + 5
while workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable and os.clock() < deadline do task.wait() end
local cameraDirection = workspace.CurrentCamera.CFrame.LookVector
pipe:FireServer(cameraDirection.Y < -0.91 and cameraDirection.Z < -0.1 and gui:FindFirstChild("ContractStatus") ~= nil
	and gui:FindFirstChild("CustomerDialogue") ~= nil)
