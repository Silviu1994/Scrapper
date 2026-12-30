extends "res://tests/play_fixture.gd"

const OUT := "OLDPC-TEMP/new/benchtest/"

func run() -> void:
	var yard := (load("res://tools/garage_preview.tscn") as PackedScene).instantiate()
	yard.interactive = false
	yard.yard_path = folder + "/yard.json"
	root.add_child(yard)
	game = yard.game
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	for tick in 20:
		await physics_frame
	player.set_physics_process(false)
	tool.set_physics_process(false)
	var part = parts["device_1/drawer_unit"]
	check(strip("device_1/drawer_unit"), "hold the drawer unit")
	player.global_position = Vector3(-19, 0.02, -82.6)
	look(Vector3(-19, 1.2, -80))
	await process_frame
	await process_frame
	_dump(part.bundle, 0)
	var group: Node = part.bundle.find_child("Drawers", true, false)
	print("group ", group, " eye-space front ", player.eyes.global_basis.inverse() * group.global_basis.z if group else Vector3.ZERO)
	await shot("held")
	finish()

func _dump(node: Node, depth: int) -> void:
	var extra := ""
	if node is Node3D:
		extra = " pos %s rot %s" % [node.position, node.rotation_degrees]
	if node is MultiMeshInstance3D:
		extra += " x%d" % node.multimesh.instance_count
	print("  ".repeat(depth), node.name, " ", node.get_class(), extra)
	for child in node.get_children():
		_dump(child, depth + 1)

func shot(label: String) -> void:
	player.show()
	game.hud.show()
	player.eyes.make_current()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print(OUT + label + ".png")
