extends "res://tests/play_fixture.gd"

# The bench in the yard: open on every side, and everything on it can be taken apart.
const Bench := preload("res://scripts/factory/service_bench.gd")
const SMALL := ["washer", "dryer", "dishwasher", "oven", "countertop_oven", "microwave", "dining_table", "chair", "low_table", "armchair", "sink", "television", "water_heater", "boiler", "air_conditioner", "chest_freezer", "desk", "bedside_table", "tv_cabinet", "chest_of_drawers", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "garden_table", "garden_chair", "grill", "porch_bench", "shoe_rack", "toy_box"]
var bench: Bench

func run() -> void:
	check(appliances().save(slot).is_empty(), "Stage the objects")
	await restore()
	bench = game.town.get_node("ServiceBench")
	await _walk_around()
	await _stays_clear()
	for key: String in SMALL:
		await _take_apart(key)
	await _loose_part()
	finish()

func _walk_around() -> void:
	var half := Vector2(Bench.SIZE.x, Bench.SIZE.z) * 0.5 + Vector2.ONE * 0.6
	var middle := Vector2(Bench.PLACE.x, Bench.PLACE.z)
	player.global_position = Vector3(middle.x - half.x, 0.01, middle.y - half.y)
	var around := true
	for corner: Vector2 in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		around = await _walk(middle + half * corner) and around
	check(around, "Walk all the way around the bench")

func _walk(goal: Vector2) -> bool:
	for i in 200:
		var delta := goal - Vector2(player.position.x, player.position.z)
		if delta.length() < 0.09:
			return true
		player.rotation.y = atan2(-delta.x, -delta.y)
		player.step(Vector3.FORWARD, 4.4, STEP)
		await physics_frame
	return false

func _stays_clear() -> void:
	var layout := PlotLayout.new()
	var blocked := true
	for x: int in [-44, -58, -30]:
		for z: int in [-875, -862, -889]:
			blocked = blocked and not layout.floor_problem({"key": "microwave", "x": x, "z": z, "turn": 0}).is_empty()
	check(blocked, "Nothing can be placed on the bench or in the way around it")

func _set_on_bench() -> bool:
	player.global_position = Bench.PLACE + Vector3(0, 0.01, -1.5)
	await physics_frame
	await physics_frame
	look(Bench.PLACE + Vector3.UP * Bench.SIZE.y)
	press_e()
	await physics_frame
	await physics_frame
	return not line.hands_full()

func _take_apart(key: String) -> void:
	var id := device_id(key)
	var ids := parts.keys().filter(func(part: String) -> bool: return part.begins_with(id + "/"))
	check(game.town.pick_up_device(parts[ids[0]]), "Carry the %s" % key)
	if key in ["dining_table", "low_table", "desk", "garden_table", "porch_bench"]:
		select_key(KEY_T)
	check(await _set_on_bench(), "Set the %s on the bench" % key)
	var lowest := INF
	for part_id: String in ids:
		var spec: Dictionary = parts[part_id].data
		lowest = minf(lowest, (Transform3D(spec.basis, spec.center) * AABB(-spec.size * 0.5, spec.size)).position.y)
	check(absf(lowest - Bench.SIZE.y) < 0.03, "The %s stands on the bench top" % key)
	var missed: Array[String] = []
	for part_id: String in ids:
		var part: ScrapComponent = parts[part_id]
		for i in part.bolts.size():
			if sight(part_id, i):
				turn_bolt(10)
			else:
				missed.append("%s %d" % [part.data.key, i + 1])
				game.town.turn(part, i, 10)
		if not game.town.pick_up(part):
			missed.append("take " + part.data.key)
		elif not game.town.drop_at(Vector3(-20 + line.dropped.size() % 20 * 2, 0.4, -58 - line.dropped.size() / 20 * 2)):
			missed.append("drop " + part.data.key)
		await physics_frame
	check(missed.is_empty(), "Take the %s apart on the bench, standing: missed %s" % [key, missed])

func _loose_part() -> void:
	var lid: ScrapComponent = parts[device_id("fridge") + "/top"]
	check(strip(lid.id) and await _set_on_bench(), "Set a loose part on the bench")
	check(lid.freeze and absf(lid.global_position.y - Bench.SIZE.y - 0.016) < 0.01, "It lies flat on top")
	check(game.town.pick_up(lid) and game.town.drop_at(Vector3(20, 0.4, -58)), "Take it off again")
