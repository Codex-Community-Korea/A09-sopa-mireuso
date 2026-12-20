local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("TopdownRound")
local remote = state:WaitForChild("LobbyControl")
local front = require(ReplicatedStorage.SopaFrontEnd.FrontEnd)
local art = require(ReplicatedStorage.SopaFrontEnd.ArtIds)

local function request(action, ...)
	remote:FireServer(action, state:GetAttribute("LobbyVersion"), ...)
end

local ui = front.mount(player:WaitForChild("PlayerGui"), {
	keyArtImage = art.KeyArt,
	logoImage = art.Logo,
	onModeSelected = function(mode, dimensions)
		request("Select", mode, dimensions and dimensions.length, dimensions and dimensions.width)
	end,
	onReadyRequested = function(value) request("Ready", value) end,
	onStartRequested = function() request("Start") end,
	onBackRequested = function() request("LobbyBack") end,
})
remote.OnClientEvent:Connect(function(message) ui:Reject(message) end)

local lastScreen, lastVersion
local function best()
	local area, time = player:GetAttribute("BestArea"), player:GetAttribute("BestTime")
	if area and time then return { area100 = area, elapsedMs = time } end
	return nil
end
local function update()
	local screen = state:GetAttribute("MenuScreen")
	local version = state:GetAttribute("LobbyVersion")
	local mode = state:GetAttribute("MenuMode")
	local dimensions = if mode == "challenge" then {
		length = state:GetAttribute("ChallengeLength") or 6.6,
		width = state:GetAttribute("ChallengeWidth") or 2.3,
	} else nil
	local changed = screen ~= lastScreen or version ~= lastVersion
	lastScreen, lastVersion = screen, version
	if screen == "lobby" then
		if changed then ui:ShowLobby(mode, dimensions) end
		local seats, mine = {}
		for slot = 1, 2 do
			local id = state:GetAttribute("Seat" .. slot)
			if id and id ~= 0 then
				local occupant = Players:GetPlayerByUserId(id)
				seats[slot] = { name = if occupant then occupant.DisplayName else "운반자 " .. slot,
					ready = state:GetAttribute("LobbyReady" .. slot) == true }
				if id == player.UserId then mine = slot end
			elseif state:GetAttribute("Solo") then seats[slot] = { name = "Studio 테스트 파트너", ready = true } end
		end
		ui:SetLobby({ mode = mode, dimensions = dimensions, slots = seats, localSlot = mine,
			canStart = mine ~= nil and (mine == 1 or state:GetAttribute("Solo") == true) })
	elseif changed and screen == "menu" then
		ui:ShowMenu()
	elseif changed and screen == "setup" then
		ui:ShowChallengeSetup(dimensions)
	elseif changed and screen == "play" then
		ui:SetVisible(false)
	elseif changed and screen == "result" then
		ui:ShowChallengeResult({ dimensions = dimensions, succeeded = state:GetAttribute("ChallengeSucceeded") == true,
			elapsedMs = state:GetAttribute("ChallengeTime"), message = state:GetAttribute("ChallengeMessage"), best = best() })
	end
end
for _, key in { "MenuScreen", "LobbyVersion", "LobbyReady1", "LobbyReady2", "Seat1", "Seat2", "Solo" } do
	state:GetAttributeChangedSignal(key):Connect(function() task.defer(update) end)
end
for _, key in { "BestArea", "BestTime" } do
	player:GetAttributeChangedSignal(key):Connect(function() ui:SetChallengeBest(best()) end)
end
ui:SetChallengeBest(best())
update()
