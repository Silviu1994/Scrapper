extends RefCounted

const YELLOW := "edb52e"
const INK := "222b30"
const CREAM := "f3e5bf"
const RED := "b94a2c"
const FRONT := Vector3(90, 0, 0)
const ACROSS := Vector3(0, 0, 90)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	match spec.key:
		"panel":
			_panel(root, size, face)
		"board_a", "board_b":
			_board(root, size, face, spec.key.right(1).to_upper())
		"engine":
			_engine(root, size, face)
		"alternator":
			_alternator(root, size, face)
		"frame":
			_frame(root, size, face)

static func _panel(root: Node3D, size: Vector3, face: float) -> void:
	Geo.box(root, size, Vector3.ZERO, YELLOW)
	Geo.box(root, Vector3(0.759, 0.71, 0.026), Vector3(0, 0, face), INK)
	Geo.label(root, "GEN  /  24", Vector3(0, 0.446, face + 0.004), 0.104, INK)
	for side: int in [-1, 1]:
		var center := Vector3(side * 0.179, 0.145, face + 0.024)
		Geo.drum(root, 0.148, 0.034, center, Geo.STEEL, FRONT, 24)
		Geo.drum(root, 0.126, 0.037, center, CREAM, FRONT, 24)
		for i in 9:
			var angle := (i - 4) * 18.0
			var tick := Vector3(0, 0.099, 0.021).rotated(Vector3.BACK, deg_to_rad(angle))
			Geo.box(root, Vector3(0.009, 0.025, 0.006), center + tick, INK, false, Vector3(0, 0, angle))
		Geo.box(root, Vector3(0.014, 0.12, 0.009), center + Vector3(-0.027 * side, 0.01, 0.023),
			RED, false, Vector3(0, 0, side * 31))
		Geo.label(root, "V" if side < 0 else "A", center + Vector3(0, -0.084, 0.023), 0.045, INK)
	Geo.box(root, Vector3(0.644, 0.018, 0.012), Vector3(0, -0.047, face + 0.016), YELLOW)
	for i in 4:
		Geo.box(root, Vector3(0.086, 0.14, 0.042), Vector3(-0.272 + i * 0.105, -0.199, face + 0.026), Geo.STEEL)
		Geo.box(root, Vector3(0.057, 0.062, 0.04), Vector3(-0.272 + i * 0.105, -0.173, face + 0.044), CREAM)
	Geo.drum(root, 0.091, 0.085, Vector3(0.221, -0.196, face + 0.034), RED, FRONT, 16)
	for i in 6:
		Geo.box(root, Vector3(0.036, 0.092, 0.013), Vector3(0.079 * (i - 2.5), -0.456, face),
			INK, false, Vector3(0, 0, -28))

static func _board(root: Node3D, size: Vector3, face: float, slot: String) -> void:
	Geo.box(root, size, Vector3.ZERO, "126d50")
	Geo.box(root, Vector3(0.172, 0.155, 0.046), Vector3(0, 0, face + 0.019), INK)
	Geo.label(root, slot, Vector3(0, 0, face + 0.044), 0.091, CREAM)
	for i in 6:
		Geo.box(root, Vector3(0.378, 0.007, 0.009), Vector3(0, (i - 2.5) * 0.032, face), YELLOW)
		Geo.box(root, Vector3(0.059, 0.04, 0.031), Vector3((i - 2.5) * 0.081, 0.143, face), CREAM)
		Geo.box(root, Vector3(0.038, 0.037, 0.01), Vector3((i - 2.5) * 0.068, -0.183, face), YELLOW)
	for side: int in [-1, 1]:
		for i in 3:
			var pos := Vector3(0.168 * side, (i - 1) * 0.076, face + 0.022)
			Geo.drum(root, 0.034, 0.055, pos, INK, FRONT)
			Geo.drum(root, 0.027, 0.009, pos + Vector3.BACK * 0.03, Geo.EDGE, FRONT)

static func _engine(root: Node3D, size: Vector3, face: float) -> void:
	# Casting, ribbed head, manifold and tank travel as one load.
	Geo.box(root, Vector3(size.x, 0.223, size.z), Vector3(0, -0.4645, 0), INK)
	Geo.box(root, Vector3(0.826, 0.599, 0.654), Vector3(0, -0.068, -0.092), Geo.STEEL)
	for i in 5:
		var x := 0.159 * (i - 2)
		Geo.drum(root, 0.071, 0.502, Vector3(x, -0.04, 0.271), INK)
		Geo.drum(root, 0.075, 0.096, Vector3(x, 0.167, 0.271), YELLOW)
		Geo.drum(root, 0.037, 0.243, Vector3(x, 0.033, 0.353), Geo.EDGE)
	for i in 7:
		Geo.box(root, Vector3(0.875, 0.029, 0.665), Vector3(0, -0.29 + i * 0.076, -0.099), INK)
	Geo.drum(root, 0.062, 0.835, Vector3(0, -0.121, 0.394), INK, ACROSS, 16)
	Geo.box(root, Vector3(size.x, 0.353, 0.91), Vector3(0, 0.393, 0), YELLOW)
	Geo.drum(root, 0.117, 0.057, Vector3(-0.168, 0.593, 0.075), INK, Vector3.ZERO, 16)
	Geo.box(root, Vector3(0.71, 0.19, 0.025), Vector3(0, 0.393, 0.452), INK)
	Geo.label(root, "D I E S E L", Vector3(0, 0.393, 0.469), 0.113, CREAM)

static func _alternator(root: Node3D, size: Vector3, face: float) -> void:
	Geo.box(root, Vector3(size.x, 0.147, size.z), Vector3(0, -0.3115, 0), INK)
	Geo.drum(root, 0.353, 0.842, Vector3(0, 0.075, 0), YELLOW, ACROSS, 24)
	for i in 9:
		Geo.drum(root, 0.382, 0.033, Vector3(-0.333 + 0.066 * i, 0.075, 0), Geo.STEEL, ACROSS, 24)
	Geo.drum(root, 0.283, 0.033, Vector3(0.42, 0.075, 0), INK, ACROSS, 24)
	for i in 6:
		Geo.box(root, Vector3(0.025, 0.026, 0.411), Vector3(0.443, 0.075, 0), YELLOW,
			false, Vector3(i * 30, 0, 0))
	Geo.box(root, Vector3(0.54, 0.168, 0.129), Vector3(-0.049, 0.075, face - 0.073), YELLOW)
	Geo.label(root, "24  kVA", Vector3(-0.049, 0.075, face - 0.004), 0.095, INK)

static func _frame(root: Node3D, size: Vector3, face: float) -> void:
	# The protective frame is welded to the skid. Its left rack supports
	# both circuit boards even if the engine and alternator leave first.
	Geo.box(root, size, Vector3.ZERO, INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.363, 0.109, 0.015), Vector3(0.806 * side, 0, face), Geo.RUBBER)
		Geo.box(root, Vector3(3.094, 0.12, 0.12), Vector3(0, 1.415, 0.551 * side), INK)
		Geo.box(root, Vector3(0.12, 0.12, 1.014), Vector3(1.487 * side, 1.415, 0), INK)
		for end: int in [-1, 1]:
			var post := Vector3(1.487 * side, 0.775, 0.551 * end)
			Geo.box(root, Vector3(0.118, 1.28, 0.118), post, INK)
			Geo.box(root, Vector3(0.125, 0.115, 0.125), post + Vector3.UP * 0.491, YELLOW)
	Geo.box(root, Vector3(0.91, 1.166, 0.697), Vector3(-0.96, 0.728, -0.1155), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.063, 1.154, 0.21), Vector3(-0.96 + side * 0.422, 0.737, 0.337), INK)
	for i in 6:
		Geo.box(root, Vector3(0.563, 0.045, 0.036), Vector3(-0.96, 0.485 + i * 0.091, -0.47), INK)
