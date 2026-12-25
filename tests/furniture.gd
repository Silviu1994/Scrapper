extends "res://tests/play_fixture.gd"

# Home pieces: a wood layer for the Wood burner over Sol steel for the Shredder.
const TABLE := "device_1"
const TOP := TABLE + "/top"
const LEGS := TABLE + "/legs"

func run() -> void:
	_placement()
	await _stage()
	await _take_apart()
	await _stage()
	await _carry_whole()
	finish()

func _stage() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "dining_table", "x": 0, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty() and PlotLayout.new().read(slot), "Save a table and read it back")
	await restore()

func _placement() -> void:
	var layout := PlotLayout.new()
	check(Devices.bounds("dining_table").is_equal_approx(AABB(Vector3(-0.7, 0, -0.4), Vector3(1.4, 0.75, 0.8))),
		"The table takes up 1.4 by 0.8 m and is 0.75 m high")
	layout.floor_devices["device_1"] = {"key": "dining_table", "x": 0, "z": -700, "turn": 0}
	check(layout.floor_problem({"key": "dining_table", "x": 14, "z": -700, "turn": 0}).is_empty()
		and not layout.floor_problem({"key": "dining_table", "x": 13, "z": -700, "turn": 0}).is_empty(),
		"Two tables can touch but not overlap")
	check(layout.place({"key": "dining_table", "cell": Vector2i(1, 8), "turn": 1, "size": Vector2i.ONE})
		and layout.catalog().has_all(["plot_000/top", "plot_000/legs"]), "The editor places a table too")
	var modules: Dictionary = load("res://data/objects/standard_components.tres").components
	check(Devices.recipe("dining_table").assembly.all(func(entry: Dictionary) -> bool: return modules.has(entry.module)),
		"Both layers come from the library")

func _take_apart() -> void:
	var top: ScrapComponent = parts[TOP]
	var legs: ScrapComponent = parts[LEGS]
	check(top.data.material == "wood" and top.bolts.is_empty() and legs.data.connections == ["screw", "screw", "screw", "screw"]
		and legs.bolts.all(func(screw: Node3D) -> bool: return screw.global_position.y < 0.7 and screw.global_basis.z.y < -0.9),
		"Four screws go up through the legs into the wood top")
	check(line.blocker(LEGS) == "Turn it over first" and line.blocker(TOP) == "Turn it over first"
		and not game.town.turn(legs, 0, 10) and not game.town.pick_up(top), "Nothing comes off while it stands on its legs")
	var space := player.get_world_3d().direct_space_state
	var center := legs.global_position
	var under := PhysicsRayQueryParameters3D.create(center + Vector3(0, 0, 2), center - Vector3(0, 0, 2), 3)
	check(space.intersect_ray(under).is_empty(), "The space between the legs is open")
	await _turn_over(Vector3(0, 0, -66))
	check(absf(top.global_position.y - 0.025) < 0.001 and absf(legs.global_position.y - 0.4) < 0.001
		and legs.bolts.all(func(screw: Node3D) -> bool: return screw.global_basis.z.y > 0.9), "It rests on its top, screws facing up")
	check(line.blocker(TOP) == "Remove Table legs first", "The legs come off before the top")
	for i in 4:
		check(_reach(i), "Reach screw %d while standing" % (i + 1))
		turn_bolt(10)
	check(LEGS in line.ready and game.town.pick_up(legs) and line.held == LEGS and process_load(LEGS, 0, 10),
		"The legs give 10 scrap, once")
	check(game.town.pick_up(top) and line.held == TOP, "Take the wood top")
	check(not game.town.use_machine("Shredder") and not game.town.use_machine("Rubble bin") and line.held == TOP,
		"Only the Wood burner takes it")
	game.use_station(game.get_node("Crawler/Wood burner"))
	check(line.held.is_empty() and line.output == 0 and not game.town.pick_up(top), "Burning wood pays nothing")

# Walk around the table until the screw is in view.
func _reach(index: int) -> bool:
	var screw: Vector3 = parts[LEGS].bolts[index].global_position
	var middle: Vector3 = parts[TOP].global_position
	for z: int in [1, -1]:
		player.global_position = Vector3(screw.x, 0.01, middle.z + z * 0.85)
		look(screw)
		if tool.target == parts[LEGS] and tool.bolt_index == index:
			return true
	return false

func _turn_over(goal: Vector3) -> void:
	check(sight(TOP), "Aim at the table")
	press_e()
	select_key(KEY_T)
	check(line.held_device == TABLE and game.town.device.upside_down(), "Pick it up and turn it over")
	player.global_position = goal + Vector3(0, 0.01, 1.4)
	player.eyes.look_at(goal + Vector3.UP * 0.4)
	check(game.town.drop_at(goal) and line.held_device.is_empty(), "Set it down upside down")
	await physics_frame
	await physics_frame

func _carry_whole() -> void:
	await _turn_over(Vector3(0, 0, -66))
	game.town.turn(parts[LEGS], 0, 10)
	check(sight(TOP) or sight(LEGS), "Aim at it again")
	press_e()
	select_key(KEY_T)
	select_key(KEY_R)
	var goal := Vector3(6, 0, -62)
	player.global_position = goal + Vector3(0, 0.01, 1.6)
	player.eyes.look_at(goal)
	check(game.town.drop_at(goal) and line.held_device.is_empty()
		and parts[TOP].global_position.is_equal_approx(goal + Vector3(0, 0.725, 0))
		and parts[LEGS].global_position.is_equal_approx(goal + Vector3(0, 0.35, 0)), "Turn it back and set it down on its legs")
	check(line.progress(LEGS, 0) == 1 and line.blocker(LEGS) == "Turn it over first", "It keeps its loose screw")
