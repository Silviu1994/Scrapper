extends "res://tests/play_fixture.gd"

# The Sol yard: FINISH leads there, its board leads back to a fresh street, and with no
# contract running nothing in it can be left, bought, edited or taken apart.
const CONTRACTS := preload("res://data/contracts.tres")
const YARD := preload("res://data/maps/sol_yard.tres")
const STREET := preload("res://data/maps/street.tres")
const PREVIEW := preload("res://tools/sol_base_preview.tscn")
# Ground left clear for later: an appliance with room around it, and Sol's own Recycler by it.
const APPLIANCE := Rect2(1, -84.4, 4, 4)
const RECYCLER := Rect2(-3.5, -84.4, 4, 4)

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated layout.
	node_added.connect(func(node: Node):
		if node.scene_file_path in [PLOT.resource_path, PREVIEW.resource_path]:
			node.interactive = false
			node.plot_path = slot
			node.save_path = folder + "/sol.json")
	super()

func run() -> void:
	_data()
	var layout := PlotLayout.new()
	layout.build_street()
	check(layout.save(slot).is_empty(), "Save an isolated street")
	var saved := FileAccess.get_file_as_bytes(slot)
	await restore()
	current_scene = game
	var buses := AudioServer.bus_count
	var yards := []
	var streets := []
	for round_number in 2:
		if not await _finish_contract():
			break
		yards.append(_census())
		if round_number == 0:
			_arrival()
			await _idle()
			_in_view()
			_no_kit()
			_clear_ground()
			await _fenced()
			_board_text()
		if round_number == 0:
			_radio_on()
		_radio_kept("in the yard")
		_sell()
		if not await _start_contract():
			break
		_radio_kept("on the street")
		streets.append(_census())
		_all_kit()
		check(FileAccess.get_file_as_bytes(slot) == saved and game.plot.floor_devices.has("device_1")
			and line.catalog.size() > 0 and line.melted == 0, "A fresh street from the untouched layout")
		check(AudioServer.bus_count == buses + 1, "Only the present radio has a sound bus")
	check(yards.size() == 2 and yards[0] == yards[1], "Two visits leave the same yard behind: %s" % [yards])
	check(streets.size() == 2 and streets[0] == streets[1], "Two visits leave the same street behind: %s" % [streets])
	await _without_the_car()
	await _contract_in_the_yard()
	await _preview()
	finish()

# Nodes of the scene, nodes outside the tree and what hangs on the root.
func _census() -> Array:
	return [game.find_children("*", "", true, false).size(), root.get_child_count(),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), paused]

func _data() -> void:
	for map: MapPlan in [STREET, YARD]:
		var across := 0.0
		var down := 0.0
		for width in map.boards_x:
			across += width
		for width in map.boards_z:
			down += width
		check(Vector2(across, down).is_equal_approx(map.boards().size), "The fence's spans close %s" % map.title)
	check(STREET.boards() == Rect2(-30, -100, 68, 50) and STREET.workshop_pose().origin.is_equal_approx(Vector3(7, 1.08, -90))
		and STREET.kit and STREET.gate < 0, "The street is where it was, with all its kit")
	var pose := YARD.workshop_pose()
	check(pose.basis.is_equal_approx(STREET.workshop_pose().basis) and not YARD.kit
		and is_equal_approx(pose.origin.x + MapPlan.REAR, YARD.boards().end.x)
		and is_equal_approx(pose.origin.z, YARD.gate_middle()), "In the yard the workshop's rear wall is in line with the fence")
	check(CONTRACTS.opening.map == STREET and CONTRACTS.contracts[0].map == STREET, "The game opens on the street")

func _adopt(old: int) -> bool:
	for i in 6:
		await physics_frame
	game = current_scene
	if game == null or game.get_instance_id() == old:
		check(false, "A new map loads")
		return false
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame
	return true

func _finish_contract() -> bool:
	check(rack_components(), "Every component of the street fits on the parts rack")
	for i in line.job.minimum_iron:
		if line.ready_iron:
			line.take_iron(false)
			line.put_iron(true)
		line.scrap = ScrapLine.SCRAP_PER_INGOT
		line.press_furnace()
		line.advance(60.0)
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	player.global_position = game.town.crawler.to_global(Vector3(-2.5, -1.06, -1.5))
	await physics_frame
	await physics_frame
	look(button.global_position)
	press_e()
	check(game.contract_screen.visible, "FINISH asks first")
	var old := game.get_instance_id()
	game.contract_screen.confirm.pressed.emit()
	return await _adopt(old)

# The truck is too full for the next job until the booth has had what is in it.
func _sell() -> void:
	game.use_station(game.booth)
	game.booth_screen.sell_page.everything.pressed.emit()
	game.booth_screen.sell_page.confirm.pressed.emit()
	game.booth_screen.close.pressed.emit()
	check((game.get_node("ContractBoard") as ContractBoard).open and not paused and line.racked_parts.is_empty()
		and line.racked_iron == 0, "Selling everything empties the racks and lights the board")

func _start_contract() -> bool:
	var board := game.get_node("ContractBoard") as ContractBoard
	player.global_position = board.to_global(Vector3(0, 0.02, 2.0))
	await physics_frame
	await physics_frame
	look(board.global_position + Vector3.UP * 1.4)
	check(tool.target == board, "The board is aimed at from a few steps")
	var old := game.get_instance_id()
	press_e()
	press_e()
	if not await _adopt(old):
		return false
	check(game.map == STREET and line.contract == CONTRACTS.contracts[0] and not tool.stowed()
		and not paused and not game.has_node("ContractBoard"), "E on the board starts the contract on the street")
	return true

func _arrival() -> void:
	check(game.map == YARD and line.contract == null and not paused, "The yard has no contract running")
	check(player.global_position.distance_to(YARD.arrival) < 0.1, "The player stands beside the ramp")
	check(not line.hands_full() and tool.stowed() and not tool.wrench.visible and not tool.screwdriver.visible
		and not tool.cutter.visible, "Hands are empty")
	check("45 iron melted" in game.hud.message and "0 above" in game.hud.message, "The result is said: " + game.hud.message)
	check(game.editor == null and game.fitter == null, "There is nothing to edit or fit with")
	check(line.catalog.size() == 37 and line.racked_parts.size() == 37 and parts.size() == 37
		and line.catalog.values().all(func(spec: Dictionary) -> bool: return spec.kept),
		"Only the kept components are there, on the rack")
	check(state.refined.metal == 45 and line.racked_iron == 45 and line.melted == 0, "The ingots come along")

# Every key and station that works a contract, with none running.
func _idle() -> void:
	game.hud.notify("")
	game.use_station(game.town.iron_rack)
	game.use_station(game.town.component_rack)
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	game.use_station(button)
	check(not button.lit and not game.contract_screen.visible and not paused and not line.hands_full()
		and game.hud.message.is_empty(), "The racks and FINISH answer nothing")
	for code: Key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_V, KEY_G, KEY_R, KEY_T]:
		select_key(code)
	for code: Key in [KEY_B, KEY_F, KEY_6]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = true
		root.push_input(key)
	await physics_frame
	check(not paused and tool.mode == "auto" and not tool.mechanic.on and game.hud.message.is_empty()
		and game.hud.fit_mode.is_empty(), "The tool, edit, fit and view keys do nothing")

# Both pairs of hooks and the folded Recycler are seen on the workshop's side, with nothing to aim at
# and no ladder or worktable to take. The smelter indoors stands cold.
func _no_kit() -> void:
	check(_kit_nodes() == ["Recycler", "Smelter", "LadderStand", "WorktableStand"] and game.town.scrapper == null
		and game.town.ladder == null and game.town.worktable == null and player.climbable == null and game.sounds.grinders == null and game.sounds.furnace == null,
		"No Burner, ladder or worktable, and no machine sounds: %s" % [_kit_nodes()])
	var scrapper := game.town.crawler.get_node("Recycler") as Scrapper
	var smelter := game.town.crawler.get_node("Smelter") as Smelter
	check(scrapper.collision_layer == 0 and scrapper.button == null and scrapper.progress == 0.0
		and smelter.collision_layer == 0 and smelter.slots.all(func(slot) -> bool:
			return slot.button == null and slot.tray == null and not slot.tray_ingot.visible),
		"The Recycler stays folded with no button, and the smelter has nothing to press or aim at")
	var table := game.town.crawler.get_node("WorktableStand") as CollisionObject3D
	var hooks := game.town.crawler.get_node("LadderStand") as CollisionObject3D
	var space := player.get_world_3d().direct_space_state
	var out_of_reach := true
	for point: Vector3 in [table.to_global(Vector3(0, 0.5, 0.1)), hooks.to_global(Vector3(0, 1.2, 0.21))]:
		var from := Vector3(YARD.boards().end.x - 1.0, 1.6, point.z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, point, 3, [player.get_rid()]))
		out_of_reach = out_of_reach and hit.collider not in [table, hooks]
	check(table.collision_layer == 0 and hooks.collision_layer == 0 and out_of_reach
		and hooks.has_node("HungLadder") and table.has_node("HungWorktable"), "The hung worktable and ladder are only seen")
	look(table.to_global(Vector3(0, 0.5, 0.1)))
	press_e()
	check(tool.target == null and not line.hands_full() and game.hud.message.is_empty(), "No prompt or use for the table")
	check(table.global_position.x > YARD.boards().end.x + 1.0 and hooks.global_position.x > YARD.boards().end.x + 1.0,
		"Both are outside the fence")
	var fittings := _drawn(table) + _drawn(hooks)
	var leaves := []
	for leaf: Node3D in game.find_children("Leaf*", "Node3D", true, false):
		leaves.append_array(_drawn(leaf))
	var crossed := leaves.filter(func(leaf: AABB) -> bool:
		return fittings.any(func(part: AABB) -> bool: return leaf.intersects(part)))
	check(leaves.size() > 4 and crossed.is_empty(), "No gate leaf goes through the worktable or the ladder: %s" % [crossed.slice(0, 3)])

# The box of every shape drawn under a node, batched ones one by one.
func _drawn(root_node: Node) -> Array:
	var boxes := []
	for mesh: GeometryInstance3D in root_node.find_children("*", "GeometryInstance3D", true, false):
		if mesh is MultiMeshInstance3D:
			var batch: MultiMesh = mesh.multimesh
			for i in batch.instance_count:
				boxes.append(mesh.global_transform * batch.get_instance_transform(i) * batch.mesh.get_aabb())
		elif mesh is MeshInstance3D:
			boxes.append(mesh.global_transform * mesh.get_aabb())
	return boxes

func _kit_nodes() -> Array:
	var found := []
	for title: String in ["Recycler", "Smelter", "Burner", "LadderStand", "WorktableStand"]:
		if not game.find_children(title, "", true, false).is_empty():
			found.append(title)
	return found

func _all_kit() -> void:
	check(_kit_nodes().size() == 5 and game.town.ladder != null and game.town.worktable.at_home()
		and player.climbable == game.town.ladder
		and game.sounds.grinders != null, "The street has the Recycler, smelter, Burner, worktable and ladder: %s" % [_kit_nodes()])

func _fenced() -> void:
	var bounds := YARD.boards()
	var space := player.get_world_3d().direct_space_state
	var holes := []
	# Up to well over the workshop's roof, all the way round.
	for height: float in [0.3, 1.8, 4.6, 6.5, 8.5]:
		for i in 90:
			var from := Vector3(bounds.get_center().x, height, bounds.get_center().y)
			var along := i / 90.0
			for end: Vector3 in [Vector3(lerpf(bounds.position.x, bounds.end.x, along), height, bounds.position.y - 2),
					Vector3(lerpf(bounds.position.x, bounds.end.x, along), height, bounds.end.y + 2),
					Vector3(bounds.position.x - 2, height, lerpf(bounds.position.y, bounds.end.y, along)),
					# Past the whole of the workshop, so its doorway counts too.
					Vector3(bounds.end.x + 20, height, lerpf(bounds.position.y, bounds.end.y, along))]:
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, 1, [player.get_rid()])).is_empty():
					holes.append(end)
	check(holes.is_empty(), "No gap in the fence or the gate: %s" % [holes.slice(0, 4)])
	await _walk_out()
	var works := game.get_node("SiteManager/Scenery") as Node3D
	var inside := []
	for mesh: GeometryInstance3D in works.find_children("*", "GeometryInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		# One batch spans the whole base, so each of its instances is asked.
		var boxes: Array[AABB] = []
		if mesh is MultiMeshInstance3D:
			var batch: MultiMesh = mesh.multimesh
			for i in batch.instance_count:
				boxes.append(mesh.global_transform * batch.get_instance_transform(i) * batch.mesh.get_aabb())
		else:
			boxes.append(box)
		for one in boxes:
			var ground := Rect2(one.position.x, one.position.z, one.size.x, one.size.z)
			# Neither the yard nor the workshop and its road out east.
			if bounds.intersects(ground) or Rect2(bounds.end.x, YARD.gate_middle() - 4.6, 50, 9.2).intersects(ground):
				inside.append(one)
		if mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			inside.append(mesh)
	check(inside.is_empty() and works.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"The base stands clear of the yard, the workshop and its way out, casts nothing and has no body: %s" % [inside.slice(0, 3)])

# Sprint and jump at every way there could be round, over, under or through the workshop.
func _walk_out() -> void:
	var bounds := YARD.boards()
	var z := YARD.gate_middle()
	var door := bounds.end.x
	# [from, towards]: the corners and fences, both sides of the workshop, both edges of the ramp from the
	# yard and from on it, and on into the cabin.
	var ways := [[Vector3(-5, 0, -83), Vector3.BACK], [Vector3(-5, 0, -95), Vector3.FORWARD], [Vector3(-5, 0, -84), Vector3.LEFT],
		[Vector3(door - 2, 0, -83), Vector3.RIGHT], [Vector3(door - 2, 0, -95), Vector3.RIGHT],
		[Vector3(door - 0.6, 0, z + 3.5), Vector3.RIGHT], [Vector3(door - 0.6, 0, z - 3.5), Vector3.RIGHT],
		[Vector3(door - 0.6, 0, z + 3.5), Vector3(1, 0, -1)], [Vector3(door - 0.6, 0, z - 3.5), Vector3(1, 0, 1)],
		[Vector3(door - 3, 0, z + 3.5), Vector3(0.4, 0, -1)], [Vector3(door - 3, 0, z - 3.5), Vector3(0.4, 0, 1)],
		[Vector3(door - 0.6, 1.0, z), Vector3(1, 0, 1)], [Vector3(door - 0.6, 1.0, z), Vector3(1, 0, -1)],
		[Vector3(door + 2, 1.1, z), Vector3.RIGHT], [Vector3(door + 2, 1.1, z), Vector3.BACK],
		[Vector3(door + 2, 1.1, z), Vector3.FORWARD], [Vector3(door + 8, 1.1, z), Vector3(1, 0, 0.7)],
		# At the booth, round its ends, and off its roof.
		[Vector3(1, 0, -92), Vector3(0.4, 0, -1)], [Vector3(0, 0, -96.3), Vector3.RIGHT],
		[Vector3(5.6, 0, -95.5), Vector3.LEFT], [YARD.booth + Vector3.UP * SolBooth.HEIGHT, Vector3.FORWARD],
		[YARD.booth + Vector3.UP * SolBooth.HEIGHT, Vector3.RIGHT]]
	# And at both of the cab's side doors, which are locked here.
	var crawler: Node3D = game.town.crawler
	var across: float = crawler.side_doors[0].global_position.x
	var idle := true
	for side_door: SideDoor in crawler.side_doors:
		game.use_station(side_door)
		idle = idle and side_door.blocker() == "Locked in the Sol yard" and side_door.goal == 0.0 and side_door.progress == 0.0
	check(idle, "The cab's side doors are locked, and E leaves them shut")
	for towards: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3(1, 0, 1), Vector3(1, 0, -1)]:
		ways.append([Vector3(across - 0.6, 1.1, z), towards])
	var out := []
	for way: Array in ways:
		player.global_position = way[0] + Vector3.UP * 0.02
		player.velocity = Vector3.ZERO
		player.rotation.y = 0
		for i in 150:
			await physics_frame
			if player.is_on_floor() and i % 30 == 20:
				player.velocity.y = player.jump_speed
			player.step(way[1].normalized(), player.sprint_speed, STEP)
		var at := player.global_position
		# In the yard, or inside the workshop's walls.
		var inside: bool = bounds.has_point(Vector2(at.x, at.z)) or (at.x >= door and at.x < door + game.town.crawler.front()
				and absf(at.z - z) < 2.9 and at.y > 0.9 and at.y < MapPlan.ROOF - 1.0)
		if not inside or at.y < -0.1:
			out.append([way, at])
	check(out.is_empty(), "Sprinting and jumping never leads out: %s" % [out.slice(0, 3)])

# From the arrival, the board, the workshop's ramp and the free ground are all on screen.
func _in_view() -> void:
	player.global_position = YARD.arrival
	player.rotation.y = deg_to_rad(YARD.arrival_yaw)
	player.eyes.rotation.x = 0
	var board := game.get_node("ContractBoard") as Node3D
	var ramp: Vector3 = game.town.crawler.to_global(Vector3(0, -0.5, -1.5))
	var rear: Vector3 = game.town.crawler.to_global(Vector3(0, 2.0, 0))
	var free := APPLIANCE.get_center()
	# A headless window is square. The booth stands where the game's wide screen shows it.
	var window := root.size
	root.size = Vector2i(1600, 900)
	check(player.eyes.is_position_in_frustum(game.booth.global_position + Vector3.UP * 1.6), "The booth is in view on arrival")
	root.size = window
	check(player.eyes.is_position_in_frustum(board.global_position + Vector3.UP * 1.5)
		and player.eyes.is_position_in_frustum(ramp) and player.eyes.is_position_in_frustum(rear)
		and player.eyes.is_position_in_frustum(Vector3(free.x, 0.6, free.y)),
		"The board, the workshop's rear and ramp and the free ground are in view on arrival")

# Whether nothing but the ground is over this piece of the yard.
func _free(area: Rect2) -> bool:
	var box := BoxShape3D.new()
	box.size = Vector3(area.size.x, 2.0, area.size.y)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform.origin = Vector3(area.get_center().x, 1.06, area.get_center().y)
	query.collision_mask = 3
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _clear_ground() -> void:
	check(_free(APPLIANCE) and _free(RECYCLER), "Ground is left clear for an appliance and a Recycler")
	var parked: float = game.town.crawler.global_position.z
	check(YARD.boards_z[YARD.gate] * 0.5 - 0.34 >= 3.65 and is_equal_approx(YARD.gate_middle(), parked),
		"The open gate is in line with the workshop and wider than its tracks")

func _board_text() -> void:
	var terms: ContractTerms = CONTRACTS.contracts[0]
	var said := []
	for label: Label3D in get_nodes_in_group("board_text"):
		said.append(label.text)
	var expected := [terms.title.to_upper(), "Bring all components and 45 iron", "Minimum payment 450 credits",
		"Sol keeps 113 for your debt", "FOUND THERE: 37 COMPONENTS, 91 IRON", "12 motherboards", "6 heating elements",
		"4 electric motors", "3 pumps", "3 battery packs", "2 compressors", "1 transformer", "1 magnetron",
		"1 gas burner", "1 charger", "1 drive unit", "1 cooling fan", "1 driving computer"]
	check(said == expected, "The board lists what stands on the street and what is needed: %s" % [said])

# Switched on, tuned on and turned up.
func _radio_on() -> void:
	check(not game.radio.powered and game.radio.level == 3 and game.radio.station_index == 0, "The radio starts off")
	game.use_station(game.radio)
	for code: Key in [KEY_R, KEY_EQUAL]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.pressed = true
		game.radio.handle(key)

# The same set on every map, and it plays wherever sound does.
func _radio_kept(where: String) -> void:
	var radio: WorkshopRadio = game.radio
	game.sounds.playback_enabled = true
	radio.sync_sound()
	check(radio.powered and radio.station_index == 1 and radio.level == 4 and radio.speaker.playing
		and radio.is_physics_processing(), "The radio is still on, tuned and turned up " + where)

# A part the player took out of their street is not promised.
func _without_the_car() -> void:
	for id: String in game.plot.floor_devices.keys():
		if game.plot.floor_devices[id].key == "car":
			game.plot.floor_devices.erase(id)
	check(game.plot.save(slot).is_empty() and line.job.components == 37, "The car leaves the plot, the job keeps its numbers")
	if not await _finish_contract():
		return
	var said := []
	for label: Label3D in get_nodes_in_group("board_text"):
		said.append(label.text)
	check("12 motherboards" in said and "4 electric motors" in said and "3 battery packs" not in said and "1 drive unit" not in said,
		"Without the car the board lists none of its parts: %s" % [said])

# A contract may have the yard as its place. The machines then work there.
func _contract_in_the_yard() -> void:
	var old := game.get_instance_id()
	game._leave(YARD, CONTRACTS.opening)
	if not await _adopt(old):
		return
	line.racked_iron = 1
	state.refined.metal = 1
	check(game.map == YARD and line.contract != null and not tool.stowed() and game.editor == null
		and use_machine("IronRack") and line.held_iron == 1,
		"With a contract running in the yard the tool is out and the machines answer")
	check(game.hud.place == YARD and YARD.title == "Sol yard" and STREET.title == "My plot",
		"The HUD names the map it is on")

func _preview() -> void:
	game.queue_free()
	await process_frame
	game = PREVIEW.instantiate()
	game.interactive = false
	game.plot_path = slot
	root.add_child(game)
	current_scene = game
	await physics_frame
	check(game.map == YARD and game.state.line.contract == null and game.has_node("ContractBoard"),
		"Sol base.cmd opens straight in the yard")
	check(game.save.iron == 27 and game.save.credits == 650 and game.save.owed() == 750,
		"With made-up ingots to sell and the whole debt")
	game.queue_free()
	await process_frame
