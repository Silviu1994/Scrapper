class_name ScrapComponent
extends RigidBody3D

const Slots := preload("res://scripts/factory/workshop_slots.gd")

const PLATE_BOLT_SEAT := 0.024
const WOOD_SCREW_SEAT := 0.007
const BOLT_SEAT := 0.03
const PLATE_BOLT_RADIUS := 0.058
# Frames, pipes and screens. Their art gives the collision, so what is inside stays in reach.
const OPEN_FRAMES := ["leg_frame", "tube_frame", "tap", "glass_screen", "shower_pipe", "cupboard_box"]

# One body per component, frozen while mounted. Small shapes on the same
# body make the protruding heads accessible even from a steep angle.
var id: String
var bolts: Array[Node3D] = []
var sockets: Array[CollisionShape3D] = []
var rear_bolts: Array[Node3D] = []
var rear_sockets: Array[CollisionShape3D] = []
var _siding_covers := false
var _inside_covers := true
var data: Dictionary
var packed := false
var door_open := false
var door_moving := false
var bundle: Node3D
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
	position = spec.center
	basis = spec.basis
	var size: Vector3 = spec.size
	var face := seat_plane(spec)
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	if spec.get("module", "") in OPEN_FRAMES:
		# Leave the space between the legs open.
		shape.disabled = true
		for section: AABB in spec.art.collision(spec):
			_section(section.size, section.get_center())
	elif spec.art.has_method("part_sections"):
		# Hollow parts: solid only where the art says there is steel.
		shape.disabled = true
		for section: AABB in spec.art.part_sections(spec):
			_section(section.size, section.get_center())
	elif spec.has("brackets"):
		# The television case is as big as the set. Only its walls are solid.
		shape.disabled = spec.map_symbol == "television"
		_frame_collision(spec.map_symbol)
	elif spec.get("setback", 0.0) > 0.0:
		_section(Vector3(size.x, size.y, spec.setback), Vector3(0, 0, -(size.z + spec.setback) * 0.5))
	elif spec.has("porthole"):
		shape.disabled = true
		rim_sections = preload("res://scripts/salvage/porthole_panel.gd").add_collision(self, spec)
	elif spec.has("opening"):
		_wall_opening(size, spec.opening, spec.opening_y)
	large_fasteners = spec.get("large_fasteners", false)
	roof_plate = spec.kind == "roof" and spec.has("frame_slot")
	var body := ModularObject.build_art(shell, spec)
	if body != shell:
		Geo.batch_static(body)
	var already_loose := line.detached(id)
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
			if spec.has("inner_cover"):
				_sheet_nut(point)
		elif roof_plate:
			_plate_bolt(point)
		elif large_fasteners:
			_bolt(point)
		elif spec.kind in ["lining", "slope", "ridge", "siding", "porch", "flat_skin", "flat_ridge", "flat_flashing"]:
			_wood_screw(point)
		else:
			_appliance_joint(point, spec.connections[i])
		update_bolt(i, 1.0 if already_loose else line.progress(id, i))
	# Art that merges its own shapes, fastener heads included, does it here.
	if spec.art.has_method("finish"):
		spec.art.finish(self)
	Geo.batch_static(shell)
	if spec.art.has_method("sync_assembly"):
		_sync_recipe_art(line)
		line.state.inventory_changed.connect(_sync_recipe_art.bind(line))
	# Large shells cast the building silhouette. Skip tiny trim and hardware
	# in the directional light's shadow cascades.
	# The generated bays use 26.4 cm backing washers and 22.4 cm bolt
	# heads. Cull the whole joint with its markings on distant facades.
	var detail_size := 0.28 if spec.has("footprint") else 0.21
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var extent := mesh.get_aabb().size
		# Keep the shells visible across the yard. Cull tiny fittings well
		# beyond tool range, with a margin to avoid flicker at the boundary.
		if extent[extent.max_axis_index()] < detail_size and mesh.visibility_range_end == 0.0:
			mesh.visibility_range_end = 12.0
			mesh.visibility_range_end_margin = 1.0
		# Wall sheets keep daylight out of the room. Only their thin trim is skipped.
		var flush_trim: bool = spec.has("footprint") and spec.kind == "wall" and extent.z < 0.1
		if spec.get("module", "") in OPEN_FRAMES or spec.get("material", "") == "ceramic":
			continue
		if spec.get("ground", false) or flush_trim or extent.x * extent.y + extent.x * extent.z + extent.y * extent.z < 0.4:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if spec.has("under"):
		var shaded := find_children("*", "GeometryInstance3D", true, false).filter(
				func(mesh: GeometryInstance3D) -> bool: return mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_sync_cover(line, shaded)
		line.state.inventory_changed.connect(_sync_cover.bind(line, shaded))
	if spec.has("behind"):
		# Wool only shows once there is a way into the cavity.
		for mesh: GeometryInstance3D in shell.find_children("*", "GeometryInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sync_insulation(line)
		line.state.inventory_changed.connect(_sync_insulation.bind(line))
	if spec.has("inner_cover"):
		_sync_inside(line)
		line.state.inventory_changed.connect(_sync_inside.bind(line))
	if spec.get("map_symbol", "") in ["washer", "dryer"] and spec.get("module", "") == "drum":
		_sync_laundry_drive(line)
		line.state.inventory_changed.connect(_sync_laundry_drive.bind(line))

func _sync_recipe_art(line: ScrapLine) -> void:
	data.art.sync_assembly(self, line)

# Toggle the drum-owned belt when it slips off the motor pinion.
func _sync_laundry_drive(line: ScrapLine) -> void:
	var motor: String = data.object_id + "/motor"
	var mounted := (not line.detached(motor) or motor in line.ready) and (not line.detached(id) or id in line.ready)
	(shell.get_node("DriveBelt") as Node3D).visible = mounted
	(shell.get_node("SlackBelt") as Node3D).visible = not mounted

func _sync_insulation(line: ScrapLine) -> void:
	shell.visible = not line.installed(id) or line.insulation_exposed(data)

func _sync_inside(line: ScrapLine) -> void:
	_inside_covers = data.inner_cover.any(line.installed)
	for i in rear_bolts.size():
		_sync_fastener(i, line.progress(id, i))

# The bolts of a sheet behind siding are neither drawn nor hit, and the siding casts the shadow for both.
func _sync_cover(line: ScrapLine, shaded: Array) -> void:
	_siding_covers = line.installed(data.under)
	for i in bolts.size():
		_sync_fastener(i, line.progress(id, i))
	for mesh: GeometryInstance3D in shaded:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _siding_covers else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _sync_fastener(index: int, amount: float) -> void:
	bolts[index].visible = not _siding_covers and amount < 1.0
	sockets[index].disabled = not bolts[index].visible
	if index < rear_bolts.size():
		rear_bolts[index].visible = not _inside_covers and amount < 1.0
		rear_sockets[index].disabled = not rear_bolts[index].visible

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
	else:
		for rail: AABB in data.cradle:
			_section(rail.size, rail.get_center())
		for x: float in [-0.444, 0.444]:
			for z: float in [-0.427, 0.418]:
				if symbol in ["washer", "dryer"] and x > 0 and z < 0:
					# The rear post has an open wrench notch next to the motor.
					_section(Vector3(0.034, 0.067, 0.034), Vector3(x, 0.066, z))
					_section(Vector3(0.012, 0.071, 0.034), Vector3(0.456, 0.135, z))
					_section(Vector3(0.034, 0.755, 0.034), Vector3(x, 0.548, z))
				else:
					_section(Vector3(0.034, 0.905, 0.034), Vector3(x, 0.48, z))

# The plane the fastener heads sit on.
static func seat_plane(spec: Dictionary) -> float:
	return spec.size.z * 0.5 - spec.get("seat_depth", 0.0)

func _module_joint(point: Vector3, screw: bool, hardware: Dictionary) -> void:
	var axis := Vector3(90, 0, 0)
	var diameter: float = hardware.diameter * (1.25 if screw else 1.0)
	var height: float = hardware.height
	var target: float = maxf(hardware.target, diameter) if screw else hardware.target
	var normal := Vector3.BACK
	if data.get("edge_screws", false):
		normal = Vector3.UP * signf(point.y)
		point = Vector3(point.x, normal.y * data.rim, 0)
	# Library components already include the threaded seat on their sleeve.
	if not data.has("module"):
		Geo.drum(shell, diameter * 0.63, 0.003, point + normal * 0.0015, Geo.DARK, axis if normal.z else Vector3.ZERO, 12)
	var seat := point + normal * (0.003 + height * 0.5)
	var head := Geo.group(self, seat, "Screw" if screw else "Bolt")
	if screw:
		Geo.drum(head, diameter * 0.5, height, Vector3.ZERO, "bfc7cb", axis, 12)
		var mark := Vector3(0, 0, height * 0.5)
		Geo.box(head, Vector3(diameter * 0.7, 0.003, 0.002), mark, Geo.LIGHT)
		Geo.box(head, Vector3(0.003, diameter * 0.7, 0.002), mark, Geo.LIGHT)
	else:
		_hex_head(head, diameter * 0.5, height)
	_add_socket(head, seat, Vector3(target, target, height + 0.006))
	if data.get("edge_screws", false):
		sockets.back().rotation.x = -normal.y * PI / 2

func _appliance_joint(point: Vector3, connection: String) -> void:
	var axis := Vector3(90, 0, 0)
	var screw := connection == "screw"
	Geo.drum(shell, 0.065 if screw else 0.042, 0.012, point + Vector3.BACK * 0.006, Geo.DARK, axis, 12)
	Geo.drum(shell, 0.024 if screw else 0.016, 0.015, point + Vector3.BACK * 0.008, "171a1c", axis, 8)
	var head := Geo.group(self, point + Vector3.BACK * 0.028, "Screw" if screw else "Bolt")
	if screw:
		Geo.drum(head, 0.066, 0.03, Vector3.ZERO, "bfc7cb", axis, 12)
		Geo.drum(head, 0.046, 0.034, Vector3.ZERO, "68747a", axis, 12)
		Geo.box(head, Vector3(0.012, 0.058, 0.008), Vector3(0, 0, 0.019), Geo.LIGHT)
		Geo.box(head, Vector3(0.058, 0.012, 0.008), Vector3(0, 0, 0.019), Geo.LIGHT)
	else:
		_hex_head(head, 0.034, 0.026)
	_add_socket(head, point + Vector3.BACK * 0.033, Vector3(0.14, 0.14, 0.066) if screw else Vector3(0.128, 0.128, 0.066))

# A plain countersunk screw in a cup washer, flush with the boards. The socket
# stays much larger than the head so that it is easy to aim at.
func _wood_screw(point: Vector3) -> void:
	var axis := Vector3(90, 0, 0)
	Geo.drum(shell, 0.031, 0.004, point + Vector3.BACK * 0.002, Geo.DARK, axis, 16)
	var head := Geo.group(self, point + Vector3.BACK * WOOD_SCREW_SEAT, "Screw")
	Geo.drum(head, 0.023, 0.006, Vector3.ZERO, Geo.EDGE, axis, 16)
	for arm: Vector3 in [Vector3(0.028, 0.006, 0.001), Vector3(0.006, 0.028, 0.001)]:
		Geo.box(head, arm, Vector3.BACK * 0.0032, Geo.DARK)
	if is_deck():
		# Level with the boards, so that nobody trips on it.
		_add_socket(head, point - Vector3.BACK * 0.006, Vector3(0.14, 0.14, 0.012))
		return
	_add_socket(head, point + Vector3.BACK * 0.033, Vector3(0.14, 0.14, 0.066))

func _sheet_bolt(point: Vector3) -> void:
	# Compact hardware fits the flange at both ends of a full-height sheet.
	# The lower angle bracket seats the sheet against the recessed beam.
	if point.y < 0:
		Geo.box(shell, Vector3(0.156, 0.16, 0.04), Vector3(point.x, point.y, -point.z - 0.02), Geo.STEEL)
	_washer(point, 0.058)
	var head := Geo.group(self, point + Vector3.BACK * BOLT_SEAT, "Bolt")
	_hex_head(head, 0.045, 0.035)
	# A sheet high on a wall keeps its bolts shallow, so that a ladder can pass them.
	_add_socket(head, point + Vector3.BACK * 0.06, Vector3(0.18, 0.17, data.get("socket_depth", 0.12)))

func _sheet_nut(point: Vector3) -> void:
	var back := Vector3(point.x, point.y, -point.z - 0.022)
	if point.y > 0.0:
		# A folded tab drops from the upper beam to the through-bolt.
		Geo.box(shell, Vector3(0.156, 0.2, 0.04), back + Vector3.UP * 0.06, Geo.STEEL)
	var nut := Geo.group(self, back + Vector3.FORWARD * BOLT_SEAT, "Nut")
	nut.rotation.y = PI
	_hex_head(nut, 0.045, 0.035)
	rear_bolts.append(nut)
	rear_sockets.append(_socket(nut.position, Vector3(0.18, 0.17, 0.06)))

func _plate_bolt(point: Vector3) -> void:
	# Each plate owns half the flange. Leave a gap between adjacent washers
	# and keep the socket flush so walking across the seam stays smooth.
	var axis := Vector3(90, 0, 0)
	Geo.drum(shell, 0.042, 0.009, point + Vector3.BACK * 0.011, Geo.DARK, axis, 12)
	var head := Geo.group(self, point + Vector3.BACK * PLATE_BOLT_SEAT, "Bolt")
	_hex_head(head, 0.032, 0.018)
	_add_socket(head, point - Vector3.BACK * 0.006, Vector3(0.11, 0.11, 0.012))

func _bolt(point: Vector3) -> void:
	_washer(point, 0.075)
	var head := Geo.group(self, point + Vector3.BACK * BOLT_SEAT, "Bolt")
	_hex_head(head, 0.06, 0.035)
	_add_socket(head, point + Vector3.BACK * 0.065, Vector3(0.21, 0.21, 0.13))

func _washer(point: Vector3, radius: float) -> void:
	Geo.drum(shell, radius, 0.012, point + Vector3.BACK * 0.006, Geo.DARK, Vector3(90, 0, 0), 16)

# A plain steel hexagon. The dimple in its middle keeps it from reading as a disc.
func _hex_head(head: Node3D, radius: float, height: float) -> void:
	var axis := Vector3(90, 0, 0)
	Geo.drum(head, radius, height, Vector3.ZERO, Geo.EDGE, axis, 6)
	Geo.drum(head, radius * 0.45, height + 0.004, Vector3.ZERO, Geo.STEEL, axis, 12)

func _add_socket(head: Node3D, center: Vector3, size: Vector3) -> void:
	# Each screw rotates independently. Only its own rings and markings
	# share a draw, leaving its pivot and collision socket untouched.
	if head.get_child_count() >= 3 and not data.art.has_method("finish"):
		Geo.batch_static(head)
	bolts.append(head)
	sockets.append(_socket(center, size))

func _socket(center: Vector3, size: Vector3) -> CollisionShape3D:
	var socket := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	socket.shape = box
	socket.position = center
	add_child(socket)
	return socket

func update_bolt(index: int, amount: float) -> void:
	var head := bolts[index]
	_sync_fastener(index, amount)
	if index < rear_bolts.size():
		var nut := rear_bolts[index]
		nut.rotation.z = -amount * TAU * 2.0
		nut.position.z = -seat_plane(data) - 0.022 - BOLT_SEAT - amount * 0.035
		rear_sockets[index].position.z = nut.position.z
	if data.connections[index] == "steel":
		return
	head.rotation.z = amount * TAU * 2.0
	# Only the head moves out. Its socket stays where the screw started, so a view held still keeps it.
	if data.has("hardware"):
		var height: float = data.hardware.height
		if data.get("edge_screws", false):
			var side := signf(head.position.y)
			head.basis = Basis(Vector3.RIGHT, -side * PI / 2) * Basis(Vector3.BACK, amount * TAU * 2.0)
			head.position.y = side * (data.rim + 0.003 + height * (0.5 + amount * 0.75))
			return
		head.position.z = seat_plane(data) + 0.003 + height * (0.5 + amount * 0.75)
		return
	if roof_plate:
		head.position.z = data.size.z * 0.5 + PLATE_BOLT_SEAT + amount * 0.012
		return
	if data.kind == "porch":
		head.position.z = seat_plane(data) + WOOD_SCREW_SEAT + amount * 0.035
		return
	var seat := BOLT_SEAT if large_fasteners else WOOD_SCREW_SEAT if data.kind in ["lining", "slope", "ridge", "siding"] else 0.028
	var face := seat_plane(data) if data.kind == "slope" else float(data.size.z) * 0.5
	head.position.z = face + seat + amount * 0.035
	if not large_fasteners:
		# A shallow socket is measured from the sheet, the others from the screw at its start.
		sockets[index].position.z = (data.size.z * 0.5 if data.has("socket_depth") else face) + seat + 0.005

# Boards that people and loads can stand on.
func is_deck() -> bool:
	return data.get("deck", false) and not packed

func toggle_door() -> String:
	if door_moving or packed:
		return ""
	var closed := Transform3D(data.basis, data.center)
	var width: float = data.size.x
	var side := 1.0 if data.get("right_hinge", false) else -1.0
	var hinge: Vector3 = data.get("house_hinge", Vector3(side * (width * 0.5 - 0.05), 0, 0.06))
	if data.has("house_hinge"):
		if _house_door_blocked(closed, hinge, side):
			return "Clear the door's swing"
	elif _frame_door_blocked(closed):
		return "Clear the door's swing"
	var angle := side * PI / 2 if door_open else 0.0
	door_open = not door_open
	door_moving = true
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(yaw: float): global_transform = _door_pose(closed, hinge, yaw),
		angle, side * PI / 2 if door_open else 0.0, 0.32)
	tween.tween_callback(func(): door_moving = false)
	return ""

static func _door_pose(closed: Transform3D, hinge: Vector3, yaw: float) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw)
	return closed * Transform3D(turn, hinge - turn * hinge)

func _house_door_blocked(closed: Transform3D, hinge: Vector3, side: float) -> bool:
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.collision_mask = 7
	sweep.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	sweep.shape = box
	for section: AABB in data.art.part_sections(data):
		box.size = section.size - Vector3.ONE * 0.004
		for step in range(25):
			var pose := _door_pose(closed, hinge, side * PI * float(step) / 48.0)
			sweep.transform = pose.translated_local(section.get_center())
			if not space.intersect_shape(sweep, 1).is_empty():
				return true
	return false

func _frame_door_blocked(closed: Transform3D) -> bool:
	# Check the full outward swing, including the doorway on closing.
	var sweep := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	var width: float = data.size.x
	# An inner door fills the gap up to the lining, so its sweep passes the screw heads beside it.
	# A front door under a porch roof is lower than the others.
	var tall: float = 2.64 if data.size.y > 2.5 else data.size.y - 0.36
	box.size = Vector3(width - (0.25 if data.get("inner_door", false) else 0.02), tall, width + 0.16)
	sweep.shape = box
	sweep.transform = closed.translated_local(Vector3(0, 0, width * 0.5))
	sweep.collision_mask = 7
	sweep.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(sweep, 1).is_empty()

func fastener_head(index: int, from: Vector3) -> Node3D:
	if not rear_bolts.is_empty() and to_local(from).z < -data.size.z * 0.5:
		return rear_bolts[index]
	return bolts[index]

func bolt_at(hit: Vector3, from_inside := false) -> int:
	if door_open or door_moving:
		return -1
	if not packed:
		var point := to_local(hit)
		if data.get("edge_screws", false):
			for i in bolts.size():
				if bolts[i].visible and point.distance_to(sockets[i].position) <= maxf(data.hardware.target * 0.6, data.hardware.diameter * 0.625 if data.connections[i] == "screw" else 0.0):
					return i
			return -1
		var heads := rear_bolts if from_inside else bolts
		if point.z * (-1.0 if from_inside else 1.0) >= seat_plane(data) - 0.005:
			for i in heads.size():
				var offset := point - heads[i].position
				var radius := 0.18 if large_fasteners else 0.092
				if data.has("hardware"):
					radius = data.hardware.target * 0.5
					# Glancing rays can strike the panel immediately beside a
					# small socket before they reach the screw head.
					if data.connections[i] == "screw":
						radius = maxf(radius, 0.04)
				if data.connections[i] == "screw":
					radius = maxf(radius, data.hardware.diameter * 0.625 if data.has("hardware") else 0.066)
				if roof_plate:
					radius = PLATE_BOLT_RADIUS
				if heads[i].visible and Vector2(offset.x, offset.y).length() < radius:
					return i
	return -1

func loose_size() -> Vector3:
	return (shape.shape as BoxShape3D).size if _keeps_size() else Vector3.ZERO

func _keeps_size() -> bool:
	return ScrapLine.portable(data) or Slots.accepts(data) or data.has("footprint")

func _pack_device() -> void:
	if data.art.has_method("bundle"):
		var stack := BoxShape3D.new()
		stack.size = data.art.bundle(shell, data)
		shape.shape = stack
		Geo.batch_static(shell)
		return
	# Lay the broad face up. Include the uprights of a frame whose origin
	# is at its foot. Only rotate and translate the original geometry.
	var bounds := AABB(-data.size * 0.5, data.size)
	for section in wall_sections:
		var size := (section.shape as BoxShape3D).size
		bounds = bounds.merge(AABB(section.position - size * 0.5, size))
	var turn := Basis.IDENTITY if data.art.has_method("stands_upright") else Slots.flat_basis(bounds.size)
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
	# Art that has pieces belonging to the place takes them off.
	if data.art.has_method("loosen"):
		data.art.loosen(shell)
	shell.reparent(bundle, false)
	if _keeps_size():
		_pack_device()
		return
	# Band bulky salvage onto a compact skidded pallet for the narrow aisle.
	shell.scale = Vector3.ONE * (0.73 / data.size[data.size.max_axis_index()])
	shell.rotation.x = -PI / 2
	var height: float = data.size.z * shell.scale.y
	shell.position.y = height / 2 - 0.06
	Geo.box(bundle, Vector3(0.59, 0.08, 0.74), Vector3(0, -0.1, 0), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(bundle, Vector3(0.61, 0.021, 0.05), Vector3(0, height - 0.04, side * 0.18), Geo.ORANGE)
		Geo.box(bundle, Vector3(0.04, 0.11, 0.74), Vector3(0.28 * side, -0.08, 0), Geo.ORANGE)
	var box := BoxShape3D.new()
	box.size = Vector3(0.62, height + 0.13, 0.75)
	shape.shape = box
	shape.position.y = box.size.y / 2 - 0.14
