extends RefCounted

# A bare yard: packed dirt or concrete and a fence around it, sized by the map.
const Concrete := preload("res://scripts/sites/concrete_floor.gd")
const Gate := preload("res://scripts/sites/yard_gate.gd")
const Steel := preload("res://scripts/sites/steel_fence.gd")
# World bounds of the street, where the player's layout stands.
static var BOUNDS: Rect2 = preload("res://data/maps/street.tres").boards()
# The fence stops low. Its collision goes on up, so nobody climbs out.
const WOOD := ["8b745c", "7d6852", "96826b", "857059"]
const POST := "5c4b3b"

static func build(yard: Node3D, home_pose: Vector4, map: MapPlan) -> void:
	yard.position = Vector3(0, 0, map.center.y)
	if map.paving == "concrete":
		Concrete.build(yard, home_pose, map)
	else:
		_ground(yard, home_pose, map.boards())
	_fence(yard, map)

static func _ground(yard: Node3D, home_pose: Vector4, bounds: Rect2) -> void:
	# Leave the desert floor as the sole ground collider for loose cargo.
	var pad := Geo.group(yard, Vector3.ZERO, "YardGround")
	var dirt := ShaderMaterial.new()
	dirt.shader = preload("res://data/materials/dirt.gdshader")
	dirt.set_shader_parameter("aggregate", preload("res://data/materials/quarry.png"))
	dirt.set_shader_parameter("earth", Color("6b5140"))
	dirt.set_shader_parameter("trodden", Color("866b55"))
	dirt.set_shader_parameter("pebble", Color("8a7a68"))
	dirt.set_shader_parameter("home_pose", home_pose)
	# Flush pieces cover the desert floor.
	var half := bounds.size.y * 0.5
	var x := bounds.position.x
	while x < bounds.end.x - 0.01:
		var width := minf(15.0, bounds.end.x - x)
		var z := -half
		while z < half - 0.01:
			var depth := minf(10.0, half - z)
			var slab := Geo.box(pad, Vector3(width, 0.025, depth), Vector3(x + width * 0.5, 0, z + depth * 0.5), Geo.DARK)
			slab.material_override = dirt
			z += depth
		x += width
	Geo.batch_static(pad)
	for node in pad.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _fence(yard: Node3D, map: MapPlan) -> void:
	var bounds := map.boards()
	var half := bounds.size.y * 0.5
	var across := map.boards_x.size()
	var down := map.boards_z.size()
	# All of a steel fence is drawn together.
	var steel: Node3D = Geo.group(yard, Vector3.ZERO, "SteelFence") if map.fence == "steel" else null
	var x := bounds.position.x
	for i in across:
		var width := map.boards_x[i]
		_span(yard, i, Vector3(x + width * 0.5, 0, -half), width, 0, map.wall, steel)
		_span(yard, across + i, Vector3(x + width * 0.5, 0, half), width, 180, map.wall, steel)
		x += width
	var z := -half
	for i in down:
		var width := map.boards_z[i]
		_span(yard, 2 * across + i, Vector3(bounds.position.x, 0, z + width * 0.5), width, 90, map.wall, steel)
		_span(yard, 2 * across + down + i, Vector3(bounds.end.x, 0, z + width * 0.5), width, -90, map.wall, steel,
				i == map.gate, map.gate_shut)
		z += width
	if steel:
		Geo.batch_static(steel)

static func _span(yard: Node3D, i: int, pos: Vector3, width: float, yaw: float, high: float, steel: Node3D,
		gate := false, shut := false) -> void:
	if gate and not shut:
		_gate(yard, pos, width, yaw, high)
		return
	var wall := Geo.solid(yard, Vector3(width, high, 0.16), pos + Vector3.UP * high * 0.5, Vector3(0, yaw, 0))
	if gate:
		# A shut gate is one wall under its leaves.
		wall.name = "GateBlock"
		var art := Geo.group(yard, pos, "GateSpan")
		art.rotation.y = deg_to_rad(yaw)
		Gate.build(art, width, true)
		return
	if steel:
		var half := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(width * 0.5, 0, 0)
		# Each span leaves its far end to the next one, which also closes the corners.
		Steel.stretch(steel, pos - half, pos + half, false)
		return
	var section := Geo.group(wall, Vector3.DOWN * high * 0.5, "Fence")
	# Local +Z faces into the plot, so the rails and posts show from the yard.
	var boards := int(width / 0.18)
	var step := width / boards
	for j in boards:
		var height := 1.44 + 0.02 * ((j * 7 + i * 3) % 5)
		Geo.box(section, Vector3(step - 0.015, height, 0.025),
			Vector3(step * (j + 0.5) - width * 0.5, height * 0.5 + 0.04, -0.03), WOOD[(j * 5 + j / 3 + i) % WOOD.size()])
	for y: float in [0.32, 1.22]:
		Geo.box(section, Vector3(width, 0.09, 0.04), Vector3(0, y, 0), POST)
	# Each span leaves its far end to the next one, which also closes the corners.
	var bays := roundi(width / 2.5)
	for k in bays:
		var x := width * (float(k) / bays - 0.5)
		Geo.box(section, Vector3(0.12, 1.62, 0.12), Vector3(x, 0.81, 0.02), POST)
		Geo.box(section, Vector3(0.15, 0.04, 0.15), Vector3(x, 1.63, 0.02), POST)
	Geo.batch_static(section)

# The gate stands open round the workshop. Its collision closes each side up to the body and goes on
# over the roof.
static func _gate(yard: Node3D, pos: Vector3, width: float, yaw: float, high: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var facing := Vector3(0, yaw, 0)
	# Just inside the body's side walls, so there is no seam.
	var inside := MapPlan.BODY - 0.25
	var side_width := width * 0.5 - inside
	for side: int in [-1, 1]:
		var at := pos + turn * Vector3(side * (inside + side_width * 0.5), high * 0.5, 0)
		Geo.solid(yard, Vector3(side_width, high, 0.16), at, facing)
	Geo.solid(yard, Vector3(inside * 2, high - MapPlan.ROOF, 0.16), pos + Vector3.UP * (MapPlan.ROOF + high) * 0.5, facing)
	var art := Geo.group(yard, pos, "GateSpan")
	art.rotation.y = deg_to_rad(yaw)
	Gate.build(art, width)
