extends SceneTree

const PlayFixture := preload("res://tests/play_fixture.gd")

const SCENE := "res://scenes/plot.tscn"
var path := "user://plot-smoke-%d.json" % Time.get_ticks_usec()
var passed := 0
var total := 0

func _initialize() -> void:
	# Inject before _ready, including the scene reload from Save & play.
	node_added.connect(func(node: Node):
		if node.scene_file_path == SCENE:
			node.interactive = false
			node.plot_path = path)
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	total += 1
	if ok:
		passed += 1
	else:
		print("FAIL: ", label)

func _key(code: Key, ctrl := false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		root.push_input(event, true)

func _click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	_click_viewport(point + ((root.get_visible_rect().size - Vector2(1600, 900)) / 2).round(), button)

func _click_viewport(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = button
		event.pressed = pressed
		root.push_input(event, true)

func _road_stroke(start: Vector2i, end: Vector2i) -> void:
	var origin := Vector2(96, 154) + ((root.get_visible_rect().size - Vector2(1600, 900)) / 2).round()
	var press := InputEventMouseButton.new()
	press.pressed = true
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.position = origin + Vector2(start) * 44
	root.push_input(press, true)
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = origin + Vector2(end) * 44
	move.relative = move.position - press.position
	root.push_input(move, true)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = move.position
	root.push_input(release, true)

func _capture(label: String) -> void:
	if "--offscreen" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://plot_smoke_" + label + ".png")

func _aim(player: FirstPersonController, point: Vector3) -> void:
	var offset := point - player.eyes.global_position
	player.rotation.y = atan2(-offset.x, -offset.z)
	player.eyes.rotation.x = asin(offset.normalized().y)
	await physics_frame
	await physics_frame

func _use(player: FirstPersonController) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	player.handle_control(key)

func _iron_rack(game: Node) -> void:
	# Stage a batch on the blank plot. Save & play below resets this stock.
	var player: FirstPersonController = game.player
	var crawler: Node3D = game.town.crawler
	var line: ScrapLine = game.state.line
	var start := player.global_transform
	var eyes := player.eyes.transform
	line.pending = 7
	line.advance(10.0)
	var smelter := crawler.get_node("Smelter") as Station
	var approach := crawler.to_global(Vector3(0, 0.02, smelter.position.z))
	player.global_position = approach
	await _aim(player, smelter.global_position)
	_use(player)
	_check(line.held_iron == 5 and line.ready_iron == 2 and line.hands_full(),
		"collect five of seven smelted ingots with E")
	player.global_position = crawler.to_global(Vector3(0, 0.02, 9.25))
	var shelf := crawler.to_global(Vector3(1.94, 1, 9.25))
	await _aim(player, shelf)
	_use(player)
	_check(line.racked_iron == 5 and not line.hands_full() and line.ready_iron == 2,
		"place the batch on the workshop iron rack")
	await _capture("iron_rack")
	await _aim(player, shelf)
	_use(player)
	_check(line.racked_iron == 0 and line.held_iron == 5, "retrieve the same batch from the rack")
	player.global_position = approach
	await _aim(player, smelter.global_position)
	_use(player)
	_check(line.ready_iron == 7 and not line.hands_full() and game.state.refined.metal == 7,
		"return ingots to the Smelter without duplicating Metal")
	player.global_transform = start
	player.eyes.transform = eyes
	player.velocity = Vector3.ZERO
	await physics_frame

func _component_rack(player: FirstPersonController, part: ScrapComponent) -> void:
	var town := player.tool.town
	var line := town.line
	var start := player.global_transform
	var eyes := player.eyes.transform
	var rack := town.component_rack
	_check(not town.crawler.has_node("BoardRack"), "remove the dedicated motherboard rack")
	player.global_position = town.crawler.to_global(Vector3(0, 0.02, rack.position.z))
	# Aim 1 cm off the centre of column 24.
	await _aim(player, rack.to_global(Vector3(0.235, 1.3, 0.4)))
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	for tick in 8:
		player.handle_control(wheel)
	_use(player)
	var stored := line.racked_parts.has(part.id) and line.dropped.has(part.id) and not line.hands_full()
	_check(stored and part.position.z < 0, "use the mouse wheel to place a part at the back of the shelf")
	_check(stored and part.get_parent() == rack and absf(part.position.x - 0.225) < 0.001
		and line.racked_parts[part.id] == [1, 24, 8, "unit"]
		and absf(part.basis.x.y) > 0.99, "snap the upright board to the nearest 1 U column at the selected depth")
	_check(stored and part.freeze and part.shell.is_visible_in_tree()
		and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE),
		"store the intact full-size washer motherboard on the component rack")
	if stored:
		player.global_position = town.crawler.to_global(Vector3(0, 0.02, rack.position.z - 0.85))
		await _aim(player, part.global_position)
		await _capture("component_rack")
		_use(player)
		_check(line.held == part.id and not line.racked_parts.has(part.id)
			and not line.dropped.has(part.id) and town.hand.is_ancestor_of(part.shell),
			"retrieve the original motherboard from the workshop shelf")
	player.global_transform = start
	player.eyes.transform = eyes
	player.velocity = Vector3.ZERO

func _fit(button := MOUSE_BUTTON_LEFT) -> void:
	_click(Vector2(800, 450), button)
	await physics_frame
	await physics_frame

func _storage_parts(town: ScrapTown, kind: String) -> Array[ScrapComponent]:
	var result: Array[ScrapComponent] = []
	for part: ScrapComponent in town.parts.values():
		if part.data.kind == kind and part.data.get("storage", false):
			result.append(part)
	return result

func _shelves(game: Node, frame: Transform3D) -> void:
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	var line := town.line
	var rack := frame.origin + Vector3(7, 0, 4)
	player.global_position = frame * Vector3(-1, 0.02, 0.25)
	_key(KEY_F)
	_key(KEY_1)
	await _aim(player, frame * Vector3(-1.5, 1.5, 3.16))
	await _fit()

	_key(KEY_4)
	player.global_position = rack + Vector3(0, 0.02, 2.4)
	await physics_frame
	await physics_frame
	await _aim(player, rack)
	await _fit()
	var sides := _storage_parts(town, "rack_side")
	_check(sides.size() == 2 and _storage_parts(town, "shelf").is_empty(), "start with two bare rack sides")
	_key(KEY_E)
	await _aim(player, rack + Vector3(0.52, 1, 0.3))
	await _fit()
	sides = _storage_parts(town, "rack_side")
	_check(sides.size() == 3, "extend a 1 m rack by 2 m with a shared upright")

	_key(KEY_E)
	for x: float in [-1.8, -0.2]:
		player.global_position = frame * Vector3(x, 0.02, 0.25)
		await physics_frame
		await _aim(player, frame * Vector3(x, 1.3 if x > -1.0 else 1.2, 3.12))
		await _fit()
	var brackets := _storage_parts(town, "bracket")
	_check(brackets.size() == 2, "mount two independent brackets inside adjacent panels")

	player.global_position = rack + Vector3(0.7, 0.02, 2.4)
	for point: Vector3 in [Vector3(0, 0.9, 0.3), Vector3(1.54, 1.3, 0.3)]:
		_key(KEY_E)
		await _aim(player, rack + point)
		await _fit()
	await _capture("rack")
	var plates := _storage_parts(town, "shelf")
	var shared := false
	var extension := false
	for plate in plates:
		var surface := plate.to_global(Vector3.UP * plate.data.size.y * 0.5)
		if is_equal_approx(plate.data.size.x, 2) and surface.distance_to(rack + Vector3(1.54, 1.3, 0)) < 0.002:
			extension = true
	for side in sides:
		if plates.size() == 2 and plates[0].id in side.data.requires and plates[1].id in side.data.requires:
			shared = not line.blocker(side.id).is_empty()
	_check(extension and shared, "2 m extension at 130 cm and both rack plates lock the middle side")

	player.global_position = frame * Vector3(-1.5, 0.02, 0.25)
	await _aim(player, frame * Vector3(-1.5, 1.2, 3.12))
	await _fit()
	await _capture("shelves")
	var wall := "plot_000_wall_front_2"
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	var restored := saved.catalog() if saved.read(path) else {}
	var stored := _storage_parts(town, "shelf")
	var complete := stored.size() == 3
	var wall_plate: ScrapComponent
	for plate in stored:
		complete = (complete and plate.bolts.size() == 4 and restored.has(plate.id)
			and plate.global_position.is_equal_approx(restored[plate.id].center)
			and is_equal_approx(plate.data.size.z, 0.6))
		if plate not in plates:
			wall_plate = plate
	_check(complete and wall_plate != null and is_equal_approx(wall_plate.data.size.x, 2),
		"save four-bolt rack plates and a 2 m wall plate")
	_key(KEY_1)
	player.global_position = frame * Vector3(-0.5, 0.02, 5.2)
	await _aim(player, frame * Vector3(-0.5, 1.5, 3.16))
	await _fit(MOUSE_BUTTON_RIGHT)
	_key(KEY_F)
	_check(line.catalog.has(wall) and line.blocker(wall) != "", "protect panel in both tools")
	_check(line.catalog.has(wall) and ScrapLine.scrap_for(line.catalog[wall]) == 40,
		"a fitted 1 × 3 m wall sheet yields 40 scrap")
	if not wall_plate or brackets.size() != 2:
		return
	player.global_position = frame * Vector3(-1, 0.02, 0.45)
	var crouch := InputEventKey.new()
	crouch.physical_keycode = KEY_CTRL
	crouch.pressed = true
	player.handle_control(crouch)
	for i in 20:
		await physics_frame
	var released := await _unfasten(player, wall_plate, "ratchet")
	crouch.pressed = false
	player.handle_control(crouch)
	_check(released and line.blocker(brackets[0].id) != "" and line.blocker(brackets[1].id) != "",
		"unbolted plate still on its brackets until lifted")
	player.tool.interact()
	_check(line.held == wall_plate.id and town.drop_at(frame * Vector3(1.5, 0.5, 0))
		and line.blocker(brackets[0].id).is_empty() and line.blocker(brackets[1].id).is_empty()
		and line.blocker(wall) != "", "take wall plate to release its brackets while keeping wall locked")

func _device_size(catalog: Dictionary) -> Vector3:
	var bounds := AABB()
	for spec: Dictionary in catalog.values():
		if spec.get("object_id") == "device_1":
			var pose := Transform3D(spec.basis, spec.center - spec.origin)
			bounds = bounds.merge(pose * AABB(-spec.size * 0.5, spec.size))
	return bounds.size

func _unfasten(player: FirstPersonController, part: ScrapComponent, expected := "screwdriver") -> bool:
	var mount := part.global_transform
	var line := player.tool.town.line
	for i in part.bolts.size():
		await _aim(player, part.bolts[i].global_position)
		var tool := player.tool
		tool.scan(0)
		if tool.target != part or tool.bolt_index != i or tool.active_tool != expected:
			print("Aim at ", part.id, " joint ", i, " hit ", tool.target, " joint ", tool.bolt_index)
			return false
		if i == part.bolts.size() - 1 and part.data.kind == "panel":
			_check(part.shell.global_transform.is_equal_approx(mount)
				and part.shape.global_transform.is_equal_approx(mount), "panel stays flush on the last screw")
		tool.trigger = true
		tool.scan(2.0)
		tool.stop()
	return (part.id in line.ready and not part.packed and part.freeze
		and part.global_transform.is_equal_approx(mount) and player.tool.target == part
		and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE))

func _take_and_drop(player: FirstPersonController, part: ScrapComponent, side: Vector3) -> bool:
	var tool := player.tool
	var line := tool.town.line
	await physics_frame
	await physics_frame
	tool.interact()
	if line.held != part.id or line.held_device != "" or not part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE):
		return false
	if part.id == "device_1/board":
		await _component_rack(player, part)
	await _aim(player, player.global_position + side * 1.4)
	if part.id == "device_1/board":
		await _capture("held_board")
	if not tool.drop():
		return false
	await physics_frame
	return (part.id in line.dropped and part.id not in line.ready
		and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE)
		and is_equal_approx(AABB(Vector3.ZERO, part.loose_size()).get_volume(),
			AABB(Vector3.ZERO, part.data.size).get_volume()))

func _washer_cradle(player: FirstPersonController, origin: Vector3) -> void:
	var town := player.tool.town
	var frame := town.parts["device_1/base"]
	var drum := town.parts["device_1/drum"]
	var cradle := frame.shell.get_node_or_null("DrumCradle") as Node3D
	var heater := town.parts["device_1/heating_element"]
	# Approach the front, clear of the control console above the drum.
	player.global_position = frame.data.origin + frame.data.object_basis.z * 1.65 + Vector3.UP * 0.02
	await physics_frame
	await physics_frame
	var front_position := player.global_position
	# Stage the remaining covers and drives away from the service face.
	var offset := -4.0
	for key: String in ["door", "front", "console", "top", "left", "right", "rear", "motor", "pump"]:
		var part := town.parts["device_1/" + key]
		for i in part.bolts.size():
			town.turn(part, i, 5.0)
		if not town.pick_up(part) or not town.drop_at(origin + Vector3(-4, 0.6, offset)):
			_check(false, "stage washer " + key)
			return
		offset += 1.2
		if key == "top":
			# Stand close behind the machine to clear the rear upper rail.
			player.global_position = frame.data.origin - frame.data.object_basis.z * 0.94 + Vector3.UP * 0.02
			await physics_frame
			await physics_frame
			var heater_free := await _unfasten(player, heater, "ratchet")
			_check(heater_free and await _take_and_drop(player, heater, frame.data.object_basis.x),
				"reach both heater bolts from behind and lift the intact element through the top")
			player.global_position = front_position
			await physics_frame
			await physics_frame
		if key == "door":
			var front := town.parts["device_1/front"]
			_check(ScrapLine.scrap_for(front.data) == 5, "washer front with a door opening yields 5 scrap")
			await _aim(player, front.to_global(Vector3(0, 0.115, 0)))
			_check(player.tool.target == drum and town.line.blocker(drum.id) != "",
				"see the drum through the open door without bypassing the front panel")
			await _capture("washer_open")
			await _aim(player, front.to_global(Vector3(0.20, 0.215, 0)))
			_check(player.tool.target == front, "round opening keeps the diagonal rim solid")
	await _aim(player, drum.global_position)
	await _capture("washer_drum")
	var released := await _unfasten(player, drum, "ratchet")
	_check(frame.bolts.is_empty() and frame.sockets.is_empty() and not town.pick_up(frame),
		"bare bottom has no fasteners but the loose drum must be lifted first")
	player.tool.interact()
	_check(released and town.line.held == drum.id and cradle != null and cradle.is_visible_in_tree()
		and frame.shell.is_ancestor_of(cradle), "lift drum out of its fixed cradle")
	if not town.drop_at(origin + Vector3(-2, 0.4, 0)):
		return
	await _aim(player, origin + Vector3.UP * 0.5)
	await _capture("washer_cradle")
	await _aim(player, frame.to_global(Vector3(0, 0, frame.data.size.z * 0.5)))
	player.tool.interact()
	_check(town.line.held == frame.id and cradle != null and town.hand.is_ancestor_of(cradle)
		and town.hand.is_ancestor_of(frame.shell) and frame.data.requires.size() == 12,
		"lift the whole frame directly from the bottom plate with E")
	town.drop_at(origin + Vector3(-2, 0.55, 1.5))

func _crafting(game: Node) -> void:
	var player: FirstPersonController = game.player
	var state: GameState = game.state
	var line := state.line
	var town := player.tool.town
	var motor := town.parts["device_1/motor"]
	var id := motor.id
	var rate := line.shred_rate
	# The motor released during the washer check is still lying in the yard.
	line.pending = 7
	line.advance(10.0)
	_check(id in line.dropped and not state.purchase("shredder") and state.refined.metal == 7,
		"crafting cannot spend a loose motor in the yard")
	if not town.pick_up(motor):
		_check(false, "collect the washer motor for crafting")
		return
	var shredder := town.crawler.get_node("Shredder") as Station
	player.global_position = PlayFixture.machine_approach(shredder)
	await _aim(player, PlayFixture.machine_target(shredder))
	_use(player)
	_check(player.tool.target == shredder and line.held == id and line.shredding.is_empty()
		and town.hand.is_ancestor_of(motor.shell), "Shredder rejects the intact motor")
	player.global_position = town.crawler.to_global(Vector3(0, 0.02, 9.25))
	await _aim(player, town.crawler.to_global(Vector3(-1.94, 1.35, 9.25)))
	await _capture("unit_preview")
	_use(player)
	_check(id in line.racked_parts and is_equal_approx(motor.loose_size().x, 6 * WorkshopRack.Slots.UNIT)
		and absf(motor.position.x) < 0.001, "centre the six-unit motor on the forty-unit shelf")
	var bench := town.crawler.get_node("Workbench") as Station
	player.global_position = town.crawler.to_global(Vector3(0, 0.02, bench.position.z))
	await _aim(player, bench.global_position)
	_use(player)
	var panel: UpgradePanel = game.hud.upgrades
	var button := panel.buttons["shredder"]
	_check(id in line.racked_parts and motor.shell.is_visible_in_tree() and panel.is_visible_in_tree()
		and not button.disabled, "E at Workbench offers crafting with the racked motor")
	if not panel.is_visible_in_tree():
		return
	await _capture("crafting")
	_click_viewport(button.get_global_rect().get_center())
	await process_frame
	_check("shredder" in state.purchased and line.shred_rate > rate and button.disabled
		and line.crafted.get("shredder") == [id] and state.refined.metal == 1
		and id not in line.racked_parts and id not in line.dropped
		and (not is_instance_valid(motor) or not motor.shell.is_visible_in_tree()),
		"craft Shredder I with six ingots and remove the exact motor from the rack")
	_key(KEY_ESCAPE)
	_check(not panel.visible and not state.purchase("shredder") and not line.pick_up(id)
		and state.refined.metal == 1, "close crafting without a second charge or a reusable motor")

func _move_microwave(player: FirstPersonController, target: ScrapComponent, destination: Vector3, partial := false) -> void:
	var tool := player.tool
	var town := tool.town
	var line := town.line
	var frame := town.parts["device_2/shell"]
	var origin: Vector3 = frame.data.origin
	await _aim(player, target.bolts[0].global_position if partial else target.global_position)
	tool.scan(0)
	if tool.target != target or (partial and tool.bolt_index != 0):
		_check(false, "aim at attached microwave part " + target.id)
		return
	if partial:
		tool.trigger = true
		tool.scan(0.1)
		tool.stop()
	var progress := line.progress(target.id, 0)
	var mounted: Array[ScrapComponent] = []
	for part: ScrapComponent in town.parts.values():
		if part.id.begins_with("device_2/") and not part.packed:
			mounted.append(part)
	var lid := town.parts["device_2/top"]
	var transformer := town.parts["device_2/transformer"]
	var rotation := Basis(Vector3.UP, PI * 0.5) if partial else Basis.IDENTITY
	var expected: Dictionary[String, Transform3D] = {}
	for part in mounted:
		expected[part.id] = Transform3D(rotation * part.global_basis, destination + rotation * (part.global_position - origin))
	var part_count := town.parts.size()
	tool.interact()
	var carried := line.held_device == "device_2" and line.held == ""
	for part in mounted:
		carried = (carried and town.hand.is_ancestor_of(part.shell) and part.shell.is_visible_in_tree()
			and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE))
	if partial:
		carried = (carried and progress > 0 and progress < 1 and not town.hand.is_ancestor_of(lid.shell)
			and not town.hand.is_ancestor_of(transformer.shell))
	_check(carried and mounted.size() == (8 if partial else 10), "E lifts the remaining microwave with a partly turned bolt" if partial else "E lifts all ten full-size microwave parts")
	if line.held_device == "":
		return
	var rotate_key := InputEventKey.new()
	rotate_key.physical_keycode = KEY_R
	rotate_key.keycode = KEY_R
	rotate_key.pressed = true
	for i in range(1 if partial else 4):
		player.handle_control(rotate_key)
	if not partial:
		_check(not town.drop_at(player.global_position) and line.held_device == "device_2",
			"blocked placement keeps the device in hand")
	await _aim(player, destination)
	await _capture("held_rotated" if partial else "held_microwave")
	tool.interact()
	await physics_frame
	await physics_frame
	var placed := (line.held_device == "" and line.held == "" and town.parts.size() == part_count
		and is_equal_approx(line.progress(target.id, 0), progress))
	var aligned := true
	for part in mounted:
		placed = placed and not town.hand.is_ancestor_of(part.shell) and part.shell.is_visible_in_tree()
		aligned = (aligned and part.global_basis.is_equal_approx(expected[part.id].basis)
			and part.global_position.distance_to(expected[part.id].origin) < 0.03)
	_check(aligned, "R rotates every remaining part around the microwave base" if partial else "four R presses restore the intact microwave pose")
	if partial:
		placed = (placed and lid.id in line.dropped and transformer.id in line.dropped
			and town.parts[lid.id] == lid and town.parts[transformer.id] == transformer and lid.packed and transformer.packed)
	_check(placed, "E moves the incomplete microwave without replacing removed parts" if partial else "E puts the intact microwave back down")

func _laundry_scrap(line: ScrapLine, appliance: String) -> void:
	var scrap := 0
	for id: String in line.catalog:
		if id.begins_with("device_1/") and not line.is_valuable(id):
			scrap += ScrapLine.scrap_for(line.catalog[id])
	_check(scrap == 80 and line.catalog.has_all(["device_1/drum", "device_1/base"])
		and ScrapLine.scrap_for(line.catalog["device_1/drum"]) == 10
		and ScrapLine.scrap_for(line.catalog["device_1/base"]) == 15,
		appliance + " gives 80 scrap including 10 from the drum and 15 from the frame")

func _heater(line: ScrapLine, cover: String) -> void:
	var id := "device_1/heating_element"
	var heater: Dictionary = line.catalog.get(id, {})
	_check(heater.get("module") == "heating_element" and heater.connections == ["bolt", "bolt"]
		and heater.requires == ["device_1/" + cover] and line.is_valuable(id)
		and id in line.catalog["device_1/base"].requires and line.blocker(id) != "",
		"intact two-bolt heater behind " + cover + " locks the frame")

func _dryer(line: ScrapLine, door: ScrapComponent) -> void:
	_check(door.bolts.size() == 2 and is_equal_approx(door.bolts[0].position.x, 0.29)
		and is_equal_approx(door.bolts[1].position.x, 0.29), "both dryer door bolts sit on the right")
	_heater(line, "top")
	_check(not line.catalog.has("device_1/heat_pump") and not line.catalog.has("device_1/pump")
		and line.is_valuable("device_1/motor") and not line.blocker("device_1/base").is_empty(),
		"dryer retains its motor and locked frame without a pump")
	_laundry_scrap(line, "Dryer")

func _kitchen_device(line: ScrapLine, door: ScrapComponent, key: String) -> void:
	_check(door.data.connections == ["bolt", "bolt"] and door.bolts.size() == 2
		and door.bolts[0].position.y < 0 and door.bolts[1].position.y < 0
		and door.bolts[0].position.x * door.bolts[1].position.x < 0,
		key + " door has hinge fasteners on both sides at the bottom")
	var frame: Dictionary = line.catalog.get("device_1/base", {})
	_check(line.is_valuable("device_1/board") and line.catalog["device_1/board"].requires == ["device_1/top"]
		and "device_1/board" in frame.get("requires", []) and not line.blocker("device_1/base").is_empty(),
		key + " top covers the motherboard and the frame starts locked")
	if key == "dishwasher":
		_heater(line, "rear")
		_check(line.is_valuable("device_1/motor") and line.is_valuable("device_1/pump")
			and line.catalog["device_1/pump"].module == "generic_pump"
			and line.catalog["device_1/pump"].requires == ["device_1/rear"],
			"recover the dishwasher motor and shared pump intact")
	else:
		_heater(line, "rear")
		var heater: Dictionary = line.catalog["device_1/heating_element"]
		var local_center: Vector3 = heater.object_basis.inverse() * (heater.center - heater.origin)
		var expected := Vector3(0, 0.46, -0.075) if key == "countertop_oven" else Vector3(0, 0.5, -0.315)
		_check(local_center.distance_to(expected) < 0.001
			and heater.approach.is_equal_approx(-heater.object_basis.z),
			key + " heater faces the rear panel at its service position after rotation")
		_check(not line.catalog.has("device_1/motor") and not line.catalog.has("device_1/pump")
			and frame.get("requires", []).size() == 8,
			"oven frame requires all eight loads without a motor or pump")

func _more_devices(game: Node, origin: Vector3) -> void:
	var player: FirstPersonController = game.player
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	var line: ScrapLine = game.state.line
	# Cycle backwards from the microwave, wrapping to the countertop oven.
	for key: String in ["countertop_oven", "oven", "dishwasher", "dryer"]:
		_key(KEY_Q)
		await _aim(player, origin)
		await _fit()
		var door := game.town.parts.get("device_1/door") as ScrapComponent
		var rotated_size := Vector3(0.5, 0.66, 1) if key == "countertop_oven" else Vector3.ONE
		_check(door != null and door.data.map_symbol == key and saved.read(path)
			and saved.floor_devices.get("device_1", {}).get("key") == key
			and _device_size(saved.catalog()).is_equal_approx(rotated_size),
			"place and save rotated %s with dimensions %s" % [key, rotated_size])
		if not door:
			continue
		if key == "dryer":
			_dryer(line, door)
		else:
			_kitchen_device(line, door, key)
		await _aim(player, door.global_position)
		await _capture(key)
		await _fit(MOUSE_BUTTON_RIGHT)
	# Return from dryer to microwave through the dishwasher and both ovens.
	for step in 4:
		_key(KEY_E)

func _devices(game: Node) -> void:
	var player: FirstPersonController = game.player
	var frame: Transform3D = game.plot.pose(0)
	# All appliances face world +X after the quarter turn.
	player.global_position = frame.origin + Vector3(1.55, 0.02, -0.5)
	_key(KEY_F)
	_key(KEY_6)
	_key(KEY_R)
	await _aim(player, frame.origin)
	await _capture("devices")
	await _fit()
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	var line: ScrapLine = game.state.line
	var oven := game.town.parts.get("device_1/door") as ScrapComponent
	_check(oven != null and saved.read(path) and saved.floor_devices.get("device_1", {}).get("turn") == 1
		and _device_size(saved.catalog()).is_equal_approx(Vector3(0.5, 0.5, 1))
		and not line.catalog.has("device_1/stand"), "save rotated 1 × 0.5 × 0.5 microwave without stand")
	if not oven:
		return
	var board: Dictionary = line.catalog.get("device_1/board", {})
	_check(board.get("size") == Vector3(0.30, 0.20, 0.05) and board.bolts == 2 and board.connections == ["screw", "screw"]
		and line.catalog.has("device_1/shell") and line.blocker("device_1/shell") != "", "microwave board and locked frame")
	await _aim(player, oven.global_position)
	await _capture("devices_floor")
	await _fit(MOUSE_BUTTON_RIGHT)
	_check(game.plot.floor_devices.is_empty() and not game.town.parts.has("device_1/door")
		and saved.read(path) and saved.floor_devices.is_empty(), "remove and save floor device")

	await _more_devices(game, frame.origin)
	_key(KEY_E)
	await _aim(player, frame.origin)
	await _fit()
	_key(KEY_F)
	var fascia := game.town.parts.get("device_1/top") as ScrapComponent
	var pcb := game.town.parts.get("device_1/board") as ScrapComponent
	_check(fascia != null and pcb != null and _device_size(line.catalog).is_equal_approx(Vector3.ONE)
		and pcb.data.size == board.get("size") and pcb.data.points == board.get("points")
		and line.blocker(pcb.id) != "", "1 m washer with the same motherboard beneath its top")
	if not fascia or not pcb:
		return
	_laundry_scrap(line, "Washer")
	_heater(line, "top")
	_check(line.is_valuable("device_1/pump") and line.catalog["device_1/pump"].module == "generic_pump"
		and line.catalog["device_1/pump"].requires == ["device_1/front"],
		"washer uses the shared pump behind its front panel")
	await _aim(player, frame.origin + Vector3.UP * 0.5)
	await _capture("washer")
	player.global_position = frame.origin + Vector3(1.65, 0.02, 0)
	var opened := await _unfasten(player, fascia)
	_check(opened and line.blocker(pcb.id) != "", "loose top waits at the mount and still covers motherboard")
	_check(opened and await _take_and_drop(player, fascia, Vector3.FORWARD)
		and line.blocker(pcb.id).is_empty(), "take and set aside full-size top")
	await _aim(player, pcb.global_position)
	await _capture("washer_board")
	var released := await _unfasten(player, pcb)
	_check(released and await _take_and_drop(player, pcb, Vector3.BACK) and line.catalog.has("device_1/base")
		and line.blocker("device_1/base") != "", "recover motherboard while the steel frame stays locked")
	await _aim(player, pcb.global_position)
	player.tool.interact()
	_check(line.held == pcb.id and player.tool.drop(), "pick up and set down a loose board again")
	await _washer_cradle(player, frame.origin)
	await _crafting(game)
	# Only the transformer is serviced from above.
	var point := frame.origin + Vector3.RIGHT * 7
	player.global_position = point + Vector3(1.25, 0.02, 0)
	_key(KEY_F)
	_key(KEY_Q)
	await _aim(player, point)
	await _fit()
	_key(KEY_F)
	var lid := game.town.parts.get("device_2/top") as ScrapComponent
	if lid:
		player.global_position = point + Vector3(1.4, 0.02, 0)
		await _move_microwave(player, lid, point)
		player.global_position = point + Vector3(1.25, 0.02, 0)
		await physics_frame
		await physics_frame
	var open := lid != null and await _unfasten(player, lid)
	open = open and await _take_and_drop(player, lid, Vector3.FORWARD)
	_check(open and not line.blocker("device_2/magnetron").is_empty() and line.blocker("device_2/board").is_empty()
		and line.blocker("device_2/transformer").is_empty(), "open microwave service bay")
	if open:
		player.global_position = point + Vector3(0.82, 0.02, 0)
		await _aim(player, point + Vector3.UP * 0.43)
		await _capture("microwave_open")
		var exposed := game.town.parts["device_2/transformer"] as ScrapComponent
		_check(await _unfasten(player, exposed, "ratchet") and await _take_and_drop(player, exposed, Vector3.BACK)
			and line.blocker("device_2/shell") != "",
			"recover the transformer from above")
		# The 1.4 m drop distance snaps to the 10 cm grid.
		player.global_position = point + Vector3(0.85, 0.02, 0)
		await _move_microwave(player, game.town.parts["device_2/door"], point + Vector3.RIGHT * 2.2, true)
		await _store_microwave(player, point + Vector3(0, 0.9, 4))

func _store_microwave(player: FirstPersonController, top: Vector3) -> void:
	var tool := player.tool
	var town := tool.town
	var line := town.line
	var plate: ScrapComponent
	for part in _storage_parts(town, "shelf"):
		if is_equal_approx(part.data.size.x, 1):
			plate = part
	_check(plate != null and plate.to_global(Vector3.UP * plate.data.size.y * 0.5).distance_to(top) < 0.002,
		"reload 1 m rack plate with its top at 90 cm")
	if not plate:
		return
	var door := town.parts["device_2/door"]
	player.global_position = door.data.origin + Vector3(0, 0.02, -1.5)
	await _aim(player, door.global_position)
	tool.interact()
	if line.held_device != "device_2":
		_check(false, "lift incomplete microwave for storage")
		return
	player.global_position = Vector3(top.x, 0.02, top.z + 1.6)
	await _aim(player, top)
	tool.rotate_device()
	tool.scan(0)
	var warning := tool.shelf_hint
	tool.interact()
	_check(line.held_device == "device_2" and warning.contains("Rotate"),
		"reject sideways microwave and suggest rotating it")
	tool.rotate_device()
	tool.scan(0)
	var offered := tool.shelf_hint.begins_with("E")
	tool.interact()
	await physics_frame
	await physics_frame
	_check(offered and line.held_device.is_empty() and door.data.origin.distance_to(top) < 0.002
		and door.shell.is_visible_in_tree() and line.dropped.has("device_2/transformer"),
		"rotate and place the open microwave on a 60 cm deep shelf")
	await _capture("stored_microwave")
	_check(not town.turn(plate, 0, 5.0) and line.progress(plate.id, 0) == 0,
		"empty the shelf before loosening its bolts")
	var released := await _unfasten(player, door, "ratchet")
	tool.interact()
	var next_top := top + Vector3(1.54, 0.4, 0)
	player.global_position.x = next_top.x
	await _aim(player, next_top)
	_check(released and line.held == door.id and tool.drop() and door.freeze
		and town.shelf_loads.has(door.id) and not line.blocker(plate.id).is_empty(),
		"take the microwave door to the next shelf while the remaining device locks the first")
	player.global_position.x = top.x
	var frame := town.parts["device_2/shell"]
	await _aim(player, frame.global_position)
	tool.interact()
	_check(line.held_device == "device_2" and town.hand.is_ancestor_of(frame.shell)
		and line.blocker(plate.id) == "Put down the device first" and not plate.data.occupied
		and not town.hand.is_ancestor_of(door.shell), "retrieve just the remaining device and release the plate")

func _device_catalog(layout: RefCounted) -> void:
	var current := ["microwave", "washer", "fridge", "dryer", "dishwasher", "oven", "countertop_oven"]
	var retired := ["computer", "fan", "generator", "cabinet"]
	_check(layout.Devices.KEYS == current and layout.Devices.FLOOR.size() == current.size()
		and layout.Devices.FLOOR.has_all(current), "F6 offers only the seven current appliances")
	var items := []
	var floor_devices := {}
	var editor_ok: bool = layout.recipes.has_all(current)
	for i in retired.size():
		editor_ok = editor_ok and not layout.recipes.has(retired[i])
		items.append([retired[i], 2 + i, 6, 0, 1, 1])
		floor_devices["device_%d" % (i + 1)] = {"key": retired[i], "x": i * 12, "z": -300, "turn": 0}
	_check(editor_ok, "B editor keeps current appliances and omits retired equipment")
	items.append(["fridge", 6, 6, 0, 1, 1])
	var washer := {"key": "washer", "x": 48, "z": -300, "turn": 1}
	floor_devices["device_5"] = washer
	_check(layout._decode({"version": 4, "items": items, "floor_devices": floor_devices, "storage": {}})
		and layout.items.size() == 1 and layout.items[0].key == "fridge"
		and layout.floor_devices.is_empty() and not layout.catalog().has("device_5/door"),
		"load other layout items while retiring old floor appliance positions")

func _old_appliance() -> void:
	var line := ScrapLine.new()
	var old := line.snapshot().duplicate(true)
	old.erase("legacy_appliances")
	old.erase("ready")
	old.bolts["washer_01/top"] = [0.25, 0, 0, 0]
	line.restore(old, {})
	var saved := line.snapshot().duplicate(true)
	line.restore(saved, {})
	_check(line.catalog.has("washer_01/weight") and line.progress("washer_01/top", 0) == 0.25
		and line.catalog.has("microwave_01/magnetron"), "retain only started legacy appliances on reload")

func _ready_load() -> void:
	var state := GameState.new()
	var line := state.line
	line.setup(state)
	var unit := WorkshopRack.Slots.UNIT
	var board_size := WorkshopRack.Slots.size_of(line.catalog["washer_01/board"])
	_check(is_equal_approx(unit, 0.05) and is_equal_approx(board_size.x, unit)
		and WorkshopRack.Slots.COLUMNS == 40 and is_equal_approx(WorkshopRack.Slots.WIDTH, 40 * unit),
		"measure the two-metre shelf in forty upright motherboard widths")
	var boards := {}
	var catalog := {}
	for index in 40:
		var x := (index - 19.5) * unit
		var slot := WorkshopRack.Slots.nearest(boards, catalog, 1, x + 0.01, board_size, 0)
		if slot.is_empty() or slot[2] != 0:
			break
		boards[str(index)] = slot
		catalog[str(index)] = line.catalog["washer_01/board"]
	var next := WorkshopRack.Slots.nearest(boards, catalog, 1, 0, board_size, 0)
	_check(boards.size() == 40 and not next.is_empty() and next[2] == 4,
		"forty upright boards fill the width before the next board moves behind them")
	var industrial := WorkshopRack.Slots.size_of(line.catalog["motor_01/motor"])
	_check((industrial / unit).is_equal_approx((industrial / unit).round())
		and WorkshopRack.Slots.fits(industrial, 0) and not WorkshopRack.Slots.fits(industrial, 1),
		"the industrial motor uses whole units and still fits the deep bottom shelf")
	var door := "washer_01/door"
	for i in line.catalog[door].bolts:
		line.turn(door, i, 5.0, line.catalog[door].center)
	var sites := SiteManager.new()
	sites.state = state
	sites.block = SalvageManager.new()
	var saves := SaveManager.new()
	saves.setup("", sites)
	var record: Dictionary = JSON.parse_string(JSON.stringify(saves._snapshot()))
	line.held_device = "microwave_01"
	line.device_positions = {"microwave_01": [7.4, 0, -62.5]}
	line.device_turns = {"microwave_01": 1}
	var carrying: Dictionary = JSON.parse_string(JSON.stringify(saves._snapshot()))
	line.restore(carrying.line, {})
	_check(saves.validate(carrying) and line.held_device == "microwave_01" and line.held == ""
		and line.device_positions.get("microwave_01") == [7.4, 0.0, -62.5]
		and line.device_turns.get("microwave_01") == 1 and not line.pick_up(door),
		"reload a rotated microwave at its saved position with no second load in hand")
	var valid := saves.validate(record)
	line.restore(record.line, {})
	_check(valid and door in line.ready and line.blocker("washer_01/front") != "" and line.pick_up(door)
		and line.held == door and line.ready.is_empty(), "reload unbolted washer door and take it")
	var base := "washer_01/base"
	for id: String in line.catalog[base].requires:
		var work := []
		work.resize(line.catalog[id].bolts)
		work.fill(1.0)
		record.line.bolts[id] = work
		record.line.dropped[id] = [8, 0.4, -72]
	record.line.ready = []
	record.line.bolts[base] = [1.0, 0.4]
	saves._migrate_washer_base(record.line)
	line.restore(record.line, {})
	_check(saves.validate(record) and line.pick_up(base) and saves.validate(saves._snapshot()),
		"partly loosened old bottom bolts become a directly collectible frame")
	record.line.bolts[base] = [1.0, 1.0]
	record.line.held = base
	saves._migrate_washer_base(record.line)
	line.restore(record.line, {})
	_check(saves.validate(record) and line.detached(base) and line.held == base,
		"keep an already carried washer frame after removing its bolts")
	# The old 10 cm column 13 puts the 30 cm motor at x = 0.45 m.
	# Keep the neighbouring free-placed board clear of the motor on reload.
	var motor := "washer_01/motor"
	record.line.racked_parts[motor] = [1, 13, 0]
	record.line.racked_parts["washer_01/board"] = [1, 0.235, 0, "edge"]
	var old_valid := saves.validate(record)
	line.restore(record.line, {})
	var motor_size := WorkshopRack.Slots.size_of(line.catalog[motor])
	_check(old_valid and line.racked_parts.has(motor) and line.racked_parts.has("washer_01/board")
		and line.racked_parts["washer_01/board"] == [1, 24, 0, "unit"]
		and is_equal_approx(WorkshopRack.Slots.center(line.racked_parts[motor], motor_size).x, 0.45)
		and saves.validate(saves._snapshot()), "restore a 10 cm shelf column at its original physical position")
	record.line.racked_parts[motor] = [1, 26, 0, "unit"]
	record.line.racked_parts["washer_01/board"] = [1, 0.249, 3, "upright"]
	var upright_valid := saves.validate(record)
	line.restore(record.line, {})
	_check(upright_valid and line.racked_parts.get("washer_01/board") == [1, 24, 3, "unit"]
		and line.racked_parts.get(motor) == [1, 26, 0, "unit"]
		and saves.validate(saves._snapshot()), "snap a free upright board while preserving depth and nearby grid parts")
	saves.free()
	sites.block.free()
	sites.free()
	state.free()

func _stairs(game: Node) -> void:
	var player: FirstPersonController = game.player
	var frame: Transform3D = game.plot.pose(0)
	player.global_position = frame * Vector3(0, 0.02, 0)
	_key(KEY_F)
	_key(KEY_3)
	await _aim(player, frame * Vector3(-2.5, 3.04, 1.5))
	await _fit()
	player.global_position = frame * Vector3(0, 0.02, 8.4)
	_key(KEY_7)
	_key(KEY_R)
	await _aim(player, frame * Vector3(0, 1.5, 3))
	await _capture("stair_preview")
	await _fit()
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	var landing := "plot_000_stairs_front_0_landing"
	var line: ScrapLine = game.state.line
	_check(saved.read(path) and saved.catalog().has(landing) and line.catalog.has(landing)
		and line.blocker(landing) != "", "save stairs and protect landing")
	if line.catalog.has(landing):
		await _capture("stairs")
		_key(KEY_F)
		player.global_position = frame * Vector3(3.6, 0.02, 4.02)
		player.rotation.y = frame.basis.get_euler().y
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
		for way: int in [-1, 1]:
			for i in 115:
				await physics_frame
				player.step(Vector3.RIGHT * way, 4.0, 1.0 / 60)
				var local := frame.affine_inverse() * player.global_position
				if (way == -1 and local.x < -2.35) or (way == 1 and local.x > 3.45):
					break
			var top := way == -1
			var goal := 3.08 if top else 0.0
			_check(absf(player.position.y - goal) < 0.08 and player.is_on_floor()
				and game.town.access_blocker(landing).is_empty() != top,
				"walk stairs and guard access at " + str(player.position))
			if top:
				for direction: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
					for i in 27:
						await physics_frame
						player.step(direction, 4.0, 1.0 / 60)
					var feet := frame.affine_inverse() * player.global_position
					var expected_z := 2.22 if direction == Vector3.FORWARD else 4.02
					_check(absf(feet.z - expected_z) < 0.16 and absf(feet.y - 3.08) < 0.08,
						"cross between landing and roof at " + str(feet))
		player.set_physics_process(true)
		player.global_position = frame * Vector3(0, 0.02, 8.4)
		_key(KEY_F)
		await _aim(player, frame * Vector3(-2.3, 3, 4.72))
		await _fit(MOUSE_BUTTON_RIGHT)
		player.global_position = frame * Vector3(0, 0.02, 0)
		_key(KEY_3)
		await _aim(player, frame * Vector3(-2.5, 3.04, 1.5))
		await _fit(MOUSE_BUTTON_RIGHT)
		_check(not line.catalog.has(landing) and game.town.parts.size() == 13, "remove complete staircase")
	_key(KEY_1)
	_key(KEY_F)

func _roads(game: Node) -> void:
	_key(KEY_B)
	_click(Vector2(1473, 155))
	_road_stroke(Vector2i(3, 7), Vector2i(6, 7))
	_road_stroke(Vector2i(4, 6), Vector2i(4, 8))
	_click(Vector2(272, 462), MOUSE_BUTTON_RIGHT)
	_check(game.plot.items.size() == 6, "erase one intersection tile")
	_key(KEY_Z, true)
	await _capture("roads_editor")
	_click(Vector2(1384, 818))
	if current_scene == null:
		await scene_changed
	game = current_scene
	await physics_frame
	await physics_frame
	var tile := game.town.parts.get("plot_002/plate") as ScrapComponent
	_check(tile != null and game.plot.items.size() == 7, "road intersection reaches frame")
	if not tile:
		return
	var player: FirstPersonController = game.player
	var center := tile.global_position
	player.global_position = center + Vector3(-4, 0.04, 0)
	await _aim(player, center)
	await _capture("roads")
	player.global_position = center + Vector3(0, 0.04, 0.1)
	for i in 4:
		await _aim(player, tile.bolts[i].global_position)
		player.tool.scan(0)
		if player.tool.target == tile and player.tool.bolt_index == i:
			game.town.turn(tile, i, 5.0)
	var line: ScrapLine = game.state.line
	_check(line.detached(tile.id) and not line.detached("plot_001/plate"), "detach only the center road plate")
	await physics_frame
	var carried: bool = game.town.pick_up(tile)
	player.global_position = center + Vector3(1.7, 0.04, 0)
	await _aim(player, center + Vector3(3, 0, 0))
	_check(carried and player.tool.drop() and line.dropped.has(tile.id), "drop a load on a neighboring road")

func _fittings(game: Node) -> void:
	var player: FirstPersonController = game.player
	var frame: Transform3D = game.plot.pose(0)
	player.global_position = frame * Vector3(0, 0.02, 5.6)
	_key(KEY_F)
	await _aim(player, frame * Vector3(-0.5, 1.5, 3.16))
	await _window_and_vent(game, player, frame)
	await _capture("preview")
	await _fit()
	await _fit(MOUSE_BUTTON_RIGHT)
	_check(game.fitter.active and game.plot.items[0].fittings.is_empty() and game.town.parts.size() == 13, "remove fitting")
	await _fit()
	_key(KEY_2)
	await _aim(player, frame * Vector3(0.5, 1.5, 3.16))
	await _fit()
	_key(KEY_3)
	player.global_position = frame * Vector3(0, 0.02, -0.5)
	await _aim(player, frame * Vector3(0.5, 3.04, 1.5))
	await _capture("roof")
	await _fit()
	for x: float in [1.5, 2.5]:
		await _aim(player, frame * Vector3(x, 3.04, 1.5))
		await _fit()
	_key(KEY_F)
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	_check(saved.read(path) and saved.items.size() == 1 and saved.items[0].fittings == {
		"front:2:0": "panel", "front:3:0": "single_door", "roof:3:1": "plate",
		"roof:4:1": "plate", "roof:5:1": "plate"
	} and saved.catalog().size() == 18 and not game.fitter.active, "save fitted parts")
	player.global_position = frame * Vector3(0, 0.02, 7.7)
	await _aim(player, frame * Vector3(0, 1.5, 3))
	await _capture("fitted")
	var parts: Dictionary = game.town.parts
	for key: String in ["plot_000_door_front_3", "plot_000_roof_3_1"]:
		var part := parts.get(key) as ScrapComponent
		if not part:
			_check(false, "missing " + key)
			continue
		var front: bool = part.data.kind == "door"
		player.global_position = frame * (Vector3(1, 0.02, 5.75) if front else Vector3(0, 0.02, 1.5))
		if front:
			var closed := part.global_position
			await _aim(player, closed)
			player.tool.interact()
			await create_timer(0.4).timeout
			var opened := part.door_open and part.global_position.distance_to(closed) > 0.5
			await _aim(player, part.global_position)
			player.tool.interact()
			await create_timer(0.4).timeout
			_check(part.data.size.x == 2 and opened and not part.door_open and part.global_position.is_equal_approx(closed), "open and close 2 m door")
		else:
			var on_steel := part.global_basis.z.is_equal_approx(Vector3.UP)
			for bolt: Node3D in part.bolts:
				var local := frame.affine_inverse() * bolt.global_position
				var beam := parts["plot_000_rail_mid_0_0" if local.z < 1.5 else "plot_000_rail_x_0_1_1"] as ScrapComponent
				var anchor := beam.to_local(bolt.global_position)
				on_steel = on_steel and local.y > 3.08 and absf(anchor.y) < beam.data.size.y / 2 and part.id in beam.data.requires
			_check(on_steel, "both heads above their supporting flanges")
			await _aim(player, part.bolts[0].global_position)
			player.tool.scan(0)
			_check(player.tool.target != part or player.tool.bolt_index == -1, "reject underside")
			await _aim(player, part.global_position)
			player.tool.interact()
			await physics_frame
			_check(player.global_position.y >= 3.07, "roof access from below")
			await _aim(player, part.bolts[0].global_position)
			await _capture("roof_bolts")
		for i in 2:
			await _aim(player, part.bolts[i].global_position)
			player.tool.scan(0)
			if player.tool.target == part and player.tool.bolt_index == i:
				game.town.turn(part, i, 5.0)
		_check(game.state.line.ready.has(key) and not game.state.line.dropped.has(key)
			and part.freeze and not part.packed, "release from service face and keep mounted " + key)
		_check(game.town.pick_up(part) and game.state.line.held == key
			and game.town.drop_at(frame * Vector3(12, 0.2, 12)), "take and move released part " + key)
	await _double_door(game, frame)
	await _shelves(game, frame)
	await _roads(game)
	await _devices(current_scene)

func _window_and_vent(game: Node, player: FirstPersonController, frame: Transform3D) -> void:
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	for test: Dictionary in [
		{"key": KEY_8, "name": "window_panel", "opening": Vector2(0.7, 0.9)},
		{"key": KEY_9, "name": "vent_panel", "opening": Vector2(0.7, 0.45)},
	]:
		_key(test.key)
		await _fit()
		var fittings: Dictionary = game.plot.items[0].fittings
		var wall := game.town.parts.get("plot_000_wall_front_2") as ScrapComponent
		_check(fittings.get("front:2:0") == test.name and wall != null
			and wall.data.get("opening") == test.opening,
			"place %s in one wall slot with its opening" % test.name)
		_check(saved.read(path) and saved.items[0].fittings.get("front:2:0") == test.name
			and saved.catalog().get("plot_000_wall_front_2", {}).get("opening") == test.opening,
			"reload %s and reconstruct its opening" % test.name)
		_key(KEY_1)
		await _fit()
		_check(game.plot.items[0].fittings.get("front:2:0") == test.name,
			"occupied %s slot rejects a second fitting" % test.name)
		_key(test.key)
		await _fit(MOUSE_BUTTON_RIGHT)
		_check(not game.plot.items[0].fittings.has("front:2:0") and saved.read(path)
			and not saved.items[0].fittings.has("front:2:0"),
			"remove and save %s" % test.name)
	_key(KEY_1)
	await _aim(player, frame * Vector3(-0.5, 1.5, 3.16))

func _double_door(game: Node, frame: Transform3D) -> void:
	var player: FirstPersonController = game.player
	player.global_position = frame * Vector3(0, 0.02, -5.8)
	_key(KEY_F)
	_key(KEY_5)
	await _aim(player, frame * Vector3(-1.5, 1.5, -3.16))
	await _capture("double_preview")
	await _fit()
	var a := game.town.parts.get("plot_000_door_rear_1") as ScrapComponent
	var b := game.town.parts.get("plot_000_door_rear_3") as ScrapComponent
	_check(a and b and a.data.right_hinge and not b.data.right_hinge and a.bolts.size() + b.bolts.size() == 4,
			"4 m rear double door has two mirrored leaves")
	_key(KEY_1)
	await _aim(player, frame * Vector3(1.5, 1.5, -3.16))
	await _fit()
	_key(KEY_F)
	_check(not game.plot.items[0].fittings.has("rear:4:0"), "last slot belongs to the double door")
	if not a or not b:
		return
	player.global_position = frame * Vector3(0, 0.02, -8)
	await _aim(player, frame * Vector3(0, 1.5, -3.16))
	await _capture("double")
	for leaf: ScrapComponent in [a, b]:
		player.global_position = leaf.global_position + leaf.data.approach * 2.6 - Vector3.UP * 1.48
		await _aim(player, leaf.global_position)
		player.tool.interact()
		await create_timer(0.4).timeout
	_check(a.door_open and b.door_open and a.global_position.distance_to(b.global_position) > 3.6, "double doors open outwards")
	player.global_position = a.data.center + a.data.approach * 2.65 - Vector3.UP * 1.48
	await _aim(player, a.global_position)
	player.tool.interact()
	await create_timer(0.4).timeout
	for i in 2:
		await _aim(player, a.bolts[i].global_position)
		player.tool.scan(0)
		if player.tool.target == a and player.tool.bolt_index == i:
			game.town.turn(a, i, 5.0)
	_check(game.state.line.detached(a.id) and not game.state.line.detached(b.id) and b.door_open, "independent double door salvage")
	_check(game.town.pick_up(a) and game.town.drop_at(frame * Vector3(14, 0.2, 12)),
		"take and move the released double door leaf")

func _radio(game: Node) -> void:
	var player: FirstPersonController = game.player
	var crawler: Node3D = game.town.crawler
	var radio: Station = game.radio
	var start := player.global_transform
	var eyes := player.eyes.transform
	player.global_position = crawler.to_global(Vector3(0, 0.02, 4.95))
	var face := crawler.to_global(Vector3(-2.32, 1.45, 4.95))
	await _aim(player, face)
	_check(radio != null and radio.global_position.is_equal_approx(face) and player.tool.target == radio
		and not radio.powered and radio.level == 3, "focus the installed radio, off at volume 3")
	if radio and player.tool.target == radio:
		player.tool.interact()
		var station: int = radio.station_index
		_key(KEY_R)
		_key(KEY_EQUAL)
		_check(radio.powered and radio.station_index == 1 - station and radio.level == 4,
			"power on, tune the other station and raise the volume")
		_key(KEY_MINUS)
		var close_up := crawler.to_global(Vector3(-0.97, 0.02, 4.95))
		player.global_position = close_up
		await _aim(player, face)
		await _capture("radio")
		player.global_position = Vector3(-25, 0.02, -55)
		await physics_frame
		await process_frame
		await process_frame
		_check(radio.powered and radio.level == 3 and radio.speaker.volume_db <= -75,
			"powered radio fades out across the plot at default volume")
		player.global_position = close_up
		await _aim(player, face)
		player.tool.interact()
		_check(not radio.powered, "switch the radio back off")
	player.global_transform = start
	player.eyes.transform = eyes
	player.velocity = Vector3.ZERO
	await physics_frame

func _crouch(player: FirstPersonController) -> void:
	var collider := player.get_node("Collider") as CollisionShape3D
	var ctrl := InputEventKey.new()
	ctrl.physical_keycode = KEY_CTRL
	ctrl.pressed = true
	player.handle_control(ctrl)
	for i in 18:
		await physics_frame
	_check(player.is_crouching and is_equal_approx((collider.shape as CapsuleShape3D).height, 1.1)
		and absf(player.eyes.position.y - 0.9) < 0.01, "Ctrl lowers the eyes and capsule")
	var ceiling := Geo.solid(current_scene as Node3D, Vector3(1, 0.1, 1), player.global_position + Vector3.UP * 1.4)
	await physics_frame
	ctrl.pressed = false
	player.handle_control(ctrl)
	await physics_frame
	await physics_frame
	_check(player.is_crouching and (collider.shape as CapsuleShape3D).height < 1.35,
		"releasing Ctrl under a low ceiling keeps the player crouched")
	ceiling.queue_free()
	for i in 18:
		await physics_frame
	_check(not player.is_crouching and is_equal_approx((collider.shape as CapsuleShape3D).height, 1.8)
		and absf(player.eyes.position.y - 1.6) < 0.01, "stand automatically when headroom clears")

func _carry_clearance_physics(game: Node) -> void:
	# A separate elevated fixture exercises the real carrying collision query.
	var fixture := Node3D.new()
	game.add_child(fixture)
	var origin := Vector3(20, 15, -80)
	for spec: Array in [[Vector3(4, 0.2, 4), origin + Vector3(0, -0.1, 0)],
			[Vector3(1, 1, 1), origin + Vector3(1, 0.5, 0)]]:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[0]
		collision.shape = shape
		body.add_child(collision)
		fixture.add_child(body)
		body.global_position = spec[1]
	await physics_frame
	await physics_frame
	var carry := preload("res://scripts/salvage/device_carry.gd").new()
	carry.bounds = AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	var space := fixture.get_world_3d().direct_space_state
	var eyes := origin + Vector3(0, 2, 0)
	_check(carry.clear_position(space, origin, eyes, 3.0), "carried appliance can touch a neighboring appliance")
	_check(not carry.clear_position(space, origin + Vector3(0.1, 0, 0), eyes, 3.0),
		"carried appliance cannot overlap its neighbor")
	carry.bounds = AABB(Vector3(-0.5, 0, -0.25), Vector3(1, 1, 0.5))
	carry.orientation = Basis(Vector3.UP, PI / 2)
	_check(carry.clear_position(space, origin + Vector3(0.25, 0, 0), eyes, 3.0),
		"rotated carried appliance can touch its neighbor")
	fixture.queue_free()

func _run() -> void:
	# The placement guide is visual only: 21 lines on each axis at 10 cm.
	var grid_parent := Node3D.new()
	root.add_child(grid_parent)
	var guide := preload("res://scripts/player/ground_grid.gd").add_to(grid_parent)
	var points: PackedVector3Array = guide.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_check(points.size() == 84 and is_equal_approx(points[4].x - points[0].x, 0.1)
		and grid_parent.get_child_count() == 1 and guide is MeshInstance3D,
		"ground placement guide draws a non-colliding 10 cm grid")
	grid_parent.queue_free()
	# Ground appliances share a 10 cm grid and may touch, but not overlap.
	var placement := preload("res://scripts/salvage/plot_layout.gd").new()
	var first := {"key": "washer", "x": -199, "z": -800, "turn": 0}
	var adjacent := {"key": "dryer", "x": -189, "z": -800, "turn": 0}
	var overlap := {"key": "dryer", "x": -190, "z": -800, "turn": 0}
	_check(placement.floor_pose(first).origin.is_equal_approx(Vector3(-19.9, 0, -80))
		and placement.floor_problem(first).is_empty(), "ground appliance uses 10 cm coordinates")
	placement.floor_devices["device_1"] = first
	_check(placement.floor_problem(adjacent).is_empty(), "1 m appliances can touch on the ground")
	_check(not placement.floor_problem(overlap).is_empty(), "ground appliances cannot overlap by 10 cm")
	var restored := preload("res://scripts/salvage/plot_layout.gd").new()
	var saved_devices := {"device_1": first, "device_2": adjacent}
	_check(restored._decode({"version": 6, "items": [], "floor_devices": saved_devices, "storage": {}})
		and restored.floor_devices == saved_devices
		and restored.floor_pose(restored.floor_devices["device_2"]).origin.is_equal_approx(Vector3(-18.9, 0, -80))
		and restored.catalog().has("device_1/door") and restored.catalog().has("device_2/door"),
		"reload adjacent appliances with 10 cm coordinates and stable IDs")
	# Each old preset is retired without confusing the storage building key
	# with the separate saved storage dictionary. New frames still round-trip.
	for key: String in preload("res://scripts/salvage/plot_layout.gd").RETIRED_BUILDINGS:
		var migrated := preload("res://scripts/salvage/plot_layout.gd").new()
		var size: Vector2i = migrated.recipes[key].size
		var row := [key, 0, 0, 0, size.x, size.y]
		if key == "frame":
			row.append({})
		_check(migrated._decode({"version": 4, "items": [row], "floor_devices": {}, "storage": {}}) and migrated.items.is_empty(), "retire old " + key)
	var fresh := preload("res://scripts/salvage/plot_layout.gd").new()
	_check(fresh._decode({"version": 5, "items": [["frame", 0, 0, 0, 1, 1, {}]], "floor_devices": {}, "storage": {}}) and fresh.items.size() == 1, "retain new frame")
	const Layout := preload("res://scripts/salvage/plot_layout.gd")
	var legacy := Layout.new()
	var panels := {"front:1:0": "panel", "front:1:1": "shelf", "front:2:0": "panel", "front:2:1": "shelf"}
	_check(legacy._decode({"version": 3, "items": [["frame", 6, 6, 1, 1, 1, panels]], "floor_devices": {}})
		and legacy.items.is_empty() and legacy.storage.is_empty(),
		"retire old wall shelves with their frame")
	_device_catalog(Layout.new())
	_old_appliance()
	_ready_load()
	change_scene_to_file(SCENE)
	await scene_changed
	await process_frame
	var game := current_scene
	_check(game.saves.path.is_empty() and game.town.parts.is_empty() and game.salvage.parts.is_empty(), "blank plot")
	await _capture("empty")
	await _iron_rack(game)
	_key(KEY_B)
	_click(Vector2(496, 242))
	_check(game.editor.visible and paused and game.plot.items.is_empty(), "factory access")
	_key(KEY_R)
	var point := Vector2(382, 418)
	_click(point)
	_click(point)
	_check(game.plot.items.size() == 1 and game.plot.bounds(game.plot.items[0]).size == Vector2i(2, 2)
		and game.plot.items[0].turn == 1, "rotate and reject overlap")
	_click(point, MOUSE_BUTTON_RIGHT)
	_key(KEY_Z, true)
	_check(game.plot.items.size() == 1, "undo removal")
	await _capture("editor")
	_click(Vector2(1384, 818))
	if current_scene == null:
		await scene_changed
	game = current_scene
	await process_frame
	await _carry_clearance_physics(game)
	var steel := 0
	for spec: Dictionary in game.state.line.catalog.values():
		if spec.kind in ["rail", "beam"] and spec.footprint.size == Vector2(6, 6):
			steel += 1
	_check(not paused and not game.editor.visible and game.town.parts.size() == 13 and steel == 13, "bare steel")
	_key(KEY_B)
	_click(point, MOUSE_BUTTON_RIGHT)
	_key(KEY_ESCAPE)
	_check(not paused and game.plot.items.size() == 1, "cancel")
	await _capture("built")
	if passed == total:
		await _radio(game)
		await _crouch(game.player)
		await _stairs(game)
		await _fittings(game)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	print("%d/%d passed" % [passed, total])
	quit(0 if passed == total else 1)
