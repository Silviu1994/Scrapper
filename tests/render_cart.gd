extends "res://tests/play_fixture.gd"

# Pictures of the push cart: hung on the truck, standing, pushed, loaded, by the rollers and the house
# door, and in the two bigger sizes. Run with a window; the files are named demo_cart_*.
const Push := preload("res://scripts/cart/cart_push.gd")
const Art := preload("res://scripts/cart/cart_art.gd")
const OPEN := Vector3(9, 0.02, -69)
const SIZES := ScrapLine.SETTINGS.sizes

var cart: Cart
var camera: Camera3D

func run() -> void:
	await _load()
	await _hung()
	await _standing()
	await _pushing("empty")
	var i := 0
	for one in SIZES:
		set("workshop", one)
		await _load()
		await _sizes(i)
		i += 1
	set("workshop", SIZES[0])
	await _whole("Washing machine", "washer")
	await _whole("Refrigerator", "fridge")
	await _long(["Front sheet 1", "Front sheet 2", "Front sheet 3", "Front sheet 5"], "wall4")
	await _long(["Front roof sheet 1 lower", "Front roof sheet 2 lower", "Front roof sheet 1 upper", "Front roof sheet 2 upper"], "roof4", true)
	await _long(["Front lining 5"], "lining")
	await _long(["Front post 1"], "post")
	await _long([], "arms_in")
	DirAccess.remove_absolute(slot)
	finish()

func _load() -> void:
	DirAccess.remove_absolute(slot)
	await restore(true)
	cart = game.town.cart
	camera = Camera3D.new()
	game.add_child(camera)

func capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://demo_cart_" + label + ".png")
	print(file)
	root.get_texture().get_image().save_png(file)

# A picture from a camera of its own, without the HUD.
func _shot(label: String, from: Vector3, at: Vector3, fov := 50.0) -> void:
	game.hud.hide()
	camera.fov = fov
	camera.look_at_from_position(from, at)
	camera.make_current()
	await capture(label)

# What the player sees, HUD and all.
func _view(label: String, point: Vector3) -> void:
	game.hud.show()
	player.eyes.make_current()
	look(point)
	game.hud.queue_redraw()
	await process_frame
	await capture(label)

func _hung() -> void:
	var stand: CartStand = cart.stand
	var middle := stand.to_global(Vector3(0, 0.7, 0.3))
	await _shot("hung", stand.to_global(Vector3(-2.0, 1.2, 3.6)), middle)
	await _shot("hung_front", stand.to_global(Vector3(0, 0.9, 3.4)), middle)
	await _shot("hung_truck", stand.to_global(Vector3(-6.5, 1.6, 7.5)), stand.to_global(Vector3(1.0, 0.8, 0)), 55.0)
	player.global_position = stand.to_global(Vector3(0.1, 0, 2.3)) * Vector3(1, 0, 1) + Vector3.UP * 0.02
	await _view("card_brackets", stand.to_global(Vector3(0.0, 0.6, 0.4)))

func _place(point: Vector3, yaw: float) -> void:
	cart.let_go()
	cart.stand_at(Push.pose(point, yaw))
	player.global_position = point
	player.rotation.y = yaw
	await physics_frame
	await physics_frame

func _standing() -> void:
	await _place(OPEN, PI / 2)
	player.global_position += Vector3(0, 0, 8)
	var middle := cart.to_global(Vector3(0, 0.4, -1.05))
	await _shot("side", cart.to_global(Vector3(-3.0, 1.0, -1.05)), middle, 45.0)
	await _shot("front_quarter", cart.to_global(Vector3(1.9, 1.35, -3.9)), middle, 45.0)
	await _shot("handle_quarter", cart.to_global(Vector3(-1.7, 1.55, 1.5)), middle, 45.0)
	player.global_position = cart.to_global(Vector3(0.5, 0, 1.1)) + Vector3.UP * 0.02
	await _view("card_handle", cart.to_global(Vector3(0, Art.GRIP, 0)))

func _pushing(label: String) -> void:
	await _place(OPEN, PI / 2)
	cart.grab()
	await physics_frame
	await _view("pushing_" + label, cart.to_global(Vector3(0, 0.25, -1.55)))
	await _view("pushing_" + label + "_ahead", cart.to_global(Vector3(0, 0.7, -3.0)))
	cart.let_go()

func _find(object: String, key: String) -> String:
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		if spec.get("object_title", "") == object and spec.get("key", "") == key and id not in line.carted and line.held != id:
			return id
	return ""

# Straight onto the cart, past the walking about.
func _put_on(row: Array) -> bool:
	var id := _find(row[0], row[1])
	if id.is_empty() or not strip(id):
		print("no ", row)
		return false
	var done := cart.load_held()
	if not done:
		print(cart.load_blocker(), " ", row)
		game.town.drop_at(Vector3(20, 0.5, -60))
	return done

const SHEETS := [["Wardrobe", "wardrobe_doors"], ["Washing machine", "left"], ["Washing machine", "top"], ["Sol hatchback", "door_l"],
		["Washing machine", "door"], ["Dryer", "left"], ["Dryer", "right"], ["Washing machine", "right"], ["Dryer", "front"],
		["Dryer", "top"], ["Washing machine", "rear"], ["Dryer", "rear"], ["Dryer", "door"], ["Dishwasher", "left"], ["Dishwasher", "right"],
		["Refrigerator", "top"], ["Washing machine", "front"]]
const PARTS := [["Washing machine", "motor"], ["Washing machine", "board"], ["Washing machine", "pump"], ["Refrigerator", "compressor"],
		["Dryer", "motor"], ["Dryer", "board"], ["Washing machine", "heating_element"], ["Dryer", "heating_element"],
		["Electric oven", "board"], ["Dishwasher", "motor"], ["Dishwasher", "pump"], ["Dishwasher", "board"], ["Dishwasher", "heating_element"],
		["Microwave", "board"], ["Microwave", "transformer"], ["Microwave", "magnetron"], ["Refrigerator", "board"]]

# A whole appliance from the house on the deck.
func _whole(object: String, label: String) -> void:
	await _load()
	for part: ScrapComponent in parts.values():
		if part.data.get("object_title", "") == object and not part.packed:
			if game.town.pick_up_device(part):
				break
	if line.held_device.is_empty():
		print("no ", object)
		return
	await _place(OPEN, PI / 2)
	if not cart.load_held():
		print(object, ": ", cart.load_blocker())
		return
	await physics_frame
	var middle := cart.to_global(Vector3(0, 0.85, -1.0))
	await _shot(label, cart.to_global(Vector3(-2.6, 1.9, -3.2)), middle, 45.0)
	await _shot(label + "_side", cart.to_global(Vector3(-3.6, 1.2, -0.9)), middle, 45.0)
	player.global_position = cart.to_global(Vector3(0, 0, 1.0)) + Vector3.UP * 0.02
	cart.grab()
	await physics_frame
	await _view(label + "_pushing", cart.to_global(Vector3(0, 0.6, -2.0)))
	cart.let_go()

# Loose parts of the house on the cart, as if already unscrewed.
func _long(titles: Array, label: String, pushing := false) -> void:
	await _load()
	await _place(OPEN, PI / 2)
	for title: String in titles:
		for id: String in line.catalog:
			if line.catalog[id].title == title:
				var work := []
				work.resize(line.catalog[id].get("bolts", 0))
				work.fill(1.0)
				line.bolts[id] = work
				line.ready.append(id)
				for i in work.size():
					parts[id].update_bolt(i, 1.0)
				if not game.town.pick_up(parts[id]) or not cart.load_held():
					print("no ", title, " ", cart.load_blocker() if line.held else "")
				break
	for i in 40:
		await physics_frame
	var middle := cart.to_global(Vector3(0, 0.6, -2.0))
	await _shot(label + "_side", cart.to_global(Vector3(-5.2, 1.5, -2.0)), middle, 45.0)
	await _shot(label, cart.to_global(Vector3(-2.8, 2.4, -5.2)), middle, 45.0)
	if pushing:
		player.global_position = cart.to_global(Vector3(0, 0, 1.0)) + Vector3.UP * 0.02
		cart.grab()
		await physics_frame
		await _view(label + "_pushing", cart.to_global(Vector3(0, 0.5, -3.0)))
		await _view(label + "_pushing_ahead", cart.to_global(Vector3(0, 1.2, -8.0)))
		cart.let_go()

func _sizes(size: int) -> void:
	await _place(OPEN, PI / 2)
	var wanted: int = cart.size.cart_loads
	var loaded := 0
	for row: Array in SHEETS:
		if cart.count("deck") < wanted:
			_put_on(row)
	for row: Array in PARTS:
		if cart.count("bin") < wanted:
			_put_on(row)
	print("loaded ", cart.count("deck"), " and ", cart.count("bin"))
	await physics_frame
	var middle := cart.to_global(Vector3(0, 0.45, Art.front(cart.size) * 0.5))
	var far := 1.0 + size * 0.14
	player.global_position = cart.to_global(Vector3(0.5, 0, 6.0))
	await _shot("loaded_%d" % wanted, middle + cart.global_basis * Vector3(-2.3, 1.45, -1.5) * far, middle, 45.0)
	if size:
		return
	await _shot("loaded_side", middle + cart.global_basis * Vector3(-3.0, 0.6, 0), middle, 45.0)
	var bin := cart.to_global(Vector3(0, 0.35, -0.47))
	await _shot("bin", bin + cart.global_basis * Vector3(0.45, 0.85, 0.75), bin, 45.0)
	await _place(OPEN, PI / 2)
	cart.grab()
	await physics_frame
	await _view("pushing_full", cart.to_global(Vector3(0, 0.25, -1.4)))
	cart.let_go()
	player.global_position = cart.to_global(Vector3(-1.5, 0, -0.6)) + Vector3.UP * 0.02
	await _view("card_load", cart.to_global(Vector3(0, 0.45, -1.0)))
	# Carrying: the bar says E Load.
	var id := _find("Electric oven", "rear")
	strip(id)
	await _view("card_full", cart.to_global(Vector3(-0.56, 0.4, -1.3)))
	game.town.drop_at(Vector3(20, 0.5, -62))
	var one: String = line.carted[0]
	game.town.pick_up(parts[one])
	await _view("card_loading", cart.to_global(Vector3(-0.56, 0.4, -1.3)))
	cart.load_held()
	var crawler: Node3D = game.town.crawler
	game.town.scrapper.snap(true)
	await _place(crawler.to_global(Vector3(-5.6, -1.06, 8.6)), crawler.global_rotation.y)
	await _shot("rollers", crawler.to_global(Vector3(-9.5, 1.2, 2.5)), crawler.to_global(Vector3(-3.8, -0.4, 6.4)), 55.0)
	var house: Dictionary = game.plot.items.filter(func(item: Dictionary) -> bool: return item.key == "frame")[0]
	var floor_at: Transform3D = game.plot.pose_of(house)
	var door: Vector3 = floor_at * Vector3(-0.4, 0, 10.6)
	door.y = 0.02
	await _place(door + Vector3(2.4, 0, 0), PI / 2)
	await _shot("house_door", door + Vector3(4.6, 2.4, 4.4), door + Vector3(-0.3, 0.6, -1.0), 52.0)
