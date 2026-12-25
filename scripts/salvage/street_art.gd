extends RefCounted

const INK := "213741"
const TEAL := "2b666b"
const IVORY := "f3e7c7"
const YELLOW := "e2a537"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"lamp":
			_lamp(root)
		"cover":
			_cover(root, spec.size)
		"board":
			_driver(root, spec.size)
		"face":
			_sign(root, spec.size, spec.object_id == "sign_01")
		"post":
			_post(root, spec.size, spec.map_symbol == "streetlight")

static func _post(root: Node3D, size: Vector3, light: bool) -> void:
	var foot := -size.y * 0.5
	var toe := 0.32 if light else 0.29
	var width := 0.235 if light else 0.148
	Geo.box(root, Vector3(size.x, toe, size.z), Vector3(0, foot + toe * 0.5, 0), INK)
	Geo.box(root, Vector3(size.x, 0.045, size.z), Vector3(0, foot + 0.026, 0), Geo.EDGE)
	Geo.box(root, Vector3(width, size.y - toe, width), Vector3(0, toe * 0.5, 0), Geo.STEEL)
	Geo.box(root, Vector3(width + 0.04, 0.064, width + 0.04), Vector3(0, -foot - 0.032, 0), INK)
	for i in 3:
		Geo.box(root, Vector3(width + 0.013, 0.082, width + 0.013), Vector3(0, foot + 0.42 + i * 0.16, 0), YELLOW)
	if not light:
		# Two channels run behind the sign plate's four outer screws.
		for height: float in [1.775, 2.505]:
			Geo.box(root, Vector3(1.51, 0.125, 0.084), Vector3(0, foot + height, 0.108), Geo.STEEL)
		return
	Geo.box(root, Vector3(0.35, 0.7, 0.31), Vector3(0, foot + 2.835, 0.045), TEAL)
	# Recess the board behind a rim that stays attached to the empty post.
	Geo.box(root, Vector3(0.72, 0.52, 0.32), Vector3(0, foot + 1.23, 0.04), TEAL)
	Geo.box(root, Vector3(0.64, 0.44, 0.006), Vector3(0, foot + 1.23, 0.2), INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.04, 0.52, 0.204), Vector3(side * 0.34, foot + 1.23, 0.301), TEAL)
		Geo.box(root, Vector3(0.64, 0.04, 0.204), Vector3(0, foot + 1.23 + side * 0.24, 0.301), TEAL)

static func _lamp(root: Node3D) -> void:
	# The arch, head and lens lift together from the two lower anchor bolts.
	var axis := -0.905
	Geo.box(root, Vector3(0.34, 0.66, 0.5), Vector3(axis, -0.4, 0), TEAL)
	Geo.box(root, Vector3(0.24, 0.6, 0.02), Vector3(axis, -0.4, 0.239), INK)
	Geo.box(root, Vector3(0.19, 0.31, 0.19), Vector3(axis, 0.055, 0), TEAL)
	Geo.box(root, Vector3(0.25, 0.075, 0.25), Vector3(axis, -0.036, 0), YELLOW)
	Geo.box(root, Vector3(0.84, 0.18, 0.18), Vector3(-0.57, 0.32, 0), TEAL, false, Vector3(0, 0, 28))
	Geo.box(root, Vector3(0.62, 0.18, 0.18), Vector3(0.05, 0.509, 0), TEAL)
	Geo.box(root, Vector3(0.109, 0.22, 0.22), Vector3(0.107, 0.509, 0), YELLOW)
	Geo.box(root, Vector3(0.91, 0.157, 0.449), Vector3(0.63, 0.493, 0), Geo.STEEL)
	Geo.box(root, Vector3(0.76, 0.092, 0.351), Vector3(0.61, 0.604, 0), TEAL)
	Geo.box(root, Vector3(0.948, 0.047, 0.496), Vector3(0.63, 0.419, 0), INK)
	for i in 5:
		Geo.box(root, Vector3(0.038, 0.112, 0.359), Vector3(0.316 + i * 0.14, 0.609, 0), INK)
	var lens := Geo.box(root, Vector3(0.81, 0.08, 0.384), Vector3(0.63, 0.36, 0), "ffd899")
	lens.name = "Lens"
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("ffe6ba")
	glass.emission_enabled = true
	glass.emission = Color("ffbe6a")
	glass.emission_energy_multiplier = 0.85
	lens.material_override = glass
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.026, 0.103, 0.4), Vector3(0.63 + side * 0.26, 0.363, 0), INK)

static func switch_off(root: Node3D) -> void:
	var glass := root.get_node("Lens").material_override as StandardMaterial3D
	glass.emission_enabled = false
	glass.albedo_color = Color("657477")

static func _cover(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, TEAL)
	Geo.box(root, Vector3(0.316, 0.29, 0.015), Vector3(0, 0, 0.03), INK)
	Geo.box(root, Vector3(0.254, 0.205, 0.013), Vector3(0, 0.018, 0.04), YELLOW)
	Geo.box(root, Vector3(0.096, 0.024, 0.009), Vector3(0, 0.018, 0.048), INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.11, 0.024, 0.009), Vector3(-0.009 * side, 0.018 + side * 0.037, 0.048),
				INK, false, Vector3(0, 0, 45))
		for i in 3:
			Geo.box(root, Vector3(0.072, 0.016, 0.02), Vector3(side * 0.252, (i - 1) * 0.04, 0.032), INK)

static func _driver(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, "136c50")
	Geo.box(root, Vector3(0.199, 0.151, 0.05), Vector3(0, 0, 0.064), INK)
	for i in 6:
		var x := (i - 2.5) * 0.054
		Geo.box(root, Vector3(0.031, 0.043, 0.01), Vector3(x, -0.161, 0.041), YELLOW)
		Geo.box(root, Vector3(0.024, 0.213, 0.009), Vector3(x, -0.032, 0.041), YELLOW)
		Geo.drum(root, 0.022, 0.052, Vector3(x, 0.114, 0.066), Geo.EDGE, AXIS, 8)
	Geo.label(root, "LED", Vector3(0, 0, 0.092), 0.071, IVORY)

static func _sign(root: Node3D, size: Vector3, parking: bool) -> void:
	Geo.box(root, size, Vector3.ZERO, Geo.STEEL)
	Geo.box(root, Vector3(1.547, 0.907, 0.01), Vector3(0, 0, 0.033), IVORY)
	Geo.box(root, Vector3(1.497, 0.857, 0.01), Vector3(0, 0, 0.036), "145879" if parking else "a83926")
	var arrow := Vector3(0.276, 0, 0.048)
	var angle := 0.0
	if parking:
		Geo.label(root, "P", Vector3(-0.299, 0, 0.047), 0.81, IVORY)
	else:
		Geo.label(root, "EXIT", Vector3(-0.223, 0.122, 0.047), 0.33, IVORY)
		Geo.label(root, "0 1", Vector3(-0.223, -0.181, 0.047), 0.241, IVORY)
		angle = 90
		arrow.x = 0.37
	Geo.box(root, Vector3(0.478, 0.087, 0.012), arrow, IVORY, false, Vector3(0, 0, angle))
	for side: int in [-1, 1]:
		var tip := Vector3(0.14, side * 0.096, 0).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.315, 0.087, 0.013), arrow + tip, IVORY, false, Vector3(0, 0, angle - side * 45))
