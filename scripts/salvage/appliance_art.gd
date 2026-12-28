extends RefCounted

const IVORY := "e8dfc7"
const Washer := preload("res://scripts/salvage/washer_art.gd")
const WasherChassis := preload("res://scripts/salvage/washer_chassis_art.gd")
const OCHRE := "b95621"
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const ALLOY := "b6b9ae"
const RED := "b0472c"
const INK := "172732"
const AMBER := "efa544"
const AXIS := Vector3(90, 0, 0)

# Every removable shell has its own local +Z service face. Only trim that
# should stay when all the covers are off belongs on the bottom frame.
static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	if spec.map_symbol == "washer":
		if spec.key == "base":
			WasherChassis.build(root, spec)
		else:
			Washer.build(root, spec)
		return
	if spec.map_symbol == "dryer":
		match spec.key:
			"base": _washer_frame(root, size, spec.cradle)
			"rear": _dryer_back(root, size)
			_: Sol.build(root, spec)
	else:
		match spec.key:
			"shell": _oven_frame(root, size)
			"door": _oven_door(root, size)
			"top": _oven_top(root, size)
	if spec.has("brackets"):
		preload("res://scripts/salvage/device_module_art.gd").brackets(root, spec)

# Base-local steel sections are shared by the rendered frame and its collider.
static func drum_cradle(center: Vector3, size: Vector3, floor_y: float) -> Array[AABB]:
	var sections: Array[AABB] = []
	var gauge := 0.036
	var span := size.x + 0.054
	var low := center.y - size.y * 0.5 - 0.042
	var high := center.y + size.y * 0.5 + 0.006
	var back := center.z - size.z * 0.5 - 0.038
	var front := center.z + size.z * 0.5 - 0.088
	var left := center.x - span * 0.5
	for z: float in [back, front]:
		for x: float in [left - gauge, left + span]:
			sections.append(AABB(Vector3(x, floor_y, z), Vector3(gauge, high + gauge - floor_y, gauge)))
		# The rear crossbar sits just forward of the heater service channel.
		sections.append(AABB(Vector3(left, high, z + gauge if z == back else z), Vector3(span, gauge, gauge)))
		# Raise the rear crossbar behind the drum to clear the motor.
		var bottom := low if z == front else low + 0.07
		sections.append(AABB(Vector3(left, bottom, z), Vector3(span, gauge, gauge)))
	for x: float in [left - gauge, left + span]:
		for y: float in [low, high]:
			sections.append(AABB(Vector3(x, y, back + gauge), Vector3(gauge, gauge, front - back - gauge)))
	return sections

# Place the cradle uprights between the front pump and the rear motor.
static func washer_drum_cradle(center: Vector3, size: Vector3, floor_y: float) -> Array[AABB]:
	var sections: Array[AABB] = []
	var gauge := 0.036
	var half_span := size.x * 0.5 + 0.027
	var low := floor_y + 0.019
	# Raise the upper tie above the standing approach to the drum bolts.
	var high := center.y + size.y * 0.5 + 0.066
	var back := center.z - 0.093
	var front := center.z + 0.364
	for z: float in [back, front]:
		for x: float in [-half_span - gauge, half_span]:
			sections.append(AABB(Vector3(x, floor_y, z), Vector3(gauge, high + gauge - floor_y, gauge)))
		for y: float in [low, high]:
			sections.append(AABB(Vector3(-half_span, y, z), Vector3(half_span * 2.0, gauge, gauge)))
	for x: float in [-half_span - gauge, half_span]:
		for y: float in [low, high]:
			sections.append(AABB(Vector3(x, y, back + gauge), Vector3(gauge, gauge, front - back - gauge)))
	return sections

static func _washer_frame(root: Node3D, size: Vector3, cradle: Array[AABB]) -> void:
	Sol.base(root, size)
	var half := size.y * 0.5
	var steel := Geo.group(root, Vector3.ZERO, "DrumCradle")
	for rail in cradle:
		var post := rail.size.y > rail.size.x and rail.size.y > rail.size.z
		Geo.box(steel, rail.size, rail.get_center(), Sol.Finish.STEEL if post else Sol.Finish.IRON)
		if post:
			var foot := rail.get_center()
			foot.y = half + 0.033
			Geo.box(steel, Vector3(0.052, 0.066, 0.052), foot, Sol.ORANGE)
			Geo.box(steel, Vector3(0.078, 0.012, 0.078), foot - Vector3.UP * 0.027, ALLOY)
	Geo.batch_static(steel)
	for side: int in [-1, 1]:
		# Folded steel uprights leave the service faces open. The frame
		# origin is 25 mm behind the centre of the appliance.
		var x := side * 0.444
		for z: float in [-0.427, 0.418]:
			Geo.box(root, Vector3(0.034, 0.905, 0.012), Vector3(x, half + 0.4525, z), Geo.STEEL)
			Geo.box(root, Vector3(0.012, 0.905, 0.034), Vector3(x + side * 0.011, half + 0.4525, z), ALLOY)
			Geo.box(root, Vector3(0.046, 0.086, 0.052), Vector3(x - side * 0.006, half + 0.043, z - signf(z) * 0.008), Sol.Finish.IRON)
		Geo.box(root, Vector3(0.034, 0.035, 0.812), Vector3(x, 0.915, -0.0045), Geo.STEEL)
	for z: float in [-0.427, 0.418]:
		Geo.box(root, Vector3(0.922, 0.035, 0.032), Vector3(0, 0.915 if z > 0 else 0.61, z), Sol.Finish.IRON)

static func _dryer_back(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Sol.Finish.plate(root, size, Vector3.ZERO, Sol.Finish.STEEL, 0.01)
	Geo.box(root, Vector3(0.715, 0.565, 0.009), Vector3(0, -0.068, face), Geo.STEEL)
	for j in 8:
		Geo.box(root, Vector3(0.5, 0.017, 0.007), Vector3(0, 0.108 - j * 0.05, face + 0.005), Geo.RUBBER)
	Geo.box(root, Vector3(0.32, 0.12, 0.01), Vector3(-0.19, 0.318, face), OCHRE)
	for i in 10:
		Geo.box(root, Vector3(0.015, 0.082, 0.006), Vector3(-0.325 + i * 0.03, 0.318, face + 0.005), INK)
	Geo.box(root, Vector3(0.329, 0.12, 0.006), Vector3(0.19, 0.318, face), IVORY)
	Geo.label(root, "SURF   /   D16", Vector3(0.19, 0.34, face + 0.005), 0.035, INK)
	for i in 16:
		var width := 0.005 if i % 3 else 0.011
		Geo.box(root, Vector3(width, 0.022, 0.004), Vector3(0.077 + i * 0.015, 0.294, face + 0.003), INK)

static func _sol_badge(root: Node3D, p: Vector3) -> void:
	Geo.label(root, "SOL", p + Vector3(0, -0.024, 0), 0.038, "34332f")
	Geo.drum(root, 0.018, 0.003, p + Vector3(0, 0.013, 0), "cf4f0c", AXIS, 16)
	for i in 5:
		var angle := (i - 2) * 35.0
		var point := p + Vector3(0, 0.038, 0).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.007, 0.012, 0.003), point, "cf4f0c", false, Vector3(0, 0, angle))

static func _selector(root: Node3D, p: Vector3, sol: bool = false) -> void:
	Geo.drum(root, 0.061, 0.009, p, INK, AXIS, 24)
	Geo.drum(root, 0.046, 0.021, p + Vector3.BACK * 0.012, "cf4f0c" if sol else IVORY, AXIS, 24, 0.9)
	Geo.box(root, Vector3(0.009, 0.03, 0.005), p + Vector3(0.01, 0.017, 0.023), RED, false, Vector3(0, 0, -30))
	for i in 9:
		var angle := 30.0 * (i - 4)
		var point := p + Vector3(0, 0.069, 0.002).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.005, 0.012, 0.003), point, IVORY, false, Vector3(0, 0, angle))

static func _oven_frame(root: Node3D, size: Vector3) -> void:
	# All dimensions here are measured from the plinth centre, 25 mm
	# above the floor. Leave the entire upper bay accessible from above.
	Geo.box(root, size, Vector3.ZERO, INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.02, 0.42, 0.45), Vector3(side * 0.487, 0.235, -0.02), IVORY)
		Geo.box(root, Vector3(0.029, 0.42, 0.026), Vector3(side * 0.482, 0.235, -0.23), Geo.STEEL)
		for i in 8:
			Geo.box(root, Vector3(0.004, 0.009, 0.247), Vector3(side * 0.497, 0.112 + i * 0.022, -0.033), INK)
	Geo.box(root, Vector3(0.958, 0.42, 0.018), Vector3(0, 0.235, -0.238), Geo.STEEL)
	for i in 14:
		Geo.box(root, Vector3(0.013, 0.172, 0.004), Vector3(-0.355 + i * 0.034, 0.256, -0.247), INK)
	Geo.box(root, Vector3(0.704, 0.225, 0.025), Vector3(-0.144, 0.3325, 0.19), IVORY)
	Geo.box(root, Vector3(0.704, 0.015, 0.025), Vector3(-0.144, 0.0325, 0.19), IVORY)
	Geo.box(root, Vector3(0.036, 0.18, 0.025), Vector3(-0.478, 0.13, 0.19), IVORY)
	Geo.box(root, Vector3(0.032, 0.18, 0.025), Vector3(0.192, 0.13, 0.19), IVORY)
	_oven_cavity(root)
	_oven_controls(root)

static func _oven_cavity(root: Node3D) -> void:
	# Rolled lip, lined sides and a shallow turntable, exposed when the
	# door is unbolted. The receiver above the cavity supports the boards.
	Geo.box(root, Vector3(0.66, 0.018, 0.39), Vector3(-0.142, 0.211, -0.005), ALLOY)
	Geo.box(root, Vector3(0.66, 0.014, 0.39), Vector3(-0.142, 0.032, -0.005), ALLOY)
	Geo.box(root, Vector3(0.66, 0.17, 0.016), Vector3(-0.142, 0.12, -0.19), Geo.EDGE)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.012, 0.17, 0.39), Vector3(-0.142 + side * 0.324, 0.12, -0.005), ALLOY)
	Geo.drum(root, 0.139, 0.011, Vector3(-0.142, 0.045, 0.011), Geo.STEEL, Vector3.ZERO, 28)
	Geo.drum(root, 0.151, 0.008, Vector3(-0.142, 0.054, 0.011), IVORY, Vector3.ZERO, 32)
	for i in 9:
		Geo.box(root, Vector3(0.009, 0.066, 0.005), Vector3(-0.222 + i * 0.02, 0.13, -0.182), INK)

static func _oven_controls(root: Node3D) -> void:
	Geo.box(root, Vector3(0.288, 0.42, 0.044), Vector3(0.352, 0.235, 0.201), RED)
	Geo.box(root, Vector3(0.23, 0.102, 0.01), Vector3(0.352, 0.37, 0.223), INK)
	Geo.label(root, "12:00", Vector3(0.352, 0.37, 0.23), 0.055, "9ed9b3")
	for i in 6:
		var point := Vector3(0.275 + (i % 3) * 0.077, 0.28 - floori(i / 3.0) * 0.046, 0.226)
		Geo.box(root, Vector3(0.061, 0.031, 0.014), point, AMBER if i == 5 else IVORY)
	_selector(root, Vector3(0.352, 0.121, 0.223))

static func _oven_door(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Geo.box(root, size, Vector3.ZERO, INK)
	Geo.box(root, Vector3(0.494, 0.256, 0.004), Vector3(-0.008, -0.019, face), Geo.EDGE)
	Geo.box(root, Vector3(0.472, 0.234, 0.004), Vector3(-0.008, -0.019, face + 0.002), "133547")
	for i in 12:
		Geo.box(root, Vector3(0.438, 0.004, 0.002), Vector3(-0.008, i * 0.017 - 0.112, face + 0.004), INK)
	var badge := Geo.group(root, Vector3(-0.01, -0.162, face + 0.009), "SolBadge")
	badge.scale = Vector3(0.38, 0.38, 1)
	Geo.box(badge, Vector3(0.14, 0.12, 0.006), Vector3.ZERO, IVORY)
	_sol_badge(badge, Vector3(0, 0, 0.005))
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.043, 0.076, 0.006), Vector3(-0.302, side * 0.115, face - 0.002), Geo.STEEL)
		Geo.box(root, Vector3(0.04, 0.024, 0.028), Vector3(0.292, side * 0.118, face - 0.011), ALLOY)
	Geo.box(root, Vector3(0.039, 0.262, 0.016), Vector3(0.292, 0, face - 0.002), IVORY)

static func _oven_top(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Geo.box(root, size, Vector3.ZERO, IVORY)
	for i in 15:
		var x := 0.044 * (i - 7)
		Geo.box(root, Vector3(0.018, 0.161, 0.003), Vector3(x, 0.073, face), INK)
		Geo.box(root, Vector3(0.01, 0.165, 0.005), Vector3(x - 0.009, 0.073, face + 0.001), IVORY)
	Geo.box(root, Vector3(0.34, 0.084, 0.004), Vector3(0, -0.119, face), INK)
	Geo.label(root, "SERVICE", Vector3(0, -0.119, face + 0.003), 0.049, IVORY)
	for side: int in [-1, 1]:
		for i in 3:
			Geo.box(root, Vector3(0.017, 0.05, 0.003), Vector3(side * (0.214 + i * 0.049), -0.119, face),
				AMBER, false, Vector3(0, 0, -25 * side))
