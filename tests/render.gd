extends SceneTree

# Optional render smoke test. Frames go to the project's user data directory.
const Fixture := preload("res://tests/play_fixture.gd")
const WASHER := "device_2"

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

# Load My Plot from a temporary layout. The player's own plan is never touched.
func _open(layout: RefCounted, tools := GameState.booth_tools(), size: WorkshopSize = null) -> Node:
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	var error: String = layout.save(path)
	if error:
		push_error(error)
	var game := preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	game.spare_tools = tools
	game.save_path = path + ".sol"
	if size:
		game.get_node("GameState").line.workshop = size
	root.add_child(game)
	DirAccess.remove_absolute(path)
	return game

func _aim(player: FirstPersonController, point: Vector3) -> void:
	var delta := point - player.eyes.global_position
	player.rotation.y = atan2(-delta.x, -delta.z)
	player.eyes.rotation.x = asin(delta.normalized().y)
	player.tool.scan(0)

func _sol_appliances() -> void:
	var game := _open(Fixture.appliances())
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
		"fridge": [Vector3(-1.85, 2.05, 5.65), 0.97],
	}
	for symbol: String in views:
		var door: ScrapComponent = town.parts[Fixture.device_id(symbol) + "/door"]
		var pose := Transform3D(door.global_basis, door.data.origin)
		var eye: Vector3 = views[symbol][0]
		camera.look_at_from_position(pose * eye, pose * Vector3(0, views[symbol][1], 0))
		await capture("sol_" + symbol)
	var washer: ScrapComponent = town.parts["device_2/door"]
	var dryer: ScrapComponent = town.parts["device_4/door"]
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
	if not town.pick_up(part) or not town.drop_at(Vector3(25, 0.6, -80 + slot * 1.2)):
		return false
	return part.packed and part.bundle.is_ancestor_of(part.shell) and town.line.detached(id)

# Remove only the lid through the normal salvage path, then inspect each
# mounted board and its frame-owned tray from above the appliance.
func _board_mounts() -> void:
	var game := _open(Fixture.appliances())
	await physics_frame
	await physics_frame
	game.hud.hide()
	var town: ScrapTown = game.town
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var heights := {"washer": 0.93, "dryer": 0.93, "dishwasher": 0.93,
		"oven": 0.93, "countertop_oven": 0.60, "microwave": 0.43, "fridge": 1.94}
	# The clean top, then the rim screws at the back.
	for symbol: String in heights:
		var lid: ScrapComponent = town.parts[Fixture.device_id(symbol) + "/top"]
		var door: ScrapComponent = town.parts[Fixture.device_id(symbol) + "/door"]
		var pose := Transform3D(door.global_basis, lid.global_position)
		camera.look_at_from_position(pose * Vector3(-1.0, 0.75, 1.7), pose.origin)
		await capture("lid_front_" + symbol)
		camera.look_at_from_position(pose * Vector3(1.0, 0.55, -1.5), pose.origin)
		await capture("lid_back_" + symbol)
	var index := 0
	for symbol: String in heights:
		if not _remove_for_review(town, Fixture.device_id(symbol) + "/top", index):
			push_error("Cannot remove " + symbol + " lid")
			quit(1)
			return
		var door: ScrapComponent = town.parts[Fixture.device_id(symbol) + "/door"]
		var pose := Transform3D(door.global_basis, door.data.origin)
		var height: float = heights[symbol]
		camera.look_at_from_position(pose * Vector3(1.0, height + 1.65, 1.35),
			pose * Vector3(0, height, 0))
		await capture("board_mount_" + symbol)
		index += 1
	game.free()
	await process_frame

func _mini_oven_clearance() -> void:
	var game := _open(Fixture.appliances())
	await physics_frame
	await physics_frame
	game.hud.hide()
	var town: ScrapTown = game.town
	for i in 3:
		var cover: String = ["top", "rear", "right"][i]
		if not _remove_for_review(town, "device_7/" + cover, i):
			push_error("Cannot remove mini oven " + cover)
			quit(1)
			return
	var door: ScrapComponent = town.parts["device_7/door"]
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
	var game := _open(Fixture.appliances())
	await physics_frame
	await physics_frame
	game.hud.hide()
	var town: ScrapTown = game.town
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	var covers := ["device_2/console", "device_2/top", "device_2/door", "device_2/front", "device_5/rear",
		"device_3/rear", "device_1/top", "device_1/rear"]
	for i in covers.size():
		if not _remove_for_review(town, covers[i], i):
			push_error("Cannot remove " + covers[i])
			quit(1)
			return
	# Pose each camera relative to the removed cover's original service face.
	var bays := {
		"device_2/front": [Vector3(-0.25, 0.66, 1.83), Vector3(0, 0.51, 0.29), 42.0],
		"device_5/rear": [Vector3(0, 0.51, 1.24), Vector3(0, 0.35, 0.35), 43.0],
		"device_3/rear": [Vector3(0.13, 0.45, 1.3), Vector3(0, 0.25, 0.28), 30.0],
		"device_1/rear": [Vector3(-0.49, 0.84, 0.96), Vector3(-0.31, 0.26, 0.07), 34.0],
	}
	for id: String in bays:
		var data: Dictionary = town.parts[id].data
		var pose := Transform3D(data.basis, data.origin)
		var eye: Vector3 = bays[id][0]
		var target: Vector3 = bays[id][1]
		camera.fov = bays[id][2]
		camera.look_at_from_position(pose * eye, pose * target)
		await capture("bay_" + town.parts[id].data.map_symbol)

	# Review at equal image sizes, not equal physical scale. Stage above
	# the yard so the original sun and sky still light each service face.
	var stage := Geo.group(game, Vector3(0, 12, -70), "ComponentReview")
	stage.rotation.y = PI
	var floor_mesh := Geo.box(stage, Vector3(8, 0.1, 8), Vector3.DOWN * 0.05, Geo.STEEL)
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("737578")
	matte.roughness = 1.0
	floor_mesh.material_override = matte
	var ids := ["device_2/board", "device_5/motor", "device_5/pump", "device_2/drum",
		"device_5/heating_element", "device_1/transformer", "device_1/magnetron", "device_3/compressor"]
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
	var game := _open(Fixture.appliances())
	var pilot: FirstPersonController = game.player
	var town: ScrapTown = game.town
	var fascia: ScrapComponent = town.parts["device_2/console"]
	var board: ScrapComponent = town.parts["device_2/board"]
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
	pilot.global_position = crawler.to_global(Vector3(0, 0.01, town.component_rack.position.z - 0.85))
	_aim(pilot, town.component_rack.to_global(Vector3(0.235, 1.3, 0.4)))
	pilot.tool.interact()
	_aim(pilot, board.global_position)
	await capture("component_rack")
	# Stage the two service views using real release and packing logic.
	for key: String in ["door", "front", "rear", "top"]:
		var part: ScrapComponent = town.parts["device_2/" + key]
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
	var motor: ScrapComponent = town.parts["device_2/motor"]
	for i in motor.bolts.size():
		town.turn(motor, i, 2.0)
	town.pick_up(motor)
	pilot.global_position = crawler.to_global(Vector3(0, 0.01, town.component_rack.position.z - 0.85))
	_aim(pilot, town.component_rack.to_global(Vector3(0.235, 1.3, 0.4)))
	await capture("motor_delivery")
	game.free()
	await process_frame

# The folded Recycler and the smelter behind it, on the street: folded, moving, down and empty,
# with a 3 m sheet, beside the loaded worktable, the smelter from the aisle, and the freed ground.
func _factory() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.build_street()
	layout.floor_devices["device_90"] = {"key": "microwave", "x": 20, "z": -800, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	var line: ScrapLine = game.state.line
	pilot.set_physics_process(false)
	var crawler: Node3D = town.crawler
	var scrapper: Scrapper = town.scrapper
	var smelter: Smelter = crawler.get_node("Smelter")
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 55.0
	var shot := func(label: String, from: Vector3, to: Vector3) -> void:
		game.hud.hide()
		camera.make_current()
		camera.look_at_from_position(crawler.to_global(from), crawler.to_global(to))
		await _yard_shot(game, label)
	var aim := func(label: String, stand: Vector3, at: Vector3) -> void:
		pilot.global_position = crawler.to_global(stand)
		await physics_frame
		await physics_frame
		_aim(pilot, at)
		game.hud.show()
		pilot.eyes.make_current()
		await _yard_shot(game, label)
	var front := Vector3(-9.0, 0.6, 6.0)
	var three := Vector3(-7.6, 1.1, 9.6)
	var side := Vector3(-4.4, 0.5, 10.6)
	await shot.call("roll_closed_front", front, Vector3(-3, 0.6, 6))
	await shot.call("roll_closed_angle", three, Vector3(-3.2, 0.4, 5.4))
	await shot.call("roll_closed_low", Vector3(-4.6, -0.7, 8.4), Vector3(-3, 0.5, 5.8))
	await aim.call("roll_button", Vector3(-4.3, -1.07, 4.56), scrapper.button.global_position)
	scrapper.set_physics_process(false)
	scrapper.progress = 0.5
	scrapper._pose()
	await shot.call("roll_half_angle", three, Vector3(-3.6, 0.3, 5.6))
	await shot.call("roll_half_side", side, Vector3(-4, 0.1, 6))
	scrapper.set_physics_process(true)
	scrapper.snap(true)
	await shot.call("roll_open_angle", three, Vector3(-3.8, 0, 5.6))
	await shot.call("roll_open_side", side, Vector3(-4.2, -0.2, 6))
	await shot.call("roll_open_end", front, Vector3(-3, 0, 6))
	await shot.call("roll_open_mouth", Vector3(-5.2, 1.6, 5.0), Vector3(-3, 0.3, 6.1))
	await shot.call("roll_open_under", Vector3(-6.2, -0.75, 9.0), Vector3(-3.6, -0.2, 6))
	# A 3 m sheet on the rollers.
	var wall := "plot_000_wall_front_2"
	var frame := Fixture.PlotLayout.new()
	frame.place({"key": "frame", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE})
	frame.items[0].fittings["front:2:0"] = "panel"
	town.sync_frame("plot_000", {wall: frame.catalog()[wall]})
	var sheet: ScrapComponent = town.parts[wall]
	for index in sheet.bolts.size():
		town.turn(sheet, index, 10.0)
	town.pick_up(sheet)
	await aim.call("roll_load_prompt", Vector3(-6.4, -1.07, 6.0), crawler.to_global(Vector3(-4.6, 0.22, 6)))
	game.state.set_physics_process(false)
	town.use_machine("Recycler")
	await shot.call("roll_sheet_angle", three, Vector3(-3.8, 0, 5.6))
	line.advance(0.3 / line.shred_rate)
	await create_timer(0.3).timeout
	await shot.call("roll_sheet_side", side, Vector3(-4.4, -0.1, 6))
	line.advance(30.0)
	await process_frame
	# The worktable loaded beside the lowered bed.
	var table: Worktable = town.worktable
	table.stand(false, Transform3D(Basis(Vector3.UP, -PI / 2), crawler.to_global(Vector3(-4.6, -crawler.position.y, 3.4))))
	await physics_frame
	town.pick_up_device(town.parts["device_90/shell"])
	town.drop_at(table.global_position + Vector3.UP * 0.601, Worktable.ID)
	await physics_frame
	await shot.call("roll_with_table", Vector3(-8.4, 1.4, 1.4), Vector3(-3.6, -0.2, 4.8))
	await shot.call("roll_with_table_front", Vector3(-9.2, 0.6, 4.6), Vector3(-3, 0, 4.6))
	# The smelter indoors.
	line.scrap = 40
	game.state.inventory_changed.emit()
	await shot.call("smelter_idle", Vector3(0.7, 1.6, 4.3), Vector3(-2.4, 1.0, 6.0))
	await shot.call("smelter_front", Vector3(0.6, 1.55, 6.0), Vector3(-2.5, 1.15, 6.0))
	line.scrap = 140
	game.state.inventory_changed.emit()
	await aim.call("smelter_button", Vector3(-1.0, 0.01, 5.55), smelter.slots[0].button.global_position)
	town.press_furnace()
	await create_timer(1.8).timeout
	await shot.call("smelter_melting", Vector3(0.7, 1.6, 4.3), Vector3(-2.4, 1.0, 6.0))
	line.advance(60)
	await aim.call("smelter_tray", Vector3(-0.95, 0.01, 5.6), smelter.to_global(Vector3(0.47, 0.76, 0.72)))
	await shot.call("aisle_from_ramp", Vector3(0.0, 1.6, -0.6), Vector3(-0.5, 1.2, 8))
	await shot.call("aisle_to_radio", Vector3(0.9, 1.6, 2.6), Vector3(-2.3, 1.2, 4.6))
	await shot.call("ramp_freed_ground", Vector3(2.2, 0.9, -10.0), Vector3(1.4, -0.7, -3.0))
	await shot.call("ramp_freed_side", Vector3(8.5, 1.2, -7.5), Vector3(1.0, -0.6, -2.0))
	await shot.call("roll_from_above", Vector3(-9, 7, 1), Vector3(-3.5, -0.6, 5.8))
	game.free()
	await process_frame
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	game = preload("res://tools/sol_base_preview.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	root.add_child(game)
	game.player.set_physics_process(false)
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.fov = 60.0
	camera.make_current()
	crawler = game.town.crawler
	for row: Array in [["yard_outside_panel", Vector3(-9.5, 1.4, 9.0), Vector3(-3, 0.4, 5.6)],
			["yard_smelter", Vector3(0.7, 1.6, 4.0), Vector3(-2.4, 1.0, 6.0)],
			["yard_aisle", Vector3(0.0, 1.6, -1.6), Vector3(-0.4, 1.2, 8)]]:
		camera.look_at_from_position(crawler.to_global(row[1]), crawler.to_global(row[2]))
		await _yard_shot(game, row[0])
	DirAccess.remove_absolute(path + ".sol")
	game.free()
	await process_frame

# The smelter at each workshop size and the tank beside it, from the aisle and from where the
# player stands to use them, then the tank's levels and the refusal at the rollers.
func _smelter() -> void:
	var sizes := ScrapLine.SETTINGS.sizes
	# One size a run, as "-- --smelter-only --slots=2": three whole games in one run run out of GPU buffers.
	var wanted := "--slots=1"
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--slots="):
			wanted = option
	for size: Resource in sizes:
		if "--slots=%d" % size.get("slots") != wanted:
			continue
		var layout := Fixture.PlotLayout.new()
		layout.floor_devices["device_90"] = {"key": "microwave", "x": 20, "z": -800, "turn": 0}
		var game := _open(layout, GameState.booth_tools(), size)
		await physics_frame
		await physics_frame
		var town: ScrapTown = game.town
		var pilot: FirstPersonController = game.player
		var line: ScrapLine = game.state.line
		pilot.set_physics_process(false)
		game.state.set_physics_process(false)
		var crawler: Node3D = town.crawler
		var smelter: Smelter = crawler.get_node("Smelter")
		var camera := Camera3D.new()
		game.add_child(camera)
		camera.fov = 60.0
		var shot := func(label: String, from: Vector3, to: Vector3) -> void:
			game.hud.hide()
			camera.make_current()
			camera.look_at_from_position(crawler.to_global(from), crawler.to_global(to))
			await _yard_shot(game, "slots_%d_%s" % [size.get("slots"), label])
		# The player's own eyes, at their height, with the card.
		var aim := func(label: String, stand: Vector3, at: Vector3) -> void:
			pilot.global_position = smelter.to_global(stand)
			await physics_frame
			await physics_frame
			_aim(pilot, at)
			game.hud.show()
			game.hud.timer = 0
			pilot.eyes.make_current()
			await _yard_shot(game, "slots_%d_%s" % [size.get("slots"), label])
		var front := Vector3(1.0, 1.6, 5.4)
		var middle := Vector3(-2.5, 1.25, 5.4)
		line.scrap = 240
		game.state.inventory_changed.emit()
		await shot.call("idle", front, middle)
		await shot.call("angle", Vector3(0.0, 1.6, 2.4), Vector3(-2.5, 1.1, 5.6))
		var count: int = size.slots
		var last: int = count - 1
		var button: Node3D = smelter.slots[last].button
		var tray := smelter.slots[last].to_global(Vector3(0, 0.22, 0.72))
		await aim.call("button", Vector3(smelter.to_local(button.global_position).x, 0, 1.7), button.global_position)
		line.scrap = 100 * count + 240
		# Some ingots ready, some still melting at different points.
		for i in count:
			line.press_furnace(i)
			line.advance(14 if count > 1 else 25)
		await create_timer(0.6).timeout
		await shot.call("melting", front, middle)
		if count > 1:
			line.advance(60.0 - 14 * (count - 1) - 14 + 1)
		else:
			line.advance(40)
		await create_timer(0.6).timeout
		await shot.call("mixed", front, middle)
		await shot.call("close", Vector3(-0.6, 1.6, 5.8), Vector3(-2.5, 1.3, 5.9))
		line.advance(60)
		await create_timer(0.6).timeout
		await aim.call("tray", Vector3(smelter.slots[last].position.x, 0, 1.7), tray)
		if count == 1:
			for level: int in [0, 240, 500]:
				line.scrap = level
				game.state.inventory_changed.emit()
				await shot.call("tank_%d" % level, Vector3(-0.7, 1.6, 4.55), Vector3(-2.5, 1.35, 4.55))
			# A load that does not fit, held at the end of the rollers.
			line.scrap = 499
			game.state.inventory_changed.emit()
			var scrapper: Scrapper = town.scrapper
			scrapper.snap(true)
			var part: ScrapComponent = town.parts["device_90/top"] if town.parts.has("device_90/top") else null
			for id: String in line.catalog:
				if id.begins_with("device_90/") and ScrapLine.scrap_for(line.catalog[id]) > 5 and line.blocker(id).is_empty():
					part = town.parts[id]
					break
			for i in part.bolts.size():
				town.turn(part, i, 10.0)
			town.pick_up(part)
			pilot.global_position = scrapper.to_global(Vector3(3.5, 0, 0))
			pilot.global_position.y = crawler.global_position.y - 1.06
			await physics_frame
			await physics_frame
			_aim(pilot, scrapper.to_global(Vector3(1.6, 0, 0)))
			game.hud.show()
			pilot.eyes.make_current()
			town.use_machine("Recycler")
			await _yard_shot(game, "slots_refusal")
		game.free()
		await process_frame

# Eleven ingots, then a full rack, seen from the aisle.
func _iron_stock(game: Node) -> void:
	var pilot: FirstPersonController = game.player
	var line: ScrapLine = game.state.line
	var rack: WorkshopRack = game.town.iron_rack
	game.hud.timer = 0
	line.held_iron = 0
	for count: int in [11, ScrapLine.SETTINGS.iron_capacity]:
		line.racked_iron = count
		game.state.refined.metal = count
		game.state.inventory_changed.emit()
		pilot.global_position = rack.to_global(Vector3(0.35, 0.02, 2.0))
		_aim(pilot, rack.to_global(Vector3(0, 0.75, 0)))
		await create_timer(0.3).timeout
		await capture("iron_rack_%d" % count)

func _shredder_wall() -> bool:
	var game := _open(Fixture.PlotLayout.new())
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
	town.scrapper.snap(true)
	if not town.pick_up(sheet) or not town.use_machine("Recycler"):
		push_error("Cannot feed the wall sheet for the shredder render")
		game.free()
		return false
	var mill := town.scrapper
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 56
	camera.make_current()
	camera.look_at_from_position(mill.to_global(Vector3(4.6, 1.8, -3.2)),
		mill.to_global(Vector3(0.7, -0.3, -0.65)))
	await capture("shredder_wall_staged")
	town.line.advance(0.60 / town.line.shred_rate)
	await capture("shredder_wall_feeding")
	camera.look_at_from_position(town.crawler.to_global(Vector3(0.0, 1.57, -1.8)),
		mill.to_global(Vector3(1.0, -0.1, 0.0)))
	await capture("shredder_wall_from_ramp")
	game.free()
	await process_frame
	return true

func _unfasten(town: ScrapTown, id: String) -> void:
	var part: ScrapComponent = town.parts[id]
	for i in part.bolts.size():
		if not town.turn(part, i, 2.0):
			push_error("Cannot release " + id)
			quit(1)
			return
	await create_timer(0.55).timeout

# Keep the inspected face at the same angle and size as its world pose changes.
func _fridge_rust_motion() -> bool:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "fridge", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "fridge", "x": -14, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var player: FirstPersonController = game.player
	player.set_physics_process(false)
	player.tool.set_physics_process(false)
	var town: ScrapTown = game.town
	var front: ScrapComponent = town.parts["device_1/door"]
	var side: ScrapComponent = town.parts["device_1/right"]
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 46.0
	camera.make_current()
	root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	var shot := func(label: String) -> void:
		camera.look_at_from_position(front.to_global(Vector3(0.95, 0.38, 2.8)), front.to_global(Vector3(0, 0.32, 0)))
		await capture("fridge_rust_" + label)
		# The top of the right panel, including the front hinge and lid seam.
		camera.look_at_from_position(side.to_global(Vector3(0.03, 1.10, 1.25)), side.to_global(Vector3(-0.08, 0.72, 0.025)))
		await capture("fridge_rust_" + label + "_hinge")
	await shot.call("standing")
	player.global_position = front.to_global(Vector3(0, 0, 1.6))
	player.global_position.y = 0.01
	_aim(player, front.global_position)
	if not town.pick_up_device(front):
		push_error("Cannot carry the refrigerator for the rust motion preview")
		game.free()
		return false
	# Keep this tall load above the ground in the comparison, with a level grip.
	player.eyes.rotation.x = 0.0
	player.global_position.y = town.device.bounds.size.y - player.eyes.position.y + 0.30
	town.device.align_hand(town)
	await shot.call("lifted")
	player.global_position += Vector3(3.0, 0, 3.0)
	player.rotation.y += 0.8
	town.device.align_hand(town)
	await shot.call("moved")
	town.device.rotate_quarter(town)
	await shot.call("turned")
	game.free()
	return true

func _appliances() -> void:
	var game := _open(Fixture.appliances())
	await physics_frame
	await physics_frame
	var player: FirstPersonController = game.player
	var town: ScrapTown = game.town
	var front: ScrapComponent = town.parts["device_3/door"]
	var pose := Transform3D(front.basis, front.data.origin)
	player.global_position = pose * Vector3(1.13, 0.01, 2.45)
	_aim(player, pose * Vector3(0, 0.94, 0))
	await capture("fridge")
	await _unfasten(town, "device_3/door")
	game.hud.timer = 0
	await capture("fridge_shelves")
	player.global_position = pose * Vector3(-0.49, 0.01, -2.54)
	_aim(player, pose * Vector3(0, 0.97, -0.36))
	await capture("fridge_rear")
	await _unfasten(town, "device_3/rear")
	game.hud.timer = 0
	await capture("fridge_open")
	front = town.parts["device_1/door"]
	pose = Transform3D(front.basis, front.data.origin)
	player.global_position = pose * Vector3(0.5, 0.01, 1.35)
	_aim(player, pose * Vector3(0, 0.26, 0.12))
	await capture("microwave")
	player.global_position = pose * Vector3(-0.22, 0.01, 0.93)
	_aim(player, pose * Vector3(0, 0.5, 0))
	await capture("microwave_top")
	await _unfasten(town, "device_1/top")
	game.hud.timer = 0
	_aim(player, pose * Vector3(0, 0.425, 0))
	await capture("microwave_open")
	game.free()
	await process_frame

# The key bar: the tools, each kind of load, what stacks above it, and the Sol yard. Run it at each size.
func _key_bar() -> void:
	var none: Array[String] = []
	var game := _open(Fixture.appliances(), none)
	await physics_frame
	await physics_frame
	var player: FirstPersonController = game.player
	var tool: SalvageTool = player.tool
	var town: ScrapTown = game.town
	var line: ScrapLine = game.state.line
	var crawler: Node3D = town.crawler
	player.set_physics_process(false)
	tool.set_physics_process(false)
	var shot := func(label: String, stand: Vector3, aim: Vector3) -> void:
		player.global_position = stand
		await physics_frame
		await physics_frame
		_aim(player, aim)
		game.hud.focus(tool.target)
		for i in 4:
			await process_frame
		await capture("bar_%s_%d" % [label, DisplayServer.window_get_size().y])
	var strip := func(id: String) -> void:
		for i in town.parts[id].bolts.size():
			town.turn(town.parts[id], i, 10.0)
		town.pick_up(town.parts[id])
	var yard := Vector3(0, 0.02, -66)
	# Set the load down on the ground ahead, out of the pictures to come.
	var spots := [0]
	var put := func() -> void:
		spots[0] += 1
		var x: float = -9.0 + 3.0 * spots[0]
		player.global_position = Vector3(x, 0.02, -62)
		_aim(player, Vector3(x, 0, -59))
		if not tool.drop():
			push_error("Could not set the load down")
	var door: Vector3 = town.parts[WASHER + "/door"].global_position
	await shot.call("hand_tools", door + Vector3(0, -door.y + 0.02, 2.6), door)
	game.state.purchased.assign(GameState.booth_tools())
	tool.apply_upgrades(game.state)
	tool.mechanic.toggle()
	await shot.call("bought_tools", door + Vector3(0, -door.y + 0.02, 2.6), door)
	tool.mechanic.toggle()
	town.pick_up_device(town.parts[WASHER + "/door"])
	tool.mechanic.toggle()
	await shot.call("washer", yard, Vector3(0, 0, -63))
	tool.mechanic.toggle()
	put.call()
	strip.call(WASHER + "/top")
	put.call()
	strip.call(WASHER + "/console")
	put.call()
	strip.call(WASHER + "/board")
	await shot.call("part", yard, Vector3(0, 0, -63))
	var inside := func(z: float) -> Vector3: return crawler.to_global(Vector3(0, 0.02, z))
	game.hud.notify("Contract complete   /   27 iron melted, 7 above", 60.0)
	var rack: Node3D = town.component_rack
	await shot.call("card_hint_message", inside.call(rack.position.z - 0.85), rack.to_global(Vector3(0.2, 1.3, 0.4)))
	var smelter: Node3D = crawler.get_node("Smelter")
	game.hud.notify("")
	await shot.call("smelter_board", Fixture.machine_approach(smelter), Fixture.machine_target(smelter))
	put.call()
	game.state.refined.metal = 1
	line.held_iron = 1
	game.state.inventory_changed.emit()
	await shot.call("ingot", inside.call(3.0), crawler.to_global(Vector3(0, 0.6, 8)))
	var iron: Node3D = town.iron_rack
	await shot.call("ingot_rack", iron.to_global(Vector3(0.2, 0.02, 1.7)), iron.to_global(Vector3(0, 0.9, 0)))
	line.held_iron = 0
	game.state.refined.metal = 0
	game.state.inventory_changed.emit()
	town.ladder.take()
	await shot.call("ladder", yard, Vector3(0, 0, -63))
	town.ladder.go_home()
	town.worktable.take()
	await shot.call("worktable", yard, Vector3(0, 0, -63))
	town.worktable.go_home()
	tool._equip()
	game.hud.notify("Contract complete   /   27 iron melted, 7 above", 60.0)
	await shot.call("radio_message", crawler.to_global(Vector3(0.8, 0.02, crawler.radio_spot().z)), game.radio.global_position)
	game.hud.notify("")
	var scrapper: Scrapper = town.scrapper
	scrapper.set_physics_process(false)
	scrapper.press()
	scrapper.progress = 0.5
	scrapper._pose()
	scrapper.waiting = "Step out of the way first"
	await shot.call("rollers_waiting", crawler.to_global(Vector3(-4.3, -1.07, 4.56)), scrapper.button.global_position)
	game.free()
	await process_frame
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	game = preload("res://tools/sol_base_preview.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	root.add_child(game)
	game.player.set_physics_process(false)
	for i in 8:
		await process_frame
	await capture("bar_sol_yard_%d" % DisplayServer.window_get_size().y)
	game.hud.notify("Contract complete   /   27 iron melted, 7 above", 60.0)
	var booth: Node3D = game.booth
	game.player.global_position = booth.to_global(Vector3(0, 0.02, 2.6))
	await physics_frame
	await physics_frame
	_aim(game.player, booth.global_position + Vector3.UP * 1.5)
	game.hud.focus(game.player.tool.target)
	for i in 4:
		await process_frame
	await capture("bar_sol_booth_%d" % DisplayServer.window_get_size().y)
	DirAccess.remove_absolute(path + ".sol")
	game.free()
	await process_frame

func run() -> void:
	var options := OS.get_cmdline_user_args()
	if "--bar-only" in options:
		await _key_bar()
		quit()
		return
	if "--mini-oven-clearance-only" in options:
		await _mini_oven_clearance()
		quit()
		return
	if "--truck-only" in options or "--sol-workshop-only" in options:
		await preload("res://tests/render_truck.gd").new().run(self)
		quit()
		return
	if "--car-only" in options:
		await preload("res://tests/render_car.gd").new().run(self)
		quit()
		return
	if "--tools-only" in options:
		await _tools()
		quit()
		return
	if "--sol-yard-only" in options:
		await _sol_yard()
		quit()
		return
	if "--contract-only" in options:
		await _contract()
		quit()
		return
	if "--recycler-only" in options:
		await _factory()
		quit()
		return
	if "--burner-only" in options:
		await _burner_rim()
		quit()
		return
	if "--smelter-only" in options:
		await _smelter()
		quit()
		return
	if "--shredder-only" in options:
		quit(0 if await _shredder_wall() else 1)
		return
	if "--board-mounts-only" in options:
		await _board_mounts()
		quit()
		return
	if "--components-only" in options:
		await _components()
		return
	if "--sol-only" in options:
		await _sol_appliances()
		quit()
		return
	if "--fridge-rust-only" in options:
		quit(0 if await _fridge_rust_motion() else 1)
		return
	if "--grill-only" in options:
		await _grill()
		quit()
		return
	if "--porch-bench-only" in options:
		await _porch_bench()
		quit()
		return
	if "--toy-box-only" in options:
		await _toy_box()
		quit()
		return
	if "--plot-only" in options:
		await _plot()
		quit()
		return
	if "--house-only" in options:
		await _house()
		quit()
		return
	if "--mechanic-only" in options:
		await _mechanic_view()
		quit()
		return
	if "--climb-only" in options:
		await _climb()
		quit()
		return
	if "--ladder-only" in options:
		await _ladder()
		quit()
		return
	if "--porch-only" in options:
		await _porch()
		quit()
		return
	if "--street-only" in options:
		await _street()
		quit()
		return
	if "--worktable-only" in options:
		await _worktable()
		quit()
		return
	if "--garden-chair-only" in options:
		await _garden_chair()
		quit()
		return
	if "--stacking-only" in options:
		await _stacking()
		quit()
		return
	if "--chest-freezer-only" in options:
		await _chest_freezer()
	if "--air-conditioner-only" in options:
		await _air_conditioner()
		quit()
		return
	if "--water-heater-only" in options:
		await _water_heater()
		quit()
		return
	if "--tv-cabinet-only" in options:
		await _tv_cabinet()
	if "--boiler-only" in options:
		await _boiler()
		quit()
		return
	if "--washing-line-only" in options:
		await _washing_line()
		quit()
		return
	if "--television-only" in options:
		await _television()
		quit()
		return
	if "--dressing-only" in options:
		await _dressing()
		quit()
		return
	if "--bookshelf-only" in options:
		await _storage(true)
		quit()
		return
	if "--garden-table-only" in options:
		await _garden_table()
		quit()
		return
	if "--furniture-only" in options:
		await _furniture()
		await _chair_and_bed()
		await _sofa_and_low_table()
		await _bathroom()
		await _storage()
		await _bedroom()
		await _ready_room()
		await _ready_room("bathroom")
		await _desk_and_bedside()
		quit()
		return
	if "--appliances-only" in options:
		await _appliances()
		quit()
		return
	await _washer()
	if "--washer-only" not in options:
		await _plot()
		await _furniture()
		await _appliances()
		await _factory()
	quit()

# Two garden chairs beside a dining chair, then one as a bare frame.
func _garden_chair() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "garden_chair", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "garden_chair", "x": 9, "z": -700, "turn": 3}
	layout.floor_devices["device_3"] = {"key": "chair", "x": -10, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	pilot.global_position = Vector3(0, 0.01, -68.6)
	_aim(pilot, Vector3(0, 0.4, -70.1))
	await capture("garden_chair_hand")
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var chair := Vector3(0, 0.4, -70)
	var views := {"front": Vector3(1.1, 0.9, 1.6), "side": Vector3(-1.9, 0.15, 0.001), "back": Vector3(-1.1, 0.8, -1.5)}
	camera.look_at_from_position(chair + Vector3(0.6, 1.4, 3.0), chair)
	await capture("garden_chair_row")
	# The others step aside for the close views.
	for id: String in town.parts:
		if id.begins_with("device_2/") or id.begins_with("device_3/"):
			town.parts[id].hide()
	for view: String in views:
		camera.look_at_from_position(chair + views[view], chair)
		await capture("garden_chair_" + view)
	town.pick_up(town.parts["device_1/garden_cloth"])
	town.drop_at(Vector3(-9, 0, -55))
	await physics_frame
	for view: String in views:
		camera.look_at_from_position(chair + views[view], chair)
		await capture("garden_chair_bare_" + view)
	game.hud.show()
	game._edit_layout()
	game.editor._select("garden_chair")
	await capture("garden_chair_menu")
	game.free()
	await process_frame

# The empty Family house: in the editor, from outside and from inside.
func _house() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(8, 7), "turn": 2, "size": layout.recipes.family_house.size})
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game._edit_layout()
	game.editor._select("family_house")
	await capture("house_editor")
	game._cancel_edit()
	game.hud.hide()
	var at: Transform3D = game.plot.pose(0)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 60.0
	camera.make_current()
	for shot: Array in [["front", Vector3(-5, 2.2, 13), Vector3(0, 1.4, 0)],
			["corner", Vector3(12, 8, -12), Vector3(0, 1, 0)],
			["outline", Vector3(-15, 1.7, 17), Vector3(0, 2.6, 0)],
			["side", Vector3(19, 1.7, 3), Vector3(5, 3, 0)],
			["eave", Vector3(7.4, 1.25, 8.4), Vector3(8.6, 3.2, 6.4)],
			["rake", Vector3(11, 1.6, 7.5), Vector3(9.3, 3.4, 5.6)],
			["living", Vector3(-0.7, 1.6, 2.4), Vector3(-5, 1.2, -2)],
			["other_half", Vector3(0.6, 1.6, 2.4), Vector3(5, 1.2, -2)],
			["along", Vector3(5.4, 1.6, 0.6), Vector3(-6, 1.3, 0)]]:
		camera.look_at_from_position(at * shot[1], at * shot[2])
		await capture("house_" + shot[0])
	var left_sheet: ScrapComponent = game.town.parts["plot_000_gable_sheet_front_2_1"]
	var right_sheet: ScrapComponent = game.town.parts["plot_000_gable_sheet_front_3_1"]
	var screws := left_sheet.bolts[1].global_position.lerp(right_sheet.bolts[0].global_position, 0.5)
	camera.look_at_from_position(screws + left_sheet.global_basis * Vector3(0.25, -0.65, 0.9), screws)
	await capture("roof_screws_from_above")
	# The clock and calendar on the kitchen's left wall.
	for shot: Array in [["kitchen_wall", Vector3(6.6, 1.6, -1.4), Vector3(3, 1.5, -1.4)],
			["kitchen_clock", Vector3(4.2, 1.7, -4.3), Vector3(3, 1.95, -4.3)],
			["kitchen_calendar", Vector3(3.9, 1.55, -0.5), Vector3(3, 1.48, -0.5)]]:
		camera.look_at_from_position(at * shot[1], at * shot[2])
		await capture("house_" + shot[0])
	await _siding(game, camera, at)
	await _roof_apart(game, camera, at)
	game.free()
	await process_frame
	await _insulation()

# The wooden siding: whole, then with the front left half off, then bare steel there.
func _siding(game: Node, camera: Camera3D, at: Transform3D) -> void:
	var town: ScrapTown = game.town
	var shoot := func(shots: Array) -> void:
		for shot: Array in shots:
			camera.look_at_from_position(at * shot[1], at * shot[2])
			await capture("siding_" + shot[0])
	await shoot.call([["street", Vector3(5, 1.7, 13), Vector3(-1, 1.6, 6)],
			["corner", Vector3(-11.6, 1.7, 8.4), Vector3(-9, 1.5, 6)],
			["window", Vector3(-4.6, 1.6, 8.2), Vector3(-5.6, 1.6, 6)],
			["door", Vector3(1.2, 1.7, 10), Vector3(0, 1.5, 6)],
			["screw", Vector3(-6.6, 1.5, 7.2), Vector3(-6.5, 1.0, 6.2)]])
	var away := 0
	for id: String in game.state.line.catalog:
		var spec: Dictionary = game.state.line.catalog[id]
		if spec.kind == "siding" and (at.affine_inverse() * spec.center).x < -4 and (at.affine_inverse() * spec.center).z > 6:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			if not town.pick_up(part) or not town.drop_at(at * Vector3(-14, 0.1, 9 + away * 4)):
				push_error("The siding did not come off: " + id)
			away += 1
	await physics_frame
	await shoot.call([["half_off", Vector3(-3, 1.7, 13), Vector3(-5, 1.5, 6)],
			["steel", Vector3(-6.6, 1.7, 9), Vector3(-6.4, 1.5, 6)],
			["edge", Vector3(-5.6, 1.7, 7.6), Vector3(-3.6, 1.5, 6.2)],
			["load", Vector3(-11, 2, 12), Vector3(-14, 0, 10)]])

# Inside, along a wall with pipes: a panel off, then a batt out as well.
func _insulation() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(8, 7), "turn": 2, "size": layout.recipes.family_house.size})
	# A washer with its back to the rear wall, so that pipes run along it.
	var house: Transform3D = layout.pose(0)
	var box := Fixture.Devices.bounds("washer")
	var turn := roundi(Vector3.FORWARD.signed_angle_to(house.basis * Vector3.FORWARD, Vector3.UP) / (PI / 2))
	var back := house * Vector3(3.5, 0, -5.75)
	var middle := back - Basis(Vector3.UP, turn * PI / 2) * Vector3(box.get_center().x, 0, box.position.z)
	layout.floor_devices["device_1"] = {"key": "washer", "x": roundi(middle.x / layout.SNAP),
			"z": roundi(middle.z / layout.SNAP), "turn": posmod(turn, 4)}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 60.0
	camera.make_current()
	var line: ScrapLine = game.state.line
	var town: ScrapTown = game.town
	var piped: Array = game.pipes.get_children().map(
			func(group: Node) -> String: return String(group.name))
	var walls: Array = line.catalog.keys().filter(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return spec.kind == "lining" and piped.any(func(wall: String) -> bool:
			return wall in line.catalog and id in line.catalog[wall].requires))
	print("Lining panels with pipes: ", walls)
	var taken := [0]
	var take := func(id: String, again: Callable) -> void:
		if line.detached(id) and id not in line.ready:
			return
		for required: String in line.catalog[id].requires:
			again.call(required, again)
		var part: ScrapComponent = town.parts[id]
		for i in part.bolts.size():
			town.turn(part, i, 10)
		taken[0] += 1
		if not town.pick_up(part) or not town.drop_at(Vector3(-20 + taken[0] % 15 * 2.2, 0.4, -58 - taken[0] / 15 * 4)):
			push_error("Did not come off: " + id)
	var view := func(id: String, label: String, away: float, side: float) -> void:
		var part: ScrapComponent = town.parts[id]
		var aim := Vector3(part.data.center.x, house.origin.y + 1.1, part.data.center.z)
		camera.look_at_from_position(aim + part.data.approach * away
				+ part.data.basis.x * side + Vector3.UP * 0.5, aim)
		await capture("insulation_" + label)
	for i in mini(walls.size(), 3):
		var id: String = walls[i]
		await view.call(id, "%d_lined" % i, 2.4, 0.8)
		take.call(id, take)
		await physics_frame
		await view.call(id, "%d_lining_off" % i, 2.4, 0.8)
		await view.call(id, "%d_close" % i, 1.2, 0.3)
		if i == 0:
			await view.call(id, "wool", 0.65, 0.25)
			# Without the washer, to see the pipes against the flattened wool.
			var washer: Array = town.parts.values().filter(
					func(part: ScrapComponent) -> bool: return part.data.get("object_id", "") == "device_1")
			for part: ScrapComponent in washer:
				part.hide()
			await view.call(id, "pipes", 1.3, 0.3)
			for part: ScrapComponent in washer:
				part.show()
	for i in mini(walls.size(), 3):
		var batt: String = line.catalog.keys().filter(func(id: String) -> bool:
			return line.catalog[id].get("behind", "") == walls[i])[0]
		take.call(batt, take)
		await physics_frame
		await view.call(walls[i], "%d_batt_out" % i, 2.4, 0.8)
		if i == 0:
			var lying: Vector3 = town.parts[batt].global_position
			camera.look_at_from_position(lying + Vector3(1.6, 1.6, 2.2), lying)
			await capture("insulation_lying")
	# A window: from inside, and through it from the yard with the siding off.
	var window: String = line.catalog.keys().filter(func(id: String) -> bool:
		return line.catalog[id].kind == "lining" and line.catalog[id].has("opening") and id not in walls)[0]
	await view.call(window, "window_lined", 2.4, 0.3)
	take.call(window, take)
	await physics_frame
	await view.call(window, "window_off", 2.4, 0.3)
	await view.call(window, "window_outside", -2.6, 0.5)
	game.free()
	await process_frame

# The roof on its way down: the lower sheets of one side, then all the iron, then the timber.
func _roof_apart(game: Node, camera: Camera3D, at: Transform3D) -> void:
	var town: ScrapTown = game.town
	var gone := 0
	var lower := []
	var rest := []
	var timber := []
	for bay in 6:
		lower.append("sheet_front_%d_0" % bay)
	for row in 3:
		for side: String in ["front", "rear"]:
			for bay in 6:
				if row or side == "rear":
					rest.append("sheet_%s_%d_%d" % [side, bay, row])
	for joint in range(1, 6):
		timber.append("truss_%d" % joint)
	timber.append_array(["end_left", "end_right"])
	for step: Array in [["half", lower], ["frame", rest], ["bare", timber]]:
		for name: String in step[1]:
			var part: ScrapComponent = town.parts["plot_000_gable_" + name]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(at * Vector3(-12 + gone % 8 * 3.4, 0.2, 9 + gone / 8 * 1.4))
			gone += 1
		await physics_frame
		for shot: Array in [["", Vector3(-13, 5, 14), Vector3(0, 2.6, 0)], ["_top", Vector3(-7.6, 4.9, 5.4), Vector3(-4, 4.2, 2)],
				["_load", Vector3(-12, 1.7, 13), Vector3(-10, 0.2, 9.6)]]:
			camera.look_at_from_position(at * shot[1], at * shot[2])
			await capture("roof_%s%s" % [step[0], shot[0]])

# The platform and the porch of the street's house: from the road, close by, with the door open and coming apart.
# The folding ladder as the player sees it: at the workshop, set down, climbed and refused.
# The Family house's roof space with the sheets above the lower ones gone: before, half way over, out,
# and the pause menu.
func _climb() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(8, 7), "turn": 2, "size": layout.recipes.family_house.size})
	var game := _open(layout)
	await physics_frame
	await physics_frame
	var at: Transform3D = game.plot.pose(0)
	var player: FirstPersonController = game.player
	var line: ScrapLine = game.state.line
	player.set_physics_process(false)
	var gone := func(id: String) -> void:
		for i in game.town.parts[id].bolts.size():
			game.town.turn(game.town.parts[id], i, 10)
		game.town.pick_up(game.town.parts[id])
		game.town.drop_at(Vector3(-30 + line.dropped.size() % 8 * 1.6, 0.3, -60 - line.dropped.size() / 8 * 1.6))
	for kind: String in ["_ridge_", "_2", "_1"]:
		for id: String in line.catalog:
			if "_gable_" in id and (kind in id if kind == "_ridge_" else "_sheet_" in id and id.ends_with(kind)):
				gone.call(id)
	var go := func(frames: int, direction: Vector3) -> void:
		for i in frames:
			await physics_frame
			player.step(direction, player.walk_speed, 1.0 / 60.0)
	var sheet: ScrapComponent = game.town.parts["plot_000_gable_sheet_rear_2_0"]
	var uphill := sheet.shape.global_basis.y.normalized()
	var out := -(uphill.slide(Vector3.UP).normalized())
	var feet: Vector3 = sheet.shape.global_position + uphill * 1.45 - out * 1.2
	feet.y = at.origin.y + 3.1
	player.global_position = feet
	player.rotation.y = atan2(-out.x, -out.z)
	await go.call(20, Vector3.ZERO)
	await go.call(60, Vector3.FORWARD)
	player.eyes.rotation.x = -0.45
	await capture("climb_in_roof_space")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	player.handle_control(key)
	await go.call(20, Vector3.ZERO)
	await capture("climb_half_way")
	await go.call(70, Vector3.ZERO)
	await capture("climb_out")
	player.rotation.y += PI
	player.eyes.rotation.x = -0.5
	await capture("climb_looking_back")
	game.set_paused(true)
	await capture("climb_paused")
	paused = false
	game.queue_free()
	await process_frame

func _ladder() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(8, 7), "turn": 2, "size": layout.recipes.family_house.size})
	var game := _open(layout)
	await physics_frame
	await physics_frame
	var at: Transform3D = game.plot.pose(0) # The floor is at 0 and the yard 0.45 below it.
	var player: FirstPersonController = game.player
	var tool: SalvageTool = player.tool
	var town: ScrapTown = game.town
	var ladder: Ladder = town.ladder
	player.set_physics_process(false)
	var look := func(point: Vector3) -> void:
		for i in 3:
			_aim(player, point)
			await physics_frame
	# Carry the ladder to `from`, set it down looking at `aim` and get on.
	var climb := func(from: Vector3, aim: Vector3) -> bool:
		if ladder.in_use():
			ladder.dismount()
		if not ladder.carried:
			ladder.take()
		player.global_position = from
		await look.call(aim)
		if not tool.drop():
			return false
		player.global_position = ladder.stand_point(0.0)
		player.rotation.y = ladder.global_rotation.y
		player.step(Vector3.FORWARD, player.walk_speed, 1.0 / 60.0)
		return ladder.in_use()
	var reach := func(part: ScrapComponent, screw: int) -> bool:
		for i in 60:
			await look.call(part.bolts[screw].global_position)
			if tool.target == part and tool.bolt_index == screw and tool.too_far.is_empty():
				return true
			ladder.climb_move(Vector3.FORWARD, 1.0 / 15.0)
		return false
	var top := func(part: ScrapComponent) -> int:
		var best := 0
		for i in part.bolts.size():
			if part.bolts[i].global_position.y > part.bolts[best].global_position.y:
				best = i
		return best

	player.global_position = ladder.home.origin + ladder.home.basis.z * 2.4 + ladder.home.basis.x * 0.8 + Vector3.UP * 0.01
	await look.call(ladder.home.origin + Vector3.UP * 0.9)
	await capture("ladder_hooks")

	var panel: ScrapComponent = town.parts["plot_000_siding_rear_3"]
	var screw: int = top.call(panel)
	var point: Vector3 = panel.bolts[screw].global_position
	var ground := Vector3(point.x, at.origin.y - 0.44, point.z) - at.basis.z * 1.8
	player.global_position = ground
	await look.call(point)
	await capture("ladder_too_high")

	await climb.call(at * Vector3(-5, -0.44, -9.6), at * Vector3(-5, 0.6, -6))
	ladder.dismount()
	player.global_position = at * Vector3(-8.2, -0.44, -10.2)
	await look.call(at * Vector3(-5, 1.2, -6.4))
	await capture("ladder_leaning")
	await climb.call(at * Vector3(-5, -0.44, -9.6), at * Vector3(-5, 0.6, -6))
	print("rung ", await reach.call(panel, screw))
	await capture("ladder_rung_screw")

	var porch: ScrapComponent = town.parts["plot_000_porch_roof_0"]
	var found := false
	for from: Vector3 in [Vector3(-2.2, 0.01, 7.0), Vector3(-1.0, 0.01, 7.0), Vector3(-5.0, -0.44, 7.5),
			Vector3(-2.0, -0.44, 10.0), Vector3(1.0, 0.01, 7.0), Vector3(2.0, -0.44, 10.0), Vector3(-5.5, -0.44, 9.0)]:
		for i in porch.bolts.size():
			if await climb.call(at * from, porch.bolts[i].global_position * Vector3(1, 0, 1) + Vector3.UP * (at.origin.y + from.y + 0.6)):
				found = await reach.call(porch, i)
			if found:
				break
		if found:
			break
	print("porch ", found)
	if ladder.in_use():
		await capture("ladder_porch_rung")
		ladder.dismount()
	player.global_position = at * Vector3(-7.0, -0.44, 11.0)
	await look.call(at * Vector3(-1.5, 1.4, 7.5))
	await capture("ladder_porch_side")

	for i in 2:
		var sheet: ScrapComponent = town.parts["plot_000_gable_sheet_rear_%d_0" % i]
		for n in 2:
			town.turn(sheet, n, 10)
		town.pick_up(sheet)
		town.drop_at(Vector3(-24 + i * 4, 0.3, -56))
	await physics_frame
	await physics_frame
	await climb.call(at * Vector3(-5, -0.44, -9), at * Vector3(-5, 0.6, -6))
	ladder.climb_move(Vector3.FORWARD, 10.0 if ladder.top_climb() < 0.1 else (ladder.top_climb() - 0.1) / ladder.SPEED)
	await look.call(at * Vector3(-4.2, 3.0, -2))
	await capture("ladder_eave")

	await climb.call(at * Vector3(-1.0, 0.01, 1.0), at * Vector3(-1.0, 0.0, 3.0))
	ladder.dismount()
	player.global_position = at * Vector3(-3.2, 0.01, 0.4)
	await look.call(at * Vector3(-1.0, 0.8, 2.6))
	await capture("ladder_step_room")
	game.free()

func _porch() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.build_street()
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var at: Transform3D = game.plot.pose(0)
	var town: ScrapTown = game.town
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 60.0
	camera.make_current()
	# House space: the floor is at 0 and the yard 0.45 below it.
	var shots := {"road": [Vector3(-3.5, 1.2, 14.5), Vector3(1.5, 1.0, 6)], "front": [Vector3(1.2, 1.2, 12.5), Vector3(1.2, 1.0, 6)],
		"side": [Vector3(6.6, 1.0, 9.2), Vector3(1.6, 0.9, 7)], "steps": [Vector3(-2.6, 0.9, 10.4), Vector3(0.2, 0.3, 7.6)],
		"under": [Vector3(3.0, 1.6, 7.9), Vector3(0.2, 2.1, 6.4)], "corner": [Vector3(12.5, 2.5, 12), Vector3(3, 0.6, 3)],
		"inside": [Vector3(0.6, 1.6, 2.2), Vector3(0, 1.4, 6)], "seat": [Vector3(0.2, 1.6, 8.2), Vector3(3.4, 0.4, 6.4)],
		"wide": [Vector3(-9, 2.0, 19), Vector3(0, 1.0, 4)]}
	var show := func(names: Array, tag: String) -> void:
		for name: String in names:
			camera.look_at_from_position(at * shots[name][0], at * shots[name][1])
			await capture("porch_" + tag + name)
	await show.call(shots.keys(), "")
	var left: ScrapComponent = town.parts["plot_000_porch_roof_0"]
	var right: ScrapComponent = town.parts["plot_000_porch_roof_1"]
	var screws := left.bolts[1].global_position.lerp(right.bolts[0].global_position, 0.5)
	camera.look_at_from_position(screws - at.basis.z * 0.55 + Vector3.DOWN * 0.78, screws)
	await capture("porch_roof_screws")
	var door: ScrapComponent = town.parts["plot_000_door_front_8"]
	var issue := door.toggle_door()
	if issue:
		push_error(issue)
	for i in 40:
		await physics_frame
	await show.call(["front", "side", "steps"], "open_")
	door.toggle_door()
	for i in 40:
		await physics_frame
	var stages := {"roofless_": ["roof_0", "roof_1"], "half_": ["mailbox", "beam", "rail_front", "rail_right", "post_2"],
		"bare_": ["rail_left", "post_0", "post_1", "mat", "deck_0"]}
	var gone := 0
	for tag: String in stages:
		for key: String in stages[tag]:
			var part: ScrapComponent = town.parts["plot_000_porch_" + key]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			if not town.pick_up(part) or not town.drop_at(Vector3(20 + gone % 5 * 3, 0.4, -60 - gone / 5 * 3)):
				push_error("Cannot remove " + key)
			gone += 1
			# The boards look for what lies on them, so the load has to be gone for a physics step.
			await physics_frame
		await show.call(["front", "side"], tag)
	game.free()
	await process_frame

# The street a first visit finds: from the start point, in the editor, from above and along the road.
func _street() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.build_street()
	var game := _open(layout)
	await physics_frame
	await physics_frame
	await capture("street_start")
	game._edit_layout()
	await capture("street_editor")
	game._cancel_edit()
	game.hud.hide()
	var middle: Vector2 = game.plot.corner() + Vector2(game.plot.grid) * 1.5
	var road: float = game.plot.corner().y + 22.5
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 70.0
	camera.make_current()
	# Shots of the house and its yard move with it; X runs along the front, +Z towards the road.
	var house: Transform3D = game.plot.pose(0)
	var car := house * Vector3(13.5, 0, 7.5)
	car.y = 0
	var cars: Array = game.town.parts.values().filter(func(part: ScrapComponent) -> bool:
		return part.data.has("vehicle_part"))
	# Draw calls of the start view, along the road and near the car, with and without the car.
	for spot: Array in [["start", [], []], ["road", Vector3(-26, 1.7, road), Vector3(20, 1.4, road)],
			["near the car", car + Vector3(-3.5, 1.7, 5.5), car + Vector3.UP * 0.6]]:
		if spot[0] == "start":
			game.player.eyes.make_current()
		else:
			camera.look_at_from_position(spot[1], spot[2])
			camera.make_current()
		var counts: Array[int] = []
		for shown: bool in [true, false]:
			for part: ScrapComponent in cars:
				part.visible = shown
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			counts.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		for part: ScrapComponent in cars:
			part.visible = true
		print("Draw calls, %s view: %d with the car, %d without, car %d" % [spot[0], counts[0], counts[1], counts[0] - counts[1]])
	camera.make_current()
	for shot: Array in [["car_road", car + Vector3(-5.5, 1.7, 9.0), car + Vector3.UP * 0.7],
			["car_from_door", house * Vector3(1.5, 1.7, 6.9), car + Vector3.UP * 0.5],
			["car_above", car + Vector3(-5, 9, 7), car],
			["car_side", car + Vector3(-6.0, 1.2, 0.3), car + Vector3.UP * 0.7],
			["car_outer", car + Vector3(2.2, 1.6, 4.5), car + Vector3.UP * 0.5],
			["roof_seam", house * Vector3(9.0, 7.0, 13.0), house * Vector3(4.0, 3.8, 3.0)],
			["above", Vector3(middle.x, 46, middle.y + 30), Vector3(middle.x, 0, middle.y)],
			["road", Vector3(-26, 1.7, road), Vector3(20, 1.4, road)],
			["drive", Vector3(4, 1.7, road - 11), Vector3(4, 1.2, road + 6)],
			["fence", Vector3(17, 1.7, road - 6), Vector3(22, 0.4, road - 14)],
			["lot_above", Vector3(-15, 40, -66), Vector3(-15, 0, -87)],
			["back_door_inside", house * Vector3(-1.4, 1.7, -1.2), house * Vector3(1, 1, -6)],
			["front_door_inside", house * Vector3(-1.4, 1.7, 1.2), house * Vector3(0.6, 1, 6)],
			["back_door_yard", house * Vector3(5, 1.9, -11.5), house * Vector3(0, 1, -6.5)],
			["dirt_along", Vector3(30, 1.7, -58), Vector3(-5, 0.3, -74)],
			["dirt_feet", Vector3(16, 1.7, -62), Vector3(16, 0, -63.4)],
			["yard_above", house * Vector3(9, 15, 19), house * Vector3(2, 0, 2)],
			["front_road", house * Vector3(-3, 1.7, 14.5), house * Vector3(1, 1, 4)],
			["driveway", Vector3(-4.6, 1.7, road + 0.5), Vector3(-6, 0.4, road - 9)],
			["path", Vector3(-5.2, 1.7, road - 2.0), house * Vector3(0, 0.3, 7.5)],
			["front_yard", house * Vector3(-10.5, 2.6, 11), house * Vector3(0, 0, 7)],
			["beds", house * Vector3(9.5, 1.6, 9.5), house * Vector3(4, 0.2, 6)],
			["yard", house * Vector3(11.5, 1.7, -2.5), house * Vector3(5, 0.3, -8.5)],
			["house", house * Vector3(9.5, 4, 13.5), house * Vector3(-0.5, 1, 0.5)],
			["porch", house * Vector3(5, 1.7, 9.7), house * Vector3(1, 0.8, 6)],
			["back_yard", house * Vector3(10.8, 2.4, -9.6), house * Vector3(0, 0.4, -7.4)],
			["washing", house * Vector3(-8.5, 1.7, -9.8), house * Vector3(0, 0.7, -7.4)],
			["living", house * Vector3(0, 2.5, 5), house * Vector3(0, 0.5, -4.5)],
			["kitchen", house * Vector3(3.7, 2.5, 2.4), house * Vector3(6.5, 0.3, -4.5)],
			["units", house * Vector3(3.3, 1.9, -0.7), house * Vector3(7.5, 0.9, -4.7)],
			["sink", house * Vector3(4, 1.9, -3.1), house * Vector3(8.5, 0.9, -2.1)],
			["bathroom", house * Vector3(3.2, 2.7, 4.2), house * Vector3(8, 0.2, 4.7)],
			["bedroom", house * Vector3(-3.5, 2.6, -1.1), house * Vector3(-8.5, 0.3, -4)],
			["plan", house * Vector3(0, 22, 2.5), house * Vector3(0, 0, -0.1)]]:
		if shot[0] == "plan":
			# Lift the lid to see the whole floor.
			for id: String in game.town.parts:
				if game.state.line.catalog[id].kind in ["plate", "beam", "roof", "slope", "ridge", "truss", "gable_end"]:
					game.town.parts[id].hide()
		camera.look_at_from_position(shot[1], shot[2])
		await capture("street_" + shot[0])
	# A wheel bolt under the crosshair, as the player sees it.
	for id: String in game.town.parts:
		if game.state.line.catalog[id].kind in ["plate", "beam", "roof", "slope", "ridge", "truss", "gable_end"]:
			game.town.parts[id].show()
	game.hud.show()
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	pilot.eyes.make_current()
	var wheel: ScrapComponent
	for part: ScrapComponent in cars:
		if part.id.ends_with("/wheel_fr"):
			wheel = part
	var bolt: Vector3 = wheel.bolts[0].global_position
	pilot.global_position = Vector3(bolt.x - 0.55, 0.01, bolt.z + 0.3)
	await physics_frame
	await physics_frame
	# A little under the head, so the crosshair does not hide its glow.
	_aim(pilot, bolt + Vector3.DOWN * 0.035)
	if pilot.tool.target != wheel or pilot.tool.bolt_index != 0:
		push_error("The tool does not target the wheel bolt")
	await capture("street_car_bolt")
	game.free()
	await process_frame

# The Sol yard from the player's eyes and its corners, with its draw calls beside the street's.
# Each hand and electric tool in the hand, at rest and at work, then the booth's tools page.
func _tools() -> void:
	# Without any, so the hand tools are in the hand first.
	var none: Array[String] = []
	var game := _open(Fixture.appliances(), none)
	await physics_frame
	await physics_frame
	var player: FirstPersonController = game.player
	var tool: SalvageTool = player.tool
	player.set_physics_process(false)
	tool.set_physics_process(false)
	var town: ScrapTown = game.town
	for bought: bool in [false, true]:
		game.state.purchased.assign(GameState.booth_tools() if bought else none)
		tool.apply_upgrades(game.state)
		for shot: Array in [["screwdriver", WASHER + "/rear"], ["wrench", ""]]:
			var mode: String = shot[0]
			var part: ScrapComponent = town.parts.get(shot[1])
			var index := 0
			if not part:
				# A bolt ready to turn, from anywhere in the row.
				for id: String in town.line.catalog:
					if town.line.connection(id, 0) == "bolt" and town.line.blocker(id, 0).is_empty():
						part = town.parts[id]
						break
			var bolt := part.bolts[index]
			player.global_position = bolt.global_position + bolt.global_basis.z * 1.1
			player.global_position.y = 0.02
			await physics_frame
			await physics_frame
			tool.select_mode(mode)
			_aim(player, bolt.global_position + Vector3.UP * 0.12)
			var label := ("electric_" if bought else "hand_") + mode
			await capture("tools_" + label + "_idle")
			_aim(player, bolt.global_position)
			tool.trigger = true
			for i in 3:
				tool.scan(0.06)
			await capture("tools_" + label + "_working")
			tool.stop()
			for i in 6:
				tool.scan(0.06)
	tool.hide()
	game.free()
	await process_frame
	game = preload("res://tools/sol_base_preview.tscn").instantiate()
	game.interactive = false
	game.plot_path = "user://render-%d.json" % Time.get_ticks_usec()
	game.save_path = game.plot_path + ".sol"
	root.add_child(game)
	await physics_frame
	var screen: BoothScreen = game.booth_screen
	game.save.credits = 100
	game.use_station(game.booth)
	await _yard_shot(game, "booth_sale_with_tools")
	screen.see_tools.pressed.emit()
	await _yard_shot(game, "tools_page_short")
	game.save.credits = 650
	screen.refresh(game.save)
	await _yard_shot(game, "tools_page_afford")
	screen.tools_page.buttons.electric_screwdriver.pressed.emit()
	await _yard_shot(game, "tools_page_bought")
	DirAccess.remove_absolute(game.save_path)

func _sol_yard() -> void:
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	var street := Fixture.PlotLayout.new()
	street.build_street()
	var game := _open(street)
	await _yard_shot(game, "yard_street_start")
	game.free()
	await process_frame
	game = preload("res://tools/sol_base_preview.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	root.add_child(game)
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	game.hud.notify("Contract complete   /   27 iron melted, 7 above", 60.0)
	await _yard_shot(game, "yard_arrival")
	game.hud.notify("")
	var booth: Node3D = game.booth
	pilot.global_position = booth.to_global(Vector3(0, 0.02, 2.6))
	await physics_frame
	await physics_frame
	_aim(pilot, booth.global_position + Vector3.UP * 1.5)
	await _yard_shot(game, "yard_booth_close")
	game.use_station(booth)
	await _yard_shot(game, "booth_screen_before")
	game.booth_screen.sell_page.everything.pressed.emit()
	game.booth_screen.sell_page.confirm.pressed.emit()
	await _yard_shot(game, "booth_screen_after")
	game.booth_screen.see_bill.pressed.emit()
	await _yard_shot(game, "bill")
	var page: BillPage = game.booth_screen.bill_page
	for i in 6:
		page.plus.pressed.emit()
		page.plus.button_up.emit()
	await _yard_shot(game, "bill_paying")
	game.booth_screen.close.pressed.emit()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 75.0
	camera.make_current()
	game.hud.hide()
	for shot: Array in [["yard_far_corner", Vector3(-6, 1.7, -95.5), Vector3(7, 2.0, -86)],
			["yard_other_corner", Vector3(5.5, 1.7, -81), Vector3(-3, 1.5, -93)],
			["yard_up_the_ramp", Vector3(-3, 1.65, -90), Vector3(12, 1.9, -90)],
			["yard_gate_south", Vector3(3.5, 1.65, -82.5), Vector3(7.2, 1.0, -86.5)],
			["yard_gate_north", Vector3(5.6, 1.65, -95.5), Vector3(7.2, 1.0, -93)],
			["yard_booth_side", Vector3(-3, 1.7, -93), Vector3(3, 1.4, -95.5)],
			["yard_gate_outside", Vector3(17, 3.0, -80.5), Vector3(8, 1.2, -90)],
			["yard_fence", Vector3(-4, 1.65, -82.6), Vector3(-2, 1.6, -76)],
			["yard_south", Vector3(0, 1.7, -87), Vector3(0, 3.5, -70)],
			["yard_north", Vector3(-4, 1.7, -83), Vector3(1, 4, -100)],
			["yard_overhead", Vector3(-8, 21, -69), Vector3(7, 0, -90)]]:
		camera.look_at_from_position(shot[1], shot[2])
		await _yard_shot(game, shot[0])
	# The last payment, then the bill with nothing owed.
	game.hud.show()
	pilot.eyes.make_current()
	game.save.credits = 1000
	game.use_station(booth)
	game.booth_screen.see_bill.pressed.emit()
	while not page.plus.disabled:
		page.plus.pressed.emit()
		page.plus.button_up.emit()
	page.pay.pressed.emit()
	await _yard_shot(game, "bill_paid")
	game.booth_screen.close.pressed.emit()
	game.set_paused(true)
	await capture("yard_paused")
	paused = false
	DirAccess.remove_absolute(path + ".sol")
	game.free()
	await process_frame

func _yard_shot(game: Node, label: String) -> void:
	for i in 8:
		await process_frame
	print("%s: %d draw calls" % [label, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	await capture(label)

# The contract: the button dark and lit, the count and the question.
func _contract() -> void:
	var street := Fixture.PlotLayout.new()
	street.build_street()
	var game := _open(street)
	await physics_frame
	await physics_frame
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	var crawler: Node3D = game.town.crawler
	var button: Node3D = crawler.get_node("ContractButton")
	var line: ScrapLine = game.state.line
	pilot.global_position = crawler.to_global(Vector3(-2.3, -1.06, -1.7))
	await physics_frame
	line.melted = line.job.minimum_iron - 1
	game.state.inventory_changed.emit()
	game.hud.timer = 0
	_aim(pilot, button.global_position)
	game.hud.focus(pilot.tool.target)
	await capture("contract_dark")
	line.melted = line.job.minimum_iron
	line.job.kinds = {} # As if every component were on the rack.
	game.state.inventory_changed.emit()
	await capture("contract_lit")
	# The back of the workshop, with the CAST button on the other side.
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 62.0
	camera.make_current()
	game.hud.hide()
	camera.look_at_from_position(crawler.to_global(Vector3(0.3, 0.9, -8.6)), crawler.to_global(Vector3(0, 0.4, 0)))
	await capture("contract_back")
	game.hud.show()
	pilot.eyes.make_current()
	game.town.ladder.take()
	pilot.tool._equip()
	_aim(pilot, button.global_position)
	game.hud.focus(pilot.tool.target)
	await capture("contract_ladder")
	game.town.ladder.go_home()
	pilot.tool._equip()
	_aim(pilot, button.global_position)
	game.use_station(button)
	await capture("contract_ask")
	game._close_screen()
	game.set_paused(true)
	await capture("contract_paused")
	paused = false
	game.free()
	await process_frame

# Mechanic view in the Family house, off and on, with the draw calls of each.
func _mechanic_view() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.build_street()
	var game := _open(layout)
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	pilot.tool.set_physics_process(false)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var house: Transform3D = game.plot.pose(0)
	var bolt_shot := false
	for shot: Array in [["living", Vector3(-1.4, 0, 1.6), Vector3(1.5, 1.6, -6), "screwdriver"],
			["living_floor", Vector3(-1.4, 0, -1.2), Vector3(-1.0, 0, -4.0), "plasma"],
			["front", Vector3(2.0, 0, 10.0), Vector3(0, 1.4, 6), "wrench"],
			["back_wall", Vector3(-5.0, 0, -9.5), Vector3(-5.0, 1.8, -6), "screwdriver"]]:
		var feet := house * (shot[1] as Vector3)
		feet.y = game.plot.Platform.height_at(game.plot, feet) + 0.01
		pilot.global_position = feet
		await physics_frame
		pilot.tool.select_mode(shot[3])
		_aim(pilot, house * (shot[2] as Vector3))
		var counts: Array[int] = []
		for on: bool in [false, true]:
			if pilot.tool.mechanic.on != on:
				pilot.tool.mechanic.toggle()
			pilot.tool.scan(0)
			pilot.tool.mechanic.refresh()
			game.hud.timer = 0
			for i in 3:
				await process_frame
			await capture("mechanic_%s_%s" % [shot[0], "on" if on else "off"])
			counts.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var looks: Array = pilot.tool.mechanic.marked.values()
		print("%s: draw calls %d off, %d on; marks bright %d, dim %d, high %d" % [shot[0], counts[0], counts[1],
				looks.count(1), looks.count(2), looks.count(3)])
		if shot[0] == "front":
			bolt_shot = await _mechanic_closeup(game, pilot, "bolt")
		elif shot[0] == "back_wall":
			await _mechanic_closeup(game, pilot, "back_wall")
	if not bolt_shot:
		pilot.tool.select_mode("wrench")
		for spot: Array in [[Vector3(3, 0, 9), Vector3(1, 1, 4)],
				[Vector3(-5, 0, -9), Vector3(-5, 0.6, -6)],
				[Vector3(-1.4, 0, -1.2), Vector3(1, 1.4, -6)],
				[Vector3(2, 0, 2), Vector3(2, 0, -2)]]:
			var feet := house * (spot[0] as Vector3)
			feet.y = game.plot.Platform.height_at(game.plot, feet) + 0.01
			pilot.global_position = feet
			await physics_frame
			await physics_frame
			_aim(pilot, house * (spot[1] as Vector3))
			pilot.tool.mechanic.refresh()
			if await _mechanic_closeup(game, pilot, "bolt"):
				bolt_shot = true
				break
		if not bolt_shot:
			push_error("No visible wrench target for the mechanic bolt close-up")
	# The card of a part with a long name.
	for part: ScrapComponent in game.town.parts.values():
		if part.data.title == "Rear roof sheet 2 lower":
			game.hud.focus(part)
			await capture("mechanic_long_title")
			break
	game.free()
	await process_frame

# A close view from the same eyes, without aiming the tool at the test head.
func _mechanic_closeup(game: Node, pilot: FirstPersonController, label: String) -> bool:
	var view := pilot.tool.mechanic
	var chosen: Node3D
	var best := -2.0
	for key: Array in view.marked:
		var part: ScrapComponent = game.town.parts[key[0]]
		if part == pilot.tool.target and key[1] == pilot.tool.bolt_index:
			continue
		var head := part.bolts[key[1]]
		var direction := pilot.eyes.global_position.direction_to(head.global_position)
		var ready: bool = view.marked[key] == preload("res://scripts/player/mechanic_view.gd").Look.BRIGHT
		var score := direction.dot(-pilot.eyes.global_basis.z) + (2.0 if ready else 0.0)
		if score > best:
			chosen = head
			best = score
	if not chosen:
		return false
	var camera := Camera3D.new()
	game.add_child(camera)
	var from := pilot.eyes.global_position
	camera.fov = rad_to_deg(2.0 * atan(0.25 / from.distance_to(chosen.global_position)))
	camera.look_at_from_position(from, chosen.global_position)
	camera.make_current()
	game.hud.hide()
	for on: bool in [true, false]:
		if view.on != on:
			view.toggle()
		await capture("mechanic_%s_close_%s" % [label, "on" if on else "off"])
	view.toggle()
	pilot.eyes.make_current()
	game.hud.show()
	camera.queue_free()
	return true

# The worktable: hung beside the ladder, in the hands, set down, loaded, and from the Sol yard.
func _worktable() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.build_street()
	var house: Dictionary = layout.items.filter(func(item: Dictionary) -> bool: return item.key == "frame")[0]
	var at: Transform3D = layout.pose_of(house)
	var drive: Dictionary = layout.items.filter(func(item: Dictionary) -> bool: return item.key == "driveway")[0]
	layout.floor_devices = {"device_1": {"key": "washer", "x": -80, "z": -800, "turn": 0}}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	var table: Worktable = town.worktable
	var hung := table.home.origin
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 55.0
	var view := func(label: String, from: Vector3, to: Vector3) -> void:
		game.hud.hide()
		camera.make_current()
		camera.look_at_from_position(from, to)
		await _yard_shot(game, label)
	# What the player sees, standing at `from` and aiming at `to`.
	var mine := func(label: String, from: Vector3, to: Vector3) -> void:
		pilot.global_position = from
		await physics_frame
		await physics_frame
		for i in 3:
			_aim(pilot, to)
			await physics_frame
		pilot.eyes.make_current()
		game.hud.show()
		game.hud.timer = 0
		await _yard_shot(game, label)
	await view.call("table_hung", hung + Vector3(-0.4, 0.2, 3.6), hung + Vector3(-0.5, 0.5, 0))
	await view.call("table_hung_close", hung + Vector3(0.8, 0.7, 1.7), hung + Vector3(0, 0.5, 0))
	await view.call("table_hung_side", hung + Vector3(2.4, 0.6, 0.7), hung + Vector3(0, 0.5, 0.05))
	await mine.call("table_prompt", Vector3(hung.x + 0.3, 0.01, hung.z + 1.7), hung + Vector3.UP * 0.5)
	table.take()
	await view.call("table_hooks_empty", hung + Vector3(1.2, 0.6, 2.2), hung + Vector3(0, 0.6, 0))
	var area: Rect2i = game.plot.bounds(drive)
	var middle: Vector2 = game.plot.corner() + Rect2(area).get_center() * Fixture.PlotLayout.CELL
	var spot := Vector3(middle.x, game.plot.Platform.height_at(game.plot, Vector3(middle.x, 0, middle.y)), middle.y)
	await mine.call("table_carried_green", spot + Vector3(0.3, 0.05, 2.2), spot)
	await mine.call("table_carried_red", spot + Vector3(0, 0.05, 0.25), spot + Vector3(0, 0, -0.3))
	await mine.call("table_carried_ahead", spot + Vector3(0, 0.05, 2.2), spot + Vector3(0, 1.5, 0))
	pilot.global_position = spot + Vector3(0, 0.05, 2.0)
	_aim(pilot, spot)
	pilot.tool.interact()
	await physics_frame
	await view.call("table_driveway", spot + Vector3(2.2, 1.5, 2.0), spot + Vector3(0, 0.25, 0))
	await view.call("table_driveway_low", spot + Vector3(-1.6, 0.45, 1.9), spot + Vector3(0, 0.35, 0))
	town.pick_up_device(town.parts["device_1/top"])
	await mine.call("table_washer_preview", spot + Vector3(0, 0.05, 1.7), spot + Vector3.UP * 0.6)
	pilot.tool.interact()
	await physics_frame
	await view.call("table_washer_front", spot + Vector3(1.5, 1.4, 2.2), spot + Vector3(0, 0.7, 0))
	await view.call("table_washer_back", spot + Vector3(-2.0, 1.5, -1.9), spot + Vector3(0, 0.7, 0))
	await mine.call("table_washer_prompt", spot + Vector3(0.9, 0.05, 1.4), spot + Vector3(0.6, 0.57, 0.4))
	pilot.tool.interact()
	await capture("table_clear_first")
	town.pick_up_device(town.parts["device_1/top"])
	# Out of the way, set down from where it is in reach.
	pilot.global_position = spot + Vector3(1.6, 0.05, 2.0)
	_aim(pilot, spot + Vector3(1.6, 0, 0.6))
	pilot.tool.drop()
	await physics_frame
	table.take()
	var indoors := at * Vector3(-1.0, 0.0, 2.5)
	await mine.call("table_indoors_preview", at * Vector3(-1.0, 0.01, 0.6), indoors)
	pilot.tool.interact()
	await physics_frame
	await view.call("table_indoors", at * Vector3(-2.3, 1.7, 0.7), indoors + Vector3.UP * 0.2)
	table.go_home()
	table.take()
	town.ladder.go_home()
	game.free()
	await process_frame
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	game = preload("res://tools/sol_base_preview.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	root.add_child(game)
	game.player.set_physics_process(false)
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.fov = 60.0
	camera.make_current()
	for shot: Array in [["side_yard_inside", Vector3(3.2, 1.65, -84.0), Vector3(9.5, 1.2, -87)],
			["side_yard_outside", Vector3(13.5, 2.4, -81.0), Vector3(8.5, 0.9, -86.5)]]:
		camera.look_at_from_position(shot[1], shot[2])
		await _yard_shot(game, shot[0])
	DirAccess.remove_absolute(path + ".sol")
	game.free()
	await process_frame

# A table used as a bench, and the preview over a washer.
func _stacking() -> void:
	var layout := Fixture.PlotLayout.new()
	for row: Array in [["device_1", "washer", 0], ["device_2", "dining_table", 18], ["device_3", "microwave", 60]]:
		layout.floor_devices[row[0]] = {"key": row[1], "x": row[2], "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	town.pick_up_device(town.parts["device_3/shell"])
	var top := town.parts["device_2/top"]
	pilot.global_position = top.global_position + Vector3(-0.2, -0.715, 1.35)
	await physics_frame
	await physics_frame
	_aim(pilot, top.global_position + Vector3(-0.2, 0.025, 0))
	await capture("stack_preview")
	pilot.tool.interact()
	await physics_frame
	pilot.tool.scan(0)
	await capture("stack_placed")
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	camera.look_at_from_position(Vector3(-0.6, 1.7, -66.4), Vector3(1.0, 0.6, -70))
	await capture("stack")
	game.free()
	await process_frame

# The double bed beside the single one and the chest, whole, half open and bare.
func _bedroom() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "double_bed", "x": -9, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "chest_of_drawers", "x": 10, "z": -700, "turn": 0}
	layout.floor_devices["device_3"] = {"key": "bed", "x": -26, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(8, 0.01, -64)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var bed := Vector3(-0.9, 0.45, -70)
	var chest := Vector3(1.0, 0.45, -70)
	camera.look_at_from_position(Vector3(1.6, 2.8, -64.8), Vector3(-0.7, 0.3, -70))
	await capture("bedroom_whole")
	var away := 0
	for step: Array in [["whole", []], ["open", ["device_1/mattress", "device_2/drawers"]],
			["bare", ["device_1/headboard", "device_2/chest_top"]]]:
		for id: String in step[1]:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-14 + away * 3, 0, -58))
			away += 1
		await physics_frame
		camera.look_at_from_position(bed + Vector3(1.9, 1.8, 3.0), bed)
		await capture("bedroom_bed_" + step[0])
		camera.look_at_from_position(chest + Vector3(0.7, 0.9, 1.7), chest)
		await capture("bedroom_chest_" + step[0])
	camera.look_at_from_position(bed + Vector3(-2.2, 1.4, -3.0), bed)
	await capture("bedroom_bed_back")
	camera.look_at_from_position(Vector3(8, 1.6, -55.5), Vector3(-10, 0.2, -58))
	await capture("bedroom_loads")
	game.free()
	await process_frame

# The ready-made rooms with the roof off, then from inside by the door.
func _ready_room(room := "kitchen") -> void:
	for roofed: bool in [false, true]:
		var layout := Fixture.PlotLayout.new()
		layout.place({"key": room, "cell": Vector2i(9, 8), "turn": 0, "size": Vector2i(2, 2)})
		if not roofed:
			for spot: String in layout.items[0].fittings.keys():
				if spot.begins_with("roof"):
					layout.items[0].fittings.erase(spot)
		var game := _open(layout)
		await physics_frame
		await physics_frame
		game.hud.timer = 0
		game.hud.hide()
		game.player.set_physics_process(false)
		var at: Vector3 = layout.pose(0).origin
		game.player.global_position = at + Vector3(0, 0.01, 8)
		var camera := Camera3D.new()
		game.add_child(camera)
		camera.make_current()
		camera.fov = 75.0 if roofed else 50.0
		camera.look_at_from_position(at + (Vector3(0.6, 1.7, 2.5) if roofed else Vector3(0, 8.5, 6.5)),
			at + (Vector3(-0.2, 0.6, -2.3) if roofed else Vector3(0, 0, -0.5)))
		await capture(room + ("_inside" if roofed else "_above"))
		game.free()
		await process_frame

# Wardrobe, counters and bookshelf whole, then with the wood off.
func _storage(only_bookshelf := false) -> void:
	var layout := Fixture.PlotLayout.new()
	var keys := ["bookshelf"] if only_bookshelf else ["wardrobe", "counter", "sink_counter", "bookshelf"]
	for i in keys.size():
		var x := 0 if only_bookshelf else -21 + i * 14
		layout.floor_devices["device_%d" % (i + 1)] = {"key": keys[i], "x": x, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	var views := {"front": Vector3(0.9, 1.9, -65.6), "side": Vector3(-4.6, 2.3, -67.4)}
	var prefix := "device_1/" if only_bookshelf else "device_4/"
	var bookcase_bare := ["books_high", "shelf_bottom", "shelf_high", "shelf_top", "batten_left", "batten_right"]
	var bare: Array = [] if only_bookshelf else ["device_1/wardrobe_doors", "device_2/counter_top",
		"device_3/tap", "device_3/basin", "device_3/sink_top"]
	for piece: String in bookcase_bare:
		bare.append(prefix + piece)
	var label := "storage"
	if only_bookshelf:
		label = "bookshelf"
		views = {"front": Vector3(0.85, 1.4, -67.25), "side": Vector3(-2.2, 1.45, -68.6)}
	var away := 0
	for step: Array in [["whole", []], ["one_shelf_out", [prefix + "books_low", prefix + "shelf_low"]], ["bare", bare]]:
		for id: String in step[1]:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			if not town.pick_up(part) or not town.drop_at(Vector3(-14 + away * 2, 0.3, -58)):
				push_error("Cannot remove " + id + " for the storage preview")
				quit(1)
				return
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(views[view], Vector3(0, 0.8, -70))
			await capture("%s_%s_%s" % [label, step[0], view])
	game.free()
	await process_frame

# The desk and bedside table: whole, with the wood off, and the desk turned over. Then the editor list.
func _desk_and_bedside() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "desk", "x": -6, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "bedside_table", "x": 7, "z": -699, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var views := {"front": [Vector3(1.0, 1.6, -67.9), Vector3(0, 0.4, -70)],
		"bedside": [Vector3(1.6, 1.3, -68.8), Vector3(0.7, 0.3, -69.9)]}
	var away := 0
	for step: Array in [["whole", []], ["drawer_out", ["device_2/drawer"]], ["bare", ["device_2/bedside_top"]]]:
		for id: String in step[1]:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-0.4 + away * 2.2, 0, -68.6))
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(views[view][0], views[view][1])
			await capture("desk_%s_%s" % [step[0], view])
	town.pick_up_device(town.parts["device_1/top"])
	town.device.turn_over(town)
	game.player.global_position = Vector3(-0.6, 0.01, -68.4)
	game.player.eyes.look_at(Vector3(-0.6, 0.4, -70))
	town.drop_at(Vector3(-0.6, 0, -70))
	await physics_frame
	camera.look_at_from_position(Vector3(0.6, 1.7, -68.4), Vector3(-0.6, 0.3, -70))
	await capture("desk_turned_over")
	game.hud.show()
	camera.current = false
	game.player.eyes.make_current()
	game._edit_layout()
	game.editor._select("bedside_table")
	await capture("desk_editor")
	game.free()
	await process_frame

# The dressing whole, then with each load off, and the editor list.
func _dressing() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "dressing", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "wardrobe", "x": 22, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(8, 0.01, -64)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	var views := {"front": [Vector3(1.3, 1.6, -66.4), Vector3(0.2, 0.95, -70)],
		"near": [Vector3(0.5, 1.6, -68.5), Vector3(0, 0.8, -69.7)]}
	var away := 0
	for step: Array in [["whole", []], ["no_drawers", ["dressing_drawers"]], ["no_middle", ["middle_doors"]],
			["bare", ["left_doors", "right_doors"]]]:
		for key: String in step[1]:
			var part: ScrapComponent = town.parts["device_1/" + key]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-14 + away * 3, 0, -58))
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(views[view][0], views[view][1])
			await capture("dressing_%s_%s" % [step[0], view])
	game.hud.show()
	camera.current = false
	game.player.eyes.make_current()
	game._edit_layout()
	game.editor._select("dressing")
	await capture("dressing_editor")
	game.free()
	await process_frame

# The television on its cabinet, then the cabinet alone, half open and bare.
func _tv_cabinet() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "tv_cabinet", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "television", "x": 20, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	var views := {"front": Vector3(0.7, 1.5, -67.6), "side": Vector3(-2.3, 1.3, -69.2), "back": Vector3(-1.2, 1.4, -72.2)}
	town.pick_up_device(town.parts["device_2/case"])
	var set_down := town.drop_at(Vector3(0, 0.5, -70), "device_1/tv_top")
	print("television set on cabinet: ", set_down)
	await physics_frame
	var away := 0
	for step: Array in [["with_tv", []], ["whole", []], ["open", ["device_1/tv_doors"]], ["bare", ["device_1/tv_top"]]]:
		if step[0] == "whole":
			town.pick_up_device(town.parts["device_2/case"])
			game.player.global_position = Vector3(8, 0.01, -60.6)
			game.player.eyes.look_at(Vector3(8, 0, -62))
			print("television put away: ", town.drop_at(Vector3(8, 0, -62)))
		for id: String in step[1]:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-14 + away * 2, 0, -58))
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(views[view], Vector3(0, 0.5 if step[0] == "with_tv" else 0.25, -70))
			await capture("tv_cabinet_%s_%s" % [step[0], view])
	game.free()
	await process_frame

# Toilet and sink whole, then opened up to their screws, then the last load of each.
func _bathroom() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "toilet", "x": -6, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "sink", "x": 6, "z": -700, "turn": 0}
	layout.floor_devices["device_3"] = {"key": "shower", "x": 0, "z": -718, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 36.0
	camera.make_current()
	var middle := Vector3(0, 0.8, -70.6)
	var views := {"front": Vector3(1.8, 1.4, 4.2), "top": Vector3(-2.4, 2.4, 2.4), "side": Vector3(-4.6, 0.2, -0.4)}
	var away := 0
	for step: Array in [["whole", []], ["bare", ["device_2/tap", "device_2/basin", "device_3/screen"]]]:
		for id: String in step[1]:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-12 + away * 2, 0, -60))
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(middle + views[view], middle)
			await capture("bath_%s_%s" % [step[0], view])
		camera.look_at_from_position(Vector3(-2.3, 1.9, -68.6), Vector3(0, 1.05, -71.8))
		await capture("bath_%s_shower" % step[0])
	game.free()
	await process_frame

# The water heater, then opened, then as a bare tank.
func _water_heater() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "water_heater", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var middle := Vector3(0, 0.85, -70)
	camera.look_at_from_position(middle + Vector3(1.4, 0.6, 2.8), middle)
	await capture("heater_front")
	var away := 0
	for step: Array in [[["cover"], "open"], [["board", "element", "front"], "half"], [["back"], "bare"]]:
		for key: String in step[0]:
			var part: ScrapComponent = town.parts["device_1/" + key]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-12 + away * 2, 0, -60))
			away += 1
			await physics_frame
		await capture("heater_" + step[1])
	game.free()
	await process_frame

# The boiler from the front and the back, then opened, then as a bare exchanger.
func _boiler() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "boiler", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var middle := Vector3(0, 0.75, -70)
	var views := {"front": Vector3(1.4, 0.9, 2.5), "back": Vector3(-1.4, 0.9, -2.5)}
	var away := 0
	for step: Array in [[[], "whole"], [["console", "door"], "open"], [["back", "lid"], "rear_open"],
			[["left", "right"], "parts"], [["board", "burner", "pump"], "bare"]]:
		for key: String in step[0]:
			var part: ScrapComponent = town.parts["device_1/" + key]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-12 + away * 2, 0, -60))
			away += 1
			await physics_frame
		for view: String in views:
			camera.look_at_from_position(middle + views[view], middle)
			await capture("boiler_%s_%s" % [step[1], view])
	game.free()
	await process_frame

# The air conditioner from both ends, then opened, then as a bare frame.
func _air_conditioner() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "air_conditioner", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 36.0
	camera.make_current()
	var middle := Vector3(0, 0.38, -70)
	var views := {"front": Vector3(1.1, 0.7, 1.9), "back": Vector3(-1.3, 0.8, -1.8), "top": Vector3(0.3, 1.7, 0.9)}
	var away := 0
	for step: Array in [[[], "whole"], [["grille", "cover", "top"], "open"],
			[["fan", "motor", "compressor", "board"], "half"], [["coil", "left"], "bare"]]:
		for key: String in step[0]:
			var part: ScrapComponent = town.parts["device_1/" + key]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-14 + away * 2, 0, -58))
			away += 1
			await physics_frame
		for view: String in views:
			camera.look_at_from_position(middle + views[view], middle)
			await capture("aircon_%s_%s" % [step[1], view])
	game.free()
	await process_frame

# The chest freezer assembled, open, with the sheets off, and stripped to the welded frame.
func _chest_freezer() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "chest_freezer", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var middle := Vector3(0, 0.45, -70)
	camera.look_at_from_position(middle + Vector3(1.2, 1.1, 2.4), middle)
	await capture("freezer_front")
	camera.look_at_from_position(middle + Vector3(-0.6, 0.9, -2.5), middle)
	await capture("freezer_back")
	var away := 0
	for step: Array in [
		[["lid"], "basket"],
		[["control", "cover"], "half"],
		[["front", "rear", "left", "right"], "sheets_off"],
		[["basket", "liner"], "liner_removed"],
		[["board", "compressor"], "stripped"],
	]:
		for key: String in step[0]:
			var part: ScrapComponent = town.parts["device_1/" + key]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-12 + away * 2, 0, -60))
			away += 1
			await physics_frame
		camera.look_at_from_position(middle + Vector3(1.0, 1.5, 2.0), middle)
		await capture("freezer_" + step[1])
		camera.look_at_from_position(middle + Vector3(1.0, 0.7, -2.0), middle)
		await capture("freezer_" + step[1] + "_back")
	game.free()
	await process_frame

# The television, then opened, then as a bare case.
func _television() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "television", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 36.0
	camera.make_current()
	var middle := Vector3(0, 0.35, -70)
	var front := Vector3(1.0, 0.7, 2.0)
	var back := Vector3(-0.9, 0.8, -2.0)
	camera.look_at_from_position(middle + front, middle)
	await capture("television_front")
	camera.look_at_from_position(middle + back, middle)
	await capture("television_back")
	var away := 0
	for step: Array in [["device_1/back", "open"], ["device_1/board", "bare"]]:
		var part: ScrapComponent = town.parts[step[0]]
		for i in part.bolts.size():
			town.turn(part, i, 10)
		town.pick_up(part)
		town.drop_at(Vector3(-12 + away * 3, 0, -60))
		away += 1
		await physics_frame
		camera.look_at_from_position(middle + back, middle)
		await capture("television_" + step[1])
	game.free()
	await process_frame

# The sofa and armchair round the low table, whole and as bare frames.
func _sofa_and_low_table() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "sofa", "x": 0, "z": -710, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "low_table", "x": 0, "z": -699, "turn": 0}
	layout.floor_devices["device_3"] = {"key": "armchair", "x": 14, "z": -699, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var middle := Vector3(0, 0.35, -70.4)
	var views := {"front": Vector3(2.2, 1.7, 2.9), "back": Vector3(-2.6, 1.4, -2.6)}
	for view: String in views:
		camera.look_at_from_position(middle + views[view], middle)
		await capture("lounge_" + view)
	var chair := Vector3(1.4, 0.35, -69.9)
	var close := {"front": Vector3(1.1, 0.9, 1.7), "back": Vector3(-1.3, 0.8, -1.5), "side": Vector3(2.0, 0.3, 0.2)}
	for view: String in close:
		camera.look_at_from_position(chair + close[view], chair)
		await capture("armchair_" + view)
	var away := 0
	town.pick_up(town.parts["device_3/armchair_back"])
	town.drop_at(Vector3(-12, 0, -55))
	await physics_frame
	camera.look_at_from_position(chair + close.front, chair)
	await capture("armchair_half")
	town.pick_up(town.parts["device_3/armchair_seat"])
	town.drop_at(Vector3(-9, 0, -55))
	await physics_frame
	for view: String in close:
		camera.look_at_from_position(chair + close[view], chair)
		await capture("armchair_bare_" + view)
	for id: String in ["device_1/sofa_back", "device_1/sofa_seat"]:
		town.pick_up(town.parts[id])
		town.drop_at(Vector3(-12 + away * 3, 0, -60))
		away += 1
	await physics_frame
	for view: String in views:
		camera.look_at_from_position(middle + views[view], middle)
		await capture("lounge_bare_" + view)
	game.free()
	await process_frame

# The chair and bed whole, half taken apart and as bare frames.
func _chair_and_bed() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "chair", "x": -9, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "bed", "x": 9, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	pilot.global_position = Vector3(0, 0.01, -67.8)
	_aim(pilot, town.parts["device_2/mattress"].global_position)
	await capture("furniture_hand")
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var views := {"front": Vector3(1.9, 2.0, 3.2), "back": Vector3(-2.2, 1.6, -3.4)}
	var close := Vector3(-0.9, 0, -70)
	for view: String in views:
		camera.look_at_from_position(Vector3(0, 0, -70) + views[view], Vector3(0, 0.45, -70))
		await capture("furniture_" + view)
	camera.look_at_from_position(close + Vector3(1.1, 0.95, 0.75), close + Vector3.UP * 0.42)
	await capture("furniture_chair")
	var away := 0
	for step: Array in [["half", ["device_1/chair_seat", "device_2/mattress"]],
			["frames", ["device_1/chair_back", "device_2/headboard"]]]:
		for id: String in step[1]:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-12 + away * 3, 0, -60))
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(Vector3(0, 0, -70) + views[view], Vector3(0, 0.45, -70))
			await capture("furniture_%s_%s" % [step[0], view])
		camera.look_at_from_position(close + Vector3(1.1, 0.95, 0.75), close + Vector3.UP * 0.42)
		await capture("furniture_%s_chair" % step[0])
	game.free()
	await process_frame

# The garden table beside the dining table, turned over, and as its two loads.
func _garden_table() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "garden_table", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "dining_table", "x": 18, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var middle := Vector3(0, 0.35, -70)
	camera.look_at_from_position(middle + Vector3(1.6, 1.3, 3.2), middle + Vector3(0.7, 0, 0))
	await capture("garden_table_beside")
	camera.look_at_from_position(middle + Vector3(-1.1, 1.0, 1.5), middle)
	await capture("garden_table_whole")
	camera.look_at_from_position(middle + Vector3(-0.9, -0.15, 1.4), middle)
	await capture("garden_table_low")
	town.pick_up_device(town.parts["device_1/legs"])
	town.device.turn_over(town)
	var goal := Vector3(0, 0, -68)
	game.player.global_position = goal + Vector3(0, 0.01, 1.5)
	game.player.eyes.look_at(goal + Vector3.UP * 0.4)
	print("garden table turned over: ", town.drop_at(goal))
	await physics_frame
	camera.look_at_from_position(goal + Vector3(-0.8, 1.6, 1.0), goal + Vector3.UP * 0.2)
	await capture("garden_table_turned")
	var legs: ScrapComponent = town.parts["device_1/legs"]
	for i in legs.bolts.size():
		town.turn(legs, i, 10)
	town.pick_up(legs)
	town.drop_at(Vector3(-1.4, 0, -68))
	await physics_frame
	camera.look_at_from_position(goal + Vector3(-1.4, 1.7, 1.7), goal + Vector3(-0.6, 0.1, 0))
	await capture("garden_table_legs_off")
	game.hud.show()
	camera.current = false
	game.player.eyes.make_current()
	game._edit_layout()
	game.editor._select("garden_table")
	await capture("garden_table_editor")
	game.free()
	await process_frame

# The table standing, upside down on the ground and on a washer, and its two loads.
func _furniture() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "dining_table", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "washer", "x": 22, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var center := Vector3(0, 0, -70)
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	var top := town.parts["device_1/top"]
	var legs := town.parts["device_1/legs"]
	pilot.global_position = center + Vector3(-0.3, 0.01, 1.5)
	_aim(pilot, top.global_position)
	await capture("table_standing")
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 38.0
	pilot.tool.interact()
	pilot.tool.turn_over()
	await capture("table_carried")
	town.drop_at(center)
	await physics_frame
	await physics_frame
	pilot.global_position = center + Vector3(-0.55, 0.01, 0.9)
	_aim(pilot, legs.bolts[0].global_position)
	await capture("table_ground_screw")
	town.pick_up_device(legs)
	var lid := town.parts["device_2/top"]
	pilot.global_position = Vector3(lid.global_position.x, 0.01, lid.global_position.z + 1.35)
	await physics_frame
	await physics_frame
	_aim(pilot, lid.global_position)
	await capture("table_bench_preview")
	pilot.tool.interact()
	await physics_frame
	await physics_frame
	pilot.global_position = Vector3(legs.bolts[0].global_position.x, 0.01, lid.global_position.z + 0.95)
	_aim(pilot, legs.bolts[0].global_position)
	await capture("table_bench_screw")
	game.hud.hide()
	camera.make_current()
	camera.look_at_from_position(lid.global_position + Vector3(-1.9, 1.3, 3.4), lid.global_position + Vector3(0, 0.05, 0))
	await capture("table_bench")
	for i in 4:
		town.turn(legs, i, 10)
	town.pick_up(legs)
	town.drop_at(lid.global_position + Vector3(-1.7, -0.5, 0.4))
	for i in 60:
		await physics_frame
	await capture("table_open")
	game.free()
	await process_frame

func _burner_rim() -> void:
	var game := _open(Fixture.PlotLayout.new())
	await physics_frame
	await physics_frame
	game.hud.hide()
	var burner := game.get_node("Crawler/Burner") as Node3D
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 54.0
	camera.make_current()
	var target := burner.to_global(Vector3(0, 0.55, 0.13))
	camera.look_at_from_position(burner.to_global(Vector3(-0.65, 1.15, 1.6)), target)
	await capture("burner_rim_standing")
	camera.look_at_from_position(burner.to_global(Vector3(-1.25, 1.7, 1.45)), target)
	await capture("burner_rim_corner")
	game.free()

# What a new player sees, then the same plot with a fitted frame and every appliance.
func _plot() -> void:
	var game := _open(Fixture.PlotLayout.new())
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	await capture("empty_arrival")
	game._edit_layout()
	await capture("empty_editor")
	game._cancel_edit()
	game.set_paused(true)
	await capture("empty_pause")
	game.set_paused(false)
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 56.0
	camera.make_current()
	camera.look_at_from_position(Vector3(4, 39, -123), Vector3(4, 0, -74))
	await capture("empty_overview")
	var center := (game.get_node("Crawler/Burner") as Node3D).global_position
	camera.look_at_from_position(center + Vector3(4.0, 2.3, -3.0), center)
	await capture("waste_stations")
	game.free()
	await process_frame
	var layout := Fixture.appliances()
	layout.place({"key": "frame", "cell": Vector2i(1, 10), "turn": 0, "size": Vector2i.ONE})
	for i in 6:
		layout.items[0].fittings["rear:%d:0" % i] = "panel"
		layout.items[0].fittings["left:%d:0" % i] = "panel"
	game = _open(layout)
	await physics_frame
	await physics_frame
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.fov = 56.0
	camera.make_current()
	camera.look_at_from_position(Vector3(-4, 7, -90), Vector3(-6, 0, -73))
	await capture("library_on_plot")
	game.free()
	await process_frame

# The washing line, then without its laundry, then as two bare posts, and a foot close up.
func _washing_line() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "washing_line", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	pilot.global_position = Vector3(0.4, 0.01, -67.2)
	_aim(pilot, Vector3(0, 1.2, -70))
	await capture("washing_line_hand")
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	var views := {"front": [Vector3(0.4, 1.6, -66.2), Vector3(0, 0.95, -70)],
		"side": [Vector3(-3.4, 2.1, -68.0), Vector3(0, 0.95, -70)],
		"foot": [Vector3(-0.55, 0.9, -69.2), Vector3(-1.15, 0.05, -70)]}
	var away := 0
	for step: Array in [["whole", []], ["open", ["device_1/sheet", "device_1/shirt"]], ["bare", ["device_1/line"]]]:
		for id: String in step[1]:
			town.pick_up(town.parts[id])
			town.drop_at(Vector3(-1.2 + away * 1.3, 0.1, -68.4) if step[0] == "open" else Vector3(1.5, 0.1, -68.6))
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(views[view][0], views[view][1])
			await capture("washing_line_%s_%s" % [step[0], view])
	game.hud.show()
	camera.current = false
	pilot.eyes.make_current()
	game._edit_layout()
	game.editor._select("washing_line")
	await capture("washing_line_editor")
	game.free()
	await process_frame

# The grill whole from front and back, with the lid off, and its bare stand.
func _grill() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "grill", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	var town: ScrapTown = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(6, 0.01, -66)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 36.0
	camera.make_current()
	var middle := Vector3(0, 0.5, -70)
	var front := Vector3(0.9, 1.0, 1.8)
	var back := Vector3(-0.8, 0.8, -1.8)
	camera.look_at_from_position(middle + front, middle)
	await capture("grill_front")
	camera.look_at_from_position(middle + back, middle)
	await capture("grill_back")
	var away := 0
	for step: Array in [["grill_lid", "lid_off"], ["grill_grate", "bowl"], ["grill_bowl", "bare"]]:
		var part: ScrapComponent = town.parts["device_1/" + step[0]]
		for i in part.bolts.size():
			town.turn(part, i, 10)
		town.pick_up(part)
		town.drop_at(Vector3(-12 + away * 3, 0, -60))
		away += 1
		await physics_frame
		camera.look_at_from_position(middle + front, middle)
		await capture("grill_" + step[1])
		if step[1] == "lid_off":
			camera.look_at_from_position(middle + back, middle)
			await capture("grill_lid_off_back")
	game.free()
	await process_frame

# The porch bench whole, from behind, turned over, half open and bare.
func _porch_bench() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "porch_bench", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	var at := Vector3(0, 0, -70)
	pilot.global_position = at + Vector3(0.6, 0.01, 1.7)
	_aim(pilot, at + Vector3.UP * 0.45)
	await capture("porch_bench_hand")
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 40.0
	var views := {"front": Vector3(1.5, 1.6, 2.2), "back": Vector3(-1.5, 1.5, -2.2)}
	var shoot := func(label: String) -> void:
		game.hud.hide()
		camera.make_current()
		for view: String in views:
			camera.look_at_from_position(at + views[view], at + Vector3.UP * 0.42)
			await capture("porch_bench_%s_%s" % [label, view])
	await shoot.call("whole")
	town.pick_up_device(town.parts["device_1/bench_frame"])
	town.device.turn_over(town)
	pilot.global_position = at + Vector3(0, 0.01, 1.4)
	pilot.rotation.y = 0
	pilot.eyes.look_at(at + Vector3.UP * 0.4)
	town.drop_at(at)
	await physics_frame
	await physics_frame
	await shoot.call("over")
	var seat := town.parts["device_1/bench_seat"]
	pilot.eyes.make_current()
	game.hud.show()
	pilot.global_position = at + Vector3(0.3, 0.01, 0.9)
	_aim(pilot, seat.bolts[2].global_position)
	await capture("porch_bench_screw")
	var away := 0
	for step: Array in [["half", "device_1/bench_back"], ["bare", "device_1/bench_seat"]]:
		var part: ScrapComponent = town.parts[step[1]]
		for i in part.bolts.size():
			town.turn(part, i, 10)
		town.pick_up(part)
		town.drop_at(Vector3(-12 + away * 3, 0, -60))
		away += 1
		await physics_frame
		await shoot.call(step[0])
	game.free()
	await process_frame

# The toy box in hand, whole, with the toys out, one end off and bare, then where it stands in the bedroom.
func _toy_box() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "toy_box", "x": 0, "z": -700, "turn": 0}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	var at := Vector3(0, 0, -70)
	pilot.global_position = at + Vector3(0.3, 0.01, 1.1)
	_aim(pilot, at + Vector3.UP * 0.25)
	await capture("toy_box_hand")
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 35.0
	var views := {"front": Vector3(0.7, 1.2, 1.4), "side": Vector3(1.5, 0.8, 0.3), "top": Vector3(0.05, 1.5, 0.55)}
	var shoot := func(label: String) -> void:
		game.hud.hide()
		camera.make_current()
		for view: String in views:
			camera.look_at_from_position(at + views[view], at + Vector3.UP * 0.2)
			await capture("toy_box_%s_%s" % [label, view])
	await shoot.call("whole")
	var away := 0
	for step: Array in [["no_toys", ["teddy_bear", "toy_ball", "toy_train"]], ["one_end", ["toy_box_right"]],
			["bare", ["toy_box_left"]]]:
		for key: String in step[1]:
			var part: ScrapComponent = town.parts["device_1/" + key]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-12 + away, 0, -60))
			away += 1
		await physics_frame
		await shoot.call(step[0])
	game.free()
	await process_frame
	var street := Fixture.PlotLayout.new()
	load("res://scripts/salvage/street.gd").lay(street)
	game = _open(street)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	game.hud.hide()
	game.player.set_physics_process(false)
	for device: Dictionary in street.floor_devices.values():
		if device.key == "toy_box":
			at = street.floor_pose(device).origin
	camera = Camera3D.new()
	game.add_child(camera)
	camera.fov = 70.0
	camera.make_current()
	camera.look_at_from_position(at + Vector3(2.0, 1.6, -2.4), at + Vector3.UP * 0.3)
	await capture("toy_box_bedroom")
	camera.look_at_from_position(at + Vector3(0.2, 1.6, -1.2), at + Vector3.UP * 0.2)
	await capture("toy_box_bedroom_near")
	game.free()
	await process_frame
