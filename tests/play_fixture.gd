extends SceneTree

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const PLOT := preload("res://scenes/plot.tscn")
const Slots := preload("res://scripts/factory/workshop_slots.gd")
const STEP := 1.0 / 60.0

var game: Node
var player: FirstPersonController
var tool: SalvageTool
var state: GameState
var passed := 0
var failures := 0

var folder := "user://test-plot-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var slot := folder + "/plot.json"

var line: ScrapLine
var parts: Dictionary
# The cutter, so the steel of a test can be cut. A test of a new game empties it.
var spare_tools: Array[String] = ["powered"]
var workshop: WorkshopSize # A bigger one than the game starts with, or null.

func run() -> void:
	pass

func _initialize() -> void:
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	run.call_deferred()

func finish() -> void:
	if not failures:
		for name in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + "/" + name)
		DirAccess.remove_absolute(folder)
	print("%d/%d passed" % [passed, passed + failures])
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

# Every component of the place not on the parts rack yet goes there, as if taken off and stored, the
# largest first, as a player packs them. False: one of them found no room. With "only", just those.
func rack_components(only: Array = []) -> bool:
	var waiting := (only if only else line.catalog.keys()).filter(func(id: String) -> bool:
		return line.is_valuable(id) and id not in line.racked_parts)
	waiting.sort_custom(func(a: String, b: String) -> bool: return _bulk(a) > _bulk(b))
	for id: String in waiting:
		var size := Slots.size_of(line.catalog[id])
		var slot := []
		for row in Slots.HEIGHTS.size():
			if Slots.fits(size, row):
				slot = Slots.nearest(line.racked_parts, line.catalog, row, -Slots.WIDTH * 0.5, size, 0)
			if slot:
				break
		if not slot:
			return false
		var work := []
		work.resize(line.catalog[id].bolts)
		work.fill(1.0)
		line.bolts[id] = work
		line.ready.erase(id)
		line.dropped[id] = [0.0, 0.0, 0.0]
		line.racked_parts[id] = slot
		game.town.place_on_rack(game.town.parts[id])
	line.state.inventory_changed.emit()
	return true

func _bulk(id: String) -> float:
	var size := Slots.size_of(line.catalog[id])
	return size.x * size.y * size.z

# A job of a suite's own, that asks for iron and no components, whatever stands in the place.
func iron_job(minimum: int) -> void:
	line.job = {"kinds": {}, "components": 0, "found": 0, "iron": 2 * minimum, "minimum_iron": minimum}
	line.state.inventory_changed.emit()

func press_e() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	player.handle_control(key)

# Everything the F6 list offers in a row, front towards the ramp. IDs follow the catalog order.
static func appliances() -> PlotLayout:
	var layout := PlotLayout.new()
	for i in Devices.KEYS.size():
		# Ten fit across the plot. The rest start a second row nearer the ramp.
		@warning_ignore("integer_division")
		var device := {"key": Devices.KEYS[i], "x": -200 + i % 10 * 50, "z": -760 + i / 10 * 40, "turn": 2}
		assert(layout.floor_problem(device).is_empty())
		layout.floor_devices[device_id(Devices.KEYS[i])] = device
	return layout

static func device_id(key: String) -> String:
	return "device_%d" % (Devices.KEYS.find(key) + 1)

# Load My Plot from this test's own layout file. Without one, the plot is left empty
# unless the test asks for the street that a first visit finds.
func restore(street := false) -> void:
	if not street and not FileAccess.file_exists(slot):
		PlotLayout.new().save(slot)
	if game:
		game.queue_free()
		await process_frame
	game = PLOT.instantiate()
	game.interactive = false
	game.plot_path = slot
	game.spare_tools = spare_tools.duplicate()
	if workshop:
		game.get_node("GameState").line.workshop = workshop
	root.add_child(game)
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame

# Take a part off after everything that covers it, and leave it in the player's hands.
func strip(id: String) -> bool:
	for required: String in line.catalog[id].requires:
		if not line.detached(required) or required in line.ready:
			if not strip(required) or not game.town.drop_at(Vector3(-15 + line.dropped.size(), 0.3, -62)):
				return false
	var part: ScrapComponent = parts[id]
	if not line.detached(id):
		for i in part.bolts.size():
			if not game.town.turn(part, i, 10):
				return false
	put_ladder_back()
	return game.town.pick_up(part) and line.held == id

func press_escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key)

func select_key(code: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	player.handle_control(key)

# Only use station E interactions for transfers. Advance processing clocks
# explicitly so no simulated travel time can hide a missing delivery.
func process_load(id: String, yielded: int) -> bool:
	var iron := state.refined.metal
	var before := line.scrap
	if line.held != id or not use_machine("Recycler") or line.shredding != id or line.held:
		return false
	line.advance(30)
	# Shredding only collects scrap. Nothing melts without the button.
	return (state.refined.metal == iron and line.scrap == before + yielded
		and line.shredding.is_empty() and line.held.is_empty() and not line.melting
		and not line.accept_component(id))

func look(point: Vector3) -> void:
	var delta := point - player.eyes.global_position
	player.rotation.y = atan2(-delta.x, -delta.z)
	player.eyes.rotation.x = asin(delta.normalized().y)
	tool.scan(0)

# Only accept a real camera hit from a standing position clear of colliders.
func sight(id: String, bolt := -1) -> bool:
	var part: ScrapComponent = parts[id]
	put_ladder_back()
	var point := part.global_position if bolt < 0 else part.bolts[bolt].global_position
	var direction: Vector3 = line.catalog[id].approach
	if absf(direction.y) > 0.9:
		# Work on an upward face from the front of the object.
		direction = line.catalog[id].object_basis.z
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	# A lamp in a corner can leave only a slanting place to stand, tried after all the others.
	for angles: Array in [[0, 0.5, -0.5, PI / 2, -PI / 2, PI, PI - 0.5, PI + 0.5], [1.1, -1.1]]:
		for radius: float in [1.5, 0.9, 2.2]:
			for angle: float in angles:
				var pos := point + direction.rotated(Vector3.UP, angle) * radius
				pos.y = game.plot.Platform.height_at(game.plot, pos) + 0.01
				query.transform.origin = pos + player.get_node("Collider").position
				if not space.intersect_shape(query, 1).is_empty():
					continue
				player.global_position = pos
				look(point)
				if tool.target == part and (bolt < 0 or tool.bolt_index == bolt):
					return true
	# A house and a vehicle have places only the ladder gets to.
	return bolt >= 0 and (part.data.has("footprint") or part.data.get("fixed", false)) and game.town.ladder and ladder_sight(id, bolt)

# Off the ladder and the ladder away, so it stands in nobody's way.
func put_ladder_back() -> void:
	var ladder: Ladder = game.town.ladder
	if ladder.in_use():
		ladder.dismount()
	if ladder.carried or not ladder.at_home():
		ladder.go_home()

# Bolts on top of a roof, from the roof itself, where the ladder's top lets them step.
func roof_sight(id: String, bolt: int) -> bool:
	if line.catalog[id].kind != "roof":
		return false
	put_ladder_back()
	var point: Vector3 = parts[id].bolts[bolt].global_position
	for aside: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		player.global_position = point + aside * 0.7 + Vector3.UP * 0.05
		look(point)
		if tool.target == parts[id] and tool.bolt_index == bolt:
			return true
	return false

# Get off the ladder, pick it up and set it down the way the player does, looking from
# `stand` towards `aim`. False where the game refuses that spot.
func place_ladder(stand: Vector3, aim: Vector3) -> bool:
	var ladder: Ladder = game.town.ladder
	if ladder.in_use():
		ladder.dismount()
	if not ladder.carried and not ladder.take():
		return false
	player.global_position = stand
	look(aim)
	return tool.drop()

# Walk to the foot of the standing ladder and get on.
func mount_ladder() -> bool:
	var ladder: Ladder = game.town.ladder
	player.global_position = ladder.stand_point(0.0)
	player.rotation.y = ladder.global_rotation.y
	player.step(Vector3.FORWARD, player.walk_speed, STEP)
	return ladder.in_use()

# Climb until the screw is under the crosshair.
func climb_to(id: String, bolt: int) -> bool:
	var ladder: Ladder = game.town.ladder
	var point: Vector3 = parts[id].bolts[bolt].global_position
	for i in 80:
		look(point)
		if tool.target == parts[id] and tool.bolt_index == bolt:
			return true
		var before := ladder.climb
		if before > ladder.top_climb() - 0.001:
			break
		ladder.climb_move(Vector3.FORWARD, STEP * 4)
		if ladder.climb == before:
			break
	return false

# A screw that the ground does not reach: set the ladder before it, climb and aim. A plate on a roof
# or a board indoors, the same steps as the player takes. Leaves the player on the rung.
func ladder_sight(id: String, bolt: int) -> bool:
	var ladder: Ladder = game.town.ladder
	var point: Vector3 = parts[id].bolts[bolt].global_position
	if ladder.in_use() and climb_to(id, bolt):
		return true
	var out: Vector3 = (parts[id].bolts[bolt].global_basis.z).slide(Vector3.UP)
	if out.length() < 0.3:
		out = line.catalog[id].object_basis.z
	out = out.normalized()
	# Straight before it first, then to either side, as a corner or furniture may be in the way.
	for aside: float in [0.0, 0.8, -0.8, 1.3, -1.3]:
		var beside := point + out.cross(Vector3.UP) * aside
		for angle: float in [0.0, 0.6, -0.6, PI / 2, -PI / 2, PI]:
			for away: float in [1.1, 1.8, 2.6, 0.7, 3.2]:
				var pos := beside + out.rotated(Vector3.UP, angle) * away
				pos.y = game.plot.Platform.height_at(game.plot, pos) + 0.01
				if (place_ladder(pos, Vector3(beside.x, pos.y + 0.6, beside.z))
						and mount_ladder() and climb_to(id, bolt)):
					return true
	return roof_sight(id, bolt)

func turn_bolt(seconds: float) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	player.handle_control(mouse)
	tool.scan(seconds)
	mouse.pressed = false
	player.handle_control(mouse)
	tool.scan(0)

func walk_to(goal: Vector2) -> bool:
	player.eyes.rotation.x = 0
	for i in 300:
		var delta := goal - Vector2(player.position.x, player.position.z)
		if delta.length() < 0.09:
			return true
		player.rotation.y = atan2(-delta.x, -delta.y)
		await physics_frame
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
	return false

# The Recycler is used from the far end of its lowered rollers, the Smelter from the aisle.
static func machine_approach(machine: Station) -> Vector3:
	if machine is Scrapper:
		var approach := machine.to_global(Vector3(3.5, 0, 0))
		approach.y = 0.02
		return approach
	if machine is Smelter:
		return machine.get_parent_node_3d().to_global(Vector3(-1.2, 0.01, machine.position.z - 0.45))
	return machine.get_parent_node_3d().to_global(Vector3(0, 0.01, machine.position.z))

static func machine_target(machine: Station) -> Vector3:
	if machine is Scrapper:
		return machine.to_global(Vector3(1.8, 0, 0))
	# The ingot's place in the tray, or the front of the cabinet under it.
	if machine is Smelter:
		return machine.to_global(Vector3(0.47, 0.76, 0.72))
	return machine.global_position

func use_machine(title: String) -> bool:
	var machine := game.get_node("Crawler/" + title) as Station
	if machine is Scrapper:
		# Folding it is tried in shredder_feed. Here the rollers are simply down.
		machine.snap(true)
		# Aimed at in this same step, so tell the physics server now.
		machine.global_transform = machine.global_transform
		machine.force_update_transform()
	player.global_position = machine_approach(machine)
	look(machine_target(machine))
	if tool.target != machine:
		return false
	press_e()
	return true

# The driver's seat of this truck.
func wheel() -> WheelSeat:
	return game.town.crawler.find_child("Wheel", true, false)

# Sit at the wheel and pick a place on the truck's screen. False: it is dark there. On true the next
# scene is up, for the test to take over.
func drive(title: String) -> bool:
	_at_wheel()
	var button: Button = game.truck_screen.travel.buttons[title]
	if button.disabled:
		game._stand_up()
		return false
	var old := game.get_instance_id()
	button.pressed.emit()
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene.get_instance_id() != old:
			return true
	return false

# The scene that the last key or click asked for, taken over once it is up.
func adopt() -> void:
	for i in 6:
		await physics_frame
	game = current_scene
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame

# Picks the Depot at the wheel and answers yes: the job is brought back. False: the Depot is dark there, or
# the game stayed. On true the depot is up and taken over.
func drive_back() -> bool:
	_at_wheel()
	var button: Button = game.truck_screen.travel.buttons["Depot"]
	if button.disabled:
		game._stand_up()
		return false
	var old := game.get_instance_id()
	button.pressed.emit()
	game.contract_screen.confirm.pressed.emit()
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene.get_instance_id() != old:
			await adopt()
			return true
	return false

# What the question on leaving a job says, then the player stays and stands up.
func leaving_says() -> String:
	_at_wheel()
	game.truck_screen.travel.buttons["Depot"].pressed.emit()
	var said: String = game.contract_screen.body.text if game.contract_screen.visible else ""
	game._close_screen()
	game._stand_up()
	return said

# Drives back from the job and hands it in at the kiosk. False: the game stayed at the job.
func finish_job() -> bool:
	if not await drive_back():
		return false
	game.use_station(game.kiosk)
	game.kiosk_screen.job_page.hand_in.pressed.emit()
	game.kiosk_screen.close.pressed.emit()
	return true

# At the depot's kiosk: hands in what waits there, and takes the next job.
func hand_in_and_take(title := "One house") -> void:
	game.use_station(game.kiosk)
	if game.save.waiting_job():
		game.kiosk_screen.job_page.hand_in.pressed.emit()
	game.kiosk_screen.job_page.take[title].pressed.emit()
	game.kiosk_screen.close.pressed.emit()

# Sits down with the screen on. A player who has just arrived in the depot sits already.
func _at_wheel() -> void:
	if not game.sitting.seat:
		game.use_station(wheel())
	game._show_screen()

# Everything the travel page says, as a player reads it, then up again.
func travel_says() -> Array:
	_at_wheel()
	var said := Array(game.truck_screen.travel.said())
	game._stand_up()
	return said

# Whether a place can be picked there now.
func travel_open(title: String) -> bool:
	_at_wheel()
	var open: bool = not game.truck_screen.travel.buttons[title].disabled
	game._stand_up()
	return open
