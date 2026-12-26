extends "res://tests/play_fixture.gd"

# Any flat top works as a bench for whole objects and loose parts.
const WASHER := "device_1"
const TABLE := "device_2"
const MICROWAVE := "device_3"
const FRIDGE := "device_4"

func run() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[WASHER] = {"key": "washer", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices[TABLE] = {"key": "dining_table", "x": 40, "z": -700, "turn": 0}
	layout.floor_devices[MICROWAVE] = {"key": "microwave", "x": 80, "z": -700, "turn": 0}
	layout.floor_devices[FRIDGE] = {"key": "fridge", "x": 120, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage the objects")
	await restore()
	await _stack()
	await _loose_part()
	await _overhang()
	await _kitchenware()
	finish()

func _lift(object_id: String, part := "top") -> bool:
	return game.town.pick_up_device(parts[object_id + "/" + part]) and line.held_device == object_id

# Stand in front of a point and aim at it.
func _face(point: Vector3) -> void:
	player.global_position = Vector3(point.x, 0.01, point.z + 1.35)
	await physics_frame
	await physics_frame
	look(point)

func _put_on(object_id: String, offset := Vector3.ZERO) -> bool:
	var top: ScrapComponent = parts[object_id + "/top"]
	await _face(top.global_position + offset)
	press_e()
	await physics_frame
	return not line.hands_full()

func _stack() -> void:
	check(_lift(MICROWAVE) and await _put_on(TABLE), "Set the microwave on the table")
	var shell: ScrapComponent = parts[MICROWAVE + "/shell"]
	var foot: float = shell.global_position.y - shell.data.size.y * 0.5
	check(absf(foot - 0.75) < 0.02 and shell.freeze, "It stands on the table top")
	check(not game.town.pick_up_device(parts[TABLE + "/legs"]) and line.held_device.is_empty()
		and line.blocker(TABLE + "/top") == "Take the load off the top first"
		and not game.town.turn(parts[TABLE + "/top"], 0, 10), "A loaded table stays where it is, in one piece")
	await _face(parts[MICROWAVE + "/door"].global_position)
	press_e()
	check(line.held_device == MICROWAVE and line.loaded_part(TABLE).is_empty(), "Lift the microwave and free the table")
	select_key(KEY_T)
	check(not game.town.device.upside_down(), "Appliances stay upright")
	var spent: Vector3 = parts[FRIDGE + "/top"].global_position
	await _face(spent)
	check(tool.shelf_hint.is_empty(), "The top of a fridge is out of sight")
	check(await _put_on(WASHER), "Set the microwave on the washer")
	check(line.blocker(WASHER + "/top") == "Take the load off the top first" and line.blocker(WASHER + "/rear") == "Take the load off the top first"
		and not game.town.turn(parts[WASHER + "/rear"], 0, 10), "Nothing comes off the washer under a load")

func _loose_part() -> void:
	var door := MICROWAVE + "/door"
	check(strip(door), "Take the microwave door")
	check(await _put_on(TABLE, Vector3(0.3, 0, 0)), "Set the loose door on the table")
	check(parts[door].freeze and parts[door].global_position.y > 0.75 and line.dropped.has(door), "The door lies on the table top")
	var before := line.dropped.size()
	check(strip(MICROWAVE + "/left") and not await _put_on(TABLE, Vector3(-0.1, 0, 0))
		and line.held == MICROWAVE + "/left" and tool.shelf_hint == "Clear more space on top", "Two parts cannot share one spot")
	check(await _put_on(TABLE, Vector3(-0.45, 0, 0)) and line.dropped.size() == before + 1, "There is room beside it")
	check(game.town.pick_up(parts[door]) and line.mount_blocker(TABLE + "/legs") == "Take the load off the top first", "The table stays locked by the second part")
	check(game.town.drop_at(Vector3(-6, 0.3, -62)) and game.town.pick_up(parts[MICROWAVE + "/left"])
		and line.mount_blocker(TABLE + "/top") == "Turn it over first", "Clearing it frees the table")
	check(game.town.drop_at(Vector3(-8, 0.3, -62)), "Put the panel away")

# The reason for all this: an upside-down table at a comfortable height.
func _overhang() -> void:
	var middle := Vector3(6, 0, -61)
	check(_lift(MICROWAVE, "shell"), "Lift the microwave off the washer")
	player.global_position = middle + Vector3(0, 0.01, 1.4)
	check(game.town.drop_at(middle), "Clear the washer")
	check(_lift(TABLE), "Lift the table")
	select_key(KEY_T)
	check(await _put_on(WASHER, Vector3(0.4, 0, 0)), "Set the table upside down on the washer")
	var top: ScrapComponent = parts[TABLE + "/top"]
	var legs: ScrapComponent = parts[TABLE + "/legs"]
	var lid: ScrapComponent = parts[WASHER + "/top"]
	check(absf(top.global_position.x - lid.global_position.x) <= 0.21 and top.global_position.y > 1.0 and top.global_position.y < 1.06
		and legs.global_position.y > top.global_position.y, "It hangs over but stays balanced, legs in the air")
	for i in 4:
		var screw := legs.bolts[i].global_position
		player.global_position = Vector3(screw.x, 0.01, top.global_position.z + signf(screw.z - top.global_position.z) * 0.95)
		look(screw)
		check(tool.target == legs and tool.bolt_index == i, "Reach raised screw %d" % (i + 1))
		turn_bolt(10)
	check(game.town.pick_up(legs) and game.town.drop_at(Vector3(-10, 0.4, -62)), "Take the legs off")
	check(not line.mount_blocker(WASHER + "/rear").is_empty() and game.town.pick_up(top) and line.mount_blocker(WASHER + "/rear").is_empty(),
		"The washer is free once the top is gone too")

# The loose kitchen things of the street: they lock what they stand on and pay once.
func _kitchenware() -> void:
	slot = folder + "/street.json"
	await restore(true)
	var ware := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].has("rests_on"))
	var steel := ware.filter(func(id: String) -> bool: return line.waste_destination(id).is_empty())
	var ceramic := ware.filter(func(id: String) -> bool: return line.waste_destination(id) == "Burner")
	check(steel.size() == 3 and ceramic.size() == 2
		and steel.all(func(id: String) -> bool: return ScrapLine.scrap_for(line.catalog[id]) == 5)
		and ceramic.all(func(id: String) -> bool: return ScrapLine.scrap_for(line.catalog[id]) == 0),
		"A kettle, two pans and two stacks of plates stand in the kitchen")
	check(ware.all(func(id: String) -> bool:
		var under: String = line.catalog[id].rests_on
		var gap: float = (parts[id].global_position.y - line.catalog[id].size.y * 0.5) - preload("res://scripts/player/support_surface.gd").top_of(parts[under]).end.y
		return (absf(gap) < 0.01 and line.blocker(under) == "Take the load off the top first"
			and not game.town.pick_up_device(parts[under]))), "Each stands on a top and locks that piece")
	var back: String = ceramic[0]
	var under: String = line.catalog[back].rests_on
	check(sight(back), "Aim at the plates")
	var spot: Vector3 = parts[back].global_position + Vector3.DOWN * line.catalog[back].size.y * 0.5
	press_e()
	check(line.held == back and line.loaded_part(line.catalog[under].object_id).is_empty(), "Picked up by hand, the top is free")
	await physics_frame
	look(spot)
	press_e()
	await physics_frame
	check(not line.hands_full() and line.loaded_part(line.catalog[under].object_id) == under, "Put back, they lock it again")
	var saved := 0
	for id: String in ware:
		check(sight(id), "Aim at the " + line.catalog[id].title)
		press_e()
		await physics_frame
		if id in steel:
			saved += 5
			check(await process_load(id, 0, saved), "Steel is shredded once")
		else:
			var held := line.held
			game.use_station(game.get_node("Crawler/Burner"))
			check(held == id and not line.hands_full() and not game.town.pick_up(parts[id]), "Plates are discarded once")
	check(ware.all(func(id: String) -> bool: return line.loaded_part(line.catalog[line.catalog[id].rests_on].object_id).is_empty()),
		"With the things gone the kitchen can be taken apart")
	var copy := PlotLayout.new()
	var rows: Dictionary = game.plot.floor_devices
	check(rows.values().filter(func(row: Dictionary) -> bool: return row.has("ware")).size() == 5, "The layout remembers what stands where")
	var data := {"version": PlotLayout.VERSION, "items": [], "storage": {},
		"floor_devices": {"device_1": {"key": "sofa", "x": 0, "z": -700, "turn": 0, "ware": "kettle"}}}
	check(not copy._decode(data), "A sofa carries no kettle")
