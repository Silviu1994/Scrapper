extends "res://tests/play_fixture.gd"

# The loading bay: the whole truck stands between a fence and a shut gate, the player walks round it and
# in by all three ways, nothing leads out and nothing in it can be used.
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

func run() -> void:
	_data()
	game = PREVIEW.instantiate()
	game.interactive = false
	game.plot_path = slot
	game.save_path = folder + "/sol.json"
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
	_gate()
	_free_floor()
	await _hung()
	await _round_the_truck()
	_fenced()
	await _walk_out()
	await _scenery()
	check(not FileAccess.file_exists(folder + "/sol.json") and not FileAccess.file_exists(slot), "Nothing is saved")
	finish()

func _data() -> void:
	var across := 0.0
	var down := 0.0
	for width in DEPOT.boards_x:
		across += width
	for width in DEPOT.boards_z:
		down += width
	check(Vector2(across, down).is_equal_approx(bounds.size), "The fence's spans close the bay")
	check(bounds.size.is_equal_approx(Vector2(32.5, 14)) and not DEPOT.backed_in() and not DEPOT.kit,
		"About 32 by 14, the truck inside and its machines off: %s" % [bounds])
	var pose := DEPOT.workshop_pose()
	check(pose.basis.z.is_equal_approx(Vector3.RIGHT) and is_equal_approx(pose.origin.z, DEPOT.center.y)
		and is_equal_approx(ramp_top - bounds.position.x, 10.0), "The truck's ramp is towards the work floor, its nose to the gate")
	check(is_equal_approx(bounds.position.y + DEPOT.boards_z[0] + DEPOT.boards_z[1] * 0.5, DEPOT.center.y),
		"The gate is in line with the truck")
	for panels: int in [3, 5, 7]:
		var nose := ramp_top + Layout.front(panels)
		check(nose < bounds.end.x - 0.2, "A truck of %d panels stands inside, %.1f m short of the gate" % [panels, bounds.end.x - nose])

# The player is found at the wheel, the screen on and Sol's pages lit, and gets up.
func _seated() -> void:
	game._show_screen()
	check(game.sitting.seat != null and game.truck_screen.visible and ["travel", "sell", "buy", "bill"].all(
			func(tab: String) -> bool: return not game.truck_screen.pages[tab].tab.disabled),
			"The player arrives at the wheel, with selling, buying and the bill on the screen")
	game._stand_up()
	check(game.sitting.seat == null and game.hud.visible and not paused, "and can get up")
	player.global_position = DEPOT.arrival
	player.rotation.y = deg_to_rad(DEPOT.arrival_yaw)

func _arrival() -> void:
	check(game.map == DEPOT and line.contract == null and not paused and game.hud.place.title == "Depot",
		"The depot has no contract running")
	check(player.global_position.distance_to(DEPOT.arrival) < 0.1, "The player stands on the work floor")
	check(tool.stowed() and line.catalog.is_empty() and game.editor == null and game.town.scrapper == null
		and game.town.ladder == null and game.town.worktable == null and game.town.cart == null, "Nothing can be worked or carried")
	check(crawler.ramp.progress == 0.0 and crawler.ramp.buttons.is_empty(), "The ramp is down and stays down")
	check(crawler.side_doors.all(func(door: SideDoor) -> bool:
		return door.locked.is_empty() and door.progress == 0.0), "Both cab doors are shut and not locked")
	check(not game.has_node("ContractBoard") and game.booth == null, "No board and no booth")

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
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _free_floor() -> void:
	var foot := ramp_top - Art.RUN.x
	var floor_area := Rect2(bounds.position.x + 0.15, bounds.position.y + 0.15,
		foot - bounds.position.x - 0.3, bounds.size.y - 0.3)
	player.global_position = Vector3(bounds.end.x - 2, 0.02, bounds.position.y + 1)
	check(floor_area.size.x > 5.5 and floor_area.size.y > 13.5 and _free(floor_area),
		"The floor behind the ramp is free, with room for a fridge and a Recycler: %s" % [floor_area])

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
		check(stand.collision_layer == 0 and short > 0.5 and tool.target == null,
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

# Sprint and jump at every fence, the gate, from the steps and from on top of the truck.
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
			if player.is_on_floor() and i % 30 == 20:
				player.velocity.y = player.jump_speed
			player.step(way[1].normalized(), player.sprint_speed, STEP)
		var at := player.global_position
		if not bounds.has_point(Vector2(at.x, at.z)) or at.y < -0.1:
			out_of.append([way, at])
	check(out_of.is_empty(), "Sprinting and jumping never leads out: %s" % [out_of.slice(0, 3)])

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
