extends "res://tests/play_fixture.gd"

# The truck itself: from the ramp through the trailer and the passage into the cab and back, closed all
# round, with what stands in it where it belongs. Then the same walk with longer trailers.
const Layout := preload("res://scripts/factory/truck_layout.gd")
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
	_toys()
	await _radio()
	await _set_down()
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
	check(wall.hung == ["screwdriver", "wrench"], "The two hand tools hang there")
	crawler.show_tools(["electric_screwdriver", "electric_wrench", "powered"])
	check(wall.hung == ["electric screwdriver", "electric wrench", "cutter"], "The bought tools take their place")
	crawler.show_tools([])
	check(Layout.front(3) <= 13.5, "The small truck stays on the ground the street keeps clear")

# Walk there and back with the player's own legs.
func _walk(which: String) -> void:
	var cab := Layout.cab_start(crawler.sections.size())
	var ramp := crawler.to_global(Vector3(0, -1.06, -5.0))
	var window := crawler.to_global(Vector3(0, 0.02, cab + 2.0))
	await _put(ramp)
	var there := await walk_to(Vector2(crawler.to_global(Vector3(0, 0, -0.3)).x, ramp.z))
	for point: Vector3 in [Vector3(0, 0, cab - 1.6), Vector3(0, 0, cab + 0.6), Vector3(0, 0, cab + 2.0)]:
		var goal := crawler.to_global(point)
		there = there and await walk_to(Vector2(goal.x, goal.z))
	check(there and player.global_position.distance_to(window) < 0.3, which + ": walk from the ramp to the windscreen")
	# Round about in the cab, then home.
	var round_trip := true
	for point: Vector3 in [Vector3(-1.2, 0, cab + 1.1), Vector3(0.7, 0, cab + 0.9), Vector3(-0.8, 0, cab + 2.1), Vector3(0, 0, cab + 1.2)]:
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
	var places: Array[float] = [long - 0.13, long + 0.3, cab + 0.13, cab + 1.2, cab + 2.3]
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
	await _put(crawler.to_global(Vector3(-0.4, 0.02, spot.z)))
	look(game.radio.global_position)
	press_e()
	check(tool.target == game.radio and game.radio.powered, "E switches it on from inside the cab")
	press_e()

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
			look(crawler.to_global(Vector3(-1.4, 0, places[where][0] + 0.6)))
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

func _put(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	await physics_frame
