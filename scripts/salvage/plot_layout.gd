extends RefCounted

const LIB := preload("res://scripts/salvage/town_layout.gd")
const Storage := preload("res://scripts/salvage/storage_layout.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const Stairs := preload("res://scripts/salvage/frame_stairs.gd")
const Bathroom := preload("res://data/objects/house_bathroom.tres")
const SNAP := 0.1
const CELL := BuildingModules.CELL
const PATH := "user://custom_plot.json"
const RETIRED_BUILDINGS := ["frame", "building", "garage", "mill", "repair", "shack", "storage", "workshop"]

# A centered grid leaves 2.5 m of walking space along each fence.
var grid := Vector2i(21, 15)
var reserved := Rect2i(7, 1, 9, 3) # Factory, ramp and player start.
var recipes := {}
var items: Array[Dictionary] = []
var floor_devices := {}
var storage := {}
var _history: Array[Array] = []
var _original: Array[Dictionary] = []
var _read_failed := false

func _init() -> void:
	var frame := BuildingBlueprint.new()
	frame.steel_frame = true
	frame.editable_frame = true
	frame.title = "Steel frame"
	_add("frame", "Buildings", frame)
	recipes["small_house"] = {"title": "Small house", "group": "Buildings", "size": Vector2i.ONE, "source": frame}
	# Previously placed complete buildings retain their 3 m bays.
	var old := BuildingBlueprint.new()
	old.steel_frame = true
	old.title = "Steel building"
	_add("building", "Buildings", old)
	_add("garage", "Buildings", LIB.GARAGE)
	_add("mill", "Buildings", LIB.MILL)
	_add("repair", "Buildings", LIB.REPAIR)
	_add("shack", "Buildings", LIB.SHACK)
	_add("storage", "Buildings", LIB.STORAGE)
	_add("workshop", "Buildings", LIB.WORKSHOP)
	_add("motor", "Equipment", LIB.MOTOR)
	_add("pump", "Equipment", LIB.PUMP)
	_add("compressor", "Equipment", LIB.COMPRESSOR)
	_add("dumpster", "Equipment", LIB.DUMPSTER)
	_add("washer", "Appliances", LIB.WASHER)
	_add("dryer", "Appliances", LIB.DRYER)
	_add("dishwasher", "Appliances", LIB.DISHWASHER)
	_add("oven", "Appliances", LIB.OVEN)
	_add("countertop_oven", "Appliances", LIB.COUNTERTOP_OVEN)
	_add("fridge", "Appliances", LIB.FRIDGE)
	_add("microwave", "Appliances", LIB.MICROWAVE)
	_add("desk", "Objects", LIB.DESK)
	_add("shelving", "Objects", LIB.SHELVING)
	_add("locker", "Objects", LIB.LOCKER)
	_add("toolbox", "Objects", LIB.TOOLBOX)
	_add("road", "Ground", preload("res://data/objects/road_plate.tres"))

func _add(key: String, group: String, source: Resource) -> void:
	var cells := Vector2i.ONE
	if source is BuildingBlueprint:
		var meters := (source as BuildingBlueprint).dimensions()
		cells = Vector2i(ceili(meters.x / CELL), ceili(meters.z / CELL))
	recipes[key] = {"title": source.title, "group": group, "size": cells, "source": source}

func bounds(item: Dictionary) -> Rect2i:
	var size: Vector2i = item.size
	if item.key in ["frame", "small_house"]:
		size *= int(BuildingModules.FRAME_CELL / CELL)
	return Rect2i(item.cell, size if item.turn % 2 == 0 else Vector2i(size.y, size.x))

func problem(item: Dictionary, restoring := false) -> String:
	var size: Vector2i = item.size
	if not recipes.has(item.key) or item.turn < 0 or item.turn > 3:
		return "Unknown item or rotation."
	if item.key in ["frame", "building"]:
		if size.x < 1 or size.y < 1 or size.x > 6 or size.y > 6:
			return "Choose 1 to 6 cells on each side."
	elif size != recipes[item.key].size:
		return "This item has a fixed size."
	var area := bounds(item)
	if not Rect2i(Vector2i.ZERO, grid).encloses(area):
		return "Keep the whole item inside the plot."
	# Existing layouts predate the final tile of factory clearance.
	if area.intersects(reserved.grow_side(SIDE_RIGHT, -1) if restoring and item.key != "frame" else reserved):
		return "Keep the factory and ramp clear."
	if not restoring:
		if _overlaps_storage(Rect2(area)):
			return "Move the storage with F then 4 first."
		if overlaps_stairs(Rect2(area)):
			return "Keep the stairs clear."
		for device: Dictionary in floor_devices.values():
			if floor_area(device).intersects(Rect2(area)):
				return "Move the floor device with F then 6 first."
	for other in items:
		var occupied := bounds(other)
		if area.intersects(occupied):
			return "That space is occupied."
		if recipes[item.key].source is BuildingBlueprint and recipes[other.key].source is BuildingBlueprint:
			if area.grow(1).intersects(occupied):
				return "Leave one grid square between buildings for access."
	return ""

func storage_area(at: Transform3D, size: Vector3) -> Rect2:
	var box := at * AABB(-size * 0.5, size)
	return Rect2((Vector2(box.position.x, box.position.z) - corner()) / CELL,
			Vector2(box.size.x, box.size.z) / CELL)

func _overlaps_storage(area: Rect2) -> bool:
	for item: Dictionary in storage.values():
		if storage_area(Storage.pose(item), Storage.size(item)).intersects(area):
			return true
	return false

func begin() -> void:
	_original = items.duplicate()
	_history.clear()

func cancel() -> void:
	items = _original
	_history.clear()

func _remember() -> void:
	_history.append(items.duplicate())
	if _history.size() > 100:
		_history.pop_front()

func place(item: Dictionary) -> bool:
	var placed := item.duplicate()
	if placed.key == "small_house":
		placed.key = "frame"
		placed.size = Vector2i.ONE
		placed.fittings = _house_fittings()
		placed.bathroom = true
	if not problem(placed).is_empty():
		return false
	_remember()
	if placed.key == "frame" and not placed.has("fittings"):
		placed.fittings = {}
	items.append(placed)
	return true

func _house_fittings() -> Dictionary:
	var result := {}
	for edge: String in ["front", "rear", "left", "right"]:
		for i in 6:
			if edge == "front" and i == 2:
				result["front:2:0"] = "single_door"
			elif edge != "front" or i != 3:
				result["%s:%d:0" % [edge, i]] = "panel"
	for i in 6:
		for row in 2:
			result["roof:%d:%d" % [i, row]] = "plate"
	return result

func erase(cell: Vector2i) -> bool:
	for index in items.size():
		if bounds(items[index]).has_point(cell):
			if items[index].key == "frame" and not storage.is_empty():
				var walls := {}
				mount(walls, index)
				for spec: Dictionary in walls.values():
					if has_brackets(spec):
						return false
			_remember()
			items.remove_at(index)
			return true
	return false

func undo() -> void:
	if _history:
		items = _history.pop_back()

func corner() -> Vector2:
	return LIB.BLOCK.BOUNDS.get_center() - Vector2(grid) * CELL * 0.5

func pose(index: int) -> Transform3D:
	var area := bounds(items[index])
	var center := corner() + (Vector2(area.position) + Vector2(area.size) * 0.5) * CELL
	return Transform3D(Basis(Vector3.UP, -items[index].turn * PI / 2), Vector3(center.x, 0, center.y))

func floor_pose(device: Dictionary) -> Transform3D:
	var point := Vector3(device.x, 0, device.z) * SNAP
	return Transform3D(Basis(Vector3.UP, device.turn * PI / 2), point)

# Plot editor coordinates for the appliance footprint.
func floor_area(device: Dictionary) -> Rect2:
	var box := floor_pose(device) * Devices.bounds(device.key)
	return Rect2((Vector2(box.position.x, box.position.z) - corner()) / CELL,
			Vector2(box.size.x, box.size.z) / CELL)

func floor_problem(device: Dictionary) -> String:
	if device.get("key") not in Devices.KEYS:
		return "Unknown device"
	var area := floor_area(device)
	if not Rect2(Vector2.ZERO, Vector2(grid)).encloses(area):
		return "Keep the device inside the plot"
	if area.intersects(Rect2(reserved)):
		return "Keep the factory and ramp clear"
	if overlaps_stairs(area):
		return "Keep the stairs clear"
	for other: Dictionary in floor_devices.values():
		if floor_area(other).intersects(area):
			return "Leave room between devices"
	return ""

func stair_area(root: Transform3D) -> Rect2:
	var area := Stairs.area(root)
	return Rect2((area.position - corner()) / CELL, area.size / CELL)

func stair_areas() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for index in items.size():
		var item := items[index]
		for slot: String in item.get("fittings", {}):
			if slot.begins_with("stairs_"):
				result.append(stair_area(pose(index) * Stairs.from_slot(slot, item.size)))
	return result

func overlaps_stairs(area: Rect2) -> bool:
	for flight in stair_areas():
		if flight.intersects(area):
			return true
	return false

func has_brackets(spec: Dictionary) -> bool:
	if spec.kind == "wall":
		for required: String in spec.requires:
			if storage.has(required):
				return true
	return false

func stair_problem(root: Transform3D) -> String:
	var area := stair_area(root)
	if not Rect2(Vector2.ZERO, Vector2(grid)).encloses(area) or area.intersects(Rect2(reserved)):
		return "Keep the stairs inside the plot and clear of the factory"
	if _overlaps_storage(area):
		return "Move storage out of the stairway"
	if overlaps_stairs(area):
		return "Another staircase is in the way"
	for item in items:
		if area.intersects(Rect2(bounds(item))):
			return "Clear the space outside this bay"
	for device: Dictionary in floor_devices.values():
		if area.intersects(floor_area(device)):
			return "Move the device out of the stairway"
	return ""

func mount_floor(parts: Dictionary, id: String, device: Dictionary) -> void:
	Devices.recipe(device.key).mount(parts, id, floor_pose(device).origin, device.turn * PI / 2)

func mount(parts: Dictionary, index: int) -> void:
	var item := items[index]
	var transform := pose(index)
	var recipe: Resource = recipes[item.key].source
	if item.key in ["frame", "building"]:
		var plan: BuildingBlueprint = recipe.duplicate()
		plan.width = item.size.x
		plan.depth = item.size.y
		plan.bay_number = "%02d" % (index + 1)
		plan.title = "Bay " + plan.bay_number
		plan.editable_frame = item.key == "frame"
		plan.fittings = item.get("fittings", {})
		recipe = plan
	var id := "plot_%03d" % index
	var yaw: float = -item.turn * PI / 2
	recipe.mount(parts, id, transform.origin, yaw)
	if item.get("bathroom", false):
		Bathroom.mount(parts, id, transform.origin, yaw)
		# The rear wall and its rails support the service cavity.
		var supports := {
			"wall_rear_2": ["sink_pipe"], "wall_rear_3": ["toilet_pipe"],
			"rail_x_0_0_0": ["sink_pipe", "toilet_pipe"], "rail_x_0_1_0": ["sink_pipe", "toilet_pipe"],
		}
		for key: String in supports:
			var support := "%s_%s" % [id, key]
			if parts.has(support):
				for pipe: String in supports[key]:
					parts[support].requires.append(id + "/" + pipe)
	if item.key == "frame" and not storage.is_empty():
		Storage.link_walls(parts, storage)

func catalog() -> Dictionary:
	var parts := {}
	for index in items.size():
		mount(parts, index)
	for id: String in floor_devices:
		mount_floor(parts, id, floor_devices[id])
	parts.merge(Storage.mount(storage))
	return parts

func read(path: String) -> bool:
	if path.is_empty() or not FileAccess.file_exists(path):
		return true
	# Validate into a fresh list. Never replace a file from an unknown version.
	var previous := items
	var previous_floor := floor_devices
	var previous_storage := storage
	storage = {}
	items = []
	floor_devices = {}
	_read_failed = not _decode(JSON.parse_string(FileAccess.get_file_as_string(path)))
	if _read_failed:
		items = previous
		floor_devices = previous_floor
		storage = previous_storage
	return not _read_failed

func _decode(data: Variant) -> bool:
	if not data is Dictionary or not data.get("items") is Array:
		return false
	# JSON decodes numbers as floats. Array membership tests use strict types.
	var version: Variant = data.get("version")
	if typeof(version) not in [TYPE_INT, TYPE_FLOAT] or version < 1 or version > 7 or version != int(version):
		return false
	for row: Variant in data.items:
		if not row is Array or row.size() < 6 or not row[0] is String:
			return false
		for i in range(1, 6):
			if typeof(row[i]) not in [TYPE_INT, TYPE_FLOAT] or row[i] < 0 or row[i] > grid.x or row[i] != int(row[i]):
				return false
		var item := {"key": row[0], "cell": Vector2i(row[1], row[2]), "turn": int(row[3]),
				"size": Vector2i(row[4], row[5])}
		# Old appliances could be placed on either grid. Ignore only known
		# retirements so unknown layouts still get the normal write protection.
		if item.key in Devices.RETIRED:
			if row.size() != 6 or item.turn > 3 or item.size != Vector2i.ONE:
				return false
			continue
		if not problem(item, true).is_empty():
			return false
		if item.key == "frame":
			if row.size() == 8 and data.version == 7 and item.size == Vector2i.ONE and row[7] is bool and row[7]:
				item.bathroom = true
			elif row.size() != 7:
				return false
			if data.version == 1 or not row[6] is Dictionary:
				return false
			item.fittings = row[6]
			for slot: String in item.fittings:
				var kind: Variant = item.fittings[slot]
				if not kind is String or not BuildingBlueprint.valid_frame_slot(slot, kind, item.size):
					return false
				if BuildingBlueprint.door_conflict(slot, kind, item.fittings):
					return false
				if slot.begins_with("stairs_") and BuildingBlueprint.Stairs.blocks_door(slot, item.fittings):
					return false
				if kind == "shelf" and BuildingBlueprint.shelf_problem(slot, item.fittings, item.size):
					return false
		elif row.size() != 6:
			return false
		items.append(item)
	if data.version >= 3:
		if not data.get("floor_devices") is Dictionary:
			return false
		for id: String in data.floor_devices:
			var device: Variant = data.floor_devices[id]
			if not id.begins_with("device_") or not id.trim_prefix("device_").is_valid_int():
				return false
			if not device is Dictionary or not device.get("key") is String:
				return false
			for field: String in ["x", "z", "turn"]:
				if typeof(device.get(field)) not in [TYPE_INT, TYPE_FLOAT] or device[field] != int(device[field]):
					return false
				device[field] = int(device[field])
			if device.turn < 0 or device.turn > 3:
				return false
			if device.key in Devices.RETIRED or data.version < 6:
				continue
			if floor_problem(device):
				return false
			floor_devices[id] = device
	if data.version >= 4:
		if not data.get("storage") is Dictionary or not Storage.valid(data.storage):
			return false
		storage = data.storage
		if not storage.is_empty():
			var walls := {}
			for index in items.size():
				if items[index].key == "frame":
					mount(walls, index)
			for item: Dictionary in storage.values():
				if item.kind == "bracket" and not walls.values().any(
						func(wall: Dictionary) -> bool: return Storage.wall_supports(wall, item)):
					return false
				if item.kind == "shelf" and storage[item.left].kind == "bracket" and not Storage.backed(walls, item):
					return false
	else:
		_upgrade_shelves()
	# Version 5 starts a fresh generation of buildings. Validate the entire
	# previous layout first, then retire its structures and wall-mounted storage.
	if data.version < 5:
		items = items.filter(func(item: Dictionary) -> bool: return item.key not in RETIRED_BUILDINGS)
		for id: String in storage.keys():
			var entry: Dictionary = storage[id]
			if entry.kind == "shelf" and storage[entry.left].kind == "bracket":
				storage.erase(id)
		for id: String in storage.keys():
			if storage[id].kind == "bracket":
				storage.erase(id)
	return true

# Old plots stored a single tray as a fitting on the wall. Keep its panel
# and round its top to the new 10 cm grid, sharing coincident brackets.
func _upgrade_shelves() -> void:
	for index in items.size():
		var fittings: Dictionary = items[index].get("fittings", {})
		if not "shelf" in fittings.values():
			continue
		var mounted := {}
		mount(mounted, index)
		for slot: String in fittings.keys():
			if fittings[slot] != "shelf":
				continue
			var panel: String = slot.left(-1) + "0"
			var row := slot.get_slice(":", 2).to_int()
			var height := snappedf(BuildingModules.SHELF_HEIGHTS[row - 1] + 0.12, 0.1)
			for wall: Dictionary in mounted.values():
				if wall.get("frame_slot") != panel:
					continue
				var ids: Array[String] = []
				for side: int in [1, -1]:
					var anchor := Storage.bracket(Transform3D(wall.basis, wall.center), side, height)
					var existing: Variant = storage.find_key(anchor)
					ids.append(existing if existing != null else Storage.add(storage, anchor))
				Storage.add(storage, Storage.plate(storage, ids[0], ids[1], 1, height))
				fittings.erase(slot)
				break

func save(path: String) -> String:
	if _read_failed:
		return "Could not read the previous layout. The file is protected."
	var rows := []
	for item in items:
		var row := [item.key, item.cell.x, item.cell.y, item.turn, item.size.x, item.size.y]
		if item.key == "frame":
			row.append(item.fittings)
			if item.get("bathroom", false):
				row.append(true)
		rows.append(row)
	var json := JSON.stringify({"version": 7, "items": rows, "floor_devices": floor_devices, "storage": storage})
	var temp := path + ".tmp"
	var error := "Could not save your layout. Check local storage."
	if path.is_empty():
		return error
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return error
	file.store_string(json)
	file.close()
	if FileAccess.get_file_as_string(temp) != json or DirAccess.rename_absolute(temp, path) != OK:
		return error
	return ""
