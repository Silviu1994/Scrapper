extends RefCounted

const Sol := preload("res://scripts/salvage/sol_component.gd")
const AXIS := Vector3(90, 0, 0)
const TERMINAL_PITCH := 0.091
const TERMINAL_LEVEL := 0.171
const TERMINAL_DEPTH := 0.035

# Five replaceable poles and their carrier lift out together. The appliance
# supplies the receiving rail and removable cable shoes at both ends.
static func build(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, Vector3(size.x, 0.100, 0.026), Vector3(0, 0, -0.062), Sol.STEEL, 0.008)
	for pole in 5:
		var x := (pole - 2) * TERMINAL_PITCH
		var center := Vector3(x, 0, -0.003)
		Geo.rounded_box(root, Vector3(0.087, 0.348, 0.134), center, "c9bba1", 0.012)
		Geo.rounded_box(root, Vector3(0.084, 0.207, 0.018), center + Vector3.BACK * 0.068, "e4d7bc", 0.007)
		Geo.rounded_box(root, Vector3(0.052, 0.091, 0.013), center + Vector3(0, -0.008, 0.080), "4d4235", 0.005)
		Geo.rounded_box(root, Vector3(0.043, 0.057, 0.028), center + Vector3(0, -0.021, 0.090), Sol.ORANGE, 0.006)
		Geo.box(root, Vector3(0.036, 0.009, 0.006), center + Vector3(0, -0.034, 0.104), "f59a38")
		Geo.label(root, str(pole + 1), center + Vector3(0, 0.069, 0.078), 0.020, Sol.INK)
		for edge: float in [-1.0, 1.0]:
			var terminal := Vector3(x, edge * 0.133, 0.065)
			Geo.drum(root, 0.022, 0.008, terminal, Sol.INK, AXIS, 24)
			Geo.drum(root, 0.014, 0.007, terminal + Vector3.BACK * 0.005, Sol.STEEL, AXIS, 20)
			Geo.box(root, Vector3(0.020, 0.002, 0.002), terminal + Vector3.BACK * 0.009, Sol.INK)
			Geo.drum(root, 0.015, 0.014, Vector3(x, edge * TERMINAL_LEVEL, TERMINAL_DEPTH), Sol.BRASS, Vector3.ZERO, 16)
