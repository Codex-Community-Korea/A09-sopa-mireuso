--!strict

local RunService = game:GetService("RunService")

local CarryAnimation = {}
type Joint = Motor6D | AnimationConstraint
type Walk = { model: Instance?, joints: { [string]: Joint? }, phase: number, f: number, s: number, t: number, lowering: number }

local fallback: { [string]: string? } = {
	LeftHip = "Left Hip", RightHip = "Right Hip", LeftArm = "Left Shoulder", RightArm = "Right Shoulder",
}
local names = { "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle", "Waist", "Neck", "LeftArm", "RightArm" }

local function find(model: Instance, name: string): Joint?
	local alias = fallback[name]
	local joint = model:FindFirstChild(name, true) or (alias and model:FindFirstChild(alias, true))
	return if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then joint else nil
end

-- Convert anatomical body axes into the rig attachment's local coordinates.
local function set(joint: Joint?, pitch: number, yaw: number?, roll: number?)
	if not joint then return end
	local basis = joint.C0.Rotation
	joint.Transform = basis:Inverse() * CFrame.Angles(pitch, yaw or 0, roll or 0) * basis
end

local function approach(current: number, target: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-15 * dt))
end

local function leg(joints: { [string]: Joint? }, side: string, sign: number, phase: number, f: number, s: number, t: number, crouch: number)
	local wave = math.sin(phase) * sign
	local flight = math.max(0, math.cos(phase) * sign)
	local energy = math.min(1, math.abs(f) + math.abs(s) + math.abs(t) * 0.45)
	local hip = 0.035 + crouch * 0.48 + f * wave * 0.41
	local knee = crouch * -0.94 - energy * flight * 0.48 - 0.07
	local sway = s * wave * 0.26 + t * wave * 0.13
	set(joints[side .. "Hip"], hip, t * flight * sign * 0.21, sway)
	set(joints[side .. "Knee"], knee)
	set(joints[side .. "Ankle"], -hip * 0.55 - knee * 0.47, 0, -sway * 0.62)
end

function CarryAnimation.bind(carriers: { ObjectValue })
	local walks: { Walk } = {}
	for slot = 1, #carriers do
		walks[slot] = { joints = {}, phase = (slot - 1) * math.pi, f = 0, s = 0, t = 0, lowering = 0 }
	end
	RunService.PreSimulation:Connect(function(delta)
		local dt = math.min(delta, 0.075)
		for slot, walk in walks do
			local model = carriers[slot].Value
			if model ~= walk.model then
				for _, joint in walk.joints do if joint and joint.Parent then joint.Transform = CFrame.identity end end
				table.clear(walk.joints)
				walk.model = model
				walk.f, walk.s, walk.t, walk.lowering = 0, 0, 0, 0
				if model then
					for _, name in names do walk.joints[name] = find(model, name) end
				end
			end
			if not model then continue end
			walk.f = approach(walk.f, (model:GetAttribute("CarryForward") or 0) / 6.2, dt)
			walk.s = approach(walk.s, (model:GetAttribute("CarryLateral") or 0) / 6.2, dt)
			walk.t = approach(walk.t, (model:GetAttribute("CarryYaw") or 0) / 1.6, dt)
			walk.lowering = approach(walk.lowering, model:GetAttribute("CarryLower") or 0, dt)
			local f, s, t = math.clamp(walk.f, -1, 1), math.clamp(walk.s, -1, 1), math.clamp(walk.t, -1, 1)
			local pace = math.sqrt(f ^ 2 + s ^ 2) + math.abs(t) * 0.38
			if pace > 0.022 then walk.phase = (walk.phase + pace * 9.0 * dt) % (2 * math.pi) end
			local breath = math.sin(os.clock() * 3.1) * 0.012
			local joints, lower = walk.joints, walk.lowering
			leg(joints, "Left", 1, walk.phase, f, s, t, lower)
			leg(joints, "Right", -1, walk.phase, f, s, t, lower)
			local lean = -0.055 - f * 0.065 - lower * 0.24 + breath
			set(joints.Waist, lean, t * -0.035, s * 0.075)
			set(joints.Neck, -lean * 0.4, t * 0.055, -s * 0.045)
			-- Legacy six-part rigs have shoulders but no hand IK chain.
			set(joints.LeftArm, 1.14 - lower * 0.20 + breath, 0, -0.10)
			set(joints.RightArm, 1.14 - lower * 0.20 + breath, 0, 0.10)
		end
	end)
end

return CarryAnimation
