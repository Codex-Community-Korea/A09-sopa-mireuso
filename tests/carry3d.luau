--!strict

local Motion = require("../src3d/shared/CarryMotion")
local Route = require("../src3d/shared/Route")

local a = Motion.newHops()
local accepted, synced = Motion.hop(a, 1, 10)
assert(accepted and not synced, "one jumper should lift only their end")
accepted, synced = Motion.hop(a, 2, 10.18)
assert(accepted and synced, "second player inside the timing window should trigger a combo")
assert(not Motion.hop(a, 2, 10.22), "held or repeated jump shouldn't add another impulse")
print("PASS immediate team hop and repeated-input cooldown")

local b = Motion.newHops()
Motion.hop(b, 2, 10)
accepted, synced = Motion.hop(b, 1, 10.33)
assert(accepted and not synced, "late jump must not add the combo impulse")
accepted, synced = Motion.hop(b, 2, 10.66)
assert(accepted and not synced, "a jump window must expire")
local c = Motion.newHops()
Motion.hop(c, 2, 17)
accepted, synced = Motion.hop(c, 1, 17.2)
assert(accepted and synced, "either player can lead the combo")
print("PASS expired window and reverse jump order")

local goal = Route.goal
local resting = goal.y + Motion.halfHeight
assert(Motion.delivered(goal.x, resting, goal.z, goal.yaw, 1, goal))
assert(Motion.delivered(goal.x, resting, goal.z, goal.yaw + math.pi, 1, goal))
assert(not Motion.delivered(goal.x + 1.15, resting, goal.z, goal.yaw, 1, goal))
assert(not Motion.delivered(goal.x, resting + 0.4, goal.z, goal.yaw, 1, goal))
assert(not Motion.delivered(goal.x, resting, goal.z, goal.yaw, 0.75, goal))
assert(not Motion.delivered(goal.x, resting, goal.z, goal.yaw + math.pi / 2, 1, goal))
print("PASS centered, grounded, upright delivery bounds")
