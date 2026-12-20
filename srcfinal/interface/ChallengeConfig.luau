--!strict
-- Presentation data for the fixed 5.60 stud, 90-degree corridor.
export type PresetId = "Warmup" | "Classic" | "Long" | "Wide" | "Record"
export type Dimensions = { length: number, width: number, presetId: PresetId? }
type Preset = { id: PresetId, title: string, length10: number, width10: number, rgb: { number } }

local ChallengeConfig = {}
ChallengeConfig.corridorWidth = 5.60
ChallengeConfig.lengthMin10, ChallengeConfig.lengthMax10 = 46, 102
ChallengeConfig.widthMin10, ChallengeConfig.widthMax10 = 16, 48
ChallengeConfig.presets = table.freeze({
	table.freeze({ id = "Warmup", title = "연습", length10 = 58, width10 = 20, rgb = table.freeze({ 81, 152, 128 }) }),
	table.freeze({ id = "Classic", title = "클래식", length10 = 66, width10 = 23, rgb = table.freeze({ 190, 113, 87 }) }),
	table.freeze({ id = "Long", title = "장축", length10 = 93, width10 = 29, rgb = table.freeze({ 103, 151, 182 }) }),
	table.freeze({ id = "Wide", title = "광폭", length10 = 74, width10 = 37, rgb = table.freeze({ 213, 157, 75 }) }),
	table.freeze({ id = "Record", title = "기록 도전", length10 = 77, width10 = 39, rgb = table.freeze({ 158, 125, 167 }) }),
}) :: { Preset }

function ChallengeConfig.matchPreset(length10: number, width10: number): Preset?
	for _, preset in ChallengeConfig.presets do
		if preset.length10 == length10 and preset.width10 == width10 then return preset end
	end
	return nil
end

function ChallengeConfig.dimensions(length10: number, width10: number): Dimensions
	local preset = ChallengeConfig.matchPreset(length10, width10)
	return { length = length10 / 10, width = width10 / 10, presetId = if preset then preset.id else nil }
end

function ChallengeConfig.steps(length: number, width: number): (number?, number?)
	if length ~= length or width ~= width or length < 4.60 or length > 10.20 or width < 1.60 or width > 4.80 or width > length then
		return nil, nil
	end
	local length10, width10 = math.round(length * 10), math.round(width * 10)
	if math.abs(length * 10 - length10) > 0.000001 or math.abs(width * 10 - width10) > 0.000001 then
		return nil, nil
	end
	return length10, width10
end

function ChallengeConfig.adjust(length10: number, width10: number, dimension: "length" | "width", delta: number): (number, number)
	if dimension == "length" then
		length10 = math.clamp(length10 + delta, ChallengeConfig.lengthMin10, ChallengeConfig.lengthMax10)
	else
		width10 += delta
	end
	width10 = math.clamp(width10, ChallengeConfig.widthMin10, math.min(length10, ChallengeConfig.widthMax10))
	return length10, width10
end

function ChallengeConfig.showArea(area100: number): string
	return string.format("%.2f stud²", area100 / 100)
end

function ChallengeConfig.showTime(elapsedMs: number): string
	local hundredths = math.floor(elapsedMs / 10)
	return string.format("%d:%02d.%02d", math.floor(hundredths / 6000), math.floor(hundredths / 100) % 60, hundredths % 100)
end

return table.freeze(ChallengeConfig)
