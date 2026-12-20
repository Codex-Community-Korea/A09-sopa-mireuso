--!strict

export type Phase = "briefing" | "active" | "failed" | "returning" | "settled"
export type Contact = { wall: number, speed: number, sofa: boolean, fresh: boolean }
export type Receipt = { damage: number, elapsed: number, bumps: number, payout: number, score: number, review: string }
export type State = {
	phase: Phase, damage: number, lastGain: number, lastSpeed: number, lastDamageAt: number,
	lastContact: { [number]: number }, cornerSpoken: boolean, cornerUntil: number,
	startedAt: number?, endedAt: number?, deliveryBumps: number, receipt: Receipt?,
}

local Contract = {
	limit = 300, -- Tenths of a percent, for exact comparisons and display.
	baseFee = 120000,
	cornerLine = "아니!!! 조심하라고 했잖아요!",
	introLine = "990만 원짜리 소파예요. 흠집 조심하세요. 파손 한도를 넘으면 배송비는 못 드려요!",
	bossLine = "사장님: 다음엔 드론으로 보내자. 소파가 몇 킬로인지는… 날리고 나서 알아보지 뭐.",
}

function Contract.new(): State
	return {
		phase = "briefing", damage = 0, lastGain = 0, lastSpeed = 0, lastDamageAt = -math.huge,
		lastContact = {}, cornerSpoken = false, cornerUntil = 0, deliveryBumps = 0,
	}
end

function Contract.accept(state: State, now: number)
	if state.phase == "briefing" then state.phase, state.startedAt = "active", now end
end

function Contract.elapsed(state: State, now: number): number
	local start = state.startedAt
	return if start then math.max(0, (state.endedAt or now) - start) else 0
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
	if state.damage > Contract.limit then state.phase, state.endedAt = "failed", now end
end

function Contract.place(state: State, bumps: number)
	if state.phase == "active" then state.phase, state.deliveryBumps = "returning", bumps end
end

function Contract.confirm(state: State, now: number)
	if state.phase ~= "returning" then return end
	state.phase, state.endedAt = "settled", now
	local seconds = math.floor(Contract.elapsed(state, now))
	local score = math.max(0, math.floor(1000 - 1.2 * state.damage - 12 * state.deliveryBumps - 5 * math.max(0, seconds - 25)))
	local review = if score >= 900 then "고객님: 흠집도 거의 없네요. 배송 확인할게요. 사실 그 소파, 무료 나눔이었어요!"
		elseif score >= 750 then "고객님: 모서리에 자국이 좀 보여요. 그래도 배치는 딱이네요. 배송 확인할게요. 소파는 무료로 받았거든요."
		else "고객님: 쿵쿵 소리가 꽤 나던데요. 확인은 해드릴게요. 사실 무료 나눔 소파였어요."
	state.receipt = {
		damage = state.damage, elapsed = seconds, bumps = state.deliveryBumps,
		payout = math.floor(Contract.baseFee * (1000 - state.damage) / 1000 + 0.5), score = score, review = review,
	}
end

return Contract
