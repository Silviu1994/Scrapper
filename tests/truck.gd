extends "res://tests/play_fixture.gd"

# The truck itself: from the ramp through the trailer and the passage into the cab and back, closed all
# round, with what stands in it where it belongs. Then the same walk with longer trailers.
const Layout := preload("res://scripts/factory/truck_layout.gd")
const Cabin := preload("res://scripts/factory/cabin.gd")
const PRESSED_STEEL := preload("res://data/materials/washer.gdshader")

var crawler: Node3D

func run() -> void:
	spare_tools = []
	var layout := PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "washer", "x": -80, "z": -800, "turn": 0}
	check(layout.save(slot).is_empty(), "Save an isolated layout with one washing machine")
	await restore()
	crawler = game.town.crawler
	_fittings()
	_clean_workshop()
	await _walk("The small truck")
	_closed("The small truck")
	_shared_meshes()
	_no_dust_inside("The small truck")
	_dust_follows_a_turned_truck()
	_toys()
	_driver_seat()
	await _side_doors("The small truck")
	await _radio()
	await _set_down()
	await _through_door(parts["device_1/top"])
	for panels: int in [5, 7]:
		await _longer(panels)
	finish()

func _clean_workshop() -> void:
	for equipment: Node3D in [crawler, game.town.radio, game.town.worktable, game.town.cart]:
		check(not _has_corrosion(equipment), "%s has no salvage corrosion" % equipment.name)
	check(_has_corrosion(parts["device_1/top"]), "The washer still uses its weathered finish")

func _has_corrosion(item: Node3D) -> bool:
	for geometry: GeometryInstance3D in item.find_children("*", "GeometryInstance3D", true, false):
		if geometry.material_override:
			if _is_corroded(geometry.material_override):
				return true
		elif geometry is MeshInstance3D and geometry.mesh:
			for surface in geometry.mesh.get_surface_count():
				if _is_corroded(geometry.get_active_material(surface)):
					return true
	return false

func _is_corroded(material: Material) -> bool:
	var finish := material as ShaderMaterial
	if not finish:
		return false
	return finish.shader in [Geo.CORROSION, Geo.CORROSION_TWO_SIDED] or (
		finish.shader == PRESSED_STEEL and finish.get_shader_parameter("corroded"))

# A graphics card holds only so many meshes, and a street has thousands of boxes of a few sizes.
func _shared_meshes() -> void:
	var holder := Node3D.new()
	var boxes := [Geo.box(holder, Vector3.ONE, Vector3.ZERO, "ffffff"), Geo.box(holder, Vector3.ONE, Vector3.UP, "000000")]
	var drums := [Geo.drum(holder, 0.1, 1.0, Vector3.ZERO, "ffffff"), Geo.drum(holder, 0.1, 1.0, Vector3.UP, "000000")]
	check(boxes[0].mesh == boxes[1].mesh and drums[0].mesh == drums[1].mesh, "Parts of one size share one mesh")
	holder.free()

# The dust shader is handed the inside of the truck: floor to ceiling in the trailer, the passage and
# the cab is in its boxes, and the air round it is not. What the shader does with them, per pixel, only
# pictures can show: nothing is drawn headless.
func _no_dust_inside(which: String) -> void:
	var haze := ((_dust().mesh as QuadMesh).material) as ShaderMaterial
	var to_truck: Transform3D = haze.get_shader_parameter("to_truck")
	var from: PackedVector3Array = haze.get_shader_parameter("inside_from")
	var to: PackedVector3Array = haze.get_shader_parameter("inside_to")
	check(["to_truck", "inside_from[%d]" % from.size(), "inside_to[%d]" % to.size()].all(
			func(uniform: String) -> bool: return haze.shader.code.contains(uniform)),
			which + ": the dust shader takes what it is handed")
	var kept := func(at: Vector3) -> bool:
		var point: Vector3 = to_truck * crawler.to_global(at)
		return range(from.size()).any(func(i: int) -> bool: return AABB(from[i], to[i] - from[i]).has_point(point))
	var panels: int = crawler.sections.size()
	var long := Layout.length(panels)
	var cab := Layout.cab_start(panels)
	var front := Layout.front(panels)
	var doors := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	var inside: Array[Vector3] = []
	var outside: Array[Vector3] = []
	for side: int in [-1, 1]:
		for y: float in [0.0, 1.6, 2.6]:
			for z: float in [0.05, long * 0.5, long - 0.3]:
				inside.append(Vector3(side * 2.7, y, z))
			inside.append(Vector3(side * 0.7, y * 0.9, long + Layout.GAP * 0.5))
			for z: float in [cab + 0.3, doors, front - 0.6]:
				inside.append(Vector3(side * 2.3, y, z))
		inside.append(Vector3(side * 2.7, 0.01, doors)) # The plate in the side doorway.
		outside.append_array([Vector3(side * 3.05, 1.5, long * 0.5), Vector3(side * 2.82, 1.5, cab + 1.0),
				Vector3(side * 3.5, -0.5, doors), Vector3(side * 1.6, 1.0, long + Layout.GAP * 0.5)])
	outside.append_array([Vector3(0, 3.6, long * 0.5), Vector3(0, -0.5, long * 0.5), Vector3(0, 1.0, -0.5),
			Vector3(0, 3.1, cab + 2.0), Vector3(0, 1.0, front + 0.3)])
	var dusty := inside.filter(func(at: Vector3) -> bool: return not kept.call(at))
	check(dusty.is_empty(), which + ": no dust blows inside: %s" % [dusty.slice(0, 5)])
	var bare := outside.filter(kept)
	check(bare.is_empty(), which + ": and it still blows all round outside: %s" % [bare.slice(0, 5)])

func _dust() -> CPUParticles3D:
	return game.sites.find_child("WindblownDust", true, false)

func _dust_follows_a_turned_truck() -> void:
	var stood := crawler.transform
	var desert: Node = _dust().get_parent()
	crawler.transform = Transform3D(Basis(Vector3.UP, 1.9), Vector3(13, stood.origin.y, -7))
	desert.track_crawler(crawler)
	_no_dust_inside("Moved and turned")
	crawler.transform = stood
	desert.track_crawler(crawler)

# A bear on the bunk and a wooden car on the dash, there to be seen and nothing else.
func _toys() -> void:
	var cab := Layout.cab_start(crawler.sections.size())
	# The mattress and the top of the dashboard.
	for row: Array in [["TeddyBear", 0.735], ["ToyCar", 1.12]]:
		var toy: Node3D = crawler.find_child(row[0], true, false)
		check(toy != null, "%s is in the truck" % row[0])
		if not toy:
			continue
		var low := INF
		for node: MeshInstance3D in toy.find_children("*", "MeshInstance3D", true, false):
			for point in node.mesh.get_faces():
				low = minf(low, crawler.to_local(node.global_transform * point).y)
		var at := crawler.to_local(toy.global_position)
		check(at.z > cab and absf(at.x) < Layout.CAB_INSIDE, "%s is in the cab: %s" % [row[0], at])
		check(absf(low - row[1]) < 0.01, "%s rests on its surface: %.3f" % [row[0], low])
		check(toy.find_children("*", "CollisionObject3D", true, false).is_empty() and not toy.get_parent() is ScrapComponent,
			"%s is decoration, not salvage" % row[0])

func _driver_seat() -> void:
	var seat: Node3D = crawler.find_child("DriverSeat", true, false)
	check(seat != null, "There is a driver's seat")
	if not seat:
		return
	var at := crawler.to_local(seat.global_position)
	var low := INF
	for node: MeshInstance3D in seat.find_children("*", "MeshInstance3D", true, false):
		for point in node.mesh.get_faces():
			low = minf(low, crawler.to_local(node.global_transform * point).y)
	check(at.z > Layout.cab_start(crawler.sections.size()) and absf(low) < 0.005, "It stands on the cab's floor: %s, %.3f" % [at, low])
	var front := crawler.global_basis.inverse() * seat.global_basis.z
	var wheel: Node3D = crawler.find_child("SteeringWheel", true, false)
	var reach := crawler.to_local(wheel.global_position) - at
	check(front.z > 0.95 and absf(reach.x) < 0.02 and reach.z > 0.4 and reach.z < 0.75,
		"It faces the windscreen, lined up behind the wheel: %s, %s" % [front, reach])
	check(seat is StaticBody3D and not seat is Station and seat.find_children("*", "RigidBody3D", true, false).is_empty()
		and not parts.values().any(func(part: ScrapComponent) -> bool: return seat.is_ancestor_of(part)),
		"It is part of the truck, not salvage")

func _fittings() -> void:
	var town: ScrapTown = game.town
	check(not crawler.has_node("Workbench"), "There is no Workbench")
	var far := [town.component_rack, town.iron_rack]
	check(far.all(func(rack: WorkshopRack) -> bool: return rack.position.x > 1.5 and rack.position.z < Layout.length(3))
		and town.iron_rack.position.z - town.component_rack.position.z >= WorkshopRack.Slots.WIDTH + 0.08,
		"Both racks stand against the far wall, side by side")
	var wall: Node3D = crawler.tool_wall
	var smelter: Node3D = crawler.get_node("Smelter")
	check(wall.position.x < -2.5 and smelter.position.z - 0.87 - (wall.position.z + 0.97) >= 1.0,
		"The tool wall leaves at least a metre of wall before the smelter")
	var tank: Node3D = crawler.get_node("ScrapTank")
	# The rib between the tank and the smelter, its foot the widest of it.
	check(tank.position.z - ScrapTank.WIDTH * 0.5 > wall.position.z + 0.97
		and tank.position.z + ScrapTank.WIDTH * 0.5 + 0.02 < Layout.rib(Layout.panel_of(crawler.sections, "smelter")) - 0.21,
		"The scrap tank stands between the tool wall and the rib before the smelter")
	check(wall.hung.is_empty(), "The slots start empty with the tools carried")
	crawler.show_tools(["electric_screwdriver", "electric_wrench", "powered"], ["screwdriver", "wrench", "powered"])
	check(wall.hung == ["electric screwdriver", "electric wrench", "cutter"], "The bought tools take their place")
	crawler.show_tools([], [])
	check(Layout.front(3) <= 13.5, "The small truck stays on the ground the street keeps clear")

# Walk there and back with the player's own legs.
func _walk(which: String) -> void:
	var cab := Layout.cab_start(crawler.sections.size())
	var ramp := crawler.to_global(Vector3(0, -1.06, -5.0))
	var ahead := Cabin.DASH - 0.7 # As near the windscreen as the dashboard lets anyone.
	var window := crawler.to_global(Vector3(0, 0.02, cab + ahead))
	await _put(ramp)
	var there := await walk_to(Vector2(crawler.to_global(Vector3(0, 0, -0.3)).x, ramp.z))
	for point: Vector3 in [Vector3(0, 0, cab - 1.6), Vector3(0, 0, cab + 0.6), Vector3(0, 0, cab + ahead)]:
		var goal := crawler.to_global(point)
		there = there and await walk_to(Vector2(goal.x, goal.z))
	check(there and player.global_position.distance_to(window) < 0.3, which + ": walk from the ramp to the windscreen")
	# Round about in the cab, then home.
	var round_trip := true
	for point: Vector3 in [Vector3(1.2, 0, cab + 1.1), Vector3(-0.7, 0, cab + 0.9), Vector3(0.8, 0, cab + 2.1), Vector3(-1.4, 0, cab + 3.2), Vector3(0, 0, cab + 1.2)]:
		var goal := crawler.to_global(point)
		round_trip = round_trip and await walk_to(Vector2(goal.x, goal.z))
	check(round_trip, which + ": there is room to turn round in the cab")
	var back := true
	for point: Vector3 in [Vector3(0, 0, cab - 1.6), Vector3(0, 0, 0.6), Vector3(0, 0, -5.0)]:
		var goal := crawler.to_global(point)
		back = back and await walk_to(Vector2(goal.x, goal.z))
	check(back and crawler.to_local(player.global_position).y < -0.9, which + ": and back down the ramp")

# From the middle of the trailer, the passage and the cab, every way but out of the back meets a wall.
func _closed(which: String) -> void:
	var space := player.get_world_3d().direct_space_state
	var panels: int = crawler.sections.size()
	var long := Layout.length(panels)
	var cab := Layout.cab_start(panels)
	var holes := []
	var doors := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	var places: Array[float] = [long - 0.13, long + 0.3, cab + 0.13, cab + 1.2, cab + 2.3, doors, cab + 3.9]
	for i in panels:
		places.append(Layout.middle(i))
	for z in places:
		for height: float in [0.15, 1.0, 2.0]:
			var from := crawler.to_global(Vector3(0, height, z))
			var ways: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.BACK]
			for aside: float in [-0.5, 0.5]:
				ways.append(Vector3(1, 0, aside))
				ways.append(Vector3(-1, 0, aside))
			for way in ways:
				var to := from + crawler.global_basis * way.normalized() * 30.0
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 3, [player.get_rid()])).is_empty():
					holes.append([z, height, way])
	check(holes.is_empty(), which + ": closed all round: %s" % [holes.slice(0, 5)])

func _radio() -> void:
	var spot: Vector3 = crawler.radio_spot()
	check(spot.z > Layout.cab_start(3) and game.radio.global_position.is_equal_approx(crawler.to_global(spot)), "The radio is in the cab")
	await _put(crawler.to_global(Vector3(0.4, 0.02, spot.z)))
	look(game.radio.global_position)
	press_e()
	check(tool.target == game.radio and game.radio.powered, "E switches it on from inside the cab")
	press_e()
	for gear: Node3D in [game.radio, game.town.picture]:
		var front := crawler.global_basis.inverse() * gear.global_basis.z
		check(crawler.to_local(gear.global_position).x > 1.5 and front.x < -0.8, "%s faces into the cab: %s" % [gear.name, front])
	var bear := crawler.to_local((crawler.find_child("TeddyBear", true, false) as Node3D).global_position)
	check(bear.x < -1.2, "The bunk and its bear are across from them: %s" % bear)

# A washing machine and a part, set down and picked up again in the cab and in the passage.
func _set_down() -> void:
	var cab := Layout.cab_start(3)
	var long := Layout.length(3)
	# Where the player stands, looking forward, and the stretch the load has to land in.
	var places := {"the cab": [cab + 0.7, cab, cab + 2.7], "the passage": [long - 1.1, long, cab]}
	var door: ScrapComponent = parts["device_1/door"]
	check(game.town.pick_up_device(door), "Lift the washing machine")
	for where: String in places:
		await _face(places[where][0])
		check(tool.drop() and line.held_device.is_empty(), "Set the washing machine down in " + where)
		await physics_frame
		await physics_frame
		var at: Array = line.device_positions["device_1"]
		var local := crawler.to_local(Vector3(at[0], at[1], at[2]))
		check(local.z > places[where][1] and local.z < places[where][2] and absf(local.y) < 0.02,
			"It stands on the floor of %s: %s" % [where, local])
		check(game.town.pick_up_device(door) and line.held_device == "device_1", "And is lifted again in " + where)
	await _face(cab + 0.7)
	check(tool.drop(), "Leave the machine in the cab")
	await _put(crawler.to_global(Vector3(0, -1.06, -5.0)))
	check(strip("device_1/top"), "Take the washer's top off")
	var top: ScrapComponent = parts["device_1/top"]
	# The machine stands at the far side of the cab by now, clear of the next drop.
	for where: String in places:
		await _face(places[where][0])
		if where == "the cab":
			look(crawler.to_global(Vector3(1.4, 0, places[where][0] + 0.6)))
		check(tool.drop() and line.held.is_empty(), "Set the part down in " + where)
		for i in 60:
			await physics_frame
		var local := crawler.to_local(top.global_position)
		check(top.get_parent() == crawler and local.y > 0 and local.y < 0.7
			and local.z > places[where][1] - 0.5 and local.z < places[where][2] + 0.5,
			"It lies aboard in %s: %s" % [where, local])
		check(_has_corrosion(top), "The washer part keeps its weathered finish aboard " + where)
		look(top.global_position)
		press_e()
		check(line.held == top.id, "E picks it up again in " + where)

func _face(z: float) -> void:
	await _put(crawler.to_global(Vector3(0, 0.02, z)))
	await physics_frame
	look(crawler.to_global(Vector3(0, 0, z + 1.4)))

# A longer trailer is more panels, and the cab goes in front of whatever length it has.
func _longer(panels: int) -> void:
	game.free()
	await process_frame
	game = preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = slot
	var sections := Layout.SMALL.duplicate(true)
	while sections.size() < panels:
		sections.append({})
	game.get_node("Crawler").sections = sections
	root.add_child(game)
	current_scene = game
	player = game.player
	tool = player.tool
	player.set_physics_process(false)
	tool.set_physics_process(false)
	crawler = game.town.crawler
	await physics_frame
	await physics_frame
	var which := "With %d panels" % panels
	check(is_equal_approx(crawler.front(), Layout.front(3) + (panels - 3) * Layout.PITCH), which + ": the cab moves forward")
	await _walk(which)
	_closed(which)
	_no_dust_inside(which)
	await _side_doors(which)

# Both side doors: shut they stop the player, open they lead down to the ground and back.
func _side_doors(which: String) -> void:
	var cab := Layout.cab_start(crawler.sections.size())
	var middle := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	check(crawler.side_doors.size() == 2, which + ": a door in each side of the cab")
	for door: SideDoor in crawler.side_doors:
		var side := signf(door.position.x)
		var name := "%s, the %s door" % [which, "house" if side < 0 else "far"]
		check(door.progress == 0.0 and door.goal == 0.0, name + " starts shut")
		# What stands within a doorway's depth of it, floor to head.
		var room := BoxShape3D.new()
		room.size = Vector3(0.9, 1.85, Layout.SIDE_DOOR_WIDTH - 0.1)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = room
		query.collision_mask = 3
		query.exclude = [player.get_rid()]
		query.transform = crawler.global_transform * Transform3D(Basis.IDENTITY, Vector3(side * 1.85, 0.98, middle))
		var found := player.get_world_3d().direct_space_state.intersect_shape(query)
		check(found.is_empty(), name + ": nothing stands inside it: %s" % [found.map(func(c: Dictionary) -> String: return c.collider.name)])
		var inside := Vector3(side * 1.5, 0.02, middle)
		var ground := Vector3(side * 5.2, Layout.GROUND + 0.02, middle)
		await _put(crawler.to_global(Vector3(0, 0.02, cab + 2.2)))
		await _go(Vector3(side * 1.5, 0, middle))
		await _go(Vector3(side * 3.4, 0, middle))
		check(absf(crawler.to_local(player.global_position).x) < Layout.CAB_INSIDE, name + " stops the player while shut")
		await _put(crawler.to_global(inside))
		look(crawler.to_global(Vector3(side * 2.75, 1.2, middle)))
		press_e()
		await _until(door, 1.0)
		check(tool.target == door and door.progress == 1.0, name + " opens with E from inside: %s, %.2f" % [tool.target, door.progress])
		var out := await _go(Vector3(side * 5.2, 0, middle))
		check(out and crawler.to_local(player.global_position).y < Layout.GROUND + 0.1,
				name + ": out and down to the ground: %s" % [crawler.to_local(player.global_position)])
		var back := await _go(Vector3(side * 1.5, 0, middle))
		check(back and absf(crawler.to_local(player.global_position).y) < 0.05,
				name + ": and up again into the cab: %s" % [crawler.to_local(player.global_position)])
		# Standing on the steps, it does not shut.
		await _put(crawler.to_global(Vector3(side * 3.5, -0.4, middle)))
		for i in 20:
			await physics_frame
			player.step(Vector3.ZERO, 0.0, 1.0 / 60.0)
		check(door.press() == "Step off the steps first" and door.goal == 1.0, name + " waits for whoever is on the steps")
		# From the ground, clear of its swing.
		await _put(crawler.to_global(ground + Vector3(-side * 0.2, 0, -1.6)))
		look(door.to_global(door.get_node("Leaf").transform * Vector3(-side * 0.06, 1.0, -0.6)))
		press_e()
		await _until(door, 0.0)
		check(door.progress == 0.0, name + " shuts with E from outside: %s, %.2f" % [tool.target, door.progress])
		# It does not open into the player.
		await _put(crawler.to_global(Vector3(side * 3.6, Layout.GROUND + 0.02, middle)))
		check(door.press() == "Step out of the way first" and door.goal == 0.0, name + " does not open into the player")
		await _put(crawler.to_global(ground + Vector3(-side * 0.2, 0, -1.6)))
		look(crawler.to_global(Vector3(side * 2.8, 0.7, middle - 0.2)))
		press_e()
		await _until(door, 1.0)
		check(door.progress == 1.0, name + " opens with E from outside: %s" % [tool.target])
		check(door.press() == "", name + " shuts again")
		await _until(door, 0.0)

# A part carried out of an open door, set down on the ground and brought back, as at the ramp; and
# one left on the steps keeps the door open.
func _through_door(part: ScrapComponent) -> void:
	var cab := Layout.cab_start(3)
	var middle := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	var door: SideDoor = crawler.side_doors[1]
	check(line.held == part.id and door.press() == "", "Open the far door with a part in the hands")
	await _until(door, 1.0)
	await _put(crawler.to_global(Vector3(1.6, 0.02, middle)))
	var out := await _go(Vector3(5.0, 0, middle))
	look(crawler.to_global(Vector3(6.4, Layout.GROUND, middle)))
	var dropped := tool.drop()
	for i in 60:
		await physics_frame
	var local := crawler.to_local(part.global_position)
	check(out and dropped and line.held.is_empty() and part.get_parent() == game.town and local.x > 4.3
		and local.y < Layout.GROUND + 0.5, "Carry it out and set it down on the ground: %s" % local)
	look(part.global_position)
	press_e()
	check(line.held == part.id and await _go(Vector3(1.6, 0, middle)), "Pick it up and carry it back in")
	game.town.drop_at(crawler.to_global(Vector3(3.3, -0.2, middle)))
	for i in 90:
		await physics_frame
	local = crawler.to_local(part.global_position)
	check(line.held.is_empty() and part.get_parent() == game.town, "Left on the steps it is in one place: %s" % local)
	if local.y > Layout.GROUND + 0.2:
		check(door.press() == "Clear the steps first" and door.goal == 1.0, "The door stays open while it lies there")
	look(part.global_position)
	press_e()
	check(line.held == part.id, "E picks it up from there: %s" % [tool.target])
	await _throw_through(door, part, middle)
	await _passing(door, middle)
	await _aim_through(door, middle)

# Thrown from the cab, it leaves by the doorway.
func _throw_through(door: SideDoor, part: ScrapComponent, middle: float) -> void:
	await _put(crawler.to_global(Vector3(1.5, 0.02, middle)))
	look(crawler.to_global(Vector3(3.5, 1.5, middle)))
	check(line.held == part.id and tool.target != door, "A part in the hands, the doorway offers nothing: %s" % [tool.target])
	tool.throw_held()
	for i in 600:
		await physics_frame
		if tool.throwing.flights.is_empty():
			break
	var local := crawler.to_local(part.global_position)
	check(line.held.is_empty() and part.get_parent() == game.town and local.x > Layout.CAB_WIDTH, "Thrown out through it: %s" % local)

# Standing in the doorway or on the steps, only the door itself is aimed at.
func _passing(door: SideDoor, middle: float) -> void:
	check(line.held.is_empty() and door.progress == 1.0, "The door is open for walking through, the hands empty")
	for row: Array in [["on the threshold", Vector3(2.55, 0.02, middle)], ["on the steps", Vector3(3.4, -0.4, middle)]]:
		await _put(crawler.to_global(row[1]))
		for i in 30:
			await physics_frame
			player.step(Vector3.ZERO, 0.0, 1.0 / 60.0)
		var strays := []
		for turn in 36:
			for pitch: float in [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8]:
				player.rotation.y = TAU * turn / 36.0
				player.eyes.rotation.x = pitch
				player.force_update_transform()
				player.eyes.force_update_transform()
				tool.scan(0)
				if _stray(door):
					strays.append([turn, pitch])
		check(strays.is_empty(), "Standing %s, only the door itself gives its card: %d others %s"
			% [row[0], strays.size(), strays.slice(0, 4)])
	# Out of the cab, looking ahead all the way.
	await _put(crawler.to_global(Vector3(1.5, 0.02, middle)))
	var goal := crawler.to_global(Vector3(5.0, 0, middle))
	var stayed := []
	for i in 300:
		var delta := Vector2(goal.x - player.position.x, goal.z - player.position.z)
		if delta.length() < 0.09:
			break
		player.rotation.y = atan2(-delta.x, -delta.y)
		player.eyes.rotation.x = 0
		await physics_frame
		player.step(Vector3.FORWARD, player.walk_speed, 1.0 / 60.0)
		player.force_update_transform()
		tool.scan(0)
		if crawler.to_local(player.global_position).x > 2.25 and _stray(door):
			stayed.append(crawler.to_local(player.global_position))
	check(crawler.to_local(player.global_position).x > 4.8 and stayed.is_empty(),
		"Walking out, the card does not follow: %s" % [stayed.slice(0, 3)])

# The door aimed at while the ray meets something else.
func _stray(door: SideDoor) -> bool:
	return tool.target == door and tool._camera_hit(tool.reach).get("collider") != door

# With empty hands the open doorway and the head of the steps are aimed at as the door is.
func _aim_through(door: SideDoor, middle: float) -> void:
	check(line.held.is_empty() and door.progress == 1.0, "The door is still open, the hands empty")
	var inside := Vector3(0, 0.02, middle - 0.5)
	var near := Vector3(2.0, 0.02, middle - 0.2) # Just inside.
	var ground := Vector3(4.8, Layout.GROUND + 0.02, middle - 1.5)
	for row: Array in [["the doorway, from inside", inside, Vector3(2.6, 1.3, middle)],
			["the doorway, from just inside", near, Vector3(2.75, 1.0, middle)],
			["the doorway, from the ground looking up", ground, Vector3(2.4, 2.0, middle)],
			["the doorway, from the ground", ground, Vector3(2.6, 1.2, middle)],
			["the head of the steps, from the ground", ground, Vector3(3.0, -0.15, middle)],
			["the head of the steps, from inside", Vector3(1.6, 0.02, middle), Vector3(3.0, -0.1, middle)]]:
		await _put(crawler.to_global(row[1]))
		look(crawler.to_global(row[2]))
		check(tool.target == door and game.hud.fold_prompt(door) == "[ E ]   Close the door",
			"Aimed at %s: %s, %s" % [row[0], tool.target, game.hud.fold_prompt(door)])
	await _put(crawler.to_global(inside))
	look(crawler.to_global(Vector3(2.6, 1.3, middle)))
	press_e()
	await _until(door, 0.0)
	check(door.progress == 0.0, "E at the open doorway shuts it from inside")
	look(crawler.to_global(Vector3(3.6, 1.3, middle)))
	check(tool.target == door, "Shut, the door itself is aimed at")

func _go(at: Vector3) -> bool:
	var goal := crawler.to_global(at)
	return await walk_to(Vector2(goal.x, goal.z))

func _until(fold: Folding, at: float) -> void:
	for i in 120:
		if fold.progress == at:
			break
		await physics_frame

func _put(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	await physics_frame
