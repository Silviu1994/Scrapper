extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const IVORY := "e8dfc7"
const TEAL := "34332f"
const ALLOY := "b6bfbe"
const INK := "34332f"
const AXIS := Vector3(90, 0, 0)
const MODULES := preload("res://scripts/salvage/device_module_art.gd")

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"base":
			_frame(root, size, spec)
			MODULES.brackets(root, spec)
		"top": Sol.top(root, size)
		"left", "right": Sol.side(root, size)
		"rear": _rear(root, size)
		"console": _console(root, size)
		"door": _door(root, size)
	if spec.key != "base":
		Sol.hardware(root, spec)

# The older tub had a pump below the baskets. The current tub extends down
# to the base and leaves a dry service compartment behind its back wall.
static func frame_sections(spec: Dictionary) -> Array[AABB]:
	var rear_service: bool = spec.brackets.any(func(b: Dictionary) -> bool: return b.module == "heating_element")
	var bottom := 0.04 if rear_service else 0.2925
	var back := -0.075 if rear_service else -0.425
	var sections: Array[AABB] = []
	for x: float in [-0.46, 0.426]:
		for z: float in [-0.446, 0.4]:
			sections.append(AABB(Vector3(x, 0.0275, z), Vector3(0.034, 0.905, 0.034)))
		sections.append(AABB(Vector3(x, 0.9, -0.412), Vector3(0.034, 0.032, 0.812)))
		sections.append(AABB(Vector3(x, bottom, back), Vector3(0.034, 0.6925 - bottom, 0.4 - back)))
	for y: float in [bottom, 0.6765]:
		sections.append(AABB(Vector3(-0.426, y, back), Vector3(0.852, 0.016, 0.435 - back)))
	sections.append(AABB(Vector3(-0.426, bottom + 0.016, back), Vector3(0.852, 0.6605 - bottom, 0.018)))
	return sections

static func _frame(root: Node3D, size: Vector3, spec: Dictionary) -> void:
	Sol.base(root, size)
	for section: AABB in frame_sections(spec):
		Geo.box(root, section.size, section.get_center(), ALLOY)
	if spec.brackets.any(func(b: Dictionary) -> bool: return b.module == "heating_element"):
		_baskets(root)
		return
	for y: float in [0.315, 0.67]:
		Geo.box(root, Vector3(0.85, 0.014, 0.018), Vector3(0, y, 0.425), Geo.RUBBER)
	var spray_z := 0.0
	Geo.drum(root, 0.078, 0.012, Vector3(0, 0.316, spray_z), INK)
	Geo.box(root, Vector3(0.55, 0.016, 0.05), Vector3(0, 0.332, spray_z), TEAL, false, Vector3(0, 28, 0))
	for y: float in [0.36, 0.524]:
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.032, 0.02, 0.78), Vector3(side * 0.412, y, 0), Geo.EDGE)
			Geo.box(root, Vector3(0.82, 0.015, 0.015), Vector3(0, y + 0.017, side * 0.359), ALLOY)
		for i in 12:
			var x := (i - 5.5) * 0.069
			Geo.box(root, Vector3(0.009, 0.009, 0.72), Vector3(x, y + 0.017, 0), TEAL)
			for z: float in [0.18, 0.359]:
				var tine := 0.092
				Geo.box(root, Vector3(0.008, tine, 0.008), Vector3(x, y + 0.015 + tine / 2, z), TEAL,
						false, Vector3(0, 0, -12))
		var lip := y + 0.104
		Geo.box(root, Vector3(0.81, 0.01, 0.012), Vector3(0.01, lip, 0.359), TEAL)
		Geo.box(root, Vector3(0.18, 0.035, 0.018), Vector3(0, lip, 0.361), IVORY)

static func _baskets(root: Node3D) -> void:
	for y: float in [0.064, 0.67]:
		Geo.box(root, Vector3(0.85, 0.014, 0.018), Vector3(0, y, 0.425), Geo.RUBBER)
	Geo.drum(root, 0.065, 0.018, Vector3(0, 0.067, 0.17), INK)
	Geo.box(root, Vector3(0.42, 0.014, 0.045), Vector3(0, 0.084, 0.17), TEAL, false, Vector3(0, 28, 0))
	# Leave 33 cm for plates below and 19 cm for cups above.
	for y: float in [0.117, 0.463]:
		var h := 0.115 if y < 0.2 else 0.075
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.034, 0.022, 0.442), Vector3(side * 0.411, y, 0.18), Geo.EDGE)
			for level: float in [y, y + h]:
				Geo.box(root, Vector3(0.80, 0.011, 0.011), Vector3(0, level, 0.18 + side * 0.21), ALLOY)
				Geo.box(root, Vector3(0.01, 0.011, 0.42), Vector3(side * 0.395, level, 0.18), TEAL)
		for i in 12:
			var x := (i - 5.5) * 0.069
			Geo.box(root, Vector3(0.008, 0.008, 0.42), Vector3(x, y, 0.18), TEAL)
			for z: float in [-0.03, 0.13, 0.29, 0.39]:
				Geo.box(root, Vector3(0.007, h, 0.007), Vector3(x, y + h / 2, z), TEAL,
					false, Vector3(0, 0, -10 if z > 0 and z < 0.35 else 0))
		Geo.rounded_box(root, Vector3(0.18, 0.032, 0.018), Vector3(0, y + h, 0.394), IVORY, 0.005)

static func _rear(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Sol.Finish.plate(root, size, Vector3.ZERO, Sol.Finish.STEEL, 0.01)
	Geo.box(root, Vector3(0.76, 0.6, 0.009), Vector3(0, 0.04, face), Geo.STEEL)
	for i in 9:
		Geo.box(root, Vector3(0.55, 0.016, 0.006), Vector3(0, 0.246 - i * 0.051, face + 0.006), INK)
	for side: int in [-1, 1]:
		var p := Vector3(side * 0.248, -0.34, face)
		Geo.drum(root, 0.056, 0.016, p, TEAL, AXIS, 12)
		Geo.drum(root, 0.036, 0.021, p, INK, AXIS)
	Geo.box(root, Vector3(0.284, 0.076, 0.008), Vector3(0, -0.34, face), IVORY)
	Geo.label(root, "IN    /    OUT", Vector3(0, -0.34, face + 0.006), 0.032, INK)

static func _console(root: Node3D, size: Vector3) -> void:
	Sol.fascia(root, size)
	var face := size.z * 0.5
	var timer := Vector3(0.018, 0, face)
	Sol.Finish.plate(root, Vector3(0.2, 0.107, 0.018), timer, Sol.Finish.STEEL, 0.009)
	Geo.rounded_box(root, Vector3(0.181, 0.09, 0.013), timer + Vector3.BACK * 0.006, Sol.INK, 0.006)
	Geo.label(root, "1:15", timer + Vector3.BACK * 0.014, 0.054, "ffb35a")
	Sol.buttons(root, Vector3(0.255, -0.015, face))
	for i in 3:
		var lamp := Vector3(0.179 + i * 0.076, 0.046, face)
		Geo.drum(root, 0.01, 0.004, lamp, Sol.INK, AXIS, 16)
		Geo.drum(root, 0.007, 0.005, lamp + Vector3.BACK * 0.002, "ffa449" if i == 0 else "726654", AXIS, 16)

static func _door(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Sol.Finish.plate(root, size, Vector3.ZERO, Sol.Finish.CREAM, 0.014)
	# A recessed grip stays with the door. The two hinge plates sit behind
	# the wrench targets at the bottom of the sheet.
	var grip := Vector3(0, 0.221, face)
	Sol.Finish.plate(root, Vector3(0.47, 0.122, 0.023), grip, Sol.Finish.STEEL, 0.011)
	Geo.rounded_box(root, Vector3(0.421, 0.086, 0.013), grip + Vector3.BACK * 0.008, Sol.INK, 0.006)
	Sol.Finish.plate(root, Vector3(0.444, 0.039, 0.04), grip + Vector3(0, 0.036, 0.021), Sol.Finish.STEEL, 0.011)
	for x in [-1, 1]:
		Sol.Finish.plate(root, Vector3(0.115, 0.087, 0.012), Vector3(x * 0.36, -0.28, face - 0.005), Sol.Finish.IRON, 0.006)
	var vent := Vector3(0, -0.257, face)
	Sol.Finish.plate(root, Vector3(0.52, 0.069, 0.012), vent, Sol.Finish.IRON, 0.006)
	for i in 16:
		Geo.box(root, Vector3(0.017, 0.041, 0.004), vent + Vector3((i - 7.5) * 0.03, 0, 0.006), Geo.RUBBER, false, Vector3(0, 0, -18))
