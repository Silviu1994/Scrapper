extends RefCounted

const Oven := preload("res://scripts/salvage/oven_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const INK := "34332f"
const ALLOY := "b6bfbe"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"base":
			_frame(root, size)
			Oven.MODULES.brackets(root, spec)
		"top":
			Finish.plate(root, size, Vector3.ZERO, Finish.STEEL, 0.012)
			for p: Vector2 in spec.points:
				# Wide enough to wrap the corner and still hold the rim screw.
				Finish.plate(root, Vector3(0.108, 0.083, 0.035),
					Vector3(signf(p.x) * 0.4475, p.y, -0.001), Finish.IRON, 0.01)
		"console": Oven.console(root, size, true)
		"left", "right": _side(root, size)
		"rear": Oven.rear(root, size, true)
		"door": Oven.door(root, spec, true)
	if spec.key != "base":
		Sol.hardware(root, spec)

static func _side(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Finish.plate(root, size, Vector3.ZERO, Finish.CREAM, 0.009)
	for side: int in [-1, 1]:
		Finish.plate(root, Vector3(0.08, 0.123, 0.027), Vector3(side * 0.19, 0.214, -0.002), Finish.IRON, 0.009)
	Finish.plate(root, Vector3(0.246, 0.076, 0.024), Vector3(0, 0.159, face), Finish.STEEL, 0.011)
	Geo.rounded_box(root, Vector3(0.206, 0.046, 0.012), Vector3(0, 0.159, face + 0.009), INK, 0.006)
	Finish.plate(root, Vector3(0.35, 0.26, 0.012), Vector3(0, -0.071, face), Finish.CREAM, 0.006)
	for i in 5:
		var y := 0.012 - i * 0.042
		Geo.box(root, Vector3(0.286, 0.017, 0.006), Vector3(0, y, face + 0.004), INK)
		Geo.box(root, Vector3(0.294, 0.016, 0.012), Vector3(0, y + 0.008, face + 0.009),
			Finish.CREAM, false, Vector3(28, 0, 0))

# The upper service bay is open from the back for the heater and from the front for the board.
static func frame_sections() -> Array[AABB]:
	var sections: Array[AABB] = []
	for x: float in [-0.468, 0.438]:
		sections.append(AABB(Vector3(x, 0.02, -0.22), Vector3(0.03, 0.59, 0.42)))
	sections.append(AABB(Vector3(-0.438, 0.02, -0.22), Vector3(0.876, 0.31, 0.018)))
	sections.append(AABB(Vector3(-0.438, 0.315, -0.202), Vector3(0.876, 0.015, 0.402)))
	# Above the back plate, a flange on each side wall takes the rear panel's upper screws.
	for x: float in [-0.442, 0.398]:
		sections.append(AABB(Vector3(x, 0.54, -0.23), Vector3(0.044, 0.05, 0.028)))
	return sections

static func _frame(root: Node3D, size: Vector3) -> void:
	Sol.plinth(root, size)
	for section: AABB in frame_sections():
		Geo.box(root, section.size, section.get_center(), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.007, 0.001, Vector3(side * 0.435, 0.565, -0.2305), INK, AXIS, 12)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.046, 0.31, 0.018), Vector3(side * 0.416, 0.175, 0.19), INK)
		Geo.box(root, Vector3(0.046, 0.22, 0.03), Vector3(side * 0.416, 0.44, 0.184), Geo.EDGE)
		# The door's hinge bolts go into these.
		Geo.box(root, Vector3(0.06, 0.07, 0.02), Vector3(side * 0.435, 0.07, 0.195), Geo.EDGE)
	Geo.drum(root, 0.098, 0.014, Vector3(0, 0.17, -0.195), INK, AXIS, 32)
	for i in 10:
		var angle := i * 36.0
		var p := Vector3(0, 0.058, 0).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.012, 0.052, 0.006), Vector3(0, 0.17, -0.186) + p, Geo.EDGE, false, Vector3(0, 0, angle - 20))
	Geo.drum(root, 0.029, 0.02, Vector3(0, 0.17, -0.192), ALLOY, AXIS)
	for y: float in [0.077, 0.147, 0.217]:
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.032, 0.012, 0.35), Vector3(side * 0.422, y, 0), Geo.EDGE)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.84, 0.012, 0.012), Vector3(0, 0.089, side * 0.168), ALLOY)
		Geo.box(root, Vector3(0.01, 0.012, 0.324), Vector3(side * 0.415, 0.089, 0), ALLOY)
	for i in 16:
		Geo.box(root, Vector3(0.007, 0.007, 0.336), Vector3((i - 7.5) * 0.052, 0.089, 0), ALLOY)
