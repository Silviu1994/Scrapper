extends SceneTree
# Tester's extra views, a pocket sweep and frame rates of the bay beside the old Sol yard.
const DEPOT := preload("res://tools/sol_depot_preview.tscn")
const YARD := preload("res://tools/sol_base_preview.tscn")
const Layout := preload("res://scripts/factory/truck_layout.gd")
const OUT := "OLDPC-TEMP/new/baytest/"

class Stop extends Logger:
	func _log_error(_f: String, _file: String, _line: int, code: String, rationale: String, _n: bool,
			_t: int, _b: Array[ScriptBacktrace]) -> void:
		if "create buffer" in code + rationale:
			printraw("Out of graphics memory, stopping.\n")
			OS.kill(OS.get_process_id())

var game: Node
var player: FirstPersonController
var cam: Camera3D
var crawler: Node3D
var tmp := ""

func _initialize() -> void:
	run.call_deferred()

func open(scene: PackedScene) -> void:
	tmp = "user://baytest-%d" % Time.get_ticks_usec()
	game = scene.instantiate()
	game.interactive = false
	game.plot_path = tmp + ".json"
	game.save_path = tmp + ".sol"
	root.add_child(game)
	for i in 4:
		await physics_frame
	player = game.player
	player.set_physics_process(false)
	crawler = game.get_node("Crawler")
	cam = Camera3D.new()
	game.add_child(cam)

func shut() -> void:
	for f in [tmp + ".sol", tmp + ".json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	game.free()
	await process_frame

func save_png(label: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")

func shot(label: String, from: Vector3, to: Vector3, fov := 75.0) -> void:
	cam.make_current()
	player.hide()
	game.hud.hide()
	cam.fov = fov
	cam.look_at_from_position(from, to)
	await save_png(label)

func local(label: String, from: Vector3, to: Vector3, fov := 75.0) -> void:
	await shot(label, crawler.to_global(from), crawler.to_global(to), fov)

# What the player sees, with the HUD, standing at `feet` and aiming at `point`.
func aim(label: String, feet: Vector3, point: Vector3) -> void:
	player.show()
	game.hud.show()
	player.global_position = feet
	await physics_frame
	var delta := point - player.eyes.global_position
	player.rotation.y = atan2(-delta.x, -delta.z)
	player.eyes.rotation.x = asin(delta.normalized().y)
	player.eyes.make_current()
	player.tool.scan(0)
	await physics_frame
	player.tool.scan(0)
	game.hud.queue_redraw()
	var t = player.tool.target
	print("AIM ", label, " target=", t.name if t else "none", " title=", t.title if t is Station else "")
	await save_png(label)

func sweep(height: float, label: String) -> void:
	var capsule := player.collider.shape as CapsuleShape3D
	var keep := capsule.height
	capsule.height = height
	player.collider.position.y = height * 0.5
	await physics_frame
	var b: Rect2 = game.map.boards()
	var step := 0.2
	var nx := int(b.size.x / step)
	var nz := int(b.size.y / step)
	var shape := CapsuleShape3D.new()
	shape.radius = capsule.radius - 0.01
	shape.height = height - 0.02
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = player.collision_mask
	q.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var free := {}
	for i in nx:
		for j in nz:
			var at := Vector3(b.position.x + (i + 0.5) * step, 0.03, b.position.y + (j + 0.5) * step)
			q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * height * 0.5)
			if space.intersect_shape(q, 1).is_empty():
				free[Vector2i(i, j)] = at
	var seen := {}
	var regions := []
	for start: Vector2i in free:
		if start in seen:
			continue
		var queue := [start]
		seen[start] = true
		var region := []
		while queue:
			var c: Vector2i = queue.pop_back()
			region.append(c)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := c + d
				if n in free and n not in seen and not player.test_move(Transform3D(player.global_basis, free[c]), free[n] - free[c]):
					seen[n] = true
					queue.append(n)
		regions.append(region)
	regions.sort_custom(func(x, y): return x.size() > y.size())
	print("SWEEP ", label, " free=", free.size(), " regions=", regions.size())
	for r in range(1, mini(regions.size(), 12)):
		var local_at: Vector3 = crawler.to_local(free[regions[r][0]])
		print("  pocket cells=", regions[r].size(), " world=", free[regions[r][0]], " truck=", local_at)
	# Cells under the truck's footprint that are free: where one could creep in.
	var under := []
	for c: Vector2i in regions[0]:
		var p: Vector3 = crawler.to_local(free[c])
		if absf(p.x) < 2.6 and p.z > 0.3 and p.z < Layout.front(3) - 0.3:
			under.append(p)
	print("  reachable under the truck: ", under.size(), " e.g. ", under.slice(0, 5))
	capsule.height = keep
	player.collider.position.y = keep * 0.5

func fps(label: String) -> void:
	for i in 60:
		await process_frame
	var from := Time.get_ticks_usec()
	var frames := 0
	while Time.get_ticks_usec() - from < 4000000:
		await process_frame
		frames += 1
	var others := []
	OS.execute("powershell", ["-NoProfile", "-Command", "@(Get-Process Godot* -ErrorAction SilentlyContinue).Count"], others)
	print("FPS %s: %.1f  draws=%d prims=%d objects=%d godot_processes=%s" % [label,
		frames / ((Time.get_ticks_usec() - from) / 1000000.0),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		str(others[0]).strip_edges()])

func arrive_fps(label: String) -> void:
	player.show()
	game.hud.show()
	player.global_position = game.map.arrival
	player.rotation = Vector3(0, deg_to_rad(game.map.arrival_yaw), 0)
	player.eyes.rotation = Vector3.ZERO
	player.eyes.make_current()
	await fps(label + " on arrival")

func run() -> void:
	OS.add_logger(Stop.new())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	await open(DEPOT)
	var cab := Layout.cab_start(3)
	var door := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	var b: Rect2 = game.map.boards()
	var mid: float = game.map.center.y

	# Cards and prompts as the player meets them.
	var rear := crawler.to_global(Vector3(-2.5, 0.2, -0.085))
	await aim("aim_finish_button", crawler.to_global(Vector3(-2.6, -1.06, -1.5)), rear)
	for title in ["LadderStand", "WorktableStand", "CartStand"]:
		var stand := crawler.get_node(title) as Node3D
		var at := stand.global_position + stand.global_basis.z * 1.8
		await aim("aim_" + title, Vector3(at.x, 0.02, at.z), stand.global_position + Vector3.UP * 0.7)
	var radio: Vector3 = crawler.radio_spot()
	await aim("aim_radio", crawler.to_global(Vector3(radio.x * 0.3, 0.02, radio.z)), crawler.to_global(radio))
	await aim("aim_door_shut", crawler.to_global(Vector3(-0.8, 0.02, door)), crawler.to_global(Vector3(-2.4, 1.0, door)))

	for d: SideDoor in crawler.side_doors:
		d.snap(true)
	await physics_frame
	await local("out_house_door", Vector3(-1.6, 1.65, door), Vector3(-7, 0.0, door))
	await local("out_far_door", Vector3(1.6, 1.65, door), Vector3(7, 0.0, door))
	await local("on_house_steps_aft", Vector3(-3.3, 1.2, door - 0.2), Vector3(-4.5, 0.2, -8))
	await local("on_far_steps_fore", Vector3(3.3, 1.2, door), Vector3(4.5, 0.4, 14))
	await local("ramp_top_out", Vector3(0, 1.62, -0.3), Vector3(0, -0.5, -9))
	await local("ramp_top_left", Vector3(0, 1.62, -0.6), Vector3(9, 0.0, -5))
	await local("ramp_top_right", Vector3(0, 1.62, -0.6), Vector3(-9, 0.0, -5))
	var e := 1.65
	await shot("fence_north_east", Vector3(b.position.x + 1, e, b.position.y + 0.6), Vector3(b.end.x, 1.0, b.position.y + 0.6))
	await shot("fence_south_east", Vector3(b.position.x + 1, e, b.end.y - 0.6), Vector3(b.end.x, 1.0, b.end.y - 0.6))
	await shot("fence_north_west", Vector3(b.end.x - 1, e, b.position.y + 0.6), Vector3(b.position.x, 1.0, b.position.y + 0.6))
	await shot("fence_south_west", Vector3(b.end.x - 1, e, b.end.y - 0.6), Vector3(b.position.x, 1.0, b.end.y - 0.6))
	await shot("fence_west", Vector3(b.position.x + 0.6, e, b.position.y + 1), Vector3(b.position.x + 0.6, 1.0, b.end.y))
	await shot("fence_east", Vector3(b.end.x - 0.6, e, b.position.y + 1), Vector3(b.end.x - 0.6, 1.0, b.end.y))
	# Straight out through each corner, level.
	await shot("corner_nw", Vector3(b.position.x + 2, e, b.position.y + 2), Vector3(b.position.x - 8, e, b.position.y - 8), 90)
	await shot("corner_sw", Vector3(b.position.x + 2, e, b.end.y - 2), Vector3(b.position.x - 8, e, b.end.y + 8), 90)
	await shot("corner_ne", Vector3(b.end.x - 2, e, b.position.y + 2), Vector3(b.end.x + 8, e, b.position.y - 8), 90)
	await shot("corner_se", Vector3(b.end.x - 2, e, b.end.y - 2), Vector3(b.end.x + 8, e, b.end.y + 8), 90)

	# Pockets, doors open with their steps out and then shut.
	for d: SideDoor in crawler.side_doors:
		print("door progress ", d.progress)
	await sweep(player._standing_height, "standing, doors open")
	await sweep(player.crouch_height, "crouched, doors open")
	for d: SideDoor in crawler.side_doors:
		d.snap(false)
	await physics_frame
	await sweep(player.crouch_height, "crouched, doors shut")

	# Frame rates.
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await arrive_fps("depot")
	cam.make_current()
	player.hide()
	cam.fov = 75
	cam.look_at_from_position(crawler.to_global(Vector3(0.74, 1.62, cab + 3.1)), crawler.to_global(Vector3(0.6, 1.4, cab + 10)))
	await fps("depot at the wheel")
	await arrive_fps("depot again")
	var works := game.get_node("SiteManager/Scenery") as Node3D
	works.hide()
	await arrive_fps("depot without the works")
	works.show()
	var suns := game.find_children("*", "DirectionalLight3D", true, false)
	for s: DirectionalLight3D in suns:
		s.shadow_enabled = false
	await arrive_fps("depot without sun shadows")
	for s: DirectionalLight3D in suns:
		s.shadow_enabled = true
	crawler.hide()
	await arrive_fps("depot without the truck")
	crawler.show()
	await shut()
	await open(YARD)
	await arrive_fps("old Sol yard")
	print("yard doors locked: ", crawler.side_doors.map(func(d): return d.locked))
	DisplayServer.window_set_size(Vector2i(1600, 900))
	b = game.map.boards()
	var gz: float = game.map.gate_middle()
	await shot("yard_gate_inside", Vector3(b.end.x - 9, 2.2, gz - 5), Vector3(b.end.x, 1.0, gz))
	await shot("yard_gate_outside", Vector3(b.end.x + 10, 3.0, gz + 9), Vector3(b.end.x, 1.0, gz))
	await shut()
	quit()
