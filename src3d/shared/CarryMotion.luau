--!strict

export type Goal = { x: number, y: number, z: number, halfX: number, halfZ: number, yaw: number }
export type Hops = { lastAt: { number }, lastSyncAt: number }

local Motion = {
	halfLength = 3.4,
	halfHeight = 1.02,
	halfDepth = 1.23,
	handleOffset = 3.63,
	syncWindow = 0.30,
	hopCooldown = 0.55,
}

function Motion.newHops(): Hops
	return { lastAt = { -math.huge, -math.huge }, lastSyncAt = -math.huge }
end

function Motion.hop(hops: Hops, slot: number, now: number): (boolean, boolean)
	if now - hops.lastAt[slot] < Motion.hopCooldown then return false, false end
	local partner = hops.lastAt[3 - slot]
	local synced = partner > hops.lastSyncAt and now - partner <= Motion.syncWindow
	hops.lastAt[slot] = now
	if synced then hops.lastSyncAt = now end
	return true, synced
end

function Motion.delivered(x: number, y: number, z: number, yaw: number, upright: number, goal: Goal): boolean
	if math.abs(y - goal.y - Motion.halfHeight) > 0.18 or upright < 0.96 then return false end
	if math.abs(math.cos(yaw - goal.yaw)) < math.cos(math.rad(12)) then return false end
	local alongX, alongZ = math.abs(math.cos(yaw)), math.abs(math.sin(yaw))
	return math.abs(x - goal.x) + alongX * Motion.halfLength + alongZ * Motion.halfDepth <= goal.halfX
		and math.abs(z - goal.z) + alongZ * Motion.halfLength + alongX * Motion.halfDepth <= goal.halfZ
end

return Motion
