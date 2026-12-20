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
	local function loop(channel, key, volume)
		local current = loops[channel]
		local id = key and soundId(key)
		if current and current.SoundId == id then return end
		if current then current:Destroy(); loops[channel] = nil end
		if not id then return end
		local sound = Instance.new("Sound")
		sound.Name, sound.SoundId, sound.Volume, sound.Looped = channel, id, volume, true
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
		local active = phase == "active"
		local strength = state:GetAttribute("WindStrength") or 0
		loop("배송 BGM", if phase == "failed" or phase == "settled" then nil else "bgm_couch_shuffle_loop", 0.22)
		loop("강풍", if active and strength > 0 then (if strength >= 7 then "wind_strong_loop" else "wind_light_loop") else nil, 0.28)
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
