--!strict

export type Phase = "briefing" | "active" | "failed" | "delivered"
export type Contact = { wall: number, speed: number, sofa: boolean, fresh: boolean }
export type State = {
	phase: Phase, damage: number, lastGain: number, lastSpeed: number, lastDamageAt: number,
	lastContact: { [number]: number }, cornerSpoken: boolean, cornerUntil: number,
}

local Contract = {
	limit = 300, -- Tenths of a percent, for exact comparisons and display.
	cornerLine = "아니!!! 조심하라고 했잖아요!",
	introLine = "990만 원짜리 소파예요. 흠집 조심하세요. 파손 한도를 넘으면 배송비는 못 드려요!",
}

function Contract.new(): State
	return {
		phase = "briefing", damage = 0, lastGain = 0, lastSpeed = 0, lastDamageAt = -math.huge,
		lastContact = {}, cornerSpoken = false, cornerUntil = 0,
	}
end

function Contract.accept(state: State)
	if state.phase == "briefing" then state.phase = "active" end
end

function Contract.observe(state: State, impact: Contact, now: number, risk: number, corner: boolean, sample: number)
	if state.phase ~= "active" then return end
	local last = state.lastContact[impact.wall] or -math.huge
	state.lastContact[impact.wall] = now
	if corner and not state.cornerSpoken then
		state.cornerSpoken = true
		state.cornerUntil = now + 3.3
	end
	-- A sustained push into the same wall is a single hit, even across many physics frames.
	if not impact.fresh or now - last < 0.16 or now - state.lastDamageAt < 0.32 or impact.speed < 1.35 then return end
	local sourceWeight = if impact.sofa then 1 else 0.8
	local variation = 0.92 + 0.16 * math.clamp(sample, 0, 1)
	local amount = math.clamp((impact.speed - 1.05) * 1.72 * risk * sourceWeight * variation, 0, 14)
	local gain = math.floor(amount * 10 + 0.5)
	state.damage = math.min(1000, state.damage + gain)
	state.lastGain, state.lastSpeed, state.lastDamageAt = gain, impact.speed, now
	if state.damage > Contract.limit then state.phase = "failed" end
end

function Contract.deliver(state: State)
	if state.phase == "active" then state.phase = "delivered" end
end

return Contract
