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
func _open(layout: RefCounted) -> Node:
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	var error: String = layout.save(path)
	if error:
		push_error(error)
	var game := preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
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
	pilot.global_position = crawler.to_global(Vector3(0, 0.01, bench.position.z))
	_aim(pilot, bench.global_position)
	await capture("motor_delivery")
	pilot.tool.interact()
	await capture("craft_motor")
	game.show_station("")
	game.free()
	await process_frame

func _sol_workshop() -> void:
	var game := _open(Fixture.appliances())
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
	game.free()
	await process_frame

func _factory() -> void:
	var game := _open(Fixture.appliances())
	await physics_frame
	await physics_frame
	var pilot: FirstPersonController = game.player
	var crawler := game.get_node("Crawler") as Node3D
	var mill := crawler.get_node("Recycler") as Node3D
	var town: ScrapTown = game.town
	await _unfasten(town, WASHER + "/rear")
	town.pick_up(town.parts[WASHER + "/rear"])
	var line: ScrapLine = game.state.line
	pilot.global_position = crawler.to_global(Vector3(0, -0.5, -1.9))
	_aim(pilot, crawler.to_global(Vector3(0.15, 1.84, 3.2)))
	await capture("entry")
	pilot.global_position = crawler.to_global(Vector3(0.65, -1.06, mill.position.z - 1.0))
	_aim(pilot, mill.to_global(Vector3(0.35, -0.3, -0.9)))
	pilot.tool.interact()
	await create_timer(0.7).timeout
	await capture("processing")
	line.advance(10)
	await _furnace(game, mill as ProcessingStation)
	await _iron_stock(game)
	game.set_paused(true)
	await capture("pause")
	game.set_paused(false)
	game.free()
	await process_frame

# The button dark and lit, the melt, then the one ingot in the tray and in hand.
func _furnace(game: Node, mill: ProcessingStation) -> void:
	var pilot: FirstPersonController = game.player
	var line: ScrapLine = game.state.line
	game.hud.timer = 0
	pilot.global_position = mill.to_global(Vector3(0.45, 0, -2.15))
	pilot.global_position.y = 0.02
	_aim(pilot, mill.button.global_position)
	await create_timer(0.2).timeout
	await capture("button_dark")
	line.scrap = 140
	game.state.inventory_changed.emit()
	await create_timer(0.2).timeout
	await capture("button_lit")
	pilot.tool.interact()
	await create_timer(2.0).timeout
	await capture("melting")
	line.advance(10)
	game.hud.timer = 0
	_aim(pilot, mill.tray_ingot.global_position + Vector3.UP * 0.08)
	await create_timer(0.6).timeout
	await capture("ingot_tray")
	pilot.tool.interact()
	game.hud.timer = 0
	_aim(pilot, mill.to_global(Vector3(0.3, 0.1, -1.0)))
	await create_timer(0.2).timeout
	await capture("ingot_carried")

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
	if not town.pick_up(sheet) or not town.use_machine("Recycler"):
		push_error("Cannot feed the wall sheet for the shredder render")
		game.free()
		return false
	var mill := town.recycler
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

func _unfasten(town: ScrapTown, id: String) -> void:
	var part: ScrapComponent = town.parts[id]
	for i in part.bolts.size():
		if not town.turn(part, i, 2.0):
			push_error("Cannot release " + id)
			quit(1)
			return
	await create_timer(0.55).timeout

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

func run() -> void:
	var options := OS.get_cmdline_user_args()
	if "--mini-oven-clearance-only" in options:
		await _mini_oven_clearance()
		quit()
		return
	if "--recycler-only" in options:
		await _factory()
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
	if "--street-only" in options:
		await _street()
		quit()
		return
	if "--bench-only" in options:
		await _bench()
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
			["living", Vector3(-0.7, 1.6, 2.4), Vector3(-5, 1.2, -2)],
			["other_half", Vector3(0.6, 1.6, 2.4), Vector3(5, 1.2, -2)],
			["along", Vector3(5.4, 1.6, 0.6), Vector3(-6, 1.3, 0)]]:
		camera.look_at_from_position(at * shot[1], at * shot[2])
		await capture("house_" + shot[0])
	# The clock and calendar on the kitchen's left wall.
	for shot: Array in [["kitchen_wall", Vector3(6.6, 1.6, -1.4), Vector3(3, 1.5, -1.4)],
			["kitchen_clock", Vector3(4.2, 1.7, -4.3), Vector3(3, 1.95, -4.3)],
			["kitchen_calendar", Vector3(3.9, 1.55, -0.5), Vector3(3, 1.48, -0.5)]]:
		camera.look_at_from_position(at * shot[1], at * shot[2])
		await capture("house_" + shot[0])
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
	for shot: Array in [["above", Vector3(middle.x, 46, middle.y + 30), Vector3(middle.x, 0, middle.y)],
			["road", Vector3(-26, 1.7, road), Vector3(20, 1.4, road)],
			["fence", Vector3(31, 1.7, road - 6), Vector3(38, 0.8, road - 12)],
			["drive", Vector3(4, 1.7, road - 11), Vector3(4, 1.2, road + 6)],
			["fence", Vector3(17, 1.7, road - 6), Vector3(22, 0.4, road - 14)],
			["yard", Vector3(-7, 1.7, -88), Vector3(-12, 0.3, -96)],
			["house", Vector3(-9, 4, road + 3), Vector3(-19, 1, road - 10)],
			["porch", Vector3(-13.5, 1.7, -75.8), Vector3(-17.5, 0.8, -79.5)],
			["back_yard", Vector3(-11.8, 2.6, -97), Vector3(-20, 0.5, -93)],
			["washing", Vector3(-20, 1.6, -96.8), Vector3(-23.5, 1.0, -94)],
			["living", Vector3(-18.5, 2.5, -80.5), Vector3(-18.5, 0.5, -90)],
			["kitchen", Vector3(-14.8, 2.6, -81), Vector3(-12, 0.3, -90)],
		["units", Vector3(-15.2, 1.9, -86.2), Vector3(-11, 0.9, -90.2)],
		["sink", Vector3(-14.5, 1.9, -88.6), Vector3(-10, 0.9, -87.6)],
			["bathroom", Vector3(-15.3, 2.7, -81.3), Vector3(-10.5, 0.2, -80.8)],
			["bedroom", Vector3(-22, 2.6, -86.6), Vector3(-27, 0.3, -89.5)],
			["plan", Vector3(-18.5, 22, -83), Vector3(-18.5, 0, -85.6)]]:
		if shot[0] == "plan":
			# Lift the lid to see the whole floor.
			for id: String in game.town.parts:
				if game.state.line.catalog[id].kind in ["plate", "beam", "roof"]:
					game.town.parts[id].hide()
		camera.look_at_from_position(shot[1], shot[2])
		await capture("street_" + shot[0])
	game.free()
	await process_frame

# The service bench from the player start, empty, and with a table and an appliance on it.
func _bench() -> void:
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "dining_table", "x": -80, "z": -800, "turn": 2}
	layout.floor_devices["device_2"] = {"key": "washer", "x": -50, "z": -800, "turn": 2}
	var game := _open(layout)
	await physics_frame
	await physics_frame
	game.hud.timer = 0
	var town: ScrapTown = game.town
	var pilot: FirstPersonController = game.player
	pilot.set_physics_process(false)
	var bench: Node3D = town.get_node("ServiceBench")
	var surface := bench.global_position + Vector3.UP * 0.6
	await capture("bench_arrival")
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	game.hud.hide()
	camera.look_at_from_position(surface + Vector3(1.6, 1.3, -2.6), surface + Vector3.DOWN * 0.25)
	await capture("bench_empty")
	camera.look_at_from_position(surface + Vector3(-7.0, 4.5, 6.0), surface + Vector3(2.5, 0, 0))
	await capture("bench_yard")
	game.hud.show()
	pilot.eyes.make_current()
	town.pick_up_device(town.parts["device_1/legs"])
	pilot.tool.turn_over()
	pilot.global_position = Vector3(surface.x, 0.01, surface.z - 1.6)
	await physics_frame
	await physics_frame
	_aim(pilot, surface)
	await capture("bench_preview")
	pilot.tool.interact()
	await physics_frame
	await physics_frame
	var legs := town.parts["device_1/legs"]
	pilot.global_position.z = surface.z - 1.0
	_aim(pilot, legs.bolts[0].global_position)
	await capture("bench_table")
	town.pick_up_device(legs)
	pilot.global_position = Vector3(4, 0.01, -81.4)
	_aim(pilot, Vector3(4, 0.3, -80))
	town.drop_at(Vector3(4, 0, -80))
	town.pick_up_device(town.parts["device_2/top"])
	pilot.global_position.x = surface.x
	pilot.global_position.z = surface.z - 1.6
	await physics_frame
	await physics_frame
	_aim(pilot, surface)
	pilot.tool.interact()
	await physics_frame
	await physics_frame
	_aim(pilot, surface + Vector3.UP * 0.4)
	await capture("bench_washer")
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
	for step: Array in [["whole", []], ["open", ["device_1/bedding", "device_1/mattress", "device_2/drawers"]],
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
func _storage() -> void:
	var layout := Fixture.PlotLayout.new()
	var keys := ["wardrobe", "counter", "sink_counter", "bookshelf"]
	for i in keys.size():
		layout.floor_devices["device_%d" % (i + 1)] = {"key": keys[i], "x": -21 + i * 14, "z": -700, "turn": 0}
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
	var away := 0
	for step: Array in [["whole", []], ["bare", ["device_1/wardrobe_doors", "device_2/counter_top",
			"device_3/tap", "device_3/basin", "device_3/sink_top", "device_4/shelves"]]]:
		for id: String in step[1]:
			var part: ScrapComponent = town.parts[id]
			for i in part.bolts.size():
				town.turn(part, i, 10)
			town.pick_up(part)
			town.drop_at(Vector3(-14 + away * 2, 0, -58))
			away += 1
		await physics_frame
		for view: String in views:
			camera.look_at_from_position(views[view], Vector3(0, 0.8, -70))
			await capture("storage_%s_%s" % [step[0], view])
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

# The chest freezer from the front and back, then opened, then as a bare cabinet.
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
	for step: Array in [[["lid"], "basket"], [["control", "cover"], "half"], [["basket", "board", "compressor"], "bare"]]:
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
	_aim(pilot, town.parts["device_2/bedding"].global_position)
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
	for step: Array in [["half", ["device_1/chair_seat", "device_2/bedding", "device_2/mattress"]],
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
