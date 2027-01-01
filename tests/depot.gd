extends "res://tests/play_fixture.gd"

# The loading bay: the whole truck stands between a fence and a shut gate, the player walks round it and
# in by all three ways, nothing leads out and only Sol's kiosk in it can be used. Then two visits from the street and
# back, which leave both places and the radio as they were.
const CONTRACTS := preload("res://data/contracts.tres")
const STREET := preload("res://data/maps/street.tres")
const DEPOT := preload("res://data/maps/depot.tres")
const PREVIEW := preload("res://tools/sol_depot_preview.tscn")
const Layout := preload("res://scripts/factory/truck_layout.gd")
const Art := preload("res://scripts/factory/ramp_art.gd")
const Gate := preload("res://scripts/sites/yard_gate.gd")

var crawler: Node3D
var bounds := DEPOT.boards()
var ramp_top := DEPOT.workshop_pose().origin.x
var cab := Layout.cab_start(Layout.SMALL.size())
var door_z := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
var sol := folder + "/sol.json"

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	_data()
	game = PREVIEW.instantiate()
	game.interactive = false
	game.plot_path = slot
	game.save_path = sol
	root.add_child(game)
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	crawler = game.town.crawler
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame
	_seated()
	_arrival()
	_no_kit()
	await _idle()
	_gate()
	_free_floor()
	await _kiosk()
	await _hung()
	await _round_the_truck()
	_fenced()
	await _walk_out()
	await _stuck()
	await _scenery()
	check(not FileAccess.file_exists(sol) and not FileAccess.file_exists(slot), "Nothing is saved")
	await _there_and_back()
	finish()

func _data() -> void:
	for map: MapPlan in [STREET, DEPOT]:
		var across := 0.0
		var down := 0.0
		for width in map.boards_x:
			across += width
		for width in map.boards_z:
			down += width
		check(Vector2(across, down).is_equal_approx(map.boards().size), "The fence's spans close %s" % map.title)
	check(STREET.boards() == Rect2(-30, -100, 68, 50) and STREET.workshop_pose().origin.is_equal_approx(Vector3(7, 1.08, -90))
		and STREET.kit and STREET.gate < 0, "The street is where it was, with all its kit")
	check(CONTRACTS.opening.map == STREET and CONTRACTS.places.map(func(place: TravelPlace) -> String: return place.title())
		== ["Depot", "One house"], "The game opens on the street, and the truck goes to the house and the depot")
	check(bounds.size.is_equal_approx(Vector2(32.5, 14)) and not DEPOT.kit,
		"About 32 by 14, the truck inside and its machines off: %s" % [bounds])
	var pose := DEPOT.workshop_pose()
	check(pose.basis.z.is_equal_approx(Vector3.RIGHT) and is_equal_approx(pose.origin.z, DEPOT.center.y)
		and is_equal_approx(ramp_top - bounds.position.x, 10.0), "The truck's ramp is towards the work floor, its nose to the gate")
	check(is_equal_approx(bounds.position.y + DEPOT.boards_z[0] + DEPOT.boards_z[1] * 0.5, DEPOT.center.y),
		"The gate is in line with the truck")
	for panels: int in [3, 5, 7]:
		var nose := ramp_top + Layout.front(panels)
		check(nose < bounds.end.x - 0.2, "A truck of %d panels stands inside, %.1f m short of the gate" % [panels, bounds.end.x - nose])

# The player is found at the wheel, the screen on with only places to drive to, and gets up.
func _seated() -> void:
	game._show_screen()
	var buttons: Array = game.truck_screen.find_children("*", "Button", true, false).map(
			func(button: Button) -> String: return button.text)
	var lit: Array = game.truck_screen.find_children("*", "Button", true, false).filter(
			func(button: Button) -> bool: return not button.disabled).map(
			func(button: Button) -> String: return button.text)
	check(game.sitting.seat != null and game.truck_screen.visible and buttons == ["Drive there", lit[0]]
			and lit == ["Stand up   [ E / Esc / W A S D ]"],
			"The player arrives at the wheel, and with no job the screen offers nothing to press: %s" % [buttons])
	game._stand_up()
	check(game.sitting.seat == null and game.hud.visible and not paused, "and can get up")
	player.global_position = DEPOT.arrival
	player.rotation.y = deg_to_rad(DEPOT.arrival_yaw)

func _arrival() -> void:
	check(game.map == DEPOT and line.contract == null and not paused and game.hud.place.title == "Depot",
		"The depot has no contract running")
	check(player.global_position.distance_to(DEPOT.arrival) < 0.1, "The player stands on the work floor")
	check(tool.stowed() and not tool.wrench.visible and not tool.screwdriver.visible and not tool.cutter.visible
		and not line.hands_full() and line.catalog.is_empty() and game.editor == null and game.fitter == null
		and game.town.cart == null, "Nothing can be worked or carried")
	check(crawler.ramp.progress == 0.0 and crawler.ramp.buttons.is_empty(), "The ramp is down and stays down")
	check(crawler.side_doors.all(func(door: SideDoor) -> bool: return door.progress == 0.0), "Both cab doors are shut")
	check(game.kiosk != null and game.find_children("*", "StaticBody3D", true, false).filter(
		func(body: Node) -> bool: return body is SolKiosk).size() == 1, "One Sol kiosk stands in the bay")

func _kit_nodes() -> Array:
	var found := []
	for title: String in ["Recycler", "Smelter", "Compactor", "LadderStand", "WorktableStand"]:
		if not game.find_children(title, "", true, false).is_empty():
			found.append(title)
	return found

# Both pairs of hooks and the folded Recycler are seen on the workshop's side, with nothing to aim at
# and no ladder or worktable to take. The smelter indoors stands cold.
func _no_kit() -> void:
	check(_kit_nodes() == ["Recycler", "Smelter", "LadderStand", "WorktableStand"] and game.town.scrapper == null
		and game.town.ladder == null and game.town.worktable == null and player.climbable == null
		and game.sounds.grinders == null and game.sounds.furnace == null,
		"No Compactor, ladder or worktable, and no machine sounds: %s" % [_kit_nodes()])
	var scrapper := crawler.get_node("Recycler") as Scrapper
	var smelter := crawler.get_node("Smelter") as Smelter
	check(scrapper.collision_layer == 0 and scrapper.button == null and scrapper.progress == 0.0
		and smelter.collision_layer == 0 and smelter.slots.all(func(one) -> bool:
			return one.button == null and one.tray == null and not one.tray_ingot.visible),
		"The Recycler stays folded with no button, and the smelter has nothing to press or aim at")
	check(crawler.get_node("LadderStand").has_node("HungLadder")
		and crawler.get_node("WorktableStand").has_node("HungWorktable"), "The worktable and ladder hang where they belong")

# Every key and station that works a contract, with none running.
func _idle() -> void:
	game.hud.notify("")
	game.use_station(game.town.iron_rack)
	game.use_station(game.town.component_rack)
	check(not game.contract_screen.visible and not paused and not line.hands_full() and game.hud.message.is_empty()
		and not crawler.has_node("ContractButton"), "The racks answer nothing, and there is no FINISH")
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

func _gate() -> void:
	check(game.find_children("GateBlock", "StaticBody3D", true, false).size() == 1, "The shut gate is one wall")
	var span := game.find_children("GateSpan", "Node3D", true, false)
	var leaves: Array = span[0].find_children("Leaf*", "Node3D", true, false) if span else []
	var tips := []
	for leaf: Node3D in leaves:
		# Each leaf ends just short of the middle, on its own hinge, so that it can swing open.
		var length := DEPOT.boards_z[DEPOT.gate] * 0.5 - 0.37
		tips.append(leaf.to_global(Vector3(length + 0.17, 0, 0)))
	check(leaves.size() == 2 and tips.all(func(tip: Vector3) -> bool:
		return absf(tip.z - DEPOT.center.y) < 0.08 and absf(tip.x - bounds.end.x) < 0.05), "Two leaves meet shut: %s" % [tips])
	check(Gate.HEIGHT < Art.RUN.y + 1.3, "The gate is lower than the eyes at the wheel")

# Whether nothing but the ground is over this piece of the bay.
func _free(area: Rect2) -> bool:
	var box := BoxShape3D.new()
	box.size = Vector3(area.size.x, 2.0, area.size.y)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform.origin = Vector3(area.get_center().x, 1.06, area.get_center().y)
	query.collision_mask = 3
	query.exclude = [player.get_rid()]
	if game.kiosk:
		query.exclude += [game.kiosk.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _free_floor() -> void:
	var foot := ramp_top - Art.RUN.x
	var floor_area := Rect2(bounds.position.x + 0.15, bounds.position.y + 0.15,
		foot - bounds.position.x - 0.3, bounds.size.y - 0.3)
	player.global_position = Vector3(bounds.end.x - 2, 0.02, bounds.position.y + 1)
	check(floor_area.size.x > 5.5 and floor_area.size.y > 13.5 and _free(floor_area),
		"Beside Sol's kiosk the floor behind the ramp is free, with room for a fridge and a Recycler: %s" % [floor_area])

# The kiosk is seen from the ramp, cannot be walked through and answers E.
func _kiosk() -> void:
	var kiosk: SolKiosk = game.kiosk
	var window := root.size
	# A headless window is square. The kiosk stands where the game's wide screen shows it.
	root.size = Vector2i(1600, 900)
	player.global_position = crawler.to_global(Vector3(0, 0.02, 0.5))
	look(Vector3(ramp_top - 6.0, 1.0, DEPOT.center.y))
	check(player.eyes.is_position_in_frustum(kiosk.global_position + Vector3.UP * 1.6),
		"Walking out down the ramp, the kiosk is in view")
	root.size = window
	var through := []
	for side: Vector3 in [kiosk.global_basis.z, -kiosk.global_basis.z, kiosk.global_basis.x, -kiosk.global_basis.x]:
		player.global_position = Vector3(kiosk.global_position.x, 0.02, kiosk.global_position.z) + side * 1.8
		player.velocity = Vector3.ZERO
		for i in 90:
			await physics_frame
			player.rotation.y = atan2(side.x, side.z)
			player.step(Vector3.FORWARD, player.walk_speed, STEP)
		if (player.global_position - kiosk.global_position).dot(side) < 0.6:
			through.append(side)
	check(through.is_empty(), "The kiosk cannot be walked through: %s" % [through])
	player.global_position = Vector3(kiosk.global_position.x, 0.02, kiosk.global_position.z) + kiosk.global_basis.z * 1.8
	look(kiosk.global_position + Vector3.UP * 1.4)
	check(tool.target == kiosk and kiosk.prompt() == "[ E ]   Open", "It is aimed at, and offers to open")
	press_e()
	check(game.kiosk_screen.visible and paused, "E opens its screen")
	press_escape()
	check(not game.kiosk_screen.visible and not paused, "Esc closes it")

# The hung ladder, worktable and cart: walked into, never aimed at.
func _hung() -> void:
	for title: String in ["LadderStand", "WorktableStand", "CartStand"]:
		var stand := crawler.get_node(title) as CollisionObject3D
		var out := stand.global_basis.z
		var aim := stand.global_position + Vector3.UP * 0.7
		player.global_position = Vector3(aim.x, 0.02, aim.z) + out * 1.8
		player.velocity = Vector3.ZERO
		for i in 90:
			await physics_frame
			player.rotation.y = atan2(out.x, out.z)
			player.step(Vector3.FORWARD, player.walk_speed, STEP)
		var short := (player.global_position - stand.global_position).dot(out)
		look(aim)
		press_e()
		check(stand.collision_layer == 0 and short > 0.5 and tool.target == null and not line.hands_full(),
			"%s is solid and only seen: stopped %.2f m out" % [title, short])

# Walk through these points, given in the truck's own coordinates.
func _walk(points: Array) -> bool:
	for point: Vector3 in points:
		var goal := crawler.to_global(point)
		var there := false
		for i in 600:
			var delta := Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z)
			if delta.length() < 0.2:
				there = true
				break
			player.rotation.y = atan2(-delta.x, -delta.y)
			await physics_frame
			player.step(Vector3.FORWARD, player.walk_speed, STEP)
		if not there:
			print("Stopped at ", crawler.to_local(player.global_position), " on the way to ", point)
			return false
	return true

func _round_the_truck() -> void:
	var front := Layout.front(Layout.SMALL.size())
	var inside := Vector3(0, 0, door_z)
	var aisle := [Vector3(0, 0, 1.0), Vector3(0, 0, cab + 0.6), inside]
	var behind := Vector3(0, -1.08, -Art.RUN.x - 1.2)
	var house := Vector3(-5.0, -1.08, door_z)
	var far := Vector3(5.0, -1.08, door_z)
	# The far door is behind the driver's seat.
	var by_far := [Vector3(0, 0, cab + 2.3), Vector3(1.6, 0, cab + 2.6), Vector3(2.0, 0, door_z)]
	var from_far := [Vector3(2.0, 0, door_z), Vector3(1.6, 0, cab + 2.6), Vector3(0, 0, cab + 2.3), inside]
	for door: SideDoor in crawler.side_doors:
		game.use_station(door)
	for i in 90:
		await physics_frame
	check(crawler.side_doors.all(func(door: SideDoor) -> bool: return door.progress == 1.0), "E opens both cab doors")
	player.global_position = crawler.to_global(behind) + Vector3.UP * 0.02
	check(await _walk(aisle), "Up the ramp and through to the cab")
	check(await _walk([house]), "Out of the house side door")
	check(await _walk([inside] + by_far + [far]), "Back in by it, and out of the far side door")
	check(await _walk([Vector3(5.0, -1.08, front + 1.6), Vector3(-5.0, -1.08, front + 1.6),
		Vector3(-5.0, -1.08, -Art.RUN.x - 1.2), Vector3(5.0, -1.08, -Art.RUN.x - 1.2), far]), "Once round the truck")
	check(await _walk(from_far), "Back in by the far side door")
	check(await _walk([Vector3(0, 0, cab + 0.6), Vector3(0, 0, 1.0), behind]), "Down the ramp from the cab")
	check(await _walk([Vector3(-5.0, -1.08, -Art.RUN.x - 1.2), house, inside]), "Back in by the house side door")

# No gap in the fence or the gate, up to well over the truck's roof.
func _fenced() -> void:
	var space := player.get_world_3d().direct_space_state
	var holes := []
	var corners := [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)]
	for i in 4:
		var from: Vector2 = corners[i]
		var run: Vector2 = corners[(i + 1) % 4] - from
		var out := Vector2(run.y, -run.x).normalized()
		for step in int(run.length() / 0.25):
			var at := from + run * ((step + 0.5) * 0.25 / run.length())
			for height: float in [0.3, 1.8, 4.6, 6.5, 8.5]:
				var a := at - out * 0.5
				var b := at + out * 0.5
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x, height, a.y),
						Vector3(b.x, height, b.y), 1, [player.get_rid()])).is_empty():
					holes.append(Vector3(at.x, height, at.y))
	check(holes.is_empty(), "No gap in the fence or the gate: %s" % [holes.slice(0, 4)])

# Sprint and press Space, to jump or pull up, at every fence, the gate, from the steps and from on top of
# the truck.
func _walk_out() -> void:
	var x0 := bounds.position.x
	var x1 := bounds.end.x
	var z0 := bounds.position.y
	var z1 := bounds.end.y
	var z := DEPOT.center.y
	# [from, towards]
	var ways := [[Vector3(-2, 0, z0 + 1.5), Vector3.FORWARD], [Vector3(-2, 0, z1 - 1.5), Vector3.BACK],
		[Vector3(x0 + 1.5, 0, z), Vector3.LEFT], [Vector3(x1 - 2, 0, z), Vector3.RIGHT],
		[Vector3(x1 - 2, 0, z + 3.7), Vector3.RIGHT], [Vector3(x1 - 2, 0, z - 3.7), Vector3(1, 0, -0.3)],
		[Vector3(x0 + 1.2, 0, z0 + 1.2), Vector3(-1, 0, -1)], [Vector3(x0 + 1.2, 0, z1 - 1.2), Vector3(-1, 0, 1)],
		[Vector3(x1 - 1.2, 0, z0 + 1.2), Vector3(1, 0, -1)], [Vector3(x1 - 1.2, 0, z1 - 1.2), Vector3(1, 0, 1)]]
	# On the steps, both ways; on the ramp; the trailer's roof and the cab's, towards every side.
	for side: float in [-1.0, 1.0]:
		var step: Vector3 = crawler.to_global(Vector3(side * 3.4, -0.4, door_z))
		var out: Vector3 = crawler.global_basis.x * side
		ways.append_array([[step, out], [step, out + Vector3.RIGHT], [crawler.to_global(Vector3(side * 1.6, -0.45, -2.0)), out]])
	for roof: Vector3 in [Vector3(0, 3.6, 4.0), Vector3(0, 3.15, cab + 2.5)]:
		for towards: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			ways.append([crawler.to_global(roof), towards])
	var out_of := []
	for way: Array in ways:
		player.global_position = way[0] + Vector3.UP * 0.05
		player.velocity = Vector3.ZERO
		player.rotation.y = 0
		for i in 240:
			await physics_frame
			if i % 30 == 20:
				_space()
			player.step(way[1].normalized(), player.sprint_speed, STEP)
		var at := player.global_position
		if not bounds.has_point(Vector2(at.x, at.z)) or at.y < -0.1:
			out_of.append([way, at])
	check(out_of.is_empty(), "Sprinting, jumping and climbing never lead out: %s" % [out_of.slice(0, 3)])

func _space() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	player.handle_control(key)

# "I'm stuck" in the menu, from the far corner of the work floor.
func _stuck() -> void:
	player.global_position = Vector3(bounds.position.x + 1.2, 0.05, bounds.position.y + 1.2)
	player.velocity = Vector3.ZERO
	game.set_paused(true)
	check(game.hud.stuck_button.is_visible_in_tree(), "The menu offers I'm stuck")
	game.hud.stuck_button.pressed.emit()
	for i in 30:
		await physics_frame
		player.step(Vector3.ZERO, player.walk_speed, STEP)
	var local := crawler.to_local(player.global_position)
	check(absf(local.x) < 2.6 and local.z > 0.5 and local.z < 7.4 and local.y > -0.05 and local.y < 1.4
		and player.is_on_floor() and not paused, "and it puts the player in the truck: %s" % local)

func _scenery() -> void:
	var works := game.get_node("SiteManager/Scenery") as Node3D
	var inside := []
	# Neither the bay nor the road out through the gate.
	var clear: Array[Rect2] = [bounds, Rect2(bounds.end.x, DEPOT.center.y - 4.5, 20, 9)]
	for mesh: GeometryInstance3D in works.find_children("*", "GeometryInstance3D", true, false):
		var boxes: Array[AABB] = []
		if mesh is MultiMeshInstance3D:
			var batch: MultiMesh = mesh.multimesh
			for i in batch.instance_count:
				boxes.append(mesh.global_transform * batch.get_instance_transform(i) * batch.mesh.get_aabb())
		else:
			boxes.append(mesh.global_transform * mesh.get_aabb())
		for one in boxes:
			# The crane's jib may pass high over the road.
			var ground := Rect2(one.position.x, one.position.z, one.size.x, one.size.z)
			if one.position.y < 6.0 and clear.any(func(area: Rect2) -> bool: return area.intersects(ground)):
				inside.append(one)
		if mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			inside.append(mesh.get_path())
	check(inside.is_empty() and works.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"The works stand clear of the bay and the road, cast nothing and have no body: %s" % [inside.slice(0, 3)])
	var jib := works.get_node("Crane/Top") as Node3D
	var before := jib.rotation.y
	for i in 120:
		await process_frame
	check(absf(jib.rotation.y - before) > 0.005, "The crane's jib swings")

# Nodes of the scene, nodes outside the tree and what hangs on the root.
func _census() -> Array:
	return [game.find_children("*", "", true, false).size(), root.get_child_count(),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), paused]

# Street, depot, street, twice over: both places come out the same, and the radio plays on. Then a part
# taken out of the player's street.
func _there_and_back() -> void:
	var layout := PlotLayout.new()
	layout.build_street()
	check(layout.save(slot).is_empty(), "Save an isolated street")
	var saved := FileAccess.get_file_as_bytes(slot)
	game.queue_free()
	await process_frame
	game = null
	var buses := AudioServer.bus_count
	await restore()
	current_scene = game
	crawler = game.town.crawler
	var depots := []
	var streets := []
	for round_number in 2:
		if not await _finish_and_drive():
			break
		depots.append(_census())
		if round_number == 0:
			_only_the_kept()
			_radio_on()
		_radio_kept("in the depot")
		_hand_in()
		if round_number == 0:
			_card_text()
		_sell()
		if not await _start_contract():
			break
		_radio_kept("on the street")
		streets.append(_census())
		check(_kit_nodes().size() == 5 and game.town.ladder != null and game.town.worktable.at_home()
			and player.climbable == game.town.ladder and game.sounds.grinders != null,
			"The street has the Recycler, smelter, Compactor, worktable and ladder: %s" % [_kit_nodes()])
		check(FileAccess.get_file_as_bytes(slot) == saved and game.plot.floor_devices.has("device_1")
			and line.catalog.size() > 0 and line.melted == 0, "A fresh street from the untouched layout")
		check(AudioServer.bus_count == buses + 1, "Only the present radio has a sound bus")
	check(depots.size() == 2 and depots[0] == depots[1], "Two visits leave the same depot behind: %s" % [depots])
	check(streets.size() == 2 and streets[0] == streets[1], "Two visits leave the same street behind: %s" % [streets])
	await _without_the_car()

func _finish_and_drive() -> bool:
	check(rack_components(), "Every component of the street fits on the parts rack")
	for i in line.job.minimum_iron:
		if line.ready_iron:
			line.take_iron(false)
			line.put_iron(true)
		line.scrap = ScrapLine.SCRAP_PER_INGOT
		line.press_furnace()
		line.advance(60.0)
	if not await drive_back():
		check(false, "The Depot lights and the truck leaves the street")
		return false
	crawler = game.town.crawler
	return true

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
	crawler = game.town.crawler
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame
	return true

func _only_the_kept() -> void:
	check(line.catalog.size() == 37 and line.racked_parts.size() == 37 and parts.size() == 37
		and line.catalog.values().all(func(spec: Dictionary) -> bool: return spec.kept),
		"Only the kept components are there, on the rack")
	check(state.refined.metal == 54 and line.racked_iron == 54 and line.melted == 0, "The ingots come along")

func _hand_in() -> void:
	var said := travel_says()
	check(said == ["DEPOT", "You are here", "Hand in your job at the Sol kiosk."],
		"With the job waiting the wheel shows the depot alone: %s" % [said])
	game.use_station(game.kiosk)
	game.kiosk_screen.job_page.hand_in.pressed.emit()
	var lines: PackedStringArray = game.kiosk_screen.job_page.said_lines()
	check("One house handed in: 54 iron melted, 0 above the minimum" in lines, "The result is said: %s" % [lines])
	game.kiosk_screen.close.pressed.emit()

# What the kiosk's card for the street's job says.
func _card() -> PackedStringArray:
	game.use_station(game.kiosk)
	var lines: PackedStringArray = game.kiosk_screen.job_page.said_lines()
	game.kiosk_screen.close.pressed.emit()
	return lines

func _card_text() -> void:
	var said := _card()
	var missing := ["ONE HOUSE", "No room on the rack for this job's 37 components. Sell first.",
		"No room for more ingots, this job needs 54. Sell first.", "Pays at least 1080 credits   /   Sol keeps 270 for your debt",
		"Found there: 37 components, 144 iron", "12 motherboards", "6 heating elements", "4 electric motors", "3 pumps",
		"3 battery packs", "2 compressors", "1 transformer", "1 magnetron", "1 gas burner", "1 charger", "1 drive unit",
		"1 cooling fan", "1 driving computer"].filter(func(line_: String) -> bool: return line_ not in said)
	check(missing.size() == 1 and "Bring all components and 54 iron" in said,
		"The kiosk lists what stands on the street and what is needed: %s" % [said])

# The truck is too full for the next job until Sol has had what is in it.
func _sell() -> void:
	game.use_station(game.kiosk)
	check(game.kiosk_screen.job_page.take["One house"].disabled, "With the truck too full the job is dark")
	game.kiosk_screen.sell_page.everything.pressed.emit()
	game.kiosk_screen.sell_page.confirm.pressed.emit()
	check(not game.kiosk_screen.job_page.take["One house"].disabled and line.racked_parts.is_empty()
		and line.racked_iron == 0, "Selling everything empties the racks and lights the job")
	game.kiosk_screen.job_page.take["One house"].pressed.emit()
	game.kiosk_screen.close.pressed.emit()
	check(travel_open("One house") and not paused, "Taken, the wheel lists the job")

func _start_contract() -> bool:
	var old := game.get_instance_id()
	if not await drive("One house") or not await _adopt(old):
		return false
	check(game.map == STREET and line.contract == CONTRACTS.opening and not tool.stowed() and not paused,
		"The seat starts the contract on the street")
	return true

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
	if not await _finish_and_drive():
		return
	_hand_in()
	var said := _card()
	check("12 motherboards" in said and "4 electric motors" in said and "3 battery packs" not in said
		and "1 drive unit" not in said, "Without the car the kiosk lists none of its parts: %s" % [said])
