extends RefCounted

# Sets the named pieces out on the bare yard: objects in a row by the workshop, a short piece of
# wall behind what hangs, a kitchen unit under what stands on one, and the requested buildings.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const Decor := preload("res://scripts/salvage/decor.gd")
const IndoorAC := preload("res://scripts/salvage/indoor_ac.gd")
const Radiators := preload("res://scripts/salvage/radiators.gd")
const Hung := preload("res://scripts/salvage/hung_cupboards.gd")
const Kitchenware := preload("res://scripts/salvage/kitchenware.gd")
const RoomFloor := preload("res://scripts/sites/room_floor.gd")
const VehicleLiftScript := preload("res://scripts/vehicles/vehicle_lift.gd")
const COMPONENT := preload("res://scenes/salvage/scrap_component.tscn")
const MODULES := preload("res://data/objects/building_modules.tres")
const GeneratedHouse := preload("res://scripts/salvage/generated_house.gd")
const Pieces := preload("res://tests/testing_pieces.gd")
const TRUCK_AT := Vector3(-14.0, 0.0, -82.0) # Room around a truck on its lift.
const SUPPORT := "kitchen_base"
const LIFT_AT := Vector3(-12, 0, -64) # Behind the row, which keeps its whole length for what is taken apart.
const ROW := Vector2(-19.0, -79.0) # West end of the row. The pieces face the ramp.
const OVERFLOW_ROW := Vector2(-6.0, -68.0) # East of the Family house and south of the utility row.
const BADGE_HEIGHT := 1.2
const UTILITY_ROW_Z := -73.0 # Leave the battery fronts and their approach clear of the lot fence.
const TV_CABINET_OFFSET := 3.2
# Leave room for a standing player to back away from low screws on both sides.
const GAP := 1.65
const WALL_MARGIN := 0.5
const ROOM_CELL := Vector2i(0, 8)
const ROAD_CELL := Vector2i(4, 12)
const ROAD_LENGTH := 4
const BAY := Vector2i.ONE # Hung things are built on the rear wall of one bay.
# Each row faces the workshop, with aisles between rows and a clear path along the west end.
const MANUAL_START := Vector2(-22.0, -81.0)
const ARRIVAL := Vector3(-21.5, 0.02, -85.0)
const ROW_SPACING := 5.0
const MANUAL_HOUSE_CELL := Vector2i(18, 6) # East of the rows, with space to circle the house.
const MANUAL_ROWS := [
	["washer", "dryer", "dishwasher", "fridge", "chest_freezer", "oven", "countertop_oven", "microwave"],
	["television", "air_conditioner", "water_heater", "boiler"],
	["dining_table", "chair", "counter", "sink_counter", "kitchen_base", "kitchen_drawers", "kitchen_sink",
		"kitchen_tall", "toilet", "sink", "shower"],
	["low_table", "sofa", "armchair", "tv_cabinet", "bookshelf", "bed", "double_bed", "wardrobe", "dressing",
		"chest_of_drawers", "desk", "bedside_table"],
	["shoe_rack", "toy_box", "washing_line", "garden_table", "garden_chair", "grill", "porch_bench"],
	Pieces.HUNG,
]

var layout := PlotLayout.new()
var pieces: Array[Dictionary] = []
var rooms: Array[Dictionary] = []
var _cursor := ROW.x
var _depth := ROW.y
var _manual := false
var _devices := 0
var _room_cell := ROOM_CELL

# Stand one house in front of the workshop, with its steps facing the player.
func set_out_generated(size: String, house_seed: int) -> String:
	var plan := GeneratedHouse.generate(size, house_seed)
	if not plan:
		return "Could not generate %s house %d" % [size, house_seed]
	var cell := Vector2i((layout.grid.x - plan.width * 2) >> 1, 6)
	return layout.place_generated_house(plan, cell, 2)

func generated_arrival() -> Vector3:
	const Porch := preload("res://scripts/salvage/porch.gd")
	var item: Dictionary = layout.items[0]
	var door := Porch.door_at(item.fittings, item.size)
	return layout.pose(0) * Vector3(door, -layout.pose(0).origin.y + 0.02, item.size.y * BuildingBlueprint.SPACING * 0.5 + 4.0)

func set_out_manual() -> PackedStringArray:
	_manual = true
	var rows: Array = MANUAL_ROWS.duplicate(true)
	rows[1].append_array(Devices.HOME_BATTERIES)
	rows[2].append_array(Kitchenware.PIECES.keys())
	rows[4].append_array(Pieces.LOOSE)
	# New catalog entries have a place even before they receive a more specific row.
	for key: String in Devices.KEYS:
		if key != "car" and not rows.any(func(row: Array) -> bool: return key in row):
			rows[4].append(key)
	var errors := PackedStringArray()
	for index in rows.size():
		_cursor = MANUAL_START.x
		_depth = MANUAL_START.y + index * ROW_SPACING
		for key: String in rows[index]:
			var problem := add(Pieces.piece(key))
			if not problem.is_empty():
				errors.append(problem)
	_room_cell = MANUAL_HOUSE_CELL
	var house := Pieces.piece("house:bathroom")
	house.bare = true # The same shell without a second copy of the appliances and fixtures.
	house.turn = 2 # The door faces the workshop end of the yard.
	var problem := add(house)
	if not problem.is_empty():
		errors.append(problem)
	return errors

# Returns what could not be set out, or nothing.
func add(found: Dictionary) -> String:
	var entry := found.duplicate()
	match entry.kind:
		"object", "ware":
			return _floor(entry)
		"lifted":
			# It is mounted on its lift, after the plot is loaded.
			entry.id = "testing_" + entry.name
			pieces.append(entry)
		"hung", "loose":
			_built(entry)
		"room":
			return _room(entry)
		"lift":
			entry.id = "lift_car"
			entry.at = LIFT_AT
			pieces.append(entry)
		"hall":
			entry.plan = load(entry.path)
			pieces.append(entry)
		"badge":
			entry.origin = Vector3(ROW.x, BADGE_HEIGHT, ROW.y)
			pieces.append(entry)
		"kiosk": # Its own room in the row, so no other piece stands in it.
			_wrap_row(SolKiosk.WIDTH)
			entry.origin = Vector3(_cursor + SolKiosk.WIDTH * 0.5, 0, _depth)
			_cursor += SolKiosk.WIDTH + GAP
			pieces.append(entry)
		"road":
			for x in ROAD_LENGTH:
				if not layout.place({"key": "road", "cell": ROAD_CELL + Vector2i(x, 0), "turn": 0,
						"size": Vector2i.ONE}):
					return "road"
			pieces.append(entry)
	return ""

func _floor(entry: Dictionary) -> String:
	var key: String = entry.name if entry.kind == "object" else SUPPORT
	var box := Devices.bounds(key)
	var width := box.size.x
	if key == "television" and not _manual:
		width = maxf(width, width * 0.5 + TV_CABINET_OFFSET + Devices.bounds("tv_cabinet").size.x * 0.5)
	_wrap_row(width)
	var depth := UTILITY_ROW_Z if not _manual and key in Devices.HOME_BATTERIES else _depth
	var device := {"key": key, "x": roundi((_cursor + box.size.x * 0.5) / PlotLayout.SNAP),
			"z": roundi(depth / PlotLayout.SNAP), "turn": 2}
	if entry.kind == "ware":
		# The set of the same name, or the first that holds the piece.
		var ware: String = entry.name
		for name: String in Kitchenware.SETS:
			if not Kitchenware.SETS.has(ware) and Kitchenware.SETS[name][0][0] == entry.name:
				ware = name
		if not Kitchenware.fits(key, ware):
			return entry.name
		device.ware = ware
	var problem := layout.floor_problem(device)
	if problem:
		return "%s (%s)" % [entry.name, problem]
	_devices += 1
	entry.id = "device_%d" % _devices
	layout.floor_devices[entry.id] = device
	_cursor += box.size.x + GAP
	if key == "television" and not _manual:
		var cabinet := device.duplicate()
		cabinet.key = "tv_cabinet"
		cabinet.x += roundi(TV_CABINET_OFFSET / PlotLayout.SNAP)
		problem = layout.floor_problem(cabinet)
		if problem:
			return "TV cabinet (%s)" % problem
		_devices += 1
		entry.cabinet = "device_%d" % _devices
		layout.floor_devices[entry.cabinet] = cabinet
		_cursor += TV_CABINET_OFFSET
	pieces.append(entry)
	return ""

func _wrap_row(width: float) -> void:
	var east := layout.corner().x + layout.grid.x * PlotLayout.CELL
	if not _manual and is_equal_approx(_depth, ROW.y) and _cursor + width + GAP * 0.5 > east:
		_cursor = OVERFLOW_ROW.x
		_depth = OVERFLOW_ROW.y

# A decor thing, radiator or wall cupboard, built the way a house builds it.
func _built(entry: Dictionary) -> void:
	var recipe := ModularBuilding.new()
	recipe.title = "Testing " + entry.name
	recipe.map_symbol = "building"
	recipe.art = MODULES.art
	recipe.release_radius = 1.18
	var held := {}
	var half := Vector2(BAY) * BuildingModules.FRAME_CELL * 0.5
	var face := BuildingModules.LINING_INSET + BuildingModules.BOARD * 0.5
	match entry.name:
		"radiator":
			Radiators.attach(recipe, "radiator:rear:2", BAY, held)
		"indoor_ac":
			IndoorAC.attach(recipe, "indoor_ac:rear:2", BAY, held)
		"cupboard":
			Hung.attach(recipe, "hung:rear:2", BAY, held)
		_:
			# Middle of the bay, or with its back against the face of the lining.
			var at := Vector2(half.x, half.y)
			if Decor.DEPTH.has(entry.name):
				at = Vector2(half.x - 0.5, face + Decor.DEPTH[entry.name] * 0.5)
			Decor.attach(recipe, Decor.slot(at, 0), entry.name, BAY)
	var box := AABB()
	for i in recipe.parts.size():
		var part: Dictionary = recipe.parts[i]
		var turn := Basis.from_euler(part.get("rotation", Vector3.ZERO) * (PI / 180.0))
		var shape := Transform3D(turn, part.center) * AABB(-part.size * 0.5, part.size)
		box = shape if i == 0 else box.merge(shape)
	entry.own = recipe.parts.map(func(part: Dictionary) -> String: return part.key)
	var wall := ""
	if entry.kind == "hung":
		var width := box.size.x + WALL_MARGIN
		var lining := MODULES.lining("rear", 2, Vector3(box.get_center().x, 0, -half.y), width,
				minf(0.22, width * 0.25))
		for names: Array in held.values():
			lining.requires = names
		recipe.parts.append(lining)
		Decor.hold_walls(recipe)
		wall = lining.key
		box = box.merge(AABB(Vector3(lining.center.x - width * 0.5, 0, lining.center.z), Vector3(width, 0.1, 0)))
	# Turned to face the ramp like the rest of the row.
	_wrap_row(box.size.x)
	var origin := Vector3(_cursor + box.size.x * 0.5, 0, _depth)
	var middle := Vector3(box.get_center().x, 0, box.get_center().z)
	for part: Dictionary in recipe.parts:
		part.center -= middle
	entry.id = "testing_%s" % entry.name
	entry.recipe = recipe
	entry.origin = origin
	entry.ids = entry.own.map(func(key: String) -> String: return entry.id + "_" + key)
	entry.holder = entry.id + "_" + wall if wall else ""
	_cursor += box.size.x + GAP
	pieces.append(entry)

# One room, or a whole house file. A room smaller than whole frame bays gets an empty strip beside it.
func _room(entry: Dictionary) -> String:
	var source: Resource = load(entry.path)
	var plan := source as BuildingBlueprint
	if source is Room:
		plan = _one_room(source, entry.bare)
	if not plan:
		return entry.name
	var item := {"key": "frame", "cell": _room_cell, "turn": entry.get("turn", 0), "size": Vector2i(plan.width, plan.depth),
			"fittings": plan.fittings.duplicate()}
	if not layout.place(item):
		return "%s (no space for it)" % entry.name
	_room_cell.x += plan.width * 2 + 1
	entry.plan = plan
	entry.item = layout.items.size() - 1
	if not entry.bare:
		var house := layout.pose(entry.item)
		var rows: Array = plan.furnishings() if plan is HousePlan else plan.devices.map(
				func(row: Dictionary) -> Array: return [row.key, Vector2(row.x, row.z) * PlotLayout.SNAP, row.turn])
		for row: Array in rows:
			var point := house * Vector3(row[1].x, 0, row[1].y)
			var device := {"key": row[0], "x": roundi(point.x / PlotLayout.SNAP),
					"z": roundi(point.z / PlotLayout.SNAP), "turn": row[2]}
			if row.size() > 3:
				device.ware = row[3]
			var problem := layout.floor_problem(device)
			if problem:
				return "%s in %s (%s)" % [row[0], entry.name, problem]
			_devices += 1
			layout.floor_devices["device_%d" % _devices] = device
	rooms.append(entry)
	pieces.append(entry)
	return ""

func _one_room(library: Room, bare: bool) -> HousePlan:
	var room: Room = library.duplicate()
	if bare:
		room.furnishings = []
	var bay := BuildingModules.FRAME_CELL
	var span := Vector2i(ceili(float(room.size.x) / bay), ceili(float(room.size.y) / bay)) * bay
	var pad := span - room.size
	# The strip goes behind the room, or in front when the back wall has more on it.
	var front_busy: bool = room.front_door >= 0 or _busy(room, "front") >= _busy(room, "rear")
	var at := Vector2i(0, pad.y if front_busy else 0)
	var list: Array[Dictionary] = [{"room": room, "at": at}]
	var side := ""
	if pad.y:
		side = "rear" if front_busy else "front"
		list.append(_strip(Vector2i(room.size.x, pad.y), Vector2i(0, 0 if front_busy else room.size.y)))
	if pad.x:
		side = "right"
		list.append(_strip(Vector2i(pad.x, span.y), Vector2i(room.size.x, 0)))
	# There is no next room for the door to lead to.
	if room.door_side != side:
		room.door_side = ""
	var plan := HousePlan.new()
	plan.title = room.title
	plan.rooms = list
	return plan

static func _busy(room: Room, side: String) -> int:
	return room.windows.get(side, []).size() + room.radiators.get(side, []).size() + room.air_conditioners.get(side, []).size() \
			+ room.cupboards.get(side, []).size()

static func _strip(size: Vector2i, at: Vector2i) -> Dictionary:
	var room := Room.new()
	room.size = size
	return {"room": room, "at": at}

# After the plot is loaded: the built things, and each room's own floor.
func finish(game: Node, clean := false) -> void:
	for entry: Dictionary in pieces:
		# A hall is put up in the running game, as no layout saves one.
		if entry.kind == "hall":
			entry.item = game.plot.items.size()
			entry.id = entry.plan.stand(game, ROOM_CELL, 0)
			entry.ids = _ids(game, entry.id + "_")
			entry.holder = ""
		if not _manual and entry.name in Devices.HOME_BATTERIES:
			_utility_wall(game, entry)
		if entry.kind == "badge": # A thing of the workshop, not salvage: it only hangs there.
			entry.badge = IdBadge.hang(game, entry.origin, 180.0)
		elif entry.kind == "kiosk": # Sol's, not salvage: it only stands there, its front to the workshop.
			entry.kiosk = SolKiosk.new()
			game.add_child(entry.kiosk)
			entry.kiosk.position = entry.origin
			entry.kiosk.setup(game.save)
		elif entry.kind in ["hung", "loose"]:
			var mounted := {}
			entry.recipe.mount(mounted, entry.id, entry.origin, PI)
			if clean:
				clean_finish(mounted)
			game.town.sync_frame(entry.id, mounted)
		elif entry.kind == "lift":
			entry.lift = VehicleLiftScript.stand(game.town, "car", entry.id, entry.at, 0.0)
			entry.ids = _ids(game, entry.id + "/")
			entry.holder = ""
		elif entry.kind == "lifted":
			entry.lift = VehicleLiftScript.stand(game.town, entry.name, entry.id, TRUCK_AT, PI)
			entry.ids = _ids(game, entry.id + "/")
			entry.holder = ""
	if rooms:
		for entry: Dictionary in rooms:
			game.plot.recipes["testing_" + entry.name] = {"source": entry.plan}
		var floors := game.get_node_or_null("RoomFloors")
		if floors:
			floors.free()
		RoomFloor.build(game, game.plot, not clean)
	for entry: Dictionary in pieces:
		if entry.kind == "object":
			entry.ids = _ids(game, entry.id + "/")
			entry.holder = ""
			if entry.has("cabinet"):
				entry.cabinet_ids = _ids(game, entry.cabinet + "/")
		elif entry.kind == "ware":
			entry.ids = _ids(game, entry.id + "_ware")
			entry.holder = game.state.line.catalog[entry.ids[0]].rests_on

func clean_finish(catalog: Dictionary) -> void:
	for spec: Dictionary in catalog.values():
		spec.weathered = false

# Build at the same mounts as the weathered assembly, outside the live catalog.
static func clean_copy(parent: Node3D, line: ScrapLine, id: String) -> ScrapComponent:
	var spec: Dictionary = line.catalog[id].duplicate()
	spec.weathered = false
	var part := COMPONENT.instantiate() as ScrapComponent
	part.collision_layer = 0
	part.collision_mask = 0
	parent.add_child(part)
	part.build(id, spec, line)
	return part

# These units stand beside a normal lining panel with only the front exposed for service.
func _utility_wall(game: Node, entry: Dictionary) -> void:
	var wall := ModularBuilding.new()
	wall.title = "Utility wall"
	wall.map_symbol = "building"
	wall.art = MODULES.art
	wall.parts = [MODULES.lining("rear", 2, Vector3(0, 0, -0.38), 2.0, 0.18)]
	var pose := layout.floor_pose(layout.floor_devices[entry.id])
	var mounted := {}
	var id: String = entry.id + "_wall"
	wall.mount(mounted, id, pose.origin, PI)
	game.town.sync_frame(id, mounted)
	entry.backdrop = mounted.keys()

static func _ids(game: Node, prefix: String) -> Array:
	return game.town.parts.keys().filter(func(id: String) -> bool: return id.begins_with(prefix))
