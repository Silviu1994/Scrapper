extends "res://tests/play_fixture.gd"

# Sandbox-only views. The isolated teardown camera cannot show the pieces in
# the furnished house or verify the player's actual starting view.
func run() -> void:
	var scene := load(String(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
	game = scene.instantiate()
	game.interactive = false
	game.plot_path = slot
	root.add_child(game)
	player = game.player
	var start := player.global_position
	for tick in 12:
		await physics_frame
	check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, "Clear space to stand")
	var sofa := Vector3.ZERO
	var chairs := 0
	for part: ScrapComponent in game.town.parts.values():
		if part.data.get("key") == "sofa_frame":
			sofa = part.global_position
		elif part.data.get("key") == "armchair_frame":
			chairs += 1
	check(chairs == 2 and sofa != Vector3.ZERO, "One seating group in the family house")
	check(player.eyes.is_position_in_frustum(sofa), "Sofa in view at spawn")
	await _photo("arrival")
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	camera.fov = 56.0
	camera.look_at_from_position(sofa + Vector3(0, 0.99, 3.37), sofa + Vector3(0, 0.1, 0.55))
	await _photo("living_room")
	camera.fov = 48.0
	camera.look_at_from_position(sofa + Vector3(-1.04, 0.56, 1.77), sofa + Vector3(0.26, 0.03, 0.22))
	await _photo("upholstery")
	game.free()
	await process_frame
	finish()

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://seating_" + label + ".png")
	var result := root.get_texture().get_image().save_png(file)
	check(result == OK, file)
