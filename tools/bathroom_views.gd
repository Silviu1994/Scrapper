extends "res://tests/testing_mode.gd"

# The 6 x 3 m bathroom in the furnished Family house. Photograph the real
# start first, then use the same session for testing mode's isolated pieces.
const BATHROOM := Vector3(-12.5, 0, -81)

func run() -> void:
	if DisplayServer.get_name() != "headless" and "--check-only" not in OS.get_cmdline_user_args():
		await _bathroom()
	await super.run()

func _bathroom() -> void:
	var scene := load("res://tools/bathroom_preview.tscn") as PackedScene
	game = scene.instantiate()
	game.interactive = false
	game.plot_path = folder + "/bathroom.json"
	root.add_child(game)
	player = game.player
	var start := player.global_position
	for tick in 12:
		await physics_frame
	check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, "Clear bathroom start")
	player.tool.scan(0)
	var target := player.tool.target as ScrapComponent
	check(target != null and target.data.object_title == "Sink", "Sink in reach at spawn")
	var missing := ["Basin", "Mirror glass", "Toilet", "Glass screen"]
	for part: ScrapComponent in game.town.parts.values():
		if part.data.title in missing and player.eyes.is_position_in_frustum(part.global_position):
			missing.erase(part.data.title)
	check(missing.is_empty(), "Bathroom fixtures in view at spawn, missing %s" % [missing])
	await _photo("arrival")

	player.tool.set_physics_process(false)
	player.tool.clear_focus()
	player.hide()
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	await _room_view("wide", 64, Vector3(0.06, 1.5, -0.21), Vector3(2.2, 0.99, 0.06))
	await _room_view("sink_mirror", 52, Vector3(0.2, 1.21, -0.32), Vector3(2.5, 0.91, -0.27))
	await _room_view("basin", 45, Vector3(1.89, 1.35, 0.16), Vector3(2.46, 0.78, -0.28))
	await _room_view("mirror", 41, Vector3(1.68, 1.54, 0.24), Vector3(2.8, 1.55, -0.25))
	await _room_view("toilet", 54, Vector3(1.65, 1.02, -0.15), Vector3(2.4, 0.37, -1))
	await _room_view("shower", 67, Vector3(0.37, 1.46, -0.57), Vector3(2.1, 1.07, 0.63))
	await _room_view("showerhead", 32, Vector3(2.04, 1.62, 0.55), Vector3(2.55, 2.03, 0.85))
	await _room_view("tray", 54, Vector3(1.6, 1.25, 0.09), Vector3(2.21, 0.11, 0.74))
	# The rail is behind the player, on the partition beside the door.
	await _room_view("towel_rail", 34, Vector3(-1.18, 1.33, -0.28), Vector3(-1.8, 1.035, -1.36))
	game.free()
	game = null
	await process_frame

func _room_view(label: String, angle: float, eye: Vector3, focus: Vector3) -> void:
	camera.fov = angle
	camera.look_at_from_position(BATHROOM + eye, BATHROOM + focus)
	await _photo(label)

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://bathroom_" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)
