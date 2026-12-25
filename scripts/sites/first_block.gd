extends RefCounted

# World-space bounds. Local +Z leads down the central lane to the road.
const ORIGIN := Vector3(0, 0, -75)
const BOUNDS := Rect2(-30, -100, 68, 50)
const LOCK := preload("res://data/parts/gate_lock.tres")
const GATE := preload("res://data/parts/gate.tres")
const HEAP := preload("res://data/parts/heap.tres")
const CARS := preload("res://scripts/sites/block_cars.gd")
const CREAM := "f7d691"
const SAFETY := "eda12e"

static func contains(point: Vector3) -> bool:
	return BOUNDS.has_point(Vector2(point.x, point.z))

static func build(manager: SalvageManager, home_pose: Vector4) -> void:
	manager.site = preload("res://data/sites/first_block.tres")
	_ground(manager, home_pose)
	_gate(manager)
	_fence(manager)
	_stacks(manager)
	CARS.build(manager)
	for part: SalvagePart in manager.parts.values():
		if part.definition.kind == "structure":
			part.finish_structure()

static func build_plot(manager: SalvageManager, home_pose: Vector4) -> void:
	_ground(manager, home_pose, true)
	_fence(manager, true)

static func _paving(tint: Color, asphalt: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://data/materials/paving.gdshader")
	material.set_shader_parameter("aggregate", preload("res://data/materials/quarry.png"))
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("asphalt", asphalt)
	return material

static func _ground(manager: SalvageManager, home_pose: Vector4, blank := false) -> void:
	# Leave the desert floor as the sole ground collider for loose cargo.
	var pad := Geo.group(manager, Vector3.ZERO, "YardPaving")
	var concrete := _paving(Color("807f7a"), false)
	concrete.set_shader_parameter("home_pose", home_pose)
	# Flush slabs keep the desert from showing through the shaded joints.
	for x: float in [-22.5, -7.5, 7.5, 22.5, 34.0]:
		var width := 8.0 if x == 34.0 else 15.0
		for z in [-20, -10, 0, 10, 20]:
			Geo.box(pad, Vector3(width, 0.025, 10), Vector3(x, 0, z), Geo.DARK).material_override = concrete
	if not blank:
		_road(pad)
	Geo.batch_static(pad)
	for node in pad.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _road(pad: Node3D) -> void:
	var asphalt := _paving(Color("49525a"), true)
	Geo.box(pad, Vector3(10, 0.05, 54), Vector3(0, 0, 8), Geo.DARK).material_override = asphalt
	Geo.box(pad, Vector3(94, 0.07, 10), Vector3(0, 0, 38), Geo.DARK).material_override = asphalt
	for side: int in [-1, 1]:
		Geo.box(pad, Vector3(0.13, 0.014, 50), Vector3(4.6 * side, 0.034, 8), "cba255")
		Geo.box(pad, Vector3(93, 0.015, 0.14), Vector3(0, 0.045, 38 + 4.65 * side), "a99e81")
		for i in 3:
			Geo.box(pad, Vector3(1.46, 0.012, 0.29), Vector3(0.56 * side, 0.036, i * 14 - 10),
					CREAM, false, Vector3(0, 36 * side, 0))
	for i in range(-9, 10):
		Geo.box(pad, Vector3(2.6, 0.012, 0.19), Vector3(i * 5, 0.05, 38), CREAM)
	for i in 4:
		Geo.box(pad, Vector3(0.14, 0.016, 9), Vector3(-5.5 - i * 7, 0.025, -3), CREAM)
	for i in 3:
		Geo.box(pad, Vector3(6.9, 0.016, 0.13), Vector3(-9 - i * 7, 0.025, 1.5), CREAM)
		var number := Geo.label(pad, "P  /  0%d" % (i + 1), Vector3(-9 - 7 * i, 0.04, -6.9), 0.56, CREAM, 180)
		number.rotation.x = -PI / 2
	for x in [-16, 11]:
		for z in [-20.3, -13.6]:
			Geo.box(pad, Vector3(20, 0.016, 0.14), Vector3(x, 0.025, z), SAFETY)
			for i in 22:
				Geo.box(pad, Vector3(0.36, 0.016, 0.72), Vector3(x - 9.5 + i * 0.9, 0.025, z - 0.46),
						SAFETY, false, Vector3(0, 32, 0))

static func _gate(manager: SalvageManager) -> void:
	var lock := manager.mount("GateLock", LOCK, Vector3(0, 1.9, 24.52), 180)
	var gate := manager.mount("Gate", GATE, Vector3(0, 1.9, 25), 180, ["GateLock"])
	for side: int in [-1, 1]:
		Geo.box(lock, Vector3(0.08, 0.59, 0.06), Vector3(0.33 * side, 0, 0.125), Geo.LIGHT)
		Geo.box(lock, Vector3(0.76, 0.085, 0.07), Vector3(0, 0.29 * side, 0.126), Geo.DARK)
	Geo.label(lock, "02", Vector3(0.22, 0.14, 0.124), 0.105, Geo.PAINT)
	# The latch covers the actual weld. All cross bracing leaves with the gate.
	var steel := Geo.group(gate, Vector3.ZERO, "GateHardware")
	for i in 40:
		Geo.box(steel, Vector3(0.053, 3.65, 0.049), Vector3(-5.85 + 0.3 * i, 0, 0.16), "803618")
	for side: int in [-1, 1]:
		Geo.box(steel, Vector3(0.23, 3.97, 0.46), Vector3(5.87 * side, 0.085, 0), Geo.DARK)
		Geo.box(steel, Vector3(0.16, 3.77, 0.14), Vector3(0.12 * side, 0, 0.16), Geo.STEEL)
		Geo.box(steel, Vector3(11.9, 0.21, 0.12), Vector3(0, 1.78 * side, 0.18), Geo.DARK)
		Geo.box(steel, Vector3(6.42, 0.16, 0.11), Vector3(3.0 * side, 0, 0.213), CREAM, false, Vector3(0,0,29 * side))
		for y in [-1.19, 1.19]:
			Geo.box(steel, Vector3(0.62, 0.32, 0.12), Vector3(5.61 * side, y, 0.24), Geo.EDGE)
		for j in 3:
			for flip in [-1, 1]:
				Geo.box(steel, Vector3(0.15, 0.65, 0.06), Vector3((3.75 + j * 0.57) * side, flip * 0.23, 0.295),
						"ffc655", false, Vector3(0,0,-38 * side * flip), true)
	Geo.box(steel, Vector3(4.96, 0.9, 0.17), Vector3(0,1.26,0.28), Geo.DARK)
	Geo.box(steel, Vector3(4.96, 0.074, 0.17), Vector3(0,1.74,0.28), SAFETY)
	Geo.label(steel, "EXIT   /   01", Vector3(0,1.26,0.37), 0.71, CREAM)
	Geo.box(steel, Vector3(2.73, 0.42, 0.08), Vector3(0,-0.65,0.245), Geo.DARK)
	Geo.label(steel, "03    POWERED CUTTER", Vector3(0,-0.65,0.293), 0.195, CREAM)
	for i in 28:
		Geo.box(steel, Vector3(0.19, 0.31, 0.055), Vector3(0.42 * (i - 13.5), -1.48, 0.26),
				Geo.DARK, false, Vector3(0,0,32))
	Geo.batch_static(steel)

static func _fence(manager: SalvageManager, fixed := false) -> void:
	# Self-supporting spans, each with its own two posts. Clamp the perimeter
	# to the exit assembly so there is no second breach before cutting it.
	for i in 10:
		# Keep the gate and fence IDs fixed. The four spans east of
		# the opening each take two extra metres of the new yard.
		var x := -27 + i * 6 if i < 6 else 10 + (i - 6) * 8
		var width := 6 if i < 6 else 8
		_span(manager, i, Vector3(x, 0, -25), width, 0, fixed)
		if fixed or i not in [4,5]:
			_span(manager, 10 + i, Vector3(x, 0, 25), width, 180, fixed)
		_span(manager, 20 + i, Vector3(-30, 0, -22.5 + i * 5), 5, 90, fixed)
		_span(manager, 30 + i, Vector3(38, 0, -22.5 + i * 5), 5, -90, fixed)

static func _span(manager: SalvageManager, i: int, pos: Vector3, width: float, yaw: float, fixed: bool) -> void:
	var section: Node3D
	if fixed:
		var wall := Geo.solid(manager, Vector3(width, 3.65, 0.16), pos + Vector3.UP * 1.825, Vector3(0, yaw, 0))
		section = Geo.group(wall, Vector3.DOWN * 1.825, "Fence")
	else:
		section = manager.structure("Fence%02d" % i, "Fence section", ["Gate"])
		section.position = pos
		section.rotation_degrees.y = yaw
	var paint := "576563" if i % 3 else "6c7772"
	Geo.box(section, Vector3(width, 3.65, 0.16), Vector3(0, 1.825, 0), paint)
	# Upper service panels can leave a launch point three metres above the
	# yard. These extensions are part of the same cuttable perimeter spans.
	var beside_mill := not fixed and i in [7, 8, 9, 30, 31, 32, 33, 34]
	if beside_mill:
		Geo.box(section, Vector3(width, 2.15, 0.16), Vector3(0, 4.725, 0), "425459")
	var trim := Geo.group(section, Vector3.ZERO, "Posts")
	if beside_mill:
		Geo.box(trim, Vector3(width, 0.15, 0.25), Vector3(0, 5.73, 0), SAFETY)
		for side: int in [-1, 1]:
			Geo.box(trim, Vector3(0.195, 2.15, 0.28), Vector3(side * (width * 0.5 - 0.11), 4.725, 0), "303b3e")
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

static func _stacks(manager: SalvageManager) -> void:
	for i in 4:
		var stack := manager.mount("Heap%02d" % (i + 1), HEAP, Vector3(-9 - i * 5, 0.62, -17 + (i % 2) * 0.85), 90)
		var trim := Geo.group(stack, Vector3.ZERO, "BandedScrap")
		var paint: String = ["ad4d24", "337479", "a27645", "495960"][i]
		for j in 6:
			var offset := 0.09 if j % 2 else -0.07
			Geo.box(trim, Vector3(2.49, 0.14, 1.77), Vector3(offset, j * 0.205 - 0.49, -0.09),
					paint if j % 2 else "3b4649", false, Vector3(0, (j % 3) * 3 - 3, 0))
		for j in 4:
			Geo.drum(trim, 0.155, 2.37, Vector3(0, 0.77, -0.56 + j * 0.335), Geo.EDGE,
					Vector3(0, 0, 90), 10)
		for x in [-0.73, 0.73]:
			Geo.box(trim, Vector3(0.097, 1.56, 1.97), Vector3(x, 0.16, -0.06), SAFETY)
		Geo.box(trim, Vector3(1.19, 0.82, 0.08), Vector3(0,0,0.815), Geo.DARK)
		Geo.label(trim, "SCRAP   /   0%d" % (i+1), Vector3(0,0.275,0.867), 0.133, Geo.PAINT)
		Geo.batch_static(trim)
