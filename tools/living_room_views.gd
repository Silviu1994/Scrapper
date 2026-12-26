extends "res://tests/testing_mode.gd"

# Use the sandbox's Play.cmd start before testing each piece on the empty plot.
func run() -> void:
	if DisplayServer.get_name() != "headless":
		await _living_room()
	await super.run()

func _living_room() -> void:
	var scene := load(String(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
	game = scene.instantiate()
	game.interactive = false
	game.plot_path = folder + "/living_room.json"
	root.add_child(game)
	player = game.player
	var start := player.global_position
	for tick in 12:
		await physics_frame
	check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, "Clear living room start")
	var table := Vector3.ZERO
	var cabinet := Vector3.ZERO
	var shelves: Array[Vector3] = []
	for part: ScrapComponent in game.town.parts.values():
		match part.data.get("key"):
			"top":
				if part.data.object_title == "Low table":
					table = part.data.origin
			"tv_box":
				cabinet = part.data.origin
			"bookshelf_frame":
				shelves.append(part.data.origin)
	check(table != Vector3.ZERO and cabinet != Vector3.ZERO and shelves.size() == 2, "Table, TV cabinet and both bookcases in the house")
	check(player.eyes.is_position_in_frustum(table + Vector3.UP * 0.4), "Coffee table in view at spawn")
	await _photo("arrival")
	player.hide()
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	# Stay in front of the television for the low views of the walnut top.
	await _room_view("seating", 56, table + Vector3(0, 1.36, 2.13), table + Vector3(0, 0.43, -0.57))
	await _room_view("coffee_table", 40, table + Vector3(-0.74, 0.78, 1.11), table + Vector3(0, 0.23, 0))
	await _room_view("tv_corner", 42, cabinet + Vector3(-0.79, 1.21, -2.29), cabinet + Vector3(-0.52, 0.32, 0))
	await _room_view("tv_cabinet", 39, cabinet + Vector3(-0.77, 0.75, -1.50), cabinet + Vector3(-0.03, 0.25, -0.08))
	if shelves.size() == 2:
		var middle := (shelves[0] + shelves[1]) * 0.5
		await _room_view("bookshelves", 49, middle + Vector3(2.42, 1.17, 0.83), middle + Vector3(0, 0.88, 0))
		await _room_view("books", 45, middle + Vector3(1.11, 1.17, -0.29), middle + Vector3(0, 1.02, 0.02))
	game.free()
	game = null
	await process_frame

func _room_view(label: String, angle: float, eye: Vector3, focus: Vector3) -> void:
	camera.fov = angle
	camera.look_at_from_position(eye, focus)
	await _photo(label)

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://living_" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)
