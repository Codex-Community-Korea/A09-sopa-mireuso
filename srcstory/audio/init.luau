local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local ids = require(script.AssetIds)
local Audio = {}

local function soundId(key)
	local id = ids[key]
	if type(id) == "number" and id > 0 and id % 1 == 0 then return "rbxassetid://" .. tostring(id) end
	if type(id) == "string" and id:match("^%d+$") then return "rbxassetid://" .. id end
	return nil
end

function Audio.create()
	local loops = {}
	local random = Random.new()
	local function cue(key, position, volume)
		local id = soundId(key)
		if not id then return end
		local emitter
		if position then
			emitter = Instance.new("Attachment")
			emitter.Parent = workspace.Terrain
			emitter.WorldPosition = position
		end
		local sound = Instance.new("Sound")
		sound.SoundId, sound.Volume = id, volume or 0.55
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 9, 42
		sound.Parent = emitter or SoundService
		Debris:AddItem(emitter or sound, 12)
		pcall(function() sound:Play() end)
	end
	local function loop(channel, key, volume, fallback, speed)
		local current = loops[channel]
		local registered = key and soundId(key)
		local id = registered or (key and fallback)
		local playbackSpeed = if registered then 1 else speed or 1
		if current and current.SoundId == id then
			current.Volume, current.PlaybackSpeed = volume, playbackSpeed
			return
		end
		if current then current:Destroy(); loops[channel] = nil end
		if not id then return end
		local sound = Instance.new("Sound")
		sound.Name, sound.SoundId, sound.Volume, sound.Looped = channel, id, volume, true
		sound.PlaybackSpeed = playbackSpeed
		sound.Parent = SoundService
		loops[channel] = sound
		pcall(function() sound:Play() end)
	end
	local function impact(position, intensity, durability, source)
		local variant = if random:NextInteger(1, 2) == 1 then "_a" else "_b"
		local key = if durability <= 0 then "sofa_break_collapse" elseif source == "LiftDeck" then "sofa_hit_rail"
			elseif intensity >= 0.48 then "sofa_hit_heavy" .. variant else "sofa_bump_soft" .. variant
		cue(key, position, math.clamp(0.32 + intensity * 0.47, 0, 1))
	end
	local previousPhase, previousLine
	local function update(state)
		local phase, area = state:GetAttribute("Phase"), state:GetAttribute("Area")
		local line = state:GetAttribute("CustomerLine")
		local menu = state:GetAttribute("MenuScreen")
		local active = phase == "active" and (not menu or (menu == "play" and state:GetAttribute("MenuMode") == "story"))
		local strength = state:GetAttribute("WindStrength") or 0
		loop("배송 BGM", if phase == "failed" or phase == "settled" then nil else "bgm_couch_shuffle_loop", 0.22)
		local strong = if menu then 11 else 7
		local wind = if active and strength > 0.2 then (if strength >= strong then "wind_strong_loop" else "wind_light_loop") else nil
		local volume = if menu then math.clamp(strength / 34, 0.02, 0.37) else 0.28
		loop("강풍", wind, volume, if menu then "rbxasset://sounds/action_falling.ogg" else nil,
			math.clamp(0.72 + strength * 0.035, 0.72, 1.16))
		loop("사다리차", if active and state:GetAttribute("LiftMoving") then "lift_motor_loop" else nil, 0.37)
		loop("공사장", if active and (area == "Construction" or area == "Final" or area == "Pillar") then "site_ambience_loop" else nil, 0.23)
		loop("착암기", if active and area == "Final" then "site_jackhammer_loop" else nil, 0.11)
		if phase ~= previousPhase then
			if phase == "failed" then cue("contract_cancelled")
			elseif phase == "settled" then cue("delivery_success"); cue("customer_mumble_sigh") end
			previousPhase = phase
		end
		if line and line ~= "" and line ~= previousLine then
			cue(if phase == "briefing" then "customer_mumble_complaint"
				elseif phase == "returning" then "customer_mumble_side_eye" else "customer_mumble_snap", nil, 0.42)
		end
		previousLine = line
	end
	return { cue = cue, impact = impact, update = update }
end

return Audio
