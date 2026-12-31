extends "res://tests/play_fixture.gd"

# The workshop's push cart: taken off its brackets, pushed, stopped by whatever is in the way, loaded
# with sheets and parts, unloaded from anywhere in the pile, hung up empty and brought back.
const Loads := preload("res://scripts/cart/cart_loads.gd")
const Push := preload("res://scripts/cart/cart_push.gd")
const Art := preload("res://scripts/cart/cart_art.gd")
const Surface := preload("res://scripts/player/support_surface.gd")
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const OPEN := Vector3(12, 0.02, -55) # Open yard, clear of the staged appliances.
const ROOM := Vector3(18, 0.02, -60) # And with room all round for the empty cart to turn.
const SHEETS := [["washer", "left"], ["dryer", "left"], ["washer", "right"], ["dryer", "right"]]
const SMALL := [["washer", "board"], ["dryer", "board"], ["washer", "motor"], ["washer", "pump"]]

var cart: Cart
var said: Array[String] = []

func _initialize() -> void:
	# A move to another map builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = folder + "/sol.json")
	super()

func run() -> void:
	check(appliances().save(slot).is_empty(), "Stage the appliances")
	await _load()
	_rule()
	await _take_and_push()
	await _stops()
	await _loading()
	await _taking_off()
	await _paid_once()
	await _hanging()
	await _appliances()
	await _street()
	await _long()
	await _carted()
	await _ramp()
	await _rollers()
	await _radio()
	await _on_the_deck()
	await _finished()
	await _depot()
	finish()

func _load(street := false) -> void:
	await restore(street)
	cart = game.town.cart
	said.clear()
	game.town.notice.connect(func(text: String) -> void: said.append(text))

func _rule() -> void:
	var small := line.workshop
	for row: Array in [[Vector3(0.9, 0.03, 0.9), "deck"], [Vector3(1.0, 0.08, 3.0), "deck"], [Vector3(1.01, 0.2, 2.93), "deck"],
			[Vector3(2.0, 0.04, 2.84), "deck"], [Vector3(2.0, 0.08, 2.25), "deck"], [Vector3(0.24, 0.12, 5.76), "deck"],
			[Vector3(0.3, 0.05, 0.2), "bin"], [Vector3(0.3, 0.25, 0.3), "bin"], [Vector3(0.6, 0.6, 0.6), "deck"],
			[Vector3(0.96, 0.94, 0.96), "bulk"], [Vector3(0.6, 0.6, 1.7), "bulk"], [Vector3(3.0, 0.05, 2.98), ""],
			[Vector3(1.6, 0.9, 2.1), "bulk"], [Vector3(2.0, 0.57, 2.0), "bulk"], [Vector3(2.3, 0.8, 2.2), ""]]:
		check(Loads.place_for(row[0]) == row[1], "A load of %s goes to '%s'" % row)
	check(small.cart_loads == 4 and line.SETTINGS.sizes[1].cart_loads == 8 and line.SETTINGS.sizes[2].cart_loads == 12,
		"Room for 4, 8 and 12 with the workshop's sizes")

# Aim at the brackets from the ground beside them.
func _at_brackets() -> void:
	var stand: CartStand = cart.stand
	player.global_position = stand.to_global(Vector3(0.2, 0, 1.9)) * Vector3(1, 0, 1) + Vector3.UP * 0.02
	look(stand.to_global(Vector3(0.62, 0.7, 0.05)))

func _take_and_push() -> void:
	check(cart.at_home() and cart.stand.position.x > 0, "It hangs on the side away from the house")
	_at_brackets()
	check(tool.target == cart.stand, "Aim at its brackets: %s" % [tool.target])
	press_e()
	check(cart.pushed and not cart.at_home() and player.pushing == cart and line.hands_full(), "E takes it down into the hands: %s" % [said])
	check(absf(cart.global_position.y) < 0.02 and Push.supported(cart, cart.global_transform), "It stands on the ground")
	await physics_frame
	tool.scan(0)
	check(not tool.wrench.visible and not tool.screwdriver.visible, "No tool in busy hands")
	check(game.hud._line_hint().is_empty() and KeyBar.entries(tool).map(func(entry: Dictionary) -> Array:
			return [entry.caps, entry.text]) == [[["E", "G"], "Let go"]], "The bar shows the keys")
	check(not game.town.pick_up_device(parts[device_id("microwave") + "/shell"]), "Nothing is picked up while pushing")
	select_key(KEY_R)
	select_key(KEY_T)
	check(cart.pushed, "R and T do nothing to it")
	await _to(ROOM, 0.0)
	var from := cart.global_position
	var spun: float = cart._wheels[0].rotation.x
	await _push(Vector3.FORWARD, 60)
	var rolled := from.distance_to(cart.global_position)
	check(rolled > 2.9 and rolled < 3.3, "It rolls ahead at its empty speed: %.2f" % rolled)
	check(cart._wheels[0].rotation.x != spun, "The wheels turn")
	check(cart.to_local(player.global_position).distance_to(Vector3(0, 0.0, Push.HOLD)) < 0.08, "The player stays at the grip")
	player.rotation.y = PI / 2
	await _push(Vector3.ZERO, 60)
	check(absf(angle_difference(cart.global_rotation.y, PI / 2)) < 0.01, "It turns with the player: %.3f at %s" % [cart.global_rotation.y, cart.global_position])
	select_key(KEY_G)
	var left := cart.global_transform
	await physics_frame
	check(not cart.pushed and player.pushing == null and not line.hands_full(), "G lets go")
	player.global_position += Vector3(3, 0, 3)
	check(cart.global_transform.is_equal_approx(left), "It stays where it was")
	player.global_position = cart.to_global(Vector3(0, 0, 1.0)) + Vector3.UP * 0.02
	look(cart.to_global(Vector3(0, Art.GRIP, 0)))
	check(tool.target == cart.handle, "Aim at the handle: %s" % [tool.target])
	press_e()
	check(cart.pushed, "E on the handle takes it again")
	press_e()
	check(not cart.pushed, "E lets go too")

# Stand the empty handed player and cart here, facing this way.
func _to(point: Vector3, yaw: float) -> void:
	cart.let_go()
	cart.stand_at(Push.pose(point, yaw))
	player.global_position = point
	player.rotation.y = yaw
	await physics_frame
	cart.grab()
	await physics_frame

func _push(direction: Vector3, steps: int) -> void:
	for i in steps:
		await physics_frame
		player.step(direction, player.walk_speed, STEP)

func _reach(at: Transform3D) -> Array:
	return Push.touching(cart, at)

func _stops() -> void:
	# A wall, a fence, a box in the way: each stops it, and it backs out again.
	for what: Array in [["wall", Vector3(8, 3, 0.3)], ["fence", Vector3(4, 1.1, 0.08)], ["low post", Vector3(0.1, 0.3, 0.1)]]:
		var wall := Geo.solid(game, what[1], OPEN + Vector3(0, what[1].y * 0.5, -5.0))
		await _to(OPEN, 0.0)
		await _push(Vector3.FORWARD, 120)
		var gap: float = cart.global_position.z + Art.front(cart.size) - (wall.position.z + what[1].z * 0.5)
		check(gap > 0.0 and gap < 0.15 and _reach(cart.global_transform).is_empty(), "The %s stops it: %.2f short" % [what[0], gap])
		var held := cart.global_position
		await _push(Vector3.BACK, 40)
		check(cart.global_position.z > held.z + 1.0, "And it backs away from the %s" % what[0])
		wall.free()
	# The ramp: from the yard straight at its foot, and from beside it.
	var crawler: Node3D = game.town.crawler
	for row: Array in [[Vector3(0, 0, -8.5), Vector3(0, 0, 1)], [Vector3(-5.0, 0, -2.0), Vector3(1, 0, 0)]]:
		var from: Vector3 = crawler.to_global(row[0]) * Vector3(1, 0, 1) + Vector3.UP * 0.02
		var way: Vector3 = crawler.global_basis * row[1]
		await _to(from, atan2(-way.x, -way.z))
		await _push(Vector3.FORWARD, 150)
		var nose := crawler.to_local(cart.to_global(Vector3(0, 0, Art.front(cart.size))))
		check(cart.global_position.y < 0.01 and player.global_position.y < 0.1 and not Push.RAMP.grow(-0.1).has_point(Vector2(nose.x, nose.z)),
			"The ramp stops it: nose at %s" % nose)
	check(not Push.supported(cart, Transform3D(Basis.IDENTITY, crawler.to_global(Vector3(0, -1.08, 3)) + Vector3.UP * 1.08)),
		"Never in the truck")
	cart.let_go()

# Take a sheet or part off its appliance and leave it in the hands.
func _take(row: Array) -> ScrapComponent:
	var id: String = device_id(row[0]) + "/" + row[1]
	check(strip(id), "Take the %s %s" % row)
	return parts[id]

# E aimed at the deck with the hands full.
func _press_at_cart() -> void:
	player.global_position = cart.to_global(Vector3(-1.5, 0, -1.2)) + Vector3.UP * 0.02
	look(cart.to_global(Vector3(-cart.size.cart_deck.x * 0.5, Art.DECK_TOP - 0.05, -1.2)))
	press_e()
	tool.scan(0)

func _loading() -> void:
	await _to(OPEN, 0.0)
	cart.let_go()
	await physics_frame
	for row: Array in SHEETS + SMALL:
		var part := _take(row)
		var size: Vector3 = (part.shape.shape as BoxShape3D).size
		var place := Loads.place_for(size)
		check(place == (Loads.DECK if row in SHEETS else Loads.BIN), "%s %s goes to the %s: %s" % [row[0], row[1], place, size])
		_press_at_cart()
		check(part.id in line.carted and not line.hands_full() and part.get_parent() == cart and part.visible
			and not line.dropped.has(part.id) and part.bundle.get_parent() == part,
			"E loads the %s %s: %s" % [row[0], row[1], said.slice(-1)])
	check(cart.count(Loads.DECK) == 4 and cart.count(Loads.BIN) == 4, "Four and four")
	check(_no_overlap(), "No two loads in each other")
	var fifth := _take(["dishwasher", "left"])
	said.clear()
	_press_at_cart()
	check(line.held == fifth.id and said == ["The deck is full"] and cart.card(cart)[2] == "The deck is full",
		"A fifth sheet is refused: %s" % [said])
	check(game.town.drop_at(Vector3(-20, 0.4, -40)), "Put it away")
	var motor := _take(["dryer", "motor"])
	said.clear()
	_press_at_cart()
	check(line.held == motor.id and said == ["The bin is full"], "A fifth part is refused: %s" % [said])
	check(game.town.drop_at(Vector3(-22, 0.4, -40)), "Put it away")
	check(game.town.pick_up_device(parts[device_id("microwave") + "/shell"]), "Carry a whole microwave")
	said.clear()
	_press_at_cart()
	check(line.held_device != "" and said == ["Clear the deck first"], "Not on top of sheets: %s" % [said])
	select_key(KEY_G)
	player.global_position = Vector3(-24, 0.02, -44)
	look(Vector3(-24, 0, -46))
	check(tool.drop(), "Set it down")

# A whole appliance in place of the sheets: a whole one, one with a part out, and one too big.
func _appliances() -> void:
	for key: String in ["washer", "fridge"]:
		var id := device_id(key)
		var removed: String = id + "/board"
		if key == "washer":
			check(line.detached(removed) and line.detached(id + "/motor"), "The washer's board and motor are already out")
		await _to(OPEN, 0.0)
		cart.let_go()
		await physics_frame
		var shell: ScrapComponent = parts[id + "/drum"] if key == "washer" else _any(id)
		check(game.town.pick_up_device(shell), "Carry the whole %s: %s" % [key, said.slice(-1)])
		var members: Array = game.town.device.members.duplicate()
		var local: Array = members.map(func(part: ScrapComponent) -> Transform3D: return part.transform)
		var before := _work(members)
		said.clear()
		_press_at_cart()
		check(line.carted_devices == [id] and not line.hands_full() and _work(members) == before, "E stands it on the deck: %s" % [said])
		var box: AABB = cart._devices[id].box
		check(absf(box.position.y - Art.DECK_TOP) < 0.001 and box.end.z <= Art.BIN_BACK - cart.size.cart_bin + 0.001
				and members.all(func(part: ScrapComponent) -> bool: return cart.is_ancestor_of(part)), "Upright, clear of the bin: %s" % box)
		check(not members.any(func(part: ScrapComponent) -> bool: return part.id == removed) or key != "washer",
				"What was taken out stays out")
		check(line.blocker(members[0].id) == "Take it off the cart first", "Nothing is unscrewed on it: %s" % line.blocker(members[0].id))
		check(cart.card(members[0])[2] == "[ E ]   Take it off the cart", "Its card says how to take it off")
		var sheet := _take(["dryer", "rear"] if key == "washer" else ["dryer", "front"])
		said.clear()
		_press_at_cart()
		check(line.held == sheet.id and said[0].begins_with("Take the ") and said[0].ends_with(" off first"), "No sheets with it: %s" % [said])
		check(game.town.drop_at(Vector3(-20, 0.4, -38 if key == "washer" else -36)), "Put it away")
		await physics_frame
		_at_handle()
		await physics_frame
		press_e()
		var from := cart.global_position
		await _push(Vector3.BACK, 60)
		var rolled := from.distance_to(cart.global_position)
		check(rolled > 1.6 and rolled < 2.0 and is_equal_approx(cart.fill(), 1.0), "Pushed at the full load's pace: %.2f" % rolled)
		said.clear()
		look(cart.stand.to_global(Vector3(0.62, 0.75, 0.05)))
		press_e()
		cart.let_go()
		var wall := Geo.solid(game, Vector3(8, 4, 0.3), cart.to_global(Vector3(0, 2, Art.front(cart.size) - 1.5)))
		wall.global_basis = cart.global_basis
		await _to(cart.global_position * Vector3(1, 0, 1) + Vector3.UP * 0.02, cart.global_rotation.y)
		await _push(Vector3.FORWARD, 90)
		check(_reach(cart.global_transform).is_empty(), "A wall stops it with the %s on" % key)
		await _push(Vector3.BACK, 30)
		wall.free()
		cart.let_go()
		await physics_frame
		check(_aim_at(members[0]) or _aim_any(members), "Aim at it on the cart")
		press_e()
		check(line.held_device == id and line.carted_devices.is_empty() and game.town.device.members == members
				and members.map(func(part: ScrapComponent) -> Transform3D: return part.transform) == local and _work(members) == before,
				"E takes the whole %s off, unchanged" % key)
		player.global_position = Vector3(-24 - (0 if key == "washer" else 4), 0.02, -48)
		look(player.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -2))
		check(tool.drop(), "Set it down")
	var bed := _any(device_id("double_bed"))
	await _to(OPEN, 0.0)
	cart.let_go()
	await physics_frame
	check(game.town.pick_up_device(bed), "Carry the double bed: %s" % [said.slice(-1)])
	said.clear()
	_press_at_cart()
	check(line.held_device != "" and said == ["Too big for the cart"], "A double bed is too big: %s" % [said])
	player.global_position = Vector3(-24, 0.02, -36)
	look(Vector3(-24, 0, -39))
	check(tool.drop(), "Set it down")

# The work done on each of these bodies' fasteners.
func _work(members: Array) -> Array:
	return members.map(func(part: ScrapComponent) -> Array: return line.bolts.get(part.id, []).duplicate())

func _any(object_id: String) -> ScrapComponent:
	for part: ScrapComponent in parts.values():
		if part.data.get("object_id") == object_id and not part.packed:
			return part
	return null

func _aim_any(members: Array) -> bool:
	return members.any(_aim_at)

func _at_handle() -> void:
	player.global_position = cart.to_global(Vector3(0, 0, 1.0)) + Vector3.UP * 0.02
	look(cart.to_global(Vector3(0, Art.GRIP, 0)))

func _no_overlap() -> bool:
	var boxes: Array[AABB] = []
	for id: String in line.carted:
		var part: ScrapComponent = parts[id]
		var size: Vector3 = (part.shape.shape as BoxShape3D).size
		var box := part.transform * AABB(part.shape.position - size * 0.5, size)
		if boxes.any(func(other: AABB) -> bool: return other.grow(-0.004).intersects(box.grow(-0.004))):
			return false
		boxes.append(box)
	return true

# Any load the eye can find from some side of the cart.
func _aim_at(part: ScrapComponent) -> bool:
	var size: Vector3 = (part.shape.shape as BoxShape3D).size
	var centre: Vector3 = part.to_global(part.shape.position)
	var reach := part.global_basis * size
	for point: Vector3 in [centre, centre + Vector3.UP * size.y * 0.45,
			centre + cart.global_basis.x * -(absf(reach.dot(cart.global_basis.x)) * 0.5 - 0.02),
			centre + cart.global_basis.x * (absf(reach.dot(cart.global_basis.x)) * 0.5 - 0.02)]:
		for from: Vector3 in [Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), Vector3(-0.8, 0, 0.9), Vector3(0.8, 0, -0.9), Vector3(0, 0, 1.5)]:
			player.global_position = Vector3(point.x, 0.02, point.z) + cart.global_basis * from
			look(point)
			if tool.target == part:
				return true
	return false

func _taking_off() -> void:
	await physics_frame
	var middle: ScrapComponent = parts[line.carted[1]]
	var top: ScrapComponent = parts[line.carted[3]]
	var was := top.position.y
	check(_aim_at(middle), "Aim at a sheet in the middle of the stack")
	check(cart.card(middle)[0] != "" and not cart.owns(middle), "With empty hands it shows the part's own card")
	press_e()
	check(line.held == middle.id and middle.id not in line.carted and line.carted.size() == 7, "E takes it from the middle")
	check(top.position.y < was - 0.02, "The rest settles down: %.3f to %.3f" % [was, top.position.y])
	_press_at_cart()
	check(middle.id in line.carted, "And back on")
	await physics_frame
	var board: ScrapComponent = parts[device_id("washer") + "/board"]
	check(_aim_at(board), "Aim at a part in the bin")
	press_e()
	check(line.held == board.id and cart.count(Loads.BIN) == 3, "E takes it out of the bin")
	_press_at_cart()

func _paid_once() -> void:
	# Loaded, it moves with its loads and is slower.
	player.global_position = cart.to_global(Vector3(0, 0, 1.0)) + Vector3.UP * 0.02
	look(cart.to_global(Vector3(0, Art.GRIP, 0)))
	await physics_frame
	press_e()
	var sheet: ScrapComponent = parts[line.carted[0]]
	var local := sheet.position
	var from := cart.global_position
	await _push(Vector3.BACK, 60)
	var rolled := from.distance_to(cart.global_position)
	check(rolled > 1.6 and rolled < 2.0 and sheet.position == local, "Full, it is slower and takes its loads along: %.2f" % rolled)
	press_e()
	var scrap := line.scrap
	await physics_frame
	check(_aim_at(sheet), "Aim at the sheet again")
	press_e()
	check(process_load(sheet.id, ScrapLine.scrap_for(sheet.data)), "Carried to the rollers it is paid")
	check(line.scrap == scrap + ScrapLine.scrap_for(sheet.data) and sheet.id not in line.carted and sheet.id != line.held,
		"Once")

func _hanging() -> void:
	player.global_position = cart.to_global(Vector3(0, 0, 1.0)) + Vector3.UP * 0.02
	_at_brackets()
	said.clear()
	press_e()
	check(not cart.at_home() and said == [Cart.UNLOAD], "Not brought back loaded: %s" % [said])
	await _to(cart.stand.to_global(Vector3(0, 0, 3.2)) * Vector3(1, 0, 1) + Vector3.UP * 0.02,
			cart.stand.global_rotation.y)
	await _push(Vector3.FORWARD, 30)
	look(cart.stand.to_global(Vector3(0.62, 0.75, 0.05)))
	check(cart.pushed and tool.target == cart.stand, "Pushing it, aim at the brackets: %s" % [tool.target])
	said.clear()
	press_e()
	check(cart.pushed and said == [Cart.UNLOAD], "Not hung up loaded: %s" % [said])
	var held := line.carted.duplicate()
	for i in held.size():
		line.carted.erase(held[i])
	line.state.inventory_changed.emit()
	look(cart.stand.to_global(Vector3(0.62, 0.75, 0.05)))
	press_e()
	check(cart.at_home() and not cart.pushed and not line.hands_full(), "Empty, it is hung up: %s" % [said.slice(-1)])
	await physics_frame
	_at_brackets()
	press_e()
	check(cart.pushed, "Taken down again")
	await _to(OPEN + Vector3(-20, 0, 10), 1.0)
	cart.let_go()
	_at_brackets()
	check(tool.target == cart.stand, "Aim at the empty brackets: %s" % [tool.target])
	press_e()
	check(cart.at_home(), "E brings it back from far off")

# A real street: from the house door to the rollers and back again.
func _street() -> void:
	DirAccess.remove_absolute(slot)
	await _load(true)
	var house: Dictionary = game.plot.items.filter(func(item: Dictionary) -> bool: return item.key == "frame")[0]
	var floor_at: Transform3D = game.plot.pose_of(house)
	var crawler: Node3D = game.town.crawler
	_at_brackets()
	press_e()
	check(cart.pushed, "Taken down in the street: %s" % [said])
	# The porch steps are no road for it: the house door is reached by the road and the garden gate.
	var door: Vector3 = floor_at * Vector3(0, 0, 10.7)
	var road := door.z + 2.6
	var rollers: Vector3 = crawler.to_global(Vector3(-6.0, -1.08, 6.0))
	print("cart ", cart.global_position, "  rollers ", rollers, "  door ", door)
	var west := [Vector3(0.6, 0, -94.5), Vector3(0.6, 0, -84.0), Vector3(0.6, 0, road)]
	var home := [Vector3(0.6, 0, road), Vector3(0.6, 0, -82.0)]
	for leg: Array in [["out past the ramp to the road", west], ["along the road to the house door", [Vector3(door.x, 0, road), door]],
			["back out of the gate", []], ["to the rollers", home + [rollers]],
			["to the door again", [home[1], home[0], Vector3(door.x, 0, road), door]]]:
		var there := true
		if leg[1].is_empty():
			await _push(Vector3.BACK, 70)
			there = player.global_position.z > road - 0.8
		for goal: Vector3 in leg[1]:
			there = there and await _steer(goal)
		check(there, "Push %s: cart %s" % [leg[0], cart.global_position])

# Walk the cart towards a point, the way the player does: face it and hold W.
func _steer(goal: Vector3) -> bool:
	for i in 900:
		var away := goal - player.global_position
		if Vector2(away.x, away.z).length() < 1.2:
			return true
		player.rotation.y = rotate_toward(player.rotation.y, atan2(-away.x, -away.z), 0.05)
		await physics_frame
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
	return false

# A part of the house as if already unscrewed, straight into the hands.
func _grab(title: String) -> ScrapComponent:
	for id: String in line.catalog:
		if line.catalog[id].title == title and id not in line.carted and not line.dropped.has(id):
			var work := []
			work.resize(line.catalog[id].get("bolts", 0))
			work.fill(1.0)
			line.bolts[id] = work
			line.ready.append(id)
			check(game.town.pick_up(parts[id]), "Take the %s: %s" % [title, said.slice(-1)])
			return parts[id]
	check(false, "There is a %s" % title)
	return null

func _load_up(title: String) -> ScrapComponent:
	var part := _grab(title)
	check(cart.load_held(), "Load the %s: %s" % [title, said.slice(-1)])
	return part

func _empty_it() -> void:
	for id: String in line.carted.duplicate():
		check(game.town.pick_up(parts[id]) and game.town.drop_at(Vector3(20, 0.3 + line.dropped.size() * 0.3, -52)), "Unload")
	cart.arrange()

func _far_end() -> float:
	var end := Art.front(cart.size)
	for box: AABB in cart._boxes:
		end = minf(end, box.position.z)
	return end

# Long, wide and bulky loads: loaded, pushed and unloaded, and the way to the rollers with four sheets.
func _long() -> void:
	await _load(true)
	var crawler: Node3D = game.town.crawler
	var house: Dictionary = game.plot.items.filter(func(item: Dictionary) -> bool: return item.key == "frame")[0]
	var floor_at: Transform3D = game.plot.pose_of(house)
	var door: Vector3 = floor_at * Vector3(0, 0, 10.7)
	var road := door.z + 2.6
	for title: String in ["Front roof sheet 2 upper", "Front lining 5", "Front post 1", "Main front door leaf", "Porch floor 1", "Ground beam X1-1"]:
		await _to(Vector3(0.6, 0, -84), 0.0)
		cart.let_go()
		await physics_frame
		var part := _load_up(title)
		_at_handle()
		await physics_frame
		press_e()
		var from := cart.global_position
		await _push(Vector3.BACK, 40)
		check(from.distance_to(cart.global_position) > 0.8 and part.get_parent() == cart, "Push the %s: %s" % [title, cart.global_position])
		var out := maxf(0.0, Art.front(cart.size) - _far_end() - 0.1)
		check(out > 0 and is_equal_approx(cart.reach, out), "Arms out %.2f" % cart.reach)
		cart.let_go()
		_empty_it()
		check(is_zero_approx(cart.reach), "Arms back in")
	for i in 20:
		await physics_frame
	check(not cart._arms.visible, "Arms put away")
	# Four roof sheets stay under the eyes.
	await _to(Vector3(0.6, 0, -84), 0.0)
	cart.let_go()
	await physics_frame
	for title: String in ["Front roof sheet 3 lower", "Front roof sheet 4 lower", "Front roof sheet 3 upper", "Front roof sheet 4 upper"]:
		_load_up(title)
	var top := 0.0
	for box: AABB in cart._boxes:
		top = maxf(top, box.end.y)
	check(top < 1.45, "Four roof sheets are lower than the eyes: %.2f" % top)
	_empty_it()
	# Bulky part: alone on the deck.
	await _to(Vector3(0.6, 0, -84), 0.0)
	cart.let_go()
	await physics_frame
	var frame := _load_up("Washer frame") if _has("Washer frame") else null
	if frame:
		var sheet := _grab("Front sheet 1")
		check(not cart.load_held() and said[-1] == "Take the washer frame off first", "Alone on the deck: %s" % [said.slice(-1)])
		check(game.town.drop_at(Vector3(24, 0.5, -50)), "Put it away")
		_empty_it()
	# Refused where it would reach into a wall.
	await _to(Vector3(0.6, 0, -84), 0.0)
	cart.let_go()
	var wall := Geo.solid(game, Vector3(3, 2, 0.2), cart.to_global(Vector3(0, 1.0, -2.9)))
	wall.global_basis = cart.global_basis
	await physics_frame
	var long_one := _grab("Front sheet 2")
	check(not cart.load_held() and said[-1] == "No room for it here", "Not into a wall: %s" % [said.slice(-1)])
	wall.free()
	await physics_frame
	check(cart.load_held(), "Without it, it goes on")
	_empty_it()
	# Four wall sheets, from the house to the rollers.
	_at_brackets()
	press_e()
	check(cart.at_home(), "Hung up")
	press_e()
	for title: String in ["Front sheet 3", "Front sheet 5"]:
		cart.let_go()
		await physics_frame
		_load_up(title)
	await _to(Vector3(0.6, 0, -84), 0.0)
	cart.let_go()
	await physics_frame
	for title: String in ["Front sheet 6", "Front sheet 8"]:
		_load_up(title)
	check(cart.count(Loads.DECK) == 4, "Four wall sheets")
	var rollers: Vector3 = crawler.to_global(Vector3(-6.0, -1.08, 6.0))
	for leg: Array in [["from beside the house to the road", [Vector3(0.6, 0, road)]],
			["along the road to the front of the house", [Vector3(door.x, 0, road)]],
			["in at the gate to the porch", [door + Vector3(0, 0, 2.7)]], ["back out of the gate", []],
			["back along the road", [Vector3(0.6, 0, road)]], ["to the rollers", [Vector3(0.6, 0, -82.0), rollers]]]:
		var there := true
		if leg[0] == "from beside the house to the road":
			await _to(Vector3(0.6, 0, -84), PI)
		if leg[1].is_empty():
			await _push(Vector3.BACK, 140)
			there = player.global_position.z > road - 1.6
		for goal: Vector3 in leg[1]:
			there = there and await _steer(goal)
		check(there, "Four sheets %s: player %s yaw %.2f" % [leg[0], player.global_position, player.rotation.y])
	cart.let_go()
	await physics_frame
	var fed: ScrapComponent = parts[line.carted[3]]
	check(_aim_at(fed), "At the rollers, aim at a sheet")
	press_e()
	check(line.held == fed.id, "Take it off")
	check(process_load(fed.id, ScrapLine.scrap_for(fed.data)), "And feed it")

func _has(title: String) -> bool:
	return line.catalog.values().any(func(spec: Dictionary) -> bool: return spec.title == title)

# What rides on the cart: nothing is set on it, and the plot editor can take it away.
func _carted() -> void:
	DirAccess.remove_absolute(slot)
	check(appliances().save(slot).is_empty(), "Stage the appliances again")
	await _load()
	await _to(OPEN, 0.0)
	cart.let_go()
	await physics_frame
	var id := device_id("washer")
	var members := parts.values().filter(func(part: ScrapComponent) -> bool: return part.data.get("object_id") == id and not part.packed)
	var tops := members.filter(func(part: ScrapComponent) -> bool:
		var top := Surface.top_of(part)
		return Surface.under({"collider": part, "position": Vector3(0, top.end.y, 0), "normal": Vector3.UP}))
	check(not tops.is_empty(), "Off the cart, the washer has a top to set things on")
	check(game.town.pick_up_device(members[0]) and cart.load_held(), "Stand it on the cart: %s" % [said.slice(-1)])
	await physics_frame
	check(tops.all(func(part: ScrapComponent) -> bool:
		var top := Surface.top_of(part)
		return not Surface.under({"collider": part, "position": Vector3(0, top.end.y, 0), "normal": Vector3.UP})),
		"Nothing is set on it there")
	game.town.sync_frame(id, {})
	await physics_frame
	check(line.carted_devices.is_empty() and not cart.laden() and not parts.values().any(
			func(part: ScrapComponent) -> bool: return part.data.get("object_id") == id), "The editor takes it off the cart")
	_at_brackets()
	press_e()
	check(cart.at_home(), "And the cart hangs up")

# Leaving the job leaves the loads behind, like anything else left at the house.
func _finished() -> void:
	await _load()
	current_scene = game
	await _to(OPEN, 0.0)
	cart.let_go()
	await physics_frame
	_take(["washer", "left"])
	check(cart.load_held(), "A sheet on")
	await physics_frame
	var fridge: ScrapComponent = parts[device_id("dryer") + "/drum"]
	_take(["dryer", "rear"])
	check(cart.load_held(), "And another")
	line.state.refined.metal = line.job.minimum_iron
	line.melted = line.job.minimum_iron
	var old := game.get_instance_id()
	game.contract_screen.show()
	game._end_contract()
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene.get_instance_id() != old:
			break
	for i in 8:
		await physics_frame
	game = current_scene
	check(game != null and game.get_instance_id() != old, "The contract ends with loads on the cart")
	if game:
		check(game.state.line.carted.is_empty() and game.state.line.carted_devices.is_empty(), "They stay behind")

# Behind the truck, facing its back.
func _behind(z: float) -> void:
	var crawler: Node3D = game.town.crawler
	var way := crawler.global_basis.z
	await _to(crawler.to_global(Vector3(0, -1.08, z)) * Vector3(1, 0, 1) + Vector3.UP * 0.02, atan2(-way.x, -way.z))

func _nose() -> float:
	return game.town.crawler.to_local(cart.to_global(Vector3(0, 0, _far_end()))).z

# The ramp as it is now that it folds: nothing closes onto the cart, and the cart goes into neither it
# nor the closed door.
func _ramp() -> void:
	DirAccess.remove_absolute(slot)
	await _load(true)
	var crawler: Node3D = game.town.crawler
	var ramp: RampDoor = crawler.ramp
	_load_up_far("Front sheet 3")
	await physics_frame
	ramp.snap(true)
	await physics_frame
	await _behind(-8.0)
	await _push(Vector3.FORWARD, 260)
	check(_nose() > -1.0 and _nose() < 0.0, "With the back shut the ground there is free, up to the truck: %.2f" % _nose())
	cart.let_go()
	player.global_position = OPEN
	await physics_frame
	await physics_frame
	check(ramp.press() == "Something is in the way" and ramp.goal == 1.0, "It will not come down on the cart: " + ramp.blocker())
	_at_handle()
	await physics_frame
	press_e()
	await _push(Vector3.BACK, 200)
	check(_nose() < -4.5, "Drawn back out: %.2f" % _nose())
	check(ramp.press().is_empty(), "Now it comes down: " + ramp.blocker())
	await _push(Vector3.FORWARD, 100)
	check(ramp.moving() or ramp.progress == 0.0, "Still on its way or down")
	for i in 260:
		await physics_frame
	await _push(Vector3.FORWARD, 100)
	check(ramp.progress == 0.0 or not ramp.waiting.is_empty(), "Down, or waiting for the cart")
	check(Push.touching(cart, cart.global_transform).is_empty(), "And the cart is in none of it")
	await _push(Vector3.BACK, 200)
	for i in 260:
		await physics_frame
	check(ramp.progress == 0.0, "Down once the cart is out of the way")
	check(ramp.press().is_empty(), "Send it up again: " + ramp.blocker())
	await physics_frame
	for i in 60:
		await physics_frame
	await _push(Vector3.FORWARD, 200)
	check(Push.folding_into_cart(cart) == null, "Not pushed into the moving ramp")
	ramp.snap(false)
	await physics_frame
	# A long sheet hanging over the ramp from the side.
	cart.let_go()
	var side := crawler.global_basis.x
	cart.stand_at(Push.pose(crawler.to_global(Vector3(-3.4, -1.08, -3.0)) * Vector3(1, 0, 1), atan2(-side.x, -side.z)))
	cart.arrange()
	await physics_frame
	player.global_position = OPEN
	await physics_frame
	await physics_frame
	check(ramp.press() == "Clear the ramp first", "Nor closes with a sheet over it: " + ramp.blocker())

# Load a part while the cart stands in the open, where nothing is in the way of it.
func _load_up_far(title: String) -> ScrapComponent:
	cart.stand_at(Push.pose(Vector3(0.6, 0.02, -84), 0.0))
	return _load_up(title)

func _rollers() -> void:
	DirAccess.remove_absolute(slot)
	await _load(true)
	var scrapper: Scrapper = game.town.scrapper
	scrapper.snap(false)
	for title: String in ["Front sheet 3", "Front sheet 5", "Front sheet 6", "Front sheet 8"]:
		_load_up_far(title)
		await physics_frame
	var along := scrapper.global_basis.z
	var under := scrapper.to_global(Vector3(2.3, 0, -1.4)) * Vector3(1, 0, 1) + Vector3.UP * 0.02
	cart.stand_at(Push.pose(under, atan2(-along.x, -along.z)))
	cart.arrange()
	await physics_frame
	check(scrapper.press() == "Something is in the way" and scrapper.goal == 0.0,
		"The rollers do not fold down onto the load: " + scrapper.blocker())
	var away := scrapper.to_global(Vector3(5.0, 0, 0)) * Vector3(1, 0, 1) + Vector3.UP * 0.02
	var out := scrapper.global_basis.x
	await _to(away, atan2(out.x, out.z))
	await physics_frame
	check(scrapper.press().is_empty(), "With the cart away they do: " + scrapper.blocker())
	for i in 30:
		await physics_frame
	await _push(Vector3.FORWARD, 200)
	check(Push.folding_into_cart(cart) == null, "Not pushed into the moving rollers")

func _radio() -> void:
	DirAccess.remove_absolute(slot)
	check(appliances().save(slot).is_empty(), "Stage the appliances once more")
	await _load()
	var radio: WorkshopRadio = game.radio
	await _to(OPEN, 0.0)
	cart.let_go()
	await physics_frame
	_take(["washer", "left"])
	_press_at_cart()
	var sheet: ScrapComponent = parts[line.carted[0]]
	check(radio.take(), "Take the radio")
	player.global_position = cart.to_global(Vector3(-1.4, 0, -1.4)) + Vector3.UP * 0.02
	look(sheet.to_global(Vector3.ZERO))
	radio.aim()
	check(not radio.spot.get("problem", "").is_empty(), "The radio is not set on a load: %s" % radio.spot)
	select_key(KEY_G)
	check(radio.carried, "G does not set it down there")
	player.global_position = cart.to_global(Vector3(0, 0, 1.1)) + Vector3.UP * 0.02
	look(cart.to_global(Vector3(0, Art.GRIP, 0)))
	await physics_frame
	check(tool.target == cart.handle and cart.card(cart.handle)[2] == "Put the radio down first"
		and not KeyBar.entries(tool).any(func(entry: Dictionary) -> bool: return entry.get("text") == "Load"),
		"The card says to put it down: %s" % [cart.card(cart.handle)])
	press_e()
	check(not cart.pushed, "And the cart is not taken")
	if radio.carried:
		radio.go_home()
	# Standing on the ground ahead of the cart, it stops it and stays.
	check(radio.take(), "Take it again")
	player.global_position = OPEN + Vector3(0, 0, -3.6)
	player.rotation.y = 0.0
	look(OPEN + Vector3(0, 0, -5.0))
	await physics_frame
	check(tool.drop(), "Set it on the ground")
	var stood := radio.global_transform
	await _to(OPEN, 0.0)
	await _push(Vector3.FORWARD, 120)
	check(radio.global_transform.is_equal_approx(stood) and _reach(cart.global_transform).is_empty(), "The cart stops at it")
	await _push(Vector3.BACK, 40)
	look(radio.global_position)
	select_key(KEY_G)
	check(not cart.pushed and not radio.carried and radio.global_transform.is_equal_approx(stood), "Pushing, G only lets go")
	for gear: Gear in [game.town.worktable, game.town.ladder, radio]:
		check(gear.take() and cart.card(cart.handle)[2] == "Put the %s down first" % gear.title, "The %s too" % gear.title)
		_offers_nothing(gear.title + " in hand")
		gear.go_home()
	await _to(OPEN, 0.0)
	check(cart.pushed, "Pushing")
	_offers_nothing("pushing")
	cart.let_go()
	check(game.hud.fold_prompt(game.town.scrapper).begins_with("[ E ]")
		and game.hud.furnace_prompt(0) != "", "With empty hands the buttons offer E again")

# No card for a button may offer E while E would set the load down or let go.
func _offers_nothing(label: String) -> void:
	var found: Array[String] = [game.hud.fold_prompt(game.town.scrapper), game.hud.fold_prompt(game.town.crawler.ramp),
			game.hud.furnace_prompt(0)]
	check(not found.any(func(text: String) -> bool: return text.contains("[ E ]")), "No [ E ] on a button, %s: %s" % [label, found])

# Loading with the player on the deck would leave them inside the load.
func _on_the_deck() -> void:
	DirAccess.remove_absolute(slot)
	check(appliances().save(slot).is_empty(), "Stage the appliances again")
	for what: String in ["sheet", "washer", "fridge"]:
		await _load()
		await _to(OPEN, 0.0)
		cart.let_go()
		var on_deck := cart.to_global(Vector3(0, Art.DECK_TOP + 0.02, -1.2))
		var beside := cart.to_global(Vector3(-0.95, 0.02, -1.2))
		if what == "sheet":
			_take(["washer", "left"])
		else:
			var id := device_id(what)
			var body: ScrapComponent
			for part: ScrapComponent in parts.values():
				if part.data.get("object_id") == id and not part.packed:
					body = part
					break
			check(game.town.pick_up_device(body), "Lift the %s" % what)
		player.global_position = on_deck
		await physics_frame
		check(not cart.load_held() and said[-1] == "Step off the cart first" and line.hands_full(),
			"Not around the player, %s: %s" % [what, said.slice(-1)])
		player.global_position = beside
		await physics_frame
		check(cart.load_held(), "From close beside the %s goes on: %s" % [what, cart.load_blocker() if line.hands_full() else ""])
		var from := player.global_position
		for i in 60:
			await physics_frame
			player.step(Vector3.LEFT, player.walk_speed, 1.0 / 60.0)
		check(player.global_position.distance_to(from) > 0.5, "And the player walks away")

func _depot() -> void:
	game.free()
	await process_frame
	game = PLOT.instantiate()
	game.interactive = false
	game.plot_path = slot
	game.opens_on = preload("res://data/maps/depot.tres")
	root.add_child(game)
	var crawler: Node3D = game.get_node("Crawler")
	check(game.town.cart == null and crawler.get_node("CartStand/HungCart") != null
		and crawler.get_node("CartStand").collision_layer == 0, "In the depot it only hangs there")
