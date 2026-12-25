extends SceneTree

# Run with a graphical renderer and --disable-vsync, without --fixed-fps.
func _initialize() -> void:
	# When the desktop throttles presentation, measure rendering separately
	# with --disable-render-loop -- --offscreen. Keep those samples distinct.
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	run.call_deferred()

func sample(label: String) -> void:
	if "--garage-only" in OS.get_cmdline_user_args() and label != "First Block" and not label.begins_with("Garage"):
		return
	for i in 40:
		await process_frame
	var times: Array[int] = []
	var calls := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	for i in 120:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	times.sort()
	print("%s   %.1f FPS   %.2f ms p95   %.0f draw calls/frame" % [label, 120000000.0 / (last - start), times[113] / 1000.0, calls / 120.0])

func run() -> void:
	var demo := preload("res://scenes/first_block.tscn").instantiate()
	demo.interactive = false
	root.add_child(demo)
	await sample("First Block")
	if "--arrival-only" in OS.get_cmdline_user_args():
		print("Window ", root.size, "   ", RenderingServer.get_video_adapter_name())
		demo.free()
		quit()
		return
	var washer: ScrapComponent = demo.town.parts["washer_01/console"]
	demo.player.position = washer.data.origin + washer.basis * Vector3(0, 0.01, 2.2)
	var facing: Vector3 = demo.player.rotation
	demo.player.rotation.y = atan2(washer.basis.z.x, washer.basis.z.z)
	demo.player.eyes.rotation.x = -0.36
	await sample("Washer")
	for id: String in ["dumpster_01/front", "refrigerator_01/door",
			"microwave_01/door", "toolbox_01/case",
			"compressor_01/guard", "pump_01/cover", "motor_01/shroud",
			"vehicle_01/hood", "vehicle_02/hood", "vehicle_03/hood"]:
		var front: ScrapComponent = demo.town.parts[id]
		var offset := Vector3(2.93, 0.01, 5.29) if front.data.has("vehicle_index") else Vector3(1.0, 0.01, 2.4)
		demo.player.position = front.data.origin + front.basis * offset
		demo.player.eyes.look_at(front.global_position)
		await sample(front.data.object_title)
	for shot in [
		["sign_01/face", Vector3(0.35, 0.01, 2.85)],
		["streetlight_01/post", Vector3(1.1, 0.01, 3.8)],
		["utility_01/cable", Vector3(0, 0.01, 7.6)],
		["yard_gate_01/gate", Vector3(0, 0.01, 4.65)]
	]:
		var part: ScrapComponent = demo.town.parts[shot[0]]
		demo.player.position = part.data.origin + part.basis * Vector3(shot[1])
		demo.player.eyes.look_at(part.global_position)
		await sample(part.data.object_title)
	var shack_door: ScrapComponent = demo.town.parts.shack_door
	demo.player.position = shack_door.data.origin + shack_door.basis * Vector3(3.35, 0.01, 9.2)
	demo.player.eyes.look_at(shack_door.global_position)
	await sample("Metal Shack")
	var garage: ScrapComponent = demo.town.parts.garage_01_roof_0
	var frame := Transform3D(garage.data.basis, garage.data.origin)
	demo.player.position = frame * Vector3(3.9, 0.01, 9)
	demo.player.eyes.look_at(frame * Vector3(1.9, 1.56, 5))
	await sample("Garage")
	demo.player.position = frame * Vector3(4.15, 0.01, 4.15)
	demo.player.eyes.look_at(frame * Vector3(-2.4, 1.4, -2.25))
	await sample("Garage interior")
	demo.player.position = frame * Vector3(-3.8, 0.01, -2.5)
	demo.player.eyes.look_at(frame * Vector3(0, 1.48, -2.5))
	await sample("Garage partition")
	demo.player.position = frame * Vector3(9.4, 0.01, 0.1)
	demo.player.eyes.look_at(frame * Vector3(5, 1.56, 0))
	await sample("Garage fittings")
	if "--garage-only" in OS.get_cmdline_user_args():
		print("Window ", root.size, "   ", RenderingServer.get_video_adapter_name())
		demo.free()
		quit()
		return
	var stairs: ScrapComponent = demo.town.parts.mill_01_stairs
	frame = stairs.data.footprint.pose
	demo.player.position = frame * Vector3(-8.8, 0.01, 13.95)
	demo.player.eyes.look_at(frame * Vector3(-2, 3, 9.5))
	await sample("Mill")
	demo.player.position = frame * Vector3(0, 0.01, 7.4)
	demo.player.eyes.look_at(frame * Vector3(0, 1.29, 2.6))
	await sample("Stairs")
	demo.player.position = frame * Vector3(-2.8, 3.01, -7.5)
	demo.player.eyes.look_at(frame * Vector3(0.5, 3.6, 0))
	await sample("Landing")
	frame = demo.town.parts.repair_01_roof_0.data.footprint.pose
	demo.player.position = frame * Vector3(2.55, 0.01, 7.8)
	demo.player.eyes.look_at(frame * Vector3(0.25, 1.52, 0))
	await sample("Repair corner")
	demo.player.position = frame * Vector3(2.5, 0.01, 0.3)
	demo.player.eyes.look_at(frame * Vector3(2.5, 1.12, -3.1))
	await sample("Repair office")
	demo.player.eyes.rotation = Vector3.ZERO
	demo.player.rotation = facing
	demo.player.eyes.rotation.x = 0
	demo.player.position = Vector3(0, 0.01, -59)
	await sample("Exit gate")
	var crawler := demo.get_node("Crawler") as Node3D
	demo.player.global_position = crawler.to_global(Vector3(0, 0.01, 1.5))
	demo.player.eyes.look_at(demo.get_node("Crawler/Shredder").global_position)
	await sample("Processing aisle")
	var town: ScrapTown = demo.town
	for key: String in ["console", "board"]:
		var part: ScrapComponent = town.parts["washer_01/" + key]
		for i in part.bolts.size():
			town.turn(part, i, 2.0)
		town.pick_up(part)
		if key == "console":
			town.drop_at(Vector3(1, 0.1, -70))
	demo.use_station(crawler.get_node("Workbench"))
	await sample("Workbench crafting")
	demo.show_station("")
	town.drop_at(Vector3(2, 0.1, -70))
	for id: String in ["locker_01/door", "shelving_01/middle", "desk_01/drawer"]:
		var part: ScrapComponent = town.parts[id]
		var shutter: ScrapComponent = town.parts[part.data.interior + "_door"]
		for i in shutter.bolts.size():
			town.turn(shutter, i, 2.0)
		demo.player.position = part.data.origin + part.basis * Vector3(0.42, 0.01, 2.2)
		demo.player.eyes.look_at(part.global_position)
		await sample(part.data.object_title)
	print("Window ", root.size, "   ", RenderingServer.get_video_adapter_name())
	demo.free()
	quit()
