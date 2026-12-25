extends Station

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish

# Local +X faces the aisle. The whole table is one E target, including its
# backboard, so it remains accessible with the pallet in the player's hands.
func setup(caption: String) -> void:
	name = caption
	title = caption
	Geo.hitbox(self, Vector3(1.05, 2.10, 1.65))
	Finish.plate(self, Vector3(0.87, 0.88, 1.56), Vector3(-0.02, -0.55, 0), Finish.IRON, 0.04)
	Geo.box(self, Vector3(1.04, 0.11, 1.65), Vector3(0, -0.065, 0), Geo.DARK)
	Finish.plate(self, Vector3(1.02, 0.045, 1.64), Vector3.ZERO, Finish.STEEL, 0.017)
	Geo.box(self, Vector3(0.68, 0.018, 0.90), Vector3(0.095, 0.03, 0), "29514a")
	for i in 3:
		var y := -0.29 - i * 0.258
		Finish.plate(self, Vector3(0.055, 0.233, 1.41), Vector3(0.436, y, 0), Finish.CREAM, 0.019)
		Geo.box(self, Vector3(0.01, 0.081, 0.49), Vector3(0.465, y, 0), Sol.INK)
		Finish.plate(self, Vector3(0.05, 0.043, 0.504), Vector3(0.484, y + 0.032, 0), Finish.STEEL, 0.012)
		for side: int in [-1, 1]:
			Geo.drum(self, 0.014, 0.009, Vector3(0.465, y, side * 0.648), Geo.STEEL, Vector3(0, 0, 90), 6)
		for mark in i + 1:
			Geo.box(self, Vector3(0.007, 0.082, 0.027), Vector3(0.464, y, 0.553 - mark * 0.045), Sol.ORANGE, false, Vector3(25, 0, 0))
	Geo.box(self, Vector3(0.13, 1.05, 1.61), Vector3(-0.424, 0.53, 0), Finish.IRON)
	Geo.box(self, Vector3(0.18, 0.34, 1.63), Vector3(-0.39, 0.825, 0), Geo.DARK)
	Finish.plate(self, Vector3(0.045, 0.296, 1.582), Vector3(-0.286, 0.825, 0), Finish.CREAM, 0.018)
	var emblem := Geo.group(self, Vector3(-0.259, 0.825, 0.589), "Maker")
	emblem.rotation.y = PI / 2
	Sol.badge(emblem, Vector3.ZERO, 0.225)
	Geo.label(self, "WORKBENCH", Vector3(-0.259, 0.825, -0.122), 0.17, Sol.INK, 90)
	Geo.label(self, "CRAFT   +   INSTALL", Vector3(-0.353, 0.44, 0), 0.093, Geo.PAINT, 90)
	Finish.plate(self, Vector3(0.42, 0.067, 1.65), Vector3(-0.28, 1.016, 0), Sol.ORANGE, 0.02)
	Geo.box(self, Vector3(0.035, 0.041, 1.48), Vector3(-0.094, 0.965, 0), "ffe8bd", false, Vector3.ZERO, true)
	for side: int in [-1, 1]:
		Geo.box(self, Vector3(0.045, 0.49, 0.073), Vector3(-0.331, 0.35, side * 0.682), Geo.EDGE)
		Geo.box(self, Vector3(0.48, 0.065, 0.042), Vector3(0.11, 0.069, side * 0.47), Geo.STEEL)
		for i in 3:
			var socket := Vector3(i * 0.17 - 0.08, 0.10, side * 0.59)
			Geo.drum(self, 0.064, 0.141, socket, Finish.STEEL)
			Geo.drum(self, 0.065, 0.022, socket, Sol.ORANGE)
			Geo.drum(self, 0.041 - i * 0.007, 0.005, socket + Vector3.UP * 0.071, Geo.RUBBER, Vector3.ZERO, 6)
	# Alignment ticks along the edges of the service mat.
	for i in 21:
		for side in [-1, 1]:
			var width := 0.026 if i % 5 == 0 else 0.013
			Geo.box(self, Vector3(width, 0.002, 0.003), Vector3(0.095 + side * 0.314, 0.04, (i - 10) * 0.031), "81afa0")
	Geo.batch_static(self)
