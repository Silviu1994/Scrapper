extends "res://tests/play_fixture.gd"

# Space pulls up over a ledge, out of the Family house's roof space too, and "I'm stuck" in the menu
# puts the player in the truck.
var at: Transform3D
var said: Array[String] = []

func run() -> void:
	var layout := PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(4, 7), "turn": 2, "size": layout.recipes.family_house.size})
	layout.floor_devices.clear()
	layout.save(slot)
	await restore()
	at = game.plot.pose(0)
	tool.notice.connect(func(text: String) -> void: said.append(text))
	await _open_ground()
	await _ledges()
	await _roof()
	await _stuck()
	finish()

func press_space() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	player.handle_control(key)

# Walk, or stand, for this many physics frames.
func go(frames: int, direction := Vector3.ZERO) -> void:
	for i in frames:
		await physics_frame
		player.step(direction, player.walk_speed, STEP)

func put(feet: Vector3, ahead: Vector3) -> void:
	player.global_position = feet
	player.rotation.y = atan2(-ahead.x, -ahead.z)
	player.velocity = Vector3.ZERO
	await go(20)

# Space, then as long as the climb or the jump takes. False: it was a jump.
func space() -> bool:
	press_space()
	var pulled := not player.climbing.is_empty()
	await go(90)
	return pulled

func clear() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.transform = player.collider.global_transform.translated(Vector3.UP * 0.02)
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func block(size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	game.add_child(body)
	body.global_position = center
	return body

# Open ground behind the house, facing away from it.
func ground() -> Vector3:
	var point := at * Vector3(-5.0, 0, -11.0)
	point.y = game.plot.Platform.height_at(game.plot, point) + 0.02
	return point

func _open_ground() -> void:
	await put(ground(), Vector3.RIGHT)
	press_space()
	check(player.climbing.is_empty() and is_equal_approx(player.velocity.y, player.jump_speed), "Space in open ground jumps")
	await go(90)
	# The back wall, from the yard.
	var into := at.basis.z
	await put(at * Vector3(-5.0, 0, -8.0), into)
	await go(60, Vector3.FORWARD)
	var before := player.global_position
	check(not await space() and player.global_position.distance_to(before) < 0.3, "A whole wall is not climbed: %s" % player.global_position)

func _ledges() -> void:
	var from := ground()
	var ahead := Vector3.RIGHT
	for height: float in [0.6, 1.0, 1.35]:
		var box := block(Vector3(1.5, height, 2.0), from + ahead * 1.6 + Vector3.UP * height * 0.5)
		await put(from, ahead)
		await go(30, Vector3.FORWARD)
		check(await space() and absf(player.global_position.y - from.y - height) < 0.1 and player.is_on_floor() and clear(),
			"Up onto a ledge %.2f high: %.2f" % [height, player.global_position.y - from.y])
		box.free()
	var tall := block(Vector3(1.5, 1.7, 2.0), from + ahead * 1.6 + Vector3.UP * 0.85)
	await put(from, ahead)
	await go(30, Vector3.FORWARD)
	check(not await space() and player.global_position.y - from.y < 0.1, "Over the chest is too high")
	tall.free()
	var thin := block(Vector3(0.1, 1.2, 2.0), from + ahead * 1.0 + Vector3.UP * 0.6)
	await put(from, ahead)
	await go(30, Vector3.FORWARD)
	check(await space() and player.global_position.x > from.x + 0.6 and clear(), "Up and over a thin one: %s" % (player.global_position - from))
	# The edge of the plot holds, however low.
	var yard := tool.throwing.yard
	tool.throwing.yard = Rect2(from.x - 3.0, from.z - 3.0, 3.7, 6.0)
	await put(from, ahead)
	await go(30, Vector3.FORWARD)
	check(not await space() and player.global_position.x < thin.global_position.x, "Not out of the yard")
	tool.throwing.yard = yard
	# Something overhead: no room to get up.
	var lid := block(Vector3(3.0, 0.1, 2.0), from + ahead * 0.6 + Vector3.UP * 2.1)
	await put(from, ahead)
	await go(30, Vector3.FORWARD)
	check(not await space() and player.global_position.x < thin.global_position.x, "Not through a ceiling")
	lid.free()
	await put(from, ahead)
	await go(30, Vector3.FORWARD)
	line.held_gear = "radio"
	said.clear()
	check(not await space() and player.global_position.x < thin.global_position.x
		and said.has("Set the radio down before climbing"), "No climbing with a big load: %s" % [said])
	line.held_gear = ""
	thin.free()
	# Loaded, it speaks up exactly where the jump does not get there.
	for height: float in [0.6, 0.8, 0.9, 0.95, 1.0, 1.05, 1.1, 1.35]:
		# Long, so a jump that clears the front lands on it, not beyond.
		var box := block(Vector3(5.0, height, 2.0), from + ahead * 3.35 + Vector3.UP * height * 0.5)
		await put(from, ahead)
		await go(30, Vector3.FORWARD)
		line.held_gear = "radio"
		said.clear()
		press_space()
		var pulled := not player.climbing.is_empty()
		var on := false
		for i in 90:
			await go(1, Vector3.FORWARD)
			on = on or player.is_on_floor() and player.global_position.y - from.y > height - 0.1
		check(not pulled and on == said.is_empty(), "Loaded at %.2f high: on it %s, said %s" % [height, on, said])
		line.held_gear = ""
		box.free()

func _gone(id: String) -> void:
	for i in parts[id].bolts.size():
		game.town.turn(parts[id], i, 10)
	var far := Vector3(-30 + line.dropped.size() % 8 * 1.6, 0.3, -60 - line.dropped.size() / 8 * 1.6)
	check(game.town.pick_up(parts[id]) and game.town.drop_at(far), "Take down " + line.catalog[id].title)

# Every sheet of one row, both slopes.
func _sheets(row: int) -> Array[String]:
	var found: Array[String] = []
	for id: String in line.catalog:
		if "_gable_sheet_" in id and id.ends_with("_%d" % row):
			found.append(id)
	return found

# The middle of the top edge of a sheet, and the way out from it.
func _edge(id: String) -> Array[Vector3]:
	var sheet: ScrapComponent = parts[id]
	var uphill := sheet.shape.global_basis.y.normalized()
	var top: Vector3 = sheet.shape.global_position + uphill * (sheet.shape.shape as BoxShape3D).size.y * 0.5
	return [top, -(uphill.slide(Vector3.UP).normalized())]

# Stand on the steel plates in the roof space, up against the lower sheet, this far along from its
# middle. True: the edge is in front.
func _against(edge: Array[Vector3], along: float) -> bool:
	var out := edge[1]
	var feet := edge[0] - out * 1.2 + out.cross(Vector3.UP) * along
	feet.y = at.origin.y + 3.1
	await put(feet, out)
	await go(60, Vector3.FORWARD)
	var left := (edge[0] - player.global_position).dot(out)
	return left > 0.0 and left < 0.6 and player.global_position.y < at.origin.y + 3.35

func _is_out(edge: Array[Vector3]) -> bool:
	return (player.global_position - edge[0]).dot(edge[1]) > 0.0 and player.global_position.y > edge[0].y - 0.45

func _roof() -> void:
	var caps: Array = line.catalog.keys().filter(func(id: String) -> bool: return "_gable_ridge_" in id)
	for id: String in caps:
		_gone(id)
	var rows := 0
	while _sheets(rows):
		rows += 1
	check(rows >= 2, "The Family house has sheets above its lower ones: %d rows" % rows)
	for id in _sheets(rows - 1):
		_gone(id)
	await go(3)
	var lower := _sheets(0)
	if rows > 2:
		# Under a middle course the edge is far over the head, and climbing does not reach it.
		var middle := _edge(_sheets(rows - 2)[0])
		print("Middle edge above the plates: %.2f" % (middle[0].y - at.origin.y - 3.08))
		var under := middle[0] - middle[1] * 0.6
		under.y = at.origin.y + 3.1
		await put(under, middle[1])
		await go(40, Vector3.FORWARD)
		check(not await space() and player.global_position.y < at.origin.y + 3.4,
			"With the middle sheets on, there is no climbing out: %.2f" % (player.global_position.y - at.origin.y))
		for row in range(rows - 2, 0, -1):
			for id in _sheets(row):
				_gone(id)
		await go(3)
	var first := _edge(lower[0])
	print("Lower edge above the plates: %.2f" % (first[0].y - at.origin.y - 3.08))
	# The fault as it was: a jump does not get out.
	check(await _against(first, 0.0), "Up against a lower sheet in the roof space: %s" % (at.affine_inverse() * player.global_position))
	player.velocity.y = player.jump_speed
	await go(90, Vector3.FORWARD)
	check(not _is_out(first), "A jump does not get out")
	var places := 0
	var stuck: Array[String] = []
	for id in lower:
		var edge := _edge(id)
		# The middle of the bay, and close by the trusses or gables at its ends.
		for along: float in [0.0, -1.0, 1.0]:
			if not await _against(edge, along):
				continue
			places += 1
			if not (await space() and _is_out(edge) and player.is_on_floor() and clear()):
				stuck.append("%s %.1f at %s" % [id, along, at.affine_inverse() * player.global_position])
	check(places >= lower.size() * 2 and stuck.is_empty(), "Space gets out over every lower sheet, %d places: %s" % [places, stuck])
	# Crouched the whole way.
	await _against(first, 0.0)
	player._set_height(player.crouch_height)
	press_space()
	var pulled := not player.climbing.is_empty()
	for i in 90:
		await physics_frame
		player.step(Vector3.ZERO, player.walk_speed, STEP)
	check(pulled and _is_out(first) and clear(), "Crouched at the edge, Space gets out: %s %s" % [pulled, at.affine_inverse() * player.global_position])
	player._set_height(player._standing_height)

func _inside_truck() -> bool:
	var truck: Node3D = game.get_node("Crawler")
	var local := truck.to_local(player.global_position)
	return absf(local.x) < 2.6 and local.z > 0.5 and local.z < 7.4 and local.y > -0.05 and local.y < 1.4 and clear()

func _press_stuck() -> void:
	game.set_paused(true)
	# Seated, Esc gets up first, so there is no menu to look at.
	if not game.sitting.seat:
		check(game.hud.stuck_button.is_visible_in_tree(), "The menu offers it")
	game.hud.stuck_button.pressed.emit()
	await go(30)

func _stuck() -> void:
	game.set_paused(true)
	await process_frame
	var buttons: VBoxContainer = game.hud.buttons
	var mid: Vector2 = game.hud.size / 2
	check(buttons.get_children().filter(func(one: Control): return one.visible).size() == 4 and buttons.get_global_rect().end.y < mid.y + 205
		and buttons.get_global_rect().position.y > mid.y - 80, "Four buttons fit between the heading and the text: %s" % buttons.get_global_rect())
	game.set_paused(false)
	# From the roof space, with a part in the hands.
	var id: String = _sheets(0)[0]
	for i in parts[id].bolts.size():
		game.town.turn(parts[id], i, 10)
	check(game.town.pick_up(parts[id]), "A sheet in the hands")
	var owned := line.scrap
	await put(at * Vector3(0, 3.1, 0), Vector3.RIGHT)
	await _press_stuck()
	check(_inside_truck() and player.is_on_floor() and not paused and not game.hud.buttons.visible,
		"I'm stuck puts the player in the truck and closes the menu: %s" % game.get_node("Crawler").to_local(player.global_position))
	check(line.held == id and line.scrap == owned, "What is held and owned stays")
	check(game.town.drop_at(Vector3(-20, 0.3, -60)), "Put it down")
	var ladder: Ladder = game.town.ladder
	check(place_ladder(at * Vector3(-5.0, 0.0, -9.0) + Vector3.UP * 0.02, at * Vector3(-5.0, 0.6, -6.0)) and mount_ladder(), "On the ladder")
	await _press_stuck()
	check(not ladder.in_use() and _inside_truck(), "Off the ladder into the truck")
	ladder.go_home()
	check(game.town.cart.take_down(), "Pushing the cart")
	await _press_stuck()
	check(not player.pushing and line.held_gear.is_empty() and _inside_truck(), "The cart is let go of")
	game.use_station(wheel())
	check(game.sitting.seat != null, "Sitting")
	await _press_stuck()
	check(not game.sitting.seat and player.eyes.current and player.can_process() and _inside_truck(), "Up from the seat into the truck")
	# Something in the first place of choice: another one is taken.
	var was := player.global_position
	var crate := block(Vector3(1.0, 1.0, 1.0), was + Vector3.UP * 0.5)
	await put(ground(), Vector3.RIGHT)
	await _press_stuck()
	check(_inside_truck() and player.global_position.distance_to(was) > 0.5, "Never inside what stands there")
	crate.free()
