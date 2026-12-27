extends "res://tests/testing_mode.gd"

# One Godot session. Check the real bedroom starts, then let testing mode
# set out the requested pieces on its own empty plot for dismantling.
func run() -> void:
	if DisplayServer.get_name() != "headless":
		await _bedroom("storage", ["dressing_drawers"])
		await _bedroom("study", ["chair_back", "chair_seat", "chair_frame", "top"])
	await super.run()

func _bedroom(key: String, expected: Array) -> void:
	var scene := load("res://tools/%s_preview.tscn" % key) as PackedScene
	game = scene.instantiate()
	game.interactive = false
	game.plot_path = folder + "/" + key + ".json"
	root.add_child(game)
	player = game.player
	var start := player.global_position
	for tick in 12:
		await physics_frame
	check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, key + " clear start")
	player.tool.scan(0)
	var target := player.tool.target as ScrapComponent
	check(target != null and target.data.get("key") in expected, key + " in reach at spawn")
	await _photo(key + "_arrival")
	player.hide()
	game.hud.hide()
	var lens := Camera3D.new()
	game.add_child(lens)
	lens.make_current()
	if key == "storage":
		# The main bedroom has all three types of cabinet on one wall.
		await _room_view(lens, "storage_wall", 46.0, Vector3(-23.84, 1.36, -89.75), Vector3(-24.77, 0.99, -86.02))
		await _room_view(lens, "dressing_cabinet", 49.0, Vector3(-25.47, 1.25, -88.93), Vector3(-24.7, 1.01, -86.12))
		await _room_view(lens, "drawer_detail", 39.0, Vector3(-24.3, 0.88, -87.49), Vector3(-24.7, 0.53, -86.3))
	else:
		await _room_view(lens, "desk_and_chair", 41.0, Vector3(-24.28, 1.18, -81.86), Vector3(-22.87, 0.48, -80.3))
		await _room_view(lens, "seat_detail", 46.0, Vector3(-23.95, 0.92, -80.92), Vector3(-22.9, 0.56, -80.59))
		await _room_view(lens, "chest_of_drawers", 39.0, Vector3(-23.79, 1.08, -83.36), Vector3(-24.7, 0.44, -85.0))
		await _room_view(lens, "dining_chairs", 51.0, Vector3(-14.67, 1.38, -86.93), Vector3(-12.7, 0.59, -84.5))
	game.free()
	game = null
	await process_frame

func _room_view(lens: Camera3D, label: String, angle: float, eye: Vector3, focus: Vector3) -> void:
	lens.fov = angle
	lens.look_at_from_position(eye, focus)
	await _photo(label)

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)
