extends RefCounted

# Two steel posts on bolted feet, a line between them, and the laundry left on it.
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
# A post lies along its local Z, towards its bolts. Draw it standing up.
const STANDING := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
const POST := 0.06
# Thick enough to show above the yard paving.
const FOOT := Vector3(0.26, 0.035, 0.26)
const HEAD := 0.36
# Where the line hooks on, below the top of the post.
const EYE := 0.08
const SHEET := "adb8b4"
const SHIRT := "c4795a"
const COLLAR := "d9cbb0"
const PEG := "9e6843"
const WIRE := "8d979c"
static var _sheeting: StandardMaterial3D

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"sheet":
			_sheet(root, size)
		"shirt":
			_shirt(root, size)
		"line":
			_line(root, size)
		_:
			_post(root, spec)

# Foot plate, post and the crossbar on top, standing up.
static func post_sections(spec: Dictionary) -> Array[AABB]:
	var height: float = spec.size.z
	return [_centered(Vector3(0, (FOOT.y - height) * 0.5, 0), FOOT),
		_centered(Vector3.ZERO, Vector3(POST, height, POST)),
		_centered(Vector3(0, (height - POST) * 0.5, 0), Vector3(POST, POST, HEAD))]

# Only the steel and cloth that show are solid, so bolts and hooks stay in reach.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key in ["sheet", "shirt", "line"]:
		return [_centered(Vector3.ZERO, spec.size)]
	var sections: Array[AABB] = []
	for section in post_sections(spec):
		sections.append(Transform3D(STANDING, Vector3.ZERO) * section)
	return sections

static func _post(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Post")
	stand.basis = STANDING
	var height: float = spec.size.z
	var floor_y := -height * 0.5
	var sections := post_sections(spec)
	for i in sections.size():
		Sol.plate(stand, sections[i].size, sections[i].get_center(), Sol.STEEL if i == 0 else Sol.IRON,
			0.003 if i == 0 else 0.008)
	Geo.box(stand, Vector3(POST + 0.004, 0.02, POST + 0.004), Vector3(0, floor_y + 0.16, 0), Sol.ORANGE)
	# A washer under each bolt, where the foot meets the ground anchor.
	for point: Vector2 in spec.points:
		Geo.drum(stand, 0.028, 0.003, Vector3(point.x, floor_y + FOOT.y + 0.0015, -point.y), Geo.DARK, Vector3.ZERO, 12)
	# The hook eye faces the other post.
	var inner := 1.0 if spec.key == "left_post" else -1.0
	Geo.box(stand, Vector3(0.02, 0.05, 0.02), Vector3(inner * (POST * 0.5 + 0.006), height * 0.5 - EYE, 0), Sol.STEEL)

# A thin wire with a hook at each end.
static func _line(root: Node3D, size: Vector3) -> void:
	Geo.drum(root, 0.006, size.x - 0.04, Vector3.ZERO, WIRE, Vector3(0, 0, 90), 8)
	for side: int in [-1, 1]:
		var end := side * (size.x * 0.5 - 0.02)
		Geo.box(root, Vector3(0.04, 0.012, 0.012), Vector3(end, 0, 0), WIRE)
		Geo.box(root, Vector3(0.012, 0.04, 0.012), Vector3(end + side * 0.016, -0.012, 0), WIRE)

# Folded over the line: a long flap in front, a shorter one behind.
static func _sheet(root: Node3D, size: Vector3) -> void:
	var top := size.y * 0.5
	var z := size.z * 0.5 - 0.012
	Home._cloth(root, Vector3(size.x, 0.05, size.z - 0.012), Vector3(0, top - 0.025, 0), SHEET, 0.022)
	for side: int in [-1, 1]:
		var drop := size.y if side > 0 else size.y * 0.76
		_drape(root, size.x, top - 0.025, drop - 0.025, side * z, side)
	for x: float in [-size.x * 0.36, size.x * 0.33]:
		_peg(root, Vector3(x, top - 0.012, 0))

# A hanging cloth with soft folds that open towards an uneven hem.
static func _drape(root: Node3D, width: float, top: float, drop: float, z: float, side: int) -> void:
	const ACROSS := 24
	const DOWN := 8
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in DOWN + 1:
		var v := float(row) / DOWN
		for i in ACROSS + 1:
			var u := float(i) / ACROSS
			var fold := sin(u * TAU * 3.0 + side) * 0.022 * minf(v * 2.0, 1.0)
			# The hem only ever rises, so the cloth stays inside its box.
			var hem := (0.5 + 0.5 * sin(u * TAU * 1.5 + side * 2.0)) * 0.06 * v
			surface.add_vertex(Vector3((u - 0.5) * width, top - v * (drop - hem), z + side * fold - side * 0.012 * v))
	for row in DOWN:
		for i in ACROSS:
			var a := row * (ACROSS + 1) + i
			var b := a + ACROSS + 1
			for index: int in [a, a + 1, b + 1, a, b + 1, b]:
				surface.add_index(index)
	surface.generate_normals()
	if not _sheeting:
		_sheeting = StandardMaterial3D.new()
		_sheeting.albedo_color = Color(SHEET)
		_sheeting.roughness = 0.98
		_sheeting.cull_mode = BaseMaterial3D.CULL_DISABLED
	Geo.mesh_node(root, surface.commit(), Vector3.ZERO, SHEET, Vector3.ZERO, false).material_override = _sheeting

# A small shirt pegged by its shoulders.
static func _shirt(root: Node3D, size: Vector3) -> void:
	var top := size.y * 0.5
	Home._cloth(root, Vector3(0.26, size.y - 0.08, 0.022), Vector3(0, -0.02, 0), SHIRT, 0.01)
	for side: int in [-1, 1]:
		var sleeve := Geo.group(root, Vector3(side * 0.155, top - 0.155, 0), "Sleeve")
		sleeve.rotation.z = side * 0.5
		Home._cloth(sleeve, Vector3(0.085, 0.19, 0.018), Vector3.ZERO, SHIRT, 0.008)
		_peg(root, Vector3(side * 0.1, top - 0.05, 0))
	Geo.box(root, Vector3(0.09, 0.022, 0.028), Vector3(0, top - 0.076, 0), COLLAR)
	for i in 3:
		Geo.drum(root, 0.008, 0.004, Vector3(0, top - 0.14 - i * 0.08, 0.013), COLLAR, Vector3(90, 0, 0), 8)

static func _peg(root: Node3D, at: Vector3) -> void:
	Geo.box(root, Vector3(0.018, 0.075, 0.05), at - Vector3(0, 0.02, 0), PEG)

static func _centered(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)
