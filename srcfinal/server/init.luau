local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Rules = require(ServerStorage.CornerChallenge.ChallengeRules)
local Scene = require(ServerStorage.CornerChallenge.ChallengeScene)
local Records = require(script.Records)

local Modes = {}
local ORIGIN = CFrame.new(134, 0, 0)
local LIMIT = 180

function Modes.create(state, slots, isSolo, change, physics)
	local records = Records.create(Rules, LIMIT)
	local modes = { screen = "menu", mode = "story" }
	local selected, ready, attempt = nil, {}, nil
	local sequence = 0
	local remote = Instance.new("RemoteEvent")
	remote.Name, remote.Parent = "LobbyControl", state
	local displayed = Instance.new("ObjectValue")
	displayed.Name, displayed.Parent = "ChallengeSofa", state
	local function publish()
		state:SetAttribute("MenuMode", modes.mode)
		state:SetAttribute("ChallengeLength", selected and selected.length or nil)
		state:SetAttribute("ChallengeWidth", selected and selected.width or nil)
		state:SetAttribute("LobbyReady1", ready[1] == true)
		state:SetAttribute("LobbyReady2", ready[2] == true)
		state:SetAttribute("LobbyVersion", sequence)
		state:SetAttribute("MenuScreen", modes.screen)
	end
	local function clearAttempt()
		if attempt then
			displayed.Value = nil
			attempt.world:Destroy()
			attempt = nil
		end
	end
	local function go(screen)
		change()
		clearAttempt()
		table.clear(ready)
		sequence += 1
		modes.screen = screen
		publish()
	end
	local function createAttempt()
		local world = Instance.new("Folder")
		world.Name, world.Parent = "CornerChallenge", workspace
		local level = Scene.WorldLevel(selected, ORIGIN)
		local config = selected
		level.finishCheck = function(pose) return Rules.IsDelivered(config, Scene.LocalPose(pose, ORIGIN)) end
		Scene.CreateCourse(ORIGIN, world, true)
		local finish
		for _, preset in Rules.Presets do
			if preset.length == selected.length and preset.width == selected.width then finish = preset.finish; break end
		end
		local sofa, grips = Scene.CreateSofa(selected, Scene.PoseFrame(level.start, nil, 0), world, finish)
		displayed.Value = sofa
		-- Keep the delivered model and anchors stationary until the crew starts the next attempt.
		attempt = { world = world, sofa = sofa, grips = grips, level = level, round = physics.new(level),
			elapsed = 0, config = selected }
	end

	function modes.roster()
		table.clear(ready)
		if modes.screen == "play" and modes.mode == "challenge" then
			modes.finish(nil, "운반자가 자리를 떠났어요. 같은 조건으로 다시 도전할 수 있습니다.")
		elseif modes.screen == "lobby" then publish() end
	end

	function modes.finish(result, message)
		if not attempt or modes.screen ~= "play" then return end
		for _, player in slots do if player and result then records.save(player, result) end end
		state:SetAttribute("ChallengeSucceeded", result ~= nil)
		state:SetAttribute("ChallengeTime", if result then result.elapsedMs else 0)
		state:SetAttribute("ChallengeMessage", message)
		modes.screen = "result"
		publish()
	end

	function modes.update(occupied, a, b, dt)
		if not attempt or not occupied or modes.screen ~= "play" then return end
		local current = attempt
		current.elapsed += math.min(dt, 0.12)
		physics.step(current.round, current.level, a, b, dt)
		if current.round.mode == "complete" then
			local result = Rules.Result(current.config, Scene.LocalPose(current.round.pose, ORIGIN), current.elapsed)
			if result then modes.finish(result, "두 운반자와 소파가 배송선 안으로 들어왔어요.") end
		elseif current.elapsed >= LIMIT then
			modes.finish(nil, "3분 안에 배송하지 못했어요. 모서리에서 한 명이 잠시 멈춰 보세요.")
		end
		current.sofa:PivotTo(Scene.PoseFrame(current.round.pose, nil, 0))
	end

	function modes.attempt()
		return attempt
	end

	function modes.storyPlaying()
		return modes.screen == "play" and modes.mode == "story"
	end

	remote.OnServerEvent:Connect(function(player, action, version, value, length, width)
		local slot = if slots[1] == player then 1 elseif slots[2] == player then 2 else nil
		if not slot then remote:FireClient(player, "거치대 두 자리가 사용 중입니다."); return end
		if version ~= sequence then remote:FireClient(player, "대기실 상태가 바뀌었어요. 다시 시도하세요."); return end
		if action == "Select" and (modes.screen == "menu" or modes.screen == "setup" or modes.screen == "result") then
			if value ~= "story" and value ~= "challenge" then return end
			local config = if value == "challenge" then Rules.Configure(length, width) else nil
			if value == "challenge" and not config then remote:FireClient(player, "길이와 폭을 0.10스터드 단위로 맞춰 주세요."); return end
			modes.mode, selected = value, config
			go("lobby")
		elseif action == "Ready" and modes.screen == "lobby" and type(value) == "boolean" then
			ready[slot] = value
			publish()
		elseif action == "Start" and modes.screen == "lobby" then
			local solo = isSolo()
			if (solo and ready[slot]) or (slot == 1 and slots[2] and ready[1] and ready[2]) then
				-- Construct the entire world before exposing the new scene to players.
				change()
				if modes.mode == "challenge" then createAttempt() end
				sequence += 1
				modes.screen = "play"
				publish()
			else
				remote:FireClient(player, "두 운반자가 준비되면 A가 출발을 누르세요.")
			end
		elseif action == "LobbyBack" and modes.screen == "lobby" then
			go(if modes.mode == "challenge" then "setup" else "menu")
		elseif action == "Menu" then
			if modes.screen == "play" and slots[1] and not isSolo() and slot ~= 1 then
				remote:FireClient(player, "운반자 A가 플레이 중에 모드를 종료할 수 있어요.")
			else
				go("menu")
			end
		elseif action == "GiveUp" and modes.screen == "play" and modes.mode == "challenge" then
			modes.finish(nil, "이번 도전을 접었어요. 소파를 바꾸거나 같은 조건으로 다시 도전하세요.")
		end
	end)
	Players.PlayerAdded:Connect(records.load)
	for _, player in Players:GetPlayers() do records.load(player) end
	publish()
	return modes
end

return Modes
