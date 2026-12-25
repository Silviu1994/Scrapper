extends "res://tests/play_fixture.gd"

const PLOT := preload("res://scenes/plot.tscn")
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const WALL := "plot_000_wall_front_2"

func run() -> void:
	var layout := PlotLayout.new()
	check(layout.place({"key": "frame", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE}),
		"Prepare a 6 m bay for a salvaged wall sheet")
	if failures:
		finish()
		return
	layout.items[0].fittings["front:2:0"] = "panel"
	var model := layout.catalog()
	var plot_slot := folder + "/plot.json"
	check(model.has(WALL) and layout.save(plot_slot).is_empty(), "Save the isolated fitted wall fixture")
	if failures:
		finish()
		return
	await restore()
	await feed_wall(model[WALL], "First Block")
	await restore(PLOT, plot_slot)
	await feed_wall(model[WALL], "My Plot")
	finish()

func feed_wall(spec: Dictionary, mode: String) -> void:
	state.set_physics_process(false)
	var town: ScrapTown = game.town
	var crawler: Node3D = town.crawler
	var grinder := crawler.get_node("Shredder") as ProcessingStation
	var smelter := crawler.get_node("Smelter") as Station
	var approach := machine_approach(grinder)
	var ramp := crawler.to_global(Vector3(0, -1.06, -5.2))
	var loose_point := crawler.to_global(Vector3(0, -0.65, -7.3))
	line.catalog[WALL] = spec.duplicate(true)
	for index in spec.bolts:
		line.turn(WALL, index, 10.0, loose_point)
	check(line.detached(WALL) and ScrapLine.scrap_for(spec) == 40, mode + " releases a 40-scrap wall sheet")
	if not line.detached(WALL):
		return
	check(line.pick_up(WALL) and line.drop_at(loose_point), mode + " stages the sheet as a dropped load")
	if not parts.has(WALL):
		town._spawn(WALL)
	# Stage the same loose sheet near the shredder in both scenes. A newly
	# spawned ready part otherwise remains mounted at its catalog position.
	town._release(parts[WALL], loose_point)
	player.global_position = ramp
	await physics_frame
	await physics_frame
	var part: ScrapComponent = parts[WALL]
	check(part.shell.basis.get_scale().is_equal_approx(Vector3.ONE)
		and part.loose_size().length() >= 3.0,
		mode + " keeps the released wall sheet full size with matching pickup bounds")
	look(part.global_position)
	press_e()
	check(line.held == WALL, mode + " picks up the sheet with E")
	if line.held != WALL:
		return
	check(part.shell.basis.get_scale().is_equal_approx(Vector3.ONE),
		mode + " keeps the wall sheet full size while carried")
	check(await walk_to(Vector2(approach.x, approach.z)) and player.is_on_floor()
		and player.position.y < 0.1, mode + " reaches the shredder from the yard")
	look(machine_target(grinder))
	press_e()
	var visual := grinder.inlet.get_node_or_null("FeedLoad") as Node3D
	check(tool.target == grinder and line.shredding == WALL and line.held.is_empty() and visual != null,
		mode + " loads the exterior bed with E")
	if visual == null:
		return
	var loaded := visual_bounds(grinder, visual)
	var sheet := visual.get_child(0) as Node3D
	var long_axis := sheet.global_basis.y.normalized()
	check(loaded.size.x >= 2.95 and loaded.size.z >= 0.95 and loaded.size.z <= 1.05
		and loaded.size.y < 0.2 and loaded.position.x >= 0.0
		and visual.basis.get_scale().is_equal_approx(Vector3.ONE)
		and absf(long_axis.dot(grinder.global_basis.x.normalized())) > 0.999,
		mode + " aligns the full-size 3 m sheet lengthwise on startup: " + str(loaded))
	check(uses_roller_cut(grinder, visual), mode + " clips every visible feed surface at the roller plane")
	var aisle := machine_approach(smelter)
	check(await walk_ramp(ramp, aisle) and line.shredding == WALL,
		mode + " walks up the ramp while the full sheet occupies the feed bed")
	check(await walk_to(Vector2(ramp.x, ramp.z)) and await walk_to(Vector2(approach.x, approach.z))
		and player.position.y < 0.1, mode + " walks back down to the loaded feed")
	var previous_x := loaded.position.x
	var contained := true
	for fraction: float in [0.0, 0.15, 0.35, 0.55, 0.75, 0.9]:
		if fraction > 0.0:
			line.advance((fraction - line.shred_fraction) / line.shred_rate)
		await process_frame
		await process_frame
		if not is_instance_valid(visual):
			check(false, mode + " keeps the sheet visible during the sampled feed cycle")
			return
		var bounds := visual_bounds(grinder, visual)
		contained = (contained and bounds.position.z >= -0.81 and bounds.end.z <= 0.81
			and bounds.position.y >= -0.23 and bounds.end.y <= 0.89 and bounds.end.x <= 3.32
			and bounds.position.x <= previous_x + 0.01)
		previous_x = bounds.position.x
	check(contained and previous_x < 0.0, mode + " feeds through the roller opening without crossing the bed guides")
	var before := int(state.refined.metal)
	line.advance(10.0)
	await process_frame
	check(line.shredding.is_empty() and line.output == 40 and not is_instance_valid(visual),
		mode + " clears the physical feed and pays exactly 40 scrap")
	look(machine_target(grinder))
	press_e()
	check(line.shreds == 40 and line.output == 0, mode + " collects the complete batch outside")
	check(await walk_ramp(ramp, aisle), mode + " carries the batch up the ramp to the smelter")
	look(machine_target(smelter))
	press_e()
	line.advance(30.0)
	check(state.refined.metal == before + 2 and line.pending == 0 and line.scrap_remainder == 0
		and line.shreds == 0 and not line.pick_up(WALL), mode + " smelts two ingots from the sheet once")

func walk_ramp(base: Vector3, aisle: Vector3) -> bool:
	return (await walk_to(Vector2(base.x, base.z)) and await walk_to(Vector2(aisle.x, aisle.z))
		and player.position.y > 1.0 and player.is_on_floor())

func visual_bounds(grinder: ProcessingStation, visual: Node3D) -> AABB:
	var combined := AABB()
	var to_station := grinder.global_transform.affine_inverse()
	for geometry in visible_meshes(visual):
		var bounds: AABB = (to_station * geometry.global_transform) * geometry.get_aabb()
		if bounds.has_volume():
			combined = combined.merge(bounds) if combined.has_volume() else bounds
	# DummyRenderer returns zero-sized MultiMesh AABBs. Still measure the
	# load's actual stage translation against the authored occupied space.
	if not combined.has_volume():
		combined = grinder.feed_bounds
		combined.position += visual.position + grinder.inlet.position
	return combined

func visible_meshes(visual: Node3D) -> Array[GeometryInstance3D]:
	var result: Array[GeometryInstance3D] = []
	for geometry: GeometryInstance3D in visual.find_children("*", "GeometryInstance3D", true, false):
		if geometry.is_visible_in_tree() and (geometry is MeshInstance3D or geometry is MultiMeshInstance3D):
			result.append(geometry)
	return result

func uses_roller_cut(grinder: ProcessingStation, visual: Node3D) -> bool:
	var normal := grinder.global_basis.x.normalized()
	var roller := grinder.to_global(Vector3(ProcessingStation.CUT_PLANE_X, 0, 0))
	var expected := Vector4(normal.x, normal.y, normal.z, -normal.dot(roller))
	var materials: Array[Material] = []
	for geometry in visible_meshes(visual):
		if geometry.material_override:
			materials.append(geometry.material_override)
		elif geometry is MeshInstance3D:
			for index in geometry.mesh.get_surface_count():
				materials.append(geometry.get_active_material(index))
		elif geometry is MultiMeshInstance3D:
			var mesh: Mesh = geometry.multimesh.mesh
			for index in mesh.get_surface_count():
				materials.append(mesh.surface_get_material(index))
	for material in materials:
		var clipped := material as ShaderMaterial
		if not clipped or clipped.get_shader_parameter("clip_plane") != expected:
			return false
	return not materials.is_empty()
