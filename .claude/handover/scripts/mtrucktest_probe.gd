extends "res://tests/play_fixture.gd"
# Tester's probe: what each fastener goes into, what holds what, and pictures the testing mode lacks.
const Stand := preload("res://tests/mining_stand.gd")
const CarArt := preload("res://scripts/vehicles/car_art.gd")
const OUT := "OLDPC-TEMP/new/mtrucktest/"
const T := "device_1/"
const HOME := Vector3(0, 0, -72)
var stand: Node3D
var cam: Camera3D

func keys() -> Array:
	return Devices.recipe("mining_truck").assembly.map(func(e): return e.key)

func boxes(key: String) -> Array:
	var spec: Dictionary = line.catalog[T + key]
	var pose := Transform3D(spec.basis, spec.center)
	return CarArt.part_sections(spec).map(func(b): return pose * b)

func run() -> void:
	await restore()
	stand = Stand.place(game, "device_1", HOME, 0.0)
	await physics_frame
	await physics_frame
	var all := {}
	for k in keys():
		all[k] = boxes(k)
	print("--- FASTENERS: key n pos(truck) into | gap after own solid to next other part")
	for k in keys():
		var part: ScrapComponent = parts[T + k]
		for i in part.bolts.size():
			var head: Node3D = part.bolts[i]
			var p := head.global_position
			var into := -head.global_basis.z.normalized()
			# walk inward: find end of own solid, then first other part
			var own_end := -1.0
			var hit := {}
			for s in range(0, 140):
				var d := s * 0.005
				var q := p + into * d
				var in_own := false
				for b: AABB in all[k]:
					if b.grow(0.004).has_point(q):
						in_own = true
				if in_own:
					own_end = d
				for o in keys():
					if o == k or hit.has(o):
						continue
					for b: AABB in all[o]:
						if b.grow(0.004).has_point(q):
							hit[o] = d
			var good := []
			for o in hit:
				if own_end >= 0 and hit[o] <= own_end + 0.035:
					good.append("%s@%.3f" % [o, hit[o]])
			var later := []
			for o in hit:
				if not (own_end >= 0 and hit[o] <= own_end + 0.035):
					later.append("%s@%.3f" % [o, hit[o]])
			print("B %s %d pos=%s dir=%s own_to=%.3f INTO=%s far=%s" % [k, i + 1, (p - HOME).snapped(Vector3.ONE * 0.01), into.snapped(Vector3.ONE), own_end, good, later.slice(0, 3)])
	print("--- TOUCHES (within 1 cm)")
	for k in keys():
		var t := []
		for o in keys():
			if o == k:
				continue
			var yes := false
			for a: AABB in all[k]:
				for b: AABB in all[o]:
					if a.grow(0.005).intersects(b.grow(0.005)):
						yes = true
			if yes:
				t.append(o)
		print("T %s : %s" % [k, t])
	print("--- car meshes whose own material is neither paint nor glass")
	var rec: ModularObject = Devices.recipe("car")
	var cat := {}
	rec.mount(cat, "probe_car", Vector3(20, 0, -72), 0.0)
	game.town.sync_frame("probe_car", cat)
	await physics_frame
	var Mesh3 := load("res://scripts/vehicles/car_mesh.gd")
	var odd := 0
	for id in cat:
		var part: ScrapComponent = parts.get(id)
		if not part:
			continue
		for node: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			var own := node.material_override as ShaderMaterial
			if own and own != Mesh3.material(true) and own != Mesh3.material(false) and own.get_shader_parameter("paint") == null:
				print("CAR ", id, " ", node.name)
				odd += 1
	print("CAR odd ", odd)
	if DisplayServer.get_name() != "headless":
		await pictures()
	finish()

func shot(label: String, eye: Vector3, target: Vector3, fov := 70.0) -> void:
	game.hud.hide()
	cam.fov = fov
	cam.look_at_from_position(HOME + eye, HOME + target)
	cam.make_current()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")

func only(hidden: Array) -> void:
	for k in keys():
		parts[T + k].visible = not k in hidden

func pictures() -> void:
	root.size = Vector2i(1280, 720)
	cam = Camera3D.new()
	root.add_child(cam)
	var cab_open := ["roof", "windscreen", "door_l", "door_r"]
	# driver's place, everything on
	await shot("cab_inside", Vector3(0.0, 2.0, 1.85), Vector3(0.4, 1.3, 2.9), 90)
	only(cab_open)
	await shot("cab_open_above", Vector3(2.6, 3.6, 4.4), Vector3(0, 1.3, 2.3), 60)
	await shot("seat_front", Vector3(1.0, 2.2, 3.0), Vector3(0.62, 1.4, 2.2), 55)
	only(["roof"])
	await shot("roof_off", Vector3(3.0, 3.2, 5.0), Vector3(0, 1.7, 2.6), 55)
	var bed := ["tailgate", "bed_side_l", "bed_side_r", "headboard", "floor_front", "floor_mid", "floor_rear"]
	only(bed)
	await shot("rear_guards_no_bed", Vector3(3.6, 1.5, -4.6), Vector3(0.9, 1.1, -2.0), 55)
	only(bed + ["tyre_rl", "rim_rl", "tyre_rr", "rim_rr", "tyre_fl", "rim_fl"])
	await shot("guards_no_wheels", Vector3(4.6, 1.3, 0.3), Vector3(0.9, 1.0, 0.0), 75)
	only([])
	await shot("tailgate_inside", Vector3(0.0, 3.3, -1.2), Vector3(0, 1.9, -3.45), 75)
	stand.set_height(1.45)
	await physics_frame
	var belly := ["belly_front", "belly_rear"]
	only(belly)
	await shot("under_packs", Vector3(1.2, 1.5, -1.9), Vector3(0, 2.2, 0.2), 70)
	only(belly + ["cover_front", "cover_rear"])
	await shot("under_front_motor", Vector3(0.2, 1.3, 0.9), Vector3(0, 2.15, 2.35), 65)
	only(belly + ["cover_front", "motor_front"])
	await shot("under_front_axle_bare", Vector3(0.1, 1.3, 1.1), Vector3(0, 2.2, 2.35), 65)
	await shot("front_axle_level", Vector3(0.0, 2.25, 0.6), Vector3(0, 2.1, 2.35), 55)
	only([])
	stand.set_height(0.0)
	await physics_frame
	# what a carried load looks like
	for k in ["tyre_fl", "nose", "bed_side_l", "rim_fl"]:
		await restore()
		stand = Stand.place(game, "device_1", HOME, 0.0)
		await physics_frame
		cam = Camera3D.new()
		root.add_child(cam)
		if not strip(T + k):
			print("could not strip ", k)
			continue
		player.global_position = HOME + Vector3(6.0, 0.01, 4.0)
		player.rotation.y = PI / 3
		player.eyes.rotation.x = -0.15
		player.eyes.make_current()
		game.hud.show()
		for i in 30:
			await physics_frame
			tool.scan(1.0 / 60.0)
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT + "carry_" + k + ".png")
	await restore()
