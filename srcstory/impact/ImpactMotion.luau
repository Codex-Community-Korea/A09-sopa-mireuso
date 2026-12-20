--!strict
local ImpactMotion = {}

export type Pulse = {started: number, power: number, phase: number}

local STYLE = table.freeze({
	table.freeze({word = "BONK!", color = 0xFFE28B, accent = 0xDA743F, rays = 7, particles = 8, duration = 0.67, size = 39}),
	table.freeze({word = "WHAM!", color = 0xFFAA4D, accent = 0xE15B42, rays = 10, particles = 14, duration = 0.75, size = 51}),
	table.freeze({word = "KRAK!", color = 0xFFE28B, accent = 0xF23C56, rays = 14, particles = 24, duration = 0.85, size = 65}),
})

function ImpactMotion.style(intensity: number)
	return STYLE[if intensity < 0.34 then 1 elseif intensity < 0.70 then 2 else 3]
end

function ImpactMotion.duration(intensity: number): number
	return 0.16 + 0.28 * intensity
end

function ImpactMotion.sample(pulses: {Pulse}, now: number): (number, number, number)
	local x, y, roll = 0, 0, 0
	for _, pulse in ipairs(pulses) do
		local age = now - pulse.started
		local t = age / ImpactMotion.duration(pulse.power)
		if t >= 0 and t < 1 then
			local decay = (1 - t)^2 * pulse.power
			local phase = pulse.phase
			x += math.sin(age * 51 + phase) * 0.20 * decay
			y += math.cos(age * 64 + phase) * 0.13 * decay
			roll += math.sin(age * 56 + phase) * math.rad(1.18) * decay
		end
	end
	return math.clamp(x, -0.22, 0.22), math.clamp(y, -0.15, 0.15), math.clamp(roll, -math.rad(1.3), math.rad(1.3))
end

return ImpactMotion
