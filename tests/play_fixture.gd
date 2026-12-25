extends SceneTree

const YARD := Rect2(-30, -100, 68, 50)
const LIMITS := Rect2(-34, -104, 76, 72)
const STEP := 1.0 / 60.0

var game: Node
var player: FirstPersonController
var tool: SalvageTool
var state: GameState
var refinery: Refinery
var block: SalvageManager
var passed := 0
var failures := 0

var folder := "user://test-first-block-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var slot := folder + "/test.json"
var saves: SaveManager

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

func write_slot(data: Dictionary) -> void:
	var file := FileAccess.open(slot, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func restore(scene := preload("res://scenes/first_block.tscn"), plot_slot := "") -> void:
	if game:
		game.queue_free()
		await process_frame
	game = scene.instantiate()
	game.interactive = false
	game.save_path = slot
	game.plot_path = plot_slot
	root.add_child(game)
	player = game.player
	tool = player.tool
	state = game.state
	refinery = game.refinery
	block = game.sites.block
	saves = game.saves
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	refinery.set_physics_process(false)
	await physics_frame
	await physics_frame

func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}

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
	var before := Vector2i(state.refined.metal, state.refined.circuits)
	var scrap := ingots * ScrapLine.SCRAP_PER_INGOT + remainder - line.scrap_remainder
	if line.held != id or not use_machine("Shredder") or line.shredding != id or line.held:
		return false
	line.advance(10)
	if line.output != scrap or state.raw.electronics != 0 or state.refined.metal != before.x:
		return false
	if scrap:
		if not use_machine("Shredder") or line.shreds != scrap or not use_machine("Smelter") or line.pending != ingots:
			return false
		line.advance(30)
	return (Vector2i(state.refined.metal, state.refined.circuits) == before + Vector2i(ingots, 0)
		and line.scrap_remainder == remainder
		and line.held.is_empty() and not line.shreds and not line.output and not line.pending
		and state.carried() == 0 and state.pending() == 0 and not line.accept_component(id))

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
	if machine.title == "Shredder":
		var approach := machine.to_global(Vector3(1.7, 0, -1.7))
		approach.y = 0.02
		return approach
	return machine.get_parent_node_3d().to_global(Vector3(0, 0.01, machine.position.z))

static func machine_target(machine: Station) -> Vector3:
	return machine.to_global(Vector3(1.7, -0.24, -0.7)) if machine.title == "Shredder" else machine.global_position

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

func detach(id: String) -> bool:
	for index in line.catalog[id].bolts:
		if not sight(id, index):
			printerr("Inaccessible bolt ", id, " ", index)
			return false
		turn_bolt(1.0 / line.bolt_rate)
	return line.detached(id)

func inside(point: Vector3) -> bool:
	return YARD.has_point(Vector2(point.x, point.z))

func target_joint(id: String) -> bool:
	var part := block.parts[id]
	var point := part.global_position + part.global_basis.z * 1.85
	point.y = 0.01
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	query.transform.origin = point + player.get_node("Collider").position
	if not inside(point) or not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		printerr("No standing room at ", point, " for ", id)
		return false
	player.global_position = point
	player.velocity = Vector3.ZERO
	# Aim at the front face. A deep scrap stack's centre is below its bolt.
	look(part.to_global(Vector3(0, 0, part.definition.size.z * 0.5)))
	return tool.target == part and game.hud.target == part and tool.on_connection

func aim_structure(part: SalvagePart) -> bool:
	# Try ground-level viewpoints around the assembly. Reject any position
	# where the player's capsule would overlap a wall or another part.
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	var points := [part.global_position]
	var extent := part.definition.size * 0.48
	for axis in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		points.append(part.to_global(extent * axis))
		points.append(part.to_global(extent * (axis + Vector3.UP)))
	for child in part.get_children():
		if child is CollisionShape3D:
			points.append(child.global_position)
	for point: Vector3 in points:
		for radius: float in [4.5, 6.5, 2.0]:
			for i in 16:
				var yaw := TAU * i / 16
				var pos := point + Vector3.BACK.rotated(Vector3.UP, yaw) * radius
				pos.y = 0.01
				query.transform = Transform3D(Basis.IDENTITY, pos + player.get_node("Collider").position)
				if not LIMITS.has_point(Vector2(pos.x, pos.z)) or not space.intersect_shape(query, 1).is_empty():
					continue
				player.global_position = pos
				player.rotation.y = yaw
				player.eyes.rotation.x = atan2(point.y - player.eyes.global_position.y, radius)
				tool.scan(0)
				if tool.target == part and tool.on_connection:
					return true
	return false

func process_held() -> bool:
	if not line.held:
		return false
	if not game.town.use_machine("Shredder"):
		return false
	line.advance(5.0)
	if line.output:
		if not game.town.use_machine("Shredder") or not game.town.use_machine("Smelter"):
			return false
		line.advance(100.0)
	return line.held == "" and line.shredding == "" and line.pending == 0
