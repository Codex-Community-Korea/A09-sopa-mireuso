local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pipe = ReplicatedStorage:WaitForChild("TopdownSmoke", 30)
local gui = player:WaitForChild("PlayerGui"):WaitForChild("TopdownDeliveryHud", 30)
if not pipe or not gui then return end
local virtual = UserInputService:CreateVirtualInput()
pipe.OnClientEvent:Connect(function(code, down)
	if code == "WalkTo" then
		local move = down
		local key = Enum.KeyCode[move.key]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then pipe:FireServer("WalkTo", false, move.id, "no character root"); return end
		local function arrived()
			return (root.Position[move.axis] - move.goal) * move.sign >= 0
		end
		if not arrived() then
			virtual:SendKey(true, key, false)
			local deadline = os.clock() + 7.5
			repeat RunService.Heartbeat:Wait() until arrived() or os.clock() >= deadline
			virtual:SendKey(false, key, false)
		end
		pipe:FireServer("WalkTo", arrived(), move.id, tostring(root.Position))
	elseif code == "InspectGait" then
		local deadline = os.clock() + 1.75
		repeat
			local character = player.Character
			local hip = character and (character:FindFirstChild("LeftHip", true) or character:FindFirstChild("Left Hip", true))
			if hip and (hip:IsA("Motor6D") or hip:IsA("AnimationConstraint")) then
				local _, angle = hip.Transform:ToAxisAngle()
				if angle > 0.12 then pipe:FireServer("Gait", true); return end
			end
			task.wait()
		until os.clock() >= deadline
		pipe:FireServer("Gait", false)
	elseif code == "InspectReceipt" then
		local card = gui:WaitForChild("DeliveryReceipt", 4)
		local deadline = os.clock() + 4
		while card and not card.Visible and os.clock() < deadline do task.wait() end
		pipe:FireServer("Receipt", card and card.Visible and card.Payout.Text:find("₩", 1, true) ~= nil
			and card.CustomerReview.Text:find("고객님", 1, true) ~= nil and card.BossEnding.Text:find("드론", 1, true) ~= nil)
	else
		virtual:SendKey(down, Enum.KeyCode[code], false)
	end
end)
local deadline = os.clock() + 5
while workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable and os.clock() < deadline do task.wait() end
local cameraDirection = workspace.CurrentCamera.CFrame.LookVector
pipe:FireServer("Ready", cameraDirection.Y < -0.91 and cameraDirection.Z < -0.1 and gui:FindFirstChild("ContractStatus") ~= nil
	and gui:FindFirstChild("CustomerDialogue") ~= nil)
