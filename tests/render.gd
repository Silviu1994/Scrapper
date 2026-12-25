extends SceneTree

# Optional render smoke test. Frames go to the project's user data directory.
func _initialize() -> void:
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	run.call_deferred()

func capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://demo_" + label + ".png")
	print(file)
	root.get_texture().get_image().save_png(file)

func _aim(player: FirstPersonController, point: Vector3) -> void:
	var delta := point - player.eyes.global_position
	player.rotation.y = atan2(-delta.x, -delta.z)
	player.eyes.rotation.x = asin(delta.normalized().y)
	player.tool.scan(0)

func _sol_appliances() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 24.0
	camera.make_current()
	var town: ScrapTown = game.town
	# Eye and target height in each appliance's local frame. Look in from
	# opposite sides of the laundry pair and higher up for the burners.
	var views := {
		"washer": [Vector3(-1.43, 1.22, 3.04), 0.49],
		"dryer": [Vector3(1.43, 1.22, 3.04), 0.49],
		"dishwasher": [Vector3(1.32, 1.28, 3.12), 0.49],
		"oven": [Vector3(-1.21, 2.15, 3.35), 0.50],
		"countertop_oven": [Vector3(-0.88, 0.88, 2.05), 0.29],
		"microwave": [Vector3(-0.74, 0.73, 1.88), 0.24],
		"refrigerator": [Vector3(-1.85, 2.05, 5.65), 0.97],
	}
	for symbol: String in views:
		var door: ScrapComponent = town.parts[symbol + "_01/door"]
		var pose := Transform3D(door.global_basis, door.data.origin)
		var eye: Vector3 = views[symbol][0]
		camera.look_at_from_position(pose * eye, pose * Vector3(0, views[symbol][1], 0))
		await capture("sol_" + symbol)
	var washer: ScrapComponent = town.parts["washer_01/door"]
	var dryer: ScrapComponent = town.parts["dryer_01/door"]
	var center: Vector3 = washer.data.origin.lerp(dryer.data.origin, 0.5)
	camera.look_at_from_position(center + washer.global_basis * Vector3(-0.68, 1.54, 4.38), center + Vector3.UP * 0.49)
	await capture("sol_laundry")
	game.free()
	await process_frame

# Use the real release and packing path so the sheet shows the same part
# the player picks up, without bolt heads or frame-owned hardware.
func _remove_for_review(town: ScrapTown, id: String, slot: int) -> bool:
	var part: ScrapComponent = town.parts[id]
	for i in part.bolts.size():
		if not town.turn(part, i, 2.0):
			return false
	if not town.pick_up(part) or not town.drop_at(Vector3(-2, 0.6, -80 + slot * 1.2)):
		return false
	return part.packed and part.bundle.is_ancestor_of(part.shell) and town.line.detached(id)

# Remove only the lid through the normal salvage path, then inspect each
# mounted board and its frame-owned tray from above the appliance.
func _board_mounts() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var town: ScrapTown = game.town
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var heights := {"washer": 0.93, "dryer": 0.93, "dishwasher": 0.93,
		"oven": 0.93, "countertop_oven": 0.60, "microwave": 0.43, "refrigerator": 1.94}
	var index := 0
	for symbol: String in heights:
		if not _remove_for_review(town, symbol + "_01/top", index):
			push_error("Cannot remove " + symbol + " lid")
			quit(1)
			return
		var door: ScrapComponent = town.parts[symbol + "_01/door"]
		var pose := Transform3D(door.global_basis, door.data.origin)
		var height: float = heights[symbol]
		camera.look_at_from_position(pose * Vector3(1.0, height + 1.65, 1.35),
			pose * Vector3(0, height, 0))
		await capture("board_mount_" + symbol)
		index += 1
	game.free()
	await process_frame

func _mini_oven_clearance() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var town: ScrapTown = game.town
	for i in 3:
		var cover: String = ["top", "rear", "right"][i]
		if not _remove_for_review(town, "countertop_oven_01/" + cover, i):
			push_error("Cannot remove mini oven " + cover)
			quit(1)
			return
	var door: ScrapComponent = town.parts["countertop_oven_01/door"]
	var pose := Transform3D(door.global_basis, door.data.origin)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 34.0
	camera.make_current()
	camera.look_at_from_position(pose * Vector3(1.45, 0.90, -1.40), pose * Vector3(0, 0.48, 0))
	await capture("mini_oven_clearance_rear")
	camera.look_at_from_position(pose * Vector3(1.5, 0.65, 0.15), pose * Vector3(0, 0.49, 0))
	await capture("mini_oven_clearance_side")
	game.free()
	await process_frame

func _components() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var town: ScrapTown = game.town
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	var covers := ["washer_01/console", "washer_01/door", "washer_01/front", "dishwasher_01/rear",
		"refrigerator_01/rear", "microwave_01/top", "microwave_01/rear"]
	for i in covers.size():
		if not _remove_for_review(town, covers[i], i):
			push_error("Cannot remove " + covers[i])
			quit(1)
			return
	# Pose each camera relative to the removed cover's original service face.
	var bays := {
		"washer_01/front": [Vector3(-0.25, 0.66, 1.83), Vector3(0, 0.51, 0.29), 42.0],
		"dishwasher_01/rear": [Vector3(0, 0.51, 1.24), Vector3(0, 0.35, 0.35), 43.0],
		"refrigerator_01/rear": [Vector3(0.13, 0.45, 1.3), Vector3(0, 0.25, 0.28), 30.0],
		"microwave_01/rear": [Vector3(-0.49, 0.84, 0.96), Vector3(-0.31, 0.26, 0.07), 34.0],
	}
	for id: String in bays:
		var data: Dictionary = town.parts[id].data
		var pose := Transform3D(data.basis, data.origin)
		var eye: Vector3 = bays[id][0]
		var target: Vector3 = bays[id][1]
		camera.fov = bays[id][2]
		camera.look_at_from_position(pose * eye, pose * target)
		await capture("bay_" + id.get_slice("_", 0))

	# Review at equal image sizes, not equal physical scale. Stage above
	# the yard so the original sun and sky still light each service face.
	var stage := Geo.group(game, Vector3(0, 12, -70), "ComponentReview")
	stage.rotation.y = PI
	var floor_mesh := Geo.box(stage, Vector3(8, 0.1, 8), Vector3.DOWN * 0.05, Geo.STEEL)
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("737578")
	matte.roughness = 1.0
	floor_mesh.material_override = matte
	var ids := ["washer_01/board", "dishwasher_01/motor", "dishwasher_01/pump", "washer_01/drum",
		"dishwasher_01/heating_element", "microwave_01/transformer", "microwave_01/magnetron", "refrigerator_01/compressor"]
	var tile := Vector2i(576, 480)
	var sheet := Image.create_empty(tile.x * 4, tile.y * 2, false, Image.FORMAT_RGB8)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	for i in ids.size():
		if not _remove_for_review(town, ids[i], i + covers.size()):
			push_error("Cannot recover " + ids[i])
			quit(1)
			return
		var part: ScrapComponent = town.parts[ids[i]]
		var model := part.shell.duplicate() as Node3D
		stage.add_child(model)
		var size: Vector3 = part.data.size
		model.transform = Transform3D(Basis.IDENTITY, Vector3.UP * size.y * 0.5)
		var direction := Vector3(0.48, 0.46, 1.0)
		if part.data.module == "motherboard":
			direction = Vector3(0.26, 0.34, 1.0)
		camera.look_at_from_position(stage.to_global(model.position + direction), model.global_position)
		var to_view := Transform3D(camera.global_basis.inverse() * stage.global_basis, Vector3.ZERO)
		var projected := to_view * AABB(-size * 0.5, size)
		camera.size = maxf(projected.size.y, projected.size.x / 1.2) * 1.13
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		var crop := Vector2i(roundi(frame.get_height() * 1.2), frame.get_height())
		var image := frame.get_region(Rect2i((frame.get_size() - crop) / 2, crop))
		image.convert(sheet.get_format())
		image.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, tile), Vector2i(i % 4, i >> 2) * tile)
		model.free()
	var path := ProjectSettings.globalize_path("user://demo_components.png")
	if sheet.save_png(path) != OK:
		push_error("Cannot save " + path)
		quit(1)
		return
	print(path)
	game.free()
	await process_frame
	quit()

func _washer() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	var pilot: FirstPersonController = game.player
	var town: ScrapTown = game.town
	var fascia: ScrapComponent = town.parts["washer_01/console"]
	var board: ScrapComponent = town.parts["washer_01/board"]
	var pose := Transform3D(fascia.basis, fascia.data.origin)
	await physics_frame
	await physics_frame
	pilot.global_position = pose * Vector3(1.25, 0.01, 2.2)
	_aim(pilot, pose * Vector3(0, 0.72, 0))
	await capture("washer")
	if "--washer-only" in OS.get_cmdline_user_args():
		var detail := Camera3D.new()
		game.add_child(detail)
		detail.fov = 23.0
		game.hud.hide()
		detail.make_current()
		detail.look_at_from_position(pose * Vector3(-1.43, 1.22, 3.04), pose * Vector3(0, 0.49, 0))
		await capture("washer_detail")
		detail.look_at_from_position(pose * Vector3(0, 0.49, 3.35), pose * Vector3(0, 0.48, 0))
		await capture("washer_front")
		detail.free()
		pilot.eyes.make_current()
		game.hud.show()
	pilot.global_position = pose * Vector3(0, 0.01, 1.94)
	for part: ScrapComponent in [fascia, board]:
		for bolt: Node3D in part.bolts:
			_aim(pilot, bolt.global_position)
			pilot.tool.trigger = true
			if part == fascia and bolt == part.bolts[0]:
				pilot.tool.scan(0.32)
				await capture("screw")
			pilot.tool.scan(2)
			pilot.tool.stop()
		await create_timer(0.65).timeout
		if part == fascia:
			town.pick_up(fascia)
			town.drop_at(Vector3(0, 0.1, -70))
			_aim(pilot, board.global_position)
			await capture("board")
	town.pick_up(board)
	var crawler := game.get_node("Crawler") as Node3D
	var bench := game.get_node("Crawler/Workbench") as Node3D
	pilot.global_position = crawler.to_global(Vector3(0, 0.01, bench.position.z))
	_aim(pilot, bench.global_position)
	await capture("bench")
	pilot.tool.interact()
	await capture("craft_board")
	game.show_station("")
	pilot.global_position = crawler.to_global(Vector3(0, 0.01, town.component_rack.position.z - 0.85))
	_aim(pilot, town.component_rack.to_global(Vector3(0.235, 1.3, 0.4)))
	pilot.tool.interact()
	_aim(pilot, board.global_position)
	await capture("component_rack")
	# Stage the two service views using real release and packing logic.
	for key: String in ["door", "front", "rear", "top"]:
		var part: ScrapComponent = town.parts["washer_01/" + key]
		for i in part.bolts.size():
			town.turn(part, i, 2.0)
		town.pick_up(part)
		town.drop_at(Vector3(2 + part.get_index() % 20, 0.1, -70))
		await physics_frame
	await create_timer(0.65).timeout
	game.hud.timer = 0
	pilot.global_position = pose * Vector3(0, 0.01, 2.05)
	_aim(pilot, pose * Vector3(0, 0.68, 0.2))
	await capture("drum")
	pilot.global_position = pose * Vector3(0, 0.01, -2.05)
	_aim(pilot, pose * Vector3(0, 0.60, -0.3))
	await capture("motor")
	var motor: ScrapComponent = town.parts["washer_01/motor"]
	for i in motor.bolts.size():
		town.turn(motor, i, 2.0)
	town.pick_up(motor)
	pilot.global_position = crawler.to_global(Vector3(0, 0.01, bench.position.z))
	_aim(pilot, bench.global_position)
	await capture("motor_delivery")
	pilot.tool.interact()
	await capture("craft_motor")
	game.show_station("")
	game.free()
	await process_frame

func _sol_workshop() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	game.state.purchased.append("radio")
	game._apply_upgrades()
	await physics_frame
	await physics_frame
	game.hud.hide()
	game.player.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	var crawler := game.get_node("Crawler") as Node3D
	# Vertical FOV, eye and aim point in deck coordinates.
	var views := {
		"crawler": [36.0, Vector3(12, 4.1, -8), Vector3(0, 1.1, 4.5)],
		"aisle": [71.0, Vector3(0, 1.53, 0.39), Vector3(0, 1.35, 5)],
		"line": [53.0, Vector3(-1, 1.64, 0.65), Vector3(2.1, 1.08, 1.69)],
		"bench": [48.0, Vector3(1, 1.64, 2.88), Vector3(-2.1, 1.12, 1.48)],
		"cabin": [58.0, Vector3(0, 1.55, 6), Vector3(0, 1.36, 10.5)],
		"rack": [56.0, Vector3(1, 1.52, 8.3), Vector3(-1.94, 1.18, 9.25)],
		"radio": [47.0, Vector3(0, 1.6, 3.5), Vector3(-2.2, 1.32, 4.5)],
	}
	for label: String in views:
		var view: Array = views[label]
		camera.fov = view[0]
		camera.look_at_from_position(crawler.to_global(view[1]), crawler.to_global(view[2]))
		await capture("sol_" + label)
	var town: ScrapTown = game.town
	var door: ScrapComponent = town.parts.workshop_door
	var pose := Transform3D(door.global_basis, door.global_position)
	camera.fov = 46
	camera.look_at_from_position(pose * Vector3(-1.6, 1.22, 8.6), pose * Vector3(0, 0.44, -1))
	await capture("sol_workshop")
	await _unfasten(town, door.id)
	camera.fov = 62
	camera.look_at_from_position(pose * Vector3(0, 0.21, 2.8), pose * Vector3(0, -0.21, -4))
	await capture("sol_workshop_open")
	game.free()
	await process_frame

func _factory() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	var pilot: FirstPersonController = game.player
	var crawler := game.get_node("Crawler") as Node3D
	var mill := crawler.get_node("Shredder") as Node3D
	var kiln := crawler.get_node("Smelter") as Node3D
	var block: SalvageManager = game.sites.block
	block.cut(block.parts.Heap01, 1, 100)
	pilot.global_position = crawler.to_global(Vector3(0, -0.5, -1.9))
	_aim(pilot, crawler.to_global(Vector3(0.15, 1.84, 3.2)))
	await capture("entry")
	pilot.global_position = crawler.to_global(Vector3(0.65, -1.06, mill.position.z - 1.0))
	_aim(pilot, mill.to_global(Vector3(0.35, -0.3, -0.9)))
	pilot.tool.interact()
	await create_timer(0.7).timeout
	await capture("processing")
	game.state.line.advance(4)
	await capture("output")
	pilot.tool.interact()
	pilot.global_position = crawler.to_global(Vector3(0, 0.01, kiln.position.z))
	_aim(pilot, kiln.global_position)
	pilot.tool.interact()
	await create_timer(0.65).timeout
	await capture("furnace")
	game.set_paused(true)
	await capture("pause")
	game.set_paused(false)
	game.free()
	await process_frame

func _shredder_wall() -> bool:
	var game := preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.hud.hide()
	game.state.set_physics_process(false)
	var town: ScrapTown = game.town
	var layout := preload("res://scripts/salvage/plot_layout.gd").new()
	if not layout.place({"key": "frame", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE}):
		push_error("Cannot place the wall fixture frame")
		game.free()
		return false
	layout.items[0].fittings["front:2:0"] = "panel"
	var wall := "plot_000_wall_front_2"
	town.sync_frame("plot_000", {wall: layout.catalog()[wall]})
	var sheet: ScrapComponent = town.parts[wall]
	for index in sheet.bolts.size():
		if not town.turn(sheet, index, 2.0):
			push_error("Cannot release the wall sheet for the shredder render")
			game.free()
			return false
	if not town.pick_up(sheet) or not town.use_machine("Shredder"):
		push_error("Cannot feed the wall sheet for the shredder render")
		game.free()
		return false
	var mill := town.shredder
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 56
	camera.make_current()
	camera.look_at_from_position(mill.to_global(Vector3(4.6, 2.6, -3.2)),
		mill.to_global(Vector3(0.7, -0.3, -0.65)))
	await capture("shredder_wall_staged")
	town.line.advance(0.60 / town.line.shred_rate)
	await capture("shredder_wall_feeding")
	camera.look_at_from_position(town.crawler.to_global(Vector3(0.0, 1.57, -1.8)),
		mill.to_global(Vector3(1.0, -0.35, 0.0)))
	await capture("shredder_wall_from_ramp")
	game.free()
	await process_frame
	return true

func _deliver(game: Node) -> void:
	var line: ScrapLine = game.state.line
	if not line.held:
		return
	game.town.use_machine("Shredder")
	line.advance(5)
	if line.output:
		game.town.use_machine("Shredder")
		game.town.use_machine("Smelter")
		line.advance(100)
	game.hud.timer = 0

func _first_block() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	var pilot: FirstPersonController = game.player
	var block: SalvageManager = game.sites.block
	await physics_frame
	await physics_frame
	await capture("arrival")
	Input.action_press("block_map")
	await capture("yard_map")
	Input.action_release("block_map")
	var overview := Camera3D.new()
	game.add_child(overview)
	overview.make_current()
	game.hud.hide()
	overview.position = Vector3(0, 62, -75)
	overview.look_at(Vector3(0, 0, -75), Vector3.BACK)
	overview.fov = 52
	await capture("plan")
	overview.position = Vector3(6, 39, -123)
	overview.look_at(Vector3(0, 0, -74))
	overview.fov = 56
	await capture("block")
	pilot.eyes.make_current()
	game.hud.show()
	for view in [
		["vehicles", Vector3(-12, 1.4, -89), Vector3(-16, 1.3, -78)],
		["shutter", Vector3(10, 0.01, -74), Vector3(16, 1.5, -61)],
		["workshop", Vector3(-7, 0.01, -73), Vector3(-15, 1.6, -61)],
		["scrap", Vector3(-6.48, 0.01, -92), block.parts.Heap01.joint.global_position],
		["exit", Vector3(0, 0.01, -59), Vector3(0, 1.8, -50)],
		["lock", Vector3(0, 0.01, -52.55), block.parts.GateLock.joint.global_position]]:
		pilot.global_position = view[1]
		_aim(pilot, view[2])
		await capture(view[0])
	for id: String in ["Heap01", "Heap02", "Heap03"]:
		block.cut(block.parts[id], 1, 100)
		_deliver(game)
	block.cut(block.parts.Battery01, 1, 100)
	if game.state.refined.metal != 24 or game.state.line.held != "block/Battery01":
		push_error("Gate route failed to deliver iron and an intact battery")
		game.free()
		quit(1)
		return
	var bench := game.get_node("Crawler/Workbench") as Node3D
	pilot.global_position = bench.to_global(Vector3(2.15, -1.04, 0))
	_aim(pilot, bench.global_position)
	pilot.tool.interact()
	await capture("upgrades")
	game.show_station("")
	game.state.purchase("wrench")
	game.state.purchase("powered")
	block.cut(block.parts.GateLock, 2, 60)
	_deliver(game)
	pilot.global_position = Vector3(0, 0.01, -52.55)
	_aim(pilot, block.parts.Gate.joint.global_position)
	pilot.tool.trigger = true
	await create_timer(0.7).timeout
	await capture("gate_weld")
	pilot.tool.scan(5)
	pilot.tool.stop()
	pilot.global_position = Vector3(0, 0.01, -56)
	_aim(pilot, Vector3(0, 1, -45))
	await capture("gate_open")
	pilot.global_position = Vector3(0, 0.01, -49)
	await physics_frame
	await physics_frame
	await capture("completed")
	game.continue_demo()
	await capture("continue")
	game.free()
	await process_frame

func _unfasten(town: ScrapTown, id: String) -> void:
	var part: ScrapComponent = town.parts[id]
	for i in part.bolts.size():
		if not town.turn(part, i, 2.0):
			push_error("Cannot release " + id)
			quit(1)
			return
	await create_timer(0.55).timeout

func _appliances(game: Node) -> void:
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	var front: ScrapComponent = town.parts["refrigerator_01/door"]
	var pose := Transform3D(front.basis, front.data.origin)
	player.global_position = pose * Vector3(1.13, 0.01, 2.45)
	_aim(player, pose * Vector3(0, 0.94, 0))
	await capture("fridge")
	await _unfasten(town, "refrigerator_01/door")
	game.hud.timer = 0
	await capture("fridge_shelves")
	player.global_position = pose * Vector3(-0.49, 0.01, -2.54)
	_aim(player, pose * Vector3(0, 0.97, -0.36))
	await capture("fridge_rear")
	await _unfasten(town, "refrigerator_01/rear")
	game.hud.timer = 0
	await capture("fridge_open")
	front = town.parts["microwave_01/door"]
	pose = Transform3D(front.basis, front.data.origin)
	player.global_position = pose * Vector3(0.5, 0.01, 1.35)
	_aim(player, pose * Vector3(0, 0.26, 0.12))
	await capture("microwave")
	player.global_position = pose * Vector3(-0.22, 0.01, 0.93)
	_aim(player, pose * Vector3(0, 0.5, 0))
	await capture("microwave_top")
	await _unfasten(town, "microwave_01/top")
	game.hud.timer = 0
	_aim(player, pose * Vector3(0, 0.425, 0))
	await capture("microwave_open")

func _furniture(game: Node) -> void:
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	var front: ScrapComponent = town.parts["toolbox_01/case"]
	var pose := Transform3D(front.basis, front.data.origin)
	player.global_position = pose * Vector3(0.49, 0.01, 1.35)
	_aim(player, pose * Vector3(0, 0.41, 0.04))
	await capture("toolbox")
	await _unfasten(town, "toolbox_01/lid")
	game.hud.timer = 0
	_aim(player, pose * Vector3(0, 0.4, 0))
	await capture("toolbox_open")
	for shot in [
		["shack_door", "locker_01/door", "locker", 0.98, 2.4],
		["shed_door", "shelving_01/middle", "shelving", 0.86, 2.29],
		["workshop_door", "desk_01/drawer", "desk", 0.59, 2.15]
	]:
		await _unfasten(town, shot[0])
		front = town.parts[shot[1]]
		pose = Transform3D(front.basis, front.data.origin)
		player.global_position = pose * Vector3(0.42, 0.01, shot[4])
		game.hud.timer = 0
		_aim(player, pose * Vector3(0, shot[3], 0))
		await capture(shot[2])
		await _unfasten(town, shot[1])
		game.hud.timer = 0
		await capture(shot[2] + "_open")

func _industry(game: Node) -> void:
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	for shot in [
		["compressor_01/", "compressor", 0.78, 2.4, ["guard"]],
		["pump_01/", "pump", 0.8, 2.5, ["cover", "impeller", "housing"]],
		["motor_01/", "drive", 0.7, 2.27, ["shroud"]]
	]:
		var front: ScrapComponent = town.parts[shot[0] + shot[4][0]]
		var pose := Transform3D(front.basis, front.data.origin)
		player.global_position = pose * Vector3(0.8, 0.01, shot[3])
		game.hud.timer = 0
		_aim(player, pose * Vector3(0, shot[2], 0))
		await capture(shot[1])
		for key: String in shot[4]:
			await _unfasten(town, shot[0] + key)
			game.hud.timer = 0
			_aim(player, pose * Vector3(0, shot[2], 0))
			await capture(shot[1] + "_after_" + key)

func _vehicles(game: Node) -> void:
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	for i in 3:
		var prefix := "vehicle_%02d/" % (i + 1)
		var center: Vector3 = town.parts[prefix + "hood"].data.origin
		player.global_position = center + Vector3(2.93, 0.01, 5.29)
		game.hud.timer = 0
		_aim(player, center + Vector3(0, 1.52, 0.47))
		await capture(["pickup", "van", "tanker"][i])
		if i != 0:
			continue
		player.global_position = center + Vector3(0, 0.01, 4.65)
		for key: String in ["hood", "control", "radiator", "engine"]:
			await _unfasten(town, prefix + key)
			game.hud.timer = 0
			_aim(player, center + Vector3(0, 1.5, 2))
			await capture("pickup_after_" + key)
		player.global_position = center + Vector3(4.2, 0.01, 0.75)
		for key: String in ["", "door_l", "fender_l", "wheel_3"]:
			if key:
				await _unfasten(town, prefix + key)
			game.hud.timer = 0
			_aim(player, center + Vector3(1.1, 1.36, 0.3))
			await capture("pickup_after_" + key if key else "pickup_side")

func _object_shot(game: Node, id: String, offset: Vector3, aim: Vector3, title: String) -> void:
	var part: ScrapComponent = game.town.parts[id]
	var pose := Transform3D(part.data.basis, part.data.origin)
	game.player.global_position = pose * offset
	game.hud.timer = 0
	_aim(game.player, pose * aim)
	await capture(title)

func _repair(game: Node) -> void:
	var base := "repair_01_roof_0"
	await _object_shot(game, base, Vector3(4.5, 0.01, 8.6), Vector3(0, 1.6, 2.2), "repair_front")
	await _object_shot(game, base, Vector3(2.55, 0.01, 7.8), Vector3(0.25, 1.52, 0), "repair_corner")
	await _object_shot(game, base, Vector3(-2.5, 0.01, 6.6), Vector3(-2.2, 1.37, -4.7), "repair_bay")
	await _object_shot(game, base, Vector3(2.5, 0.01, 0.3), Vector3(2.5, 1.12, -3.1), "repair_desk")
	await _object_shot(game, base, Vector3(1.98, 0.01, 2.5), Vector3(0, 1.53, 2.5), "repair_window")
	await _unfasten(game.town, "repair_01_wall_right_1_window")
	await _object_shot(game, base, Vector3(1.98, 0.01, 2.5), Vector3(0, 1.53, 2.5), "repair_open")
	Input.action_press("block_map")
	await capture("repair_map")
	Input.action_release("block_map")

func _mill(game: Node) -> void:
	var base := "mill_01_stairs"
	await _object_shot(game, base, Vector3(-8.8, 0.01, 13.95), Vector3(-2, 3, 9.5), "mill_front")
	await _object_shot(game, base, Vector3(-2.5, 0.01, 12), Vector3(0, 1.6, 4.7), "mill_entry")
	await _object_shot(game, base, Vector3(-1.12, 0.01, 8.65), Vector3(-1.12, 2.78, 7.5), "mill_deck")
	await _object_shot(game, base, Vector3(0, 0.01, 7.4), Vector3(0, 1.29, 2.6), "mill_stairs")
	await _object_shot(game, base, Vector3(0, 0.01, 6.92), Vector3(0.65, 0.22, 5.08), "mill_guard")
	await _object_shot(game, base, Vector3(0, 1.52, 0), Vector3(0, 3.5, -7.5), "mill_ascent")
	await _object_shot(game, base, Vector3(-2.8, 3.01, -7.5), Vector3(0.5, 3.6, 0), "mill_landing")
	await _object_shot(game, base, Vector3(-2.5, 3.01, -6.2), Vector3(-2.5, 4.5, -10), "mill_panel")
	Input.action_press("block_map")
	await capture("mill_map")
	Input.action_release("block_map")
	await _unfasten(game.town, "mill_01_upper_rear_0")
	await _object_shot(game, base, Vector3(-2.5, 3.01, -6.2), Vector3(-2.5, 4, -10), "mill_open")
	await _object_shot(game, base, Vector3(0.5, 3.01, -6.4), Vector3(0.38, 6, -7.5), "mill_roof")
	await _object_shot(game, base, Vector3(0, 3.01, -6.92), Vector3(0, 1.45, 0.65), "mill_return")

func _garage(game: Node) -> void:
	var town: ScrapTown = game.town
	var base := "garage_01_roof_0"
	var front := Vector3(3.9, 0.01, 9)
	var center := Vector3(1.9, 1.56, 5)
	await _object_shot(game, base, front, center, "garage_front")
	await _object_shot(game, base, Vector3(-2.5, 0.01, 6.8), Vector3(-2.5, 1.51, 0), "garage_entry")
	await _object_shot(game, base, Vector3(4.15, 0.01, 4.15), Vector3(-2.4, 1.4, -2.25), "garage_inside")
	var divider: ScrapComponent = town.parts.garage_01_partition_x_1_0
	var seam := Vector3(0, 1.48, -2.5)
	await _object_shot(game, base, Vector3(-3.8, 0.01, -2.5), seam, "partition_a")
	town.turn(divider, 0, 3.0, "screwdriver", true)
	town.turn(divider, 1, 0.35, "screwdriver", true)
	await _object_shot(game, base, Vector3(3.8, 0.01, -2.5), seam, "partition_b")
	for i in [1, 2, 3]:
		if not town.turn(divider, i, 3.0, "screwdriver"):
			push_error("Cannot release shared wall")
			quit(1)
			return
	await create_timer(0.65).timeout
	await _object_shot(game, base, Vector3(3.8, 0.01, -2.5), Vector3(0, 0.92, -2.5), "partition_clear")
	await _object_shot(game, base, Vector3(0, 0.01, 2.18), Vector3(0, 2.05, 0.12), "partition_support")
	await _object_shot(game, base, Vector3(-2.5, 0.01, -1.9), Vector3(-2.5, 1.93, -5), "garage_liner")
	var side := Vector3(9.4, 0.01, 0.1)
	var middle := Vector3(5, 1.56, 0)
	await _object_shot(game, base, side, middle, "garage_fittings")
	await _object_shot(game, base, Vector3(6.75, 0.01, 2.5), Vector3(5, 1.66, 2.5), "garage_window")
	await _object_shot(game, base, Vector3(6.75, 0.01, -2.5), Vector3(5, 1.66, -2.5), "garage_guard")
	await _unfasten(town, "garage_01_wall_right_0_guard")
	await _object_shot(game, base, Vector3(6.75, 0.01, -2.5), Vector3(5, 1.66, -2.5), "garage_fan")
	await _unfasten(town, "garage_01_wall_right_0_fan")
	await _unfasten(town, "garage_01_wall_right_1_window")
	await _object_shot(game, base, side, middle, "garage_openings")
	await _object_shot(game, base, Vector3(0.55, 0.01, 0.1), middle, "garage_openings_inside")
	var sheet: ScrapComponent = town.parts.garage_01_wall_front_1_sheet_1
	var view := Vector3(2.5, 0.01, 8.25)
	var sign := Vector3(2.5, 1.5, 5)
	await _object_shot(game, base, view, sign, "garage_sheets")
	game.player.global_position = sheet.data.footprint.pose * Vector3(2.5, 0.01, 6.95)
	_aim(game.player, sheet.bolts[0].global_position)
	await capture("garage_bolt")
	await _unfasten(town, sheet.id)
	await _object_shot(game, base, view, sign, "garage_gap")
	await _unfasten(town, "garage_01_wall_front_1_sheet_0")
	await _unfasten(town, "garage_01_wall_front_1_sheet_2")
	await _object_shot(game, base, front, center, "garage_double")
	await _unfasten(town, base)
	await _object_shot(game, base, front, center, "garage_partial")
	await _object_shot(game, base, Vector3(0, 0.01, 6.9), Vector3(0, 2.05, 5.12), "garage_support")
	Input.action_press("block_map")
	await capture("garage_map")
	Input.action_release("block_map")
	if "--garage-only" in OS.get_cmdline_user_args():
		for key: String in ["wall_rear_0", "wall_rear_1", "wall_right_0", "wall_right_1", "wall_left_0", "wall_left_1"]:
			for i in 3:
				await _unfasten(town, "garage_01_%s_sheet_%d" % [key, i])
		await _unfasten(town, "garage_01_roof_1")
		await _object_shot(game, base, Vector3(7.5, 5.2, 10.1), Vector3(0, 1.15, 0), "garage_frame")
		game.state.purchased.append("powered")
		game.player.tool.apply_upgrades(game.state)
		var rail: ScrapComponent = town.parts.garage_01_rail_x_0_0_2
		town.turn(rail, 0, 3.0, "plasma")
		game.player.global_position = rail.data.footprint.pose * Vector3(-1.7, 0.01, 3.8)
		_aim(game.player, rail.bolts[1].global_position)
		game.player.tool.trigger = true
		game.player.tool.scan(0.25)
		await capture("garage_cut")
		game.player.tool.stop()

func _hall(game: Node, workshop: bool) -> void:
	var town: ScrapTown = game.town
	var player: FirstPersonController = game.player
	var prefix := "workshop_" if workshop else "shed_"
	var shot := "workshop_" if workshop else "storage_"
	var door := town.parts[prefix + "door"]
	var machine := town.parts[prefix + "pump"]
	var front := town.parts[prefix + "front_r"]
	var pose := Transform3D(door.basis, Vector3(door.position.x, 0, door.position.z))
	var outside := pose * (Vector3(-1.4, 0.01, 6.6) if workshop else Vector3(3.9, 0.01, 4.4))
	player.global_position = outside
	_aim(player, door.global_position)
	await capture(shot + "front")
	player.global_position = pose * Vector3(-0.9 if workshop else 0.0, 0.01, 2.55)
	_aim(player, door.bolts[0].global_position)
	await capture(shot + "shutter")
	await _unfasten(town, door.id)
	player.global_position = pose * Vector3(0, 0.01, 3.25)
	game.hud.timer = 0
	_aim(player, machine.global_position + Vector3(-0.6 if workshop else 0.6, 0.49, -0.75))
	await capture(shot + "entry")
	Input.action_press("block_map")
	await capture(shot + "entry_map")
	Input.action_release("block_map")
	player.global_position = machine.global_position + Vector3(0.35, -0.6, -2.87)
	_aim(player, machine.bolts[1].global_position)
	await capture(shot + ("compressor" if workshop else "cooler"))
	if workshop:
		var drawer := town.parts["desk_01/drawer"]
		player.global_position = drawer.global_position + drawer.basis.z * 1.94
		player.global_position.y = 0.01
		_aim(player, drawer.bolts[0].global_position)
		await capture("workshop_desk")
	else:
		_aim(player, town.parts["shelving_01/middle"].global_position)
		await capture("storage_shelves")
	player.global_position = front.global_position + front.basis.z * (2.12 if workshop else 2.5)
	player.global_position.y = 0.01
	_aim(player, front.bolts[0].global_position)
	await capture(shot + "panel")
	await _unfasten(town, front.id)
	player.global_position = outside
	game.hud.timer = 0
	_aim(player, door.data.center)
	await capture(shot + "open")
	# Isolated rendering fixture with the ratchet for the machine and beams.
	game.state.purchased.append("wrench")
	for key: String in ["front_l", "roof_l", "roof_r", "rear", "side_l", "side_r",
			"pump", "post_l", "post_r", "back_l", "back_r"]:
		await _unfasten(town, prefix + key)
	game.hud.timer = 0
	_aim(player, machine.data.center)
	await capture(shot + "clear")
	Input.action_press("block_map")
	await capture(shot + "clear_map")
	Input.action_release("block_map")

func _shack(game: Node) -> void:
	var town: ScrapTown = game.town
	var base := "shack_door"
	var front := Vector3(3.35, 0.01, 9.2)
	var middle := Vector3(0, 1.65, 3.15)
	await _object_shot(game, base, front, middle, "shack_front")
	await _object_shot(game, base, Vector3(-2.7, 0.01, 5.55), Vector3(-2.7, 1.66, 3.22), "shack_window")
	await _unfasten(town, "shack_window")
	await _object_shot(game, base, Vector3(-2.65, 0.01, 5.05), Vector3(-2.65, 1.66, 3.15), "shack_sill")
	var exhaust := Vector3(2.7, 1.66, 3.16)
	var nearby := Vector3(2.47, 0.01, 5.1)
	await _object_shot(game, base, nearby, exhaust, "shack_vent")
	await _unfasten(town, "shack_vent")
	await _object_shot(game, base, nearby, exhaust, "shack_fan")
	await _unfasten(town, "shack_fan")
	await _object_shot(game, base, front, middle, "shack_openings")
	await _object_shot(game, base, Vector3(2.68, 0.01, 5.4), Vector3(3.96, 2.61, 3.31), "shack_screw")
	for key: String in ["front_r", "front_l", "roof_r"]:
		await _unfasten(town, "shack_" + key)
	await _object_shot(game, base, front, middle, "shack_roof")
	for key: String in ["side_r", "side_l", "rear", "roof_l"]:
		await _unfasten(town, "shack_" + key)
	if not town.line.detached(base):
		await _unfasten(town, base)
	await _object_shot(game, base, Vector3(1.05, 0.01, 7.12), Vector3(0, 1.05, 0), "shack_frame")
	if "--shack-only" in OS.get_cmdline_user_args():
		Input.action_press("block_map")
		await capture("shack_frame_map")
		Input.action_release("block_map")
		# This isolated render fixture starts with a ratchet for the final posts.
		game.state.purchased.append("wrench")
		for key: String in ["pump", "post_l", "post_r", "back_l", "back_r"]:
			await _unfasten(town, "shack_" + key)
		Input.action_press("block_map")
		await capture("shack_clear_map")
		Input.action_release("block_map")

func _street(game: Node) -> void:
	var town: ScrapTown = game.town
	await capture("street_arrival")
	for i in [1, 2]:
		await _object_shot(game, "sign_0%d/face" % i, Vector3(0.35, 0.01, 2.85),
				Vector3(0, 1.57, 0), "street_sign_%d" % i)
	var cover := "streetlight_01/cover"
	await _object_shot(game, cover, Vector3(1.1, 0.01, 3.8), Vector3(0.62, 1.98, 0.15), "street_lamp")
	await _object_shot(game, cover, Vector3(0.1, 0.01, 1.86), Vector3(0, 1.23, 0.4), "street_cover")
	await _unfasten(town, cover)
	await _object_shot(game, cover, Vector3(0.1, 0.01, 1.86), Vector3(0, 1.23, 0.3), "street_board")
	await _unfasten(town, "streetlight_01/board")
	await _object_shot(game, cover, Vector3(1.1, 0.01, 3.8), Vector3(0.62, 1.98, 0.15), "street_off")
	var cable := "utility_01/cable"
	await _object_shot(game, cable, Vector3(0, 0.01, 7.6), Vector3(0, 2.1, 0), "street_line")
	await _object_shot(game, cable, Vector3(-5, 0.01, 2.0), Vector3(-5, 2.56, 0.38), "street_clamp")
	for i in 2:
		town.turn(town.parts[cable], i, 2)
	await _object_shot(game, cable, Vector3(-5, 0.01, 2.0), Vector3(-5, 2.56, 0.38), "street_half")
	await _object_shot(game, cable, Vector3(5, 0.01, 2.6), Vector3(5, 2.56, 0.38), "street_far")
	for i in [2, 3]:
		town.turn(town.parts[cable], i, 2)
	await create_timer(0.75).timeout
	_aim(game.player, town.parts[cable].global_position)
	game.hud.timer = 0
	await capture("street_coil")
	var gate := "yard_gate_01/gate"
	await _object_shot(game, gate, Vector3(0, 0.01, 4.65), Vector3(0, 1, 0), "street_gate")
	await _object_shot(game, gate, Vector3(1.45, 0.01, 1.9), Vector3(1.63, 1, 0.23), "street_latch")
	await _unfasten(town, "yard_gate_01/latch")
	await _unfasten(town, gate)
	await _object_shot(game, gate, Vector3(0, 0.01, 4.65), Vector3(0, 1, 0), "street_open")

func _objects() -> void:
	var game := preload("res://scenes/first_block.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	Input.action_press("block_map")
	await capture("object_map")
	Input.action_release("block_map")
	var workshop := "--workshop-only" in OS.get_cmdline_user_args()
	if workshop or "--storage-only" in OS.get_cmdline_user_args():
		await _hall(game, workshop)
		game.free()
		return
	if "--repair-only" in OS.get_cmdline_user_args():
		await _repair(game)
		game.free()
		return
	if "--mill-only" in OS.get_cmdline_user_args():
		await _mill(game)
		game.free()
		return
	if "--garage-only" in OS.get_cmdline_user_args():
		await _garage(game)
		game.free()
		return
	if "--shack-only" in OS.get_cmdline_user_args():
		await _shack(game)
		game.free()
		return
	if "--street-only" in OS.get_cmdline_user_args():
		await _street(game)
		game.free()
		return
	if "--vehicles-only" in OS.get_cmdline_user_args():
		await _vehicles(game)
		game.free()
		return
	if "--industry-only" in OS.get_cmdline_user_args():
		await _industry(game)
		game.free()
		return
	if "--furniture-only" in OS.get_cmdline_user_args():
		await _furniture(game)
		game.free()
		return
	await _appliances(game)
	if "--appliances-only" in OS.get_cmdline_user_args():
		game.free()
		return
	var front: ScrapComponent = town.parts["dumpster_01/front"]
	var pose := Transform3D(front.basis, front.data.origin)
	player.global_position = pose * Vector3(1.48, 0.01, 2.54)
	_aim(player, pose * Vector3(0, 0.70, 0.14))
	await capture("dumpster")
	await _unfasten(town, "dumpster_01/lid_l")
	game.hud.timer = 0
	_aim(player, pose * Vector3(0, 0.70, 0.14))
	await capture("dumpster_half")
	await _unfasten(town, "dumpster_01/lid_r")
	await _unfasten(town, "dumpster_01/front")
	game.hud.timer = 0
	_aim(player, pose * Vector3(0, 0.70, 0.14))
	await capture("dumpster_open")
	await _furniture(game)
	await _industry(game)
	await _vehicles(game)
	await _street(game)
	await _shack(game)
	await _garage(game)
	await _mill(game)
	await _repair(game)
	game.free()
	await process_frame

func run() -> void:
	var options := OS.get_cmdline_user_args()
	if "--mini-oven-clearance-only" in options:
		await _mini_oven_clearance()
		quit()
		return
	if "--shredder-only" in options:
		quit(0 if await _shredder_wall() else 1)
		return
	if "--board-mounts-only" in options:
		await _board_mounts()
		quit()
		return
	if "--sol-workshop-only" in options:
		await _sol_workshop()
		quit()
		return
	if "--components-only" in options:
		await _components()
		return
	if "--sol-only" in options:
		await _sol_appliances()
		quit()
		return
	for flag: String in ["--objects-only", "--appliances-only", "--furniture-only", "--industry-only", "--vehicles-only", "--street-only", "--shack-only", "--garage-only", "--mill-only", "--repair-only", "--storage-only", "--workshop-only"]:
		if flag in options:
			await _objects()
			quit()
			return
	await _washer()
	if "--washer-only" not in OS.get_cmdline_user_args():
		await _objects()
		await _factory()
		await _first_block()
	quit()
