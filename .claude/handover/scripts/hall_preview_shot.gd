extends SceneTree

# Opens what tools/Mine hall.cmd opens and photographs what the player sees on arriving.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game: Node = load("res://tools/mine_hall_preview.tscn").instantiate()
	game.interactive = false
	root.add_child(game)
	for i in 30:
		await physics_frame
	var player: Node3D = game.player
	print("SHOT parts=%d on_floor=%s at=%s plot_path='%s' save_path='%s'" % [game.town.parts.size(), player.is_on_floor(), player.global_position, game.plot_path, game.save_path])
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("OLDPC-TEMP/old/hall_arrival.png")
	quit()
