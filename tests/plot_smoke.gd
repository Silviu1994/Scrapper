extends "res://tests/smoke_base.gd"

# Buildings, the yard and the workshop. Appliances are in appliance_smoke.gd.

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

func _iron_rack(game: Node) -> void:
	# Stage a batch on the blank plot. Save & play below resets this stock.
	var player: FirstPersonController = game.player
	var crawler: Node3D = game.town.crawler
	var line: ScrapLine = game.state.line
	var start := player.global_transform
	var eyes := player.eyes.transform
	line.scrap = 200
	game.state.inventory_changed.emit()
	var smelter := crawler.get_node("Smelter") as Smelter
	var approach := PlayFixture.machine_approach(smelter)
	player.global_position = approach
	await _aim(player, smelter.slots[0].button.global_position)
	_use(player)
	_check(line.melting and line.scrap == 100, "press the furnace button from where the ingots are taken")
	line.advance(60.0)
	await _aim(player, PlayFixture.machine_target(smelter))
	_use(player)
	_check(line.held_iron == 1 and line.ready_iron == 0 and line.hands_full(), "take the ingot with E")
	var along: float = game.town.iron_rack.position.z
	player.global_position = crawler.to_global(Vector3(0, 0.02, along))
	var shelf := crawler.to_global(Vector3(1.94, 1, along))
	await _aim(player, shelf)
	var spot: MeshInstance3D = game.town.iron_rack._next
	var marked := spot.transform
	_check(spot.visible, "the held ingot's place on the rack is highlighted")
	await _capture("iron_rack_spot")
	_use(player)
	_check(line.racked_iron == 1 and not line.hands_full(), "stack the ingot on the workshop iron rack")
	_check(not spot.visible and marked.origin.is_equal_approx(
		(game.town.iron_rack._stack as MultiMesh).get_instance_transform(0).origin), "it lands where marked")
	await _capture("iron_rack")
	await _aim(player, shelf)
	_use(player)
	_check(line.racked_iron == 0 and line.held_iron == 1, "retrieve the same ingot from the rack")
	player.global_position = approach
	await _aim(player, PlayFixture.machine_target(smelter))
	_use(player)
	_check(line.ready_iron == 1 and not line.hands_full() and game.state.refined.metal == 1,
		"return the ingot to the Smelter without duplicating Metal")
	player.global_transform = start
	player.eyes.transform = eyes
	player.velocity = Vector3.ZERO
	await physics_frame

func _shelves(game: Node, frame: Transform3D) -> void:
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	var line := town.line
	var rack := frame.origin + Vector3(9, 0, 4) # Clear of the fence across the road.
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
	_check(line.catalog.has(wall) and ScrapLine.scrap_for(line.catalog[wall]) == 120,
		"a fitted 1 × 3 m wall sheet yields 60 scrap")
	if not wall_plate or brackets.size() != 2:
		return
	player.global_position = frame * Vector3(-1, 0.02, 0.45)
	var crouch := InputEventKey.new()
	crouch.physical_keycode = KEY_CTRL
	crouch.pressed = true
	player.handle_control(crouch)
	for i in 20:
		await physics_frame
	var released := await _unfasten(player, wall_plate, "wrench")
	crouch.pressed = false
	player.handle_control(crouch)
	_check(released and line.blocker(brackets[0].id) != "" and line.blocker(brackets[1].id) != "",
		"unbolted plate still on its brackets until lifted")
	player.tool.interact()
	_check(line.held == wall_plate.id and town.drop_at(frame * Vector3(1.5, 0.5, 0))
		and line.blocker(brackets[0].id).is_empty() and line.blocker(brackets[1].id).is_empty()
		and line.blocker(wall) != "", "take wall plate to release its brackets while keeping wall locked")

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
	var frame_parts: int = game.town.parts.size()
	_check(game.plot.items.size() == 7 and game.has_node("Road") and game.state.line.catalog.size() == frame_parts
		and not game.state.line.catalog.has("plot_002/plate"), "roads reach the frame and add nothing to salvage")
	var player: FirstPersonController = game.player
	var middle: Vector2 = game.plot.corner() + (Vector2(game.plot.items[-1].cell) + Vector2(0.5, 0.5)) * 3.0
	player.global_position = Vector3(middle.x - 4, 0.04, middle.y)
	await _aim(player, Vector3(middle.x, 0, middle.y))
	await _capture("roads")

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
			# The ladder leans on the front under the plate, and its top steps onto the roof.
			var climbed: bool = await _on_ladder(player, frame * Vector3(0.5, 0.02, 5.5), frame * Vector3(0.5, 0.6, 3))
			for i in 200:
				if not player.ladder:
					break
				player.step(Vector3.FORWARD, player.walk_speed, 1.0 / 60.0)
				await physics_frame
			_check(climbed and not player.ladder and player.global_position.y >= 3.07,
				"up the ladder onto the roof: %.2f" % player.global_position.y)
			_leave_ladder(player)
			# A few steps along the roof, to the middle of the plate.
			player.global_position = Vector3(part.global_position.x, player.global_position.y, part.global_position.z)
			await _aim(player, part.bolts[0].global_position)
			await _capture("roof_bolts")
		for i in 2:
			await _aim(player, part.bolts[i].global_position)
			player.tool.scan(0)
			if front and (player.tool.target != part or player.tool.bolt_index != i):
				var stand := player.global_position
				_check(await _on_ladder(player, stand, frame * Vector3(1, 0.6, 3)) and await _climb_to(player, part, i),
					"reach the top hinge from the ladder")
			if player.tool.target == part and player.tool.bolt_index == i:
				var glows := func() -> bool:
					return part.bolts[i].find_children("*", "GeometryInstance3D", true, false).any(
						func(mesh: GeometryInstance3D) -> bool: return mesh.material_overlay != null)
				_check(glows.call(), "the aimed fastener lights up under the right tool " + key)
				player.tool.clear_focus()
				_check(not glows.call(), "and goes dark when the aim leaves " + key)
				player.tool.scan(0)
				game.town.turn(part, i, 5.0)
			_leave_ladder(player)
		_check(game.state.line.ready.has(key) and not game.state.line.dropped.has(key)
			and part.freeze and not part.packed, "release from service face and keep mounted " + key)
		_check(game.town.pick_up(part) and game.state.line.held == key
			and game.town.drop_at(frame * Vector3(12, 0.2, 12)), "take and move released part " + key)
	await _double_door(game, frame)
	await _shelves(game, frame)
	await _roads(game)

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
		if player.tool.target != a or player.tool.bolt_index != i:
			var stand := player.global_position
			_check(await _on_ladder(player, stand, a.global_position - Vector3.UP * 0.6) and await _climb_to(player, a, i),
				"reach the double door's top hinge from the ladder")
		if player.tool.target == a and player.tool.bolt_index == i:
			game.town.turn(a, i, 5.0)
		_leave_ladder(player)
	_check(game.state.line.detached(a.id) and not game.state.line.detached(b.id) and b.door_open, "independent double door salvage")
	_check(game.town.pick_up(a) and game.town.drop_at(frame * Vector3(14, 0.2, 12)),
		"take and move the released double door leaf")

func _radio(game: Node) -> void:
	var player: FirstPersonController = game.player
	var crawler: Node3D = game.town.crawler
	var radio: Station = game.radio
	var start := player.global_transform
	var eyes := player.eyes.transform
	var spot: Vector3 = game.town.crawler.radio_spot()
	player.global_position = crawler.to_global(Vector3(0, 0.02, spot.z))
	var face := crawler.to_global(spot)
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
		var close_up := crawler.to_global(Vector3(0.6, 0.02, spot.z))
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
	const Layout := preload("res://scripts/salvage/plot_layout.gd")
	var fresh := Layout.new()
	_check(fresh._decode({"version": Layout.VERSION, "items": [["frame", 0, 0, 0, 1, 1, {}]], "floor_devices": {}, "storage": {}})
		and fresh.items.size() == 1, "load a saved frame")
	var outdated := "user://plot-outdated-%d.json" % Time.get_ticks_usec()
	var file := FileAccess.open(outdated, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 4, "items": [["garage", 0, 0, 0, 2, 2]], "floor_devices": {}, "storage": {}}))
	file.close()
	var empty := Layout.new()
	_check(not empty.read(outdated) and FileAccess.file_exists(outdated + ".old")
		and empty.save(outdated).is_empty(), "set an outdated layout aside")
	DirAccess.remove_absolute(outdated)
	DirAccess.remove_absolute(outdated + ".old")
	# These steps build on a cleared plot, not on the starting street.
	Layout.new().save(path)
	change_scene_to_file(SCENE)
	await scene_changed
	await process_frame
	var game := current_scene
	_check(game.town.parts.is_empty(), "blank plot")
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
	_finish()
