--!strict

export type Phase = "briefing" | "active" | "failed" | "returning" | "settled"
export type Contact = { wall: number, speed: number, sofa: boolean, fresh: boolean }
export type Receipt = { durability: number, elapsed: number, bumps: number, payout: number, score: number, review: string, sofaType: string }
export type State = {
	phase: Phase, damage: number, lastGain: number, lastSpeed: number, lastDamageAt: number,
	lastContact: { [number]: number }, cornerSpoken: boolean, cornerUntil: number,
	startedAt: number?, placedAt: number?, endedAt: number?, deliveryBumps: number, receipt: Receipt?,
}

local Contract = {
	maxDurability = 1000, -- Tenths of a percent.
	baseFee = 120000,
	sofaType = "패브릭 3인용",
	tuning = {
		minSpeed = 1.35, damageScale = 2.85, heavySpeed = 6, extraHeavyScale = 0.65,
		carrierWeight = 0.8, variation = 0.08, maxHit = 26,
		sameContactGap = 0.24, betweenHits = 0.32, parSeconds = 180,
	},
	cornerLine = "아니!!! 조심하라고 했잖아요!",
	introLine = "990만 원짜리 소파예요. 조심해요! 멀쩡한 만큼 배송비를 드리고, 내구도가 0%면 계약 취소예요.",
	revealLine = "가격표가 뒤집혔다. 990만 원이 아니라… 무료 나눔?",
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
	return if start then math.max(0, (state.placedAt or state.endedAt or now) - start) else 0
end

function Contract.durability(state: State): number
	return (Contract.maxDurability - state.damage) / 10
end

function Contract.observe(state: State, impact: Contact, now: number, risk: number, corner: boolean, sample: number): number
	if state.phase ~= "active" then return 0 end
	local last = state.lastContact[impact.wall] or -math.huge
	state.lastContact[impact.wall] = now
	if corner and not state.cornerSpoken then
		state.cornerSpoken = true
		state.cornerUntil = now + 3.3
	end
	-- A sustained push into the same wall is a single hit, even across many physics frames.
	local tuning = Contract.tuning
	if not impact.fresh or now - last < tuning.sameContactGap or now - state.lastDamageAt < tuning.betweenHits
		or impact.speed <= tuning.minSpeed then return 0 end
	local sourceWeight = if impact.sofa then 1 else tuning.carrierWeight
	local variation = 1 + tuning.variation * (2 * math.clamp(sample, 0, 1) - 1)
	local strength = (impact.speed - tuning.minSpeed) * tuning.damageScale + math.max(0, impact.speed - tuning.heavySpeed) ^ 2 * tuning.extraHeavyScale
	local amount = math.clamp(strength * risk * sourceWeight * variation, 0, tuning.maxHit)
	local gain = math.min(Contract.maxDurability - state.damage, math.floor(amount * 10 + 0.5))
	if gain == 0 then return 0 end
	state.damage += gain
	state.lastGain, state.lastSpeed, state.lastDamageAt = gain, impact.speed, now
	if state.damage == Contract.maxDurability then state.phase, state.endedAt = "failed", now end
	return gain / 10
end

function Contract.place(state: State, bumps: number)
	if state.phase == "active" then state.phase, state.deliveryBumps = "returning", bumps end
end

function Contract.finishPlacement(state: State, now: number)
	if state.phase == "returning" and not state.placedAt then state.placedAt = now end
end

function Contract.confirm(state: State, now: number)
	if state.phase ~= "returning" or not state.placedAt then return end
	state.phase, state.endedAt = "settled", now
	local seconds = math.floor(Contract.elapsed(state, now))
	local durability = Contract.durability(state)
	local score = math.max(0, math.floor(1000 - 8 * (100 - durability) - 5 * state.deliveryBumps - 2 * math.max(0, seconds - Contract.tuning.parSeconds)))
	local review = if durability >= 90 then "고객님: 흠집도 거의 없네요. 다음 무료 나눔 때도 부탁할게요!"
		elseif durability >= 50 then "고객님: 모서리에 자국은 좀 있지만 자리는 딱 맞네요. 확인할게요."
		else "고객님: 쿵쿵 소리가 꽤 나던데요. 앉을 자리는 남았으니 확인은 해드릴게요."
	state.receipt = {
		durability = durability, elapsed = seconds, bumps = state.deliveryBumps, sofaType = Contract.sofaType,
		payout = math.floor(Contract.baseFee * durability / 100 + 0.5), score = score, review = review,
	}
end

return Contract
