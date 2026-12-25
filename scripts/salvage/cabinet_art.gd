extends RefCounted

const ENAMEL := "a5bdc1"
const FRAME := "476574"
const INK := "172f38"
const IVORY := "eee5c6"
const AMBER := "ecab39"
const GOLD := "d9af58"
const AXIS := Vector3(90, 0, 0)

static func build(shell: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	match spec.key:
		"front":
			_panel(shell, size, face)
		"board_a", "board_b", "board_c":
			_board(shell, size, face, spec.key.right(1).to_upper())
		"shell":
			_case(shell, size, face)
		"base":
			Geo.box(shell, size, Vector3.ZERO, INK)
			Geo.box(shell, Vector3(1.56, 0.035, 0.76), Vector3(0, 0.107, 0), FRAME)
			Geo.box(shell, Vector3(0.75, 0.085, 0.012), Vector3(0, 0, face), Geo.RUBBER)
			for i in 9:
				Geo.box(shell, Vector3(0.044, 0.085, 0.012), Vector3((i - 4) * 0.08, 0, face + 0.009),
					AMBER, false, Vector3(0, 0, -26))

static func _panel(root: Node3D, size: Vector3, face: float) -> void:
	Geo.box(root, size, Vector3.ZERO, ENAMEL)
	Geo.box(root, Vector3(0.98, 0.18, 0.016), Vector3(0, 0.566, face), INK)
	Geo.label(root, "GRID   /   03", Vector3(0, 0.566, face + 0.011), 0.124, IVORY)
	Geo.box(root, Vector3(0.98, 0.031, 0.016), Vector3(0, 0.452, face), AMBER)
	# Capped hinge barrels and a recessed pull on the opposite edge.
	for side: int in [-1, 1]:
		var hinge := Vector3(-0.67, 0.36 * side, face)
		Geo.box(root, Vector3(0.111, 0.16, 0.032), hinge, FRAME)
		Geo.drum(root, 0.034, 0.205, hinge + Vector3(-0.051, 0, 0.013), Geo.STEEL)
		Geo.drum(root, 0.036, 0.104, hinge + Vector3(-0.051, 0, 0.013), ENAMEL)
		Geo.box(root, Vector3(0.067, 0.04, 0.083), Vector3(0.59, 0.119 * side, face + 0.035), Geo.STEEL)
	Geo.box(root, Vector3(0.146, 0.371, 0.018), Vector3(0.59, 0, face), FRAME)
	Geo.box(root, Vector3(0.053, 0.27, 0.044), Vector3(0.59, 0, face + 0.084), INK)
	var sign := Vector3(0, 0.09, face)
	Geo.box(root, Vector3(0.42, 0.42, 0.012), sign, INK, false, Vector3(0, 0, 45))
	Geo.box(root, Vector3(0.383, 0.383, 0.012), sign + Vector3.BACK * 0.006, AMBER, false, Vector3(0, 0, 45))
	_lightning(root, sign + Vector3.BACK * 0.014)
	Geo.label(root, "HIGH VOLTAGE", Vector3(0, -0.25, face + 0.004), 0.072, INK)
	for side: int in [-1, 1]:
		_vents(root, Vector3(side * 0.256, -0.405, face))

# Solid stencil so the warning icon remains legible without a symbol font.
static func _lightning(root: Node3D, pos: Vector3) -> void:
	var path := PackedVector2Array([
		Vector2(0.003, 0.173), Vector2(0.079, 0.173), Vector2(0.011, 0.034),
		Vector2(0.103, 0.034), Vector2(-0.054, -0.187), Vector2(-0.009, -0.017),
		Vector2(-0.102, -0.017)
	])
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_normal(Vector3.BACK)
	for index in Geometry2D.triangulate_polygon(path):
		var p := path[index]
		mesh.surface_add_vertex(Vector3(p.x, p.y, 0))
	mesh.surface_end()
	var paint := StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color(INK)
	var stamp := MeshInstance3D.new()
	stamp.mesh = mesh
	stamp.material_override = paint
	stamp.position = pos
	root.add_child(stamp)

static func _vents(root: Node3D, pos: Vector3) -> void:
	for i in 5:
		var p := pos + Vector3.DOWN * (i * 0.053)
		Geo.box(root, Vector3(0.395, 0.035, 0.011), p, INK)
		Geo.box(root, Vector3(0.42, 0.033, 0.026), p + Vector3(0, 0.018, 0.01),
			ENAMEL, false, Vector3(-30, 0, 0))

static func _case(root: Node3D, size: Vector3, face: float) -> void:
	Geo.box(root, size, Vector3.ZERO, FRAME)
	Geo.box(root, Vector3(1.4, 1.53, 0.014), Vector3(0, 0, face), INK)
	Geo.box(root, Vector3(1.55, 0.085, 0.78), Vector3(0, 0.8225, 0.122), FRAME)
	Geo.box(root, Vector3(1.55, 0.028, 0.027), Vector3(0, 0.812, 0.509), AMBER)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.089, 1.56, 0.183), Vector3(side * 0.7, 0, face + 0.091), ENAMEL)
		Geo.box(root, Vector3(0.023, 1.56, 0.675), Vector3(side * 0.744, 0, 0.091), ENAMEL)
		Geo.box(root, Vector3(0.034, 1.56, 0.065), Vector3(side * 0.748, 0, -0.184), FRAME)
		Geo.box(root, Vector3(0.03, 1.2, 0.035), Vector3(side * 0.614, 0.025, face + 0.018), AMBER)
		Geo.box(root, Vector3(0.13, 1.295, 0.039), Vector3(side * 0.478, 0.025, face + 0.0195), Geo.EDGE)
		for i in 3:
			Geo.drum(root, 0.022, 0.006, Vector3(side * 0.478, 0.45 - 0.425 * i, face + 0.04), Geo.RUBBER, AXIS)
	# The back, cover and DIN rails are one load so no trim is left behind.
	Geo.box(root, Vector3(1.39, 1.452, 0.024), Vector3(0, 0, -face), ENAMEL)
	Geo.label(root, "GRID   /   03", Vector3(0, 0.443, -face - 0.016), 0.14, INK, 180)
	for i in 6:
		Geo.box(root, Vector3(0.954, 0.042, 0.038), Vector3(0, -0.237 - i * 0.071, -face - 0.016),
			FRAME, false, Vector3(30, 0, 0))

static func _board(root: Node3D, size: Vector3, face: float, slot: String) -> void:
	Geo.box(root, size, Vector3.ZERO, "126d50")
	Geo.box(root, Vector3(0.208, 0.153, 0.04), Vector3(0, 0, face + 0.015), INK)
	Geo.label(root, "SRF-16", Vector3(0, 0, face + 0.038), 0.045, IVORY)
	for side: int in [-1, 1]:
		for i in 7:
			var y := 0.026 * (i - 3)
			Geo.box(root, Vector3(0.276, 0.006, 0.008), Vector3(side * 0.242, y, face), GOLD)
			Geo.box(root, Vector3(0.034, 0.012, 0.016), Vector3(side * 0.111, y, face + 0.006), Geo.EDGE)
		for i in 5:
			Geo.box(root, Vector3(0.02, 0.042, 0.012), Vector3(side * (0.03 + i * 0.039), -0.157, face), GOLD)
		Geo.box(root, Vector3(0.116, 0.044, 0.022), Vector3(side * 0.288, -0.127, face), INK)
	# Socket bank, capped electrolytics and a visible slot identifier.
	for i in 3:
		var y := 0.095 * (i - 1)
		Geo.drum(root, 0.041, 0.054, Vector3(-0.265, y, face + 0.023), "214366", AXIS, 16)
		Geo.drum(root, 0.031, 0.009, Vector3(-0.265, y, face + 0.051), "a0b7bc", AXIS, 16)
		Geo.box(root, Vector3(0.121, 0.071, 0.033), Vector3(0.257, y, face + 0.015), IVORY)
		Geo.box(root, Vector3(0.09, 0.035, 0.013), Vector3(0.257, y, face + 0.03), INK)
		for j in 3:
			Geo.box(root, Vector3(0.013, 0.021, 0.015), Vector3(0.257 + (j - 1) * 0.026, y, face + 0.033), GOLD)
	Geo.box(root, Vector3(0.14, 0.072, 0.012), Vector3(-0.468, 0.124, face), AMBER)
	Geo.label(root, slot, Vector3(-0.468, 0.124, face + 0.009), 0.063, INK)
