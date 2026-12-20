--!strict
-- Surface mapping for TopdownDelivery.DeliverySofa at 37a0cf0.
local Appearance = require(script.Parent.DamageAppearance)

return function(sofa: Model): {Appearance.Surface}
	local pivot = sofa:GetPivot()
	local left: BasePart? = nil
	local right: BasePart? = nil
	for _, part in ipairs(sofa:GetChildren()) do
		if part:IsA("BasePart") and part.Name == "Seat cushion" then
			local x = pivot:PointToObjectSpace(part.Position).X
			if x < -0.5 then left = part end
			if x > 0.5 then right = part end
		end
	end
	assert(left and right, "DeliverySofa must have both outer Seat cushion parts")
	return {
		{part = left, face = Enum.NormalId.Top, region = Rect.new(0.04, 0.05, 0.96, 0.95)},
		{part = right, face = Enum.NormalId.Top, region = Rect.new(0.04, 0.05, 0.96, 0.95), mirror = true},
	}
end
