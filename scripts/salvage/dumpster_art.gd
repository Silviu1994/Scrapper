extends RefCounted

# All trim stays with its own detachable shell. The recipe supplies the
# collision slabs, mounting holes and fasteners, including the caster deck.
const GREEN := "36795a"
const RIM := "24513f"
const EDGE := "54906d"
const LID := "29373b"
const RIB := "415156"
const YELLOW := "edbb50"
const ORANGE := "dd652f"
const IVORY := "eadbb6"
const AXLE := Vector3(0, 0, 90)

static func build(shell: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"lid_l", "lid_r":
			_lid(shell, size, spec.points)
		"front", "rear", "left", "right":
			_panel(shell, size)
			if spec.key in ["front", "rear"]:
				_long_face(shell, spec.key == "front")
			else:
				_fork_pocket(shell)
		"base":
			_base(shell, size)

# The lids and deck have +Z up and +Y towards the back of the bin.
static func _lid(shell: Node3D, size: Vector3, mounts: PackedVector2Array) -> void:
	Geo.box(shell, size, Vector3.ZERO, LID)
	for i in 7:
		var x := (i - 3) * 0.145
		Geo.box(shell, Vector3(0.068, 0.85, 0.041), Vector3(x, -0.02, 0.048), RIB)
		Geo.box(shell, Vector3(0.045, 0.85, 0.014), Vector3(x, -0.02, -0.04), Geo.RUBBER)
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(0.028, 1.31, 0.035), Vector3(side * 0.502, 0, 0.04), RIB)
		Geo.box(shell, Vector3(0.048, 0.118, 0.035), Vector3(side * 0.176, -0.556, 0.05), RIB)
	Geo.box(shell, Vector3(0.32, 0.088, 0.011), Vector3(0, -0.55, 0.038), Geo.RUBBER)
	Geo.box(shell, Vector3(0.393, 0.045, 0.032), Vector3(0, -0.601, 0.065), ORANGE)
	Geo.drum(shell, 0.025, 0.959, Vector3(0, 0.657, 0.019), Geo.STEEL, AXLE)
	for mount: Vector2 in mounts:
		Geo.box(shell, Vector3(0.14, 0.221, 0.016), Vector3(mount.x, mount.y + 0.045, 0.035), Geo.STEEL)
		Geo.drum(shell, 0.047, 0.145, Vector3(mount.x, 0.657, 0.019), RIB, AXLE)

static func _panel(shell: Node3D, size: Vector3) -> void:
	Geo.box(shell, size, Vector3.ZERO, GREEN)
	# Rolled rim and underside flange clear the four corner screws.
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(size.x, 0.042, 0.14), Vector3(0, side * 0.439, 0.009), RIM)
		Geo.box(shell, Vector3(size.x, 0.015, 0.012), Vector3(0, side * 0.448, 0.08), EDGE)
		Geo.box(shell, Vector3(0.029, 0.834, 0.046), Vector3(side * (size.x / 2 - 0.015), 0, 0.038), RIM)
	# Interior reinforcement is visible once either lid is gone.
	for i in 4:
		Geo.box(shell, Vector3(0.048, 0.834, 0.035), Vector3(size.x * (i - 1.5) * 0.21, 0, -0.04), RIM)

static func _long_face(shell: Node3D, front: bool) -> void:
	for side: int in [-1, 1]:
		for i in 2:
			var x := side * (0.413 + i * 0.34)
			Geo.box(shell, Vector3(0.074, 0.82, 0.045), Vector3(x, 0.0, 0.048),
				GREEN, false, Vector3(0, 0, -8 * side))
		# Opposed chevrons on the reflector strips.
		Geo.box(shell, Vector3(0.57, 0.117, 0.012), Vector3(0.699 * side, 0.229, 0.076), IVORY)
		for i in 5:
			Geo.box(shell, Vector3(0.052, 0.111, 0.004), Vector3((0.477 + i * 0.111) * side, 0.229, 0.084),
				ORANGE, false, Vector3(0, 0, -27 * side))
	if front:
		# Broken bars leave the green bridges of a reusable number stencil.
		for side: int in [-1, 1]:
			Geo.box(shell, Vector3(0.054, 0.204, 0.005), Vector3(-0.141 + side * 0.088, 0.055, 0.039), YELLOW)
			Geo.box(shell, Vector3(0.138, 0.047, 0.005), Vector3(-0.141, 0.055 + side * 0.135, 0.039), YELLOW)
		Geo.box(shell, Vector3(0.21, 0.047, 0.005), Vector3(0.132, 0.19, 0.039), YELLOW)
		Geo.box(shell, Vector3(0.055, 0.264, 0.005), Vector3(0.139, 0.025, 0.039), YELLOW,
			false, Vector3(0, 0, -24))
		Geo.label(shell, "Y A R D    W A S T E", Vector3(0, -0.204, 0.042), 0.059, IVORY)
	else:
		Geo.box(shell, Vector3(0.55, 0.18, 0.011), Vector3(0, 0.04, 0.04), RIM)
		Geo.label(shell, "1 2 0 0   L", Vector3(0, 0.04, 0.048), 0.087, IVORY)

static func _fork_pocket(shell: Node3D) -> void:
	# Open-ended channel, seen end-on when approaching the front.
	Geo.box(shell, Vector3(1.09, 0.234, 0.02), Vector3(0, 0.048, 0.041), Geo.DARK)
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(1.09, 0.031, 0.135), Vector3(0, 0.048 + side * 0.102, 0.099), RIM)
		Geo.box(shell, Vector3(0.075, 0.29, 0.026), Vector3(0.336 * side, -0.261, 0.044), RIM)
		Geo.box(shell, Vector3(0.065, 0.234, 0.011), Vector3(0.494 * side, 0.048, 0.172), YELLOW)
	Geo.box(shell, Vector3(1.09, 0.234, 0.027), Vector3(0, 0.048, 0.155), EDGE)
	Geo.label(shell, "L I F T", Vector3(0, 0.048, 0.171), 0.089, IVORY)

static func _base(shell: Node3D, size: Vector3) -> void:
	Geo.box(shell, Vector3(size.x, size.y, 0.078), Vector3(0, 0, 0.091), RIM)
	for i in 8:
		Geo.box(shell, Vector3(0.044, 1.113, 0.018), Vector3((i - 3.5) * 0.18, 0, 0.132), GREEN)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var center := Vector3(side * 0.884, end * 0.516, -0.035)
			Geo.drum(shell, 0.095, 0.084, center, Geo.RUBBER, AXLE, 16)
			Geo.drum(shell, 0.061, 0.098, center, Geo.EDGE, AXLE)
			Geo.box(shell, Vector3(0.153, 0.152, 0.034), center + Vector3.UP * 0.014 + Vector3.BACK * 0.088, Geo.STEEL)
			Geo.box(shell, Vector3(0.022, 0.068, 0.113), center + Vector3(side * 0.062, 0.009, 0.029),
				Geo.STEEL, false, Vector3(-14, 0, 0))
			Geo.drum(shell, 0.024, 0.163, center, Geo.EDGE, AXLE, 6)
