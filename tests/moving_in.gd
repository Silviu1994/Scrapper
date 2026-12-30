extends "res://tests/play_fixture.gd"

# Moving in: the player's four things wait in a bag on the bunk and are put in their places by hand, with
# the player's own aim and E. Only the test's own files are used.
const Belongings := preload("res://scripts/belongings/belongings.gd")
const Layout := preload("res://scripts/factory/truck_layout.gd")
const DEPOT := preload("res://data/maps/depot.tres")
const STREET := preload("res://data/maps/street.tres")
const NODES := {"bear": "TeddyBear", "car": "ToyCar", "plant": "Plant"}
# Places in the cab to stand and look from, x and z. The first that is free and sees it is taken.
const STANDS: Array[Vector2] = [Vector2(-0.4, 1.2), Vector2(-0.3, 2.0), Vector2(0.3, 2.2), Vector2(0.7, 2.2),
	Vector2(0.0, 2.9), Vector2(1.6, 2.9), Vector2(1.7, 3.3), Vector2(0.1, 3.3), Vector2(-0.6, 3.0), Vector2(0.4, 0.8)]

var sol := folder + "/sol.json"
var own: Node3D # The scene's belongings.

func _initialize() -> void:
	spare_tools = []
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.new_game = true
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	await _first_view()
	await _order(["picture", "bear", "car", "plant"])
	await _picture_as_today()
	await _order(["plant", "car", "bear", "picture"])
	await _holding()
	await _skipping()
	await _older_saves()
	await _left_until_the_house()
	finish()

func _open() -> void:
	paused = false
	await restore(true)
	current_scene = game
	own = game.town.belongings

func _new() -> void:
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	await _open()
	game._signed("Ana")

func _saved() -> SolSave:
	var kept := SolSave.new(sol)
	kept.read()
	return kept

func _cab() -> Node3D:
	return game.town.crawler.get_node("Cab")

func _shown(key: String) -> bool:
	if key == "picture":
		return game.town.picture.visible and game.town.picture.collision_layer > 0
	return (_cab().find_child(NODES[key], true, false) as Node3D).visible

# Exactly these are in their places, the rest are in the bag, and nothing is in two places.
func _as(placed: Array, label: String) -> void:
	var shown := Belongings.all().filter(_shown)
	var want := Belongings.all().filter(func(key: String) -> bool: return key in placed)
	var waits := want.size() < 4
	check(shown == want and own.placed.size() == want.size() and own.held() == null and line.held_gear.is_empty()
		and own.bag.visible == waits and (own.bag.collision_layer > 0) == waits,
		"%s: in place %s, bag %s. Got %s" % [label, want, "waits" if waits else "gone", shown])

# Looks at the point from a free place in the cab until the crosshair is on the target.
func _aim(point: Vector3, target: Node3D) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	for stand: Vector2 in STANDS:
		var at := _cab().to_global(Vector3(stand.x, 0.02, stand.y))
		query.transform.origin = at + player.get_node("Collider").position
		if not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			continue
		player.global_position = at
		look(point)
		if tool.target == target:
			return true
	return false

func _at_bag() -> bool:
	return _aim(own.bag.global_position + Vector3.UP * 0.15, own.bag)

func _at_spot(thing: Node3D) -> bool:
	var spot: Node3D = thing.hooks
	var box: AABB = thing.row.box
	return _aim(spot.global_transform * box.get_center(), spot)

# E on the bag until the wanted thing is in the hands, putting the others back.
func _take(key: String) -> bool:
	for i in 8:
		if not _at_bag():
			return false
		press_e()
		if own.held() and own.held().row.key == key:
			return true
	return false

func _place(key: String) -> void:
	check(_take(key), "Take the %s out of the bag" % key)
	var thing: Node3D = own.held()
	if not thing:
		return
	check(_at_spot(thing), "Aim at the place of the %s" % key)
	check(own.card(tool.target)[2] == "[ E ]   Set it down", "Its card offers to set it down: %s" % [own.card(tool.target)])
	press_e()
	check(own.held() == null and key in _saved().start_state().placed, "The %s is set down and saved" % key)

func _first_view() -> void:
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	await _open()
	check(game.sheet.visible, "A new game asks for the name")
	_as([], "Before signing")
	game._signed("Ana")
	check(_saved().start_state().placed == [], "Signing writes down an empty cab")
	var truck: Node3D = game.town.crawler
	var at := truck.to_local(player.global_position)
	check(at.z > 1.0 and at.z < Layout.cab_start(truck.sections.size()) and absf(at.x) < 1.5 and absf(at.y) < 0.1,
		"The player arrives in the trailer, at its front door: %s" % at)
	var middle: Vector3 = own.bag.global_position + Vector3.UP * 0.15
	var ray := PhysicsRayQueryParameters3D.create(player.eyes.global_position, middle, 3, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	check(hit and hit.collider == own.bag, "The bag is seen from there: %s" % [hit.get("collider")])
	var forward := -player.global_basis.z
	check(rad_to_deg(forward.angle_to((middle - player.eyes.global_position).slide(Vector3.UP))) < 35.0,
		"and it is in the first view")
	check(_at_bag() and own.card(tool.target) == ["Your bag", "", "[ E ]   Take out the family picture", true],
		"The bag says what comes out first: %s" % [own.card(tool.target)])

# Each placed and the game closed after it.
func _order(keys: Array) -> void:
	await _new()
	var done := []
	for key: String in keys:
		_place(key)
		done.append(key)
		_as(done, "%s set down" % key)
		await _open()
		_as(done, "after quitting")
		var listed: Array = _saved().start_state().placed
		check(listed == done, "Each is written once, in the order placed: %s" % [listed])

# With everything placed the picture is the workshop's own again.
func _picture_as_today() -> void:
	var picture: FamilyPicture = game.town.picture
	check(_aim(picture.global_position, picture), "Aim at the picture")
	select_key(KEY_G)
	check(picture.carried and line.held_gear == "picture", "G takes it, as before the bag")
	check(_aim(picture.hooks.global_position + Vector3.DOWN * 0.08, picture.hooks), "Aim at its shelf")
	press_e()
	check(picture.at_home() and not line.hands_full(), "and it goes back on its shelf")

func _holding() -> void:
	await _new()
	check(_take("bear"), "Take the bear")
	await _open()
	_as([], "Quit with the bear in hand")
	check(_take("bear"), "Take the bear again")
	var bear: Node3D = own.held()
	check(line.hands_full() and not tool.wrench.visible and not tool.screwdriver.visible, "Hands full, no tool")
	for code: Key in [KEY_G, KEY_R, KEY_T]:
		player.global_position = _cab().to_global(Vector3(0.3, 0.02, 2.0))
		look(_cab().to_global(Vector3(0.3, 0.0, 3.0)))
		select_key(code)
		check(own.held() == bear, "%s elsewhere keeps it in the hands" % OS.get_keycode_string(code))
	turn_bolt(1.0)
	check(own.held() == bear, "A click throws nothing")
	var seat := wheel()
	check(_aim(_cab().to_global(Vector3(WheelSeat.SEAT.x, 1.2, Layout.CAB_DEPTH - 1.3)), seat), "Aim at the wheel")
	press_e()
	check(not game.sitting.seat and own.held() == bear and game.hud.message == "Put the teddy bear down first",
		"The wheel refuses: %s" % game.hud.message)
	player.global_position = game.kiosk.global_position * Vector3(1, 0, 1) + game.kiosk.global_basis.z * 1.8
	look(game.kiosk.global_position + Vector3.UP * 1.4)
	press_e()
	check(not game.kiosk_screen.visible and own.held() == bear, "The kiosk refuses")
	var ladder: Ladder = game.town.ladder
	player.global_position = ladder.global_position * Vector3(1, 0, 1) + ladder.hooks.global_basis.z * 1.6
	look(ladder.global_position)
	check(tool.target == ladder or tool.target == ladder.hooks, "Aim at the ladder")
	press_e()
	select_key(KEY_G)
	check(not ladder.carried and ladder.at_home() and own.held() == bear, "The ladder is left alone")
	press_escape()
	press_escape()
	check(not paused and own.held() == bear, "The menu leaves it in the hands")
	select_key_root(KEY_M)
	check(game.manual.visible, "The manual opens")
	select_key_root(KEY_M)
	check(not game.manual.visible and own.held() == bear, "and leaves it in the hands")
	check(_at_bag() and own.card(tool.target)[2] == "[ E ]   Put it back", "The bag offers to take it back")
	press_e()
	_as([], "Put back")
	check(_at_bag() and own.card(tool.target)[2] == "[ E ]   Take out the toy car", "and offers the next one")
	press_e()
	game._unstick()
	_as([], "I'm stuck with the car in hand")

# A key as the window gets it.
func select_key_root(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key)

func _skipping() -> void:
	await _new()
	_place("picture")
	_place("bear")
	check(_take("car"), "Hold the car")
	press_escape()
	var old := game.get_instance_id()
	game.hud.skip_button.pressed.emit()
	game.skip_question.confirm.pressed.emit()
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene.get_instance_id() != old:
			break
	await adopt()
	own = game.town.belongings
	var kept := _saved().start_state()
	check(kept.fridge == "skipped" and kept.placed == Belongings.all(), "Skipping places everything: %s" % [kept])
	_as(Belongings.all(), "Skipped halfway")

func _older_saves() -> void:
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	var before := SolSave.new(sol)
	check(before.set_player_name("Ana").is_empty() and before.set_start_state({"signed": true, "fridge": "open"}).is_empty(),
		"Save a start from before the bag")
	await _open()
	_as(Belongings.all(), "A save that says nothing of the things")
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	before = SolSave.new(sol)
	check(before.set_player_name("Ana").is_empty() and before.bring_back("One house", 3, [] as Array[Dictionary], 3, 2).is_empty()
		and before.hand_in().is_empty(), "Save a finished job from before")
	await _open()
	_as(Belongings.all(), "A finished save")

func _left_until_the_house() -> void:
	await _new()
	check(game.save.finish_start(0, [] as Array[Dictionary], 1, 1).is_empty(), "The demo job is done, the bag untouched")
	await _open()
	check(game.map == DEPOT and game.sitting.seat != null, "At the wheel in the depot")
	_as([], "After the demo job")
	hand_in_and_take()
	check(await drive("One house"), "Drive to the house")
	await adopt()
	own = game.town.belongings
	game._stand_up()
	check(game.map == STREET, "At the family house")
	_as([], "At the house")
	for key: String in Belongings.all():
		_place(key)
	_as(Belongings.all(), "Emptied at the house")
	await _open()
	_as(Belongings.all(), "after quitting there")
