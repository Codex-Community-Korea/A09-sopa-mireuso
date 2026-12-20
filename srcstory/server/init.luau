local ServerStorage = game:GetService("ServerStorage")
local layout = require(ServerStorage.CourseLayout.MapLayout)
local Gimmicks = require(script.Gimmicks)
local StoryCourse = {}
local data = layout.Data
local GLASS = Color3.fromRGB(115, 210, 224)
local RAIL = Color3.fromRGB(41, 112, 133)

local function part(parent, name, size, cf, color, transparency)
	local object = Instance.new("Part")
	object.Name, object.Size, object.CFrame = name, size, cf
	object.Anchored, object.CanTouch = true, false
	object.Color, object.Transparency = color, transparency
	object.Parent = parent
	return object
end

local function passage(parent, a, b, width)
	local distance = (b - a).Magnitude
	local frame = CFrame.lookAt((a + b) / 2, b)
	local deck = part(parent, "유리 전망로", Vector3.new(width, 0.24, distance + 0.08), frame * CFrame.new(0, -0.12, 0), GLASS, 0.39)
	deck.Material = Enum.Material.Glass
	for _, side in { -1, 1 } do
		local rail = part(parent, "전망로 난간", Vector3.new(0.14, 1.65, distance + 0.08), frame * CFrame.new(side * width / 2, 0.82, 0), RAIL, 0.55)
		rail.Material = Enum.Material.Glass
	end
end

local function sign(parent, position, text)
	local base = part(parent, "안내 표지", Vector3.new(0.08, 0.08, 0.08), CFrame.new(position), RAIL, 1)
	base.CanCollide, base.CanQuery = false, false
	local billboard = Instance.new("BillboardGui")
	billboard.Size, billboard.MaxDistance = UDim2.fromOffset(138, 28), 95
	billboard.AlwaysOnTop, billboard.Parent = true, base
	local caption = Instance.new("TextLabel")
	caption.Size, caption.BackgroundColor3, caption.BackgroundTransparency = UDim2.fromScale(1, 1), RAIL, 0.12
	caption.Text, caption.TextColor3, caption.TextSize, caption.Font = text, Color3.new(1, 1, 1), 14, Enum.Font.GothamBold
	caption.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 6), caption
end

function StoryCourse.create(scene, route, physics, cue, enhanced)
	local entry = CFrame.lookAt(Vector3.new(0, 0, -25.5), Vector3.new(0, 0, -26.5))
	local course = layout.Place(ServerStorage.CourseTemplate, entry, scene.world, true)
	course.Name = "A09DeliveryCourse"
	local homeCustomer = course:FindFirstChild("HomeCustomer", true)
	if homeCustomer then homeCustomer:Destroy() end
	local level = layout.PhysicsLevel(course)
	level.start = route.start
	local walls = table.clone(scene.walls)
	for _, wall in level.walls do table.insert(walls, wall) end
	level.walls = walls
	local gimmicks = Gimmicks.create(course, layout, level, physics, cue, enhanced)
	local returnWalk = course.ReturnWalk
	local extension = Instance.new("Folder")
	extension.Name = "TruckReturn"
	local signs = Instance.new("Folder")
	signs.Name, signs.Parent = "CourseGuides", course
	local function localSign(x, z, text)
		sign(signs, layout.WorldPoint(course, x, 1.5, z), text)
	end
	localSign(51.3, -31.2, "사다리차 · 두 사람 탑승")
	localSign(111.1, -45.5, "안전 우회로")
	localSign(114.8, -26.2, "위험 지름길")

	local exit = layout.Connection(course, "ReturnEnd").Position
	local straightEnd = Vector3.new(exit.X, exit.Y, -37.5)
	local turn = Vector3.new(-13.7, exit.Y, -37.5)
	local top = Vector3.new(-13.7, exit.Y, -34.7)
	local bottom = Vector3.new(-13.7, 0, -5.1)
	-- The gallery's balcony ends at local X = 15.53. Overlap that plate with the first bridge.
	passage(extension, exit, straightEnd, 3.31)
	local function landing(point)
		local tile = part(extension, "전망로 쉼터", Vector3.new(3.31, 0.24, 3.31), CFrame.new(point - Vector3.new(0, 0.12, 0)), GLASS, 0.39)
		tile.Material = Enum.Material.Glass
	end
	landing(straightEnd)
	landing(turn)
	passage(extension, straightEnd - Vector3.new(1.56, 0, 0), turn + Vector3.new(1.56, 0, 0), 3.31)
	passage(extension, turn + Vector3.new(0, 0, 1.54), top, 3.31)
	passage(extension, top, bottom, 3.31)
	local pavement = part(extension, "고객 확인 연결로", Vector3.new(2.6, 0.28, 2.2), CFrame.new(-13.7, -0.14, -4.01), GLASS, 0.15)
	pavement.Material = Enum.Material.Concrete
	sign(extension, Vector3.new(-13.7, 1.8, -4.9), "고객 확인 →")
	sign(returnWalk, layout.Connection(course, "ReturnRampBottom").Position + Vector3.new(0, 1.75, 0), "유리 전망로 ↑")
	sign(returnWalk, layout.Connection(course, "ReturnGate").Position + Vector3.new(0, 1.75, 0), "트럭으로 돌아가기")
	-- The asset declares this carry obstacle with draw=false, so give the locked exit a visible door.
	local gateData
	for _, wall in data.walls do
		if wall.id == "Edge138" then gateData = wall.rect; break end
	end
	local houseGate = part(course, "전망로 출입문", Vector3.new(gateData.halfX * 2, 1.8, gateData.halfZ * 2),
		course:GetPivot() * CFrame.new(gateData.x, 0.9, gateData.z), RAIL, 0)
	local exitParts = { { part = houseGate, solid = true, transparency = 0 } }
	-- Open the full threshold for the carrier released behind the sofa. The adjacent
	-- shoulder panels still bound the narrower entrance while the sofa is being carried.
	for _, id in { "Edge127", "Edge128", "Edge133", "Edge134" } do
		local panel = course.Bounds:FindFirstChild(id, true)
		if panel then
			table.insert(exitParts, { part = panel, solid = panel.CanCollide, transparency = panel.Transparency })
			for _, cap in panel.Parent:GetChildren() do
				if cap:IsA("BasePart") and cap.Name == "Edge cap" and math.abs(cap.Position.X - panel.Position.X) < 0.02
					and math.abs(cap.Position.Z - panel.Position.Z) < 0.02 then
					table.insert(exitParts, { part = cap, solid = cap.CanCollide, transparency = cap.Transparency })
				end
			end
		end
	end
	local function setReturn(open)
		returnWalk.Parent = if open then course else nil
		extension.Parent = if open then course else nil
		scene.openReturn(open)
		for _, item in exitParts do
			item.part.Transparency = if open then 1 else item.transparency
			item.part.CanCollide = not open and item.solid
		end
	end
	setReturn(false)

	local stage = {
		Tutorial = { title = "하차 · 첫 90도 코너", hint = "함께 밀고, 코너에서 한 사람은 버티고 다른 사람은 꺾어요.", view = 31 },
		Alley = { title = "동네 골목", hint = "뛰어드는 행인을 먼저 보내고 자동문이 열리면 통과하세요.", view = 38 },
		Lift = { title = "사다리차", hint = "차단봉 앞의 발판 가운데에 두 사람 모두 올라서세요.", view = 42 },
		Wind = { title = "바람 교차로", hint = "깃발 방향을 보고 한쪽이 버티는 동안 동료가 각도를 잡아요.", view = 38 },
		Construction = { title = "공사장 갈림길", hint = "표지판을 보고 안전 우회로와 낙하물이 있는 지름길 중 선택하세요.", view = 45 },
		Pillar = { title = "회전 기둥", hint = "기둥 바깥 곡선을 따라가며 두 사람이 조금씩 방향을 틀어요.", view = 33 },
		Final = { title = "공사장 마지막 구간", hint = "회전 팔과 자재 카트 사이에서 멈춰요. 낙하 경고가 꺼지면 건너세요.", view = 43 },
		Delivery = { title = "고객의 집", hint = "초록 배치 구역과 소파 방향을 맞추면 자동으로 내려놓습니다.", view = 32 },
	}
	local function area(pose)
		local localP = course:GetPivot():PointToObjectSpace(Vector3.new(pose.x, 0, pose.z))
		local x, z = localP.X, localP.Z
		local id = if x < 0 then "Tutorial" elseif x < 43 then "Alley" elseif x < 75 then "Lift"
			elseif x < 103 then "Wind" elseif x < 151 then "Construction" elseif x < 170 then "Pillar"
			elseif x > 193 and z > -14 then "Delivery" else "Final"
		local details = stage[id]
		if id == "Construction" and x >= 112 and x <= 143 then
			if z > -31.1 then
				local hint = if x < 125 then "회전 팔이 멈추면 함께 밀어요. 지나기 전에 다시 돌면 물러서세요."
					else "낙하 경고를 보고 상자가 치워질 때까지 멈춰요."
				return id, "공사장 지름길", hint, 36
			elseif z < -37 then
				return id, "공사장 우회로", "자재 더미를 피해 넓은 바깥쪽 통로를 따라가요.", 40
			end
		end
		return id, details.title, details.hint, details.view
	end
	local function recover(slot)
		return layout.WorldPoint(course, 198.4 + (if slot == 1 then -1.8 else 1.8), 3.1, -14.2)
	end
	local function visitedGallery(position)
		local p = course:GetPivot():PointToObjectSpace(position)
		return p.Y > 9.5 and p.X >= 15.5 and p.X <= 25 and p.Z >= -10 and p.Z <= -4.4
	end
	return { level = level, course = course, area = area, recover = recover, visitedGallery = visitedGallery,
		setReturn = setReturn, gimmicks = gimmicks }
end

return StoryCourse
