extends SceneTree
# Before and after pictures of the dust, from the same spot at the same moment.
const Layout := preload("res://scripts/factory/truck_layout.gd")
const OUT := "OLDPC-TEMP/old/"
var game: Node
var camera: Camera3D
var crawler: Node3D
var drift: CPUParticles3D
var haze: ShaderMaterial
var now: Shader
var before := Shader.new()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	before.code = FileAccess.get_file_as_string(OUT + "dust_old.gdshader")
	for panels: int in [3, 7]:
		await _open("res://scenes/plot.tscn", panels)
		var cab := Layout.cab_start(panels)
		var front := Layout.front(panels)
		var door := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
		for side_door: SideDoor in crawler.side_doors:
			side_door.snap(true)
		var rows: Array = [["length7", 45.0, Vector3(-29, 2.0, front * 0.5), Vector3(0, 0.7, front * 0.5), Vector3(-4.0, 0.8, front * 0.5)],
				["length7_corner", 55.0, Vector3(-12, 2.0, -5.0), Vector3(-2, 1.0, 9), Vector3(-3.8, 0.8, 7)]]
		if panels == 3:
			# Name, view, and where the one big puff hangs in front of it.
			rows = [["ramp", 40.0, Vector3(0.3, 1.6, -11.0), Vector3(0, 1.2, 1), Vector3(0, 1.0, -3.0)],
					["windshield", 45.0, Vector3(0.8, 1.9, front + 8.0), Vector3(0, 1.6, front), Vector3(0, 1.5, front + 2.5)],
					["house_door", 45.0, Vector3(-9.0, 1.4, door - 0.5), Vector3(-2.6, 1.0, door), Vector3(-4.5, 1.0, door)],
					["cab_floor", 80.0, Vector3(-0.1, 2.45, cab + 1.2), Vector3(0, 0.2, door + 0.2)]]
		for row: Array in rows:
			if row.size() > 4:
				_one_puff(crawler.to_global(row[4]))
			else:
				_drift_again()
			for i in 20:
				await process_frame
			drift.speed_scale = 0.0
			await _trio(row[0], row[1], row[2], row[3])
		game.free()
		await process_frame
	quit()

var kept := {}

# Still puffs, all where they are wanted.
func _one_puff(at: Vector3) -> void:
	drift.speed_scale = 1.0
	drift.global_position = at
	drift.emission_box_extents = Vector3(0.4, 0.2, 0.1)
	drift.initial_velocity_min = 0.0
	drift.initial_velocity_max = 0.01
	drift.amount = 14
	drift.restart()

func _drift_again() -> void:
	drift.speed_scale = 1.0
	drift.restart()

func _open(scene: String, panels: int) -> void:
	var path := "user://dust-shots-%d.json" % Time.get_ticks_usec()
	preload("res://scripts/salvage/plot_layout.gd").new().save(path)
	game = load(scene).instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	var sections := Layout.SMALL.duplicate(true)
	while sections.size() < panels:
		sections.append({})
	game.get_node("Crawler").sections = sections
	root.add_child(game)
	current_scene = game
	await physics_frame
	await physics_frame
	game.player.set_physics_process(false)
	game.player.hide()
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	crawler = game.get_node("Crawler")
	drift = game.sites.find_child("WindblownDust", true, false)
	haze = (drift.mesh as QuadMesh).material
	now = haze.shader
	drift.use_fixed_seed = true
	drift.seed = 11
	drift.restart()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".sol")

func _trio(label: String, fov: float, from: Vector3, to: Vector3) -> void:
	camera.fov = fov
	camera.look_at_from_position(crawler.to_global(from), crawler.to_global(to))
	for state: String in ["before", "after", "nodust"]:
		haze.shader = before if state == "before" else now
		drift.visible = state != "nodust"
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var file := OUT + "dustfix_%s_%s.png" % [label, state]
		root.get_texture().get_image().save_png(file)
		print(file)
