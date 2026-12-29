extends "res://tests/play_fixture.gd"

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
	var legs: ScrapComponent = parts["device_1/legs"]
	var inv: Transform3D = legs.shell.global_transform.affine_inverse()
	for node: Node in legs.shell.find_children("*", "GeometryInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh:
			var box := inv * mesh.global_transform * mesh.get_aabb()
			print("legs mesh ", box.position, " ", box.end)
	var part: ScrapComponent = parts["device_1/drawer_unit"]
	check(strip("device_1/drawer_unit"), "hold the drawer unit")
	await process_frame
	var eyes: Basis = player.eyes.global_basis.inverse()
	print("tool ", tool.basis, " hand ", game.town.hand.transform)
	print("bundle ", eyes * part.bundle.global_basis, " shell ", part.shell.transform)
	var group: Node3D = part.bundle.find_child("Drawers", true, false)
	print("group ", group.basis if group else null, " front ", eyes * group.global_basis.z if group else Vector3.ZERO)
	finish()
