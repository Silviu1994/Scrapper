extends "res://tests/play_fixture.gd"

# Mechanic view in the Family house, with a loaded kitchen unit out in the yard.
const Look := preload("res://scripts/player/mechanic_view.gd").Look
const UNIT := "device_1"

var view: Node3D
var at: Transform3D

func run() -> void:
	var layout := PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(4, 7), "turn": 2, "size": layout.recipes.family_house.size})
	layout.floor_devices.clear()
	var unit := {"key": "kitchen_base", "x": -60, "z": -790, "turn": 2, "ware": "kettle"}
	check(layout.floor_problem(unit).is_empty(), "The unit has room in the yard")
	layout.floor_devices[UNIT] = unit
	layout.save(slot)
	await restore()
	view = tool.mechanic
	at = game.plot.pose(0)
	await _auto()
	await _toggle()
	await _each_tool()
	await _reach_of_it()
	await _behind_a_panel()
	await _high()
	await _blocked_part()
	await _load_on_top()
	finish()

func _spot(x: float, z: float) -> Vector3:
	var point := at * Vector3(x, 0, z)
	point.y = game.plot.Platform.height_at(game.plot, point) + 0.01
	return point

# Stand somewhere and let the view catch up.
func _stand(point: Vector3, facing: Vector3) -> void:
	player.global_position = point
	await physics_frame
	await physics_frame
	look(facing)
	view.refresh()

func _indoors() -> void:
	await _stand(_spot(-1.4, -1.2), at * Vector3(1, 1.4, -6))

func _head(key: Array) -> Node3D:
	return parts[key[0]].bolts[key[1]]

func _tint_of(key: Array) -> StandardMaterial3D:
	if key.is_empty() or not parts.has(key[0]):
		return null
	for mesh: GeometryInstance3D in _head(key).find_children("*", "GeometryInstance3D", true, false):
		var finish := mesh.material_override as StandardMaterial3D
		if finish and finish.emission_enabled:
			return finish
	return null

# Every mark says what the game itself would say, and is within one room.
func _honest(label: String) -> void:
	var wrong: Array = []
	for key: Array in view.marked:
		var part: ScrapComponent = parts[key[0]]
		var held: String = line.blocker(key[0], key[1], tool.mode) + game.town.access_blocker(key[0])
		var high_up := Reach.problem(player, _head(key).global_position, part)
		var ok := false
		match view.marked[key]:
			Look.BRIGHT: ok = held.is_empty() and high_up.is_empty()
			Look.DIM: ok = not held.is_empty()
			Look.HIGH: ok = held.is_empty() and not high_up.is_empty()
		if (not ok or _tint_of(key) == null or line.connection(key[0], key[1]) not in _takes(tool.active_tool)
				or line.progress(key[0], key[1]) >= 1.0
				or player.eyes.global_position.distance_to(_head(key).global_position) > 6.0):
			wrong.append([key, view.marked[key], held, high_up])
	check(wrong.is_empty(), "%s: all %d marks agree with the game: %s" % [label, view.marked.size(), wrong.slice(0, 3)])

func _takes(name: String) -> Array:
	return Connections.ACCEPTS.keys().filter(func(joint: String) -> bool: return name in Connections.ACCEPTS[joint])

func _find(look_wanted: int, suits := func(_key: Array) -> bool: return true) -> Array:
	for key: Array in view.marked:
		if view.marked[key] == look_wanted and suits.call(key):
			return key
	return []

# Auto holds the cutter when no fastener is aimed at. The view must not go dark with it.
func _auto() -> void:
	var reach := tool.reach
	# Too short to meet anything, so nothing is aimed at.
	tool.reach = 0.01
	await _indoors()
	tool.scan(0)
	view.toggle()
	check(tool.mode == "auto" and not tool.on_connection and tool.active_tool == "powered"
			and _all_take("screwdriver"), "Auto, nothing aimed at yet: the screws are lit, %d" % view.marked.size())
	var key: Array = []
	tool.reach = reach
	for spot: Array in [[_spot(3, 9), at * Vector3(1, 1, 4)], [_spot(-5, -9), at * Vector3(-5, 0.6, -6)],
			[_spot(-1.4, -1.2), at * Vector3(1, 1.4, -6)], [_spot(2, 2), at * Vector3(2, 0, -2)]]:
		tool.select_mode("wrench")
		await _stand(spot[0], spot[1])
		key = _find(Look.BRIGHT)
		if not key.is_empty():
			break
	tool.select_mode("auto")
	check(not key.is_empty() and sight(key[0], key[1]), "Aim at a bolt in Auto")
	var picked := tool.active_tool
	tool.reach = 0.01
	tool.scan(0)
	view.refresh()
	check(picked == "wrench" and tool.active_tool == "powered" and _all_take(picked),
			"Auto, after a bolt: the bolts stay lit, %d, and the hand is as before" % view.marked.size())
	view.toggle()
	tool.reach = reach

func _all_take(name: String) -> bool:
	return not view.marked.is_empty() and view.marked.keys().all(
			func(mark: Array) -> bool: return line.connection(mark[0], mark[1]) in _takes(name))

func _toggle() -> void:
	await _indoors()
	check(not view.on and view.marked.is_empty() and not view.visible, "Off at the start, nothing is lit")
	select_key(KEY_1)
	tool.scan(0)
	var original := {}
	for part: ScrapComponent in parts.values():
		for head: Node3D in part.bolts:
			if head.global_position.distance_to(player.eyes.global_position) > 6.0:
				continue
			for mesh: GeometryInstance3D in head.find_children("*", "GeometryInstance3D", true, false):
				original[mesh] = mesh.material_override
	select_key(KEY_V)
	check(view.on and view.visible and not view.marked.is_empty(), "V lights the screws: %d" % view.marked.size())
	var shared_finishes := {}
	var painted: Array[GeometryInstance3D] = []
	var wrong: Array = []
	for key: Array in view.marked:
		var tint := _tint_of(key)
		var changed := 0
		var unchanged := 0
		for mesh: GeometryInstance3D in _head(key).find_children("*", "GeometryInstance3D", true, false):
			if mesh.material_override != original[mesh]:
				changed += 1
				painted.append(mesh)
			else:
				unchanged += 1
		var state: int = view.marked[key]
		if not shared_finishes.has(state):
			shared_finishes[state] = tint
		if changed == 0 or unchanged == 0 or tint == null or tint != shared_finishes[state]:
			wrong.append(key)
	check(wrong.is_empty(), "Screw faces use shared tint and keep their crosses: %s" % [wrong.slice(0, 3)])
	view.refresh()
	check(painted.all(func(mesh: GeometryInstance3D) -> bool: return mesh.material_override != original[mesh]),
			"Refreshing keeps the tint")
	select_key(KEY_V)
	check(not view.on and not view.visible and view.marked.is_empty()
			and painted.all(func(mesh: GeometryInstance3D) -> bool: return mesh.material_override == original[mesh]),
			"V again restores the exact original overrides")
	select_key(KEY_V)
	check(view.get_child_count() == 0, "Tint uses the heads already in the scene")
	select_key(KEY_5)
	tool.scan(0)
	check(painted.all(func(mesh: GeometryInstance3D) -> bool: return mesh.material_override == original[mesh]),
			"Changing tools restores the screw faces")
	select_key(KEY_1)
	tool.scan(0)
	var began := Time.get_ticks_usec()
	for i in 10:
		view.refresh()
	print("One look in the living room takes %.1f ms for %d marks" % [(Time.get_ticks_usec() - began) / 10000.0, view.marked.size()])

func _each_tool() -> void:
	var seen := {}
	var spots := [[_spot(-1.4, -1.2), at * Vector3(1, 1.4, -6)], [_spot(-5, -9), at * Vector3(-5, 0.6, -6)],
			[_spot(3, 9), at * Vector3(1, 1, 4)], [_spot(2, 2), at * Vector3(2, 0, -2)]]
	for mode: String in ["wrench", "powered", "screwdriver", "plasma"]:
		seen[mode] = 0
		for spot: Array in spots:
			await _stand(spot[0], spot[1])
			tool.select_mode(mode)
			# At once, with the next look of the tool.
			tool.scan(0)
			_honest(mode)
			seen[mode] += view.marked.size()
	check(seen.wrench > 0 and seen.screwdriver > 0 and seen.plasma > 0, "Each tool has its own: %s" % [seen])
	check(seen.powered == 0, "Nothing on the plot is welded, so the powered cutter lights nothing")

func _reach_of_it() -> void:
	await _indoors()
	tool.select_mode("screwdriver")
	# Siding on the back wall, with only open yard behind the player.
	await _stand(_spot(-5, -9), at * Vector3(-5, 0.6, -6))
	var low := func(key: Array) -> bool:
		return parts[key[0]].data.kind == "siding" and _head(key).global_position.y - player.global_position.y < 1.7
	var key := _find(Look.BRIGHT, low)
	check(not key.is_empty(), "A low siding screw to step back from")
	var head := _head(key)
	var out := head.global_basis.z.slide(Vector3.UP).normalized()
	for away: float in [5.0, 6.6]:
		var point := head.global_position + out * away
		point.y = game.plot.Platform.height_at(game.plot, point) + 0.01
		await _stand(point, head.global_position)
		var distance := player.eyes.global_position.distance_to(head.global_position)
		check((view.look_of(key[0], key[1]) != Look.NONE) == (distance <= 6.0),
				"%.1f m away: lit only within 6 m" % distance)

func _behind_a_panel() -> void:
	await _indoors()
	var key := _find(Look.BRIGHT)
	check(not key.is_empty(), "A screw in plain sight indoors")
	var tint := _tint_of(key)
	var panel := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 0.3, 0.3)
	shape.shape = box
	panel.add_child(shape)
	game.add_child(panel)
	panel.global_position = player.eyes.global_position.lerp(_head(key).global_position, 0.6)
	await physics_frame
	await physics_frame
	view.refresh()
	check(view.look_of(key[0], key[1]) == Look.NONE and _tint_of(key) == null,
			"With a panel in front of it, its original finish returns")
	panel.queue_free()
	await physics_frame
	await physics_frame
	view.refresh()
	check(view.look_of(key[0], key[1]) == Look.BRIGHT and _tint_of(key) == tint, "And lights again without")
	check(view.marked.keys().all(func(mark: Array) -> bool: return _head(mark).is_visible_in_tree()),
			"Bolts under siding stay dark")

func _high() -> void:
	tool.select_mode("screwdriver")
	await _indoors()
	var key := _find(Look.HIGH)
	check(not key.is_empty(), "A free screw too high from the floor has the third look")
	var high_tint := _tint_of(key)
	check(high_tint != null and high_tint.albedo_color.b > high_tint.albedo_color.r, "High screws are blue")
	check(ladder_sight(key[0], key[1]), "The ladder gets to it")
	await physics_frame
	view.refresh()
	var ready_tint := _tint_of(key)
	check(view.look_of(key[0], key[1]) == Look.BRIGHT and ready_tint != null
			and ready_tint.albedo_color.r > ready_tint.albedo_color.b, "Gold from the ladder")
	_honest("On the ladder")
	put_ladder_back()
	await _indoors()
	check(view.look_of(key[0], key[1]) == Look.HIGH, "And out of reach again without it")

# Fastener held by another part: take that off and it turns bright.
func _blocked_part() -> void:
	tool.select_mode("screwdriver")
	await _indoors()
	var floor_y := player.global_position.y
	var key := _find(Look.DIM, func(mark: Array) -> bool: return _head(mark).global_position.y - floor_y < 1.8)
	check(not key.is_empty(), "A screw behind something is dim")
	if key.is_empty():
		return
	var blocked_tint := _tint_of(key)
	var holding: Array = line.catalog[key[0]].requires.filter(
			func(id: String) -> bool: return not line.detached(id) or id in line.ready)
	check(not holding.is_empty(), "%s is held by %s" % [key[0], holding])
	var carried := false
	for id: String in holding:
		var taken := strip(id)
		check(taken, "Take " + id)
		if not taken:
			return
		if not carried:
			carried = true
			tool.scan(0)
			check(view.on and view.marked.is_empty(), "Full hands: nothing lights, the view stays on")
		check(game.town.drop_at(far()), "Put it down")
	tool.select_mode("screwdriver")
	await _indoors()
	check(view.look_of(key[0], key[1]) == Look.BRIGHT, "Freed, it is bright: %d" % view.look_of(key[0], key[1]))
	var ready_tint := _tint_of(key)
	check(blocked_tint != null and ready_tint != null
			and blocked_tint.emission_energy_multiplier < ready_tint.emission_energy_multiplier,
			"The freed screw changes from muted to bright")
	_honest("Freed")
	# One screw out: its mark goes with the next look, without being asked.
	check(game.town.turn(parts[key[0]], key[1], 10), "Turn it out")
	tool.scan(0)
	check(view.look_of(key[0], key[1]) == Look.NONE and _tint_of(key) == null, "An undone fastener loses its tint")

# A clear patch of yard to put loads out of the way.
func far() -> Vector3:
	return Vector3(-30 + line.dropped.size() % 6 * 1.6, 0.3, -70 + line.dropped.size() / 6 * 1.6)

func _load_on_top() -> void:
	var kettle: Array = parts.keys().filter(func(id: String) -> bool: return id.begins_with(UNIT + "_ware"))
	check(not kettle.is_empty(), "A kettle stands on the unit")
	var on_top: Vector3 = parts[kettle[0]].global_position
	check(game.town.pick_up(parts[kettle[0]]), "Lift the kettle")
	check(game.town.drop_at(far()), "Put it down")
	# The door goes too, so that only a load could still hold the worktop.
	check(strip(UNIT + "/door") and game.town.drop_at(far()), "Take the unit's door off")
	tool.select_mode("screwdriver")
	# The worktop's screws are at the back of the unit.
	await _stand(Vector3(on_top.x, 0.01, on_top.z - 1.8), on_top)
	var mine := func(key: Array) -> bool: return key[0].begins_with(UNIT + "/")
	var key := _find(Look.BRIGHT, mine)
	check(not key.is_empty(), "With nothing on it, the worktop's screws are bright")
	_honest("Unloaded")
	check(game.town.pick_up(parts[kettle[0]]), "Take the kettle again")
	check(game.town.drop_at(on_top, UNIT + "/worktop"), "Put it back on the unit")
	await physics_frame
	await physics_frame
	tool.scan(0)
	check(not _find(Look.DIM, mine).is_empty() and _find(Look.BRIGHT, mine).is_empty(), "Under the load they are dim")
	_honest("Loaded")
