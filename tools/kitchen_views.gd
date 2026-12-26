extends "res://tests/testing_mode.gd"

# Photograph the real kitchen before testing mode sets out the six pieces.
# Camera positions are relative to the centre of data/rooms/kitchen.tres.
const KITCHEN := Vector3(-12.5, 0, -87)

func run() -> void:
	if DisplayServer.get_name() != "headless":
		await _kitchen()
	await super.run()

func _kitchen() -> void:
	var scene := load("res://tools/kitchen_preview.tscn") as PackedScene
	game = scene.instantiate()
	game.interactive = false
	game.plot_path = folder + "/kitchen.json"
	root.add_child(game)
	player = game.player
	var start := player.global_position
	for tick in 12:
		await physics_frame
	check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, "Clear kitchen start")
	player.tool.scan(0)
	var target := player.tool.target as ScrapComponent
	check(target != null and target.data.get("key") == "drawer_3", "Top kitchen drawer in reach at spawn")
	await _photo("arrival")
	player.hide()
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	await _room_view("wide", 59, Vector3(-1.85, 1.62, 1.16), Vector3(0.33, 1.01, -2.29))
	await _room_view("rear", 41, Vector3(-0.12, 1.34, 0.69), Vector3(-0.1, 1.09, -3.48))
	await _room_view("pantry", 47, Vector3(-0.65, 1.27, -0.62), Vector3(-1.15, 1.02, -3.40))
	await _room_view("cupboards", 48, Vector3(-0.48, 1.52, -1.26), Vector3(1.05, 1.54, -3.82))
	await _room_view("side", 43, Vector3(-1.8, 1.41, -1.92), Vector3(1.91, 1.03, -1.65))
	await _room_view("sink", 44, Vector3(0.71, 1.65, -1.25), Vector3(2.15, 0.91, -1.74))
	await _room_view("drawers", 44, Vector3(0.48, 1.04, -1.56), Vector3(1.9, 0.59, -0.86))
	await _room_view("dining", 46, Vector3(-2.17, 1.38, 0.07), Vector3(-0.2, 0.59, 2.5))
	await _room_view("table", 39, Vector3(1.32, 1.31, 1.03), Vector3(-0.2, 0.66, 2.53))
	game.free()
	game = null
	await process_frame

func _room_view(label: String, angle: float, eye: Vector3, focus: Vector3) -> void:
	camera.fov = angle
	camera.look_at_from_position(KITCHEN + eye, KITCHEN + focus)
	await _photo(label)

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://kitchen_" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)
