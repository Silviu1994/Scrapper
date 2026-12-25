extends RefCounted

# Local +Z is the service face of each piece. Trim lives on its own shell,
# so a loose pallet takes all its paint, labels and fittings with it.
const IVORY := "e8dfc7"
const TEAL := "246361"
const GLASS := "193645"
const ALLOY := "b6b9ae"
const AXIS := Vector3(90, 0, 0)

static func build(shell: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	match spec.key:
		"front":
			preload("res://scripts/salvage/porthole_panel.gd").build(shell, spec, IVORY)
			for i in 9:
				Geo.box(shell, Vector3(0.018, 0.069, 0.013), Vector3(-0.49 + 0.032 * i, -0.371, face), TEAL, false, Vector3(0, 0, -20))
			Geo.box(shell, Vector3(0.193, 0.095, 0.014), Vector3(0.43, -0.348, face), TEAL)
			Geo.label(shell, "16  kg", Vector3(0.43, -0.348, face + 0.01), 0.046, IVORY)
		"door":
			_door(shell)
		"console":
			_console(shell, size, face)
		"left", "right":
			Geo.box(shell, size, Vector3.ZERO, IVORY)
			Geo.box(shell, Vector3(size.x, 0.23, 0.015), Vector3(0, 0.202, face), TEAL)
			Geo.box(shell, Vector3(size.x, 0.027, 0.015), Vector3(0, 0.045, face), Geo.ORANGE)
			Geo.label(shell, "S U R F    /    16", Vector3(0, 0.202, face + 0.012), 0.095, IVORY)
			for i in 5:
				Geo.box(shell, Vector3(0.718, 0.029, 0.023), Vector3(0, -0.12 - 0.071 * i, face), Geo.STEEL, false, Vector3(33, 0, 0))
				Geo.box(shell, Vector3(0.747, 0.031, 0.036), Vector3(0, -0.095 - 0.071 * i, face), IVORY, false, Vector3(33, 0, 0))
		"top":
			Geo.box(shell, size, Vector3.ZERO, TEAL)
			Geo.box(shell, Vector3(1.195, 1, 0.015), Vector3(0, 0, face), IVORY)
			for i in 4:
				Geo.box(shell, Vector3(0.766, 0.03, 0.018), Vector3(0, -0.24 + i * 0.16, face + 0.007), IVORY)
		"rear":
			_rear(shell, size, face)
		"board":
			_board(shell, size, face)
		"drum":
			_drum(shell, face)
		"motor", "pump":
			_pump_or_motor(shell, size, face, spec.key == "motor")
		"weight":
			Geo.box(shell, size, Vector3.ZERO, Geo.EDGE)
			for side: int in [-1, 1]:
				Geo.box(shell, Vector3(0.051, size.y + 0.02, size.z + 0.02), Vector3(side * 0.296, 0, 0), Geo.STEEL)
			Geo.box(shell, Vector3(0.455, 0.12, 0.01), Vector3(0, 0, face), Geo.DARK)
			Geo.label(shell, "BALLAST", Vector3(0, 0, face + 0.008), 0.069, Geo.PAINT)
		"brace":
			Geo.box(shell, size, Vector3.ZERO, TEAL)
			Geo.box(shell, Vector3(0.62, 0.05, 0.018), Vector3(0, 0, face), Geo.STEEL)
		"frame_l", "frame_r":
			_frame(shell, size, face)
		"base":
			Geo.box(shell, Vector3(size.x, 0.103, size.z), Vector3(0, 0.024, 0), TEAL)
			Geo.box(shell, Vector3(size.x - 0.062, 0.047, size.z - 0.04), Vector3(0, -0.051, 0), Geo.RUBBER)
			for i in 12:
				Geo.box(shell, Vector3(0.04, 0.042, 0.014), Vector3(0.068 * (i - 5.5), 0.02, face), Geo.RUBBER)

static func _door(shell: Node3D) -> void:
	# Raised metal lip, rubber gasket and a dark convex window with a
	# pair of broken reflections running around its curved upper edge.
	Geo.drum(shell, 0.42, 0.09, Vector3(0, 0, -0.025), TEAL, AXIS, 36)
	Geo.drum(shell, 0.397, 0.052, Vector3(0, 0, 0.021), ALLOY, AXIS, 36, 0.94)
	Geo.drum(shell, 0.347, 0.018, Vector3(0, 0, 0.045), Geo.RUBBER, AXIS, 36)
	Geo.drum(shell, 0.313, 0.021, Vector3(0, 0, 0.057), GLASS, AXIS, 36, 0.85)
	for i: int in [-6, -5, -4, -3, -2, 1, 2]:
		var angle := i * 10.0
		var point := Vector3(0, 0.25, 0.069).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(shell, Vector3(0.045, 0.018, 0.004), point, "8bb7bc", false, Vector3(0, 0, angle))
	Geo.box(shell, Vector3(0.153, 0.408, 0.128), Vector3(-0.461, 0, 0.006), Geo.STEEL)
	Geo.drum(shell, 0.051, 0.372, Vector3(-0.39, 0, 0.018), ALLOY)
	Geo.box(shell, Vector3(0.135, 0.29, 0.11), Vector3(0.412, 0, 0.001), Geo.RUBBER)
	Geo.box(shell, Vector3(0.065, 0.215, 0.065), Vector3(0.433, 0, 0.054), Geo.ORANGE)

static func _console(shell: Node3D, size: Vector3, face: float) -> void:
	Geo.box(shell, size, Vector3.ZERO, TEAL)
	# Detergent drawer with inset grip, selector dial and dark timer.
	Geo.box(shell, Vector3(0.34, 0.17, 0.03), Vector3(-0.398, 0, face), IVORY)
	Geo.box(shell, Vector3(0.209, 0.035, 0.008), Vector3(-0.398, -0.045, face + 0.015), Geo.STEEL)
	Geo.label(shell, "S U R F", Vector3(-0.398, 0.028, face + 0.018), 0.059, TEAL)
	Geo.drum(shell, 0.094, 0.021, Vector3(-0.082, 0, face), Geo.DARK, AXIS, 24)
	Geo.drum(shell, 0.072, 0.051, Vector3(-0.082, 0, face + 0.024), IVORY, AXIS, 20, 0.89)
	Geo.box(shell, Vector3(0.014, 0.052, 0.01), Vector3(-0.066, 0.028, face + 0.049), Geo.ORANGE, false, Vector3(0, 0, -30))
	Geo.box(shell, Vector3(0.29, 0.137, 0.022), Vector3(0.203, 0, face), Geo.RUBBER)
	Geo.box(shell, Vector3(0.258, 0.103, 0.024), Vector3(0.203, 0, face), GLASS)
	Geo.label(shell, "88:88", Vector3(0.203, 0, face + 0.014), 0.072, "6d9691")
	for i in 3:
		Geo.box(shell, Vector3(0.042, 0.055, 0.027), Vector3(0.405 + i * 0.063, 0, face), Geo.ORANGE if i == 2 else IVORY)

static func _rear(shell: Node3D, size: Vector3, face: float) -> void:
	Geo.box(shell, size, Vector3.ZERO, Geo.EDGE)
	Geo.box(shell, Vector3(1.103, 0.73, 0.025), Vector3(0, -0.083, face), Geo.STEEL)
	for j in 7:
		Geo.box(shell, Vector3(0.735, 0.028, 0.013), Vector3(0, 0.147 - j * 0.079, face + 0.014), Geo.RUBBER)
	for i in 2:
		var p := Vector3(-0.42 + i * 0.176, 0.412, face)
		Geo.drum(shell, 0.073, 0.066, p, TEAL if i == 0 else "b65331", AXIS, 8)
		Geo.drum(shell, 0.046, 0.094, p, Geo.RUBBER, AXIS)
	Geo.box(shell, Vector3(0.45, 0.156, 0.011), Vector3(0.283, 0.412, face), IVORY)
	Geo.label(shell, "SURF   /   16", Vector3(0.283, 0.429, face + 0.009), 0.048, Geo.DARK)
	for i in 16:
		Geo.box(shell, Vector3(0.007 if i % 3 else 0.015, 0.03, 0.007), Vector3(0.14 + i * 0.019, 0.374, face + 0.006), Geo.DARK)

static func _board(shell: Node3D, size: Vector3, face: float) -> void:
	Geo.box(shell, size, Vector3.ZERO, "126d50")
	# Gold traces, edge connector and a socketed controller.
	const GOLD := "d9af58"
	for side: int in [-1, 1]:
		for i in 5:
			Geo.box(shell, Vector3(0.204, 0.005, 0.006), Vector3(0.188 * side, 0.024 * (i - 2), face), GOLD)
			Geo.box(shell, Vector3(0.01, 0.022, 0.01), Vector3(0.02 * (i - 2), 0.066 * side, face + 0.009), ALLOY)
		Geo.box(shell, Vector3(0.046, 0.139, 0.013), Vector3(side * 0.232, 0, face + 0.004), Geo.DARK)
	for i in 13:
		Geo.box(shell, Vector3(0.015, 0.023, 0.006), Vector3(0.027 * (i - 6), -0.095, face), GOLD)
	Geo.box(shell, Vector3(0.188, 0.115, 0.031), Vector3(0, 0, face + 0.008), Geo.RUBBER)
	Geo.label(shell, "SRF-16", Vector3(0, 0, face + 0.026), 0.034, ALLOY)
	for i in 4:
		Geo.box(shell, Vector3(0.026, 0.032, 0.039), Vector3(0.31, 0.042 * (i - 1.5), face), IVORY)

static func _drum(shell: Node3D, face: float) -> void:
	Geo.drum(shell, 0.312, face * 2.0, Vector3.ZERO, Geo.EDGE, AXIS, 32)
	for i in 4:
		Geo.drum(shell, 0.336, 0.036, Vector3(0, 0, (i - 1.5) * 0.258), ALLOY, AXIS, 32)
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(0.178, 0.164, face * 2.0), Vector3(0.391 * side, 0, 0), Geo.STEEL)
		Geo.drum(shell, 0.271, 0.019, Vector3(0, 0, face * side), Geo.STEEL, AXIS, 32)
		Geo.drum(shell, 0.126, 0.045, Vector3(0, 0, face * side), Geo.DARK, AXIS, 24)
		Geo.drum(shell, 0.078, 0.06, Vector3(0, 0, face * side), ALLOY, AXIS, 12)
	# Pressed drain slots around the drum.
	for i in 18:
		var angle := i * 20.0
		var point := Vector3(0, 0.204, face + 0.009).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(shell, Vector3(0.027, 0.09, 0.008), point, Geo.RUBBER, false, Vector3(0, 0, angle - 12))

static func _pump_or_motor(shell: Node3D, size: Vector3, face: float, motor: bool) -> void:
	var color := TEAL if motor else "99462d"
	Geo.box(shell, Vector3(size.x, 0.028, size.z), Vector3(0, -0.114, 0), Geo.STEEL)
	Geo.box(shell, Vector3(size.x, 0.25, 0.041), Vector3(0, 0, face - 0.021), color)
	Geo.drum(shell, 0.102, size.z, Vector3.ZERO, color, AXIS, 16)
	for i in 6:
		Geo.drum(shell, 0.123, 0.019, Vector3(0, 0, (i - 2.8) * face * 0.29), Geo.EDGE, AXIS, 16)
	Geo.drum(shell, 0.105, 0.023, Vector3(0, 0, face), Geo.RUBBER, AXIS, 16)
	Geo.drum(shell, 0.083, 0.027, Vector3(0, 0, face), Geo.ORANGE if motor else ALLOY, AXIS, 16)
	if motor:
		for i in 4:
			Geo.box(shell, Vector3(0.058, 0.009, 0.009), Vector3(0, (i - 1.5) * 0.023, face + 0.014), Geo.RUBBER)
	else:
		Geo.drum(shell, 0.052, 0.034, Vector3(0, 0, face), Geo.RUBBER, AXIS)
		Geo.drum(shell, 0.047, 0.25, Vector3(0.128, 0, -0.111), Geo.STEEL, Vector3(0, 0, 90))

static func _frame(shell: Node3D, size: Vector3, face: float) -> void:
	# Solid stamped webs match the mount boxes and carry the drum rails.
	Geo.box(shell, Vector3(size.x, size.y, 0.027), Vector3(0, 0, 0.013 - face), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(0.154, size.y, size.z), Vector3(side * 0.445, 0, 0), TEAL)
		Geo.box(shell, Vector3(0.736, 0.086, size.z), Vector3(0, side * 0.553, 0), TEAL)
		Geo.box(shell, Vector3(1.13, 0.052, 0.083), Vector3.ZERO, Geo.EDGE, false, Vector3(0, 0, 52 * side))
	Geo.box(shell, Vector3(0.735, 0.12, size.z), Vector3.ZERO, TEAL)
