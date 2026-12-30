extends RefCounted

const Storage := preload("res://scripts/salvage/storage_layout.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const Stairs := preload("res://scripts/salvage/frame_stairs.gd")
const Kitchenware := preload("res://scripts/salvage/kitchenware.gd")
const Platform := preload("res://scripts/sites/platform.gd")
const Porch := preload("res://scripts/salvage/porch.gd")
const SNAP := 0.1
const CELL := BuildingModules.CELL
const SafeFile := preload("res://scripts/systems/safe_file.gd")
const PATH := "user://custom_plot.json"
# The map the layout is made for: its size, and the cells kept for the factory.
const STREET: MapPlan = preload("res://data/maps/street.tres")
# Raise this when the format changes or an item is removed. Older plans are set aside.
const VERSION := 18
# A centered grid leaves 2.5 m of walking space along each fence.
var map: MapPlan
var grid: Vector2i
var reserved: Rect2i # Factory, ramp and player start.
var recipes := {}
var items: Array[Dictionary] = []
var floor_devices := {}
var storage := {}
var _history: Array[Array] = []
var _original: Array[Dictionary] = []
var _original_devices := {}
var read_error := ""
var _read_failed := false

func _init(site: MapPlan = STREET) -> void:
	map = site
	grid = map.grid
	reserved = map.workshop
	var frame := BuildingBlueprint.new()
	frame.title = "Steel frame"
	_add("frame", "Buildings", frame)
	# Ready-fitted frames. Placing one gives an ordinary frame that F can still change.
	_add("family_house", "Buildings", preload("res://data/houses/family_house.tres"))
	_add("kitchen", "Buildings", preload("res://data/houses/kitchen.tres"))
	_add("bathroom", "Buildings", preload("res://data/houses/bathroom.tres"))
	for key: String in ["washer", "dryer", "dishwasher", "oven", "countertop_oven", "fridge", "microwave", "television", "water_heater", "boiler", "air_conditioner", "chest_freezer"] + Devices.HOME_BATTERIES + ["air_compressor", "distribution_cabinet", "water_pump"]:
		_add(key, "Appliances", Devices.recipe(key))
	for key: String in Devices.FURNITURE:
		_add(key, "Furniture", Devices.recipe(key))
	for key: String in Devices.VEHICLES:
		_add(key, "Vehicles", Devices.recipe(key))
	# Ground, not salvage: it has a place in the layout and no parts.
	recipes["road"] = {"title": "Asphalt road", "group": "Ground", "size": Vector2i.ONE, "source": null}
	recipes["driveway"] = {"title": "Concrete driveway", "group": "Ground", "size": Vector2i(1, 3), "source": null}

func _add(key: String, group: String, source: Resource) -> void:
	var cells := Vector2i.ONE
	if source is BuildingBlueprint:
		var meters := (source as BuildingBlueprint).dimensions()
		cells = Vector2i(ceili(meters.x / CELL), ceili(meters.z / CELL))
	elif group == "Vehicles":
		# Longer than one editor square.
		var box := Devices.bounds(key).size
		cells = Vector2i(ceili(box.x / CELL), ceili(box.z / CELL))
	recipes[key] = {"title": source.title, "group": group, "size": cells, "source": source}

func bounds(item: Dictionary) -> Rect2i:
	var size: Vector2i = item.size
	if item.key == "frame":
		size *= int(BuildingModules.FRAME_CELL / CELL)
	return Rect2i(item.cell, size if item.turn % 2 == 0 else Vector2i(size.y, size.x))

func problem(item: Dictionary, restoring := false) -> String:
	var size: Vector2i = item.size
	if not recipes.has(item.key) or item.turn < 0 or item.turn > 3:
		return "Unknown item or rotation."
	if item.key == "frame":
		if size.x < 1 or size.y < 1 or size.x > 6 or size.y > 6:
			return "Choose 1 to 6 cells on each side."
	elif size != recipes[item.key].size:
		return "This item has a fixed size."
	var area := bounds(item)
	if not Rect2i(Vector2i.ZERO, grid).encloses(area):
		return "Keep the whole item inside the plot."
	if area.intersects(reserved):
		return "Keep the factory and ramp clear."
	if not restoring:
		if _overlaps_storage(Rect2(area)):
			return "Move the storage with F then 4 first."
		if overlaps_stairs(Rect2(area)):
			return "Keep the stairs clear."
		for device: Dictionary in floor_devices.values():
			if floor_area(device).intersects(Rect2(area)):
				return "Move the floor device with F then 6 first."
		var issue := _porch_problem(item)
		if issue:
			return issue
	for other in items:
		var occupied := bounds(other)
		if area.intersects(occupied):
			return "That space is occupied."
		if recipes[item.key].source is BuildingBlueprint and recipes[other.key].source is BuildingBlueprint:
			if area.grow(1).intersects(occupied):
				return "Leave one grid square between buildings for access."
	return ""

# The ground a porch and its steps take before a front door, in grid cells. Empty without one.
func porch_area(item: Dictionary) -> Rect2:
	var fittings: Dictionary = item.get("fittings", {})
	var bays: Vector2i = item.size
	var source := recipes[item.key].source as BuildingBlueprint
	if source and item.key != "frame":
		fittings = source.fittings
		bays = Vector2i(source.width, source.depth)
	var porch := Porch.plan(fittings, bays)
	if not porch:
		return Rect2()
	var deck: Rect2 = porch.deck
	var box := pose_of(item) * AABB(Vector3(deck.position.x, 0, deck.position.y),
			Vector3(deck.size.x, 1, deck.size.y + Platform.TREAD * (Platform.STEPS - 1)))
	return Rect2((Vector2(box.position.x, box.position.z) - corner()) / CELL, Vector2(box.size.x, box.size.z) / CELL)

func _porch_problem(item: Dictionary) -> String:
	var area := Rect2(bounds(item))
	var porch := porch_area(item)
	for other in items:
		if porch_area(other).intersects(area):
			return "Keep the porch clear."
	if not porch.has_area():
		return ""
	if not Rect2(Vector2.ZERO, Vector2(grid)).encloses(porch) or porch.intersects(Rect2(reserved)) \
			or _overlaps_storage(porch) or overlaps_stairs(porch) \
			or items.any(func(other: Dictionary) -> bool: return porch.intersects(Rect2(bounds(other))) or porch.intersects(porch_area(other))) \
			or floor_devices.values().any(func(device: Dictionary) -> bool: return porch.intersects(floor_area(device))):
		return "Leave room for the porch in front of the door."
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
	_original_devices = floor_devices.duplicate()
	_history.clear()

func cancel() -> void:
	items = _original
	floor_devices = _original_devices
	_history.clear()

func _remember() -> void:
	_history.append([items.duplicate(), floor_devices.duplicate()])
	if _history.size() > 100:
		_history.pop_front()

func place(item: Dictionary) -> bool:
	var placed := item.duplicate()
	if not problem(placed).is_empty():
		return false
	_remember()
	if placed.key != "frame" and recipes[placed.key].source is BuildingBlueprint:
		var plan: BuildingBlueprint = recipes[placed.key].source
		placed.key = "frame"
		placed.size = Vector2i(plan.width, plan.depth)
		placed.fittings = plan.fittings.duplicate()
		items.append(placed)
		_furnish(plan, items.size() - 1)
		return true
	elif placed.key == "frame" and not placed.has("fittings"):
		placed.fittings = {}
	items.append(placed)
	return true

# Place one generated plan and its library furnishings for an in-memory job site.
func place_generated_house(plan: HousePlan, cell: Vector2i, turn: int) -> String:
	var item := {"key": "frame", "cell": cell, "turn": turn, "size": Vector2i(plan.width, plan.depth),
		"fittings": plan.fittings, "plan": plan}
	var issue := problem(item)
	if not issue.is_empty():
		return issue
	items.append(item)
	var root := pose(items.size() - 1)
	var added: Array[String] = []
	var number := floor_devices.size() + 1
	for row: Array in plan.furnishings():
		var at := root * Vector3(row[1].x, 0, row[1].y)
		var device := {"key": row[0], "x": roundi(at.x / SNAP), "z": roundi(at.z / SNAP),
			"turn": posmod(row[2] - turn, 4)}
		if row.size() > 3:
			device.ware = row[3]
		issue = floor_problem(device)
		if not issue.is_empty():
			for id: String in added:
				floor_devices.erase(id)
			items.pop_back()
			return "%s: %s" % [row[0], issue]
		while floor_devices.has("device_%d" % number):
			number += 1
		var id := "device_%d" % number
		floor_devices[id] = device
		added.append(id)
		number += 1
	return ""

# Stand a ready-made room's things inside it, turned with the room.
func _furnish(plan: BuildingBlueprint, index: int) -> void:
	var room := pose(index)
	var number := 1
	for entry: Dictionary in plan.devices:
		while floor_devices.has("device_%d" % number):
			number += 1
		var at := room * (Vector3(entry.x, 0, entry.z) * SNAP)
		floor_devices["device_%d" % number] = {"key": entry.key, "x": roundi(at.x / SNAP),
				"z": roundi(at.z / SNAP), "turn": posmod(entry.turn - items[index].turn, 4)}

func build_street() -> void:
	build_default()

func build_default() -> void:
	var first := items.size()
	for building in map.buildings:
		var turn: int = building.get("turn", 0)
		if building.has("plan"):
			items.append(building.plan.placement(building.cell, turn))
		else:
			_place_default(building.key, building.cell, turn)
	for strip in map.ground:
		var cells: Rect2i = strip.cells
		for x in range(cells.position.x, cells.end.x):
			for z in range(cells.position.y, cells.end.y):
				_place_default(strip.key, Vector2i(x, z), strip.get("turn", 0))
	for index in map.buildings.size():
		var building := map.buildings[index]
		var turn: int = building.get("turn", 0)
		var devices: Array = building.get("devices", [])
		if building.get("furnish", false):
			devices = recipes[building.key].source.furnishings() + devices
		var base := pose(first + index)
		for row: Array in devices:
			var point := base * Vector3(row[1].x, 0, row[1].y)
			var device := {"key": row[0], "x": roundi(point.x / SNAP), "z": roundi(point.z / SNAP),
					"turn": posmod(row[2] - turn, 4)}
			if row.size() > 3:
				device.ware = row[3]
			var issue := floor_problem(device)
			assert(issue.is_empty(), "%s: %s" % [row[0], issue])
			floor_devices["device_%d" % (floor_devices.size() + 1)] = device
	_history.clear()

func _place_default(key: String, cell: Vector2i, turn: int) -> void:
	var placed := place({"key": key, "cell": cell, "turn": turn, "size": recipes[key].size})
	assert(placed, "The default layout has to fit %s at %s" % [key, cell])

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
		var previous: Array = _history.pop_back()
		items = previous[0]
		floor_devices = previous[1]

func corner() -> Vector2:
	return map.center - Vector2(grid) * CELL * 0.5

func pose(index: int) -> Transform3D:
	return pose_of(items[index])

# A lined house stands on its platform, so its floor is above the yard.
func pose_of(item: Dictionary) -> Transform3D:
	var area := bounds(item)
	var center := corner() + (Vector2(area.position) + Vector2(area.size) * 0.5) * CELL
	var base := Platform.HEIGHT if Platform.raised(item.get("fittings", {})) else 0.0
	return Transform3D(Basis(Vector3.UP, -item.turn * PI / 2), Vector3(center.x, base, center.y))

func floor_pose(device: Dictionary) -> Transform3D:
	var point := Vector3(device.x, 0, device.z) * SNAP
	point.y = Platform.height_at(self, point)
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
		if floor_area(other).grow(-0.001).intersects(area):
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

# Storage is saved with its height above the ground it stands on. These rows are in world space.
func standing_storage() -> Dictionary:
	var rows := {}
	for id: String in storage:
		rows[id] = storage[id].duplicate()
		rows[id].y += _ground_mm(rows[id])
	return rows

# The other way: from world space to what is saved.
func grounded(item: Dictionary) -> Dictionary:
	var row := item.duplicate()
	row.y -= _ground_mm(row)
	return row

func _ground_mm(item: Dictionary) -> int:
	return roundi(Platform.height_at(self, Storage.pose(item).origin) * 1000)

func mount_floor(parts: Dictionary, id: String, device: Dictionary) -> void:
	Devices.recipe(device.key).mount(parts, id, floor_pose(device).origin, device.turn * PI / 2)
	if device.has("ware"):
		Kitchenware.mount(parts, id, device.key, device.ware, floor_pose(device))

func mount(parts: Dictionary, index: int) -> void:
	var item := items[index]
	var transform := pose(index)
	var recipe: Resource = recipes[item.key].source
	if not recipe:
		return
	if item.has("plan"):
		# A hall standing as a frame of its own size. It is put up by a place, never saved.
		recipe = item.plan
	elif item.key == "frame":
		var plan: BuildingBlueprint = recipe.duplicate()
		plan.width = item.size.x
		plan.depth = item.size.y
		plan.title = "Bay %02d" % (index + 1)
		plan.fittings = item.fittings
		recipe = plan
	var id := "plot_%03d" % index
	var yaw: float = -item.turn * PI / 2
	recipe.mount(parts, id, transform.origin, yaw)
	if item.key == "frame" and not storage.is_empty():
		Storage.link_walls(parts, standing_storage())

func catalog() -> Dictionary:
	var parts := {}
	for index in items.size():
		mount(parts, index)
	for id: String in floor_devices:
		mount_floor(parts, id, floor_devices[id])
	for lift in map.lifts:
		var base := pose(lift.building)
		var yaw: float = base.basis.get_euler().y + lift.turn * PI / 2.0
		Devices.recipe(lift.key).mount(parts, lift.id, base * lift.at, yaw)
	parts.merge(Storage.mount(standing_storage()))
	return parts

func read(path: String) -> bool:
	if path.is_empty():
		return true
	if not FileAccess.file_exists(path):
		build_default()
		return true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") is float and data.version < VERSION:
		if SafeFile.set_aside(path):
			build_default()
			read_error = "Old layout set aside. Starting on the street."
			return false
	# Validate into a fresh list. Never replace a file from an unknown version.
	var previous := items
	var previous_floor := floor_devices
	var previous_storage := storage
	storage = {}
	items = []
	floor_devices = {}
	_read_failed = not _decode(data)
	if _read_failed:
		read_error = "Layout unreadable. Original file protected."
		items = previous
		floor_devices = previous_floor
		storage = previous_storage
	return not _read_failed

func _decode(data: Variant) -> bool:
	if not data is Dictionary or not data.get("items") is Array:
		return false
	# JSON decodes numbers as floats. Array membership tests use strict types.
	var version: Variant = data.get("version")
	if typeof(version) not in [TYPE_INT, TYPE_FLOAT] or version != VERSION:
		return false
	for row: Variant in data.items:
		if not row is Array or row.size() < 6 or not row[0] is String:
			return false
		for i in range(1, 6):
			if typeof(row[i]) not in [TYPE_INT, TYPE_FLOAT] or row[i] < 0 or row[i] > grid.x or row[i] != int(row[i]):
				return false
		var item := {"key": row[0], "cell": Vector2i(row[1], row[2]), "turn": int(row[3]),
				"size": Vector2i(row[4], row[5])}
		if not problem(item, true).is_empty():
			return false
		if item.key == "frame":
			if row.size() != 7 or not row[6] is Dictionary:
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
		elif row.size() != 6:
			return false
		items.append(item)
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
		if device.has("ware") and not Kitchenware.fits(device.key, device.ware):
			return false
		if floor_problem(device):
			return false
		floor_devices[id] = device
	if not data.get("storage") is Dictionary or not Storage.valid(data.storage):
		return false
	storage = data.storage
	if not storage.is_empty():
		var walls := {}
		for index in items.size():
			if items[index].key == "frame":
				mount(walls, index)
		var standing := standing_storage()
		for item: Dictionary in standing.values():
			if item.kind == "bracket" and not walls.values().any(
					func(wall: Dictionary) -> bool: return Storage.wall_supports(wall, item)):
				return false
			if item.kind == "shelf" and standing[item.left].kind == "bracket" and not Storage.backed(walls, item):
				return false
	return true

func save(path: String) -> String:
	if _read_failed:
		return "Could not read the previous layout. The file is protected."
	var rows := []
	for item in items:
		var row := [item.key, item.cell.x, item.cell.y, item.turn, item.size.x, item.size.y]
		if item.key == "frame":
			row.append(item.fittings)
		rows.append(row)
	var json := JSON.stringify({"version": VERSION, "items": rows, "floor_devices": floor_devices, "storage": storage})
	return "" if SafeFile.write(path, json) else "Could not save your layout. Check local storage."
