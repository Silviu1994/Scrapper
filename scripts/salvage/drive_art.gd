extends RefCounted

const BLUE := "277698"
const CAST := "164960"
const TEAL := "246962"
const INK := "172f36"
const BRASS := "db923b"
const GOLD := "ffca67"
const CREAM := "ebdbb5"
const AXIAL := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"cover":
			Geo.drum(root, 0.495, size.z, Vector3.ZERO, BLUE, AXIAL, 40)
			Geo.drum(root, 0.314, 0.085, Vector3(0, 0, 0.077), CAST, AXIAL, 32, 0.78)
			Geo.drum(root, 0.154, 0.09, Vector3(0, 0, 0.148), BLUE, AXIAL, 24)
			_flange(root, Vector3(0, 0, 0.187))
			for i in 4:
				var angle := i * 90.0
				var p := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(angle)) * 0.372
				Geo.box(root, Vector3(0.188, 0.04, 0.036), p + Vector3.BACK * 0.051, CAST, false, Vector3(0, 0, angle))
		"impeller":
			Geo.drum(root, 0.398, 0.032, Vector3(0, 0, -0.053), BRASS, AXIAL, 36)
			for i in 8:
				var angle := i * 45.0
				var radial := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(angle))
				Geo.box(root, Vector3(0.292, 0.045, 0.097), radial * 0.236, GOLD, false, Vector3(0, 0, angle + 26))
			Geo.drum(root, 0.124, 0.138, Vector3.ZERO, INK, AXIAL, 24)
		"housing":
			_housing(root)
		"drive":
			_pump_drive(root, size)
		"shroud":
			_shroud(root, size)
		"motor":
			_motor(root)
		"base":
			_bed(root, size, "FLOW   /   80" if spec.map_symbol == "pump" else "M   /   12")

static func _flange(root: Node3D, pos: Vector3) -> void:
	Geo.drum(root, 0.204, 0.065, pos, Geo.EDGE, AXIAL, 32)
	Geo.drum(root, 0.127, 0.012, pos + Vector3.BACK * 0.035, INK, AXIAL, 24)
	for i in 8:
		var radial := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 8)
		Geo.drum(root, 0.017, 0.009, pos + radial * 0.165 + Vector3.BACK * 0.032, Geo.RUBBER, AXIAL, 8)

static func _housing(root: Node3D) -> void:
	Geo.drum(root, 0.51, 0.282, Vector3.ZERO, BLUE, AXIAL, 36)
	Geo.drum(root, 0.42, 0.014, Vector3(0, 0, 0.137), CAST, AXIAL, 36)
	# The annular rim runs up to the cover, leaving a recess for the impeller.
	var rim := TorusMesh.new()
	rim.inner_radius = 0.416
	rim.outer_radius = 0.515
	rim.rings = 36
	rim.ring_segments = 10
	var lip := Geo.mesh_node(root, rim, Vector3(0, 0, 0.25), BLUE, AXIAL, false)
	lip.scale.y = 2.45
	Geo.drum(root, 0.107, 0.094, Vector3(0, 0, 0.18), Geo.STEEL, AXIAL, 20)
	Geo.box(root, Vector3(1.25, 0.23, 0.282), Vector3(0, -0.46, 0), CAST)
	Geo.drum(root, 0.13, 0.6, Vector3(0.335, 0.51, 0), BLUE, Vector3.ZERO, 24)
	Geo.drum(root, 0.202, 0.059, Vector3(0.335, 0.813, 0), Geo.EDGE, Vector3.ZERO, 24)
	Geo.drum(root, 0.097, 0.016, Vector3(0.335, 0.842, 0), INK, Vector3.ZERO, 24)

static func _pump_drive(root: Node3D, size: Vector3) -> void:
	Geo.drum(root, 0.338, size.z, Vector3.ZERO, CAST, AXIAL, 24)
	for i in 10:
		Geo.drum(root, 0.383, 0.028, Vector3(0, 0, -0.32 + i * 0.063), BLUE, AXIAL, 24)
	Geo.drum(root, 0.183, 0.074, Vector3(0, 0, 0.399), Geo.STEEL, AXIAL, 20)
	Geo.drum(root, 0.075, 0.122, Vector3(0, 0, 0.49), BRASS, AXIAL, 16)
	Geo.box(root, Vector3(0.44, 0.182, 0.384), Vector3(0, 0.387, -0.069), BLUE)
	Geo.box(root, Vector3(0.46, 0.041, 0.405), Vector3(0, 0.483, -0.069), CAST)
	Geo.box(root, Vector3(0.62, 0.217, 0.711), Vector3(0, -0.393, 0), CAST)
	Geo.box(root, Vector3(size.x, 0.188, size.z), Vector3(0, -0.481, 0), BLUE)

static func _shroud(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, "cd6829")
	Geo.box(root, Vector3(1.55, 0.068, 0.93), Vector3(0, 0.46, -0.497), "cd6829")
	for side: int in [-1, 1]:
		# Return flanges bridge the gap to the motor's mounting uprights.
		Geo.box(root, Vector3(0.18, 0.89, 0.108), Vector3(side * 0.65, 0, -0.087), CAST)
		Geo.box(root, Vector3(0.53, 0.601, 0.022), Vector3(side * 0.351, 0, 0.04), INK)
		for i in 7:
			Geo.box(root, Vector3(0.515, 0.054, 0.042), Vector3(side * 0.351, i * 0.08 - 0.23, 0.061),
				"e48438", false, Vector3(-23, 0, 0))
	Geo.box(root, Vector3(0.65, 0.108, 0.025), Vector3(0, 0.394, 0.038), INK)
	Geo.label(root, "DRIVE   /   12", Vector3(0, 0.394, 0.055), 0.079, CREAM)
	for i in 9:
		Geo.box(root, Vector3(0.065, 0.091, 0.01), Vector3((i - 4) * 0.114, -0.396, 0.039), INK, false, Vector3(0, 0, -28))

static func _motor(root: Node3D) -> void:
	Geo.drum(root, 0.329, 1.216, Vector3.ZERO, TEAL, CROSS, 32)
	for i in 13:
		Geo.drum(root, 0.366, 0.024, Vector3((i - 6) * 0.071, 0, 0), TEAL, CROSS, 32)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.35, 0.135, Vector3(side * 0.552, 0, 0), INK, CROSS, 32)
		Geo.drum(root, 0.163, 0.083, Vector3(side * 0.658, 0, 0), Geo.EDGE, CROSS, 16)
		Geo.box(root, Vector3(0.171, 0.919, 0.75), Vector3(side * 0.56, -0.06, 0.005), TEAL)
	Geo.drum(root, 0.082, 0.16, Vector3(0.757, 0, 0), BRASS, CROSS)
	Geo.box(root, Vector3(0.409, 0.204, 0.148), Vector3(0, 0, 0.317), INK)
	Geo.label(root, "M 12", Vector3(0, 0, 0.396), 0.122, CREAM)

static func _bed(root: Node3D, size: Vector3, title: String) -> void:
	Geo.box(root, size, Vector3.ZERO, INK)
	Geo.box(root, Vector3(size.x, 0.029, size.z + 0.012), Vector3(0, size.y / 2 - 0.016, 0), BRASS)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.127, 0.071, 0.025), Vector3(side * 0.361, -0.025, size.z / 2), Geo.RUBBER)
	Geo.label(root, title, Vector3(0, 0, size.z / 2 + 0.005), 0.09, CREAM)
