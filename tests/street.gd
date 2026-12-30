extends "res://tests/play_fixture.gd"

const WallPipes := preload("res://scripts/salvage/wall_pipes.gd")
const Fence := preload("res://scripts/sites/fence.gd")
const RoomFloor := preload("res://scripts/sites/room_floor.gd")
const Siding := preload("res://scripts/salvage/siding.gd")
const Platform := preload("res://scripts/sites/platform.gd")
const Grass := preload("res://scripts/sites/grass.gd")
const FrontYard := preload("res://scripts/sites/front_yard.gd")
# The street has about 3,100 meshes of its own. A graphics card holds only so many.
const MOST_MESHES := 4000
const ROAD_ROW := 7
const DRIVE := Vector2i(10, 4)
const YARD_DEVICES := ["porch_bench", "washing_line", "garden_table", "garden_chair", "garden_chair", "grill", "car"]

# Pieces built after the street are not placed in its rooms yet.
const FURNISHED := ["microwave", "washer", "fridge", "dryer", "dishwasher", "oven", "countertop_oven", "dining_table",
		"chair", "bed", "low_table", "sofa", "toilet", "sink", "television", "kitchen_base", "kitchen_drawers",
		"kitchen_sink", "kitchen_tall", "armchair", "tv_cabinet", "bookshelf", "chest_freezer", "double_bed", "wardrobe", "chest_of_drawers", "desk", "bedside_table", "shower", "water_heater", "boiler", "dressing",
		"porch_bench", "washing_line", "garden_table", "garden_chair", "grill", "toy_box", "shoe_rack", "car"]

# A first visit finds the street. It is an ordinary layout that can be changed and saved.
func run() -> void:
	await restore(true)
	_meshes()
	_street()
	_fences()
	await _front_yard()
	_around_a_moved_house()
	await _doors()
	await _carry_in()
	await _porch_off()
	await _move_a_house()
	_backups()
	await _rear_door()
	await _car()
	finish()

# Counted as the first map is built, so these are the street's alone.
func _meshes() -> void:
	var made := Geo._boxes.size() + Geo._drums.size() + Geo._rounded_meshes.size()
	check(made < MOST_MESHES, "Equal things share their meshes: %d separate ones" % made)

func _street() -> void:
	var plot: PlotLayout = game.plot
	var houses := plot.items.filter(func(item: Dictionary) -> bool: return item.key == "frame")
	var roads := plot.items.filter(func(item: Dictionary) -> bool: return item.key == "road")
	var drives := plot.items.filter(func(item: Dictionary) -> bool: return item.key == "driveway")
	check(houses.size() == 1 and roads.size() == 24 and drives.size() == 1 and plot.items.size() == 26,
		"A first visit finds one house, the road, the workshop's drive and a driveway")
	var area := plot.bounds(houses[0])
	check(area.position == Vector2i(0, 1) and (ROAD_ROW - area.end.y) * PlotLayout.CELL == 6.0,
		"The house stands back with 6 m of front yard")
	var drive := plot.bounds(drives[0])
	check(drive == Rect2i(7, 4, 1, 3) and drive.end.y == ROAD_ROW
		and roads.any(func(item: Dictionary) -> bool: return item.cell == Vector2i(drive.position.x, drive.end.y))
		and drive.position.x == area.end.x + 1, "The driveway runs 9 m from the road, one cell clear of the house")
	var road: float = plot.corner().y + (ROAD_ROW + 0.5) * PlotLayout.CELL
	var facing := true
	for index in houses.size():
		var at := plot.pose(index)
		facing = facing and signf(at.basis.z.z) == signf(road - at.origin.z)
	check(facing, "The front door faces the road")
	_furnished(plot)
	_standing(plot)
	_grass(plot)
	_floors(plot)
	_hung()
	_fitted_kitchen(plot)
	_radiators(plot)
	_yard(plot)
	_outside(plot)
	check(not FileAccess.file_exists(slot), "Nothing is saved until the player changes the street")
	check(parts.size() == line.catalog.size() and parts.size() > 200
		and parts.keys().all(func(id: String) -> bool: return line.catalog[id].kind != "road"),
		"The house and its furniture can be taken apart: %d parts" % parts.size())
	var tiles := game.get_node("Road").find_children("*", "CollisionObject3D", true, false)
	check(game.has_node("Road") and tiles.is_empty(), "The road is flat ground with nothing to trip on")

# Dry patches grow around the house and nowhere the player walks on a floor or a road.
func _grass(plot: PlotLayout) -> void:
	var grass := game.get_node("Grass")
	check(grass.find_children("*", "CollisionObject3D", true, false).is_empty(), "Grass blocks nothing")
	var bare: Array[Rect2i] = [plot.reserved]
	for item: Dictionary in plot.items:
		bare.append(plot.bounds(item))
	var blades := 0
	var clear := true
	for batch: MultiMeshInstance3D in grass.get_children():
		for i in batch.multimesh.instance_count:
			var at := batch.multimesh.get_instance_transform(i).origin
			var cell := Vector2i(((Vector2(at.x, at.z) - plot.corner()) / PlotLayout.CELL).floor())
			clear = clear and not bare.any(func(area: Rect2i) -> bool: return area.has_point(cell))
			blades += 1
	check(blades > 500 and grass.get_child_count() == 2, "Grass grows around the house in two batches, dirt and blades: %d pieces" % blades)
	check(clear, "No grass on the road, the drive, in the house or in the workshop area")
	var paved: Array[Rect2] = FrontYard.ground_areas(plot)
	var off := not paved.is_empty()
	for batch: MultiMeshInstance3D in grass.get_children():
		for i in batch.multimesh.instance_count:
			var at := batch.multimesh.get_instance_transform(i).origin
			off = off and not paved.any(func(spot: Rect2) -> bool: return spot.has_point(Vector2(at.x, at.z) - plot.corner()))
	check(off, "No grass on the path or in the flower bed")

# The lowest point of everything mounted for one object.
func _foot(object_id: String) -> float:
	var low := INF
	for part: ScrapComponent in parts.values():
		if part.data.get("object_id") == object_id:
			var box := Transform3D(part.data.basis, part.data.center) * AABB(-part.data.size * 0.5, part.data.size)
			low = minf(low, box.position.y)
	return low

# Furniture, appliances and kitchenware rose with the house they are in.
func _standing(plot: PlotLayout) -> void:
	var sunk := []
	var devices := plot.floor_devices.keys()
	for id: String in devices.slice(0, devices.size() - YARD_DEVICES.size()):
		if not is_equal_approx(plot.floor_pose(plot.floor_devices[id]).origin.y, Platform.HEIGHT) \
				or absf(_foot(id) - Platform.HEIGHT) > 0.02:
			sunk.append([id, plot.floor_devices[id].key, _foot(id)])
	check(devices.size() > 20 and sunk.is_empty(), "Everything in the house stands on its floor: %s" % [sunk])
	var ware := line.catalog.keys().filter(func(id: String) -> bool: return line.catalog[id].has("rests_on"))
	var loose := ware.filter(func(id: String) -> bool:
		var support: Dictionary = line.catalog[line.catalog[id].rests_on]
		var top := (Transform3D(support.basis, support.center) * AABB(-support.size * 0.5, support.size)).end.y
		return absf(_foot(line.catalog[id].object_id) - top) > 0.01)
	for id: String in devices.slice(devices.size() - YARD_DEVICES.size()):
		var at := plot.floor_pose(plot.floor_devices[id]).origin
		if not is_equal_approx(at.y, Platform.height_at(plot, at)) or absf(_foot(id) - at.y) > 0.02:
			loose.append([id, plot.floor_devices[id].key, _foot(id)])
	check(ware.size() > 0 and loose.is_empty(), "Kitchenware lies on its furniture and the yard things stand: %s" % [loose])
# Each room has its own floor, flat enough to walk and work on.
func _floors(plot: PlotLayout) -> void:
	var floors := game.get_node("RoomFloors")
	var houses := floors.get_children().filter(func(node: Node) -> bool: return node.name.begins_with("House"))
	check(houses.size() == 1, "One house has floors")
	var slabs: Array = houses[0].find_children("*", "MeshInstance3D", true, false)
	var rooms: Array = plot.recipes.family_house.source.rooms
	var looks := {}
	var area := 0.0
	var top := 0.0
	for slab: MeshInstance3D in slabs:
		looks[slab.material_override] = true
		area += slab.mesh.size.x * slab.mesh.size.z
		top = maxf(top, slab.global_position.y + slab.mesh.size.y * 0.5)
	var house := Vector2(plot.bounds(plot.items[0]).size) * PlotLayout.CELL
	check(slabs.size() == rooms.size() and looks.size() == 4 and is_equal_approx(area, house.x * house.y),
		"Every room of the house has a floor, in four finishes")
	var rise := top - plot.pose(0).origin.y
	check(rise > 0.018 and rise < 0.02 and houses[0].find_children("*", "CollisionObject3D", true, false).is_empty(),
		"The floors just cover the ground beams and trip nobody")

# Low, solid and clear of everything the player uses.
func _fences() -> void:
	var plot: PlotLayout = game.plot
	var cells := Fence.cells(plot)
	check(cells.size() == 8, "Fences stand along every marked cell")
	var space := player.get_world_3d().direct_space_state
	var solid := func(cell: Vector2i, height: float) -> bool:
		var middle := plot.corner() + (Vector2(cell) + Vector2(0.5, 0.5)) * PlotLayout.CELL
		var at := Vector3(middle.x, height, middle.y + 0.7)
		return not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.LEFT, at + Vector3.RIGHT)).is_empty()
	check(cells.all(func(cell: Vector2i) -> bool: return solid.call(cell, 0.5) and not solid.call(cell, 1.3)),
		"A fence stops the player and is low enough to see over")
	var drive := Rect2i(DRIVE, Vector2i(1, ROAD_ROW - DRIVE.y))
	check(cells.all(func(cell: Vector2i) -> bool:
		return not (plot.reserved.has_point(cell) or drive.has_point(cell) or cell.y == ROAD_ROW)),
		"The drive, the road and the workshop stay open")
	var built := PlotLayout.new()
	built.place({"key": "frame", "cell": Vector2i(16, 0), "turn": 0, "size": Vector2i.ONE})
	check(Fence.cells(built).size() == 6 and Vector2i(16, 2) in Fence.cells(built),
		"A building put on a fence opens it there and moves nothing")

# A path, a fence with openings wide enough for a sheet, and room to work on the walls.
func _front_yard() -> void:
	var plot: PlotLayout = game.plot
	var flat := ["Driveway", "FrontYard"].all(func(name: String) -> bool:
		return game.has_node(name) and game.get_node(name).find_children("*", "CollisionObject3D", true, false).is_empty())
	check(flat, "The driveway, path and flower bed block nothing")
	var yard := FrontYard.plan(plot)
	var house := plot.pose(0)
	var span := Vector2(plot.items[0].size) * BuildingBlueprint.SPACING
	var door := house * Vector3(0, 0, span.y * 0.5)
	var drive := Rect2()
	for item: Dictionary in plot.items:
		if item.key == "driveway":
			drive = Rect2(plot.corner() + Vector2(plot.bounds(item).position) * PlotLayout.CELL,
					Vector2(plot.bounds(item).size) * PlotLayout.CELL)
	var path: Array = yard.path.map(func(area: Rect2) -> Rect2: return Rect2(plot.corner() + area.position, area.size))
	var end := Vector2(door.x, door.z + FrontYard.STEPS_OUT)
	var joined: bool = not path.is_empty() and path[0].grow(0.1).has_point(end + Vector2(0, 0.05))
	for i in range(1, path.size()):
		joined = joined and path[i - 1].grow(0.1).intersects(path[i])
	check(joined and path[-1].grow(0.15).intersects(drive),
		"A path of %d slabs leads from the door's steps to the driveway" % path.size())
	var car := drive.grow_individual(FrontYard.DRIVE_MARGIN - 0.1, 0, FrontYard.DRIVE_MARGIN - 0.1, 0)
	# The head of the driveway is left out: the fence turns the corner there.
	car = Rect2(car.get_center().x - 1.9, car.position.y + 0.5, 3.8, car.size.y - 0.5)
	var parked := Rect2((car.position - plot.corner()) / PlotLayout.CELL, car.size / PlotLayout.CELL)
	check(not parked.intersects(Rect2(plot.bounds(plot.items[0])))
		and plot.floor_devices.values().all(func(device: Dictionary) -> bool:
			return device.key == "car" or not parked.intersects(plot.floor_area(device)))
		and yard.fences.all(func(run: Dictionary) -> bool: return not car.grow(-0.1).intersects(
			Rect2(plot.corner() + run.from, Vector2.ZERO).expand(plot.corner() + run.to).grow(0.05))),
		"A car fits on the driveway with a metre to open its doors")
	await physics_frame
	var space := player.get_world_3d().direct_space_state
	var line_z: float = plot.corner().y + ROAD_ROW * PlotLayout.CELL - FrontYard.FENCE_IN
	var blocked := func(x: float) -> bool:
		return not space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(x, 0.5, line_z - 0.6), Vector3(x, 0.5, line_z + 0.6))).is_empty()
	var open := func(middle: float) -> bool:
		return range(-17, 18).all(func(i: int) -> bool: return not blocked.call(middle + i * 0.1))
	check(open.call(door.x) and open.call(drive.get_center().x),
		"The front fence is open at least 3.5 m before the door and at the driveway")
	check(blocked.call(door.x - 5.0) and blocked.call(door.x + 5.0), "The front fence stands between the openings")
	# The lot: along the road, down the workshop side and into the board fence behind and to the left.
	var boards: Rect2 = SiteManager.YARD.BOUNDS
	var across := func(x: float, z: float) -> bool:
		return not space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(x - 0.6, 0.5, z), Vector3(x + 0.6, 0.5, z))).is_empty()
	var side: float = plot.corner().x + Rect2(plot.bounds(plot.items[0])).end.x * PlotLayout.CELL + FrontYard.SIDE_OUT
	var outer: float = drive.end.x + FrontYard.DRIVE_OUT
	var middle: float = house.origin.z
	check(across.call(outer, line_z - 1.0) and across.call(outer, drive.position.y + 1.0)
		and across.call(side, middle - 4.0) and across.call(side, boards.position.y + 0.3)
		and blocked.call(boards.position.x + 0.3), "A fence runs round the whole lot and joins the board fence")
	check(range(-17, 18).all(func(i: int) -> bool: return not across.call(side, middle + i * 0.1)),
		"The workshop side has a 3.5 m opening of its own")
	# A standing player, a metre out from every sheet of the right side and the back.
	var body := CapsuleShape3D.new()
	body.radius = 0.35
	body.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 7
	query.exclude = [player.get_rid()]
	var crowded := []
	var faces := {"right": 0, "back": 0}
	for id: String in parts:
		var part: ScrapComponent = parts[id]
		if line.catalog[id].kind != "wall":
			continue
		var out := part.global_basis.z
		var face := "right" if out.dot(house.basis.x) > 0.9 else ("back" if out.dot(-house.basis.z) > 0.9 else "")
		if face.is_empty():
			continue
		faces[face] += 1
		var spot := part.global_position + out * 1.0
		query.transform = Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.95, spot.z))
		if not space.intersect_shape(query, 1).is_empty():
			crowded.append(id)
	check(faces.right > 0 and faces.back > 0 and crowded.is_empty(),
		"There is room to work on every sheet of the right side and the back: %s %s" % [faces, crowded])
	_keeps_clear(plot, "the fresh street")

# Nothing of the yard under a house, in the workshop area or before a door.
func _keeps_clear(plot: PlotLayout, where: String) -> void:
	var yard := FrontYard.plan(plot)
	var solid: Array[Rect2] = [Rect2(Vector2(plot.reserved.position), Vector2(plot.reserved.size))]
	for item: Dictionary in plot.items:
		if item.key == "frame":
			solid.append(Rect2(plot.bounds(item)))
	var taken: Array = solid.map(func(cells: Rect2) -> Rect2:
		return Rect2(cells.position * PlotLayout.CELL, cells.size * PlotLayout.CELL))
	taken.append_array(yard.doors)
	var pieces: Array = yard.path.duplicate()
	pieces.append_array(yard.bed.map(func(piece: Dictionary) -> Rect2: return piece.area))
	pieces.append_array(yard.fences.map(func(run: Dictionary) -> Rect2:
		return Rect2(run.from, Vector2.ZERO).expand(run.to).grow(0.05)))
	var boards: Rect2 = SiteManager.YARD.BOUNDS # The fences run out to the plot's own.
	var inside := Rect2(boards.position - plot.corner(), boards.size).grow(0.06)
	check(pieces.all(func(piece: Rect2) -> bool:
		return inside.encloses(piece) and not taken.any(func(area: Rect2) -> bool: return area.intersects(piece.grow(-0.01)))),
		"Path, bed and fences keep clear of houses, doorways and the workshop in %s" % where)

# The yard follows the house wherever the editor puts it.
func _around_a_moved_house() -> void:
	var tried := 0
	for move: Array in [[Vector2i(1, 10), 0], [Vector2i(1, 10), 2], [Vector2i(0, 8), 1], [Vector2i(17, 7), 3], [Vector2i(0, 0), 0]]:
		var plot := PlotLayout.new()
		plot.build_street()
		var house: Dictionary = plot.items[0].duplicate()
		plot.erase(house.cell)
		plot.floor_devices.clear()
		house.cell = move[0]
		house.turn = move[1]
		if plot.place(house):
			tried += 1
			_keeps_clear(plot, "a house at %s turned %d" % [house.cell, house.turn])
	check(tried >= 3, "The house was tried in %d other places" % tried)

# Everything stands inside the lining, clear of everything else, with water where it is needed.
func _furnished(plot: PlotLayout) -> void:
	var devices := plot.floor_devices.values()
	var indoors := devices.slice(0, devices.size() - YARD_DEVICES.size())
	var keys := devices.map(func(device: Dictionary) -> String: return device.key)
	check(indoors.size() == game.plot.recipes.family_house.source.furnishings().size() and FURNISHED.all(func(key: String) -> bool: return key in keys),
		"The house holds what the street was furnished with")
	var inside := Rect2(plot.bounds(plot.items[0])).grow(-WallPipes.LINING_FACE / PlotLayout.CELL)
	check(indoors.all(func(device: Dictionary) -> bool:
		return inside.encloses(plot.floor_area(device)) and plot.floor_problem(device.duplicate()) in ["", "Leave room between devices"]),
		"Nothing sticks through a wall")
	var apart := true
	for i in devices.size():
		for j in range(i + 1, devices.size()):
			apart = apart and not plot.floor_area(devices[i]).grow(-0.001).intersects(plot.floor_area(devices[j]))
	check(apart, "Nothing stands inside anything else")
	var walls: Array[Rect2] = []
	var house := Rect2(plot.bounds(plot.items[0]))
	for slot: String in plot.items[0].fittings:
		if slot.begins_with("inner:"):
			var ends := slot.split_floats(":", false)
			var from := Vector2(ends[1], ends[2]) * 0.01 / PlotLayout.CELL
			var to := Vector2(ends[3], ends[4]) * 0.01 / PlotLayout.CELL
			walls.append(Rect2(house.position + from, to - from).grow(0.05 / PlotLayout.CELL))
	check(walls.size() > 8 and indoors.all(func(device: Dictionary) -> bool:
		return walls.all(func(wall: Rect2) -> bool: return not wall.intersects(plot.floor_area(device)))),
		"Nothing sticks through an inner wall")
	var runs := WallPipes.plan(plot)
	var floor_y := plot.pose(0).origin.y
	var risers := runs.filter(func(run: Dictionary) -> bool: return run.capped and run.from.y > floor_y + 0.1)
	var piped := keys.filter(func(key: String) -> bool: return key in WallPipes.PIPED)
	check(piped.size() == 6 and risers.size() == piped.size() * 2,
		"Water and drain reach the washer, dishwasher, both sinks, the toilet and the shower")

# A wall cupboard hangs on the lining, so the board behind it waits for the cupboard.
func _hung() -> void:
	var boxes := line.catalog.keys().filter(func(id: String) -> bool: return "_hung_" in id and id.ends_with("_box"))
	var held := boxes.all(func(box: String) -> bool:
		var door := box.trim_suffix("box") + "door"
		return door in line.catalog[box].requires and line.catalog.values().any(func(spec: Dictionary) -> bool:
			return spec.kind == "lining" and box in spec.get("requires", [])))
	check(boxes.size() == 4 and held, "Four wall cupboards hang on the lining and hold it")
	check(boxes.all(func(box: String) -> bool:
		return parts[box].bolts.all(func(bolt: Node3D) -> bool: return bolt.position.z < line.catalog[box].size.z * 0.5)),
		"Their screws are inside, behind the door")

# Inspect the actual detachable loads in the house. The drawer must take
# the whole tray, while the two worktop screws hide behind the upper front.
func _fitted_kitchen(plot: PlotLayout) -> void:
	for id: String in plot.floor_devices:
		var key: String = plot.floor_devices[id].key
		if key not in ["kitchen_base", "kitchen_tall", "kitchen_drawers", "kitchen_sink"]:
			continue
		var frame: ScrapComponent = parts[id + "/carcass"]
		var plinth := frame.shell.find_child("ToeKick", true, false) as MeshInstance3D
		check(plinth != null and plinth.position.z < 0, key + " has a recessed base on the frame")
		if key == "kitchen_tall":
			_panel(parts[id + "/door_low"], 1)
			_panel(parts[id + "/door_high"], -1)
			continue
		var cover: ScrapComponent
		if key == "kitchen_drawers":
			for i in range(1, 4):
				cover = parts[id + "/drawer_" + str(i)]
				_panel(cover, 0)
				var tray := cover.shell.find_child("DrawerTray", true, false)
				check(tray != null and tray.get_child_count() == 4, "Drawer %d carries both sides, back and bottom" % i)
		else:
			cover = parts[id + "/door"]
			_panel(cover, 1)
		var sink := key == "kitchen_sink"
		var top: ScrapComponent = parts[id + ("/sink_top" if sink else "/worktop")]
		var wood := top.shell.find_child("WalnutWorktop", true, false)
		check(wood != null and wood.get_child_count() == (4 if sink else 1), key + " keeps its walnut with the top")
		var hidden: bool = cover.id in top.data.requires and top.bolts.size() == 2
		for head: Node3D in top.bolts:
			var at := cover.to_local(head.global_position)
			var half: Vector3 = cover.data.size * 0.5
			hidden = hidden and absf(at.x) < half.x and absf(at.y) < half.y and at.z + 0.007 < half.z - 0.02
		check(hidden, key + " covers the worktop screws until the front comes away")
		if sink:
			var tap: ScrapComponent = parts[id + "/tap"]
			var basin: ScrapComponent = parts[id + "/basin"]
			check(tap.shell.find_child("MixerPlate", true, false) != null
				and basin.shell.find_child("InsetBowl", true, false) != null
				and tap.id in basin.data.requires and basin.id in top.data.requires,
				"The mixer, ceramic bowl and sink top lift as three separate loads in order")
	for id: String in parts:
		if "_hung_" in id and id.ends_with("_door"):
			_panel(parts[id], -1)

func _panel(part: ScrapComponent, grip_side: int) -> void:
	var panel := part.shell.find_child("CreamPanel", true, false) as MeshInstance3D
	var pull := part.shell.find_child("BrassPull", true, false) as MeshInstance3D
	check(panel != null and pull != null and signf(pull.position.y) == grip_side
		and is_equal_approx(pull.position.z - panel.position.z, 0.01),
		part.id + " carries its inset panel and a reachable brass pull")

# Radiators have open floor in front, clear of the furniture and of every other part on the walls.
func _radiators(plot: PlotLayout) -> void:
	var found := parts.values().filter(func(part: ScrapComponent) -> bool: return "_radiator_" in part.id)
	var clashes := []
	for part: ScrapComponent in found:
		var box := part.global_transform * AABB(-part.data.size * 0.5, part.data.size).grow(-0.003)
		var front := box.merge(part.global_transform * AABB(Vector3(-0.1, -0.1, 0), Vector3(0.2, 0.2, 0.4)))
		for device: Dictionary in plot.floor_devices.values():
			if front.intersects(plot.floor_pose(device) * Devices.bounds(device.key)):
				clashes.append("%s: %s" % [part.id, device.key])
		for other: ScrapComponent in parts.values():
			if other != part and other.data.kind in ["part", "lining", "door"]:
				if box.intersects(other.global_transform * AABB(-other.data.size * 0.5, other.data.size)) \
						and other.data.get("object_id") == part.data.object_id:
					clashes.append("%s: %s" % [part.id, other.id])
	check(found.size() == 5 and clashes.is_empty(), "Every radiator hangs clear: %s" % [clashes])

# Seen from the road it is a house: eaves, window sills and a step under the door.
func _outside(plot: PlotLayout) -> void:
	var front: ScrapComponent
	var eaves := true
	var roof := AABB()
	var sills := true
	var windows := 0
	for id: String in parts:
		var spec: Dictionary = line.catalog[id]
		if spec.kind == "roof":
			var reach := _reach(parts[id])
			eaves = eaves and maxf(reach.size.x - spec.size.x, reach.size.y - spec.size.y) < 0.1
		elif spec.kind == "slope":
			var pose: Transform3D = spec.footprint.pose.affine_inverse() * parts[id].global_transform
			var cover := pose * _reach(parts[id])
			roof = cover if roof == AABB() else roof.merge(cover)
		elif spec.kind == "siding" and spec.has("opening"):
			# Measured from the steel sheet behind it.
			windows += 1
			var steel: float = BuildingModules.POST * 0.5 + BuildingModules.SKIN * 0.5 - (Siding.FACE + Siding.BACK) * 0.5
			sills = sills and _reach(parts[id]).end.z > steel + 0.1
		elif spec.kind == "door" and not spec.get("inner_door", false) and "_front_" in id:
			front = parts[id]
	check(eaves, "The steel plates have no eaves of their own under the pitched roof")
	check(absf(roof.size.x - 18) > 1.0 and roof.end.x > 9.6 and roof.position.x < -9.6 and roof.end.z > 6.6
		and roof.position.z < -6.6 and roof.end.y > 5.5 and roof.end.y < 6.5 and roof.position.y > 3.0,
		"A pitched roof reaches past every wall and stays clear of the doors: %s" % roof)
	check(sills and windows == 11, "Every window has a sill that stands out")
	_bench_clear(plot)
	_porch(plot, front)
	_jambs()
	_seams()

# A lining beside an outer door brings a casing, so nobody looks into the hollow of the wall.
func _jambs() -> void:
	var open := []
	var doors := 0
	for door: ScrapComponent in parts.values():
		if door.data.kind != "door" or door.data.get("inner_door", false) or door.data.has("house_hinge"):
			continue
		doors += 1
		for side: float in [-1.0, 1.0]:
			var jamb: Vector3 = door.data.center + door.data.basis.x * side * door.data.size.x * 0.5
			if not parts.values().any(func(part: ScrapComponent) -> bool:
				return part.data.get("casings", []).any(func(end: float) -> bool:
					var off: Vector3 = part.data.center + part.data.basis.x * end * part.data.size.x * 0.5 - jamb
					return absf(off.dot(door.data.basis.x)) < 0.03 and absf(off.dot(door.data.basis.z)) < 0.35)):
				open.append("%s %d" % [door.id, side])
	check(doors == 1 and open.is_empty(), "A casing closes the wall on both sides of the rear door: %s" % [open])
	_loose_board()

# The casing stays in the doorway: a board taken down lies and stacks as a flat board.
func _loose_board() -> void:
	for part: ScrapComponent in parts.values():
		if not part.data.has("casings"):
			continue
		var loose: ScrapComponent = preload("res://scenes/salvage/scrap_component.tscn").instantiate()
		root.add_child(loose)
		loose.build(part.id, part.data, line)
		var cased := not loose.find_children("Casing", "", true, false).is_empty()
		loose.pack()
		check(cased and loose.find_children("Casing", "", true, false).is_empty(),
				"A loose board leaves its casing behind")
		loose.free()
		return

# The ribs keep one pitch from bay to bay, so one lies over every seam between sheets.
func _seams() -> void:
	var rows := {}
	for part: ScrapComponent in parts.values():
		if part.data.kind != "slope":
			continue
		var key := Vector2i(roundi(part.data.center.y * 100), 1 if part.data.basis.z.z > 0 else -1)
		if not rows.has(key):
			rows[key] = []
		for x: float in part.data.ribs:
			rows[key].append((part.data.center + part.data.basis.x * x).x)
	var even := not rows.is_empty()
	for ribs: Array in rows.values():
		ribs.sort()
		for i in range(1, ribs.size()):
			even = even and absf(ribs[i] - ribs[i - 1] - 0.25) < 0.001
	check(even, "The roof's ribs run at one pitch across all the bays, in %d rows" % rows.size())

# Raised on concrete, with the porch before the front door and the door swinging over its mat.
func _porch(plot: PlotLayout, front: ScrapComponent) -> void:
	var floor_y := plot.pose(0).origin.y
	var under: float = _reach(front).position.y + front.data.center.y - floor_y
	var mat: ScrapComponent = parts["plot_000_porch_mat"]
	var mat_top: float = mat.data.center.y + mat.data.size.z * 0.5 - floor_y
	var steps := game.get_node("RoomFloors").get_children().filter(
			func(node: Node) -> bool: return node.name.begins_with("Doorstep"))
	check(is_equal_approx(floor_y, Platform.HEIGHT) and steps.is_empty() and under > mat_top
		and Vector2(mat.global_position.x - front.global_position.x, mat.global_position.z - front.global_position.z).length() < 1.0,
		"The house stands on its platform and the door swings over the mat: %.3f" % under)
	var areas := RoomFloor.step_areas(plot)
	var deck := Vector2(mat.global_position.x, mat.global_position.z) - plot.corner()
	check(areas.size() == 2 and areas[0].has_point(deck) and not Grass._open(plot, [], areas, deck, 0.1),
		"No grass grows through the porch")
	var bare := PlotLayout.new()
	var item := {"key": "frame", "cell": Vector2i(0, 8), "turn": 0, "size": Vector2i(2, 1),
			"fittings": {"front:0:0": "single_door"}}
	check(bare.place(item) and is_zero_approx(bare.pose(0).origin.y) and not bare.porch_area(bare.items[0]).has_area()
		and RoomFloor.step_areas(bare).size() == 1, "A bare frame stays on the ground, with a plain doorstep")

# The bench by the front door stands against the siding, not in it.
func _bench_clear(plot: PlotLayout) -> void:
	var house: Transform3D = plot.pose(0).affine_inverse()
	var benches := plot.floor_devices.values().filter(func(device: Dictionary) -> bool: return device.key == "porch_bench")
	var front := -INF
	for part: ScrapComponent in parts.values():
		if part.data.kind == "siding" and "_front_" in part.id:
			front = maxf(front, (house * part.global_transform * _reach(part)).end.z)
	var bench: AABB = house * plot.floor_pose(benches[0]) * Devices.bounds("porch_bench")
	check(benches.size() == 1 and bench.position.z > Siding.FACE + plot.items[0].size.y * 3.0,
		"The porch bench stands clear of the boards: %.3f behind it, boards and sills out to %.3f" % [bench.position.z, front])

# Everything a part draws, in its own space. Drawn afresh: headless keeps nothing of a batched mesh.
func _reach(part: ScrapComponent) -> AABB:
	var model := Node3D.new()
	part.data.art.build(model, part.data)
	var box := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mesh.transform * mesh.get_aabb())
	model.free()
	return box

# The outdoor pieces stand outside, off the road.
func _yard(plot: PlotLayout) -> void:
	var devices := plot.floor_devices.values()
	var outdoors := devices.slice(devices.size() - YARD_DEVICES.size())
	var taken: Array[Rect2] = [Rect2(plot.bounds(plot.items[0])).grow(0.2 / PlotLayout.CELL)]
	for item: Dictionary in plot.items:
		if item.key in ["road", "driveway"]:
			taken.append(Rect2(plot.bounds(item)))
	check(outdoors.map(func(device: Dictionary) -> String: return device.key) == YARD_DEVICES
		and outdoors.all(func(device: Dictionary) -> bool:
			# The car stands on the driveway, which _car() checks.
			return device.key == "car" or taken.all(func(area: Rect2) -> bool: return not area.intersects(plot.floor_area(device)))),
		"The bench and the back yard furniture stand outside, clear of the walls and the road")

# The player waits out in the yard while every door swings.
func _doors() -> void:
	player.global_position = Vector3(0, 0.01, -62)
	await physics_frame
	var doors := parts.values().filter(func(part: ScrapComponent) -> bool: return part.data.get("inner_door", false))
	var blocked := doors.map(func(part: ScrapComponent) -> String: return part.toggle_door())
	var outer := parts.values().filter(func(part: ScrapComponent) -> bool: return part.data.kind == "door" and not part.data.get("inner_door", false))
	var swings := outer.map(func(part: ScrapComponent) -> String: return part.toggle_door())
	check(outer.size() == 3 and swings.all(func(reason: String) -> bool: return reason.is_empty()),
		"The bench and the yard furniture are clear of the front and back doors: %s" % [swings])
	check(doors.size() == 4 and blocked.all(func(reason: String) -> bool: return reason.is_empty()),
		"No furniture stands in the way of an inner door: %s" % [blocked])
	await _straight_through()

# With both outer doors open, a standing player gets from the front yard to the back yard.
func _straight_through() -> void:
	for i in 60:
		await physics_frame
	var house: Transform3D = game.plot.pose(0)
	var body := CapsuleShape3D.new()
	body.radius = 0.34
	body.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 7
	query.exclude = [player.get_rid()]
	var route: Array[Vector2] = [Vector2(0, 8.5), Vector2(0, 0.5), Vector2(2.42, 0), Vector2(2.42, -4.9), Vector2(1.2, -5.4),
			Vector2(1.2, -7.6)]
	var hits := []
	for i in range(1, route.size()):
		var steps := ceili(route[i - 1].distance_to(route[i]) / 0.2)
		for k in steps + 1:
			var at := route[i - 1].lerp(route[i], float(k) / steps)
			query.transform = Transform3D(Basis.IDENTITY, house * Vector3(at.x, 0.95, at.y))
			for hit: Dictionary in player.get_world_3d().direct_space_state.intersect_shape(query, 4):
				var name: String = hit.collider.id if hit.collider is ScrapComponent else str(hit.collider.name)
				if name not in hits:
					hits.append(name)
	check(hits.is_empty(), "There is a straight way from the front yard through the house to the back yard: %s" % [hits])

func _device(key: String) -> ScrapComponent:
	for part: ScrapComponent in parts.values():
		var id: String = part.data.get("object_id", "")
		if game.plot.floor_devices.has(id) and game.plot.floor_devices[id].key == key \
				and ScrapLine.device_part(part.data) and line.can_lift_device(id):
			return part
	return null

# House space, where Y 0 is the floor and the yard is below it.
func _walk_to_house(points: Array) -> bool:
	for point: Vector2 in points:
		var goal: Vector3 = game.plot.pose(0) * Vector3(point.x, 0, point.y)
		if not await walk_to(Vector2(goal.x, goal.z)):
			return false
	return true

# Stand at one place, turn towards another and press G.
func _drop_from(stand: Vector3, aim: Vector3) -> bool:
	var at: Transform3D = game.plot.pose(0)
	player.global_position = at * (stand + Vector3.UP * 0.01)
	await physics_frame
	look(at * aim)
	return tool.drop()

# Up the steps and in through the open front door with the biggest load, then set loads down.
func _carry_in() -> void:
	var at: Transform3D = game.plot.pose(0)
	var yard := -Platform.HEIGHT
	player.global_position = at * Vector3(0, yard + 0.01, 11)
	await physics_frame
	check(game.town.pick_up_device(_device("double_bed")), "Lift the double bed")
	var up := await _walk_to_house([Vector2(0, 7.5), Vector2(0, 4)])
	check(up and absf(player.global_position.y - Platform.HEIGHT) < 0.03,
		"Walk up the steps and inside with it: %.2f" % player.global_position.y)
	var down := await _walk_to_house([Vector2(0, 7.5), Vector2(0, 10)])
	check(down and absf(player.global_position.y) < 0.03, "Walk down to the yard with it: %.2f" % player.global_position.y)
	check(await _drop_from(Vector3(-4, yard, 10.5), Vector3(-6, yard, 10.5)), "Set the bed down in the yard")
	# A loose load falls onto whatever is under it, and is not lost in the concrete.
	var box: ScrapComponent = parts["plot_000_porch_mailbox"]
	for spot: Array in [[Vector3(0, 0, 5.6), Vector3(0, 0, 4), "inside"],
			[Vector3(-7, yard, 9), Vector3(-7, yard, 7.5), "in the yard"]]:
		check(game.town.pick_up(box), "Pick up the mailbox")
		var placed: bool = await _drop_from(spot[0], spot[1])
		for i in 90:
			await physics_frame
		var height: float = box.global_position.y - at.origin.y
		check(placed and height > spot[1].y - 0.01 and height < spot[1].y + 0.4,
			"Set it down %s: %.2f" % [spot[2], height])
	var chair := _device("chair")
	for spot: Array in [[Vector3(0, 0, 7.3), Vector3(1.6, 0, 7.5), "on the porch"],
			[Vector3(-3, yard, 9.5), Vector3(-1.5, yard, 9.5), "in the yard"],
			[Vector3(0, 0, 5.6), Vector3(0, 0, 4), "inside"]]:
		check(game.town.pick_up_device(chair), "Lift a chair")
		var placed: bool = await _drop_from(spot[0], spot[1])
		var height: float = chair.data.origin.y - at.origin.y
		check(placed and absf(height - spot[1].y) < 0.02, "Set it down %s: %.2f" % [spot[2], height])

# A half of the deck comes up once nothing stands on it. The bench holds the other one.
func _porch_off() -> void:
	# The walk and carry checks leave both leaves swung into the work area.
	# Shut them to clear the deck for the ladder and the porch hardware.
	var door := parts["plot_000_door_front_8"] as ScrapComponent
	var side := parts[door.id + "_right"] as ScrapComponent
	var closed := door.toggle_door().is_empty() and side.toggle_door().is_empty()
	for step in 26:
		await physics_frame
	check(closed and not door.door_open and not side.door_open, "Both leaves close before work on the porch")
	# The mat has to be gone from the boards for a physics step before they come up.
	check(strip("plot_000_porch_mat") and game.town.drop_at(Vector3(-20, 0.3, -58)), "Take up the doormat")
	await physics_frame
	await physics_frame
	# The roof from the top: both iron sheets, then the frames. Each is gone for a step before the next.
	for key: String in ["roof_0", "roof_1", "frame_0", "frame_1"]:
		check(strip("plot_000_porch_" + key) and game.town.drop_at(Vector3(-24 - line.dropped.size() % 4 * 3.0, 0.3, -66)),
			"Take down the porch " + key)
		await physics_frame
		await physics_frame
	var deck: ScrapComponent = parts["plot_000_porch_deck_0"]
	var lifted := strip(deck.id)
	var dropped: bool = lifted and game.town.drop_at(Vector3(-22, 0.3, -58))
	check(dropped, "Take up the deck in front of the door (held '%s', access '%s', joint '%s')" %
			[line.held, game.town.access_blocker(deck.id), line.blocker(deck.id, 0)])
	await physics_frame
	await physics_frame
	var laden: ScrapComponent = parts["plot_000_porch_deck_1"]
	check(not strip(laden.id) and game.town.access_blocker(laden.id) == "Clear the porch floor first",
		"The deck under the bench waits for the bench")

# A back door gets plain steps, not a second porch.
func _rear_door() -> void:
	var layout := PlotLayout.new()
	check(layout.place({"key": "frame", "cell": Vector2i(2, 8), "turn": 0, "size": Vector2i.ONE, "fittings":
			{BuildingBlueprint.LINING: "wood", "front:2:0": "single_door", "rear:2:0": "single_door"}})
		and layout.save(slot).is_empty(), "A small house with a front and a back door")
	await restore()
	var steps := get_nodes_in_group(Platform.STEP_GROUP).filter(func(node: Node) -> bool: return game.is_ancestor_of(node))
	check(steps.size() == 2 and Platform.MARGIN + Platform.RAMP <= 1.2 and RoomFloor.step_areas(game.plot).size() == 2,
		"The porch is at the front only, and the back steps stay within 1.2 m of the wall")
	var at: Transform3D = game.plot.pose(0)
	# Beside the doorway, away from the hinge, inside the back fence and out of the door's swing.
	player.global_position = at * Vector3(-1.8, -Platform.HEIGHT + 0.01, -4.5)
	await physics_frame
	var door: ScrapComponent = parts["plot_000_door_rear_2"]
	var opened := door.toggle_door()
	for i in 40:
		await physics_frame
	var foot := at * Vector3(0, 0, -5.4)
	var goal := at * Vector3(0, 0, -1)
	check(opened.is_empty() and await walk_to(Vector2(foot.x, foot.z)) and await walk_to(Vector2(goal.x, goal.z))
		and absf(player.global_position.y - Platform.HEIGHT) < 0.03, "The back door swings out and the steps walk up to it")
	check(await walk_to(Vector2(foot.x, foot.z)) and absf(player.global_position.y) < 0.03, "And down again")

func _move_a_house() -> void:
	var plot: PlotLayout = game.plot
	var first: Dictionary = plot.items[0]
	check(plot.erase(first.cell), "The house of the street can be removed")
	var moved := first.duplicate()
	moved.cell = Vector2i(1, 10)
	check(plot.place(moved) and plot.save(slot).is_empty(), "Move it and save")
	await restore()
	check(game.plot.items.any(func(item: Dictionary) -> bool: return item.key == "driveway" and item.cell == Vector2i(7, 4))
		and game.has_node("Driveway/Slab"), "The driveway is kept when the street is saved and loaded")
	check(game.plot.items.size() == 26 and game.plot.items[-1].cell == Vector2i(1, 10)
		and game.plot.floor_devices.size() == game.plot.recipes.family_house.source.furnishings().size() + YARD_DEVICES.size(), "The changed street loads again as saved")

func _backups() -> void:
	var path := folder + "/previous.json"
	for text: String in ["first", "second"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"version": PlotLayout.VERSION - 1, "items": [], "note": text}))
		file.close()
		var layout := PlotLayout.new()
		check(not layout.read(path) and layout.items.size() == 26 and not FileAccess.file_exists(path),
			"The %s old layout is set aside for the street" % text)
	check(FileAccess.get_file_as_string(path + ".old").contains("first")
		and FileAccess.get_file_as_string(path + ".old2").contains("second"), "An earlier backup is kept")

func _car_id(plot: PlotLayout) -> String:
	for id: String in plot.floor_devices:
		if plot.floor_devices[id].key == "car":
			return id
	return ""

# The family's car on their driveway: room all round it, and every way in can be worked where it stands.
func _car() -> void:
	DirAccess.remove_absolute(slot)
	await restore(true)
	var plot: PlotLayout = game.plot
	var id := _car_id(plot)
	var car := Rect2(plot.floor_area(plot.floor_devices[id]).position * PlotLayout.CELL,
			plot.floor_area(plot.floor_devices[id]).size * PlotLayout.CELL)
	var drive := Rect2()
	var house := Rect2()
	for item: Dictionary in plot.items:
		var area := Rect2(Vector2(plot.bounds(item).position) * PlotLayout.CELL, Vector2(plot.bounds(item).size) * PlotLayout.CELL)
		if item.key == "driveway":
			drive = area
		elif item.key == "frame":
			house = area
	var yard := FrontYard.plan(plot)
	var others: Array = [house] + yard.path + yard.bed.map(func(piece: Dictionary) -> Rect2: return piece.area)
	others.append_array(yard.fences.map(func(run: Dictionary) -> Rect2:
		return Rect2(run.from, Vector2.ZERO).expand(run.to).grow(0.05)))
	check(drive.encloses(car) and not others.any(func(area: Rect2) -> bool: return area.intersects(car)),
		"The car stands inside the driveway, touching no fence, house, bed or path: %s in %s" % [car, drive])
	var pose := plot.floor_pose(plot.floor_devices[id])
	var road_z: float = plot.corner().y + (ROAD_ROW + 0.5) * PlotLayout.CELL
	check(pose.basis.z.z > 0.9 and road_z > pose.origin.z, "The car's front is towards the road")
	var clear := true
	for batch: MultiMeshInstance3D in game.get_node("Grass").get_children():
		for i in batch.multimesh.instance_count:
			var at := batch.multimesh.get_instance_transform(i).origin
			clear = clear and not car.has_point(Vector2(at.x, at.z) - plot.corner())
	check(clear, "No grass grows under the car")
	# Down the front path to the driveway and back, on foot.
	var path: Array = yard.path.map(func(area: Rect2) -> Vector2: return plot.corner() + area.get_center())
	player.global_position = Vector3(path[0].x, 0.01, path[0].y)
	await physics_frame
	var walked := true
	var goal := Vector2(plot.corner().x + drive.position.x + 0.3, path[-1].y)
	for point: Vector2 in path + [goal]:
		walked = walked and await walk_to(point)
	path.reverse()
	for point: Vector2 in path:
		walked = walked and await walk_to(point)
	check(walked, "The front path stays walkable from the door's steps to the driveway")
	var ring := Rect2(plot.corner() + car.position, car.size).grow(0.6)
	var corners := [ring.position, Vector2(ring.end.x, ring.position.y), ring.end, Vector2(ring.position.x, ring.end.y)]
	player.global_position = Vector3(ring.position.x, 0.01, ring.position.y)
	await physics_frame
	var round_it := true
	for i in [1, 2, 3, 0, 3, 2, 1, 0]:
		round_it = round_it and await walk_to(corners[i])
	check(round_it, "A player walks right round the car, both ways")
	var missed: Array[String] = []
	var loads := 0
	# The hood, doors and wheels are free at once. The bumpers and tailgate wait for what covers them.
	for key: String in ["wheel_fl", "wheel_rl", "wheel_fr", "wheel_rr", "hood", "door_l", "door_r",
			"front_bumper", "seat_l", "seat_r", "bench", "rear_window", "tailgate", "rear_bumper"]:
		var part: ScrapComponent = parts[id + "/" + key]
		if not line.blocker(part.id).is_empty():
			missed.append("%s blocked: %s" % [key, line.blocker(part.id)])
			break
		for i in part.bolts.size():
			if _at_car(part, i, pose.origin):
				turn_bolt(10)
			else:
				missed.append("%s fastener %d" % [key, i + 1])
				game.town.turn(part, i, 10)
		if not game.town.pick_up(part) or not game.town.drop_at(Vector3(-20 - loads % 4 * 2, 0.5, -50 - loads / 4 * 4)):
			missed.append("take " + key)
			break
		loads += 1
		await physics_frame
		await physics_frame
	check(missed.is_empty() and loads == 14, "Every way into the car is worked on the driveway: %s" % [missed])

# Stand beside the parked car, clear of the fence and the house, with one fastener under the crosshair.
func _at_car(part: ScrapComponent, bolt: int, middle: Vector3) -> bool:
	var point := part.bolts[bolt].global_position
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	for x: float in [1.25, 1.45, 1.1, 0.6, 0.0]:
		for side: float in [1.0, -1.0]:
			for step in range(-11, 12):
				var at := Vector3(middle.x + x * side, 0.01, middle.z + step * 0.3)
				if x < 1.0 and absf(step * 0.3) < 2.4:
					continue
				query.transform.origin = at + player.get_node("Collider").position
				if not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
					continue
				player.global_position = at
				look(point)
				if tool.target == part and tool.bolt_index == bolt:
					return true
	return false
