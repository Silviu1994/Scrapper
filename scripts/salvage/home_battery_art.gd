extends "res://scripts/salvage/appliance.gd"

const Battery := preload("res://data/vehicles/parts/battery_pack.tres")
const PackArt := preload("res://scripts/vehicles/car_parts_art.gd")
const PackMesh := preload("res://scripts/vehicles/car_mesh.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Tubes := preload("res://scripts/salvage/fridge_interior_art.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")

const PACK := "battery_pack"
const PACK_DEPTH := 0.04
const PACK_PITCH := 0.47
const DOCK_INSULATOR_DEPTH := 0.003
const LOW_BAY := 0.30
const WIDTH := 1.20
const FRONT := 0.182
const BOARD_X := -0.13
const BOARD_DEPTH := -0.115
const ENAMEL := "ead4b5"
const FRAME := "475353"
const ZINC := "9da6a0"
const DARK := "293433"
const ORANGE := "d86427"
const BORE := "252727"
const AXIS := Vector3(90, 0, 0)

static var _enamel := Geo.rust_material(ENAMEL)
static var _orange_wire := Finish.finish(ORANGE, 0.02, 0.46)
static var _black_wire := Finish.finish(BORE, 0.02, 0.49)

@export_range(1, 3) var pack_count := 1:
	set(value):
		pack_count = value
		var height := 0.90 + (value - 1) * PACK_PITCH
		var entries: Array[Dictionary] = [{
			"key": "cover", "panel": "full_sheet", "title": "Enamel service cover",
			"size": Vector3(1.156, height - 0.118, 0.036),
			"center": Vector3(0, height * 0.5 + 0.021, FRONT), "inset": 0.034,
		}]
		for i in value:
			entries.append({"key": "pack_%d" % (i + 1), "module": PACK,
				"center": Vector3(0, LOW_BAY + i * PACK_PITCH, PACK_DEPTH), "requires": ["cover"]})
		entries.append({"key": "board", "module": "motherboard",
			"center": Vector3(BOARD_X, height - 0.178, BOARD_DEPTH), "requires": ["cover"]})
		entries.append({"key": "frame", "kind": "part", "shell_metal": true, "title": "Battery cabinet frame",
			"center": Vector3(0, height * 0.5, -0.01), "size": Vector3(WIDTH, height, 0.38),
			"freestanding": true, "scrap": 4, "scrap_yield": 15})
		assembly = entries

func _component(id: String) -> Dictionary:
	return Battery.definition.duplicate(true) if id == PACK else super._component(id)

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	var prefix := _prefix(instance_id)
	var frame: Dictionary = catalog[prefix + "frame"]
	frame.pack_count = pack_count
	for i in pack_count:
		var spec: Dictionary = catalog[prefix + "pack_%d" % (i + 1)]
		spec.vehicle_part = spec.module
		spec.erase("module")
		spec.no_upgrade = true

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"cover":
			_cover(root, spec.size)
		"frame":
			_frame(root, spec)
		_:
			var turned := Geo.group(root, Vector3.ZERO, "PackServiceFace")
			turned.basis = PackArt.BATTERY_SERVICE_BASIS
			var mesh := PackMesh.new()
			PackArt.draw(mesh, PACK)
			mesh.commit(turned)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.get("vehicle_part", "") == PACK:
		var sections: Array[AABB] = []
		var pose := Transform3D(PackArt.BATTERY_SERVICE_BASIS, Vector3.ZERO)
		for section: AABB in PackArt.sections(PACK):
			sections.append(pose * section)
		return sections
	var size: Vector3 = spec.size
	if spec.key != "frame":
		return [AABB(-size * 0.5, size)]
	var sections: Array[AABB] = []
	for member: Dictionary in _members(size.y, spec.pack_count):
		sections.append(AABB(member.center - _frame_center(size.y) - member.size * 0.5, member.size))
	return sections

static func _frame_center(height: float) -> Vector3:
	return Vector3(0, height * 0.5, -0.01)

static func _member(title: String, size: Vector3, at: Vector3, paint: String) -> Dictionary:
	return {"title": title, "size": size, "center": at, "paint": paint}

# The cabinet is open everywhere the rails, frame and panels leave access.
# These same members supply the collision boxes.
static func _members(height: float, count: int) -> Array[Dictionary]:
	var members: Array[Dictionary] = [
		_member("FloorPlinth", Vector3(1.15, 0.067, 0.36), Vector3(0, 0.0335, -0.012), DARK),
		_member("RearBulkhead", Vector3(1.16, height - 0.064, 0.018), Vector3(0, height * 0.5 + 0.024, -0.191), FRAME),
		_member("EnamelCap", Vector3(WIDTH, 0.035, 0.372), Vector3(0, height - 0.0175, -0.014), ENAMEL),
		_member("ControllerSupport", Vector3(0.56, 0.222, 0.042), Vector3(-0.15, height - 0.178, -0.165), FRAME),
	]
	for side: int in [-1, 1]:
		members.append(_member("EnamelSide", Vector3(0.026, height - 0.09, 0.36),
			Vector3(side * 0.587, height * 0.5 + 0.017, -0.018), ENAMEL))
		members.append(_member("FrontUpright", Vector3(0.055, height - 0.076, 0.041),
			Vector3(side * 0.544, height * 0.5 + 0.017, 0.1465), FRAME))
		for i in count:
			var y := LOW_BAY + i * PACK_PITCH
			members.append(_member("SlideRail", Vector3(0.204, 0.028, 0.315),
				Vector3(side * 0.477, y - 0.203, -0.0175), ZINC))
			members.append(_member("SlideRailUpright", Vector3(0.073, 0.21, 0.042),
				Vector3(side * 0.54, y - 0.10, -0.058), FRAME))
			members.append(_member("ThreadedSeat", Vector3(0.09, 0.056, 0.021),
				Vector3(side * 0.481, y, -0.046), ZINC))
	for i in count:
		var y := LOW_BAY + i * PACK_PITCH
		members.append(_member("ConnectorCrossmember", Vector3(1.139, 0.055, 0.025),
			Vector3(0, y, -0.166), FRAME))
		var dock := _dock(y)
		var connector_depth := 0.124 - DOCK_INSULATOR_DEPTH
		members.append(_member("BusConnector", Vector3(0.118, 0.090, connector_depth),
			dock - Vector3.BACK * (DOCK_INSULATOR_DEPTH + connector_depth * 0.5), DARK))
	return members

static func _dock(y: float) -> Vector3:
	return Vector3(0, y, PACK_DEPTH) + PackArt.BATTERY_SERVICE_BASIS * PackArt.BATTERY_DOCK

static func _box(root: Node3D, title: String, size: Vector3, center: Vector3,
		paint: String, radius := 0.0) -> MeshInstance3D:
	var mesh := Geo.rounded_box(root, size, center, paint, radius) if radius > 0 else Geo.box(root, size, center, paint)
	mesh.name = title
	if paint == ENAMEL:
		mesh.material_override = _enamel
	return mesh

static func _cover(root: Node3D, size: Vector3) -> void:
	_box(root, "RolledEnamelCover", size, Vector3.ZERO, ENAMEL, 0.014)
	_box(root, "Seal", Vector3(size.x - 0.09, size.y - 0.09, 0.006), Vector3(0, 0, -0.016), DARK, 0.002)
	var header := size.y * 0.5 - 0.16
	Sol.badge(root, Vector3(-0.357, header, 0.020), 0.193)
	Geo.label(root, "HOME STORAGE", Vector3(-0.357, header - 0.119, 0.021), 0.017, FRAME)
	_box(root, "InsetIndicator", Vector3(0.214, 0.076, 0.008), Vector3(0.317, header - 0.01, 0.021), DARK, 0.003)
	for i in 3:
		_box(root, "StatusLens", Vector3(0.023, 0.014, 0.003),
			Vector3(0.267 + 0.048 * i, header + 0.005, 0.026), "698980", 0.001)
	Geo.label(root, "STANDBY", Vector3(0.317, header - 0.030, 0.026), 0.012, "ece7d7")
	_box(root, "PullRecess", Vector3(0.16, 0.038, 0.007),
		Vector3(0, -size.y * 0.5 + 0.11, 0.021), DARK, 0.003)
	_box(root, "PullFlange", Vector3(0.145, 0.017, 0.015),
		Vector3(0, -size.y * 0.5 + 0.099, 0.027), ORANGE, 0.004)

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var height: float = spec.size.y
	var count: int = spec.pack_count
	var frame := Geo.group(root, -_frame_center(height), "SteelCabinet")
	for member: Dictionary in _members(height, count):
		var size: Vector3 = member.size
		var tint: String = member.paint
		if tint in [FRAME, ZINC] or member.title == "FloorPlinth":
			tint = Geo.rust(tint, true)
		_box(frame, member.title, size, member.center, tint, minf(0.009, size[size.min_axis_index()] * 0.35))
	for side: int in [-1, 1]:
		for y: float in [0.114, height - 0.072]:
			_bore(frame, Vector3(side * 0.544, y, 0.1675), 0.007)
	for i in count:
		var y := LOW_BAY + i * PACK_PITCH
		for side: int in [-1, 1]:
			_bore(frame, Vector3(side * absf(Battery.definition.points[0].x), y, -0.0345), 0.010)
		var dock := _dock(y)
		_box(frame, "DockInsulator", Vector3(0.096, 0.073, DOCK_INSULATOR_DEPTH),
			dock - Vector3.BACK * DOCK_INSULATOR_DEPTH * 0.5, ORANGE, 0.001)
		for side: int in [-1, 1]:
			var contact := dock + Vector3(side * 0.023, 0, 0.0003)
			_box(frame, "DockContact", Vector3(0.023, 0.039, 0.0015), contact, BORE)
		Geo.label(frame, "%02d" % (i + 1), Vector3(-0.546, y + 0.093, 0.168), 0.022, ENAMEL)
	for point: Vector2 in spec.brackets[0].points:
		var at: Vector3 = spec.brackets[0].pose * Vector3(point.x, point.y, 0)
		at += _frame_center(height)
		Geo.drum(frame, 0.019, 0.025, at - Vector3.BACK * 0.012, Geo.rust(ZINC, true), AXIS, 16)
		_bore(frame, at + Vector3.BACK * 0.001, 0.006)
	_wiring(frame, height, count)

static func _bore(root: Node3D, at: Vector3, radius: float) -> void:
	Geo.drum(root, radius, 0.001, at, BORE, AXIS, 14)

static func _wiring(root: Node3D, height: float, count: int) -> void:
	var top := _dock(LOW_BAY + (count - 1) * PACK_PITCH)
	var board := Vector3(BOARD_X, height - 0.178 + 0.073, BOARD_DEPTH + 0.024)
	var channel := Vector3(top.x, top.y + (board.y - top.y) * 0.5, -0.169)
	_box(root, "FixedBus", Vector3(0.095, top.y - LOW_BAY + 0.13, 0.034),
		Vector3(top.x, (top.y + LOW_BAY) * 0.5, -0.1675), ORANGE, 0.005)
	_box(root, "HarnessBacking", Vector3(0.50, 0.045, 0.022), Vector3(0.074, board.y + 0.07, -0.171), Geo.rust(FRAME, true))
	_box(root, "HarnessPlugStay", Vector3(0.057, 0.028, 0.114),
		board + Vector3(0, 0.046, -0.039), DARK, 0.004)
	for side: int in [-1, 1]:
		var offset := side * 0.013
		var path: Array[Vector3] = [
			Vector3(top.x + offset, top.y + 0.044, -0.135),
			Vector3(channel.x + offset, channel.y, -0.160),
			Vector3(channel.x + offset - 0.016, board.y + 0.070 + offset * 0.6, -0.160),
			Vector3(board.x + 0.025 + offset, board.y + 0.070 + offset * 0.6, -0.160),
			board + Vector3(offset, 0.046, 0.004),
			board + Vector3(offset, 0.018, 0.004),
		]
		Tubes._tube(root, "BoardLead", path, 0.0060, Vector3(1, 1, 1).normalized(),
			_orange_wire if side > 0 else _black_wire)
	for clip: Vector3 in [channel + Vector3.BACK * 0.007, Vector3(0.06, board.y + 0.07, -0.158)]:
		_box(root, "HarnessClip", Vector3(0.049, 0.026, 0.017), clip, Geo.rust(ZINC, true), 0.004)
	_box(root, "BoardPlug", Vector3(0.058, 0.022, 0.014),
		board + Vector3(0, 0.023, 0.005), ORANGE, 0.002)
