extends "res://tests/play_fixture.gd"

const Street := preload("res://scripts/salvage/street.gd")
const WallPipes := preload("res://scripts/salvage/wall_pipes.gd")
const Fence := preload("res://scripts/sites/fence.gd")
const RoomFloor := preload("res://scripts/sites/room_floor.gd")
const Grass := preload("res://scripts/sites/grass.gd")

# Pieces built after the street are not placed in its rooms yet.
const FURNISHED := ["microwave", "washer", "fridge", "dryer", "dishwasher", "oven", "countertop_oven", "dining_table",
		"chair", "bed", "low_table", "sofa", "toilet", "sink", "television", "kitchen_base", "kitchen_drawers",
		"kitchen_sink", "kitchen_tall", "armchair", "tv_cabinet", "bookshelf", "chest_freezer", "double_bed", "wardrobe", "chest_of_drawers", "desk", "bedside_table", "shower", "water_heater", "boiler", "dressing",
		"porch_bench", "washing_line", "garden_table", "garden_chair", "grill", "toy_box", "shoe_rack"]

# A first visit finds the street. It is an ordinary layout that can be changed and saved.
func run() -> void:
	await restore(true)
	_street()
	_fences()
	await _doors()
	await _move_a_house()
	_backups()
	finish()

func _street() -> void:
	var plot: PlotLayout = game.plot
	var houses := plot.items.filter(func(item: Dictionary) -> bool: return item.key == "frame")
	var roads := plot.items.filter(func(item: Dictionary) -> bool: return item.key == "road")
	check(houses.size() == 1 and roads.size() == 24 and plot.items.size() == 25,
		"A first visit finds one house, the road and the drive")
	var road: float = plot.corner().y + (Street.ROAD_ROW + 0.5) * PlotLayout.CELL
	var facing := true
	for index in houses.size():
		var at := plot.pose(index)
		facing = facing and signf(at.basis.z.z) == signf(road - at.origin.z)
	check(facing, "The front door faces the road")
	_furnished(plot)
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

# Each room has its own floor, flat enough to walk and work on.
func _floors(plot: PlotLayout) -> void:
	var floors := game.get_node("RoomFloors")
	var slabs := floors.find_children("*", "MeshInstance3D", true, false)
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
	check(top > 0.018 and top < 0.02 and floors.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"The floors just cover the ground beams and trip nobody")

# Low, solid and clear of everything the player uses.
func _fences() -> void:
	var plot: PlotLayout = game.plot
	var cells := Fence.cells(plot)
	check(cells.size() == 10, "Fences stand along every marked cell")
	var space := player.get_world_3d().direct_space_state
	var solid := func(cell: Vector2i, height: float) -> bool:
		var middle := plot.corner() + (Vector2(cell) + Vector2(0.5, 0.5)) * PlotLayout.CELL
		var at := Vector3(middle.x, height, middle.y + 0.7)
		return not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.LEFT, at + Vector3.RIGHT)).is_empty()
	check(cells.all(func(cell: Vector2i) -> bool: return solid.call(cell, 0.5) and not solid.call(cell, 1.3)),
		"A fence stops the player and is low enough to see over")
	var drive := Rect2i(Street.DRIVE, Vector2i(1, Street.ROAD_ROW - Street.DRIVE.y))
	check(cells.all(func(cell: Vector2i) -> bool:
		return not (plot.reserved.has_point(cell) or drive.has_point(cell) or cell.y == Street.ROAD_ROW)),
		"The drive, the road and the workshop stay open")
	var built := PlotLayout.new()
	built.place({"key": "frame", "cell": Vector2i(16, 0), "turn": 0, "size": Vector2i.ONE})
	check(Fence.cells(built).size() == 8 and Vector2i(16, 2) in Fence.cells(built),
		"A building put on a fence opens it there and moves nothing")

# Everything stands inside the lining, clear of everything else, with water where it is needed.
func _furnished(plot: PlotLayout) -> void:
	var devices := plot.floor_devices.values()
	var indoors := devices.slice(0, devices.size() - Street.YARD.size())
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
	var risers := runs.filter(func(run: Dictionary) -> bool: return run.capped and run.from.y > 0.1)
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
	var sills := true
	for id: String in parts:
		var spec: Dictionary = line.catalog[id]
		if spec.kind == "roof":
			var span: Vector2 = spec.footprint.size
			var edge: bool = spec.index in [0, roundi(span.x) - 1] or spec.quadrant.y in [0, roundi(span.y / spec.size.y) - 1]
			var reach := _reach(parts[id])
			eaves = eaves and edge == (maxf(reach.size.x - spec.size.x, reach.size.y - spec.size.y) > 0.3)
		elif spec.kind == "wall" and spec.has("opening") and spec.opening.y > 0.5:
			sills = sills and _reach(parts[id]).end.z > spec.size.z * 0.5 + 0.1
		elif spec.kind == "door" and not spec.get("inner_door", false):
			front = parts[id]
	check(eaves, "The plates at the edge of the roof carry the eaves, and only those")
	check(sills, "Every window has a sill that stands out")
	var steps := game.get_node("RoomFloors").get_children().filter(
			func(node: Node) -> bool: return node.name.begins_with("Doorstep"))
	var under: float = _reach(front).position.y + front.data.center.y
	check(steps.size() == 1 and steps[0].find_children("*", "CollisionObject3D", true, false).is_empty()
		and Vector2(steps[0].global_position.x - front.global_position.x, steps[0].global_position.z - front.global_position.z).length() < 0.3
		and under > RoomFloor.MAT_TOP, "A step lies before the front door, and the door swings over it: %.3f" % under)
	var areas := RoomFloor.step_areas(plot)
	var mat := Vector2(steps[0].global_position.x, steps[0].global_position.z) - plot.corner() + Vector2(0, 0.5)
	check(areas.size() == 1 and areas[0].has_point(mat) and not Grass._open(plot, [], areas, mat, 0.1)
		and Grass._open(plot, [], [], mat, 0.1), "No grass grows over the step")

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
	var outdoors := devices.slice(devices.size() - Street.YARD.size())
	var taken: Array[Rect2] = [Rect2(plot.bounds(plot.items[0])).grow(0.2 / PlotLayout.CELL)]
	for item: Dictionary in plot.items:
		if item.key == "road":
			taken.append(Rect2(plot.bounds(item)))
	check(outdoors.map(func(device: Dictionary) -> String: return device.key) == Street.YARD.map(func(row: Array) -> String: return row[0])
		and outdoors.all(func(device: Dictionary) -> bool:
			return taken.all(func(area: Rect2) -> bool: return not area.intersects(plot.floor_area(device)))),
		"The bench and the back yard furniture stand outside, clear of the walls and the road")

# The player waits out in the yard while every door swings.
func _doors() -> void:
	player.global_position = Vector3(0, 0.01, -62)
	await physics_frame
	var doors := parts.values().filter(func(part: ScrapComponent) -> bool: return part.data.get("inner_door", false))
	var blocked := doors.map(func(part: ScrapComponent) -> String: return part.toggle_door())
	var front := parts.values().filter(func(part: ScrapComponent) -> bool: return part.data.kind == "door" and not part.data.get("inner_door", false))
	check(front.size() == 1 and front[0].toggle_door().is_empty(), "The bench is clear of the front door")
	check(doors.size() == 4 and blocked.all(func(reason: String) -> bool: return reason.is_empty()),
		"No furniture stands in the way of an inner door: %s" % [blocked])

func _move_a_house() -> void:
	var plot: PlotLayout = game.plot
	var first: Dictionary = plot.items[0]
	check(plot.erase(first.cell), "The house of the street can be removed")
	var moved := first.duplicate()
	moved.cell = Vector2i(1, 10)
	check(plot.place(moved) and plot.save(slot).is_empty(), "Move it and save")
	await restore()
	check(game.plot.items.size() == 25 and game.plot.items[-1].cell == Vector2i(1, 10)
		and game.plot.floor_devices.size() == game.plot.recipes.family_house.source.furnishings().size() + Street.YARD.size(), "The changed street loads again as saved")

func _backups() -> void:
	var path := folder + "/previous.json"
	for text: String in ["first", "second"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"version": PlotLayout.VERSION - 1, "items": [], "note": text}))
		file.close()
		var layout := PlotLayout.new()
		check(not layout.read(path) and layout.items.size() == 25 and not FileAccess.file_exists(path),
			"The %s old layout is set aside for the street" % text)
	check(FileAccess.get_file_as_string(path + ".old").contains("first")
		and FileAccess.get_file_as_string(path + ".old2").contains("second"), "An earlier backup is kept")
