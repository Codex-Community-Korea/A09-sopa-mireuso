local Replicated = game:GetService("ReplicatedStorage")
local ServerScripts = game:GetService("ServerScriptService")
local Storage = game:GetService("ServerStorage")
local Physics = require(Replicated.Carry25Rules.CarryPhysics)
local Route = require(Replicated.Carry25Rules.Route)
local Scene = require(ServerScripts.Carry25Server.Scene)
local StoryCourse = require(ServerScripts.Carry25Server.StoryCourse)
local layout = require(Storage.CourseLayout.MapLayout)

local scene = Scene.create(true)
local story = StoryCourse.create(scene, Route, Physics, function() end, true)
assert(scene.world.IntroVisuals:FindFirstChild("AngryCustomer"), "truck customer missing")
assert(not story.course:FindFirstChild("HomeCustomer", true), "customer remains in the house")

local dt = 1 / 60
local zero = { x = 0, z = 0 }
local function dot(a, b, direction)
	return (a.x - b.x) * direction.X + (a.z - b.z) * direction.Z
end

local function measure(zone, epoch, localPose)
	local start = layout.WorldPose(story.course, localPose)
	assert(not Physics.blockingWall(story.level, start), zone .. " starts inside a wall")
	local sample = Physics.new(story.level)
	sample.pose = start
	story.gimmicks.step(sample, epoch, dt, true)
	local direction = story.course[zone .. "WindEffects"]:GetAttribute("Direction")
	local _, strength = story.gimmicks.status()
	assert(strength > 0 and dot(sample.drift, zero, direction) > 0, zone .. " effect disagrees with force")
	local upwind = { x = -direction.X, z = -direction.Z }
	local function attempt(first, second)
		story.gimmicks.reset()
		local round = Physics.new(story.level)
		round.pose = start
		for frame = 0, 47 do
			local movers, held = story.gimmicks.step(round, epoch + frame * dt, dt, true)
			assert(not held, zone .. " sample boarded the lift")
			Physics.step(round, story.level, first, second, dt, movers)
		end
		return round
	end
	local idle = attempt(zero, zero)
	local drift = dot(idle.pose, start, direction)
	for seat = 1, 2 do
		local before = Physics.carrier(start, idle.radius, seat)
		local after = Physics.carrier(idle.pose, idle.radius, seat)
		assert(dot(after, before, direction) > 0.45, zone .. " did not move both carriers")
	end
	local together = dot(attempt(upwind, upwind).pose, start, direction)
	local alone = math.min(dot(attempt(upwind, zero).pose, start, direction),
		dot(attempt(zero, upwind).pose, start, direction))
	print(string.format("WIND %s over 0.8s idle %.2f studs, both upwind %.2f studs, yaw %.1f degrees",
		zone, drift, together, math.deg(idle.pose.angle - start.angle)))
	assert(together < -1, zone .. " couldn't be countered by two carriers")
	return drift, alone - together
end

local deck = measure("DeckWind", 3.9, { x = 90, z = -28.2, angle = 0 })
local switchback = measure("SwitchbackWind", 2.2, { x = 90, z = -38.1, angle = -math.pi / 2 })
local final, cooperation = measure("FinalWind", 1.7, { x = 186.8, z = -19.1, angle = 0 })
assert(math.min(deck, switchback) > 0.8 and final > math.max(deck, switchback) * 1.6,
	"ordinary wind should move the crew clearly, with a substantially stronger final gust")
assert(cooperation > 1.2, "both carriers should make substantially more headway than either one alone")
print(string.format("WIND FinalWind upwind distance gained by cooperation %.2f studs", cooperation))
print("PASS Studio wind and empty delivery house")
