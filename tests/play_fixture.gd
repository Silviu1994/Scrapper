extends SceneTree

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const PLOT := preload("res://scenes/plot.tscn")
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
func process_load(id: String, ingots: int, remainder := 0) -> bool:
	var before := state.refined.metal
	var scrap := ingots * ScrapLine.SCRAP_PER_INGOT + remainder - line.scrap_remainder
	if line.held != id or not use_machine("Recycler") or line.shredding != id or line.held:
		return false
	line.advance(10)
	if line.pending > ingots or (scrap and line.shredding):
		return false
	line.advance(30)
	return (state.refined.metal == before + ingots
		and line.scrap_remainder == remainder
		and line.held.is_empty() and not line.pending
		and not line.accept_component(id))

func look(point: Vector3) -> void:
	var delta := point - player.eyes.global_position
	player.rotation.y = atan2(-delta.x, -delta.z)
	player.eyes.rotation.x = asin(delta.normalized().y)
	tool.scan(0)

# Only accept a real camera hit from a standing position clear of colliders.
func sight(id: String, bolt := -1) -> bool:
	var part: ScrapComponent = parts[id]
	var point := part.global_position if bolt < 0 else part.bolts[bolt].global_position
	var direction: Vector3 = line.catalog[id].approach
	if absf(direction.y) > 0.9:
		# Work on an upward face from the front of the object.
		direction = line.catalog[id].object_basis.z
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	for radius: float in [1.5, 0.9, 2.2]:
		for angle: float in [0, 0.5, -0.5, PI / 2, -PI / 2, PI]:
			var pos := point + direction.rotated(Vector3.UP, angle) * radius
			pos.y = 0.01
			query.transform.origin = pos + player.get_node("Collider").position
			if not space.intersect_shape(query, 1).is_empty():
				continue
			player.global_position = pos
			look(point)
			if tool.target == part and (bolt < 0 or tool.bolt_index == bolt):
				return true
	return false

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

static func machine_approach(machine: Station) -> Vector3:
	if machine.title == "Recycler":
		var approach := machine.to_global(Vector3(1.7, 0, -1.7))
		approach.y = 0.02
		return approach
	return machine.get_parent_node_3d().to_global(Vector3(0, 0.01, machine.position.z))

static func machine_target(machine: Station) -> Vector3:
	return machine.to_global(Vector3(1.7, -0.24, -0.7)) if machine.title == "Recycler" else machine.global_position

func use_machine(title: String) -> bool:
	var machine := game.get_node("Crawler/" + title) as Station
	player.global_position = machine_approach(machine)
	look(machine_target(machine))
	if tool.target != machine:
		return false
	press_e()
	return true

func idle_bench() -> bool:
	if not use_machine("Workbench") or not game.hud.upgrades.is_visible_in_tree():
		return false
	press_escape()
	return not game.hud.upgrades.visible and not paused and player.can_process()

func install(id: String) -> bool:
	if not use_machine("Workbench") or not game.hud.upgrades.is_visible_in_tree():
		return false
	var button: Button = game.hud.upgrades.buttons[id]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = button.get_global_rect().get_center()
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)
	press_escape()
	return id in state.purchased and button.disabled and not state.purchase(id) and player.can_process()
