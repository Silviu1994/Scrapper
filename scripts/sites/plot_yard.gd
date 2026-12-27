extends RefCounted

# The bare plot: packed dirt and a fixed backyard fence around it. World-space bounds.
const ORIGIN := Vector3(0, 0, -75)
const BOUNDS := Rect2(-30, -100, 68, 50)
# The boards stop just under eye level. The collision goes on up, so nobody climbs out.
const WOOD := ["8b745c", "7d6852", "96826b", "857059"]
const POST := "5c4b3b"

static func build(yard: Node3D, home_pose: Vector4) -> void:
	yard.position = ORIGIN
	_ground(yard, home_pose)
	_fence(yard)

static func _ground(yard: Node3D, home_pose: Vector4) -> void:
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
	for x: float in [-22.5, -7.5, 7.5, 22.5, 34.0]:
		var width := 8.0 if x == 34.0 else 15.0
		for z in [-20, -10, 0, 10, 20]:
			Geo.box(pad, Vector3(width, 0.025, 10), Vector3(x, 0, z), Geo.DARK).material_override = dirt
	Geo.batch_static(pad)
	for node in pad.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _fence(yard: Node3D) -> void:
	# The last four spans on the long sides are two metres wider.
	for i in 10:
		var x := -27 + i * 6 if i < 6 else 10 + (i - 6) * 8
		var width := 6 if i < 6 else 8
		_span(yard, i, Vector3(x, 0, -25), width, 0)
		_span(yard, 10 + i, Vector3(x, 0, 25), width, 180)
		_span(yard, 20 + i, Vector3(-30, 0, -22.5 + i * 5), 5, 90)
		_span(yard, 30 + i, Vector3(38, 0, -22.5 + i * 5), 5, -90)

static func _span(yard: Node3D, i: int, pos: Vector3, width: float, yaw: float) -> void:
	var wall := Geo.solid(yard, Vector3(width, 3.65, 0.16), pos + Vector3.UP * 1.825, Vector3(0, yaw, 0))
	var section := Geo.group(wall, Vector3.DOWN * 1.825, "Fence")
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
