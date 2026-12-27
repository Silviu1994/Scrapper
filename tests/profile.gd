# WARNING: this measurement cut the developer's PC power twice on 26 Dec 2026. Run it only when the
# developer agrees and has saved their work.
extends SceneTree

const Fixture := preload("res://tests/play_fixture.gd")

# Run with a graphical renderer, without --fixed-fps. Vsync may stay on: the CPU and GPU render times
# are measured by the renderer and do not depend on it. "-- --pictures <folder>" also saves each view.
func _initialize() -> void:
	# When the desktop throttles presentation, measure rendering separately
	# with --disable-render-loop -- --offscreen. Keep those samples distinct.
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	run.call_deferred()

func sample(label: String) -> void:
	for i in 40:
		await process_frame
	var times: Array[int] = []
	var calls := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var view := root.get_viewport_rid()
	var start := Time.get_ticks_usec()
	var last := start
	for i in 120:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
	times.sort()
	print("%s   %.1f FPS   %.2f ms p95   %.2f ms CPU   %.2f ms GPU   %.0f draw calls/frame" % [label,
			120000000.0 / (last - start), times[113] / 1000.0, cpu / 120.0, gpu / 120.0, calls / 120.0])
	var arguments := OS.get_cmdline_user_args()
	var at := arguments.find("--pictures")
	if at >= 0 and at + 1 < arguments.size():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [arguments[at + 1], label.to_snake_case()])

func open(layout: RefCounted) -> Node:
	var path := "user://profile-%d.json" % Time.get_ticks_usec()
	layout.save(path)
	var game := preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	root.add_child(game)
	DirAccess.remove_absolute(path)
	return game

func run() -> void:
	var street := Fixture.PlotLayout.new()
	street.build_street()
	var game := open(street)
	await sample("Street from the start")
	var house: Transform3D = game.plot.pose(0)
	game.player.position = house * Vector3(5.0, 0.01, 15.0)
	game.player.position.y = 0.01
	game.player.eyes.look_at(house * Vector3(0, 1.5, 0))
	await sample("Front yard at the house")
	for id: String in game.town.parts:
		# Only where there is a car.
		if id.ends_with("/frame") and game.town.parts[id].data.has("vehicle_part"):
			var car: Vector3 = game.town.parts[id].data.origin
			game.player.position = Vector3(car.x + 2.5, 0.01, car.z + 4.5)
			game.player.eyes.look_at(car + Vector3.UP * 0.7)
			await sample("Driveway at the car")
			break
	game.player.position = house * Vector3(0, 0.01, 5.0)
	game.player.eyes.look_at(house * Vector3(0, 1.0, -4.5))
	await sample("Living room")
	game.free()
	await process_frame
	game = open(Fixture.PlotLayout.new())
	await sample("Empty plot")
	game.free()
	await process_frame
	game = open(Fixture.appliances())
	await sample("Seven appliances")
	for key: String in Fixture.Devices.KEYS:
		if key in Fixture.Devices.FURNITURE:
			continue
		# Its door, or any part of one that has none.
		var prefix := Fixture.device_id(key) + "/"
		var door: ScrapComponent = game.town.parts.get(prefix + "door")
		if not door:
			door = game.town.parts[game.town.parts.keys().filter(
					func(id: String) -> bool: return id.begins_with(prefix))[0]]
		game.player.position = door.data.origin + door.basis * Vector3(1.0, 0.01, 2.4)
		game.player.eyes.look_at(door.global_position)
		await sample(door.data.object_title)
	var crawler := game.get_node("Crawler") as Node3D
	game.player.global_position = crawler.to_global(Vector3(0, 0.01, 1.5))
	game.player.eyes.look_at(crawler.get_node("Recycler").global_position)
	await sample("Processing aisle")
	game.use_station(crawler.get_node("Workbench"))
	await sample("Workbench crafting")
	print("Window ", root.size, "   ", RenderingServer.get_video_adapter_name())
	game.free()
	quit()
