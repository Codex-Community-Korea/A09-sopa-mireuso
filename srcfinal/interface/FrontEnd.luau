--!strict
-- Client-only presentation for A09 소파 미르소.
local ContentProvider = game:GetService("ContentProvider")
local ChallengeConfig = require(script.Parent.ChallengeConfig)

export type Mode = "story" | "challenge"
export type Dimensions = ChallengeConfig.Dimensions
export type Record = { area100: number, elapsedMs: number }
export type ChallengeResult = {
	dimensions: Dimensions,
	succeeded: boolean,
	elapsedMs: number?,
	best: Record?,
	message: string?,
}
export type Slot = { name: string, ready: boolean }
export type LobbySnapshot = {
	mode: Mode,
	slots: { [number]: Slot? },
	dimensions: Dimensions?,
	localSlot: number?,
	canStart: boolean?,
	message: string?,
}
export type Options = {
	keyArtImage: (string | number)?,
	logoImage: (string | number)?,
	onModeSelected: ((Mode, Dimensions?) -> ())?,
	onReadyRequested: ((boolean, Mode) -> ())?,
	onStartRequested: ((Mode) -> ())?,
	onBackRequested: ((Mode) -> ())?,
}
export type Loading = { mode: Mode?, detail: string?, progress: number? }
export type Handle = {
	ShowMenu: (self: Handle) -> (),
	ShowLobby: (self: Handle, mode: Mode, dimensions: Dimensions?) -> (),
	ShowChallengeSetup: (self: Handle, dimensions: Dimensions?) -> (),
	SetChallengeBest: (self: Handle, record: Record?) -> (),
	ShowChallengeResult: (self: Handle, result: ChallengeResult) -> (),
	SetLobby: (self: Handle, snapshot: LobbySnapshot) -> boolean,
	Reject: (self: Handle, message: string) -> (),
	ShowLoading: (self: Handle, loading: Loading?) -> (),
	SetLoadingProgress: (self: Handle, progress: number?, detail: string?) -> (),
	SetVisible: (self: Handle, visible: boolean) -> (),
	FinishLoading: (self: Handle) -> (),
	Destroy: (self: Handle) -> (),
}

local MODES = {
	story = { label = "스토리 모드", start = "배송 시작", loading = "배송 준비 중", detail = "배송 현장을 불러오는 중…" },
	challenge = { label = "챌린지 모드", start = "도전 시작", loading = "도전 준비 중", detail = "챌린지 코스를 불러오는 중…" },
}
local COLOR = {
	teal = Color3.fromRGB(29, 101, 91),
	yellow = Color3.fromRGB(244, 195, 97),
	ink = Color3.fromRGB(32, 54, 59),
	cream = Color3.fromRGB(255, 243, 220),
	disabled = Color3.fromRGB(223, 222, 212),
	muted = Color3.fromRGB(77, 97, 96),
	ready = Color3.fromRGB(204, 228, 209),
	idle = Color3.fromRGB(222, 222, 209),
}

local function position(object: GuiObject, x: number, y: number)
	object.Position = UDim2.fromOffset(x, y)
end

local function box(object: GuiObject, x: number, y: number, w: number, h: number)
	position(object, x, y)
	object.Size = UDim2.fromOffset(w, h)
end

local function buttonState(button: TextButton, enabled: boolean, bg: Color3, fg: Color3)
	button.Interactable = enabled
	button.Selectable = enabled
	button.AutoButtonColor = enabled
	button.BackgroundColor3 = if enabled then bg else COLOR.disabled
	button.TextColor3 = if enabled then fg else COLOR.muted
end

local function assetUri(value: (string | number)?): string?
	if type(value) == "number" and value > 0 and value % 1 == 0 then
		return "rbxassetid://" .. string.format("%.0f", value)
	end
	if type(value) == "string" then
		local digits = string.match(value, "^(%d+)$") or string.match(value, "^rbxassetid://(%d+)$")
		if digits and tonumber(digits) ~= 0 then return "rbxassetid://" .. digits end
	end
	return nil
end

local FrontEnd = {}
local mounted: { [PlayerGui]: Handle } = {}

function FrontEnd.mount(playerGui: PlayerGui, options: Options?): Handle
	assert(mounted[playerGui] == nil, "SopaFrontEnd is already mounted for this PlayerGui")
	local cfg: Options = options or {}
	local gui = (script.Parent:WaitForChild("Template") :: ScreenGui):Clone()
	gui.Name = "SopaFrontEndGui"
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	-- Template children are static, editable Studio instances.
	local scroller = gui.Backdrop.Scroller
	local stage = scroller.Stage
	local header, body, controls = stage.Header, stage.Body, stage.Controls
	local hero, paper, course = body.Hero, body.Paper, body.Course
	local menu, lobby, loadingView = paper.Menu, paper.Lobby, paper.Loading
	local setup, resultView = paper.Setup, paper.Result
	local seats = { lobby.Seat1, lobby.Seat2 }
	local readyButton, startButton = lobby.Ready :: TextButton, lobby.Start :: TextButton
	local progressTrack = loadingView.Progress :: Frame
	local progressFill = progressTrack.Fill :: Frame

	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(0.35, 12.3, 13), Vector3.new(0, 0.65, -0.55))
	camera.Parent = hero.Diorama
	hero.Diorama.CurrentCamera = camera

	local connections: { RBXScriptConnection } = {}
	local destroyed = false
	type Page = "menu" | "setup" | "lobby" | "loading" | "result"
	local page: Page = "menu"
	local mode: Mode = "story"
	local lobbyState: LobbySnapshot? = nil
	local requestedReady: boolean? = nil
	local startPending = false
	local inMotion: Tween? = nil
	local loadingProgress: number? = nil
	local length10, width10 = 66, 23
	local best: Record? = nil

	local function remember(connection: RBXScriptConnection)
		table.insert(connections, connection)
	end

	local function connectArtwork(img: ImageLabel, id: (string | number)?, hide: { GuiObject })
		local uri = assetUri(id)
		if not uri then return end
		-- Keep the image drawable while Roblox prepares its texture.
		img.ImageTransparency = 0
		img.Image = uri
		img.Visible = true
		local function reveal()
			if destroyed or not img.IsLoaded then return end
			for _, object in hide do object.Visible = false end
		end
		remember(img:GetPropertyChangedSignal("IsLoaded"):Connect(reveal))
		task.spawn(function()
			pcall(function() ContentProvider:PreloadAsync({ img }) end)
			reveal()
		end)
	end

	connectArtwork(hero.KeyArt, cfg.keyArtImage, { hero.Diorama })
	connectArtwork(menu.Logo.Artwork, cfg.logoImage, { menu.Logo.Top, menu.Logo.Bottom, menu.Logo.Arrow })

	local function animateProgress()
		if inMotion then
			inMotion:Cancel()
			inMotion = nil
		end
		progressFill.Position = UDim2.fromScale(0, 0)
		if loadingProgress ~= nil then
			progressFill.Size = UDim2.fromScale(loadingProgress, 1)
			return
		end
		progressFill.Size = UDim2.fromScale(0.29, 1)
		if gui.Enabled and page == "loading" then
			inMotion = game:GetService("TweenService"):Create(progressFill,
				TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = UDim2.fromScale(0.71, 0) })
			inMotion:Play()
		end
	end

	local function menuCard(card: TextButton, y: number, width: number, compact: boolean)
		local height = if compact then 61 else 75
		box(card, if compact then 24 else 38, y, width, height)
		position(card.Icon, 12, if compact then 8 else 15)
		box(card.Title, 70, if compact then 5 else 12, width - 125, 29)
		box(card.Description, 70, if compact then 32 else 43, width - 125, 19)
		position(card.Arrow, width - 45, if compact then 9 else 16)
	end

	local function layout()
		local space = scroller.AbsoluteSize
		if space.X < 1 or space.Y < 1 then return end
		local compact = space.X < 745 and space.X / space.Y < 1.24
		local challenge = page ~= "menu" and mode == "challenge"
		local w = if compact then 420 else 1240
		local h = if not compact then 742 elseif challenge then 944 else 822
		local s = if compact then math.min(1.28, (space.X - 22) / w)
			else math.min(1.28, (space.X - 56) / w, (space.Y - 25) / h)
		s = math.max(0.1, s)
		local x = math.max(0, math.floor((space.X - w * s) / 2))
		local y = math.max(9, math.floor((space.Y - h * s) / 2))
		box(stage, x, y, w, h)
		stage.Scale.Scale = s
		local scroll = y + h * s + 9 > space.Y
		scroller.ScrollingEnabled = scroll
		scroller.CanvasSize = if scroll then UDim2.fromOffset(0, math.ceil(y + h * s + 9)) else UDim2.fromOffset(0, 0)
		if not scroll then scroller.CanvasPosition = Vector2.zero end
		header.Size = UDim2.fromOffset(w, 38)
		position(header.Party, w - 122, 2)
		camera.FieldOfView = if compact then 30 else 37

		if compact then
			box(body, 0, 52, 420, if challenge then 777 else 655)
			box(hero, 0, 0, 420, 223)
			box(course, 0, 0, 420, 246)
			position(course.Plan, 94, 6)
			course.Plan.PlanScale.Scale = 0.43
			position(course.CourseTitle, 15, 10)
			course.CourseTitle.Title.TextSize = 23
			box(course.CourseTitle.Title, 0, 17, 220, 32)
			box(course.CourseTitle.Width, 0, 48, 182, 22)
			course.CourseTitle.Width.TextSize = 12
			position(course.SelectedDimensions, 15, 220)
			course.SelectedDimensions.TextSize = 13
			box(hero.Speech, 260, 10, 145, 31)
			box(hero.Speech.Line, 0, 0, 145, 31)
			box(paper, 0, if challenge then 246 else 223, 420, if challenge then 531 else 432)
			menu.EyebrowMark.Position = UDim2.fromOffset(24, 30)
			position(menu.Eyebrow, 51, 20)
			box(menu.Logo, 22, 52, 314, 151)
			box(menu.Logo.Top, 2, 0, 255, 69)
			menu.Logo.Top.TextSize = 67
			box(menu.Logo.Bottom, 0, 66, 307, 77)
			menu.Logo.Bottom.TextSize = 80
			box(menu.Logo.Arrow, 239, 2, 52, 63)
			menu.Logo.Arrow.TextSize = 43
			box(menu.Logo.Artwork, 0, 0, 282, 151)
			box(menu.Intro, 24, 202, 372, 55)
			menuCard(menu.Story, 270, 372, true)
			menuCard(menu.Challenge, 345, 372, true)
			box(controls, 0, if challenge then 842 else 720, 420, 90)
			position(controls.TitleGroup, 12, 1)
			position(controls.Move, 143, 1)
			position(controls.Action, 12, 44)
			position(controls.Retry, 259, 44)
			box(controls.ChallengeHint, 12, 44, 350, 41)
			controls.Move.Action.TextSize = 13
		else
			box(body, 0, 62, 1240, 580)
			box(hero, 508, 0, 732, 580)
			box(course, 508, 0, 732, 580)
			position(course.Plan, 89, 10)
			course.Plan.PlanScale.Scale = 1
			position(course.CourseTitle, 35, 31)
			course.CourseTitle.Title.TextSize = 39
			box(course.CourseTitle.Title, 0, 20, 385, 55)
			box(course.CourseTitle.Width, 0, 78, 252, 28)
			course.CourseTitle.Width.TextSize = 15
			position(course.SelectedDimensions, 35, 534)
			course.SelectedDimensions.TextSize = 16
			hero.Speech.Position = UDim2.new(1, -188, 0, 24)
			hero.Speech.Size = UDim2.fromOffset(162, 34)
			hero.Speech.Line.Size = UDim2.fromOffset(162, 34)
			box(paper, 0, 0, 508, 580)
			position(menu.EyebrowMark, 38, 48)
			position(menu.Eyebrow, 65, 38)
			box(menu.Logo, 34, 75, 370, 199)
			box(menu.Logo.Top, 3, 0, 306, 91)
			menu.Logo.Top.TextSize = 86
			box(menu.Logo.Bottom, 0, 86, 365, 106)
			menu.Logo.Bottom.TextSize = 103
			box(menu.Logo.Arrow, 284, 7, 69, 72)
			menu.Logo.Arrow.TextSize = 57
			box(menu.Logo.Artwork, 0, 0, 360, 195)
			box(menu.Intro, 38, 279, 423, 59)
			menuCard(menu.Story, 364, 432, false)
			menuCard(menu.Challenge, 451, 432, false)
			box(controls, 0, 662, 1240, 63)
			position(controls.TitleGroup, 19, 11)
			position(controls.Move, 262, 11)
			position(controls.Action, 663, 11)
			position(controls.Retry, 1020, 11)
			box(controls.ChallengeHint, 663, 11, 345, 41)
			controls.Move.Action.TextSize = 15
		end

		local margin = if compact then 24 else 38
		local wide = if compact then 372 else 432
		local function pageHeading(view: Frame, tagY: number, headingY: number)
			position(view.ModeMark, margin, tagY + 10)
			position(view.Mode, margin + 27, tagY)
			box(view.Title, margin - 2, headingY, wide, 67)
		end
		position(lobby.Back, margin, if compact then 15 else 32)
		pageHeading(lobby, if compact then 65 else 99, if compact then 88 else 133)
		box(lobby.Hint, margin, if compact then 152 else 213, wide, 47)
		for index, seat in seats do
			box(seat, margin, (if compact then 205 else 277) + (index - 1) * 75, wide, 65)
			position(seat.Status, wide - 102, 18)
			seat.DisplayName.Size = UDim2.fromOffset(wide - 170, 25)
		end
		local buttonWidth = math.floor((wide - 12) / 2)
		local buttonY = if compact then 360 else 442
		box(readyButton, margin, buttonY, buttonWidth, 52)
		box(startButton, margin + buttonWidth + 12, buttonY, buttonWidth, 52)
		pageHeading(loadingView, if compact then 49 else 103, if compact then 177 else 251)
		position(loadingView.Truck, margin, if compact then 105 else 163)
		box(loadingView.Detail, margin, if compact then 250 else 327, wide, 50)
		box(progressTrack, margin, if compact then 324 else 406, wide, 12)

		local function scores(card: Frame, y: number)
			local middle = math.floor(wide / 2)
			box(card, margin, y, wide, 64)
			box(card.LeftName, 11, 7, middle - 20, 21)
			box(card.LeftValue, 11, 27, middle - 20, 30)
			position(card.Divider, middle - 1, 9)
			box(card.RightName, middle + 11, 7, middle - 20, 21)
			box(card.RightValue, middle + 11, 27, middle - 20, 30)
		end
		position(setup.Back, margin, 16)
		position(setup.EyebrowMark, margin, 66)
		position(setup.Eyebrow, margin + 27, 56)
		box(setup.Title, margin - 2, 78, wide, 67)
		setup.Title.TextSize = if compact then 42 else 47
		box(setup.Presets, margin, 156, wide, 102)
		local presetWidth = math.floor((wide - 16) / 3)
		for index, preset in ChallengeConfig.presets do
			local card = setup.Presets:FindFirstChild(preset.id) :: TextButton
			box(card, ((index - 1) % 3) * (presetWidth + 8), math.floor((index - 1) / 3) * 49, presetWidth, 44)
		end
		box(setup.Length, margin, 260, wide, 48)
		box(setup.Width, margin, 310, wide, 48)
		for _, dimension in { setup.Length, setup.Width } do
			position(dimension.ValueBox, wide - 160, 3)
			dimension.Rule.Size = UDim2.fromOffset(wide, 1)
		end
		box(setup.Hint, margin, 361, wide, 25)
		scores(setup.Score, 399)
		box(setup.Continue, margin, 477, wide, 45)
		position(resultView.Back, margin, 27)
		position(resultView.EyebrowMark, margin, 105)
		position(resultView.Eyebrow, margin + 27, 95)
		box(resultView.Title, margin - 2, 126, wide, 70)
		box(resultView.Detail, margin, 198, wide, 63)
		scores(resultView.Attempt, 271)
		scores(resultView.Record, 347)
		box(resultView.Retry, margin, 431, wide, 54)
	end

	local function setPage(nextPage: Page)
		page = nextPage
		menu.Visible, lobby.Visible, loadingView.Visible = page == "menu", page == "lobby", page == "loading"
		setup.Visible, resultView.Visible = page == "setup", page == "result"
		course.Visible = page ~= "menu" and mode == "challenge"
		hero.Visible = not course.Visible
		controls.Action.Visible, controls.Retry.Visible = not course.Visible, not course.Visible
		controls.ChallengeHint.Visible = course.Visible
		layout()
		scroller.CanvasPosition = Vector2.zero
		animateProgress()
	end

	local function setDimensions(value: Dimensions)
		local selectedLength, selectedWidth = ChallengeConfig.steps(value.length, value.width)
		assert(selectedLength and selectedWidth, "Invalid challenge dimensions")
		length10, width10 = selectedLength, selectedWidth
	end

	local function renderChallenge()
		local selected = ChallengeConfig.matchPreset(length10, width10)
		for _, preset in ChallengeConfig.presets do
			local card = setup.Presets:FindFirstChild(preset.id) :: TextButton
			local active = selected == preset
			local outline = card.Outline :: UIStroke
			card.BackgroundColor3 = if active then Color3.fromRGB(215, 234, 219) else Color3.fromRGB(239, 234, 221)
			outline.Thickness = if active then 2 else 1
			outline.Color = if active then COLOR.teal else Color3.fromRGB(184, 189, 171)
		end
		setup.Length.ValueBox.Value.Text = string.format("%.2f", length10 / 10)
		setup.Width.ValueBox.Value.Text = string.format("%.2f", width10 / 10)
		local stepColor = Color3.fromRGB(225, 234, 220)
		buttonState(setup.Length.ValueBox.Minus, length10 > ChallengeConfig.lengthMin10, stepColor, COLOR.ink)
		buttonState(setup.Length.ValueBox.Plus, length10 < ChallengeConfig.lengthMax10, stepColor, COLOR.ink)
		buttonState(setup.Width.ValueBox.Minus, width10 > ChallengeConfig.widthMin10, stepColor, COLOR.ink)
		buttonState(setup.Width.ValueBox.Plus, width10 < math.min(length10, ChallengeConfig.widthMax10), stepColor, COLOR.ink)
		setup.Score.LeftValue.Text = ChallengeConfig.showArea(length10 * width10)
		setup.Score.RightValue.Text = if best then ChallengeConfig.showArea(best.area100) else "기록 없음"
		resultView.Record.LeftValue.Text = setup.Score.RightValue.Text
		resultView.Record.RightValue.Text = if best then ChallengeConfig.showTime(best.elapsedMs) else "—"
		course.SelectedDimensions.Text = string.format("%.2f × %.2f stud", length10 / 10, width10 / 10)
		local swatch = if selected then selected.rgb else {190, 113, 87}
		course.Plan.SelectedSofa.BackgroundColor3 = Color3.fromRGB(swatch[1], swatch[2], swatch[3])
		course.Plan.SelectedSofa.Size = UDim2.fromOffset(math.floor(length10 * 462 / 268), math.floor(width10 * 462 / 268))
	end

	local function localSlot(state: LobbySnapshot?): Slot?
		return if state and (state.localSlot == 1 or state.localSlot == 2) then state.slots[state.localSlot] else nil
	end

	local function canStart(state: LobbySnapshot?): boolean
		if not state or not state.canStart or not localSlot(state) then return false end
		local one, two = state.slots[1], state.slots[2]
		return one ~= nil and two ~= nil and one.ready and two.ready
	end

	local function renderLobby(override: string?)
		local state = lobbyState
		local mine = localSlot(state)
		local both = true
		local occupied = 0
		for index, row in seats do
			local slot = if state then state.slots[index] else nil
			local isReady = slot ~= nil and slot.ready
			if slot then occupied += 1 end
			both = both and isReady
			row.DisplayName.Text = if slot then slot.name else "빈 자리"
			row.Status.Text = if isReady then "준비 완료" elseif slot then "준비 전" else "입장 대기"
			row.Status.TextColor3 = if isReady then COLOR.teal else COLOR.muted
			row.Status.BackgroundColor3 = if isReady then COLOR.ready else COLOR.idle
		end
		lobby.Hint.Text = override or (state and state.message) or (if startPending then "출발 요청을 확인하는 중이에요."
			elseif not state then "로비에 연결하는 중이에요."
			elseif both then "두 운반자 모두 준비됐어요."
			elseif occupied == 2 then "두 운반자가 준비하면 출발할 수 있어요."
			else "동료가 들어오기를 기다리는 중이에요.")
		lobby.Mode.Text = MODES[mode].label
		readyButton.Text = if requestedReady ~= nil then "확인 중…" elseif mine and mine.ready then "준비 취소" else "준비하기"
		startButton.Text = MODES[mode].start
		buttonState(readyButton, cfg.onReadyRequested ~= nil and mine ~= nil and requestedReady == nil and not startPending,
			COLOR.teal, COLOR.cream)
		buttonState(startButton, cfg.onStartRequested ~= nil and canStart(state) and requestedReady == nil and not startPending,
			COLOR.yellow, COLOR.ink)
	end

	local handle = {} :: Handle

	function handle:ShowMenu()
		if destroyed then return end
		lobbyState, requestedReady, startPending = nil, nil, false
		setPage("menu")
		gui.Enabled = true
	end

	function handle:ShowChallengeSetup(dimensions: Dimensions?)
		if destroyed then return end
		if dimensions then setDimensions(dimensions) end
		mode = "challenge"
		lobbyState, requestedReady, startPending = nil, nil, false
		renderChallenge()
		setPage("setup")
		gui.Enabled = true
	end

	function handle:SetChallengeBest(record: Record?)
		if destroyed then return end
		best = record
		renderChallenge()
	end

	function handle:ShowChallengeResult(result: ChallengeResult)
		if destroyed then return end
		setDimensions(result.dimensions)
		mode = "challenge"
		if result.best then best = result.best end
		renderChallenge()
		resultView.Title.Text = if result.succeeded then "운반 성공!" else "운반 실패"
		local outcome = result.message or (if result.succeeded then "배송 구역 도착" else "배송 구역에 도착하지 못했어요.")
		resultView.Detail.Text = course.SelectedDimensions.Text .. " 소파 · " .. outcome
		resultView.Attempt.LeftValue.Text = if result.succeeded then ChallengeConfig.showArea(length10 * width10) else "—"
		resultView.Attempt.RightValue.Text = if result.succeeded and result.elapsedMs then ChallengeConfig.showTime(result.elapsedMs) else "—"
		setPage("result")
		gui.Enabled = true
	end

	function handle:ShowLobby(value: Mode, dimensions: Dimensions?)
		if destroyed then return end
		assert(MODES[value], "Unknown SopaFrontEnd mode")
		mode = value
		if value == "challenge" then
			if dimensions then setDimensions(dimensions) end
			renderChallenge()
		end
		lobby.Back.Text = if value == "challenge" then "← 소파 선택" else "← 모드 선택"
		lobbyState, requestedReady, startPending = nil, nil, false
		setPage("lobby")
		gui.Enabled = true
		renderLobby(nil)
	end

	function handle:SetLobby(snapshot: LobbySnapshot): boolean
		if destroyed or page ~= "lobby" or snapshot.mode ~= mode then return false end
		lobbyState = snapshot
		if mode == "challenge" and snapshot.dimensions then
			setDimensions(snapshot.dimensions)
			renderChallenge()
		end
		local mine = localSlot(snapshot)
		if not mine or mine.ready == requestedReady then requestedReady = nil end
		if not canStart(snapshot) then startPending = false end
		renderLobby(nil)
		return true
	end

	function handle:Reject(message: string)
		if destroyed or page ~= "lobby" then return end
		requestedReady, startPending = nil, false
		renderLobby(message)
	end

	function handle:SetLoadingProgress(value: number?, detail: string?)
		if destroyed or page ~= "loading" then return end
		loadingProgress = if value and value == value then math.clamp(value, 0, 1) else nil
		if detail then loadingView.Detail.Text = detail end
		animateProgress()
	end

	function handle:ShowLoading(data: Loading?)
		if destroyed then return end
		local target = if data and data.mode then data.mode else mode
		assert(MODES[target], "Unknown SopaFrontEnd mode")
		mode = target
		if mode == "challenge" then renderChallenge() end
		local selected = MODES[mode]
		loadingView.Mode.Text, loadingView.Title.Text = selected.label, selected.loading
		loadingView.Detail.Text = (data and data.detail) or selected.detail
		gui.Enabled = true
		loadingProgress = nil
		setPage("loading")
		self:SetLoadingProgress(if data then data.progress else nil, nil)
	end

	function handle:SetVisible(visible: boolean)
		if destroyed then return end
		gui.Enabled = visible
		animateProgress()
	end

	function handle:FinishLoading()
		self:SetVisible(false)
	end

	function handle:Destroy()
		if destroyed then return end
		destroyed = true
		if inMotion then inMotion:Cancel() end
		for _, connection in connections do connection:Disconnect() end
		mounted[playerGui] = nil
		gui:Destroy()
	end

	remember((menu.Story :: TextButton).Activated:Connect(function()
		handle:ShowLobby("story")
		if cfg.onModeSelected then cfg.onModeSelected("story", nil) end
	end))
	remember((menu.Challenge :: TextButton).Activated:Connect(function() handle:ShowChallengeSetup(nil) end))
	remember((setup.Back :: TextButton).Activated:Connect(function() handle:ShowMenu() end))
	remember((resultView.Back :: TextButton).Activated:Connect(function() handle:ShowMenu() end))
	remember((resultView.Retry :: TextButton).Activated:Connect(function() handle:ShowChallengeSetup(nil) end))
	remember((setup.Continue :: TextButton).Activated:Connect(function()
		local dimensions = ChallengeConfig.dimensions(length10, width10)
		handle:ShowLobby("challenge", dimensions)
		if cfg.onModeSelected then cfg.onModeSelected("challenge", dimensions) end
	end))
	for _, preset in ChallengeConfig.presets do
		local card = setup.Presets:FindFirstChild(preset.id) :: TextButton
		remember(card.Activated:Connect(function()
			length10, width10 = preset.length10, preset.width10
			renderChallenge()
		end))
	end
	local function bindStep(button: TextButton, dimension: "length" | "width", delta: number)
		remember(button.Activated:Connect(function()
			length10, width10 = ChallengeConfig.adjust(length10, width10, dimension, delta)
			renderChallenge()
		end))
	end
	bindStep(setup.Length.ValueBox.Minus, "length", -1)
	bindStep(setup.Length.ValueBox.Plus, "length", 1)
	bindStep(setup.Width.ValueBox.Minus, "width", -1)
	bindStep(setup.Width.ValueBox.Plus, "width", 1)
	remember((lobby.Back :: TextButton).Activated:Connect(function()
		local previous = mode
		if mode == "challenge" then handle:ShowChallengeSetup(nil) else handle:ShowMenu() end
		if cfg.onBackRequested then cfg.onBackRequested(previous) end
	end))
	remember(readyButton.Activated:Connect(function()
		local mine = localSlot(lobbyState)
		if page ~= "lobby" or not mine or requestedReady ~= nil or startPending or not cfg.onReadyRequested then return end
		local request = not mine.ready
		requestedReady = request
		renderLobby(nil)
		cfg.onReadyRequested(request, mode)
	end))
	remember(startButton.Activated:Connect(function()
		if page ~= "lobby" or not canStart(lobbyState) or startPending or requestedReady ~= nil or not cfg.onStartRequested then return end
		startPending = true
		renderLobby(nil)
		cfg.onStartRequested(mode)
	end))

	mounted[playerGui] = handle
	gui.Parent = playerGui
	remember(scroller:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	return handle
end

return FrontEnd
