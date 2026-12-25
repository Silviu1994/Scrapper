extends RefCounted

# The bare plot: paving and a fixed perimeter fence. World-space bounds.
const ORIGIN := Vector3(0, 0, -75)
const BOUNDS := Rect2(-30, -100, 68, 50)
const SAFETY := "eda12e"

static func build(yard: Node3D, home_pose: Vector4) -> void:
	yard.position = ORIGIN
	_ground(yard, home_pose)
	_fence(yard)

static func _ground(yard: Node3D, home_pose: Vector4) -> void:
	# Leave the desert floor as the sole ground collider for loose cargo.
	var pad := Geo.group(yard, Vector3.ZERO, "YardPaving")
	var concrete := ShaderMaterial.new()
	concrete.shader = preload("res://data/materials/paving.gdshader")
	concrete.set_shader_parameter("aggregate", preload("res://data/materials/quarry.png"))
	concrete.set_shader_parameter("tint", Color("807f7a"))
	concrete.set_shader_parameter("home_pose", home_pose)
	# Flush slabs keep the desert from showing through the shaded joints.
	for x: float in [-22.5, -7.5, 7.5, 22.5, 34.0]:
		var width := 8.0 if x == 34.0 else 15.0
		for z in [-20, -10, 0, 10, 20]:
			Geo.box(pad, Vector3(width, 0.025, 10), Vector3(x, 0, z), Geo.DARK).material_override = concrete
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
	var paint := "576563" if i % 3 else "6c7772"
	Geo.box(section, Vector3(width, 3.65, 0.16), Vector3(0, 1.825, 0), paint)
	var trim := Geo.group(section, Vector3.ZERO, "Posts")
	for side: int in [-1, 1]:
		var x := side * (width * 0.5 - 0.11)
		Geo.box(trim, Vector3(0.195, 4.05, 0.28), Vector3(x, 2.025, 0), "303b3e")
		Geo.box(trim, Vector3(0.22, 0.18, 0.3), Vector3(x, 3.77, 0), SAFETY)
	for y in [0.2, 2.89, 3.58]:
		Geo.box(trim, Vector3(width, 0.11, 0.24), Vector3(0, y, 0), "354547")
	for j in 18:
		Geo.box(trim, Vector3(0.061, 3.56, 0.195), Vector3(width * ((j + 0.5) / 18.0 - 0.5), 1.8, 0), paint)
	Geo.batch_static(trim)
	for detail in trim.get_children():
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
