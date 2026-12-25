extends RefCounted

const SHELL := "34332f"
const RED := "e8dfc7"
const CREAM := "e8dfc7"
const COOL := "90aeac"
const CHROME := "c8cbc2"
const PETROL := "214b52"
const BRASS := "e7ad55"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"freezer", "door":
			_door(root, size, spec.points, spec.key == "freezer")
		"rear":
			_radiator(root, size)
		"board":
			_controller(root, size)
		"compressor":
			_compressor(root, size)
		"shell":
			_liner(root)

static func _door(root: Node3D, size: Vector3, mounts: PackedVector2Array, freezer: bool) -> void:
	# Rolled enamel edges, dark gasket and a raised chrome pull.
	Geo.box(root, Vector3(size.x - 0.05, size.y - 0.03, 0.018), Vector3(0, 0, -0.044), Geo.RUBBER)
	Geo.box(root, Vector3(size.x - 0.088, size.y, 0.088), Vector3(0, 0, 0.009), RED)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.044, size.y, Vector3(0.51 * side, 0, 0.009), RED, Vector3.ZERO, 16)
	for joint: Vector2 in mounts:
		Geo.box(root, Vector3(0.211, 0.119, 0.018), Vector3(0.443, joint.y, 0.05), CHROME)
		Geo.drum(root, 0.025, 0.159, Vector3(0.539, joint.y, 0.052), Geo.STEEL)
		Geo.drum(root, 0.028, 0.089, Vector3(0.539, joint.y, 0.052), CHROME)
	var y := -0.079 if freezer else 0.242
	var span := 0.235 if freezer else 0.412
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.075, 0.061, 0.085), Vector3(-0.419, y + side * span * 0.42, 0.09), CHROME)
	Geo.drum(root, 0.035, span, Vector3(-0.419, y, 0.123), CHROME)
	Geo.drum(root, 0.036, span * 0.66, Vector3(-0.419, y, 0.123), CREAM)
	if freezer:
		Geo.box(root, Vector3(0.642, 0.142, 0.012), Vector3(-0.049, 0.067, 0.056), PETROL)
		Geo.box(root, Vector3(0.14, 0.13, 0.004), Vector3(0.022, 0.067, 0.065), CREAM)
		preload("res://scripts/salvage/appliance_art.gd")._sol_badge(root, Vector3(0.022, 0.067, 0.07))
		for i in 3:
			Geo.box(root, Vector3(0.014, 0.108, 0.006), Vector3(-0.287, 0.067, 0.064), CREAM,
				false, Vector3(0, 0, i * 60))
		Geo.box(root, Vector3(0.642, 0.015, 0.012), Vector3(-0.049, -0.032, 0.056), BRASS)
	else:
		# Faded service tag. All markings leave with the door.
		Geo.box(root, Vector3(0.28, 0.117, 0.006), Vector3(0.166, 0.272, 0.054), CREAM)
		Geo.label(root, "BAY   /   12", Vector3(0.166, 0.272, 0.06), 0.047, PETROL)
		for i in 3:
			Geo.box(root, Vector3(0.99, 0.016, 0.008), Vector3(0, -0.332 - 0.034 * i, 0.053), CREAM)

static func _liner(root: Node3D) -> void:
	# Rear service bay is open to -Z. Food compartments face +Z.
	Geo.box(root, Vector3(1.02, 1.65, 0.093), Vector3(0, 0.046, -0.2985), COOL)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.053, 1.65, 0.945), Vector3(side * 0.5335, 0.046, -0.1275), SHELL)
		Geo.box(root, Vector3(0.022, 1.65, 0.6), Vector3(side * 0.496, 0.046, 0.045), CREAM)
		Geo.box(root, Vector3(0.056, 1.55, 0.018), Vector3(side * 0.332, 0.046, -0.352), Geo.STEEL)
	Geo.box(root, Vector3(1.12, 0.049, 0.945), Vector3(0, 0.8955, -0.1275), RED)
	Geo.box(root, Vector3(1.12, 0.118, 0.945), Vector3(0, -0.836, -0.1275), SHELL)
	Geo.box(root, Vector3(1.018, 0.032, 0.872), Vector3(0, -0.904, -0.105), Geo.RUBBER)
	for i in 10:
		Geo.box(root, Vector3(0.032, 0.071, 0.011), Vector3((i - 4.5) * 0.067, -0.836, 0.346), Geo.RUBBER)
	# Shelves, freezer divider and crisper are fixed to the last shell.
	Geo.box(root, Vector3(0.97, 0.074, 0.596), Vector3(0, 0.312, 0.044), CREAM)
	for y: float in [-0.508, -0.239, 0.021, 0.577]:
		Geo.box(root, Vector3(0.968, 0.024, 0.54), Vector3(0, y, 0.032), COOL)
		Geo.box(root, Vector3(0.972, 0.041, 0.034), Vector3(0, y, 0.299), CREAM)
		for i in 8:
			Geo.box(root, Vector3(0.012, 0.008, 0.525), Vector3((i - 3.5) * 0.121, y + 0.014, 0.022), CHROME)
	Geo.box(root, Vector3(0.94, 0.228, 0.551), Vector3(0, -0.659, 0.039), CREAM)
	Geo.box(root, Vector3(0.39, 0.047, 0.021), Vector3(0, -0.606, 0.314), PETROL)
	for i in 5:
		Geo.box(root, Vector3(0.54, 0.031, 0.072), Vector3(0, 0.668 + i * 0.041, -0.218), CREAM)

static func _radiator(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.039, 1.374, 0.033), Vector3(side * 0.311, 0.081, 0.037), Geo.DARK)
	for i in 13:
		var y := -0.442 + i * 0.092
		Geo.drum(root, 0.017, 0.77, Vector3(0, y, 0.06), Geo.RUBBER, Vector3(0, 0, 90), 8)
		if i < 12:
			var x := 0.377 if i % 2 == 0 else -0.377
			Geo.drum(root, 0.018, 0.107, Vector3(x, y + 0.046, 0.06), Geo.RUBBER, Vector3.ZERO, 8)
	Geo.box(root, Vector3(0.615, 0.104, 0.011), Vector3(0, -0.703, 0.028), PETROL)
	Geo.label(root, "S E R V I C E", Vector3(0, -0.703, 0.037), 0.062, CREAM)

static func _controller(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, "16634b")
	for i in 8:
		Geo.box(root, Vector3(0.478, 0.006, 0.003), Vector3(0, (i - 3.5) * 0.036, 0.039), BRASS)
		Geo.box(root, Vector3(0.024, 0.017, 0.018), Vector3((i - 3.5) * 0.035, -0.171, 0.042), BRASS)
	Geo.box(root, Vector3(0.2, 0.179, 0.02), Vector3(0, 0, 0.05), Geo.RUBBER)
	Geo.label(root, "A12", Vector3(0, 0, 0.064), 0.048, CREAM)
	for i in 3:
		var y := 0.099 * (i - 1)
		Geo.drum(root, 0.04, 0.065, Vector3(-0.203, y, 0.071), PETROL, AXIS)
		Geo.drum(root, 0.032, 0.01, Vector3(-0.203, y, 0.106), CHROME, AXIS)
		Geo.box(root, Vector3(0.107, 0.059, 0.043), Vector3(0.21, y, 0.062), CREAM)

static func _compressor(root: Node3D, size: Vector3) -> void:
	Geo.box(root, Vector3(size.x, size.y, 0.04), Vector3(0, 0, -0.04), Geo.STEEL)
	Geo.box(root, Vector3(0.79, 0.136, 0.08), Vector3(0, -0.133, 0.02), Geo.DARK)
	Geo.drum(root, 0.182, 0.106, Vector3(0, 0.01, 0.031), Geo.RUBBER, AXIS, 20, 0.86)
	Geo.drum(root, 0.108, 0.03, Vector3(0, 0.01, 0.091), Geo.DARK, AXIS, 16)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.017, 0.184, Vector3(0.231 * side, 0.052, 0.02), BRASS, Vector3(0, 0, 90))
		Geo.drum(root, 0.017, 0.134, Vector3(0.317 * side, 0.111, 0.02), BRASS)
		Geo.box(root, Vector3(0.081, 0.052, 0.073), Vector3(0.317 * side, 0.168, 0.013), Geo.DARK)
