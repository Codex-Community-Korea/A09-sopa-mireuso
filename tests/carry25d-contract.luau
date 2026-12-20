--!strict

local Contract = require("../src25d/Contract")
local Physics = require("../src25d/CarryPhysics")
local route = require("../src25d/Route")
local right = { x = 1, z = 0 }
local hit = { wall = 12, sofa = true, fresh = true, speed = 6.2 }
local state = Contract.new()

Contract.observe(state, hit, 0, 0.82, true, 0.5)
assert(state.phase == "briefing" and state.damage == 0 and not state.cornerSpoken)
Contract.accept(state, 0)
local tap = table.clone(hit)
tap.speed = 0.7
Contract.observe(state, tap, 1, 0.82, true, 0.5)
assert(state.damage == 0 and state.cornerSpoken and state.cornerUntil > 4)
local firstLine = state.cornerUntil
Contract.observe(state, hit, 2, 0.82, true, 0.5)
assert(state.damage > 100 and state.damage < 130 and state.cornerUntil == firstLine)
local firstDamage = state.damage
for index = 1, 30 do Contract.observe(state, hit, 2 + index / 60, 0.82, true, 0.5) end
assert(state.damage == firstDamage, "sustained wall pressure must not multiply the first hit")
local rest = table.clone(hit)
rest.fresh = false
Contract.observe(state, rest, 3, 0.82, true, 0.5)
assert(state.damage == firstDamage, "holding the same position then repressing should not be a fresh collision")
Contract.observe(state, hit, 4, 0.82, true, 0.5)
assert(state.damage == firstDamage * 2)
print("PASS contract gate, once-only corner line, gentle contact, hit deduplication and a fresh reimpact")

local function damageAt(risk: number, sample: number, sofa: boolean): number
	local nextState = Contract.new()
	Contract.accept(nextState, 0)
	Contract.observe(nextState, { wall = 1, sofa = sofa, fresh = true, speed = 6.2 }, 1, risk, false, sample)
	return nextState.damage
end

assert(damageAt(1.3, 0.5, true) > damageAt(0.82, 0.5, true))
assert(damageAt(1, 0.5, false) < damageAt(1, 0.5, true))
local low, high = damageAt(1, 0, true), damageAt(1, 1, true)
assert(high > low and high / low < 1.2)
state.damage = Contract.maxDurability - damageAt(0.82, 0.5, true) - 1
Contract.observe(state, hit, 5, 0.82, true, 0.5)
assert(Contract.durability(state) == 0.1 and state.phase == "active")
Contract.observe(state, hit, 6, 0.82, true, 0.5)
assert(state.phase == "failed" and Contract.durability(state) == 0 and state.lastGain == 1)
Contract.place(state, 5)
Contract.confirm(state, 7)
Contract.accept(state, 7)
assert(state.phase == "failed")
state = Contract.new()
assert(state.phase == "briefing" and state.damage == 0 and not state.cornerSpoken)
Contract.accept(state, 100)
state.damage = 175
Contract.place(state, 4)
local function waitingForReceipt(contract: Contract.State): boolean
	return contract.phase == "returning" and contract.receipt == nil
end
assert(waitingForReceipt(state) and Contract.elapsed(state, 140) == 40)
Contract.observe(state, hit, 141, 1.1, true, 0.5)
assert(state.damage == 175, "placed sofas should no longer gain contract damage")
Contract.confirm(state, 142)
assert(state.receipt == nil, "confirming while lowering should not settle the contract")
Contract.finishPlacement(state, 143.5)
Contract.confirm(state, 145.7)
local receipt = assert(state.receipt)
assert(state.phase == "settled" and receipt.elapsed == 43 and receipt.bumps == 4)
assert(receipt.durability == 82.5 and receipt.payout == 99000 and receipt.score == 840 and receipt.sofaType == Contract.sofaType)
Contract.confirm(state, 200)
assert(state.receipt == receipt and math.abs(Contract.elapsed(state, 230) - 43.5) < 0.001)
print("PASS risk scaling, limited variation, strict damage cap, failure priority, and retry")
print("PASS placement waits for confirmation, receipt math, and settlement freezes time")

local round = Physics.new(route)
local fresh = nil
for _ = 1, 190 do
	Physics.step(round, route, right, right, 1 / 60)
	if round.impact and round.impact.fresh then fresh = round.impact end
end
assert(fresh and fresh.wall == 12 and math.abs(fresh.speed - 6.2) < 0.08 and fresh.x > route.corner.nearX)
assert(round.impact and not round.impact.fresh)
local event = assert(fresh)
state = Contract.new()
Contract.accept(state, 0)
Contract.observe(state, event, 1, route.corner.impactRisk, true, 0.5)
assert(state.damage > 0 and state.cornerSpoken)
print("PASS scored damage uses measured pre-projection wall impact speed")
