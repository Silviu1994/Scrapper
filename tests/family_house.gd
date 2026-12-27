extends "res://tests/play_fixture.gd"

# The empty Family house: placed from the Buildings menu, walked into, saved and stripped to the ground.
const HOUSE := "family_house"
const DOOR := "plot_000_door_front_8"
var at: Transform3D
var burned: Array[String] = []

func run() -> void:
	_library()
	_place()
	await restore()
	at = game.plot.pose(0)
	_saved()
	_decor()
	_coat_rack()
	_bathroom_wall()
	_frame_edit()
	_radiators()
	await _door()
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
	check(parts.size() == 306 and fasteners == 634, "306 loads and 634 fasteners: got %d and %d" % [parts.size(), fasteners])
	_lining()
	_rooms()
	_hidden_frame()

func _rooms() -> void:
	var walls := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].title == "Inner wall")
	var doors := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].get("inner_door", false))
	check(doors.size() == 4 and walls.all(func(id: String) -> bool:
		return (line.catalog[id].requires.all(func(required: String) -> bool: return "_decor_" in required)
			and line.waste_destination(id) == "Burner")),
		"Four inner doors, and wooden walls that wait only for what hangs on them")
	check(parts["plot_000_rail_z_2_0_0"].data.requires.size() > 0, "A beam under a wall waits for the wall")

# Indoors the frame is covered, and what covers it has to come off before it can be cut.
func _hidden_frame() -> void:
	var ids := parts.keys()
	var plates := ids.filter(func(id: String) -> bool: return line.catalog[id].kind == "roof")
	var rails := ids.filter(func(id: String) -> bool: return id.begins_with("plot_000_rail_") and not parts[id].data.ground)
	check(plates.all(func(id: String) -> bool: return line.catalog[id].get("ceiling", false))
		and rails.all(func(id: String) -> bool: return _waits_for_plate(id)),
		"Roof plates carry the ceiling and come off before any top beam")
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
		return not spec.get("ground", false) or spec.center.y + spec.size.z * 0.5 < floor_top),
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
	check(boards.size() == 40 and sheets.all(func(id: String) -> bool:
		return line.catalog[id].requires.size() == 1 and line.catalog[id].requires[0] in boards),
		"Every wall sheet waits behind one of 40 lining panels")
	check(boards.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return (line.waste_destination(id) == "Burner" and spec.connections == ["screw", "screw"]
			and absf(spec.center.y + spec.points[0].y - (1.18 if spec.has("opening") and spec.opening.y > 0.5 else 1.3)) < 0.01)),
		"Two screws at chest height, under the trim beside a window, then the Burner")
	var sheet: String = sheets[0]
	var cover: String = line.catalog[sheet].requires[0]
	check(line.blocker(sheet, 0) == "Remove %s first" % line.catalog[cover].title, "A covered sheet names its lining")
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
		return spec.bolts == 0 and line.waste_destination(id) == "Burner" and ScrapLine.scrap_for(spec) == 0),
		"They lift off by hand, burn and pay nothing")
	var hung := decor.filter(func(id: String) -> bool: return line.catalog[id].title in ["Curtains", "Picture", "Wall clock", "Calendar"])
	check(hung.all(func(id: String) -> bool:
		return line.catalog.values().any(func(spec: Dictionary) -> bool:
			return spec.kind == "lining" and id in spec.requires)),
		"Everything on a wall holds that wall up")
	_kitchen_wall(decor)
	var plant: String = decor.filter(func(id: String) -> bool: return line.catalog[id].title == "Dead plant")[0]
	check(strip(plant) and line.waste_destination(plant) == "Burner", "The dead plant goes in one hand")
	game.use_station(game.get_node("Crawler/Burner"))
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
		check(strip(id) and line.dispose_waste("Burner") and not line.dispose_waste("Burner"),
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
		check(line.catalog[soft].bolts == 0 and line.waste_destination(soft) == "Burner"
			and line.blocker(steel, 0) == "Remove %s first" % pair[0], "%s lifts off before %s" % [pair[0], pair[1]])
		check(line.catalog[steel].connections == ["screw", "screw"] and line.waste_destination(steel).is_empty()
			and ScrapLine.scrap_for(line.catalog[steel]) == 5 and ScrapLine.scrap_for(line.catalog[soft]) == 0,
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
		return line.waste_destination(id) == "Burner" and ScrapLine.scrap_for(line.catalog[id]) == 0),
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

# A steel radiator under each window, on two bolts, holding the board behind it.
func _radiators() -> void:
	var found := parts.keys().filter(func(id: String) -> bool: return "_radiator_" in id)
	check(found.size() == 5 and found.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return (spec.connections == ["bolt", "bolt"] and spec.requires.is_empty() and ScrapLine.scrap_for(spec) == 15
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
	var per := ScrapLine.SCRAP_PER_INGOT
	check(strip(id) and process_load(id, (line.scrap_remainder + 15) / per, (line.scrap_remainder + 15) % per),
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
	for point: Vector2 in points:
		var goal := at * Vector3(point.x, 0, point.y)
		if not await walk_to(Vector2(goal.x, goal.z)):
			return false
	return true

# Stand on one side of a door, look at it and press E.
func _open(id: String, stand: Vector2) -> bool:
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
	check(game.town.pick_up(parts[towel]) and line.dispose_waste("Burner") and not line.dispose_waste("Burner")
		and line.held.is_empty(), "The towel goes to the Burner once")
	var rail := _titled("Towel rail")
	var scrap := ScrapLine.scrap_for(line.catalog[rail])
	@warning_ignore("integer_division")
	check(game.town.pick_up(parts[rail])
		and process_load(rail, (line.scrap_remainder + scrap) / ScrapLine.SCRAP_PER_INGOT,
			(line.scrap_remainder + scrap) % ScrapLine.SCRAP_PER_INGOT),
		"The rail pays for its steel once")
