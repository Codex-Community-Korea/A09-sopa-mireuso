-- Roblox visual construction and placement for the A09 equal-width corner.
local Rules = require(script.Parent:WaitForChild("ChallengeRules"))
local Scene = {}

local V, CF, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local ink = RGB(39, 53, 66)
local cream = RGB(245, 231, 205)
local white = RGB(255, 250, 235)
local teal = RGB(19, 128, 113)
local mint = RGB(121, 201, 169)
local red = RGB(192, 72, 52)
local yellow = RGB(239, 169, 73)
local leg = RGB(100, 67, 57)
local themes = {
	Mint = { RGB(35, 123, 108), RGB(120, 193, 158), RGB(174, 216, 183) },
	Terracotta = { RGB(174, 69, 53), RGB(231, 127, 88), RGB(244, 165, 117) },
	Blue = { RGB(58, 101, 146), RGB(116, 159, 189), RGB(164, 197, 215) },
	Ochre = { RGB(163, 102, 53), RGB(223, 163, 82), RGB(243, 205, 126) },
	Plum = { RGB(104, 70, 113), RGB(162, 119, 159), RGB(200, 158, 185) },
}

local function box(parent, name, size, frame, color, collidable)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, frame
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = collidable == true, false, collidable == true
	part.Parent = parent
	return part
end

local function modelAtOrigin(name)
	local model = Instance.new("Model")
	model.Name = name
	local pivot = box(model, "Pivot", V(.05, .05, .05), CF(), ink)
	pivot.Transparency, pivot.CastShadow = 1, false
	model.PrimaryPart = pivot
	return model
end

local function attach(parent, name, frame)
	local point = Instance.new("Attachment")
	point.Name, point.CFrame = name, frame
	point.Parent = parent
	return point
end

local function plate(parent, name, x, z, w, d, height, color)
	return box(parent, name, V(w, .035, d), CF(x, height-.0175, z), color)
end

local function topText(part, text, color)
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face, gui.SizingMode = "Artwork", Enum.NormalId.Top, Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(460, math.max(50, math.round(460*part.Size.Z/part.Size.X)))
	gui.LightInfluence, gui.Parent = 0, part
	local label = Instance.new("TextLabel")
	label.Name, label.Text, label.TextColor3 = "Label", text, color
	label.TextScaled, label.BackgroundTransparency = true, 1
	label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
	label.Size, label.Position = UDim2.fromScale(.90,.78), UDim2.fromScale(.05,.11)
	label.Parent = gui
end

local function line(parent, name, x, z, w, d, color)
	return plate(parent, name, x, z, w, d, .026, color)
end

local function arrow(parent, x, z, heading, color)
	-- The arrow points down local -Z.
	local frame = CF(x, .041, z) * CFrame.Angles(0,-heading-math.pi/2,0)
	box(parent, "Direction stem", V(.095,.024,.58), frame, color)
	for _, side in {-1,1} do
		box(parent, "Direction barb", V(.095,.021,.28),
			frame*CF(side*.084,side*.003,-.235)*CFrame.Angles(0,side*.67,0), color)
	end
end

function Scene.CreateCourse(pivot, parent, nativeCollision)
	local course = Rules.Course
	local model = modelAtOrigin("A09CornerChallenge")
	model:SetAttribute("CourseId", course.id)
	model:SetAttribute("CorridorWidth", course.width)
	local shell = Instance.new("Folder")
	shell.Name, shell.Parent = "Corridor", model
	local markings = Instance.new("Folder")
	markings.Name, markings.Parent = "Markings", model
	local half = course.width/2

	for _, f in course.floors do
		box(shell, f.id, V(2*f.halfX,.38,2*f.halfZ), CF(f.x,-.19,f.z), RGB(212,218,200), nativeCollision)
	end
	for _, w in course.walls do
		box(shell, w.id, V(2*w.halfX,1.22,2*w.halfZ), CF(w.x,.61,w.z), ink, nativeCollision)
		plate(shell, w.id.." cap", w.x, w.z, 2*w.halfX, 2*w.halfZ, 1.28, RGB(100,123,127))
	end

	-- The equal-width square is paint on the same floor.
	plate(markings,"Turn square",0,0,course.width-.18,course.width-.18,.009,RGB(232,199,144))
	for i=-3,3 do
		line(markings,"Corner grid",i*.7,0,.025,course.width-.20,RGB(216,183,131))
		line(markings,"Corner grid",0,i*.7,course.width-.20,.025,RGB(216,183,131))
	end
	for t=0,6 do
		local z=-2.91-t*.31
		local x=-2.91-t*.31
		plate(markings,"Corner warning", -2.955,z,.25,.14,1.305,yellow)
		plate(markings,"Corner warning",x,-2.955,.14,.25,1.305,yellow)
	end

	for x=-22,-4,2 do line(markings,"Inbound joint",x,0,.025,course.width-.17,RGB(188,201,184)) end
	for z=-22,-4,2 do line(markings,"Outbound joint",0,z,course.width-.17,.025,RGB(188,201,184)) end
	for x=-13,-5,4 do arrow(markings,x,0,0,teal) end
	for z=-5.4,-9.6,-2.1 do arrow(markings,0,z,-math.pi/2,teal) end

	local startX=course.start.x
	plate(markings,"Start point",startX,0,.12,1.12,.039,teal)
	topText(plate(markings,"Start sign",startX,2.13,3.84,.70,.084,ink),"출발 · 면적 챌린지",white)
	topText(plate(markings,"Turn sign",.55,2.065,3.24,.58,.078,ink),"90° 회전",white)
	local goal=course.goal
	local goalPlate=plate(markings,"Goal fill",goal.x,goal.z,goal.halfX*2,goal.halfZ*2,.013,RGB(151,208,184))
	goalPlate:SetAttribute("Marker","Goal")
	for _, side in {-1,1} do
		line(markings,"Goal side",side*goal.halfX,goal.z,.070,2*goal.halfZ,teal)
		line(markings,"Goal end",0,goal.z+side*goal.halfZ,2*goal.halfX,.070,teal)
	end
	for i=-5,5 do
		line(markings,"Clear line tile",i*.49,course.passLineZ,.49,.18,if i%2==0 then teal else white)
	end
	arrow(markings,0,-19.0,-math.pi/2,teal)
	topText(plate(markings,"Goal sign",0,-21.2,3.20,.61,.054,teal),"배송 기록",white)
	topText(plate(markings,"Clear line sign",1.32,-11.15,2.36,.52,.048,teal),"운반자 통과선",white)

	-- Endcaps and the inner elbow provide a visible datum for the two equal widths.
	for _, sign_ in {-1,1} do
		line(markings,"Inbound width tick",-22.9,sign_*(half-.16),.30,.07,teal)
		line(markings,"Outbound width tick",sign_*(half-.16),-22.9,.07,.30,teal)
	end
	topText(plate(markings,"Width X leg",-22.94,-1.65,1.85,.55,.060,ink),"5.60",white)
	topText(plate(markings,"Width Z leg",-1.31,-23.25,1.85,.55,.060,ink),"5.60",white)

	attach(model.PrimaryPart,"Start",CF(startX,0,0)*CFrame.Angles(0,-math.pi/2,0))
	attach(model.PrimaryPart,"Corner",CF())
	attach(model.PrimaryPart,"ClearLine",CF(0,0,course.passLineZ))
	attach(model.PrimaryPart,"GoalCenter",CF(goal.x,0,goal.z))
	attach(model.PrimaryPart,"CameraFocus",CF(-10,0,-10))
	if pivot then model:PivotTo(pivot) end
	model.Parent = parent
	return model
end

function Scene.CreateSofa(config, pivot, parent, finish)
	local palette = themes[finish] or themes.Terracotta
	local fabric, cushion, highlight = palette[1],palette[2],palette[3]
	local model = modelAtOrigin("ChallengeSofa")
	model:SetAttribute("LengthStuds",config.length)
	model:SetAttribute("WidthStuds",config.width)
	model:SetAttribute("Area100",config.area100)
	local l,w = config.length,config.width
	local halfL,halfW = config.sofa.halfLength,config.sofa.halfDepth
	local function piece(name,x,y,z,sx,sy,sz,color,roll)
		return box(model,name,V(sx,sy,sz),CF(x,y,z)*CFrame.Angles(0,roll or 0,0),color)
	end
	piece("Outer frame",0,.79,0,l,.42,w,leg)
	piece("Upholstered base",0,1.045,0,l-.14,.49,w-.08,fabric)
	local backDepth=math.min(.50,w*.23)
	local backZ=halfW-backDepth/2-.025
	piece("Back rail",0,1.54,backZ,l-.13,1.03,backDepth,fabric)
	piece("Back piping",0,2.067,backZ,l-.31,.058,backDepth-.05,highlight)

	local armWidth=math.min(.60,l*.095)
	local seats=if l<5.6 then 2 elseif l<8.1 then 3 else 4
	local seatSpan=(l-2*armWidth-.12)/seats
	local seatDepth=w-backDepth-.22
	for i=1,seats do
		local x=(i-(seats+1)/2)*seatSpan
		piece("Seat cushion",x,1.411,-backDepth/2+.025,seatSpan-.067,.255,seatDepth,cushion)
		piece("Back cushion",x,1.651,backZ-backDepth*.58,seatSpan-.089,.64,.245,cushion)
		piece("Seat piping",x,1.555,-halfW+.19,seatSpan-.12,.036,.052,highlight)
	end
	local grips = {}
	for slot,side in {-1,1} do
		local x=side*(halfL-armWidth/2-.049)
		piece("Arm",x,1.443,0,armWidth,.70,w-.15,fabric)
		piece("Arm cap",x,1.83,0,armWidth-.075,.095,w-.25,highlight)
		for _, zSign in {-1,1} do
			piece("Glide foot",side*(halfL-.33),.640,zSign*(halfW-.25),.23,.16,.23,leg)
		end
		local grip=piece("Grip "..slot,side*config.sofa.gripOffset,1.95,0,.45,.16,1.05,if slot==1 then red else teal)
		local hands={}
		for hand,z in {.38,-.38} do hands[hand]=attach(grip,"Hand"..hand,CF(0,.10,z*side)) end
		grips[slot]=hands
		attach(model.PrimaryPart,"Carrier"..slot,CF(side*config.carry.carrierOffset,0,0))
	end
	if pivot then model:PivotTo(pivot) end
	model.Parent = parent
	return model,grips
end

function Scene.PoseFrame(pose, origin, y)
	return (origin or CF()) * CF(pose.x, y or 0, pose.z) * CFrame.Angles(0,-pose.angle,0)
end

local function angleFromVector(v)
	return math.atan2(v.Z,v.X)
end

function Scene.LocalPose(worldPose, origin)
	local frame=origin or CF()
	local localPoint=frame:PointToObjectSpace(V(worldPose.x,frame.Position.Y,worldPose.z))
	local direction=frame:VectorToObjectSpace(V(math.cos(worldPose.angle),0,math.sin(worldPose.angle)))
	return {x=localPoint.X, z=localPoint.Z, angle=angleFromVector(direction)}
end

function Scene.WorldLevel(config, origin)
	local level = Rules.Level(config)
	local frame = origin or CF()
	local v = frame.RightVector
	assert(frame.UpVector.Y > .99999 and math.min(math.abs(v.X),math.abs(v.Z)) < .0001,
		"PlanarContacts requires an upright, quarter-turn course")
	local axisX,axisZ=frame.RightVector,frame.ZVector
	local function worldRect(rect)
		local center=frame*V(rect.x,0,rect.z)
		rect.x,rect.z=center.X,center.Z
		local rx,rz=rect.halfX,rect.halfZ
		rect.halfX=math.abs(axisX.X)*rx+math.abs(axisZ.X)*rz
		rect.halfZ=math.abs(axisX.Z)*rx+math.abs(axisZ.Z)*rz
	end
	for _, wall in level.walls do worldRect(wall) end
	worldRect(level.goal)
	local start=frame*V(level.start.x,0,level.start.z)
	level.start.x,level.start.z,level.start.angle=start.X,start.Z,angleFromVector(axisX)
	level.goalAngle=angleFromVector(-axisZ)
	return level
end

return Scene
