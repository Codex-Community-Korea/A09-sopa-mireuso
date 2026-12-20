local storage = game:GetService("ServerStorage")
local shared = game:GetService("ReplicatedStorage").Carry25Rules
local Physics = require(shared.CarryPhysics)
local Route = require(shared.Route)
local Contract = require(shared.Contract)
local Layout = require(storage.CourseLayout.MapLayout)
local server = game:GetService("ServerScriptService").Carry25Server
local Story = require(server.StoryCourse)
local Scene = require(server.Scene)
local Driver = require(game:GetService("ServerScriptService").StoryDriver)
local ZERO = { x = 0, z = 0 }
local DT = 1 / 30
local scene = Scene.create(true)
local story = Story.create(scene, Route, Physics, function() end)

local function simulate(branch)
	print("ROUTE " .. branch .. " begin")
	story.gimmicks.reset()
	local level = story.level
	local round = Physics.new(level)
	local contract = Contract.new()
	Contract.accept(contract, 0)
	local targets = Driver.targets(story.course, Layout, branch)
	local index, total, began, ticks = 1, 0, 0, 0
	local damageSources = {}
	local sawLift = false
	local peakHeight = 0
	while index <= #targets and round.mode ~= "complete" do
		total += DT
		ticks += 1
		assert(ticks < 5000, branch .. " exceeded the simulation budget at target " .. tostring(index))
		local target = targets[index]
		local movers, held, height, drop = story.gimmicks.step(round, total, DT, true)
		sawLift = sawLift or held
		peakHeight = math.max(height, peakHeight)
		if not held then
			local first, second = Driver.motion(round.pose, target, round.radius)
			if not first and not target.board and (not target.waitFor or story.gimmicks.windows()[target.waitFor]) then
				index += 1
				began = total
			elseif target.board and sawLift then
				index += 1
				began = total
			end
			Physics.step(round, level, first or ZERO, second or ZERO, DT, movers)
			local hit = round.impact or drop
			if hit then
				local id, risk, source = story.gimmicks.contact(hit.wall)
				local loss = Contract.observe(contract, { wall = id, speed = hit.speed, sofa = hit.sofa, fresh = hit.fresh }, total,
					hit.risk or risk, false, 0.5)
				if loss > 0 then
					local name = source or tostring(id)
					damageSources[name] = (damageSources[name] or 0) + loss
				end
			end
		end
		if total - began > 16 then
			local p = story.course:GetPivot():PointToObjectSpace(Vector3.new(round.pose.x, 0, round.pose.z))
			local goal = story.course:GetPivot():PointToObjectSpace(Vector3.new(target.x, 0, target.z))
			error(string.format("ROUTE %s stalled %s local=%s goal=%s yaw=%.3f target=%.3f wall=%s lift=%s durability=%.1f t=%.1f",
				branch, target.name, tostring(p), tostring(goal), round.pose.angle, target.angle, tostring(round.wall),
				story.gimmicks.status(), Contract.durability(contract), total))
		end
		if ticks % 450 == 0 then
			print(string.format("ROUTE %s %.0fs %s", branch, total, target.name))
			task.wait()
		end
	end
	assert(round.mode == "complete", branch .. " ended without reaching the goal")
	assert(peakHeight > 1.5, branch .. " did not use the ladder truck")
	assert(contract.phase == "active", branch .. " lost all durability before completion")
	for source, loss in damageSources do print(string.format("ROUTE %s impact %s %.1f", branch, source, loss)) end
	print(string.format("PASS ROUTE %s %.1fs durability=%.1f bumps=%d lift=%.1f", branch, total,
		Contract.durability(contract), round.bumps, peakHeight))
end

simulate("shortcut")
simulate("detour")
