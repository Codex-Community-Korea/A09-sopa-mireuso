-- Run inside Roblox Studio with --task RunScript against the built local place.
local shared = assert(game:GetService("ReplicatedStorage"):FindFirstChild("SofaGame"), "missing shared modules")
local Simulation = require(shared.Simulation)
local level = require(shared.Corridor)
local starterScripts = game:GetService("StarterPlayer").StarterPlayerScripts
local client = assert(starterScripts:FindFirstChild("SofaClient"), "missing client script")
assert(client:IsA("LocalScript"), "SofaClient must run on the player")
assert(game:GetService("ServerScriptService").Setup:IsA("Script"), "missing server setup")

local renderBoard = require(client.Board).create(level)
local board = workspace.SofaBoard
local gui = Instance.new("Folder")
local round = Simulation.new(level)
local function reset()
	round = Simulation.new(level)
end
local hud = require(client.Hud).create(gui, reset)
local stop, right, left = { x = 0, z = 0 }, { x = 1, z = 0 }, { x = -1, z = 0 }
local up, down = { x = 0, z = -1 }, { x = 0, z = 1 }

local function drive(first, second, frames)
	for _ = 1, frames do
		Simulation.step(round, level, first, second, 1 / 60)
	end
	local pose = round.pose
	renderBoard(pose.x, pose.z, pose.angle, round.wall, round.anchor)
	hud.update("배송 검증", "", "", round.elapsed, round.mode == "blocked", round.mode == "complete", round.bumps)
	local expected = CFrame.new(pose.x, 0, pose.z) * CFrame.Angles(0, -pose.angle, 0)
	local actual = board.Sofa:GetPivot()
	assert((expected.Position - actual.Position).Magnitude < 0.01, "model position diverged from simulation")
	assert(expected.RightVector:Dot(actual.RightVector) > 0.999, "model angle diverged from simulation")
end

drive(down, down, 60)
assert(round.mode == "blocked" and round.bumps == 1, "wall contact missing")
reset()
drive(right, right, 157)
assert(round.pose.x > 2, "same-direction motion did not translate")
drive(stop, up, 180)
assert(math.abs(round.pose.angle + math.pi / 2) < 0.02, "first pivot failed")
drive(up, up, 187)
drive(right, right, 34)
drive(up, up, 108)
drive(left, left, 58)
drive(up, up, 132)
drive(right, stop, 180)
assert(math.abs(round.pose.angle + math.pi) < 0.02, "second pivot failed")
drive(right, right, 290)
assert(round.mode == "complete" and gui.SofaHud.DeliveryComplete.Visible, "completed delivery did not reach HUD")
reset()
drive(stop, stop, 1)
assert(round.pose.x == level.start.x and not gui.SofaHud.DeliveryComplete.Visible, "reset did not restore the start view")
print("PASS Studio place, board poses, HUD, collision, both pivots, full delivery, and reset")
