extends "res://tests/play_fixture.gd"

# The workshop's worktable: hung on its hooks, carried and set down like the ladder, worked at from
# all four sides, never taken with anything on it.
const Stand := preload("res://scripts/worktable/worktable_stand.gd")
const Art := preload("res://scripts/worktable/worktable_art.gd")
const Spot := preload("res://scripts/worktable/worktable_spot.gd")
const Platform := preload("res://scripts/sites/platform.gd")
const SMALL := ["washer", "dryer", "dishwasher", "oven", "countertop_oven", "microwave", "dining_table", "chair", "low_table", "armchair", "sink", "television", "water_heater", "boiler", "air_conditioner", "chest_freezer", "home_battery", "air_compressor", "distribution_cabinet", "desk", "bedside_table", "tv_cabinet", "chest_of_drawers", "bookshelf", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "garden_table", "garden_chair", "grill", "porch_bench", "shoe_rack", "toy_box"]
const SIDES := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
const MIDDLE := Vector3(-8, 0, -55) # Open yard, where the table stands for the work.
var table: Worktable
var middle := MIDDLE
var said: Array[String] = []

func run() -> void:
	check(appliances().save(slot).is_empty(), "Stage the objects")
	await _load()
	await _hung()
	await _controls()
	await _height_settings()
	await _one_at_a_time()
	await _walk_around()
	await _four_sides()
	await _loaded()
	await _loose_part()
	for key: String in SMALL:
		await _take_apart(key)
	await _places()
	await _floor_gone()
	finish()

func _load() -> void:
	await restore()
	table = game.town.worktable
	said.clear()
	tool.notice.connect(func(text: String) -> void: said.append(text))
	game.town.notice.connect(func(text: String) -> void: said.append(text))

func _before_hooks() -> Vector3:
	return Vector3(table.home.origin.x, 0.01, table.home.origin.z + 1.4)

# Take it if need be, stand at `from`, aim at `aim` and press E.
func _set_table(aim: Vector3, from: Vector3) -> bool:
	if not table.carried and not table.take():
		return false
	player.global_position = from
	await physics_frame
	await physics_frame
	look(aim)
	press_e()
	await physics_frame
	await physics_frame
	return not table.carried

func _to_middle() -> bool:
	return await _set_table(middle, middle + Vector3(0, 0.01, 1.7))

# E on the set table from one of its sides, at its rim.
func _aim_table(side := Vector3(0, 0, 1)) -> void:
	player.global_position = table.global_position + side * 1.5 + Vector3.UP * 0.01
	look(table.global_position + Vector3(side.x * 0.6, table.height() - 0.02, side.z * 0.42))

# The front leg stays visible even when the load hides the rim from eye level.
func _aim_table_leg() -> void:
	player.global_position = table.to_global(Vector3(Art.LEG_X, 0.01, 1.5))
	look(table.to_global(Vector3(Art.LEG_X, 0.19, Art.LEG_Z)))

func _hung() -> void:
	var hooks: Node3D = game.town.crawler.get_node("WorktableStand")
	var ladder: Ladder = game.town.ladder
	check(table.at_home() and table.get_parent() == hooks and ladder.at_home()
		and game.find_children("Worktable", "", true, false).size() == 1, "One worktable, hung up, beside the ladder")
	var rollers: Node3D = game.town.scrapper.button
	var along: float = game.town.crawler.to_local(table.global_position).z
	check(along + Art.SIZE.x * 0.5 < game.town.crawler.to_local(rollers.global_position).z - 0.1
		and along - Art.SIZE.x * 0.5 > game.town.crawler.to_local(ladder.global_position).z + 0.35,
		"It hangs between the ladder and the ROLLERS button: %.2f" % along)
	check(game.town.scrapper.blocker().is_empty(), "The rollers' way down is free")
	player.global_position = rollers.to_global(Vector3(0, 0, -1.2)) * Vector3(1, 0, 1) + Vector3.UP * 0.01
	look(rollers.global_position)
	check(tool.target == rollers, "The button is aimed at")
	var outer: float = game.town.crawler.to_local(table.global_position).x - Art.THICK
	check(outer > -3.64 and table.global_position.y > 1.1, "Clear of the tracks")
	var was := table.global_position
	game.town.crawler.position.x += 1.0
	check(table.global_position.is_equal_approx(was + Vector3.RIGHT) and table.home.origin.is_equal_approx(table.global_position),
		"It goes where the workshop goes")
	game.town.crawler.position.x -= 1.0
	await physics_frame

func _controls() -> void:
	var hooks: Node3D = game.town.crawler.get_node("WorktableStand")
	var sign := hooks.to_global(Vector3(0.2, Stand.SIGN, 0.03))
	player.global_position = _before_hooks()
	look(table.home.origin + Vector3.UP * 0.5)
	check(tool.target == table, "Aim at the hung table: %s" % [tool.target])
	press_e()
	check(table.carried and line.held_gear == "worktable" and line.hands_full(), "E takes it from the hooks")
	check(game.hud.contract_prompt().contains("iron") or game.hud.contract_prompt() == "Put the worktable down first",
		"The contract card names it")
	check(not game.town.use_machine("Recycler") and not game.town.use_machine("Compactor"), "No machine takes it")
	var target: String = parts.keys().filter(func(id: String) -> bool: return not line.catalog[id].requires)[0]
	check(line.blocker(target) == "Set the worktable down first", "Nothing is taken apart with it in hand")
	check(not game.town.ladder.take() and not game.town.pick_up_device(parts[device_id("microwave") + "/shell"]),
		"One thing in the hands at a time")
	player.global_position = middle + Vector3(0, 0.01, 1.7)
	await physics_frame
	look(middle)
	check(table.spot.problem.is_empty() and table._ghost.visible and table._fill.albedo_color.g > table._fill.albedo_color.r,
		"A green preview shows where it will stand: %s" % [table.spot])
	var facing: Vector3 = table.spot.pose.basis.z
	select_key(KEY_R)
	check(absf(table.spot.pose.basis.z.dot(facing)) < 0.01, "R turns it")
	for i in 3:
		select_key(KEY_R)
	said.clear()
	select_key(KEY_T)
	check(said.has("This one stays upright"), "T answers as with the ladder: %s" % [said])
	player.global_position = middle + Vector3(0, 0.01, 0.1)
	await physics_frame
	look(middle + Vector3(0, 0, -0.1))
	check(table.spot.problem == "Step out of the way first" and table._fill.albedo_color.r > table._fill.albedo_color.g,
		"Not over the player, and the preview turns red: %s" % [table.spot])
	said.clear()
	check(not tool.drop() and table.carried and said == ["Step out of the way first"], "G says why: %s" % [said])
	check(await _to_middle() and not table.folded and table.get_parent() == game.town and line.held_gear.is_empty(),
		"E sets it down on its legs: %s" % [said])
	check(table.global_position.distance_to(middle) < 0.05, "Where it was aimed: %s" % table.global_position)
	for side: Vector3 in SIDES:
		_aim_table(side)
		check(tool.target == table, "Aim at it from %s: %s" % [side, tool.target])
	press_e()
	check(table.carried, "E on the empty table takes it again")
	check(tool.drop() and not table.folded, "G sets it down too")
	await physics_frame
	player.global_position = _before_hooks()
	look(sign)
	check(tool.target == hooks, "Aim at its hooks: %s" % [tool.target])
	press_e()
	check(table.at_home(), "E at the hooks brings it back from anywhere")
	await physics_frame
	look(table.home.origin + Vector3.UP * 0.5)
	press_e()
	check(table.carried, "Take it")
	look(sign)
	press_e()
	check(table.at_home() and table.get_parent() == hooks and line.held_gear.is_empty(), "And hang it back")

func _one_at_a_time() -> void:
	var ladder: Ladder = game.town.ladder
	check(await _to_middle(), "Stand the table")
	check(ladder.take(), "Take the ladder")
	_aim_table()
	check(ladder.spot.problem == "Set it on the ground or on a floor", "The ladder does not stand on the table")
	said.clear()
	press_e()
	check(ladder.carried and not table.carried and not table.take() and said == ["Set it on the ground or on a floor"],
		"With the ladder in hand the table stays: %s" % [said])
	check(line.blocker(parts.keys()[0]) == "Set the ladder down first", "The ladder keeps its own name")
	check(place_ladder(Vector3(-14, 0.01, -55), Vector3(-14, 0, -57)) and mount_ladder(), "Up the ladder")
	said.clear()
	check(not table.take() and said == [ScrapTown.TOO_BIG], "The table is not taken on a ladder: %s" % [said])
	put_ladder_back()

func _height_settings() -> void:
	check(await _to_middle(), "Set the worktable down to adjust it")
	var feet := table.global_position
	check(is_equal_approx(table.top().end.y - feet.y, 0.60), "The default tabletop is 60 cm high")
	for height: float in [0.90, 1.20]:
		_aim_table()
		check(tool.target == table, "Aim at the table before pressing H")
		select_key(KEY_H)
		await physics_frame
		await physics_frame
		var ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 2.0, feet, 2)
		var hit := table.get_world_3d().direct_space_state.intersect_ray(ray)
		check(hit.get("collider") == table and is_equal_approx(hit.get("position", feet).y - feet.y, height)
			and is_equal_approx(table.top().end.y - feet.y, height)
			and table.global_position.is_equal_approx(feet), "At %.2f m the collider and usable top agree and the feet stay put" % height)
	# The chosen height follows the gear, but its folded size still fits the hooks.
	table.go_home()
	check(table.at_home() and is_equal_approx(table.height(), 1.20), "It folds and remembers its height")
	check(await _to_middle() and is_equal_approx(table.height(), 1.20), "It opens at the chosen height")
	player.global_position = feet + Vector3.UP * 1.205
	await physics_frame
	said.clear()
	table.cycle_height()
	check(is_equal_approx(table.height(), 1.20) and said == ["Step off the worktable first"],
		"The table stays up while the player stands on it")
	_aim_table()
	await physics_frame
	await physics_frame
	_aim_table()
	said.clear()
	select_key(KEY_H)
	await physics_frame
	await physics_frame
	check(is_equal_approx(table.height(), 0.60), "H cycles back to 60 cm: %s (%s)" % [str(said), tool.target])
	var radio: WorkshopRadio = game.town.radio
	check(radio.take() and await _set_on_table() and game.town.shelf_loads.get(radio.title) == Worktable.ID,
		"The radio stands on the table")
	var radio_at := radio.global_position
	_aim_table()
	said.clear()
	select_key(KEY_H)
	check(is_equal_approx(table.height(), 0.60) and radio.global_position.is_equal_approx(radio_at)
		and said == ["Clear the worktable first"], "The table stays put under the radio")
	radio.go_home()
	await physics_frame

func _walk_around() -> void:
	var center := Vector2(middle.x, middle.z)
	var half := Vector2(Art.SIZE.x, Art.SIZE.z) * 0.5 + Vector2.ONE * 0.6
	player.global_position = Vector3(middle.x - half.x, 0.01, middle.z - half.y)
	var around := true
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, -1),
			Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		if not await walk_to(center + corner * half):
			around = false
			print("stuck before ", center + corner * half, " at ", player.global_position)
	check(around, "Walk all the way round it, both ways: %s" % player.global_position)

func _box(ids: Array) -> AABB:
	var box := AABB()
	for part_id: String in ids:
		var spec: Dictionary = parts[part_id].data
		if line.detached(part_id):
			continue
		var one := Transform3D(spec.basis, spec.center) * AABB(-spec.size * 0.5, spec.size)
		box = one if box.size == Vector3.ZERO else box.merge(one)
	return box

func _object(key: String) -> Array:
	var id := device_id(key)
	return parts.keys().filter(func(part: String) -> bool: return part.begins_with(id + "/"))

# E with something in the hands, aimed at the top from one side.
func _set_on_table(side := Vector3(0, 0, 1), height := 0.0) -> bool:
	player.global_position = middle + side * 1.6 + Vector3.UP * 0.01
	await physics_frame
	await physics_frame
	look(middle + Vector3.UP * (table.height() + height))
	press_e()
	await physics_frame
	await physics_frame
	return not line.hands_full()

func _lift(key: String) -> bool:
	return game.town.pick_up_device(parts[_object(key)[0]])

func _down(spot: Vector3) -> bool:
	player.global_position = spot + Vector3(0, 0.01, 1.8)
	await physics_frame
	look(spot)
	return tool.drop()

func _four_sides() -> void:
	var lid: ScrapComponent = parts[device_id("fridge") + "/top"]
	check(strip(lid.id), "Take the fridge lid")
	for side: Vector3 in SIDES:
		check(await _set_on_table(side), "A part is set on it from %s" % side)
		check(game.town.pick_up(lid), "And taken off")
	check(game.town.drop_at(Vector3(20, 0.4, -46)), "Put the lid away")
	for side: Vector3 in SIDES:
		check(_lift("microwave") and await _set_on_table(side), "An object is set on it from %s" % side)
		var box := _box(_object("microwave"))
		check(absf(box.position.y - Art.SIZE.y) < 0.03, "It stands on the top: %.3f" % box.position.y)
	check(_lift("microwave") and await _down(Vector3(-13, 0, -55)), "Back on the ground")

func _refused(what: String) -> void:
	var hooks: Node3D = game.town.crawler.get_node("WorktableStand")
	said.clear()
	_aim_table(Vector3(1, 0, 0))
	if tool.target == table:
		press_e()
		check(not table.carried and said == ["Clear the worktable first"], "Not taken with %s: %s" % [what, said])
	else:
		check(not table.take() and said == ["Clear the worktable first"], "Not taken with %s: %s" % [what, said])
	said.clear()
	player.global_position = _before_hooks()
	look(hooks.to_global(Vector3(0.2, Stand.SIGN, 0.03)))
	press_e()
	check(not table.at_home() and not table.folded and said == ["Clear the worktable first"],
		"Nor fetched by its hooks with %s: %s" % [what, said])

func _loaded() -> void:
	check(_lift("washer") and await _set_on_table(), "A washer on it")
	_refused("a washer on it")
	var washer: ScrapComponent = parts[device_id("washer") + "/top"]
	var stacked := Vector3(middle.x, _box(_object("washer")).end.y + 0.001, middle.z)
	check(_lift("microwave") and game.town.drop_at(stacked, washer.id), "A microwave on the washer")
	await physics_frame
	var both := table.load_on_top()
	check(both.size() > 10 and both.all(func(part: ScrapComponent) -> bool:
			return part.data.object_id in [device_id("washer"), device_id("microwave")]), "Both count as its load")
	var before := _box(_object("microwave"))
	var washer_before := _box(_object("washer"))
	var microwave_id := device_id("microwave")
	var microwave_y: float = line.device_positions[microwave_id][1]
	var ceiling := Geo.solid(game, Vector3(0.35, 0.06, 0.35), Vector3(middle.x, before.end.y + 0.43, middle.z))
	await physics_frame
	_aim_table_leg()
	check(tool.target == table, "Aim at the leg below the stack: %s" % [tool.target])
	said.clear()
	select_key(KEY_H)
	await physics_frame
	await physics_frame
	check(is_equal_approx(table.height(), 0.90) and is_equal_approx(_box(_object("microwave")).position.y, before.position.y + 0.30)
		and is_equal_approx(_box(_object("washer")).position.y, washer_before.position.y + 0.30)
		and is_equal_approx(float(line.device_positions[microwave_id][1]), microwave_y + 0.30)
		and table.load_on_top().size() == both.size(), "At 90 cm the whole stack moves and stays supported: %s" % [said])
	_aim_table_leg()
	said.clear()
	select_key(KEY_H)
	check(is_equal_approx(table.height(), 0.90) and said == ["Something is in the way"],
		"At the next height the top load would hit the ceiling: %s (%s)" % [str(said), tool.target])
	var reverse := InputEventKey.new()
	reverse.physical_keycode = KEY_H
	reverse.shift_pressed = true
	reverse.pressed = true
	player.handle_control(reverse)
	await physics_frame
	await physics_frame
	check(is_equal_approx(table.height(), 0.60) and _box(_object("microwave")).is_equal_approx(before)
		and _box(_object("washer")).is_equal_approx(washer_before)
		and is_equal_approx(float(line.device_positions[microwave_id][1]), microwave_y),
		"Shift+H lowers the stack even while the next height is blocked and updates the stored position")
	ceiling.free()
	check(_lift("microwave") and await _down(Vector3(-13, 0, -55)), "Microwave away")
	check(_lift("washer") and await _down(Vector3(-16, 0, -55)), "Washer away")
	check(table.load_on_top().is_empty(), "Cleared")
	var lid: ScrapComponent = parts[device_id("fridge") + "/top"]
	check(game.town.pick_up(lid) and await _set_on_table(), "A loose part on it")
	_refused("a part on it")
	check(game.town.pick_up(lid) and game.town.drop_at(Vector3(20, 0.4, -46)), "Part away")
	# Deeper than the top once turned across it, so it rests on it only partly.
	check(_lift("dining_table"), "Carry the dining table")
	select_key(KEY_R)
	check(await _set_on_table(), "Across the worktable")
	var box := _box(_object("dining_table"))
	check(box.size.z > Art.SIZE.z, "It hangs out over the sides: %s" % box)
	_refused("an object partly on it")
	check(_lift("dining_table"), "Lift the dining table")
	for i in 3:
		select_key(KEY_R)
	check(await _down(Vector3(-2, 0, -55)) and table.load_on_top().is_empty(),
		"Back on the ground: %s %s %s %d" % [line.held_device, tool.shelf_hint, said.slice(-2), table.load_on_top().size()])
	# On top of it oneself.
	player.global_position = middle + Vector3(0, Art.SIZE.y + 0.005, 0)
	await physics_frame
	said.clear()
	check(not table.take() and said == ["Step off the worktable first"], "Not taken from underfoot: %s" % [said])

func _loose_part() -> void:
	var lid: ScrapComponent = parts[device_id("fridge") + "/top"]
	check(game.town.pick_up(lid) and await _set_on_table(), "Set a loose part on the worktable")
	check(lid.freeze and absf(lid.global_position.y - Art.SIZE.y - 0.016) < 0.01, "It lies flat on top")
	var before := lid.global_position
	for height: float in [0.90, 1.20, 0.60]:
		_aim_table_leg()
		said.clear()
		select_key(KEY_H)
		await physics_frame
		await physics_frame
		check(is_equal_approx(table.height(), height) and is_equal_approx(lid.global_position.y, before.y + height - Art.SIZE.y)
			and is_equal_approx(float(line.dropped[lid.id][1]), lid.global_position.y),
			"The loose part and its stored position follow the tabletop to %.2f m: %s (%s)" % [height, str(said), tool.target])
	check(game.town.pick_up(lid) and game.town.drop_at(Vector3(20, 0.4, -46)), "Take it off again")

func _take_apart(key: String) -> void:
	var id := device_id(key)
	var ids := _object(key)
	check(game.town.pick_up_device(parts[ids[0]]), "Carry the %s" % key)
	if key in ["dining_table", "low_table", "desk", "garden_table", "porch_bench"]:
		select_key(KEY_T)
	check(await _set_on_table(), "Set the %s on the worktable" % key)
	var lowest := INF
	for part_id: String in ids:
		var spec: Dictionary = parts[part_id].data
		lowest = minf(lowest, (Transform3D(spec.basis, spec.center) * AABB(-spec.size * 0.5, spec.size)).position.y)
	check(absf(lowest - Art.SIZE.y) < 0.03, "The %s stands on the top" % key)
	var missed: Array[String] = []
	for part_id: String in ids:
		var part: ScrapComponent = parts[part_id]
		for i in part.bolts.size():
			if line.progress(part_id, i) == 1.0:
				continue
			if sight(part_id, i):
				turn_bolt(10)
			else:
				missed.append("%s %d" % [part.data.key, i + 1])
				game.town.turn(part, i, 10)
		if not game.town.pick_up(part):
			missed.append("take " + part.data.key)
		elif not game.town.drop_at(Vector3(-30 + line.dropped.size() % 20 * 1.6, 0.4, -36 - line.dropped.size() / 20 * 1.6)):
			missed.append("drop " + part.data.key)
		await physics_frame
	check(missed.is_empty(), "Take the %s apart on the worktable, standing: missed %s" % [key, missed])
	check(table.load_on_top().is_empty(), "Nothing of the %s is left on it" % key)

# Where it may and may not stand, around the house and in the workshop.
func _places() -> void:
	var layout := PlotLayout.new()
	layout.build_street()
	var house: Dictionary = layout.items.filter(func(item: Dictionary) -> bool: return item.key == "frame")[0]
	var floor_at: Transform3D = layout.pose_of(house)
	layout.floor_devices.clear()
	layout.save(slot)
	await _load()
	for key: String in ["road", "driveway"]:
		var item: Dictionary = game.plot.items.filter(func(entry: Dictionary) -> bool: return entry.key == key)[0]
		var area: Rect2i = game.plot.bounds(item)
		var at: Vector2 = game.plot.corner() + Rect2(area).get_center() * PlotLayout.CELL
		var spot := Vector3(at.x, game.plot.Platform.height_at(game.plot, Vector3(at.x, 0, at.y)), at.y)
		check(await _set_table(spot, spot + Vector3(0, 0.05, 1.7)), "On the %s: %s" % [key, said.slice(-1)])
	var rooms := 0
	for x: float in [-4.0, -2.5, -1.0, 1.0, 2.5, 4.0]:
		var point := floor_at * Vector3(x, 0.0, 1.5)
		if Spot.problem(table, Transform3D(floor_at.basis, point)).is_empty():
			rooms += 1
			if rooms == 1:
				var stood := false
				for side: Vector3 in SIDES:
					stood = stood or await _set_table(point, point + floor_at.basis * side * 1.7 + Vector3.UP * 0.01)
				check(stood and table.global_position.y > -0.1, "Inside the house: %s" % [said.slice(-1)])
	check(rooms > 0, "There is room for it indoors: %d" % rooms)
	var crawler: Node3D = game.town.crawler
	check(await _set_table(crawler.to_global(Vector3(0, 0, 4.0)), crawler.to_global(Vector3(0, 0.02, 2.2))),
		"In the workshop: %s" % [said.slice(-1)])
	check(absf(crawler.to_local(table.global_position).y) < 0.02, "On the workshop's floor")
	# Refused places.
	table.take()
	var pose := func(point: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, point)
	await physics_frame
	check(not Spot.problem(table, pose.call(crawler.to_global(Vector3(0, -0.4, -1.8)))).is_empty(), "Not on the ramp")
	check(not Spot.supported(table, pose.call(crawler.to_global(Vector3(0, 3.49, 6)))), "Not on the workshop's roof")
	var sheet: ScrapComponent = parts.values().filter(func(part: ScrapComponent) -> bool: return "_gable_sheet_" in part.id)[0]
	var on_slope := sheet.global_position
	check(not Spot.supported(table, pose.call(on_slope)), "Not on a sloping roof")
	var flights: Array = Platform.step_boxes(floor_at, house.size, house.fittings)
	var flight: AABB = flights[0]
	check(not Spot.supported(table, pose.call(flight.get_center())), "Not across the porch steps")
	var wall := floor_at * Vector3(0, 0, float(house.size.y) * BuildingBlueprint.SPACING * 0.5)
	check(Spot.problem(table, pose.call(Vector3(wall.x, floor_at.origin.y, wall.z))) != "", "Not through a wall")
	table.go_home()

# Stood on the porch with an object on it, then the boards go: both come down together.
func _floor_gone() -> void:
	var layout := PlotLayout.new()
	layout.build_street()
	layout.floor_devices = {"device_1": {"key": "microwave", "x": -200, "z": -600, "turn": 0}}
	layout.save(slot)
	await _load()
	var decks := parts.values().filter(func(part: ScrapComponent) -> bool: return part.is_deck())
	var microwave := parts.keys().filter(func(id: String) -> bool: return id.begins_with("device_1/"))
	var placed := false
	table.take()
	for deck: ScrapComponent in decks:
		for step in 9:
			var point := deck.global_position + Vector3((step - 4) * 0.4, deck.data.size.y * 0.5, 0)
			point.y = deck.global_position.y + deck.data.size.z * 0.5
			var pose := Transform3D(Basis.IDENTITY, point)
			if Spot.problem(table, pose).is_empty():
				table.stand(false, pose)
				placed = true
				break
		if placed:
			break
	check(placed, "It stands on the porch boards")
	if not placed:
		return
	await physics_frame
	await physics_frame
	check(game.town.pick_up_device(parts[microwave[0]]), "Carry the microwave")
	player.global_position = table.global_position + Vector3(0, 0.01, 1.4)
	await physics_frame
	await physics_frame
	look(table.global_position + Vector3.UP * Art.SIZE.y)
	press_e()
	await physics_frame
	check(not line.hands_full(), "Onto the table on the porch: %s" % tool.shelf_hint)
	var was := table.global_position
	var high := _box(microwave).position.y
	var owned := parts.size()
	var iron := state.refined.metal
	player.global_position = was + Vector3(3, 0.5, 3)
	for deck: ScrapComponent in decks:
		deck.collision_layer = 0
	for i in 40:
		await physics_frame
	var fall := was.y - table.global_position.y
	check(fall > 0.03 and not table.folded, "The boards gone, it comes to rest on the base below: %.2f" % fall)
	check(absf(high - _box(microwave).position.y - fall) < 0.01
		and absf(_box(microwave).position.y - table.global_position.y - Art.SIZE.y) < 0.03,
		"The microwave came with it and stands on it")
	check(line.device_positions.device_1[1] < high and parts.size() == owned and state.refined.metal == iron
		and table.load_on_top().size() == microwave.size(), "Still one microwave, kept where it now is")
	check(said.count("The worktable came down") == 1, "It says so once: %s" % [said])

	# A longer way down, with something stacked: a floor a metre up that then goes.
	var slab := Geo.solid(game, Vector3(3, 0.1, 3), Vector3(-8, 0.95, -55))
	table.take()
	table.stand(false, Transform3D(Basis.IDENTITY, Vector3(-8, 1.0, -55)))
	await physics_frame
	check(game.town.pick_up_device(parts[microwave[0]]) and game.town.drop_at(Vector3(-8, 1.001 + Art.SIZE.y, -55), Worktable.ID),
		"A microwave on it up there")
	await physics_frame
	high = _box(microwave).position.y
	slab.free()
	for i in 40:
		await physics_frame
	check(absf(table.global_position.y) < 0.01 and absf(high - _box(microwave).position.y - 1.0) < 0.01
		and table.load_on_top().size() == microwave.size(), "Table and microwave come down a metre together: %s" % table.global_position)
	said.clear()
	check(not table.take() and said == ["Clear the worktable first"], "And it still holds it: %s" % [said])
