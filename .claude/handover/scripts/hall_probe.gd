extends "res://tests/play_fixture.gd"

func run() -> void:
	spare_tools = []
	await restore()
	var hall = load("res://data/halls/tall_hall.tres")
	hall.stand(game, Vector2i(1, 2), 3)
	var pose: Transform3D = game.plot.pose(game.plot.items.size() - 1)
	await physics_frame
	await physics_frame
	for spot: Vector2 in [Vector2(0, 6), Vector2(6, 0), Vector2(-6, 0), Vector2(0, -6)]:
		var out := Vector3(signf(spot.x), 0, signf(spot.y))
		var placed := place_ladder(pose * (Vector3(spot.x, 0, spot.y) + out * 1.8), pose * (Vector3(spot.x, 0, spot.y) + out * 0.2) + Vector3.UP)
		var ladder: Ladder = game.town.ladder
		var mounted := placed and mount_ladder()
		print("PROBE ", spot, " placed=", placed, " mounted=", mounted, " form=", ladder.form, " rise=", ladder.rise, " run=", ladder.run, " foot_local=", pose.affine_inverse() * ladder.global_position)
		for h: float in [ladder.rise - 0.1, ladder.rise - 0.05, ladder.rise]:
			var shape := CapsuleShape3D.new()
			shape.radius = 0.28
			shape.height = 1.74
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = shape
			q.transform = Transform3D(Basis.IDENTITY, ladder.stand_point(h) + Vector3.UP * 0.91)
			q.collision_mask = 3
			q.exclude = [ladder.get_rid(), player.get_rid()]
			var hits := player.get_world_3d().direct_space_state.intersect_shape(q, 8)
			print("PROBE   h=", h, " feet_local=", pose.affine_inverse() * ladder.stand_point(h), " hits=", hits.map(func(d):
				var c = d.collider
				return [c.data.get("id", c.name), c.data.get("key", ""), pose.affine_inverse() * c.global_position, c.data.size] if c is ScrapComponent else [str(c)]))
		put_ladder_back()
	quit()
