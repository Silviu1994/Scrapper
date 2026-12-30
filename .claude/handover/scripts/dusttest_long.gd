extends SceneTree
# The 7-panel truck with one still puff in front of each opening, then inside it. No shader is swapped.
const Layout := preload("res://scripts/factory/truck_layout.gd")
const OUT := "OLDPC-TEMP/new/dusttest/"
var game: Node
var camera: Camera3D
var crawler: Node3D
var drift: CPUParticles3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var path := OUT + "plot-%d.json" % Time.get_ticks_usec()
	preload("res://scripts/salvage/plot_layout.gd").new().save(path)
	game = load("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	var sections := Layout.SMALL.duplicate(true)
	while sections.size() < 7:
		sections.append({})
	game.get_node("Crawler").sections = sections
	root.add_child(game)
	current_scene = game
	await physics_frame
	await physics_frame
	game.player.set_physics_process(false)
	game.player.hide()
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	crawler = game.get_node("Crawler")
	drift = game.sites.find_child("WindblownDust", true, false)
	drift.use_fixed_seed = true
	drift.seed = 11
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".sol")
	var cab := Layout.cab_start(7)
	var front := Layout.front(7)
	var long := Layout.length(7)
	var door := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	for side_door: SideDoor in crawler.side_doors:
		side_door.snap(true)
	# Name, fov, camera from, camera at, where the puff hangs.
	var rows: Array = [["ramp", 40.0, Vector3(0.3, 1.6, -11.0), Vector3(0, 1.2, 1), Vector3(0, 1.0, -3.0)],
			["windshield", 45.0, Vector3(0.8, 1.9, front + 8.0), Vector3(0, 1.6, front), Vector3(0, 1.5, front + 2.5)],
			["house_door", 45.0, Vector3(-9.0, 1.4, door - 0.5), Vector3(-2.6, 1.0, door), Vector3(-4.5, 1.0, door)],
			["in_trailer", 75.0, Vector3(0, 1.7, 0.6), Vector3(0, 1.0, long), Vector3(0, 1.0, long * 0.4)],
			["in_cab", 80.0, Vector3(-0.1, 2.45, cab + 1.2), Vector3(0, 0.2, door + 0.2), Vector3(0, 1.0, door)]]
	for row: Array in rows:
		drift.speed_scale = 1.0
		drift.global_position = crawler.to_global(row[4])
		drift.emission_box_extents = Vector3(0.4, 0.2, 0.1)
		drift.initial_velocity_min = 0.0
		drift.initial_velocity_max = 0.01
		drift.amount = 14
		drift.restart()
		for i in 20:
			await process_frame
		drift.speed_scale = 0.0
		camera.fov = row[1]
		camera.look_at_from_position(crawler.to_global(row[2]), crawler.to_global(row[3]))
		var shots := {}
		for state: String in ["dust", "nodust"]:
			drift.visible = state == "dust"
			for i in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.save_png(OUT + "long_%s_%s.png" % [row[0], state])
			shots[state] = image
		var changed := 0
		var count := 0
		for y in range(0, shots.dust.get_height(), 4):
			for x in range(0, shots.dust.get_width(), 4):
				var a: Color = shots.dust.get_pixel(x, y)
				var b: Color = shots.nodust.get_pixel(x, y)
				count += 1
				if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.03:
					changed += 1
		print("SHOT %s changed by dust %.2f%% of pixels" % [row[0], 100.0 * changed / count])
	game.free()
	await process_frame
	quit()
