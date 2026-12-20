local Ending = {}
local INK = Color3.fromRGB(55, 43, 32)
local PAPER = Color3.fromRGB(248, 232, 190)

local function prop(parent, name, cf, size, color)
	local item = Instance.new("Part")
	item.Name, item.CFrame, item.Size, item.Color = name, cf, size, color
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
	item.Parent = parent
	return item
end

local function page(item, size, title, text)
	local surface = Instance.new("SurfaceGui")
	surface.Face, surface.CanvasSize, surface.LightInfluence = Enum.NormalId.Top, size, 0.2
	surface.Parent = item
	local function line(content, position, height, heading)
		local label = Instance.new("TextLabel")
		label.Position, label.Size = UDim2.fromScale(0.07, position), UDim2.fromScale(0.86, height)
		label.BackgroundTransparency, label.TextColor3, label.Text = 1, INK, content
		label.TextScaled, label.TextWrapped, label.Font = true, true, if heading then Enum.Font.GothamBlack else Enum.Font.GothamMedium
		label.Parent = surface
		return label
	end
	line(title, 0.08, 0.24, true)
	return line(text, 0.35, 0.55, false)
end

function Ending.create(scene, story, route, effects)
	local room = Instance.new("Folder")
	room.Name, room.Parent = "DeliveryRoomDetails", story.course
	local frame = story.course:GetPivot()
	local rug = prop(room, "해진 러그", frame * CFrame.new(199.7, 0.091, -6.2) * CFrame.Angles(0, 0.18, 0),
		Vector3.new(5.3, 0.04, 4.1), Color3.fromRGB(130, 106, 83))
	rug.Material = Enum.Material.Fabric
	for index, point in { { 195, -5.4 }, { 201.74, -6.38 }, { 202.72, -5.7 }, { 201.65, -9.4 }, { 194.5, -7.45 } } do
		local box = prop(room, "구겨진 이삿짐", frame * CFrame.new(point[1], 0.15, point[2]) * CFrame.Angles(0, index * 0.76, 0),
			Vector3.new(0.66 + 0.1 * index, 0.30, 0.67), Color3.fromRGB(144 + index * 8, 108 + index * 7, 74))
		box.Material = Enum.Material.Fabric
	end
	local note = prop(room, "FreeShareNote", frame * CFrame.new(201.72, 1.20, -4.36) * CFrame.Angles(0, -0.25, 0),
		Vector3.new(1.48, 0.025, 0.92), PAPER)
	local noteText = page(note, Vector2.new(450, 280), "무료 나눔", "낡은 3인용 소파\n직접 가져가실 분께 · 0원")
	local inspector = Instance.new("Attachment")
	inspector.Position, inspector.Parent = Vector3.new(0, 0.12, 0), note
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ActionText, prompt.ObjectText = "ReadNote", "종이 펼쳐 보기", "탁자 위의 쪽지"
	prompt.KeyboardKeyCode, prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight =
		Enum.KeyCode.F, 0, 5, false
	prompt.Parent = inspector
	prompt.Triggered:Connect(function(player) effects:FireClient(player, "ReadNote") end)
	local customer = route.intro.customer
	local tableAt = CFrame.new(customer.x + 1.47, 1.11, customer.z + 0.43)
	prop(scene.world, "접이식 접수대", tableAt * CFrame.new(0, -0.12, 0), Vector3.new(2.3, 0.21, 1.12), Color3.fromRGB(95, 70, 48))
	local stub = prop(scene.world, "PrintedDeliveryReceipt", tableAt * CFrame.Angles(0, -0.16, 0), Vector3.new(1.36, 0.025, 0.93), PAPER)
	local data = page(stub, Vector2.new(480, 330), "소파 미르소 · 인수증", "")
	local function receipt(info)
		stub.Transparency = if info then 0 else 1
		data.Parent.Enabled = info ~= nil
		if info then
			data.Text = string.format("%s  ·  %02d:%02d\n내구도 %.1f%%  ·  충돌 %d회\n₩%d  ·  %d점", info.sofaType,
				info.elapsed // 60, info.elapsed % 60, info.durability, info.bumps, info.payout, info.score)
		end
	end
	local function reveal(open)
		note.Transparency = if open then 0 else 1
		noteText.Parent.Enabled, prompt.Enabled = open, open
	end
	receipt(nil)
	reveal(false)
	return { reveal = reveal, receipt = receipt }
end

return Ending
