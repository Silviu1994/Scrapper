extends RefCounted

# Local +Z is the service face of each load. The access panel, motherboard
# and power supply turn together to face the tower's left side.
const CASE := "d9cfb0"
const TRIM := "b2a581"
const TEAL := "27565a"
const INK := "1c2b30"
const GOLD := "dbae55"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	match spec.key:
		"side":
			Geo.box(root, size, Vector3.ZERO, CASE)
			Geo.box(root, Vector3(0.546, 0.152, 0.014), Vector3(0, 0.314, face), TEAL)
			Geo.label(root, "A T L A S   4 8 6", Vector3(0, 0.314, face + 0.01), 0.065, CASE)
			Geo.box(root, Vector3(0.546, 0.022, 0.014), Vector3(0, 0.212, face), Geo.ORANGE)
			for i in 12:
				var x := 0.045 * (i - 5.5)
				for y: float in [-0.29, -0.084]:
					Geo.box(root, Vector3(0.019, 0.176, 0.011), Vector3(x, y, face), Geo.STEEL)
		"drive":
			Geo.box(root, size, Vector3.ZERO, TRIM)
			Geo.box(root, Vector3(0.6, 0.232, 0.011), Vector3(0, 0, face), CASE)
			# Tray, activity window and eject key stay with the removable drive.
			Geo.box(root, Vector3(0.308, 0.108, 0.021), Vector3(0, 0.03, face), INK)
			Geo.box(root, Vector3(0.29, 0.09, 0.018), Vector3(0, 0.03, face + 0.01), TRIM)
			Geo.label(root, "24x", Vector3(-0.087, 0.03, face + 0.021), 0.048, INK)
			Geo.box(root, Vector3(0.043, 0.018, 0.02), Vector3(-0.127, -0.068, face), TEAL)
			Geo.box(root, Vector3(0.068, 0.034, 0.022), Vector3(0.111, -0.068, face + 0.006), Geo.EDGE)
		"board":
			_board(root, size, face)
		"power":
			Geo.box(root, size, Vector3.ZERO, Geo.EDGE)
			Geo.drum(root, 0.119, 0.018, Vector3(-0.066, 0, face), INK, AXIS, 24)
			Geo.drum(root, 0.038, 0.034, Vector3(-0.066, 0, face), Geo.STEEL, AXIS, 16)
			for i in 6:
				Geo.box(root, Vector3(0.224, 0.011, 0.009), Vector3(-0.066, 0, face + 0.013),
					Geo.EDGE, false, Vector3(0, 0, 30 * i))
			Geo.box(root, Vector3(0.14, 0.103, 0.018), Vector3(0.14, 0, face), GOLD)
			Geo.label(root, "250 W", Vector3(0.14, 0, face + 0.011), 0.04, INK)
		"chassis":
			_chassis(root, size, face)

static func _board(root: Node3D, size: Vector3, face: float) -> void:
	Geo.box(root, size, Vector3.ZERO, "126d50")
	# Traces, socketed processor, parallel memory banks and expansion slots.
	for i in 9:
		var y := 0.107 + (i - 4) * 0.024
		Geo.box(root, Vector3(0.357, 0.007, 0.006), Vector3(0.092, y, face), GOLD)
		Geo.box(root, Vector3(0.019, 0.033, 0.012), Vector3(-0.096 + (i - 4) * 0.028, -0.035, face), GOLD)
	Geo.box(root, Vector3(0.276, 0.262, 0.022), Vector3(-0.096, 0.105, face + 0.008), CASE)
	Geo.box(root, Vector3(0.221, 0.208, 0.028), Vector3(-0.096, 0.105, face + 0.022), INK)
	Geo.label(root, "486", Vector3(-0.096, 0.105, face + 0.039), 0.083, GOLD)
	for i in 3:
		var x := 0.138 + i * 0.073
		Geo.box(root, Vector3(0.056, 0.358, 0.024), Vector3(x, 0.109, face + 0.008), CASE)
		Geo.box(root, Vector3(0.029, 0.314, 0.041), Vector3(x, 0.109, face + 0.017), INK)
		var y := -0.124 - i * 0.078
		Geo.box(root, Vector3(0.495, 0.051, 0.048), Vector3(-0.075, y, face + 0.019), INK)
		Geo.box(root, Vector3(0.448, 0.01, 0.013), Vector3(-0.075, y, face + 0.039), GOLD)
	for i in 4:
		Geo.drum(root, 0.028, 0.052, Vector3(-0.304, 0.114 - i * 0.064, face + 0.018), INK, AXIS)
		Geo.drum(root, 0.022, 0.008, Vector3(-0.304, 0.114 - i * 0.064, face + 0.044), Geo.EDGE, AXIS)

static func _chassis(root: Node3D, size: Vector3, face: float) -> void:
	# The body backs the side assemblies. Its left rim and feet wrap around
	# the access opening, while the front bezel leaves the optical bay dark.
	Geo.box(root, size, Vector3.ZERO, CASE)
	Geo.box(root, Vector3(0.009, 1.131, 0.807), Vector3(-0.257, 0.0125, -0.0075), INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.18, 0.067, 0.925), Vector3(-0.35, 0.637 * side + 0.004, 0), TRIM)
		Geo.box(root, Vector3(0.18, 1.21, 0.028), Vector3(-0.35, 0, 0.444 * side), TRIM)
	Geo.box(root, Vector3(0.7, 1.35, 0.045), Vector3(-0.09, 0, face - 0.023), CASE)
	Geo.box(root, Vector3(0.65, 0.28, 0.014), Vector3(-0.09, 0.43, face), INK)
	Geo.box(root, Vector3(0.626, 0.15, 0.032), Vector3(-0.09, 0.179, face), TRIM)
	Geo.box(root, Vector3(0.371, 0.036, 0.023), Vector3(-0.146, 0.186, face + 0.014), INK)
	Geo.box(root, Vector3(0.066, 0.042, 0.045), Vector3(0.128, 0.153, face + 0.017), CASE)
	Geo.box(root, Vector3(0.626, 0.185, 0.022), Vector3(-0.09, -0.037, face), TEAL)
	Geo.label(root, "ATLAS", Vector3(-0.202, -0.037, face + 0.013), 0.093, CASE)
	Geo.drum(root, 0.061, 0.038, Vector3(0.108, -0.037, face + 0.022), INK, AXIS, 20)
	Geo.drum(root, 0.045, 0.035, Vector3(0.108, -0.037, face + 0.031), CASE, AXIS, 20)
	for i in 6:
		Geo.box(root, Vector3(0.55, 0.018, 0.018), Vector3(-0.09, -0.189 - i * 0.04, face), Geo.STEEL)
	Geo.box(root, Vector3(0.7, 0.071, 0.938), Vector3(-0.09, -0.6395, 0), INK)
