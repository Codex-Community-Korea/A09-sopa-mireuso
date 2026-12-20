local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Records = {}

function Records.create(rules, timeLimit)
	local store = if RunService:IsStudio() then nil else DataStoreService:GetDataStore("SopaCorner_" .. rules.Course.id)
	local limits = rules.Limits
	local minimum = math.round(limits.minLength * limits.minWidth * 100)
	local maximum = math.round(limits.maxLength * limits.maxWidth * 100)
	local pending = 0
	if store then
		game:BindToClose(function()
			local deadline = os.clock() + 8
			while pending > 0 and os.clock() < deadline do task.wait() end
		end)
	end
	local function valid(record)
		return type(record) == "table" and record.courseId == rules.Course.id
			and type(record.area100) == "number" and type(record.elapsedMs) == "number"
			and record.area100 >= minimum and record.area100 <= maximum
			and record.elapsedMs >= 0 and record.elapsedMs <= (timeLimit + 1) * 1000
	end
	local function publish(player, record)
		if not valid(record) or not player.Parent then return end
		local area, time = player:GetAttribute("BestArea"), player:GetAttribute("BestTime")
		local incumbent = if area then { courseId = rules.Course.id, area100 = area, elapsedMs = time } else nil
		if rules.IsBetter(record, incumbent) then
			player:SetAttribute("BestTime", record.elapsedMs)
			player:SetAttribute("BestArea", record.area100)
		end
	end
	local function load(player)
		if not store then return end
		task.spawn(function()
			local ok, record = pcall(store.GetAsync, store, tostring(player.UserId))
			if ok then publish(player, record) end
		end)
	end
	local function save(player, record)
		publish(player, record)
		if not store then return end
		pending += 1
		task.spawn(function()
			local best
			local ok = pcall(store.UpdateAsync, store, tostring(player.UserId), function(old)
				best = if valid(old) then old else nil
				if rules.IsBetter(record, best) then
					best = record
					return record
				end
				return nil
			end)
			pending -= 1
			if ok then publish(player, best) end
		end)
	end
	return { load = load, save = save }
end

return Records
