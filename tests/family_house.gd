extends "res://tests/play_fixture.gd"

# The empty Family house: placed from the Buildings menu, walked into, saved and stripped to the ground.
const HOUSE := "family_house"
const DOOR := "plot_000_door_front_8"
const PORCH := "plot_000_porch_"
const Platform := preload("res://scripts/sites/platform.gd")
const RoomFloor := preload("res://scripts/sites/room_floor.gd")
const BACK_DOOR := "plot_000_door_rear_9"
var at: Transform3D
var burned: Array[String] = []

func run() -> void:
	_library()
	_place()
	await restore()
	at = game.plot.pose(0)
	await _saved()
	_decor()
	_coat_rack()
	_bathroom_wall()
	_frame_edit()
	_radiators()
	_indoor_ac()
	await _door()
	_porch_order()
	await _walk_up()
	await _use_back_door()
	await _gable()
	await _take_apart()
	finish()

# Library rooms go into any house as they are.
func _library() -> void:
	var bedroom: Room = load("res://data/rooms/bedroom.tres")
	var living: Room = load("res://data/rooms/living_room.tres")
	var small := HousePlan.new()
	small.rooms = [{"room": bedroom, "at": Vector2i(0, 0)}, {"room": bedroom, "at": Vector2i(0, 6)},
			{"room": living, "at": Vector2i(6, 0)}] as Array[Dictionary]
	var doors := small.fittings.values().filter(func(kind: String) -> bool: return kind.begins_with("door"))
	check(small.validation_error().is_empty() and Vector2i(small.width, small.depth) == Vector2i(2, 2)
		and doors.size() == 2 and small.furnishings().size() == bedroom.furnishings.size() * 2 + living.furnishings.size(),
		"Three of the rooms make a smaller house")

func _place() -> void:
	var layout := PlotLayout.new()
	var item := {"key": HOUSE, "cell": Vector2i(4, 7), "turn": 2, "size": layout.recipes[HOUSE].size}
	check(layout.recipes[HOUSE].group == "Buildings" and layout.place(item), "Place the Family house")
	check(layout.items[0].key == "frame" and layout.items[0].size == Vector2i(3, 2)
		and layout.bounds(layout.items[0]).size == Vector2i(6, 4), "It is an ordinary 18 x 12 m frame")
	layout.items[0].fittings.erase("front:0:0")
	check(layout.recipes[HOUSE].source.fittings.has("front:0:0"), "Changing a placed house leaves the menu entry whole")
	layout.undo()
	check(layout.items.is_empty() and layout.place(item) and layout.save(slot).is_empty(), "Undo, place again and save")

func _saved() -> void:
	var fittings: Dictionary = game.plot.items[0].fittings
	var windows := fittings.keys().filter(func(key: String) -> bool: return fittings[key] == "window_panel")
	windows.sort()
	check(windows.size() == 11, "Eleven windows after reloading: %d" % windows.size())
	var fasteners := 0
	for spec: Dictionary in line.catalog.values():
		fasteners += spec.bolts
	check(parts.size() == 440 and fasteners == 989, "440 loads and 989 fasteners: got %d and %d" % [parts.size(), fasteners])
	_house_surfaces()
	_lining()
	_insulation()
	await _siding()
	_redrawn()
	_back_door()
	_rooms()
	_hidden_frame()

func _house_surfaces() -> void:
	var clean := Geo.group(game, Vector3.ZERO, "CleanSurfaceCheck")
	for kind: String in ["lining", "siding", "wall", "roof", "slope", "ridge"]:
		var id: String = parts.keys().filter(func(key: String) -> bool: return line.catalog[key].kind == kind).front()
		var part: ScrapComponent = parts[id]
		var clean_spec := part.data.duplicate()
		clean_spec.weathered = false
		var body := ModularObject.build_art(clean, clean_spec)
		check(not _soiled_meshes(part.shell).is_empty() and _soiled_meshes(body).is_empty(),
			"Only the weathered %s carries house dirt" % kind)
		for child: Node in clean.get_children():
			child.free()
	var rug_id: String = parts.keys().filter(func(key: String) -> bool: return line.catalog[key].title == "Rug").front()
	var rug: ScrapComponent = parts[rug_id]
	var clean_rug := rug.data.duplicate()
	clean_rug.weathered = false
	var rug_copy := Geo.group(clean, Vector3.ZERO, "CleanRug")
	ModularObject.build_art(rug_copy, clean_rug)
	check(_soiled_meshes(rug.shell).size() > 1 and _soiled_meshes(rug_copy).is_empty(),
		"Muddy patches coat the weathered rug and its pattern, while the clean finish stays clear")
	# Room floors are part of the site. Clean mode keeps the same room finish and layout.
	RoomFloor.build(clean, game.plot, false)
	var floors := game.get_node("RoomFloors/House").get_children()
	var clean_floors := clean.get_node("RoomFloors/House").get_children()
	var matches := floors.size() == clean_floors.size() and not floors.is_empty()
	for i in mini(floors.size(), clean_floors.size()):
		var dusty: ShaderMaterial = floors[i].material_override
		var fresh: ShaderMaterial = clean_floors[i].material_override
		matches = matches and dusty.get_shader_parameter("weathered") and not fresh.get_shader_parameter("weathered") \
			and dusty.get_shader_parameter("light") == fresh.get_shader_parameter("light") \
			and floors[i].transform.is_equal_approx(clean_floors[i].transform)
	check(matches, "Clean boards and tiles keep their original finish without the dirt patches")
	clean.free()

func _soiled_meshes(root: Node3D) -> Array:
	return root.find_children("*", "MeshInstance3D", true, false).filter(
			func(mesh: MeshInstance3D) -> bool: return mesh.material_override and mesh.material_override.has_meta(&"house_dirt"))

func _rooms() -> void:
	var walls := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].title == "Inner wall")
	var doors := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].get("inner_door", false))
	check(doors.size() == 4 and walls.all(func(id: String) -> bool:
		return (line.catalog[id].requires.all(func(required: String) -> bool: return "_decor_" in required or required.ends_with("_jamb"))
			and line.waste_destination(id) == "Compactor")),
		"Four inner doors, and wooden walls that wait for their decor and jambs")
	check(parts["plot_000_rail_z_2_0_0"].data.requires.size() > 0, "A beam under a wall waits for the wall")
	var missed := []
	for id: String in doors:
		check(parts[id].bolts.size() == 3 and line.catalog[id].points[2].y == 0.0, "Three hinge bolts on " + id)
		for i in parts[id].bolts.size():
			if not sight(id, i):
				missed.append([id, i])
	check(missed.is_empty(), "Every inner door hinge bolt is reachable when closed: %s" % [missed])

# Indoors the frame is covered, and what covers it has to come off before it can be cut.
func _hidden_frame() -> void:
	var ids := parts.keys()
	var plates := ids.filter(func(id: String) -> bool: return line.catalog[id].kind == "roof")
	var rails := ids.filter(func(id: String) -> bool: return id.begins_with("plot_000_rail_") and not parts[id].data.ground)
	check(plates.all(func(id: String) -> bool: return line.catalog[id].get("ceiling", false))
		and rails.all(func(id: String) -> bool: return _waits_for_plate(id)),
		"Roof plates carry the ceiling and come off before any top beam")
	var heights := plates.map(_lowest)
	check(heights.min() > 2.84 and heights.max() < 2.87, "The ceiling hangs just over the lining: %.3f to %.3f above the floor" % [heights.min(), heights.max()])
	var covered := ids.filter(func(id: String) -> bool: return line.catalog[id].has("post_cover"))
	var posts := covered.map(func(id: String) -> Vector2:
		var part: ScrapComponent = parts[id]
		var spec: Dictionary = line.catalog[id]
		var at_post: Vector3 = part.global_transform * Vector3(spec.post_cover * (spec.size.x + 0.24) * 0.5, 0, 0)
		var local: Vector3 = at.affine_inverse() * at_post
		return Vector2(snappedf(local.x, 0.01), snappedf(local.z, 0.01)))
	check(posts.size() == 2 and Vector2(-3, 0) in posts and Vector2(3, 0) in posts,
		"Both posts inside the house are boxed in: %s" % [posts])
	var floor_top := preload("res://scripts/sites/room_floor.gd").TOP
	check(ids.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return not spec.get("ground", false) or spec.center.y - at.origin.y + spec.size.z * 0.5 < floor_top),
		"The floor covers every ground beam")
	var bare := BuildingBlueprint.new()
	bare.fittings = {"roof:0:0": "plate"}
	check(bare.expand().parts.all(func(part: Dictionary) -> bool: return not part.get("ceiling", false)),
		"A plain frame has no ceiling")

func _waits_for_plate(id: String) -> bool:
	return line.catalog[id].requires.any(func(required: String) -> bool:
		return line.catalog[required].kind == "roof" or (line.catalog[required].kind == "rail" and _waits_for_plate(required)))

func _lining() -> void:
	var boards := parts.keys().filter(func(id: String) -> bool: return id.begins_with("plot_000_lining"))
	var sheets := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "wall")
	check(boards.size() == 39 and sheets.all(func(id: String) -> bool:
		var sheet: Dictionary = line.catalog[id]
		return sheet.inner_cover[0] in boards and sheet.inner_cover[0] not in sheet.requires),
		"One of 39 lining panels covers the inner side of each wall sheet")
	check(boards.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return (line.waste_destination(id) == "Compactor" and _top_and_bottom(spec))),
		"Two screws near the top and two near the bottom, then the Burner")
	var inner := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "lining" and id not in boards)
	check(inner.size() > 0 and inner.all(func(id: String) -> bool: return _top_and_bottom(line.catalog[id])),
		"The %d boards of the inner walls are held the same way" % inner.size())
	var hidden := []
	for id: String in boards + inner:
		if line.catalog[id].requires.is_empty():
			for screw in 4:
				if not sight(id, screw):
					hidden.append([id, screw])
	check(hidden.is_empty(), "All four are in reach from inside the room: missed %s" % [hidden])
	var bare := BuildingBlueprint.new()
	check(bare.expand().parts.all(func(part: Dictionary) -> bool: return part.kind != "lining"), "A plain frame has no lining")
	var screws := boards.filter(func(id: String) -> bool: return parts.has(id) and line.catalog[id].kind == "lining")
	check(screws.size() > 0 and screws.all(func(id: String) -> bool: return parts[id].bolts.all(func(screw: Node3D) -> bool:
		return screw.find_children("*", "GeometryInstance3D", true, false).all(func(mesh: GeometryInstance3D) -> bool:
			return mesh.get_aabb().size.x < 0.05 and mesh.get_aabb().size.y < 0.05))),
		"The lining screws are small")
	var bolts: Array[Node3D] = []
	var marks: Array[Node] = []
	for part: ScrapComponent in parts.values():
		for n in part.bolts.size():
			if part.data.connections[n] == "bolt":
				bolts.append(part.bolts[n])
			elif part.data.connections[n] == "steel":
				marks.append_array(part.bolts[n].find_children("*", "GeometryInstance3D", true, false))
	check(bolts.size() > 0 and bolts.all(func(bolt: Node3D) -> bool:
		return bolt.find_children("*", "GeometryInstance3D", true, false).all(func(mesh: GeometryInstance3D) -> bool:
			return mesh.get_aabb().size.x < 0.14 and mesh.get_aabb().size.y < 0.14)),
		"Every bolt head is narrower than 14 cm")
	check(marks.size() > 0 and marks.all(func(mesh: GeometryInstance3D) -> bool: return mesh.material_override is ShaderMaterial),
		"The cut marks take the room's light")

# Four screws in pairs, well apart, and none of them in a window.
func _top_and_bottom(spec: Dictionary) -> bool:
	var hole := Rect2()
	if spec.has("opening"):
		hole = Rect2(Vector2(spec.get("opening_x", 0.0), spec.opening_y) - spec.opening * 0.5, spec.opening)
	var floor_y: float = at.origin.y - spec.center.y
	return (spec.connections == ["screw", "screw", "screw", "screw"]
		and spec.points[0].y == spec.points[1].y and spec.points[2].y == spec.points[3].y
		and spec.points[0].y - floor_y > 2.5 and spec.points[2].y - floor_y < 0.5
		and Array(spec.points).all(func(point: Vector2) -> bool: return not hole.has_point(point)))

# Outside, wooden siding hides the steel. Every sheet waits for the panel over it.
func _siding() -> void:
	var panels := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "siding")
	var sheets := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "wall")
	check(panels.size() == 20 and panels.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return (spec.size.x > 1.9 and spec.size.x < 3.6 and _top_and_bottom(spec)
			and spec.requires.all(func(other: String) -> bool: return "_porch_" in other) and line.waste_destination(id) == "Compactor" and ScrapLine.scrap_for(spec) == 0)),
		"%d siding panels, 2 to 3 m wide, on screws at the top and bottom, that burn and pay nothing" % panels.size())
	check(sheets.all(func(id: String) -> bool:
		var over: Array = line.catalog[id].requires.filter(func(required: String) -> bool: return required in panels)
		return over.size() == 1 and _over(over[0], id)),
		"Each steel sheet waits for the one panel that covers all of it")
	var holes := panels.filter(func(id: String) -> bool: return line.catalog[id].has("opening"))
	check(holes.size() == 11 and holes.all(func(id: String) -> bool:
		return sheets.any(func(sheet: String) -> bool: return _same_hole(id, sheet))),
		"The hole in the siding lines up with the hole in the steel, at all 11 windows")
	# Posts and top beams near the siding all wait for it, by way of the sheets.
	for joint: String in ["post_0_0", "post_3_0", "post_0_2", "post_3_2", "post_1_2", "rail_x_0_1_2"]:
		check(_waits_for("plot_000_" + joint, "siding"), "%s cannot be cut while siding is up" % joint)
	var plain := BuildingBlueprint.new()
	plain.fittings = {"front:0:0": "panel", "front:1:0": "window_panel"}
	var kitchen: BuildingBlueprint = load("res://data/houses/kitchen.tres")
	var bathroom: BuildingBlueprint = load("res://data/houses/bathroom.tres")
	var count := func(plan: BuildingBlueprint) -> int:
		return plan.expand().parts.filter(func(part: Dictionary) -> bool: return part.kind == "siding").size()
	check(count.call(plain) == 0 and count.call(kitchen) > 0 and count.call(bathroom) > 0,
		"The ready-made rooms have siding too and a plain steel frame has none")
	check(kitchen.fittings.keys().all(func(slot: String) -> bool: return not slot.begins_with("siding")), "Siding is never saved")
	check(sight(DOOR, 0) and sight(DOOR, 1), "The front door's hinge bolts stay clear of the trim")
	await _reachable(panels, sheets)

# Whether a siding panel is right in front of a whole sheet.
func _over(panel: String, sheet: String) -> bool:
	var gap: Vector3 = parts[panel].global_transform.affine_inverse() * parts[sheet].global_position
	var room: float = (line.catalog[panel].size.x - line.catalog[sheet].size.x) * 0.5
	return absf(gap.x) < room + 0.005 and gap.z < 0 and gap.z > -0.1

func _same_hole(panel: String, sheet: String) -> bool:
	var outer: Dictionary = line.catalog[panel]
	var inner: Dictionary = line.catalog[sheet]
	if not inner.has("opening"):
		return false
	var gap: Vector3 = parts[panel].global_transform.affine_inverse() * parts[sheet].to_global(Vector3(0, inner.opening_y, 0))
	return absf(gap.x - outer.opening_x) < 0.01 and absf(gap.y - outer.opening_y) < 0.01 and inner.opening == outer.opening

func _waits_for(id: String, kind: String) -> bool:
	return line.catalog[id].requires.any(func(required: String) -> bool:
		return line.catalog[required].kind == kind or _waits_for(required, kind))

func _reachable(panels: Array, sheets: Array) -> void:
	var missed := []
	for id: String in panels:
		# The porch parts in front of a panel are off before it is unscrewed.
		var gone := _clear_away(line.catalog[id].requires)
		for screw in 4:
			if not _from_yard(id, screw):
				missed.append([id, screw])
		for part: ScrapComponent in gone:
			part.collision_layer = gone[part]
	check(missed.is_empty(), "Every siding screw is in reach from the yard, the top ones by ladder: missed %s" % [missed])
	check(sheets.all(func(id: String) -> bool: return _bolts_out(id, false)),
		"Bolts under the siding are not drawn and can't be aimed at")
	# A window panel, a plain one and what is behind them.
	var first := "plot_000_siding_front_0"
	var finish := _soiled_meshes(parts[first])
	var projection: Variant = finish.front().material_override.get_shader_parameter(&"house_dirt_u") if not finish.is_empty() else null
	var under := sheets.filter(func(id: String) -> bool: return first in line.catalog[id].requires)
	check(under.size() >= 2 and under.all(func(id: String) -> bool:
		return not _from_yard(id, 0)), "The siding keeps the exterior bolts out of reach")
	check(strip(first) and game.town.drop_at(Vector3(-30, 0.3, -56)), "Unscrew a panel and carry it off")
	check(not finish.is_empty() and _soiled_meshes(parts[first]) == finish
		and finish.front().material_override.get_shader_parameter(&"house_dirt_u") == projection,
		"The loose siding keeps its original dirt projection")
	await physics_frame
	await physics_frame
	check(under.all(func(id: String) -> bool: return _bolts_out(id, true)),
		"Its sheets show their bolts once it is gone")
	var high := []
	for id: String in under:
		for bolt in 4:
			if not _from_yard(id, bolt):
				high.append([id, bolt])
	check(high.is_empty(), "Every steel bolt behind it can be aimed at from the yard: missed %s" % [high])
	var plain := under.filter(func(id: String) -> bool: return not line.catalog[id].has("opening"))
	check(not plain.is_empty(), "The opened siding covers a plain wall sheet")
	if not plain.is_empty():
		await _open_cavity_from_yard(plain[0])

func _open_cavity_from_yard(id: String) -> void:
	var sheet: ScrapComponent = parts[id]
	var board: String = sheet.data.inner_cover[0]
	var batt: String = sheet.data.inner_cover[1]
	check(line.installed(board) and not parts[batt].shell.visible and not game.town.pick_up(parts[batt]),
		"An installed lining and sheet cover the wool")
	for i in sheet.bolts.size():
		if _from_yard(id, i):
			turn_bolt(10.0)
	check(id in line.ready and not parts[batt].shell.visible, "The unbolted sheet still covers the wool until taken")
	put_ladder_back()
	check(game.town.pick_up(sheet) and game.town.drop_at(Vector3(-32, 0.3, -56)),
		"Lift and set down the sheet from the yard with the lining still fixed")
	await physics_frame
	await physics_frame
	var point: Vector3 = sheet.data.center
	player.global_position = point + sheet.data.approach * 1.4
	player.global_position.y = Platform.height_at(game.plot, player.global_position) + 0.01
	look(point)
	check(parts[batt].shell.visible and tool.target == parts[batt] and line.installed(board),
		"The exposed wool is visible and reachable from the yard with the lining still fixed")
	press_e()
	check(line.held == batt and game.town.drop_at(Vector3(-34, 0.3, -56)) and line.installed(board),
		"Take the wool from the yard without disturbing the lining")

func _bolts_out(id: String, out: bool) -> bool:
	for i in parts[id].bolts.size():
		if parts[id].bolts[i].visible != out or parts[id].sockets[i].disabled == out:
			return false
	return true

# Let rays and the player through these parts and what covers them, until their layers are put back.
func _clear_away(ids: Array, gone := {}) -> Dictionary:
	for id: String in ids:
		var part: ScrapComponent = parts[id]
		if not gone.has(part):
			gone[part] = part.collision_layer
			part.collision_layer = 0
			_clear_away(line.catalog[id].requires, gone)
	return gone

# Stand outside in front of a fastener, on whatever ground is there.
func _from_yard(id: String, bolt: int) -> bool:
	var point: Vector3 = parts[id].bolts[bolt].global_position
	var out: Vector3 = line.catalog[id].approach.slide(Vector3.UP).normalized()
	put_ladder_back()
	for away: float in [1.0, 1.4, 2.0]:
		var stand := point + out * away
		stand.y = Platform.height_at(game.plot, stand) + 0.01
		player.global_position = stand
		look(point)
		if tool.target == parts[id] and tool.bolt_index == bolt:
			return true
	# What the ground does not reach is worked from the ladder.
	return not line.detached(id) and ladder_sight(id, bolt)

# Draw a part afresh and find how far its lowest point is above the house floor.
func _lowest(id: String) -> float:
	var model := Node3D.new()
	ModularObject.build_art(model, line.catalog[id])
	var house: Transform3D = at.affine_inverse() * parts[id].global_transform
	var low := INF
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		low = minf(low, (house * mesh.transform * mesh.get_aabb()).position.y)
	model.free()
	return low

# What makes putting a place up fast: a batt drawn before is not worked out again, and nodes merged into a
# batch leave their parent at once.
func _redrawn() -> void:
	var id: String = parts.keys().filter(func(key: String) -> bool: return line.catalog[key].kind == "insulation")[0]
	var first := parts[id].shell.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var again := Node3D.new()
	ModularObject.build_art(again, line.catalog[id])
	var second := again.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	check(second != first and second.mesh == first.mesh, "A batt drawn again shares its shape, on a node of its own")
	again.free()
	var boxes := Node3D.new()
	for x in 3:
		Geo.box(boxes, Vector3.ONE, Vector3(x, 0, 0), Geo.STEEL)
	Geo.batch_static(boxes)
	check(boxes.get_child_count() == 1 and boxes.get_child(0) is MultiMeshInstance3D, "Merged boxes leave only their batch")
	boxes.free()

# Wool behind every outer lining panel, with access on either side.
func _insulation() -> void:
	var batts := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "insulation")
	var boards := line.catalog.keys().filter(func(id: String) -> bool: return id.begins_with("plot_000_lining"))
	var behind := batts.map(func(id: String) -> String: return line.catalog[id].behind)
	check(batts.size() == boards.size() and boards.all(func(id: String) -> bool: return behind.count(id) == 1),
		"One batt behind each of the %d outer lining panels" % boards.size())
	check(batts.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return (spec.material == "fabric" and spec.bolts == 0 and line.waste_destination(id) == "Compactor"
			and ScrapLine.scrap_for(spec) == 0 and spec.requires.is_empty() and not line.insulation_exposed(spec))),
		"It has no fasteners, burns, pays nothing and is covered while the wall is intact")
	check(line.catalog.keys().all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return spec.kind != "wall" or (spec.inner_cover[1] in batts and id in line.catalog[spec.inner_cover[1]].outer_sheets)),
		"Each sheet covers one batt from the yard and its rear bolts are behind that batt")
	check(batts.all(func(id: String) -> bool: return not parts[id].shell.visible), "Nothing is drawn in the closed cavity")
	var bare := BuildingBlueprint.new()
	bare.fittings = {"front:0:0": "panel", "front:1:0": "window_panel"}
	check(bare.expand().parts.all(func(part: Dictionary) -> bool: return part.kind != "insulation"), "A plain frame has none")
	var holes := batts.filter(func(id: String) -> bool: return line.catalog[id].has("opening"))
	check(holes.size() == 11 and holes.all(_hole_clear), "Behind every window the batt has a hole wider than the lining's")
	var wrong := batts.filter(func(id: String) -> bool: return not _in_cavity(id))
	check(wrong.is_empty(), "The wool stays behind the pipes and clear of braces, posts and beams: %s" % [wrong])

func _hole_clear(id: String) -> bool:
	var batt: Dictionary = line.catalog[id]
	var board: Dictionary = line.catalog[batt.behind]
	var gap: Vector3 = parts[id].global_transform.affine_inverse() * parts[batt.behind].to_global(
			Vector3(board.opening_x, board.opening_y, 0))
	var spare: Vector2 = (batt.opening - board.opening) * 0.5 - Vector2(absf(gap.x - batt.opening_x), absf(gap.y - batt.opening_y))
	return spare.x > 0.005 and spare.y > 0.005

# Draw the batt afresh and measure every corner of its mesh.
func _in_cavity(id: String) -> bool:
	var spec: Dictionary = line.catalog[id]
	var model := Node3D.new()
	ModularObject.build_art(model, spec)
	var house: Transform3D = at.affine_inverse() * parts[id].global_transform
	var out: Vector3 = -house.basis.z
	var across := absf(out.z) > 0.5
	var half := Vector2(9, 6)
	var fits := true
	var corners := 0
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for corner: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			corners += 1
			var point := house * mesh.transform * corner
			var outward := point.dot(out) - (half.y if across else half.x)
			# Behind the drain pipe and its rings below 70 cm, behind the posts' room face above.
			fits = fits and outward <= 0.0885 and outward >= (0.055 if point.y < 0.7 else -0.12)
			fits = fits and point.y >= 0.025 and point.y <= 2.86
			var along: float = point.x + half.x if across else point.z + half.y
			fits = fits and absf(along - roundf(along / 6.0) * 6.0) >= 0.119
	model.free()
	return fits and corners > 0

# A door in any outer wall: nothing is put across it, and the boards either side get its casing.
func _back_door() -> void:
	var plan := BuildingBlueprint.new()
	plan.fittings = {"lining": "wood", "rear:0:0": "panel", "rear:1:0": "panel", "rear:2:0": "single_door",
			"rear:4:0": "window_panel", "rear:5:0": "panel"}
	var recipe := plan.expand()
	var door: Dictionary = recipe.parts.filter(func(part: Dictionary) -> bool: return part.kind == "door")[0]
	var layers := recipe.parts.filter(func(part: Dictionary) -> bool: return part.kind in ["siding", "lining", "insulation"])
	check(layers.size() == 8 and layers.all(func(part: Dictionary) -> bool:
		return absf(part.center.x - door.center.x) >= (part.size.x + door.size.x) * 0.5 - 0.001),
		"A back door splits the siding, lining and wool, and none of them crosses it")
	var casings := 0
	for part: Dictionary in layers:
		if part.kind == "siding":
			casings += part.ends.values().count("casing")
	check(casings == 2, "The boards on both sides of the back door end in its casing")

# Curtains, pictures, rugs and lamps: loose things of cloth and wood that pay nothing.
func _decor() -> void:
	var others := ["Coat", "Coat rail", "Mirror glass", "Mirror backing", "Towel", "Towel rail"]
	var decor := parts.keys().filter(func(id: String) -> bool:
		return "_decor_" in id and line.catalog[id].title not in others)
	var titles := {}
	for id: String in decor:
		titles[line.catalog[id].title] = titles.get(line.catalog[id].title, 0) + 1
	check(titles == {"Rug": 5, "Curtains": 10, "Picture": 10, "Lamp shade": 5, "Lamp stand": 5,
			"Wall clock": 1, "Calendar": 1, "Dead plant": 1},
		"Every room but the bathroom is furnished: %s" % titles)
	check(decor.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return spec.bolts == 0 and line.waste_destination(id) == "Compactor" and ScrapLine.scrap_for(spec) == 0),
		"They lift off by hand, burn and pay nothing")
	var hung := decor.filter(func(id: String) -> bool: return line.catalog[id].title in ["Curtains", "Picture", "Wall clock", "Calendar"])
	check(hung.all(func(id: String) -> bool:
		return line.catalog.values().any(func(spec: Dictionary) -> bool:
			return spec.kind == "lining" and id in spec.requires)),
		"Everything on a wall holds that wall up")
	_kitchen_wall(decor)
	var plant: String = decor.filter(func(id: String) -> bool: return line.catalog[id].title == "Dead plant")[0]
	check(strip(plant) and line.waste_destination(plant) == "Compactor", "The dead plant goes in one hand")
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and not game.town.pick_up(parts[plant]), "It burns once")
	burned.append(plant)
	var stand: String = decor.filter(func(id: String) -> bool: return line.catalog[id].title == "Lamp stand")[0]
	check(line.blocker(stand) == "Remove Lamp shade first", "The shade comes off the lamp first")
	var bulb: Node3D = parts[stand].shell.get_node("Bulb")
	check(bulb.visible and strip(stand) and not bulb.visible, "A lamp goes out when it is carried off")
	check(game.town.drop_at(Vector3(-20, 0.3, -62)), "Set the lamp down outside")

# The clock and the calendar: unhooked by hand, burned once, and the wall waits for both.
func _kitchen_wall(decor: Array) -> void:
	var walls := {}
	for title: String in ["Wall clock", "Calendar"]:
		var id: String = decor.filter(func(part: String) -> bool: return line.catalog[part].title == title)[0]
		var at_part: Vector3 = at.affine_inverse() * parts[id].global_position
		var held: Array = line.catalog.keys().filter(func(wall: String) -> bool:
			return line.catalog[wall].kind == "lining" and id in line.catalog[wall].requires)
		# Pictures on the other face of the same wall come down first.
		for wall: String in held:
			for other: String in line.catalog[wall].requires:
				if other != id and not line.detached(other):
					check(strip(other) and game.town.drop_at(Vector3(-22, 0.3, -62 + line.dropped.size())),
						"A picture behind the %s comes down" % title)
		check(at_part.x > 3.0 and at_part.x < 3.2 and held.size() == 1
			and line.blocker(held[0], 0) == "Remove %s first" % title,
			"The %s hangs in the kitchen and keeps its wall up" % title)
		walls[held[0]] = id
		burned.append(id)
		check(strip(id) and line.dispose_waste("Compactor") and not line.dispose_waste("Compactor"),
			"The %s is unhooked and burns once" % title)
	check(walls.keys().all(func(wall: String) -> bool: return line.detached(walls[wall])), "Both are down")
	var paper := preload("res://scripts/salvage/wall_paper_art.gd")
	check(paper.BIRTHDAY == paper.EVACUATED + 4, "The birthday is circled four days after the evacuation")

# Compare the actual surfaces in their mounted positions. The rounded
# glass must meet the frame even at the corners, then lift away in one load.
func _mirror_fit() -> void:
	var pane := parts[_titled("Mirror glass")].shell.find_child("SilveredGlass", true, false) as MeshInstance3D
	var frame := parts[_titled("Mirror backing")].shell.find_child("WalnutFrame", true, false) as MeshInstance3D
	var seated := pane != null and frame != null and pane.mesh.get_surface_count() == 3 and frame.mesh.get_surface_count() == 3
	var contacts := 0
	if seated:
		var walnut: PackedVector3Array = frame.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
		var glass: PackedVector3Array = pane.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
		var mounted := frame.global_transform.affine_inverse() * pane.global_transform
		for point: Vector3 in glass:
			if absf(point.z - 0.002) > 0.0001:
				continue
			contacts += 1
			var mate: Vector3 = mounted * point
			var joined := false
			for corner: Vector3 in walnut:
				if corner.distance_to(mate) < 0.0001:
					joined = true
					break
			seated = seated and joined
	check(seated and contacts >= 16, "The rounded glass bevel seats all around the walnut frame")

# Both hems must hang below the tube, with the fabric resting on its crown.
func _towel_fit() -> void:
	var towel := parts[_titled("Towel")].shell.find_child("WovenTowel", true, false) as MeshInstance3D
	var bar := parts[_titled("Towel rail")].shell.find_child("TowelBar", true, false) as MeshInstance3D
	var wraps := towel != null and bar != null and bar.mesh is CylinderMesh
	var front := false
	var back := false
	var contact := false
	if wraps:
		var tube := bar.mesh as CylinderMesh
		var mounted := bar.global_transform.affine_inverse() * towel.global_transform
		var surface := towel.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
		for i in points.size():
			var p := mounted * points[i]
			var distance := Vector2(p.x, p.z).length() - tube.top_radius
			wraps = wraps and distance > -0.0001 and absf(p.y) < tube.height * 0.5
			contact = contact or (p.x > 0 and absf(distance) < 0.0001)
			if colors[i].g > 0.9 and p.x < -0.15:
				front = front or p.z > 0
				back = back or p.z < 0
	check(wraps and contact and front and back, "The towel rests on the rail with woven hems on both sides")

# The bathroom mirror and towel rail: by hand first, then the screwed steel, then the wall.
func _bathroom_wall() -> void:
	_mirror_fit()
	_towel_fit()
	for pair: Array in [["Mirror glass", "Mirror backing"], ["Towel", "Towel rail"]]:
		var soft := _titled(pair[0])
		var steel := _titled(pair[1])
		check(line.catalog[soft].bolts == 0 and line.waste_destination(soft) == "Compactor"
			and line.blocker(steel, 0) == "Remove %s first" % pair[0], "%s lifts off before %s" % [pair[0], pair[1]])
		check(line.catalog[steel].connections == ["screw", "screw"] and line.waste_destination(steel).is_empty()
			and ScrapLine.scrap_for(line.catalog[steel]) == 10 and ScrapLine.scrap_for(line.catalog[soft]) == 0,
			"%s is two screws of steel for the Recycler" % pair[1])
		check(line.catalog.values().any(func(spec: Dictionary) -> bool:
			return spec.kind == "lining" and steel in spec.requires), "%s holds its wall up" % pair[1])
		check(strip(soft) and game.town.drop_at(Vector3(-22, 0.3, -62 - passed % 5)), "Take the %s by hand" % pair[0])
		check(sight(steel, 0) and sight(steel, 1), "Both screws of the %s are in reach standing" % pair[1])

func _titled(title: String) -> String:
	return parts.keys().filter(func(id: String) -> bool: return line.catalog[id].title == title)[0]

# Coats lift off their hooks, then the screwed rail, and only then the lining behind it.
func _coat_rack() -> void:
	var rails := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].title == "Coat rail")
	var coats := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].title == "Coat")
	check(rails.size() == 1 and coats.size() == 3, "A coat rack with three coats hangs in the house")
	var rail: String = rails[0]
	check((coats + rails).all(func(id: String) -> bool:
		return line.waste_destination(id) == "Compactor" and ScrapLine.scrap_for(line.catalog[id]) == 0),
		"Coats and rail burn and pay nothing")
	check(coats.all(func(id: String) -> bool: return line.catalog[id].bolts == 0 and id in line.catalog[rail].requires)
		and line.catalog[rail].connections == ["screw", "screw"] and line.blocker(rail, 0) == "Remove Coat first",
		"Coats come off by hand before the two screws of the rail")
	var walls := parts.keys().filter(func(id: String) -> bool:
		return line.catalog[id].kind == "lining" and rail in line.catalog[id].requires)
	check(walls.size() == 1, "The wall behind the rack waits for it")
	var door: Vector3 = parts[DOOR].global_position
	check(Vector2(parts[rail].global_position.x - door.x, parts[rail].global_position.z - door.z).length() < 2.0,
		"It is beside the front door")
	check(coats.all(func(id: String) -> bool: return (sight(id) and strip(id)
		and game.town.drop_at(Vector3(-24 - coats.find(id), 0.3, -62)))), "Every coat can be reached and lifted off")
	check(sight(rail, 0) and sight(rail, 1), "Both rail screws can be reached standing")
	check(strip(rail) and game.town.drop_at(Vector3(-28, 0.3, -62)), "Unscrew the rail and carry it out")

func _indoor_ac() -> void:
	var prefix := "plot_000_indoor_ac_rear_7_"
	var installed := parts.keys().filter(func(id: String) -> bool: return id.begins_with(prefix))
	var back := prefix + "backplate"
	var boards := parts.keys().filter(func(id: String) -> bool:
		return parts[id].data.kind == "lining" and back in parts[id].data.requires)
	check(installed.size() == 6 and boards.size() == 1, "The living room AC anchors to one rear lining")
	if not parts.has(back) or boards.is_empty():
		return
	check(line.blocker(boards[0], 0) == "Remove Indoor air conditioner backplate first"
		and line.blocker(back, 0) == "Remove Indoor air conditioner cover first",
		"The lining waits for the backplate, which waits for the cover and internals")
	var cover := prefix + "cover"
	var seen := []
	for bolt in parts[cover].bolts.size():
		if not sight(cover, bolt):
			seen.append(bolt)
	check(seen.is_empty(), "Both AC cover screws can be reached in the living room: %s" % [seen])

# A steel radiator under each window, on two bolts, holding the board behind it.
func _radiators() -> void:
	var found := parts.keys().filter(func(id: String) -> bool: return "_radiator_" in id)
	check(found.size() == 5 and found.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return (spec.connections == ["bolt", "bolt"] and spec.requires.is_empty() and ScrapLine.scrap_for(spec) == 10
			and line.waste_destination(id) == ""
			and line.catalog.values().any(func(board: Dictionary) -> bool:
				return board.kind == "lining" and id in board.requires))),
		"Five radiators under windows: two bolts, 15 steel, and the lining waits for it")
	var id: String = found[0]
	var boards := line.catalog.keys().filter(func(other: String) -> bool: return id in line.catalog[other].requires)
	check(line.blocker(boards[0], 0) == "Remove Radiator first", "The lining names the radiator")
	var unseen := []
	for other: String in found:
		for bolt in 2:
			if not sight(other, bolt):
				unseen.append([other, bolt])
	check(unseen.is_empty(), "Every radiator bolt can be aimed at while standing: %s" % [unseen])
	check(strip(id) and process_load(id, 10),
		"Carry it to the Recycler, which pays once")

# F must leave a lined wall alone.
func _frame_edit() -> void:
	var frame_tool: Node = game.fitter
	var item: Dictionary = game.plot.items[0]
	for mode: String in ["panel", "single_door", "window_panel"]:
		frame_tool.mode = mode
		check(frame_tool._blocker({"index": 0, "slot": "front:0:0", "part": "panel", "width": 1, "id": "plot_000", "x": 0})
			== "Lined walls can't be changed", "F leaves a lined wall alone with " + mode)
	check(item.fittings.has("front:0:0"), "The wall is still there")

# Positions are in house space: +Z is the front, X runs from -9 to 9.
func _walk_house(points: Array) -> bool:
	put_ladder_back()
	for point: Vector2 in points:
		var goal := at * Vector3(point.x, 0, point.y)
		if not await walk_to(Vector2(goal.x, goal.z)):
			return false
	return true

# Stand on one side of a door, look at it and press E.
func _open(id: String, stand: Vector2) -> bool:
	put_ladder_back()
	player.global_position = at * Vector3(stand.x, 0.01, stand.y)
	await physics_frame
	await physics_frame
	var door: ScrapComponent = parts[id]
	look(door.global_position + Vector3.UP * -0.25)
	if tool.target != door:
		print("FAIL: aiming at ", id, " hits ", tool.target.id if tool.target is ScrapComponent else tool.target, " from ", stand)
		return false
	press_e()
	for i in 40:
		await physics_frame
	return door.door_open

func _door() -> void:
	# Stand just outside the leaf's swing.
	check(await _open(DOOR, Vector2(0, 8.8)), "The front door opens")
	check(await _walk_house([Vector2(0, 4), Vector2(0, 2)]), "Walk into the living room")
	# Door, its distance from the middle of the house towards the front, and which side it is on.
	for room: Array in [["600_835_600_965", 3.0, -1.6, "front bedroom"], ["600_235_600_365", -3.0, -1.6, "back bedroom"],
			["1200_660_1200_790", 1.25, 1.6, "kitchen"], ["1200_985_1200_1115", 4.5, 1.6, "bathroom"]]:
		var z: float = room[1]
		var side: float = room[2]
		var near := Vector2(3.0 * signf(side) - side, z)
		var beyond := Vector2(3.0 * signf(side) + side * 0.8, z)
		check(await _walk_house([Vector2(near.x, 0), near]) and await _open("plot_000_inner_%s" % room[0], near)
			and await _walk_house([beyond, near, Vector2(near.x, 0)]), "Walk into the %s and out" % room[3])
	check(await _walk_house([Vector2(0, 4), Vector2(0, 7.5)]), "Walk back out")

# From the yard up the steps, in through the door and back down.
func _walk_up() -> void:
	player.global_position = at * Vector3(0, -Platform.HEIGHT + 0.01, 11)
	await physics_frame
	var up := await _walk_house([Vector2(0, 7.5), Vector2(0, 4)])
	check(up and absf(player.global_position.y - Platform.HEIGHT) < 0.03,
		"Walk up the steps and inside: %.2f" % player.global_position.y)
	var down := await _walk_house([Vector2(0, 7.5), Vector2(0, 10)])
	check(down and absf(player.global_position.y) < 0.03, "Walk down to the yard: %.2f" % player.global_position.y)

# Outermost first: roof, beam, railings, posts and the deck last.
func _porch_order() -> void:
	var porch := parts.keys().filter(func(id: String) -> bool: return id.begins_with(PORCH))
	var iron := [PORCH + "roof_0", PORCH + "roof_1"]
	check(porch.size() == 16 and porch.all(func(id: String) -> bool:
		if id in iron:
			return line.waste_destination(id).is_empty() and ScrapLine.scrap_for(line.catalog[id]) > 0
		return line.waste_destination(id) == "Compactor" and ScrapLine.scrap_for(line.catalog[id]) == 0),
		"A porch of 16 loads, wood that pays nothing under two iron sheets that pay")
	var needs := func(id: String) -> Array: return line.catalog[PORCH + id].requires
	check(needs.call("roof_0").is_empty() and needs.call("roof_1").is_empty()
		and PORCH + "roof_0" in needs.call("frame_0") and PORCH + "frame_0" in needs.call("beam") and PORCH + "beam" in needs.call("post_0")
		and PORCH + "rail_front" in needs.call("post_2") and PORCH + "post_0" in needs.call("deck_0")
		and PORCH + "mat" in needs.call("deck_0") + needs.call("deck_1")
		and needs.call("head").is_empty() and PORCH + "head" in line.catalog[DOOR + "_jamb"].requires,
		"Iron, frame, beam, railings, posts, then the deck")
	check([DOOR, DOOR + "_right"].all(func(id: String) -> bool:
		return line.catalog[id].requires.is_empty() and line.blocker(id, 0).is_empty()),
		"Both front leaves come off with the porch roof and light still up")
	var leaning := porch.filter(func(id: String) -> bool: return "_frame_" in id or id.ends_with("_rail_left") or id.ends_with("_rail_right"))
	check(leaning.all(func(id: String) -> bool:
		return line.catalog.values().any(func(spec: Dictionary) -> bool:
			return spec.kind == "siding" and id in spec.requires)), "The siding the porch leans on waits for it")
	put_ladder_back()
	var hidden := []
	for key: String in ["frame_0", "frame_1"]:
		var roof: ScrapComponent = parts[PORCH + key]
		for bolt in roof.bolts.size():
			var point := roof.bolts[bolt].global_position
			player.global_position = point - at.basis.z * 0.45
			player.global_position.y = at.origin.y + 0.01
			look(point)
			if tool.target != roof or tool.bolt_index != bolt:
				hidden.append([key, bolt])
	check(hidden.is_empty(), "Aiming up from the porch deck selects the frame screws: %s" % [hidden])
	# The light stays up until the jamb under it is to go, so it never hangs on nothing.
	var carried := line.catalog.values().filter(func(spec: Dictionary) -> bool: return DOOR + "_jamb" in spec.requires)
	check(carried.any(func(spec: Dictionary) -> bool: return spec.kind == "rail"),
		"The jamb waits for the light over it, and the steel above waits for the jamb")
	# Between its timbers the frame has nothing to aim or throw at.
	var frame: ScrapComponent = parts[PORCH + "frame_0"]
	var met := []
	for x: float in [0.0, 0.32]:
		var ray := PhysicsRayQueryParameters3D.create(frame.to_global(Vector3(x, 0.3, 0.3)), frame.to_global(Vector3(x, 0.3, 0.0)), 3)
		met.append(player.get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == frame)
	check(met == [true, false], "The porch frame is solid at a rafter and open beside it: %s" % [met])
	var unseen := []
	for id: String in ["roof_0", "roof_1", "frame_0", "frame_1", "head"]:
		for bolt in 2:
			if not sight(PORCH + id, bolt):
				unseen.append([id, bolt])
	check(unseen.is_empty(), "Every screw of the porch roof and the light under it is in reach with all of it up: %s" % [unseen])
	put_ladder_back()

# The iron roof over the steel one: which parts, what waits for what, and who can reach it.
func _gable() -> void:
	var kinds := {}
	for id: String in parts:
		if "_gable_" in id:
			kinds[line.catalog[id].kind] = kinds.get(line.catalog[id].kind, []) + [id]
	check(kinds.slope.size() == 36 and kinds.ridge.size() == 6 and kinds.truss.size() == 5 and kinds.gable_end.size() == 2,
		"Thirty-six loads of roofing, six ridge caps, five trusses and two gable ends")
	check((kinds.truss + kinds.gable_end).all(func(id: String) -> bool:
		return (line.catalog[id].connections == ["screw", "screw"] and line.waste_destination(id) == "Compactor"
			and ScrapLine.scrap_for(line.catalog[id]) == 0)), "The timber is on two screws, burns and pays nothing")
	_iron(kinds.slope + kinds.ridge)
	_roof_screw_faces(kinds.slope + kinds.ridge)
	var lower: Array = kinds.slope.filter(func(id: String) -> bool: return id.ends_with("_0"))
	check(lower.size() == 12 and kinds.slope.all(func(id: String) -> bool:
		var row := id.right(1).to_int()
		var over: String = id.left(-1) + str(row + 1) if row < 2 else "plot_000_gable_ridge_" + id.get_slice("_", 5)
		return line.catalog[id].requires == [over])
		and kinds.ridge.all(func(id: String) -> bool: return line.catalog[id].requires.is_empty()),
		"The ridge cap comes off first, then each sheet from the top down, with no wait for the porch")
	# The porch roof stands under the lower front screws and is not in their way.
	var front := lower.filter(func(id: String) -> bool: return "_sheet_front_" in id)
	var covered := []
	for id: String in front:
		for screw in 2:
			if not _from_yard(id, screw) and not _on_iron(id, screw):
				covered.append([id, screw])
	check(front.size() == 6 and covered.is_empty(), "Every lower front screw is in reach with the porch up: %s" % [covered])
	put_ladder_back()
	check(kinds.truss.all(func(id: String) -> bool: return line.catalog[id].requires.size() == 12)
		and kinds.gable_end.all(func(id: String) -> bool: return line.catalog[id].requires.size() == 6),
		"Then the trusses and gables that carried them")
	_plates_wait(kinds)
	_other_roofs()
	var unseen := []
	for id: String in lower:
		for screw in 2:
			if not _from_yard(id, screw):
				unseen.append([id, screw])
	check(unseen.is_empty(), "Every lower sheet's screws are in reach from the ladder: %s" % [unseen])
	await _open_roof(kinds)

# Iron pays by area, as roofing, and fits the Recycler.
func _iron(sheets: Array) -> void:
	var total := 0
	var fair := true
	var fits := true
	for id: String in sheets:
		var spec: Dictionary = line.catalog[id]
		total += ScrapLine.scrap_for(spec)
		fair = (fair and spec.connections == ["screw", "screw"] and line.waste_destination(id).is_empty()
			and ScrapLine.scrap_for(spec) == roundi(spec.size.x * spec.size.y * ScrapLine.SETTINGS.roof_rate / 5.0) * 5)
		# A long one hangs past the end of the rollers, never by more than a wall sheet and a bit.
		fits = (fits and spec.size.y <= 3.15
			and ceili(spec.size.x - 0.01) * 0.045 + 0.02 < Scrapper.Art.FEED_HEIGHT)
	check(fair, "The sheets are iron for the Recycler, at the roofing rate")
	check(fits, "Every stack fits the Recycler at full size")
	print("Roof iron: %d scrap, %.1f ingots" % [total, float(total) / ScrapLine.SCRAP_PER_INGOT])

func _roof_screw_faces(ids: Array) -> void:
	var space := player.get_world_3d().direct_space_state
	var missed := []
	var floating := []
	for id: String in ids:
		var sheet: ScrapComponent = parts[id]
		for i in sheet.bolts.size():
			var head := sheet.bolts[i]
			var point := head.global_position
			var normal := head.global_basis.z
			var seat := ScrapComponent.seat_plane(sheet.data) + ScrapComponent.WOOD_SCREW_SEAT
			if not is_equal_approx(head.position.z, seat):
				floating.append([id, i])
			var ray := PhysicsRayQueryParameters3D.create(point + normal * 0.25, point - normal * 0.04, 3)
			var hit := space.intersect_ray(ray)
			if normal.y < 0.9 or hit.get("collider") != sheet or sheet.bolt_at(hit.position) != i:
				missed.append([id, i])
	check(missed.is_empty(), "Each pitched roof screw faces up and selects its own sheet: %s" % [missed])
	check(floating.is_empty(), "Each mounted roof screw sits against its washer: %s" % [floating])

func _plates_wait(kinds: Dictionary) -> void:
	var plates := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "roof")
	check(plates.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		var middle: Vector3 = at.affine_inverse() * spec.center
		var under: Array = spec.requires.filter(func(over: String) -> bool:
			var sheet: Dictionary = line.catalog[over]
			var local: Vector3 = at.affine_inverse() * sheet.center
			return sheet.kind == "slope" and absf(local.x - middle.x) < sheet.size.x * 0.5 and local.z * middle.z > 0)
		var stands: Array = (kinds.truss + kinds.gable_end).filter(func(over: String) -> bool:
			return absf((at.affine_inverse() * line.catalog[over].center).x - middle.x) < 0.7)
		return (under.size() == 3 and stands.all(func(over: String) -> bool: return over in spec.requires)
			and spec.requires.size() == 3 + stands.size())),
		"Every steel plate waits for the sheets over it and for what stands on it")

func _other_roofs() -> void:
	var counts := []
	for key: String in ["kitchen", "bathroom"]:
		var room: BuildingBlueprint = load("res://data/houses/%s.tres" % key)
		counts.append(room.expand().parts.filter(func(part: Dictionary) -> bool: return part.key.begins_with("gable_")).size())
	check(counts == [13, 13], "The ready-made rooms have a small one: %s" % [counts])
	var frame := BuildingBlueprint.new()
	for x in 6:
		for row in 2:
			frame.fittings["roof:%d:%d" % [x, row]] = "plate"
	check(frame.expand().parts.all(func(part: Dictionary) -> bool: return not part.key.begins_with("gable_")),
		"A steel frame keeps its flat roof")
	# A house deeper than it is wide turns its ridge.
	frame.depth = 2
	frame.fittings = {"lining": "wood"}
	for x in 6:
		for row in 4:
			frame.fittings["roof:%d:%d" % [x, row]] = "plate"
	var deep := frame.expand().parts
	check(deep.filter(func(part: Dictionary) -> bool: return part.key.begins_with("gable_sheet")).size() == 16
		and deep.all(func(part: Dictionary) -> bool:
			return part.kind != "roof" or part.requires.any(func(key: String) -> bool: return key.begins_with("gable_end") or key.begins_with("gable_truss"))),
		"On a deep house the ridge runs from front to back")

# Lean the ladder on the front eave before a plate, climb to the top and try to step onto the roof.
func _up_to_roof(plate: String) -> bool:
	put_ladder_back()
	var x: float = (at.affine_inverse() * parts[plate].global_position).x
	var mounted := false
	for aside: float in [0.0, -0.6, 0.6, -1.0, 1.0]:
		var stand := at * Vector3(x + aside, 0, 7.4)
		stand.y = Platform.height_at(game.plot, stand) + 0.01
		if (place_ladder(stand, at * Vector3(x + aside, 0.6, 6))
				and game.town.ladder.form == Ladder.Form.LEAN and mount_ladder()):
			mounted = true
			break
	var ladder: Ladder = game.town.ladder
	for i in 400:
		if not ladder.in_use():
			break
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
	return mounted and not ladder.in_use() and player.global_position.y > 3.0

# One bay after another, as a player would do it.
func _open_roof(kinds: Dictionary) -> void:
	# Metre 7 of the front half lies in the open living room, under the third bay of front sheets.
	var plate := "plot_000_roof_7_3"
	var sheet := "plot_000_gable_sheet_front_2_2"
	var cap := "plot_000_gable_ridge_2"
	check(line.blocker(plate, 0) == "Remove Front roof sheet 3 lower first"
		and line.blocker(sheet, 0) == "Remove Ridge cap 3 first", "A plate under the iron stays shut, and the cap holds the top sheet")
	check(_up_to_roof(plate), "The ladder leads onto the iron roof: %.2f" % player.global_position.y)
	var climbed := player.global_position.y
	for i in 120:
		player.rotation.y = atan2(at.basis.z.x, at.basis.z.z)
		await physics_frame
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
	check(player.global_position.y > climbed + 0.8, "And up it to the ridge: %.2f" % player.global_position.y)
	await _reach_all(kinds.ridge, "ridge cap")
	for id: String in [cap, "plot_000_gable_ridge_0"]:
		check(strip_iron(id), "Unscrew and take " + line.catalog[id].title)
		check(process_load(id, ScrapLine.scrap_for(line.catalog[id])), "The cap goes into the Recycler, which pays once")
	for id: String in kinds.ridge:
		if not line.detached(id):
			_away(id)
	for row in [2, 1, 0]:
		await physics_frame
		await physics_frame
		var rank: Array = kinds.slope.filter(func(id: String) -> bool: return id.ends_with("_%d" % row))
		await _reach_all(rank, "row %d" % (row + 1))
		if row == 2:
			var roof_sheet: ScrapComponent = parts[sheet]
			var source_dirt: Vector4 = _soiled_meshes(roof_sheet.shell).front().material_override.get_shader_parameter(&"house_dirt")
			check(strip_iron(sheet), "Unscrew and take a top sheet")
			var load_size: Vector3 = parts[sheet].loose_size()
			check(load_size.x < 3.1 and load_size.y < 0.3 and load_size.z < 1.1
				and parts[sheet].wall_sections.all(func(section: CollisionShape3D) -> bool: return section.disabled),
				"It is carried as a flat stack: %s" % load_size)
			# The carried bundle is reparented to the hand, but the shell still owns its surfaces.
			var layers := _soiled_meshes(roof_sheet.shell)
			check(layers.size() == ceili(parts[sheet].data.size.x - 0.01) and layers.all(func(layer: MeshInstance3D) -> bool:
				return layer.material_override.get_shader_parameter(&"house_dirt") == source_dirt),
				"Packed iron layers carry their installed sheet's dirt")
			check(process_load(sheet, ScrapLine.scrap_for(line.catalog[sheet])), "Feed it to the Recycler, which pays once")
		for id: String in rank:
			if not line.detached(id):
				_away(id)
	await physics_frame
	var unseen := []
	for id: String in kinds.gable_end:
		for screw in 2:
			if not _from_yard(id, screw):
				unseen.append([id, screw])
	check(unseen.is_empty(), "The gable screws are in reach from the ladder: %s" % [unseen])
	unseen.clear()
	for id: String in kinds.truss:
		for screw in 2:
			if not _from_roof(id, screw):
				unseen.append([id, screw])
	check(unseen.is_empty(), "The truss screws are in reach from the steel roof: %s" % [unseen])
	check(line.blocker("plot_000_roof_0_0", 0) == "Remove Left gable first"
		and line.blocker("plot_000_roof_2_0", 0) == "Remove Roof truss 1 first", "A plate names what still stands on it")
	for id: String in kinds.truss + kinds.gable_end:
		_away(id)
	check(line.blocker("plot_000_roof_0_0", 0).is_empty() and line.blocker("plot_000_roof_2_0", 0).is_empty(), "Then the plates are free")
	player.global_position = at * Vector3(0, 0.01, 9)

func _reach_all(ids: Array, what: String) -> void:
	var missed := []
	for id: String in ids:
		for screw in 2:
			if not _from_yard(id, screw) and not _on_iron(id, screw):
				missed.append([id, screw])
	put_ladder_back()
	await physics_frame
	check(missed.is_empty(), "Every screw of the %s is in reach from the roof or the ladder: %s" % [what, missed])

# Stand on the iron itself near the screw and aim at it.
func _on_iron(id: String, screw: int) -> bool:
	put_ladder_back()
	var point: Vector3 = parts[id].bolts[screw].global_position
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	for away: float in [0.7, 1.1, 1.5]:
		for turn in 8:
			var pos := point + Vector3.BACK.rotated(Vector3.UP, turn * PI / 4) * away
			var ray := PhysicsRayQueryParameters3D.create(Vector3(pos.x, point.y + 1.5, pos.z),
					Vector3(pos.x, point.y - 1.5, pos.z), 3, [player.get_rid()])
			var hit := space.intersect_ray(ray)
			var under := hit.get("collider") as ScrapComponent
			if not under or under.data.kind not in ["slope", "ridge"] or hit.normal.y < 0.75:
				continue
			pos.y = hit.position.y + 0.06
			query.transform.origin = pos + player.get_node("Collider").position
			if not space.intersect_shape(query, 1).is_empty():
				continue
			player.global_position = pos
			look(point)
			if tool.target == parts[id] and tool.bolt_index == screw:
				return true
	return false

# Off with a piece of the iron, its screws already proved in reach.
func strip_iron(id: String) -> bool:
	put_ladder_back()
	for i in 2:
		game.town.turn(parts[id], i, 10)
	return game.town.pick_up(parts[id]) and line.held == id

func _away(id: String) -> void:
	put_ladder_back()
	for i in 2:
		game.town.turn(parts[id], i, 10)
	check(game.town.pick_up(parts[id]) and game.town.drop_at(Vector3(-24 + line.dropped.size() % 8 * 2.6, 0.3, -56 + line.dropped.size() / 8 * 0.7)),
		"Take down " + line.catalog[id].title)

# Stand on the plate beside a truss, clear of everything, and aim down at its screw.
func _from_roof(id: String, screw: int) -> bool:
	var point: Vector3 = parts[id].bolts[screw].global_position
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	# Beside the screw, towards the middle of the bay, clear of the rafter under it.
	var inward: Vector3 = (parts[id].global_position - point).project(parts[id].global_basis.x).normalized()
	var approach: Vector3 = line.catalog[id].approach
	if line.catalog[id].kind == "slope":
		approach = (-parts[id].global_basis.y).slide(Vector3.UP).normalized()
	put_ladder_back()
	for offset: Vector2 in [Vector2(0.9, 0), Vector2(1.4, 0), Vector2(1.8, 0), Vector2(2.1, 0),
			Vector2(0.9, 0.4), Vector2(1.4, 0.4), Vector2(1.8, 0.4), Vector2(2.1, 0.4)]:
		var pos: Vector3 = point + approach * offset.x + inward * offset.y
		pos.y = at.origin.y + 3.12
		query.transform.origin = pos + player.get_node("Collider").position
		if not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			continue
		player.global_position = pos
		look(point)
		if tool.target == parts[id] and tool.bolt_index == screw:
			return true
	return false

func _walk_off() -> bool:
	var goal := at * Vector3(-2.4, 0, 9) # Beside the porch.
	for i in 400:
		var delta := goal - player.global_position
		player.rotation.y = atan2(-delta.x, -delta.z)
		await physics_frame
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
		if player.global_position.y < 0.1:
			return true
	return false

# The back door is the front door again, but tall, as no porch roof is in its way.
func _use_back_door() -> void:
	var front: Dictionary = line.catalog[DOOR]
	var back: Dictionary = line.catalog.get(BACK_DOOR, {})
	check(not back.is_empty() and back.kind == front.kind and back.bolts == 2 and front.bolts == 3
		and ScrapLine.scrap_for(back) == 240 and ScrapLine.scrap_for(front) == 100
		and ScrapLine.scrap_for(line.catalog[DOOR + "_right"]) == 60,
		"The rear door retains its original hardware. It pays for its 2 x 3 m, the front pair for its two leaves")
	check(await _walk_house([Vector2(0, 2), Vector2(2.4, 0), Vector2(2.4, -4.8)])
		and await _open(BACK_DOOR, Vector2(1, -4.2)), "The back door opens")
	check((at.affine_inverse() * parts[BACK_DOOR].global_position).z < -6.3, "It swings out into the back yard")
	player.global_position = at * Vector3(0, 0.01, 2)
	check(await _walk_house([Vector2(2.4, 0), Vector2(2.4, -4.8), Vector2(1.2, -5.4), Vector2(1.2, -7.6)]),
		"Walk from the living room out into the back yard")

func _take_apart() -> void:
	# One radiator has already been through the Recycler, and some decor through the Burner.
	var left := parts.keys().filter(func(id: String) -> bool:
		return id not in burned and (not line.detached(id) or line.dropped.has(id) or id in line.ready))
	var stuck := false
	var count := 0
	while left and not stuck:
		stuck = true
		for id: String in left.duplicate():
			var covered: bool = line.catalog[id].requires.any(func(required: String) -> bool: return required in left)
			if covered:
				continue
			var part: ScrapComponent = parts[id]
			for i in part.bolts.size():
				game.town.turn(part, i, 10)
			if game.town.pick_up(part) and game.town.drop_at(Vector3(-20 + count % 20 * 2, 0.4, -58 - count / 20 * 2)):
				left.erase(id)
				count += 1
				stuck = false
			await physics_frame
	check(left.is_empty(), "Strip the house to bare ground: left %s" % [left])
	_paid_once()

# The towel burns once and the rail is shredded once.
func _paid_once() -> void:
	var towel := _titled("Towel")
	check(game.town.pick_up(parts[towel]) and line.dispose_waste("Compactor") and not line.dispose_waste("Compactor")
		and line.held.is_empty(), "The towel goes to the Burner once")
	var rail := _titled("Towel rail")
	var scrap := ScrapLine.scrap_for(line.catalog[rail])
	check(game.town.pick_up(parts[rail]) and process_load(rail, scrap),
		"The rail pays for its steel once")
