--!strict

return {
	start = { x = -15, y = 1.12, z = 0 },
	spawn = { { x = -19.7, z = 2.9 }, { x = -10.1, z = 2.9 } },
	sillX = -2.8,
	stackX = 8.2,
	livingX = 24,
	ramp = { x = 16, run = 8, rise = 2.2, width = 10.85 },
	goal = { x = 29, y = 2.2, z = 0, halfX = 2.32, halfZ = 4.65, yaw = -math.pi / 2 },
	-- Dimensions describe the same boxes the engine places and tests against.
	blockers = {
		{ name = "North rail", x = 7.5, y = 1.8, z = -6.0, sx = 33, sy = 3.6, sz = 1.1, kind = "wall" },
		{ name = "South rail", x = 7.5, y = 1.8, z = 6.0, sx = 33, sy = 3.6, sz = 1.1, kind = "wall" },
		{ name = "Loading barrier north", x = -17, y = 1.15, z = -7.6, sx = 16, sy = 2.3, sz = 0.9, kind = "wall" },
		{ name = "Loading barrier south", x = -17, y = 1.15, z = 7.6, sx = 16, sy = 2.3, sz = 0.9, kind = "wall" },
		{ name = "Truck back", x = -25.3, y = 1.15, z = 0, sx = 1.1, sy = 2.3, sz = 16, kind = "wall" },
		{ name = "Truck door north", x = -9.1, y = 1.15, z = -6.7, sx = 1.05, sy = 2.3, sz = 2.1, kind = "wall" },
		{ name = "Truck door south", x = -9.1, y = 1.15, z = 6.7, sx = 1.05, sy = 2.3, sz = 2.1, kind = "wall" },
		{ name = "Threshold", x = -2.8, y = 0.62, z = 0, sx = 1.12, sy = 1.24, sz = 10.95, kind = "sill" },
		{ name = "Packing crates", x = 7.9, y = 0.91, z = 2.9, sx = 3.4, sy = 1.82, sz = 5.15, kind = "crate" },
		{ name = "Low loading pallet", x = 10.8, y = 0.38, z = -3.95, sx = 3.2, sy = 0.76, sz = 2.85, kind = "crate" },
		{ name = "Living north", x = 31.5, y = 4.1, z = -9, sx = 15, sy = 3.8, sz = 0.9, kind = "wall" },
		{ name = "Living south", x = 31.5, y = 4.1, z = 9, sx = 15, sy = 3.8, sz = 0.9, kind = "wall" },
		{ name = "TV wall", x = 39, y = 4.1, z = 0, sx = 0.9, sy = 3.8, sz = 18, kind = "wall" },
		{ name = "North door return", x = 24.05, y = 3.95, z = -7.35, sx = 0.8, sy = 3.5, sz = 3.4, kind = "wall" },
		{ name = "South door return", x = 24.05, y = 3.95, z = 7.35, sx = 0.8, sy = 3.5, sz = 3.4, kind = "wall" },
	},
}
