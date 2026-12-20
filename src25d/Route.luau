--!strict

local function rect(x1: number, z1: number, x2: number, z2: number)
	return { x = (x1 + x2) / 2, z = (z1 + z2) / 2, halfX = (x2 - x1) / 2, halfZ = (z2 - z1) / 2 }
end

return {
	start = { x = -12, z = 0, angle = 0 },
	sofa = { halfLength = 3.3, halfDepth = 1.15, gripOffset = 2.65 },
	carry = { carrierOffset = 3.83, carrierRadius = 0.48 },
	goal = rect(-2.3, -24.7, 2.3, -16.6),
	goalAngle = -math.pi / 2,
	turnMarker = { x = 2.83, z = 0 },
	view = { x = -4.98, z = -11.3, width = 26.1, depth = 30.2 },
	intro = {
		ramp = { x = -18.10, z = 0 }, customer = { x = -13.3, z = -5.1 },
		view = { x = -19.3, z = -0.7, width = 25, depth = 14 }, dockStop = 1,
	},
	checkout = { x = -13.3, y = 0, z = 0, halfX = 2.95, halfZ = 3.12, heightTolerance = 4.8 },
	corner = { nearX = -2.65, upperZ = -8.25, lowerZ = 3.35, impactRisk = 0.82 },
	floors = {
		rect(-17.2, -3.2, -2.65, 3.2), rect(-2.65, -7.8, 7.25, 3.2),
		rect(-2.65, -15.5, 2.65, -7.8), rect(-4.9, -25.5, 4.9, -15.5),
	},
	walls = {
		rect(-17.72, -3.72, -17.2, 3.72), rect(-17.2, 3.2, 7.77, 3.72),
		rect(-17.2, -3.72, -2.65, -3.2), rect(-3.17, -15.5, -2.65, -3.72),
		rect(-5.42, -16.02, -3.17, -15.5), rect(-5.42, -26.02, -4.9, -16.02),
		rect(-4.9, -26.02, 5.42, -25.5), rect(4.9, -25.5, 5.42, -15.5),
		rect(2.65, -16.02, 4.9, -15.5), rect(2.65, -15.5, 3.17, -7.8),
		rect(3.17, -8.32, 7.77, -7.8), rect(7.25, -7.8, 7.77, 3.2),
	},
}
