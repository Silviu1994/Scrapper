class_name ScrapComponent
extends RigidBody3D

const Slots := preload("res://scripts/factory/workshop_slots.gd")

const PLATE_BOLT_SEAT := 0.024
const PLATE_BOLT_RADIUS := 0.058

# One body per component, frozen while mounted. Small shapes on the same
# body make the protruding heads accessible even from a steep angle.
var id: String
var bolts: Array[Node3D] = []
var sockets: Array[CollisionShape3D] = []
# A partition has a second visible head for each of the same four screws.
var reverse_heads: Array[Node3D] = []
var data: Dictionary
var packed := false
var door_open := false
var door_moving := false
var bundle: Node3D
var roof_trim_height := 0.0
var large_fasteners := false
var roof_plate := false
var wall_sections: Array[CollisionShape3D] = []
var rim_sections: Array[CollisionShape3D] = []
@onready var shell: Node3D = $Shell
@onready var shape: CollisionShape3D = $Shape

func build(key: String, spec: Dictionary, line: ScrapLine) -> void:
	id = key
	name = key.replace("/", "_")
	data = spec
	if spec.kind == "wreck":
		_wreck_load()
		return
	position = spec.center
	basis = spec.basis
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	if spec.has("brackets"):
		_frame_collision(spec.map_symbol)
	elif spec.get("setback", 0.0) > 0.0:
		_section(Vector3(size.x, size.y, spec.setback), Vector3(0, 0, -(size.z + spec.setback) * 0.5))
	elif spec.has("porthole"):
		shape.disabled = true
		rim_sections = preload("res://scripts/salvage/porthole_panel.gd").add_collision(self, spec)
	elif spec.has("opening"):
		_wall_opening(size, spec.opening, spec.opening_y)
	elif spec.kind == "floor":
		# Local XY is the horizontal deck plane. Its four sections leave
		# a full-height stairwell with a solid landing at either end.
		_wall_opening(size, spec.footprint.stair_opening, 0.0)
	elif spec.kind == "stairs":
		# Slide continuously on the pitch line instead of catching on treads.
		var pitch := atan2(size.y, size.z)
		box.size = Vector3(size.x, 0.14, Vector2(size.z, size.y).length())
		shape.rotation.x = pitch
		shape.position = -shape.basis.y * 0.07
	if spec.kind == "cable":
		# Only the two brackets occupy working height. A single solid
		# collider along the whole span would catch jumps in midair.
		box.size = Vector3(0.61, 0.34, size.z)
		shape.position.x = (spec.points[0].x + spec.points[1].x) / 2.0
		var second := CollisionShape3D.new()
		second.shape = box
		second.position.x = -shape.position.x
		second.name = "FarBracket"
		add_child(second)
	# Keep the existing hall silhouettes and large roof/beam sockets while
	# sourcing all joint positions directly from the modular recipe.
	large_fasteners = spec.get("large_fasteners", false)
	roof_plate = spec.kind == "roof" and spec.has("frame_slot")
	var body := shell
	if not spec.get("use_hall_shell", false):
		body = ModularObject.build_art(shell, spec)
	elif spec.kind == "machine":
		body = ModularObject.art_root(shell, spec)
		_machine(body)
	else:
		_build_shell(spec, size, face)
	if body != shell:
		Geo.batch_static(body)
	for i: int in spec.bolts:
		var xy: Vector2 = spec.points[i]
		var point := Vector3(xy.x, xy.y, face)
		if spec.has("hardware"):
			_module_joint(point, spec.connections[i] == "screw", spec.hardware)
		elif spec.connections[i] == "steel":
			var mark: Node3D = spec.art.cut_mark(self, point, spec.kind == "beam")
			_add_socket(mark, point, Vector3(0.21, 0.21, 0.018))
		elif spec.has("sheet"):
			_sheet_bolt(point)
		elif roof_plate:
			_plate_bolt(point)
		elif large_fasteners:
			_bolt(point)
		else:
			_appliance_joint(point, spec.connections[i])
		update_bolt(i, line.progress(id, i))
	Geo.batch_static(shell)
	# Large shells cast the building silhouette. Skip tiny trim and hardware
	# in the directional light's shadow cascades.
	# The generated bays use 26.4 cm backing washers and 22.4 cm bolt
	# heads. Cull the whole joint with its markings on distant facades.
	var detail_size := 0.28 if spec.has("footprint") else 0.21
	var mill: bool = spec.has("footprint") and spec.footprint.has("stair_opening")
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var extent := mesh.get_aabb().size
		# Keep the shells visible across the yard. Cull tiny fittings well
		# beyond tool range, with a margin to avoid flicker at the boundary.
		if extent[extent.max_axis_index()] < detail_size:
			mesh.visibility_range_end = 8.0 if mill or spec.has("vehicle_index") else 12.0
			mesh.visibility_range_end_margin = 1.0
		var flush_trim: bool = spec.has("footprint") and spec.kind == "wall" and extent.z < 0.14
		if spec.get("ground", false) or flush_trim or extent.x * extent.y + extent.x * extent.z + extent.y * extent.z < 0.4:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Four narrow boxes share the wall body. The removable insert is the
# only obstruction across the opening, including for the tool ray.
func _wall_opening(size: Vector3, opening: Vector2, height: float) -> void:
	shape.disabled = true
	for section in ModularObject.opening_sections(size, opening, height, data.get("opening_x", 0.0)):
		_section(section.size, section.get_center(), data.kind == "panel")

func _section(size: Vector3, center: Vector3, keep_on_panel := false) -> void:
	var section := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	section.shape = box
	section.position = center
	add_child(section)
	if keep_on_panel:
		rim_sections.append(section)
	else:
		wall_sections.append(section)

func _build_shell(spec: Dictionary, size: Vector3, face: float) -> void:
	match spec.kind:
		"beam":
			Geo.box(shell, size * Vector3(0.35, 1, 1), Vector3.ZERO, "683d2e")
			for side: int in [-1, 1]:
				Geo.box(shell, Vector3(size.x, size.y, 0.06), Vector3(0, 0, side * 0.12), Geo.STEEL)
				Geo.box(shell, Vector3(0.32, 0.12, 0.32), Vector3(0, side * (size.y * 0.5 - 0.06), 0), Geo.ORANGE)
		"roof":
			_hall_roof(size, face)
		"door":
			_shutter(size, face)
		"wall":
			_hall_panel(size, face)

func _shutter(size: Vector3, face: float) -> void:
	var color: String = data.get("shutter_paint", "b85925")
	Geo.box(shell, size, Vector3.ZERO, color)
	var count := floori(size.y / 0.15)
	for i in count:
		var y := ((i + 0.5) / count - 0.5) * size.y
		Geo.box(shell, Vector3(size.x, 0.035, 0.028), Vector3(0, y, face), "783a26")
	for side: int in [-1, 1]:
		var x := side * (size.x * 0.5 - 0.19)
		Geo.box(shell, Vector3(0.31, size.y, 0.04), Vector3(x, 0, face), Geo.STEEL)
		Geo.box(shell, Vector3(0.04, size.y, 0.06), Vector3(x + side * 0.11, 0, face), Geo.PAINT)
	var half := size.y * 0.5
	Geo.box(shell, Vector3(size.x, 0.17, 0.09), Vector3(0, half - 0.09, face), Geo.DARK)
	Geo.box(shell, Vector3(size.x, 0.28, 0.065), Vector3(0, 0.14 - half, face), Geo.RUBBER)
	for i in floori((size.x - 0.24) / 0.28):
		Geo.box(shell, Vector3(0.12, 0.24, 0.02), Vector3(0.26 - size.x * 0.5 + i * 0.28, 0.14 - half, face + 0.04),
				"ffbd53", false, Vector3(0, 0, -28))
	var width := size.x - 0.82
	Geo.box(shell, Vector3(width, 0.52, 0.055), Vector3(0, 0.47, face), "193645")
	for i in 4:
		Geo.box(shell, Vector3(0.04, 0.52, 0.07), Vector3((i - 1.5) * width / 4.0, 0.47, face), Geo.STEEL)
	Geo.box(shell, Vector3(0.47, 0.12, 0.06), Vector3(0, -0.49, face + 0.034), Geo.DARK)

func _hall_panel(size: Vector3, face: float) -> void:
	Geo.box(shell, size, Vector3.ZERO, data.paint)
	var count := floori(size.x / 0.27)
	for i in count:
		var x := ((i + 0.5) / count - 0.5) * size.x
		Geo.box(shell, Vector3(0.054, size.y, 0.055), Vector3(x, 0, face), data.paint)
	var half := size.y * 0.5
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(size.x, 0.21, 0.24), Vector3(0, side * (half - 0.105), 0), Geo.STEEL)
	Geo.box(shell, Vector3(size.x, 0.16, 0.24), Vector3(0, 0.47 - half, 0), Geo.PAINT)
	Geo.box(shell, Vector3(size.x, 0.06, 0.24), Vector3(0, 0.32 - half, 0), Geo.ORANGE)
	if data.key == "rear":
		return
	var width := size.x - 0.96
	if data.key.begins_with("side_"):
		# A painted fascia identifies each bay from the central lane.
		Geo.box(shell, Vector3(width, 0.97, 0.06), Vector3(0, 0.4, face + 0.045), "203639")
		Geo.label(shell, data.sign, Vector3(0, 0.40, face + 0.082), 0.54, Geo.PAINT)
		for side: int in [-1, 1]:
			Geo.box(shell, Vector3(0.10, 0.97, 0.064), Vector3(side * (width * 0.5 - 0.05), 0.40, face + 0.045), Geo.ORANGE)
	else:
		Geo.box(shell, Vector3(width, 0.79, 0.07), Vector3(0, 0.38, face + 0.04), Geo.DARK)
		for i in 5:
			Geo.box(shell, Vector3(width - 0.1, 0.105, 0.085), Vector3(0, 0.1 + i * 0.14, face + 0.08),
					Geo.EDGE, false, Vector3(30, 0, 0))

func _hall_roof(size: Vector3, face: float) -> void:
	var left: bool = data.key == "roof_l"
	var outer := -1.0 if left else 1.0
	Geo.box(shell, size, Vector3.ZERO, Geo.STEEL)
	var count := floori(size.x / 0.36)
	for i in count:
		var x := ((i + 0.5) / count - 0.5) * size.x
		Geo.box(shell, Vector3(0.075, 0.055, size.z), Vector3(x, 0.22, 0), Geo.EDGE)
	Geo.box(shell, Vector3(size.x, 0.36, 0.054), Vector3(0, 0, face), "7b432d")
	Geo.box(shell, Vector3(size.x, 0.07, 0.075), Vector3(0, 0.16, face), Geo.PAINT)
	var caption: String = data.sign if left else "BAY  /  " + data.bay
	Geo.label(shell, caption, Vector3(0, -0.01, face + 0.038), 0.24, Geo.PAINT)
	if data.get("clerestory", false):
		# Twin clerestories, each carried away with its own roof cassette.
		var width := size.x - 1.4
		var depth := size.z - 1.7
		Geo.box(shell, Vector3(width, 0.84, depth), Vector3(0, 0.62, 0), "193645")
		for j in 7:
			var z := (j - 3) * depth / 6.0
			Geo.box(shell, Vector3(width + 0.07, 0.84, 0.08), Vector3(0, 0.62, z), data.paint)
		for i in 5:
			Geo.box(shell, Vector3(0.08, 0.84, depth + 0.09), Vector3((i - 2) * width / 4.0, 0.62, 0), data.paint)
		Geo.box(shell, Vector3(width + 0.38, 0.17, depth + 0.3), Vector3(0, 1.12, 0), Geo.EDGE)
		roof_trim_height = 1.01
	elif data.has("stack_height"):
		var height: float = data.stack_height
		roof_trim_height = height + 0.08
		for i in 2:
			var pos := Vector3(outer * 0.91, 0.2, -1.05 - i * 0.84)
			Geo.drum(shell, 0.23, height, pos + Vector3.UP * height * 0.5, "83422e")
			Geo.drum(shell, 0.31, 0.16, pos + Vector3.UP * height, Geo.DARK)

func _machine(body: Node3D) -> void:
	Geo.box(body, Vector3(1.1, 0.52, 0.88), Vector3(0, -0.35, 0), data.paint)
	if data.get("machine_model") == "cooler":
		Geo.box(body, Vector3(1.0, 0.69, 0.8), Vector3(0, 0.255, 0), Geo.STEEL)
		for i in 7:
			Geo.box(body, Vector3(0.9, 0.045, 0.07), Vector3(0, i * 0.084, 0.4), Geo.EDGE)
		Geo.drum(body, 0.23, 0.02, Vector3(0, 0.605, 0), Geo.DARK)
		for i in 4:
			Geo.box(body, Vector3(0.06, 0.012, 0.34), Vector3(0, 0.62, 0), Geo.EDGE, false, Vector3(0, i * 45, 0))
		return
	if data.machine_model == "generator":
		Geo.drum(body, 0.31, 0.93, Vector3(0, 0.21, 0), Geo.STEEL, Vector3(0, 0, 90))
		for i in 8:
			Geo.drum(body, 0.34, 0.04, Vector3((i - 3.5) * 0.114, 0.21, 0), Geo.EDGE, Vector3(0, 0, 90))
		Geo.box(body, Vector3(0.45, 0.35, 0.2), Vector3(0.2, 0.18, 0.32), data.paint)
		Geo.box(body, Vector3(0.29, 0.11, 0.02), Vector3(0.2, 0.18, 0.43), Geo.DARK)
		return
	for side: int in [-1, 1]:
		Geo.drum(body, 0.24, 0.69, Vector3(0.26 * side, 0.16, 0), Geo.STEEL, Vector3(90, 0, 0))
		for j in 5:
			Geo.drum(body, 0.26, 0.045, Vector3(0.26 * side, 0.16, -0.27 + 0.13 * j), Geo.EDGE, Vector3(90, 0, 0))
		Geo.drum(body, 0.18, 0.1, Vector3(0.26 * side, 0.16, 0.37), Geo.ORANGE, Vector3(90, 0, 0))
		Geo.drum(body, 0.11, 0.11, Vector3(0.26 * side, 0.16, 0.38), Geo.DARK, Vector3(90, 0, 0))
		Geo.drum(body, 0.08, 0.26, Vector3(0.26 * side, 0.41, 0), "925436")
	Geo.drum(body, 0.08, 0.64, Vector3(0, 0.53, 0), "925436", Vector3(0, 0, 90))

func strip_casing() -> void:
	data.title = "Metal casing"
	if ScrapLine.device_part(data):
		return
	shell.hide()
	var frame := Geo.group(bundle, Vector3.ZERO, "Casing")
	Geo.box(frame, Vector3(0.58, 0.075, 0.71), Vector3(0, -0.084, 0), Geo.DARK)
	for side: int in [-1, 1]:
		Geo.box(frame, Vector3(0.055, 0.23, 0.71), Vector3(side * 0.262, 0.05, 0), Geo.STEEL)
		Geo.box(frame, Vector3(0.48, 0.23, 0.04), Vector3(0, 0.05, side * 0.33), Geo.EDGE)
		Geo.box(frame, Vector3(0.047, 0.032, 0.68), Vector3(side * 0.262, 0.17, 0), Geo.ORANGE)
		for end: int in [-1, 1]:
			Geo.drum(frame, 0.028, 0.065, Vector3(side * 0.18, -0.022, end * 0.23), Geo.EDGE)
	Geo.batch_static(frame)

# A vehicle load uses the recipe and identity of its original mount.
func _wreck_load() -> void:
	packed = true
	bundle = Geo.group(self, Vector3.ZERO, "Load")
	shell.reparent(bundle, false)
	var body := ModularObject.art_root(shell, data)
	Geo.box(body, Vector3(0.58, 0.09, 0.71), Vector3(0, -0.095, 0), Geo.DARK)
	if data.electronics > 0:
		for i in 3:
			Geo.drum(body, 0.095, 0.55, Vector3(0, 0.043, 0.19 * (i - 1)), "258882", Vector3(0, 0, 90))
		Geo.box(body, Vector3(0.43, 0.03, 0.41), Vector3(0, 0.14, 0), Geo.STEEL)
	else:
		for i in 3:
			Geo.box(body, Vector3(0.55, 0.052, 0.65), Vector3(0, -0.022 + i * 0.077, 0), data.paint)
	for side: int in [-1, 1]:
		Geo.box(body, Vector3(0.059, 0.32, 0.716), Vector3(side * 0.22, 0.021, 0), Geo.ORANGE)
		Geo.box(body, Vector3(0.073, 0.019, 0.074), Vector3(side * 0.22, 0.19, 0), Geo.STEEL)
	Geo.box(body, Vector3(0.35, 0.02, 0.14), Vector3(0, 0.17, 0), Geo.DARK)
	var tag := Geo.label(body, data.part_id.left(8).to_upper(), Vector3(0, 0.182, 0), 0.054, Geo.LIGHT)
	tag.rotation.x = -PI / 2
	var box := BoxShape3D.new()
	box.size = data.size
	shape.shape = box
	if data.electronics > 0:
		shell.position.y = -0.025 * body.scale.y
	else:
		shape.position.y = 0.025

# The frame has its own skirting collider. Keep the service openings clear.
func _frame_collision(symbol: String) -> void:
	if data.art.has_method("frame_sections"):
		var sections: Array[AABB]
		if symbol == "dishwasher":
			sections = data.art.frame_sections(data)
		elif symbol in ["microwave", "refrigerator"]:
			sections = data.art.frame_sections(symbol)
		else:
			sections = data.art.frame_sections()
		for section: AABB in sections:
			_section(section.size, section.get_center())
	elif symbol in ["washer", "dryer"]:
		for rail: AABB in data.cradle:
			_section(rail.size, rail.get_center())
		for x: float in [-0.444, 0.444]:
			for z: float in [-0.427, 0.418]:
				_section(Vector3(0.034, 0.905, 0.034), Vector3(x, 0.48, z))
	else:
		for x: float in [-0.489, 0.489]:
			_section(Vector3(0.022, 0.42, 0.46), Vector3(x, 0.235, -0.01))
		_section(Vector3(0.958, 0.42, 0.018), Vector3(0, 0.235, -0.238))
		_section(Vector3(0.288, 0.42, 0.044), Vector3(0.352, 0.235, 0.201))
		_section(Vector3(0.66, 0.018, 0.39), Vector3(-0.142, 0.211, -0.005))
		_section(Vector3(0.704, 0.204, 0.025), Vector3(-0.144, 0.343, 0.19))

func _module_joint(point: Vector3, screw: bool, hardware: Dictionary) -> void:
	var axis := Vector3(90, 0, 0)
	var diameter: float = hardware.diameter * (1.25 if screw else 1.0)
	var height: float = hardware.height
	var target: float = maxf(hardware.target, diameter) if screw else hardware.target
	var normal := Vector3.BACK
	if data.get("edge_screws", false):
		normal = Vector3.UP * signf(point.y)
		point = Vector3(point.x, normal.y * data.size.y * 0.5, 0)
	# Library components already include the threaded seat on their sleeve.
	if not data.has("module"):
		Geo.drum(shell, diameter * 0.63, 0.003, point + normal * 0.0015, Geo.DARK, axis if normal.z else Vector3.ZERO, 12)
	var seat := point + normal * (0.003 + height * 0.5)
	var head := Geo.group(self, seat, "Screw" if screw else "Bolt")
	Geo.drum(head, diameter * 0.5, height, Vector3.ZERO, "bfc7cb" if screw else Geo.ORANGE, axis, 12 if screw else 6)
	var mark := Vector3(0, 0, height * 0.5)
	Geo.box(head, Vector3(diameter * 0.7, 0.003, 0.002), mark, Geo.LIGHT, false, Vector3.ZERO, true)
	if screw:
		Geo.box(head, Vector3(0.003, diameter * 0.7, 0.002), mark, Geo.LIGHT, false, Vector3.ZERO, true)
	_add_socket(head, seat, Vector3(target, target, height + 0.006))
	if data.get("edge_screws", false):
		sockets.back().rotation.x = -normal.y * PI / 2

func _appliance_joint(point: Vector3, connection: String) -> void:
	var axis := Vector3(90, 0, 0)
	var screw := connection == "screw"
	var color := "bfc7cb" if screw else Geo.ORANGE
	Geo.drum(shell, 0.065, 0.012, point + Vector3.BACK * 0.006, Geo.DARK, axis, 12)
	Geo.drum(shell, 0.024, 0.015, point + Vector3.BACK * 0.008, "171a1c", axis, 8)
	var head := Geo.group(self, point + Vector3.BACK * 0.028, "Screw" if screw else "Bolt")
	Geo.drum(head, 0.066 if screw else 0.053, 0.03, Vector3.ZERO, color, axis, 12 if screw else 6)
	if screw:
		Geo.drum(head, 0.046, 0.034, Vector3.ZERO, "68747a", axis, 12)
		Geo.box(head, Vector3(0.012, 0.058, 0.008), Vector3(0, 0, 0.019), Geo.LIGHT, false, Vector3.ZERO, true)
	Geo.box(head, Vector3(0.058, 0.012, 0.008), Vector3(0, 0, 0.019), Geo.LIGHT if screw else "ffe0a2", false, Vector3.ZERO, true)
	_add_socket(head, point + Vector3.BACK * 0.033, Vector3(0.14, 0.14, 0.066) if screw else Vector3(0.128, 0.128, 0.066))

func _washer(point: Vector3, normal: Vector3) -> void:
	var axis := Vector3(90, 0, 0)
	Geo.drum(shell, 0.132, 0.055, point + normal * 0.027, Geo.DARK, axis)
	Geo.drum(shell, 0.054, 0.058, point + normal * 0.03, Geo.RUBBER, axis)

func _sheet_bolt(point: Vector3) -> void:
	# Compact hardware fits the flange at both ends of a full-height sheet.
	# The lower angle bracket seats the sheet against the recessed beam.
	if point.y < 0:
		Geo.box(shell, Vector3(0.156, 0.16, 0.04), Vector3(point.x, point.y, -point.z - 0.02), Geo.STEEL)
	var axis := Vector3(90, 0, 0)
	Geo.drum(shell, 0.087, 0.042, point + Vector3.BACK * 0.032, Geo.DARK, axis, 12)
	var head := Geo.group(self, point, "Bolt")
	Geo.drum(head, 0.073, 0.05, Vector3.ZERO, "f49829", axis, 6)
	Geo.box(head, Vector3(0.083, 0.016, 0.009), Vector3(0, 0, 0.026), "ffdf85", false, Vector3.ZERO, true)
	_add_socket(head, point + Vector3.BACK * 0.06, Vector3(0.18, 0.17, 0.12))

func _plate_bolt(point: Vector3) -> void:
	# Each plate owns half the flange. Leave a gap between adjacent washers
	# and keep the socket flush so walking across the seam stays smooth.
	var axis := Vector3(90, 0, 0)
	Geo.drum(shell, 0.054, 0.009, point + Vector3.BACK * 0.011, Geo.DARK, axis, 12)
	var head := Geo.group(self, point + Vector3.BACK * PLATE_BOLT_SEAT, "Bolt")
	Geo.drum(head, 0.044, 0.018, Vector3.ZERO, "f49829", axis, 6)
	Geo.box(head, Vector3(0.054, 0.012, 0.004), Vector3(0, 0, 0.01), "ffdf85", false, Vector3.ZERO, true)
	_add_socket(head, point - Vector3.BACK * 0.006, Vector3(0.11, 0.11, 0.012))

func _bolt(point: Vector3) -> void:
	var axis := Vector3(90, 0, 0)
	_washer(point, Vector3.BACK)
	var screw: bool = data.connections[bolts.size()] == "screw"
	var head := Geo.group(self, point + Vector3.BACK * 0.084, "Screw" if screw else "Bolt")
	if screw:
		Geo.drum(head, 0.131, 0.052, Vector3.ZERO, "bfc7cb", axis, 16)
		Geo.drum(head, 0.098, 0.062, Vector3.ZERO, "68747a", axis, 16)
		for angle: int in [0, 90]:
			Geo.box(head, Vector3(0.115, 0.022, 0.009), Vector3(0, 0, 0.035), Geo.LIGHT,
					false, Vector3(0, 0, angle), true)
		if data.get("partition", false):
			# One socket spans both heads and the solid wall between them.
			# The nearest camera hit on either face turns the same joint.
			_washer(Vector3(point.x, point.y, -point.z), Vector3.FORWARD)
			Geo.batch_static(head)
			var reverse := head.duplicate() as Node3D
			add_child(reverse)
			reverse_heads.append(reverse)
			_add_socket(head, Vector3(point.x, point.y, 0), Vector3(0.264, 0.264, data.size.z + 0.26))
		else:
			_add_socket(head, point + Vector3.BACK * 0.065, Vector3(0.264, 0.264, 0.13))
		return
	var seized: bool = data.connections[bolts.size()] == "seized"
	Geo.drum(head, 0.112, 0.065, Vector3.ZERO, "209d9d" if seized else "f49829", axis, 6)
	Geo.drum(head, 0.066, 0.074, Vector3.ZERO, Geo.DARK, axis, 6)
	Geo.box(head, Vector3(0.12, 0.025, 0.017), Vector3(0, 0, 0.043), Geo.LIGHT if seized else "ffdf85", false, Vector3.ZERO, true)
	if seized:
		Geo.box(head, Vector3(0.025, 0.12, 0.017), Vector3(0, 0, 0.044), Geo.LIGHT, false, Vector3.ZERO, true)
	_add_socket(head, point + Vector3.BACK * 0.065, Vector3(0.21, 0.21, 0.13))

func _add_socket(head: Node3D, center: Vector3, size: Vector3) -> void:
	# Each screw rotates independently. Only its own rings and markings
	# share a draw, leaving its pivot and collision socket untouched.
	if head.get_child_count() >= 3:
		Geo.batch_static(head)
	bolts.append(head)
	var socket := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	socket.shape = box
	socket.position = center
	add_child(socket)
	sockets.append(socket)

func update_bolt(index: int, amount: float) -> void:
	var head := bolts[index]
	head.visible = amount < 1.0
	sockets[index].disabled = not head.visible
	if data.connections[index] == "steel":
		return
	head.rotation.z = amount * TAU * 2.0
	if data.has("hardware"):
		var height: float = data.hardware.height
		if data.get("edge_screws", false):
			var side := signf(head.position.y)
			head.basis = Basis(Vector3.RIGHT, -side * PI / 2) * Basis(Vector3.BACK, amount * TAU * 2.0)
			head.position.y = side * (data.size.y * 0.5 + 0.003 + height * (0.5 + amount * 0.75))
			sockets[index].position = head.position
			return
		head.position.z = data.size.z * 0.5 + 0.003 + height * (0.5 + amount * 0.75)
		sockets[index].position.z = head.position.z
		return
	if roof_plate:
		head.position.z = data.size.z * 0.5 + PLATE_BOLT_SEAT + amount * 0.012
		return
	var seat := 0.084 if large_fasteners else 0.028
	head.position.z = data.size.z * 0.5 + seat + amount * 0.035
	if not reverse_heads.is_empty():
		var reverse := reverse_heads[index]
		reverse.visible = head.visible
		reverse.basis = Basis(Vector3.UP, PI) * head.basis
		reverse.position.z = -head.position.z
	if not large_fasteners:
		sockets[index].position.z = head.position.z + 0.005

func toggle_door() -> String:
	if door_moving:
		return ""
	var closed := Transform3D(data.basis, data.center)
	# Check the full outward swing, including the doorway on closing.
	var sweep := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	var width: float = data.size.x
	box.size = Vector3(width - 0.02, 2.64, width + 0.16)
	sweep.shape = box
	sweep.transform = closed.translated_local(Vector3(0, 0, width * 0.5))
	sweep.collision_mask = 7
	sweep.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(sweep, 1).is_empty():
		return "Clear the door's swing"
	var side := 1.0 if data.get("right_hinge", false) else -1.0
	var hinge := Vector3(side * (width * 0.5 - 0.05), 0, 0.06)
	var angle := side * PI / 2 if door_open else 0.0
	door_open = not door_open
	door_moving = true
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(yaw: float):
		var turn := Basis(Vector3.UP, yaw)
		global_transform = closed * Transform3D(turn, hinge - turn * hinge),
		angle, side * PI / 2 if door_open else 0.0, 0.32)
	tween.tween_callback(func(): door_moving = false)
	return ""

func bolt_at(hit: Vector3) -> int:
	if door_open or door_moving:
		return -1
	if not packed:
		var point := to_local(hit)
		if data.get("edge_screws", false):
			for i in bolts.size():
				if bolts[i].visible and point.distance_to(bolts[i].position) <= maxf(data.hardware.target * 0.6, data.hardware.diameter * 0.625 if data.connections[i] == "screw" else 0.0):
					return i
			return -1
		if not reverse_heads.is_empty():
			point.z = absf(point.z)
		if point.z >= data.size.z * 0.5 - 0.005:
			for i in bolts.size():
				var offset := point - bolts[i].position
				var radius := 0.18 if large_fasteners else 0.092
				if data.has("hardware"):
					radius = data.hardware.target * 0.5
					# Glancing rays can strike the panel immediately beside a
					# small socket before they reach the screw head.
					if data.connections[i] == "screw":
						radius = maxf(radius, 0.04)
				if data.connections[i] == "screw":
					radius = maxf(radius, data.hardware.diameter * 0.625 if data.has("hardware") else (0.132 if large_fasteners else 0.066))
				if roof_plate:
					radius = PLATE_BOLT_RADIUS
				if bolts[i].visible and Vector2(offset.x, offset.y).length() < radius:
					return i
	return -1

func loose_size() -> Vector3:
	return (shape.shape as BoxShape3D).size if _keeps_size() else Vector3.ZERO

func _keeps_size() -> bool:
	return ScrapLine.portable(data) or Slots.accepts(data) or data.has("footprint")

func _pack_device() -> void:
	# Lay the broad face up. Include the uprights of a frame whose origin
	# is at its foot. Only rotate and translate the original geometry.
	var bounds := AABB(-data.size * 0.5, data.size)
	for section in wall_sections:
		var size := (section.shape as BoxShape3D).size
		bounds = bounds.merge(AABB(section.position - size * 0.5, size))
	var turn := Slots.flat_basis(bounds.size)
	shell.transform = Transform3D(turn, -(turn * bounds.get_center()))
	for section in rim_sections:
		section.transform = shell.transform * section.transform
	var box := BoxShape3D.new()
	box.size = (shell.transform * bounds).size
	shape.shape = box

func pack() -> void:
	if packed:
		return
	packed = true
	shell.transform = Transform3D.IDENTITY
	shape.transform = Transform3D.IDENTITY
	for section in wall_sections:
		section.disabled = true
	shape.disabled = not rim_sections.is_empty()
	bundle = Geo.group(self, Vector3.ZERO, "Load")
	shell.reparent(bundle, false)
	if _keeps_size():
		_pack_device()
		return
	# Band bulky salvage onto a compact skidded pallet for the narrow aisle.
	shell.scale = Vector3.ONE * (0.73 / data.size[data.size.max_axis_index()])
	var flat: bool = data.kind == "stairs" or (data.kind == "roof" and not data.get("upper", false) and not data.has("frame_slot"))
	if not flat:
		shell.rotation.x = -PI / 2
	var height: float = (data.size.y if flat else data.size.z) * shell.scale.y
	shell.position.y = height / 2 - 0.06
	if data.kind == "cable":
		$FarBracket.disabled = true
		shell.hide()
		data.art.coil(bundle)
		height = 0.23
	Geo.box(bundle, Vector3(0.59, 0.08, 0.74), Vector3(0, -0.1, 0), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(bundle, Vector3(0.61, 0.021, 0.05), Vector3(0, height - 0.04, side * 0.18), Geo.ORANGE)
		Geo.box(bundle, Vector3(0.04, 0.11, 0.74), Vector3(0.28 * side, -0.08, 0), Geo.ORANGE)
	var box := BoxShape3D.new()
	box.size = Vector3(0.62, height + 0.13 + roof_trim_height * shell.scale.y, 0.75)
	shape.shape = box
	shape.position.y = box.size.y / 2 - 0.14
