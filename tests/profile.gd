extends SceneTree

const Fixture := preload("res://tests/play_fixture.gd")

# Run with a graphical renderer and --disable-vsync, without --fixed-fps.
func _initialize() -> void:
	# When the desktop throttles presentation, measure rendering separately
	# with --disable-render-loop -- --offscreen. Keep those samples distinct.
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	run.call_deferred()

func sample(label: String) -> void:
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
	game.player.position = Vector3(-18.5, 0.01, -80.5)
	game.player.eyes.look_at(Vector3(-18.5, 1.0, -90))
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
		var door: ScrapComponent = game.town.parts[Fixture.device_id(key) + "/door"]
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
