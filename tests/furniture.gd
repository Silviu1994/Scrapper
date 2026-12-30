extends "res://tests/play_fixture.gd"

# Home pieces: a wood layer for the Burner over Sol steel for the Recycler.
const TABLE := "device_1"
const TOP := TABLE + "/top"
const LEGS := TABLE + "/legs"

func run() -> void:
	_placement()
	await _stage()
	await _take_apart()
	await _stage()
	await _carry_whole()
	await _chair()
	await _bed()
	await _double_bed()
	await _low_table()
	await _sofa()
	await _armchair()
	await _garden_chair()
	await _toilet()
	await _sink()
	await _television()
	await _water_heater()
	await _chest_freezer()
	await _air_conditioner()
	await _boiler()
	await _shower()
	_bathroom_room()
	await _wardrobe()
	await _dressing()
	await _chest_of_drawers()
	await _counter()
	await _sink_counter()
	await _bookshelf()
	await _shoe_rack()
	await _tv_cabinet()
	await _room("kitchen", 10, {"fridge": -2, "counter": -1, "sink_counter": 0, "dishwasher": 1, "oven": 2})
	await _room("bathroom", 5, {"shower": -2.3, "toilet": -1.2, "sink": -0.2, "washer": 1, "dryer": 2})
	await _desk()
	await _bedside_table()
	await _washing_line()
	await _garden_table()
	await _grill()
	await _porch_bench()
	await _toy_box()
	await _garage()
	finish()

func _stage() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "dining_table", "x": 0, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty() and PlotLayout.new().read(slot), "Save a table and read it back")
	await restore()

func _placement() -> void:
	var layout := PlotLayout.new()
	check(Devices.bounds("dining_table").is_equal_approx(AABB(Vector3(-0.7, 0, -0.4), Vector3(1.4, 0.75, 0.8))),
		"The table takes up 1.4 by 0.8 m and is 0.75 m high")
	layout.floor_devices["device_1"] = {"key": "dining_table", "x": 0, "z": -700, "turn": 0}
	check(layout.floor_problem({"key": "dining_table", "x": 14, "z": -700, "turn": 0}).is_empty()
		and not layout.floor_problem({"key": "dining_table", "x": 13, "z": -700, "turn": 0}).is_empty(),
		"Two tables can touch but not overlap")
	check(layout.place({"key": "dining_table", "cell": Vector2i(1, 8), "turn": 1, "size": Vector2i.ONE})
		and layout.catalog().has_all(["plot_000/top", "plot_000/legs"]), "The editor places a table too")
	var modules: Dictionary = load("res://data/objects/standard_components.tres").components
	check(Devices.recipe("dining_table").assembly.all(func(entry: Dictionary) -> bool: return modules.has(entry.module)),
		"Both layers come from the library")

func _take_apart() -> void:
	_check_inlaid_table("dining table")
	var top: ScrapComponent = parts[TOP]
	var legs: ScrapComponent = parts[LEGS]
	check(top.data.material == "wood" and top.bolts.is_empty() and legs.data.connections == ["screw", "screw", "screw", "screw"]
		and legs.bolts.all(func(screw: Node3D) -> bool: return screw.global_position.y < 0.7 and screw.global_basis.z.y < -0.9),
		"Four screws go up through the legs into the wood top")
	check(line.blocker(LEGS) == "Turn it over first" and line.blocker(TOP) == "Turn it over first"
		and not game.town.turn(legs, 0, 10) and not game.town.pick_up(top), "Nothing comes off while it stands on its legs")
	var space := player.get_world_3d().direct_space_state
	var center := legs.global_position
	var under := PhysicsRayQueryParameters3D.create(center + Vector3(0, 0, 2), center - Vector3(0, 0, 2), 3)
	check(space.intersect_ray(under).is_empty(), "The space between the legs is open")
	await _turn_over(Vector3(0, 0, -66))
	check(absf(top.global_position.y - 0.025) < 0.001 and absf(legs.global_position.y - 0.4) < 0.001
		and legs.bolts.all(func(screw: Node3D) -> bool: return screw.global_basis.z.y > 0.9), "It rests on its top, screws facing up")
	check(line.blocker(TOP) == "Remove Table legs first", "The legs come off before the top")
	for i in 4:
		check(_reach(i), "Reach screw %d while standing" % (i + 1))
		turn_bolt(10)
	check(LEGS in line.ready and game.town.pick_up(legs) and line.held == LEGS and process_load(LEGS, 10),
		"The legs give 10 scrap, once")
	check(game.town.pick_up(top) and line.held == TOP, "Take the wood top")
	check(not game.town.use_machine("Recycler") and line.held == TOP, "Only the Burner takes it")
	var collected := line.scrap
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and line.scrap == collected and not game.town.pick_up(top), "Burning wood pays nothing")

# Walk around the table until the screw is in view.
func _reach(index: int) -> bool:
	var screw: Vector3 = parts[LEGS].bolts[index].global_position
	var middle: Vector3 = parts[TOP].global_position
	for z: int in [1, -1]:
		player.global_position = Vector3(screw.x, 0.01, middle.z + z * 0.85)
		look(screw)
		if tool.target == parts[LEGS] and tool.bolt_index == index:
			return true
	return false

func _turn_over(goal: Vector3) -> void:
	check(sight(TOP), "Aim at the table")
	press_e()
	select_key(KEY_T)
	check(line.held_device == TABLE and game.town.device.upside_down(), "Pick it up and turn it over")
	player.global_position = goal + Vector3(0, 0.01, 1.4)
	player.eyes.look_at(goal + Vector3.UP * 0.4)
	check(game.town.drop_at(goal) and line.held_device.is_empty(), "Set it down upside down")
	await physics_frame
	await physics_frame

func _carry_whole() -> void:
	await _turn_over(Vector3(0, 0, -66))
	game.town.turn(parts[LEGS], 0, 10)
	check(sight(TOP) or sight(LEGS), "Aim at it again")
	press_e()
	select_key(KEY_T)
	select_key(KEY_R)
	var goal := Vector3(6, 0, -62)
	player.global_position = goal + Vector3(0, 0.01, 1.6)
	player.eyes.look_at(goal)
	check(game.town.drop_at(goal) and line.held_device.is_empty()
		and parts[TOP].global_position.is_equal_approx(goal + Vector3(0, 0.725, 0))
		and parts[LEGS].global_position.is_equal_approx(goal + Vector3(0, 0.35, 0)), "Turn it back and set it down on its legs")
	check(line.progress(LEGS, 0) == 1 and line.blocker(LEGS) == "Turn it over first", "It keeps its loose screw")

func _stage_one(key: String) -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": key, "x": 0, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Save the " + key)
	await restore()

# Fabric lifts off by hand and only the Burner takes it.
func _burn_fabric(id: String) -> void:
	var part: ScrapComponent = parts[id]
	check(part.data.material == "fabric" and part.bolts.is_empty() and sight(id), "Aim at the " + part.data.title)
	press_e()
	check(line.held == id and not game.town.use_machine("Recycler")
		and line.held == id, "Fabric stays in hand at the wrong station")
	var collected := line.scrap
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and line.scrap == collected and not game.town.pick_up(part), "Fabric burns once and pays nothing")

# Screws go in from behind, through the posts, and every one can be reached standing.
func _unscrew_back(id: String, count: int, frame: String) -> void:
	var part: ScrapComponent = parts[id]
	check(part.bolts.size() == count and part.bolts.all(func(screw: Node3D) -> bool: return screw.global_basis.z.z < -0.9)
		and parts[frame].data.holes.size() == count, "%d screws behind the %s" % [count, part.data.title.to_lower()])
	for i in count:
		check(sight(id, i), "Reach %s screw %d while standing" % [part.data.title.to_lower(), i + 1])
		turn_bolt(10)
	check(id in line.ready and game.town.pick_up(part) and line.held == id, "Take the " + part.data.title.to_lower())
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty(), "The wood burns")

func _take_frame(id: String, scrap: int) -> void:
	var part: ScrapComponent = parts[id]
	check(game.town.pick_up(part) and line.held == id and ScrapLine.scrap_for(part.data) == scrap
		and line.accept_component(id), "The %s gives %d scrap" % [part.data.title.to_lower(), scrap])
	check(not game.town.pick_up(part), "Only once")

# Two screws through each side rail, reachable with the chair on its legs.
func _unscrew_seat(id: String) -> void:
	var seat: ScrapComponent = parts[id]
	var screws := seat.bolts.map(func(screw: Node3D) -> Vector3: return screw.global_position - seat.global_position)
	check(screws.size() == 4 and screws.filter(func(at: Vector3) -> bool: return at.x > 0.25).size() == 2
		and screws.filter(func(at: Vector3) -> bool: return at.x < -0.25).size() == 2
		and screws.all(func(at: Vector3) -> bool: return absf(at.y) < 0.001), "Two screws on each side of the seat")
	check(not game.town.pick_up(seat), "The seat stays while it is screwed down")
	for i in 4:
		check(sight(id, i), "Reach seat screw %d while standing" % (i + 1))
		turn_bolt(10)
	check(id in line.ready and game.town.pick_up(seat) and line.held == id, "Lift the seat out")
	var collected := line.scrap
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and line.scrap == collected, "The seat burns and pays nothing")

func _chair() -> void:
	check(Devices.bounds("chair").is_equal_approx(AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.9, 0.5))),
		"The chair takes up 0.5 by 0.5 m and is 0.9 m high")
	await _stage_one("chair")
	var frame := TABLE + "/chair_frame"
	check(_mesh_count(TABLE + "/chair_seat", "PipedSeat") == 1 and _mesh_count(TABLE + "/chair_back", "FlutedWalnut") == 1,
		"The upholstery and walnut back are attached to their own removable loads")
	check(_mesh_count(frame, "SeatBore*") == 4 and _mesh_count(frame, "BackBore*") == 2,
		"The six seat and back mounts stay with the chair frame")
	check(line.blocker(frame) == "Remove Seat first", "The frame comes off last")
	_unscrew_seat(TABLE + "/chair_seat")
	check(line.blocker(frame) == "Remove Chair back first", "The back is still on the frame")
	_unscrew_back(TABLE + "/chair_back", 2, frame)
	_take_frame(frame, 10)

func _check_mattress() -> void:
	var part: ScrapComponent = parts[TABLE + "/mattress"]
	check(not parts.has(TABLE + "/bedding") and line.blocker(part.id).is_empty(),
		"The bare mattress lifts immediately with no separate bedding")
	var meshes := part.shell.find_children("*", "MeshInstance3D", true, false)
	check(meshes.size() == 1 and meshes[0].name == "Mattress", "Only the mattress sits on the slats")
	var bounds := AABB()
	for mesh: MeshInstance3D in meshes:
		var local := part.global_transform.affine_inverse() * mesh.global_transform
		bounds = bounds.merge(local * mesh.get_aabb())
	var target := (part.shape.shape as BoxShape3D).size
	check(AABB(-target * 0.5, target).grow(0.003).encloses(bounds) and (bounds.size - target).length() < 0.055,
		"The mattress follows the bed size and fits its removable load")

func _bed() -> void:
	check(Devices.bounds("bed").is_equal_approx(AABB(Vector3(-0.5, 0, -1.05), Vector3(1, 0.9, 2.1))),
		"The bed takes up 1 by 2.1 m")
	await _stage_one("bed")
	_check_mattress()
	var frame := TABLE + "/bed_frame"
	_burn_fabric(TABLE + "/mattress")
	check(line.blocker(frame) == "Remove Headboard first", "The headboard is still on the frame")
	_unscrew_back(TABLE + "/headboard", 4, frame)
	_take_frame(frame, 15)

# The single bed's design, wider: with a middle leg.
func _double_bed() -> void:
	check(Devices.bounds("double_bed").is_equal_approx(AABB(Vector3(-0.8, 0, -1.05), Vector3(1.6, 0.9, 2.1))),
		"The double bed takes up 1.6 by 2.1 m")
	await _stage_one("double_bed")
	_check_mattress()
	var frame := TABLE + "/bed_frame"
	var middle_leg := AABB(Vector3(-0.03, -0.45, -0.03), Vector3(0.06, 0.24, 0.06))
	check(Devices.recipe("double_bed").art.frame_sections(parts[frame].data).any(
		func(section: AABB) -> bool: return section.is_equal_approx(middle_leg)), "A middle leg holds up the wide bed")
	_burn_fabric(TABLE + "/mattress")
	check(line.blocker(frame) == "Remove Headboard first", "The double headboard is still on the frame")
	_unscrew_back(TABLE + "/headboard", 4, frame)
	_take_frame(frame, 15)

func _mesh_count(id: String, pattern: String) -> int:
	var part: ScrapComponent = parts[id]
	return part.shell.find_children(pattern, "MeshInstance3D", true, false).size()

func _check_drawer_bank(id: String, frame: String, count: int) -> void:
	var part: ScrapComponent = parts[id]
	var trays := part.shell.find_children("DrawerTray", "Node3D", true, false)
	check(trays.size() == count and trays.all(func(tray: Node) -> bool: return tray.get_child_count() == 4)
		and _mesh_count(id, "DrawerFront") == count, "Each drawer has an open tray and front on the same load")
	check(_mesh_count(frame, "Runner*") == count * 2, "Two runners per drawer stay on the cabinet")

# Drawers lift out by hand and the top is screwed on; the steel box comes last.
func _chest_of_drawers() -> void:
	check(Devices.bounds("chest_of_drawers").is_equal_approx(AABB(Vector3(-0.5, 0, -0.25), Vector3(1, 0.9, 0.5))),
		"The chest of drawers takes up 1 by 0.5 m and is 0.9 m high")
	await _stage_one("chest_of_drawers")
	var drawers := TABLE + "/drawers"
	var top := TABLE + "/chest_top"
	var box := TABLE + "/chest_box"
	_check_drawer_bank(drawers, box, 3)
	check(_mesh_count(top, "ChestTop") == 1, "The walnut top is a separate load")
	check([drawers, top, box].all(func(id: String) -> bool: return not parts[id].shell.find_children("*", "MeshInstance3D", true, false).is_empty()),
		"Drawers, top and box are all drawn")
	check(line.blocker(box) == "Remove Drawers first", "Drawers and top before the box")
	check(parts[drawers].bolts.is_empty() and sight(drawers), "Aim at the drawers, no screws on them")
	_burn_wood(drawers)
	check(line.blocker(box) == "Remove Chest top first", "The top is still on")
	_four_screws(top)
	_burn_wood(top)
	_take_frame(box, 10)

func _check_inlaid_table(label: String) -> void:
	var tabletop: ScrapComponent = parts[TOP]
	var slab := tabletop.shell.find_child("InlaidWalnut", true, false) as MeshInstance3D
	# The brass inlay has zero thickness. Measure the actual vertices rather
	# than the rendering bounds, which can pad a planar surface for culling.
	var surfaces := slab.mesh.get_surface_count() if slab != null and slab.mesh != null else 0
	var bounds := AABB()
	for i in surfaces:
		var vertices: PackedVector3Array = slab.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			bounds = bounds.expand(slab.transform * vertex)
	var target: Vector3 = tabletop.data.size
	check(surfaces == 3 and bounds.is_equal_approx(AABB(-target * 0.5, target)),
		"Walnut slab, edge and inlay match the top %s (got %d surfaces and bounds %s)" % [target, surfaces, bounds])
	var bores := tabletop.shell.find_children("TopBore*", "MeshInstance3D", true, false)
	var frame: ScrapComponent = parts[LEGS]
	var plates := frame.shell.find_children("MountPlate*", "MeshInstance3D", true, false)
	var seated := bores.size() == 4 and plates.size() == 4 and frame.bolts.size() == 4
	for plate: MeshInstance3D in plates:
		var contact := plate.to_global(Vector3.UP * plate.get_aabb().end.y)
		seated = seated and bores.any(func(bore: Node3D) -> bool: return bore.global_position.distance_to(contact) < 0.001)
	check(seated and _mesh_count(LEGS, "CoffeeFrame") == 1, "Each %s plate meets an underside bore" % label)

func _low_table() -> void:
	check(Devices.bounds("low_table").is_equal_approx(AABB(Vector3(-0.5, 0, -0.3), Vector3(1, 0.4, 0.6))),
		"The low table takes up 1 by 0.6 m and is 0.4 m high")
	await _stage_one("low_table")
	_check_inlaid_table("coffee table")
	check(line.blocker(LEGS) == "Turn it over first" and line.blocker(TOP) == "Turn it over first",
		"Nothing comes off the low table while it stands on its legs")
	await _turn_over(Vector3(0, 0, -66))
	check(line.blocker(TOP) == "Remove Table legs first", "Its legs come off before the top")
	for i in 4:
		check(_reach(i), "Reach low table screw %d while standing" % (i + 1))
		turn_bolt(10)
	_take_frame(LEGS, 10)
	line.advance(30)
	check(game.town.pick_up(parts[TOP]), "Take the low top")
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty(), "The low top burns")
	await _set_on_low_table()

# Things can be set on it, and nothing then comes off it.
func _set_on_low_table() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "low_table", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "microwave", "x": 20, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage a microwave beside the low table")
	await restore()
	check(game.town.pick_up_device(parts["device_2/shell"]), "Carry the microwave")
	var top: ScrapComponent = parts[TOP]
	var over := top.global_position + Vector3.UP * 0.025
	player.global_position = Vector3(over.x, 0.01, over.z + 1.3)
	await physics_frame
	await physics_frame
	look(over)
	press_e()
	await physics_frame
	await physics_frame
	check(line.held_device.is_empty() and line.load_blocker(TOP) == "Take the load off the top first"
		and not game.town.pick_up_device(parts[LEGS]), "The microwave rests on the low table")

func _check_upholstery(key: String) -> void:
	# Both sofa pads travel together. Dropped or mounted, the cloth and trim
	# must stay inside the load's footprint and fill the space the player hits.
	for suffix: String in ["_seat", "_back"]:
		var part: ScrapComponent = parts[TABLE + "/" + key + suffix]
		var art := AABB()
		for mesh: MeshInstance3D in part.shell.find_children("*", "MeshInstance3D", true, false):
			var local := part.global_transform.affine_inverse() * mesh.global_transform
			art = art.merge(local * mesh.get_aabb())
		var target := (part.shape.shape as BoxShape3D).size
		check(art.get_center().length() < 0.01 and (art.size - target).length() < 0.015,
			"%s%s upholstery follows its removable load" % [key, suffix])
	var back: ScrapComponent = parts[TABLE + "/" + key + "_back"]
	var frame: ScrapComponent = parts[TABLE + "/" + key + "_frame"]
	var sections: Array[AABB] = Devices.recipe(key).art.frame_sections(frame.data)
	var center := frame.to_local(back.global_position)
	var half: Vector3 = back.data.size * 0.5
	var backing := center + Vector3.FORWARD * (half.z - 0.001)
	var bottom := center + Vector3.DOWN * (half.y - 0.001)
	# Check both pads separately on the sofa, where the deck is widest.
	var offsets := [-half.x * 0.5, half.x * 0.5] if key == "sofa" else [0.0]
	for offset: float in offsets:
		check(sections[10].has_point(backing + Vector3.RIGHT * offset)
			and sections[12].has_point(bottom + Vector3.RIGHT * offset)
			and sections[12].intersects(sections[4]),
			"The %s back cushion bears against steel and sits on the welded rear ledge" % key)

func _sofa() -> void:
	check(Devices.bounds("sofa").is_equal_approx(AABB(Vector3(-0.95, 0, -0.45), Vector3(1.9, 0.8, 0.9))),
		"The sofa takes up 1.9 by 0.9 m and is 0.8 m high")
	await _stage_one("sofa")
	_check_upholstery("sofa")
	var frame := TABLE + "/sofa_frame"
	check(line.blocker(frame) == "Remove Back cushions first", "The sofa frame comes off last")
	_burn_fabric(TABLE + "/sofa_back")
	check(line.blocker(frame) == "Remove Seat cushions first", "The seat cushions are still on it")
	_burn_fabric(TABLE + "/sofa_seat")
	_take_frame(frame, 15)

# Three pairs lift off by hand, a child's among them; the steel rack comes last.
func _shoe_rack() -> void:
	check(Devices.bounds("shoe_rack").is_equal_approx(AABB(Vector3(-0.4, 0, -0.15), Vector3(0.8, 0.445, 0.3))),
		"The shoe rack takes up 0.8 by 0.3 m and is 0.445 m high with its shoes")
	await _stage_one("shoe_rack")
	var frame := TABLE + "/shoe_frame"
	check(parts.size() == 4 and parts.values().all(func(part: ScrapComponent) -> bool: return part.bolts.is_empty()),
		"Three pairs and a rack, no fasteners")
	for shoes: String in ["boots", "trainers", "child_shoes"]:
		check(not game.town.pick_up(parts[frame]), "The rack stays while shoes are on it")
		_burn_fabric(TABLE + "/" + shoes)
	_take_frame(frame, 10)

func _armchair() -> void:
	check(Devices.bounds("armchair").is_equal_approx(AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 0.8, 0.8))),
		"The armchair takes up 0.8 by 0.8 m and is 0.8 m high")
	await _stage_one("armchair")
	_check_upholstery("armchair")
	var frame := TABLE + "/armchair_frame"
	check(parts.size() == 3 and parts.values().all(func(part: ScrapComponent) -> bool: return part.bolts.is_empty())
		and line.blocker(frame) == "Remove Back cushion first", "Two cushions and a frame, no fasteners")
	_burn_fabric(TABLE + "/armchair_back")
	check(line.blocker(frame) == "Remove Seat cushion first", "The seat cushion is still on it")
	_burn_fabric(TABLE + "/armchair_seat")
	_take_frame(frame, 10)

func _garden_chair() -> void:
	check(Devices.bounds("garden_chair").is_equal_approx(AABB(Vector3(-0.27, 0, -0.31), Vector3(0.54, 0.85, 0.62))),
		"The garden chair takes up 0.54 by 0.62 m and is 0.85 m high")
	await _stage_one("garden_chair")
	var frame := TABLE + "/garden_frame"
	var cloth := TABLE + "/garden_cloth"
	check(_mesh_count(cloth, "WovenSling") == 1 and _mesh_count(cloth, "FrontSleeve") == 1
		and _mesh_count(cloth, "BackSleeve") == 1 and _mesh_count(frame, "Pivot*") == 2,
		"The woven sling lifts off with both sleeves and leaves the two pivots on the frame")
	check(parts.size() == 2 and parts.values().all(func(part: ScrapComponent) -> bool: return part.bolts.is_empty())
		and line.blocker(frame) == "Remove Chair cloth first", "A slung cloth and a frame, no fasteners")
	_burn_fabric(cloth)
	_take_frame(frame, 10)

# Ceramic and glass lift off by hand, pay nothing and only the Burner takes it.
func _discard(id: String) -> void:
	var part: ScrapComponent = parts[id]
	check(part.data.material in ["ceramic", "glass"] and sight(id), "Aim at the " + part.data.title.to_lower())
	press_e()
	check(line.held == id and not game.town.use_machine("Recycler") and line.held == id,
		"The Recycler refuses the " + part.data.title.to_lower())
	var collected := line.scrap
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and line.scrap == collected and not game.town.pick_up(part),
		"The %s is discarded once and pays nothing" % part.data.title.to_lower())

func _unscrew(id: String) -> void:
	var part: ScrapComponent = parts[id]
	check(part.bolts.size() == 2, "Two fasteners hold the " + part.data.title.to_lower())
	for i in 2:
		check(sight(id, i), "Reach %s fastener %d while standing" % [part.data.title.to_lower(), i + 1])
		turn_bolt(10)
	check(id in line.ready, "The %s is free" % part.data.title.to_lower())

func _toilet() -> void:
	check(Devices.bounds("toilet").is_equal_approx(AABB(Vector3(-0.2, 0, -0.35), Vector3(0.4, 0.8, 0.7))),
		"The toilet takes up 0.4 by 0.7 m and is 0.8 m high")
	await _stage_one("toilet")
	var toilet: ScrapComponent = parts[TABLE + "/bowl"]
	check(parts.size() == 1 and toilet.bolts.is_empty(), "The toilet is one ceramic piece")
	check(_mesh_count(toilet.id, "FootAndBowl") == 1 and _mesh_count(toilet.id, "SeatRing") == 1
		and _mesh_count(toilet.id, "Cistern") == 1 and _mesh_count(toilet.id, "FlushButton") == 1,
		"The curved foot, bowl, seat and cistern fittings travel together")
	_discard(toilet.id)

func _check_mounts(fitting: String, ceramic: String) -> void:
	var part: ScrapComponent = parts[fitting]
	var base: ScrapComponent = parts[ceramic]
	var holes := base.shell.find_children("MountBore*", "MeshInstance3D", true, false)
	check(holes.size() == 2, "Two empty holes stay with the " + base.data.title.to_lower())
	for bolt in part.bolts:
		var axis := bolt.global_position
		check(holes.any(func(hole: Node3D) -> bool:
			return Vector2(hole.global_position.x - axis.x, hole.global_position.z - axis.z).length() < 0.001),
			"A mounting hole lies directly beneath each fastener")

func _sink() -> void:
	check(Devices.bounds("sink").is_equal_approx(AABB(Vector3(-0.3, 0, -0.25), Vector3(0.6, 0.9, 0.5))),
		"The sink takes up 0.6 by 0.5 m and is 0.9 m high")
	await _stage_one("sink")
	var tap := TABLE + "/tap"
	var basin := TABLE + "/basin"
	var stand := TABLE + "/sink_stand"
	_check_mounts(tap, basin)
	check(_mesh_count(tap, "MixerPlate") == 1 and _mesh_count(basin, "WashBasin") == 1
		and _mesh_count(stand, "BasinStand") == 1, "The mixer, porcelain shell and stand are separate loads")
	for label: String in ["BasinStand", "BasinFerrules"]:
		var piece := parts[stand].shell.find_child(label, true, false) as MeshInstance3D
		check(piece != null and piece.mesh != null and piece.mesh.get_surface_count() == 1
			and piece.material_override != null and piece.material_override == piece.mesh.surface_get_material(0),
			label + " carries its own finish for the Recycler")
	check(line.blocker(basin) == "Remove Tap first" and line.blocker(stand) == "Remove Tap first", "Tap, basin, then stand")
	_unscrew(tap)
	_take_frame(tap, 5)
	line.advance(30)
	_discard(basin)
	_take_frame(stand, 10)

# Back, then the motherboard, then the case. It stands on the low table.
func _television() -> void:
	check(Devices.bounds("television").is_equal_approx(AABB(Vector3(-0.5, 0, -0.2), Vector3(1, 0.7, 0.4))),
		"The television takes up 1 by 0.4 m and is 0.7 m high")
	await _stage_one("television")
	var back: ScrapComponent = parts[TABLE + "/back"]
	var board := TABLE + "/board"
	var casing := TABLE + "/case"
	check(line.blocker(board) == "Remove Television back first" and not line.blocker(casing).is_empty(),
		"The back comes off first and the case last")
	check(back.bolts.size() == 4 and back.bolts.all(func(screw: Node3D) -> bool: return screw.global_basis.z.z < -0.9),
		"Four screws, all from behind")
	for i in 4:
		check(sight(back.id, i), "Reach back screw %d while standing" % (i + 1))
		turn_bolt(10)
	_take_frame(back.id, 5)
	line.advance(30)
	for i in parts[board].bolts.size():
		check(sight(board, i), "Reach motherboard screw %d through the open back" % (i + 1))
		turn_bolt(10)
	check(board in line.ready and game.town.pick_up(parts[board]) and line.held == board
		and ScrapLine.Slots.accepts(parts[board].data), "The motherboard comes out whole")
	check(game.town.drop_at(Vector3(-15, 0.3, -62)) and ScrapLine.scrap_for(parts[board].data) == 0, "It pays no scrap")
	_take_frame(casing, 10)
	await _stack_television()

func _stack_television() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "low_table", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "television", "x": 20, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage a television beside the low table")
	await restore()
	check(game.town.pick_up_device(parts["device_2/case"]), "Carry the television")
	var over: Vector3 = parts[TOP].global_position + Vector3.UP * 0.025
	player.global_position = Vector3(over.x, 0.01, over.z + 1.3)
	await physics_frame
	await physics_frame
	look(over)
	press_e()
	await physics_frame
	await physics_frame
	check(line.held_device.is_empty() and line.load_blocker(TOP) == "Take the load off the top first"
		and absf(parts["device_2/case"].global_position.y - 0.75) < 0.02, "The television stands on the low table")

# Glass screen, then the pipe, then the tray.
func _shower() -> void:
	check(Devices.bounds("shower").is_equal_approx(AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 2.1, 1))),
		"The shower takes up 1 by 1 m and is 2.1 m high")
	await _stage_one("shower")
	var screen := TABLE + "/screen"
	var pipe := TABLE + "/shower_pipe"
	var tray := TABLE + "/tray"
	check(line.blocker(pipe, 0) == "Remove Glass screen first" and line.blocker(tray) == "Remove Glass screen first",
		"Screen, pipe, then tray")
	check(parts[screen].data.material == "glass", "The screen is glass")
	var glass: ScrapComponent = parts[screen]
	var panes := glass.shell.find_children("ClearPane*", "MeshInstance3D", true, false)
	check(panes.size() == 2 and panes.all(func(pane: MeshInstance3D) -> bool:
		var finish := pane.material_override as StandardMaterial3D
		return (finish != null and finish.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
			and finish.albedo_color.a > 0.0 and finish.albedo_color.a < 0.4
			and pane.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)),
		"Both panes let the player see the pipe through the screen")
	_check_mounts(pipe, tray)
	check(_mesh_count(pipe, "ShowerRose") == 1 and _mesh_count(pipe, "SprayJets") == 1
		and _mesh_count(pipe, "MixerLever") == 1 and _mesh_count(tray, "DrainCap") == 1,
		"The rose and mixer stay on the pipe while the drain stays in the tray")
	_discard(screen)
	_unscrew(pipe)
	_take_frame(pipe, 5)
	line.advance(30)
	_discard(tray)

# A 2 by 2 m bathroom holds all three, with a 0.8 m square left to stand in.
func _bathroom_room() -> void:
	var layout := PlotLayout.new()
	var standing := Rect2(-0.9, -69.9, 0.8, 0.8)
	var clear := true
	for piece: Array in [["shower", -5, -705, 0], ["toilet", 5, -706, 0], ["sink", 5, -693, 2]]:
		var item := {"key": piece[0], "x": piece[1], "z": piece[2], "turn": piece[3]}
		var problem := layout.floor_problem(item)
		check(problem.is_empty(), "The %s fits in the bathroom %s" % [piece[0], problem])
		layout.floor_devices["device_%d" % (layout.floor_devices.size() + 1)] = item
		var box := layout.floor_pose(item) * Devices.bounds(piece[0])
		var taken := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		clear = clear and not taken.intersects(standing) and Rect2(-1, -71, 2, 2).grow(0.001).encloses(taken)
	check(clear, "All three stay inside 2 by 2 m and leave room to stand")

# Four screws from the sides hold the wood, two on each.
func _side_screws(id: String, reach: float) -> void:
	var part: ScrapComponent = parts[id]
	var sides := part.bolts.map(func(screw: Node3D) -> float: return screw.global_position.x - part.global_position.x)
	check(sides.filter(func(x: float) -> bool: return x > reach).size() == 2
		and sides.filter(func(x: float) -> bool: return x < -reach).size() == 2,
		"Two screws on each side of the " + part.data.title.to_lower())
	_four_screws(id)

func _four_screws(id: String) -> void:
	var part: ScrapComponent = parts[id]
	check(part.bolts.size() == 4 and not game.town.pick_up(part), "The %s stays while screwed down" % part.data.title.to_lower())
	for i in 4:
		check(sight(id, i), "Reach %s screw %d while standing" % [part.data.title.to_lower(), i + 1])
		turn_bolt(10)
	check(id in line.ready, "The %s is free" % part.data.title.to_lower())

func _burn_wood(id: String) -> void:
	check(parts[id].data.material == "wood" and game.town.pick_up(parts[id]) and line.held == id,
		"Lift off the " + parts[id].data.title.to_lower())
	var collected := line.scrap
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and line.scrap == collected, "The wood burns and pays nothing")

func _wardrobe() -> void:
	check(Devices.bounds("wardrobe").is_equal_approx(AABB(Vector3(-0.5, 0, -0.3), Vector3(1, 2, 0.6))),
		"The wardrobe takes up 1 by 0.6 m and is 2 m high")
	await _stage_one("wardrobe")
	var doors := TABLE + "/wardrobe_doors"
	var box := TABLE + "/wardrobe_box"
	var pair: ScrapComponent = parts[doors]
	var casing: ScrapComponent = parts[box]
	var pulls := pair.shell.find_children("Pull", "MeshInstance3D", true, false)
	check(pulls.size() == 2 and pair.shell.find_children("FlutedWalnut", "MeshInstance3D", true, false).size() == 2,
		"Both walnut fronts and their pulls travel on one load")
	var bores := casing.shell.find_children("SideBore*", "MeshInstance3D", true, false)
	var seated := bores.size() == 4
	for screw: Node3D in pair.bolts:
		var seat: Vector3 = screw.global_position - screw.global_basis.z * pair.data.hardware.height * 0.5
		seated = seated and bores.any(func(bore: Node3D) -> bool: return bore.global_position.distance_to(seat) < 0.001)
	check(seated, "Each wardrobe screw sits on a hole in the steel casing")
	check(line.blocker(box) == "Remove Wardrobe doors first", "Doors before the box")
	_side_screws(doors, 0.45)
	_burn_wood(doors)
	var rail := casing.shell.find_child("HangingRail", true, false) as MeshInstance3D
	var shelf := casing.shell.find_child("HatShelf", true, false) as MeshInstance3D
	check(rail != null and shelf != null and rail.global_position.y < shelf.global_position.y
		and bores.all(func(bore: Node3D) -> bool: return bore.is_visible_in_tree()),
		"The rail, shelf and empty screw holes stay with the open box")
	_take_frame(box, 15)

# Drawers first, then the small doors over them, then the tall doors, then the frame.
func _dressing() -> void:
	check(Devices.bounds("dressing").is_equal_approx(AABB(Vector3(-1, 0, -0.3), Vector3(2, 2, 0.6))),
		"The dressing takes up 2 by 0.6 m and is 2 m high")
	await _stage_one("dressing")
	var drawers := TABLE + "/dressing_drawers"
	var middle := TABLE + "/middle_doors"
	var left := TABLE + "/left_doors"
	var right := TABLE + "/right_doors"
	var frame := TABLE + "/dressing_frame"
	_check_drawer_bank(drawers, frame, 5)
	# The top tray conceals the door screws until the player lifts the drawer bank.
	var upper := parts[drawers].shell.find_child("Drawer4", true, false) as Node3D
	var face: MeshInstance3D = upper.get_node_or_null("DrawerFront") as MeshInstance3D if upper else null
	var covered: bool = face != null and parts[middle].bolts.size() == 4
	for screw: Node3D in parts[middle].bolts:
		if not covered:
			break
		var tip := screw.to_global(Vector3.BACK * (parts[middle].data.hardware.height * 0.5 + 0.001))
		var point := face.to_local(tip)
		var bounds := face.get_aabb()
		covered = point.z < bounds.position.z and bounds.has_point(Vector3(point.x, point.y, bounds.get_center().z))
	check(covered, "The middle door screw heads sit behind the drawer front")
	for pair: String in [left, right]:
		check(_mesh_count(pair, "FlutedWalnut") == 2 and _mesh_count(pair, "Pull") == 2,
			"Both tall doors and pulls lift together")
	check(_mesh_count(frame, "HangingRail*") == 2 and _mesh_count(frame, "Shelf*") == 4,
		"The dressing cabinet retains the hanging rails and shelves")
	check(line.blocker(middle) == "Remove Dressing drawers first" and line.blocker(left) == "Remove Middle doors first"
		and line.blocker(right) == "Remove Middle doors first" and not line.blocker(frame).is_empty(),
		"Drawers, middle doors, tall doors, frame")
	check(parts[drawers].bolts.is_empty() and sight(drawers), "Aim at the drawers, no screws on them")
	_burn_wood(drawers)
	check(parts[middle].bolts.size() == 4 and parts[middle].bolts.all(func(screw: Node3D) -> bool: return screw.global_position.y < 0.87),
		"The middle doors' screws are under the doors, behind the drawers")
	_unfasten_reached(middle)
	_burn_wood(middle)
	_side_screws(left, 0.3)
	_burn_wood(left)
	check(line.blocker(frame) == "Remove Right doors first", "The frame waits for the last doors")
	_side_screws(right, 0.3)
	_burn_wood(right)
	_take_frame(frame, 15)

func _counter() -> void:
	check(Devices.bounds("counter").is_equal_approx(AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1, 1))),
		"The counter is a 1 m cube")
	await _stage_one("counter")
	var top := TABLE + "/counter_top"
	var box := TABLE + "/counter_box"
	check(line.blocker(box) == "Remove Counter top first", "Worktop before the cabinet")
	_four_screws(top)
	_burn_wood(top)
	_take_frame(box, 15)

func _sink_counter() -> void:
	await _stage_one("sink_counter")
	var tap := TABLE + "/tap"
	var basin := TABLE + "/basin"
	var top := TABLE + "/sink_top"
	var box := TABLE + "/counter_box"
	check(line.blocker(basin) == "Remove Tap first" and line.blocker(top, 0) == "Remove Basin first"
		and line.blocker(box) == "Remove Tap first", "Tap, basin, worktop, cabinet")
	_unscrew(tap)
	_take_frame(tap, 5)
	line.advance(30)
	_discard(basin)
	_four_screws(top)
	_burn_wood(top)
	_take_frame(box, 15)

func _bookshelf() -> void:
	check(Devices.bounds("bookshelf").is_equal_approx(AABB(Vector3(-0.4, 0, -0.15), Vector3(0.8, 1.8, 0.3))),
		"The bookshelf takes up 0.8 by 0.3 m and is 1.8 m high")
	await _stage_one("bookshelf")
	var shelves := [TABLE + "/shelf_bottom", TABLE + "/shelf_low", TABLE + "/shelf_high", TABLE + "/shelf_top"]
	var battens := [TABLE + "/batten_left", TABLE + "/batten_right"]
	var frame := TABLE + "/bookshelf_frame"
	var frame_part: ScrapComponent = parts[frame]
	var bores := frame_part.shell.find_children("ShelfBore*", "MeshInstance3D", true, false)
	var rails: Array[AABB] = Devices.recipe("bookshelf").art.collision(frame_part.data)
	var screws: Array[Node3D] = []
	for shelf: String in shelves:
		var part: ScrapComponent = parts[shelf]
		screws.append_array(part.bolts)
		check(_mesh_count(shelf, "WalnutShelf") == 1 and part.wall_sections.size() == 1
			and part.bolts.size() == 4, "One mesh and collider, four side screws on the " + part.data.title.to_lower())
	check(bores.size() == screws.size() and _mesh_count(frame, "ShelfFrame") == 1, "Four bores on the frame per shelf")
	for bore: MeshInstance3D in bores:
		var point := frame_part.to_local(bore.global_position)
		var inside := point.move_toward(Vector3(0, point.y, point.z), 0.001)
		check(rails.any(func(rail: AABB) -> bool: return rail.has_point(inside))
			and screws.any(func(head: Node3D) -> bool:
				var offset := head.global_position - bore.global_position
				return offset.length() < 0.02 and offset.cross(head.global_basis.z).length() < 0.001),
			"Each shelf screw lines up with a bore on a solid side rail")
	var rear_bores := frame_part.shell.find_children("BattenBore*", "MeshInstance3D", true, false)
	check(rear_bores.size() == 4, "The top and bottom crossbars carry two battens")
	for id: String in battens:
		var part: ScrapComponent = parts[id]
		check(_mesh_count(id, "RearBatten") == 1 and part.bolts.size() == 2 and part.bolts.all(func(head: Node3D) -> bool:
			return rear_bores.any(func(bore: Node3D) -> bool:
				var offset := head.global_position - bore.global_position
				return offset.length() < 0.04 and offset.cross(head.global_basis.z).length() < 0.001)),
			"Each rear batten has its own screws into the crossbars")
	check(_mesh_count(TABLE + "/books_low", "BoundVolumes") == 1 and _mesh_count(TABLE + "/books_high", "BoundVolumes") == 1,
		"Each collection of bound books travels with its own load")
	check(line.blocker(frame) == "Remove Books first" and line.blocker(shelves[1]) == "Remove Books first"
		and line.blocker(shelves[2]) == "Remove Books first" and line.blocker(shelves[0]).is_empty()
		and line.blocker(shelves[3]).is_empty(), "Books only block the boards they stand on")
	check(game.town.pick_up_device(parts[frame]) and game.town.device.members.size() == 9,
		"The books ride along when the bookshelf is carried")
	await _stage_one("bookshelf")
	_side_screws(shelves[3], 0.39)
	_burn_wood(shelves[3])
	await physics_frame
	check(parts[shelves[3]].collision_layer == 0 and parts[shelves[2]].collision_layer == 2
		and parts[TABLE + "/books_high"].collision_layer == 2, "Removing the top shelf only clears its own collider")
	_bookshelf_book_row(TABLE + "/books_low")
	check(line.blocker(shelves[1]).is_empty() and line.blocker(shelves[2]) == "Remove Books first",
		"Clearing the low books only unlocks their own shelf")
	_side_screws(shelves[1], 0.39)
	_burn_wood(shelves[1])
	_bookshelf_book_row(TABLE + "/books_high")
	for shelf: String in [shelves[0], shelves[2]]:
		_side_screws(shelf, 0.39)
		_burn_wood(shelf)
	for id: String in battens:
		check(not line.blocker(frame).is_empty(), "The frame still holds a batten")
		var part: ScrapComponent = parts[id]
		for i in part.bolts.size():
			check(sight(id, i), "Reach %s screw %d from the front" % [part.data.title.to_lower(), i + 1])
			turn_bolt(10)
		_burn_wood(id)
	_take_frame(frame, 10)

func _bookshelf_book_row(books: String) -> void:
	check(sight(books), "Aim at the books between the shelves")
	press_e()
	check(line.held == books, "E picks up the row of books")
	var collected := line.scrap
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and line.scrap == collected and not game.town.pick_up(parts[books]),
		"The books burn once and pay nothing")

# Doors and top off in either order, then the box. The television stands on it.
func _tv_cabinet() -> void:
	check(Devices.bounds("tv_cabinet").is_equal_approx(AABB(Vector3(-0.7, 0, -0.25), Vector3(1.4, 0.5, 0.5))),
		"The TV cabinet takes up 1.4 by 0.5 m and is 0.5 m high")
	await _stage_one("tv_cabinet")
	var doors := TABLE + "/tv_doors"
	var top := TABLE + "/tv_top"
	var box := TABLE + "/tv_box"
	check(_mesh_count(doors, "FlutedWalnut") == 2 and _mesh_count(doors, "BrassPull") == 2,
		"Both fluted fronts and brass handles come off with the cabinet doors")
	check(_mesh_count(top, "WalnutTop") == 1 and _mesh_count(box, "RecessedBase") == 1,
		"The recessed base stays with the cabinet when the top lifts off")
	check(line.blocker(box) == "Remove Cabinet doors first", "Doors and top before the box")
	_side_screws(doors, 0.65)
	_burn_wood(doors)
	check(line.blocker(box) == "Remove Cabinet top first", "The top is still on")
	_side_screws(top, 0.65)
	_burn_wood(top)
	_take_frame(box, 10)
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "tv_cabinet", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "television", "x": 20, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage a television beside the TV cabinet")
	await restore()
	check(game.town.pick_up_device(parts["device_2/case"]), "Carry the television to the cabinet")
	var over: Vector3 = parts[top].global_position + Vector3.UP * 0.02
	player.global_position = Vector3(over.x, 0.01, over.z + 1.3)
	await physics_frame
	await physics_frame
	look(over)
	press_e()
	await physics_frame
	await physics_frame
	check(line.held_device.is_empty() and absf(parts["device_2/case"].global_position.y - 0.85) < 0.02,
		"The television stands on the TV cabinet")
	check([doors, top, box].all(func(id: String) -> bool: return not game.town.pick_up(parts[id]))
		and line.load_blocker(top) == "Take the load off the top first"
		and line.load_blocker(doors) == "Take the load off the top first"
		and not game.town.pick_up_device(parts[box]), "Nothing comes off the cabinet under the television")

# Cover, what is behind it, the two jacket halves, then the tank.
func _water_heater() -> void:
	check(Devices.bounds("water_heater").is_equal_approx(AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 1.7, 0.6))),
		"The water heater takes up 0.6 by 0.6 m and is 1.7 m high")
	await _stage_one("water_heater")
	var front := TABLE + "/front"
	var tank := TABLE + "/tank"
	check(line.blocker(TABLE + "/element") == "Remove Service cover first"
		and line.blocker(TABLE + "/board") == "Remove Service cover first" and not line.blocker(front).is_empty()
		and line.blocker(TABLE + "/back") == "Remove Front jacket first", "The cover comes off first, the back jacket after the front")
	_take_screwed(TABLE + "/cover", 5)
	for id: String in [TABLE + "/board", TABLE + "/element"]:
		_unfasten_reached(id)
		check(game.town.pick_up(parts[id]) and line.held == id and ScrapLine.Slots.accepts(parts[id].data)
			and game.town.drop_at(Vector3(-15 + line.dropped.size(), 0.3, -62)),
			"The %s comes out whole" % parts[id].data.title.to_lower())
	_take_screwed(front, 10)
	_take_screwed(TABLE + "/back", 10)
	_take_frame(tank, 15)

# Three ways in: the control panel, the front door and the back. The exchanger comes last.
func _boiler() -> void:
	check(Devices.bounds("boiler").is_equal_approx(AABB(Vector3(-0.35, 0, -0.3), Vector3(0.7, 1.5, 0.6))),
		"The boiler takes up 0.7 by 0.6 m and is 1.5 m high")
	await _stage_one("boiler")
	var frame := TABLE + "/frame"
	var behind := {"board": ["console", "Control panel"], "burner": ["door", "Front door"], "pump": ["back", "Back panel"]}
	for key: String in behind:
		check(line.blocker(TABLE + "/" + key) == "Remove %s first" % behind[key][1], "The %s is behind the %s" % [key, behind[key][1].to_lower()])
	check(not line.blocker(frame).is_empty(), "The exchanger is held until everything is off")
	for key: String in behind:
		_take_screwed(TABLE + "/" + behind[key][0], 5 if key == "board" else 10)
		var id := TABLE + "/" + key
		_unfasten_reached(id)
		check(game.town.pick_up(parts[id]) and line.held == id and ScrapLine.Slots.accepts(parts[id].data)
			and game.town.drop_at(Vector3(-15 + line.dropped.size(), 0.3, -62)),
			"The %s comes out whole" % parts[id].data.title.to_lower())
	for key: String in ["lid", "left", "right"]:
		check(not line.blocker(frame).is_empty(), "The exchanger waits for the " + key)
		_take_screwed(TABLE + "/" + key, 5 if key == "lid" else 10)
	_take_frame(frame, 15)

# Outer sheets, then the fan and motor, the board, the compressor, the coil and the frame.
func _air_conditioner() -> void:
	check(Devices.bounds("air_conditioner").is_equal_approx(AABB(Vector3(-0.5, 0, -0.25), Vector3(1, 0.76, 0.5))),
		"The air conditioner takes up 1 by 0.5 m and is 0.76 m high")
	await _stage_one("air_conditioner")
	var at := TABLE + "/"
	var chassis := at + "chassis"
	check(line.blocker(at + "fan") == "Remove Front grille first" and line.blocker(at + "motor") == "Remove Fan blade first"
		and line.blocker(at + "board") == "Remove Top lid first"
		and line.blocker(at + "compressor") == "Remove Service cover first" and not line.blocker(at + "coil").is_empty(),
		"Each part waits for what covers it")
	_take_screwed(at + "grille", 10)
	_take_screwed(at + "fan", 5)
	_take_intact(at + "motor")
	_take_screwed(at + "cover", 5)
	_take_intact(at + "compressor")
	check(line.blocker(at + "coil") == "Remove Top lid first", "The lid sits over the coil")
	_take_screwed(at + "top", 5)
	_take_intact(at + "board")
	_take_screwed(at + "coil", 10)
	check(not line.blocker(chassis).is_empty(), "The frame stays until the last panel is off")
	_take_screwed(at + "left", 5)
	_take_frame(chassis, 15)

func _take_intact(id: String) -> void:
	_unfasten_reached(id)
	check(game.town.pick_up(parts[id]) and line.held == id and ScrapLine.Slots.accepts(parts[id].data)
		and game.town.drop_at(Vector3(-15 + line.dropped.size(), 0.3, -62)),
		"The %s comes out whole" % parts[id].data.title.to_lower())

# Three ways in: the lid from the top, the panel at the front, the cover at the back.
func _chest_freezer() -> void:
	check(Devices.bounds("chest_freezer").is_equal_approx(AABB(Vector3(-0.7, 0, -0.35), Vector3(1.4, 0.85, 0.7))),
		"The chest freezer takes up 1.4 by 0.7 m and is 0.85 m high")
	await _stage_one("chest_freezer")
	var lid := TABLE + "/lid"
	var basket := TABLE + "/basket"
	var liner := TABLE + "/liner"
	var frame := TABLE + "/frame"
	check(line.blocker(basket) == "Remove Freezer lid first" and line.blocker(TABLE + "/board") == "Remove Control panel first"
		and line.blocker(TABLE + "/compressor") == "Remove Service cover first" and not line.blocker(frame).is_empty(),
		"Each part waits for its cover and the frame waits for the remaining loads")
	check(parts[lid].bolts.size() == 2 and parts[lid].bolts.all(func(bolt: Node3D) -> bool: return bolt.global_basis.z.z < -0.9),
		"Two hinge bolts, both from behind")
	for id: String in [TABLE + "/control", TABLE + "/cover"]:
		_take_screwed(id, 5)
	for id: String in [TABLE + "/board", TABLE + "/compressor"]:
		_unfasten_reached(id)
		check(game.town.pick_up(parts[id]) and line.held == id and ScrapLine.Slots.accepts(parts[id].data)
			and game.town.drop_at(Vector3(-15 + line.dropped.size(), 0.3, -62)),
			"The %s comes out whole with the outer sheets still on" % parts[id].data.title.to_lower())
	_take_screwed(lid, 10)
	check(line.blocker(liner) == "Remove Wire basket first", "The basket still rides on the liner")
	_take_frame(basket, 5)
	line.advance(30)
	check(parts[liner].bolts.size() == 4 and parts[liner].bolts.all(func(bolt: Node3D) -> bool:
		return bolt.global_basis.z.y > 0.9), "Four upward-facing bolts secure the liner rim")
	_take_screwed(liner, 5)
	for key: String in ["front", "rear", "left", "right"]:
		var id := TABLE + "/" + key
		check(parts[id].bolts.size() == 4 and line.blocker(frame).begins_with("Remove"),
			"The %s has four screws and still holds the frame" % parts[id].data.title.to_lower())
		_take_screwed(id, 10)
	check(line.blocker(frame).is_empty(), "All twelve loads leave the frame free last")
	_take_frame(frame, 15)

func _unfasten_reached(id: String) -> void:
	for i in parts[id].bolts.size():
		check(sight(id, i), "Reach %s fastener %d while standing" % [parts[id].data.title.to_lower(), i + 1])
		turn_bolt(10)

func _take_screwed(id: String, scrap: int) -> void:
	_unfasten_reached(id)
	_take_frame(id, scrap)
	line.advance(30)

func _desk() -> void:
	check(Devices.bounds("desk").is_equal_approx(AABB(Vector3(-0.6, 0, -0.3), Vector3(1.2, 0.75, 0.6))),
		"The desk takes up 1.2 by 0.6 m and is 0.75 m high")
	await _stage_one("desk")
	check(_mesh_count(TOP, "WalnutTop") == 1 and _mesh_count(TOP, "TopBore*") == 4
		and _mesh_count(LEGS, "MountPlate*") == 4, "Four plates on the desk frame meet the underside of the walnut top")
	check(line.blocker(LEGS) == "Turn it over first" and line.blocker(TOP) == "Turn it over first",
		"Nothing comes off the desk while it stands on its legs")
	await _turn_over(Vector3(0, 0, -66))
	check(line.blocker(TOP) == "Remove Desk legs first", "The desk legs come off before the top")
	for i in 4:
		check(_reach(i), "Reach desk screw %d while standing" % (i + 1))
		turn_bolt(10)
	_take_frame(LEGS, 10)
	line.advance(30)
	_burn_wood(TOP)
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "desk", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "microwave", "x": 20, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage a microwave beside the desk")
	await restore()
	check(game.town.pick_up_device(parts["device_2/shell"]), "Carry the microwave to the desk")
	await _set_down_on(TOP)
	check(line.held_device.is_empty() and line.load_blocker(TOP) == "Take the load off the top first"
		and not game.town.pick_up_device(parts[LEGS]), "The microwave rests on the desk")

func _set_down_on(id: String) -> void:
	var over: Vector3 = parts[id].global_position + Vector3.UP * 0.015
	player.global_position = Vector3(over.x, 0.01, over.z + 1.2)
	await physics_frame
	await physics_frame
	look(over)
	press_e()
	await physics_frame
	await physics_frame

# Drawer by hand, then the top, screwed through the side rails, then the frame.
func _bedside_table() -> void:
	check(Devices.bounds("bedside_table").is_equal_approx(AABB(Vector3(-0.25, 0, -0.21), Vector3(0.5, 0.5, 0.42))),
		"The bedside table takes up 0.5 by 0.42 m and is 0.5 m high")
	await _stage_one("bedside_table")
	var drawer := TABLE + "/drawer"
	var top := TABLE + "/bedside_top"
	var frame := TABLE + "/bedside_frame"
	var face := parts[drawer].shell.find_child("DrawerFront", true, false) as MeshInstance3D
	var tray := parts[drawer].shell.find_child("DrawerTray", true, false) as Node3D
	check(face != null and face.mesh.get_surface_count() == 3 and tray != null and tray.get_child_count() == 4,
		"The fluted front, pull and open tray lift out together")
	var steel := parts[frame].shell.find_child("BedsideFrame", true, false) as MeshInstance3D
	check(steel != null and steel.mesh.get_surface_count() == 2 and
		parts[top].shell.find_child("BedsideTop", true, false) != null, "The wood top lifts separately from the metal frame")
	check(line.blocker(frame) == "Remove Drawer first" and parts[drawer].bolts.is_empty(), "The frame comes off last")
	# Its middle is behind the top from standing height, so aim at the front.
	var front: Vector3 = parts[drawer].global_position + parts[drawer].global_basis.z * 0.19
	player.global_position = Vector3(front.x, 0.01, front.z + 1.2)
	await physics_frame
	await physics_frame
	look(front)
	check(tool.target == parts[drawer], "The drawer front can be picked while standing")
	_burn_wood(drawer)
	check(line.blocker(frame) == "Remove Bedside top first", "The top is still on the frame")
	_side_screws(top, 0.24)
	_burn_wood(top)
	_take_frame(frame, 10)
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "bedside_table", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "bedside_table", "x": 20, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage two bedside tables")
	await restore()
	check(game.town.pick_up(parts["device_2/drawer"]), "Pull out the other drawer")
	await _set_down_on(top)
	check(line.held.is_empty() and line.load_blocker(top) == "Take the load off the top first"
		and not game.town.pick_up(parts[drawer]), "A loose part rests on the bedside table and locks it")

func _textured_laundry(id: String, pattern: String) -> bool:
	var cloth: ScrapComponent = parts[id]
	var drapes := cloth.shell.find_children(pattern, "MeshInstance3D", true, false)
	for drape: MeshInstance3D in drapes:
		var fabric := drape.material_override as ShaderMaterial
		if not fabric or fabric.get_shader_parameter("wear") != Geo.WEAR or not drape.mesh or drape.mesh.get_surface_count() == 0:
			return false
		var arrays := drape.mesh.surface_get_arrays(0)
		if not arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			return false
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		if uvs.is_empty() or uvs.size() != arrays[Mesh.ARRAY_VERTEX].size():
			return false
		var extent := Rect2(uvs[0], Vector2.ZERO)
		for uv in uvs:
			extent = extent.expand(uv)
		if extent.size.x <= 0 or extent.size.y <= 0:
			return false
	return not drapes.is_empty() and _mesh_count(id, "PegJaw*") > 0

# Compare the average heights of the wire's cross sections at the midpoint and both eyes.
func _line_sags(cord: String) -> bool:
	var wire := parts[cord].shell.find_child("SaggingLine*", true, false) as MeshInstance3D
	if not wire or not wire.mesh or wire.mesh.get_surface_count() == 0:
		return false
	var vertices: PackedVector3Array = wire.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var heights := Vector3.ZERO
	var counts := Vector3.ZERO
	for vertex in vertices:
		if absf(vertex.x) >= 0.05 and absf(vertex.x) <= 1.05:
			continue
		var section := 1 if absf(vertex.x) < 0.05 else (0 if vertex.x < 0 else 2)
		heights[section] += vertex.y
		counts[section] += 1
	if counts[counts.min_axis_index()] == 0:
		return false
	var mean := heights / counts
	return mean.y + 0.01 < minf(mean.x, mean.z)

# Laundry by hand, then the line, then the two posts in either order.
func _washing_line() -> void:
	check(Devices.bounds("washing_line").is_equal_approx(AABB(Vector3(-1.28, 0, -0.18), Vector3(2.56, 1.9, 0.36))),
		"The washing line takes up 2.56 by 0.36 m and is 1.9 m high")
	await _stage_one("washing_line")
	var cord := TABLE + "/line"
	var left := TABLE + "/left_post"
	var right := TABLE + "/right_post"
	check(_textured_laundry(TABLE + "/sheet", "SheetDrape*"), "The sheet has textured folds and its own pegs")
	check(_textured_laundry(TABLE + "/shirt", "ShirtDrape*"), "The shirt has textured folds and its own pegs")
	check(_line_sags(cord) and _mesh_count(left, "PostEye*") > 0 and _mesh_count(right, "PostEye*") > 0,
		"The wire dips below both ends and the eyes stay on the posts")
	var goal := Vector3(6, 0, -62)
	check(game.town.pick_up_device(parts[left]), "Carry the washing line whole")
	player.global_position = goal + Vector3(0, 0.01, 1.8)
	look(goal)
	check(game.town.drop_at(goal) and line.held_device.is_empty(), "Set it down on the open yard")
	await physics_frame
	await physics_frame
	check(line.blocker(cord) == "Remove Sheet first" and line.blocker(left, 0) == "Remove Line first"
		and line.blocker(right, 0) == "Remove Line first" and not game.town.pick_up(parts[cord]),
		"The laundry holds the line and the line holds the posts")
	_burn_fabric(TABLE + "/sheet")
	check(line.blocker(cord) == "Remove Child's shirt first", "The shirt is still on the line")
	_burn_fabric(TABLE + "/shirt")
	check(parts[cord].bolts.is_empty() and sight(cord), "The line unhooks by hand")
	_take_frame(cord, 5)
	line.advance(30)
	# Either post may go first.
	for id: String in [right, left]:
		var post: ScrapComponent = parts[id]
		check(post.bolts.size() == 4 and post.bolts.all(func(bolt: Node3D) -> bool:
				return bolt.global_position.y < 0.05 and bolt.global_basis.z.y > 0.9) and not game.town.pick_up(post),
			"Four bolts hold the %s down through its foot" % post.data.title.to_lower())
		_take_screwed(id, 10)

# Ready-made rooms: one 6 by 6 m frame with its things already standing against the back wall.
func _room(room_key: String, count: int, row: Dictionary) -> void:
	for turn in 4:
		var layout := PlotLayout.new()
		layout.begin()
		var item := {"key": room_key, "cell": Vector2i(2, 8), "turn": turn, "size": Vector2i(2, 2)}
		check(layout.place(item) and layout.items.size() == 1 and layout.items[0].key == "frame"
			and layout.floor_devices.size() == count, "Place a %s, turn %d" % [room_key, turn])
		var room := layout.pose(0)
		var inside := AABB(Vector3(-2.84, -0.1, -2.84), Vector3(5.68, 3, 5.68))
		var taken: Array[Rect2] = []
		var fits := true
		var along := {}
		for device: Dictionary in layout.floor_devices.values():
			var box := room.affine_inverse() * layout.floor_pose(device) * Devices.bounds(device.key)
			var area := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-0.001)
			fits = fits and inside.encloses(box) and not taken.any(func(other: Rect2) -> bool: return other.intersects(area))
			taken.append(area)
			if device.key in row:
				along[device.key] = box
		check(fits, "Everything stands inside the walls without overlapping")
		var ordered := true
		for key: String in row:
			# Its middle along the wall, and its back close enough for pipes.
			ordered = ordered and absf(along[key].get_center().x - row[key]) < 0.01 and along[key].position.z < -2.63
		check(ordered, "The %s stands in order along the back wall" % room_key)
		if turn != 1:
			continue
		check(layout.save(slot).is_empty() and PlotLayout.new().read(slot), "Save the %s and read it back" % room_key)
		layout.undo()
		check(layout.items.is_empty() and layout.floor_devices.is_empty(), "Undo takes the room and its things")
		layout.place(item)
		layout.cancel()
		check(layout.items.is_empty() and layout.floor_devices.is_empty(), "Cancel leaves nothing behind")
	await restore()
	check(row.keys().all(func(key: String) -> bool:
		var title := Devices.recipe(key).title
		return parts.keys().any(func(id: String) -> bool: return parts[id].data.object_title == title)),
		"The %s loads with its things" % room_key)
	var saved := PlotLayout.new()
	saved.read(slot)
	check(not preload("res://scripts/salvage/wall_pipes.gd").plan(saved).is_empty(), "The %s gets pipes" % room_key)

# Slats on two battens over one welded frame, turned over like the other tables.
func _garden_table() -> void:
	check(Devices.bounds("garden_table").is_equal_approx(AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 0.72, 0.8))),
		"The garden table takes up 0.8 by 0.8 m and is 0.72 m high")
	check("garden_table" in Devices.FURNITURE, "The furniture menu offers the garden table")
	await _stage_one("garden_table")
	var top: ScrapComponent = parts[TOP]
	var legs: ScrapComponent = parts[LEGS]
	check(_mesh_count(TOP, "TopSlat*") == 7 and _mesh_count(TOP, "Batten*") == 2,
		"Seven wooden slats and both battens stay together on the removable tabletop")
	check(top.data.material == "wood" and top.bolts.is_empty() and legs.data.connections == ["screw", "screw", "screw", "screw"]
		and legs.bolts.all(func(screw: Node3D) -> bool: return screw.global_position.y < 0.67 and screw.global_basis.z.y < -0.9),
		"Four screws go up through the frame into the battens")
	check(line.blocker(LEGS) == "Turn it over first" and line.blocker(TOP) == "Turn it over first"
		and not game.town.turn(legs, 0, 10), "Nothing comes off the garden table while it stands on its legs")
	await _turn_over(Vector3(0, 0, -66))
	check(line.blocker(TOP) == "Remove Table legs first", "The frame comes off before the slat top")
	for i in 4:
		check(_reach(i), "Reach garden table screw %d while standing" % (i + 1))
		turn_bolt(10)
	_take_frame(LEGS, 10)
	line.advance(30)
	_burn_wood(TOP)
	await _set_on_garden_table()

func _set_on_garden_table() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "garden_table", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "microwave", "x": 20, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage a microwave beside the garden table")
	await restore()
	check(game.town.pick_up_device(parts["device_2/shell"]), "Carry the microwave to the garden table")
	await _set_down_on(TOP)
	check(line.held_device.is_empty() and line.load_blocker(TOP) == "Take the load off the top first"
		and not game.town.pick_up_device(parts[LEGS]), "The microwave rests on the garden table")

# Lid, grate, bowl, then the stand. All steel.
func _grill() -> void:
	check(Devices.bounds("grill").size.is_equal_approx(Vector3(0.64, 0.975, 0.64))
		and absf(Devices.bounds("grill").position.y) < 0.001, "The grill takes up 0.64 m square and stands on the ground")
	await _stage_one("grill")
	var lid := TABLE + "/grill_lid"
	var grate := TABLE + "/grill_grate"
	var bowl := TABLE + "/grill_bowl"
	var stand := TABLE + "/grill_stand"
	check(_mesh_count(lid, "LidEnamel*") > 0 and _mesh_count(lid, "WalnutGrip*") > 0 and _mesh_count(lid, "LidVent*") > 0,
		"The grip and vent lift off with the enamel lid")
	check(_mesh_count(grate, "GrateHoop*") > 0 and _mesh_count(bowl, "BowlEnamel*") > 0 and _mesh_count(stand, "StandRing*") > 0,
		"The grate hoop, enamel bowl and stand ring belong to separate loads")
	check(line.blocker(grate) == "Remove Grill lid first" and line.blocker(bowl) == "Remove Charcoal grate first"
		and not line.blocker(stand).is_empty(), "Lid, grate, bowl, then the stand")
	var hinge: ScrapComponent = parts[lid]
	check(hinge.bolts.size() == 2 and hinge.bolts.all(func(bolt: Node3D) -> bool: return bolt.global_basis.z.z < -0.9),
		"Two hinge bolts, both from behind")
	_grill_bolts(lid)
	_take_frame(lid, 5)
	line.advance(30)
	check(parts[grate].bolts.is_empty() and sight(grate), "The grate lifts out by hand")
	_take_frame(grate, 5)
	line.advance(30)
	var held: ScrapComponent = parts[bowl]
	check(held.bolts.size() == 4 and held.bolts.filter(func(bolt: Node3D) -> bool:
		return bolt.global_position.z > held.global_position.z + 0.25).size() == 2 and held.bolts.filter(func(bolt: Node3D) -> bool:
		return bolt.global_position.z < held.global_position.z - 0.25).size() == 2
		and parts[stand].data.lid_tabs.size() == 4, "Four bolts into the stand's tabs, two in front and two behind")
	_grill_bolts(bowl)
	_take_frame(bowl, 5)
	line.advance(30)
	_take_frame(stand, 10)

func _grill_bolts(id: String) -> void:
	for i in parts[id].bolts.size():
		check(sight(id, i), "Reach %s bolt %d while standing" % [parts[id].data.title.to_lower(), i + 1])
		turn_bolt(10)
	check(id in line.ready, "The %s is free" % parts[id].data.title.to_lower())

# The back comes off from behind. Only the seat is screwed from below, so only it needs turning over.
func _porch_bench() -> void:
	check(Devices.bounds("porch_bench").is_equal_approx(AABB(Vector3(-0.6, 0, -0.275), Vector3(1.2, 0.9, 0.55))),
		"The porch bench takes up 1.2 by 0.55 m and is 0.9 m high")
	await _stage_one("porch_bench")
	var seat := TABLE + "/bench_seat"
	var back := TABLE + "/bench_back"
	var frame := TABLE + "/bench_frame"
	check(_mesh_count(seat, "SeatSlat*") == 3 and _mesh_count(back, "BackSlat*") == 2,
		"The three seat slats and two back slats come off on separate bench loads")
	check(line.blocker(seat) == "Turn it over first" and line.blocker(back).is_empty()
		and line.blocker(frame) == "Remove Bench seat first", "Only the seat needs turning over, and the frame is last")
	check(parts[seat].data.material == "wood" and parts[seat].bolts.size() == 4
		and parts[seat].bolts.all(func(screw: Node3D) -> bool: return screw.global_position.y < 0.42 and screw.global_basis.z.y < -0.9),
		"Four screws go up through the frame into the seat")
	_unscrew_back(back, 4, frame)
	check(line.blocker(frame) == "Remove Bench seat first", "The seat is still on the frame")
	await _turn_over_bench(seat)
	check(line.blocker(seat).is_empty() and parts[seat].bolts.all(func(screw: Node3D) -> bool: return screw.global_basis.z.y > 0.9),
		"Upside down, the seat screws face up")
	_four_screws(seat)
	_burn_wood(seat)
	_take_frame(frame, 10)
	# Turned over first: the back still comes off, and it can be turned back.
	await _stage_one("porch_bench")
	await _turn_over_bench(seat)
	check(line.blocker(back).is_empty(), "The back also comes off upside down")
	_four_screws(seat)
	_burn_wood(seat)
	check(game.town.pick_up_device(parts[frame]), "Carry the bench without its seat")
	select_key(KEY_T)
	check(not game.town.device.upside_down(), "It can still be turned back onto its legs")

func _turn_over_bench(seat: String) -> void:
	check(game.town.pick_up_device(parts[seat]), "Carry the porch bench")
	select_key(KEY_T)
	var goal := Vector3(0, 0, -66)
	player.global_position = goal + Vector3(0, 0.01, 1.4)
	player.rotation.y = 0
	player.eyes.look_at(goal + Vector3.UP * 0.4)
	check(game.town.device.upside_down() and game.town.drop_at(goal) and line.held_device.is_empty(), "Set it down upside down")
	await physics_frame
	await physics_frame

# Toys out by hand, then the two ends are unscrewed; the open trough comes last.
func _toy_box() -> void:
	check(Devices.bounds("toy_box").is_equal_approx(AABB(Vector3(-0.4, 0, -0.2), Vector3(0.8, 0.445, 0.4))),
		"The toy box takes up 0.8 by 0.4 m")
	await _stage_one("toy_box")
	var trough := TABLE + "/toy_box"
	var ends := [TABLE + "/toy_box_left", TABLE + "/toy_box_right"]
	check(parts.size() == 6 and ends.all(func(id: String) -> bool: return line.blocker(id, 0) == "Remove Teddy bear first"),
		"The toys come out before anything is unscrewed")
	_burn_fabric(TABLE + "/teddy_bear")
	_burn_fabric(TABLE + "/toy_ball")
	check(sight(TABLE + "/toy_train"), "Aim at the train")
	_burn_wood(TABLE + "/toy_train")
	check(line.blocker(trough) == "Remove Left end first", "Both ends before the rest")
	for id: String in ends:
		_four_screws(id)
		_burn_wood(id)
	_burn_wood(trough)
	check(not game.town.pick_up(parts[trough]), "The box burns once")

# The mine workshop's bench and tool cabinet: order, fasteners and scrap as the garage's table
# says, a top to set things on, and both carried whole to where there is room.
func _garage() -> void:
	var bench := Devices.bounds("workbench")
	check(absf(bench.size.x - 2.0) < 0.02 and is_equal_approx(bench.size.y, 1.6) and is_equal_approx(bench.size.z, 0.7),
		"The workbench takes up 2 by 0.7 m, its top at 0.9 and its panel up to 1.6: %s" % bench.size)
	check(Devices.bounds("tool_cabinet").is_equal_approx(AABB(Vector3(-0.5, 0, -0.25), Vector3(1, 1.8, 0.5))),
		"The tool cabinet takes up 1 by 0.5 m and is 1.8 m high")
	await _garage_piece("workbench", [["vise", 10], ["hook_panel", 15], ["drawer_unit", 10], ["shelf", 10],
			["legs", 15], ["top", 0]], 14, "legs")
	await _garage_piece("tool_cabinet", [["left_door", 10], ["right_door", 10], ["shelf", 5], ["top_drawer", 5],
			["middle_drawer", 5], ["bottom_drawer", 5], ["back", 15], ["box", 25]], 8, "box")
	await _nothing_hangs("workbench")
	await _nothing_hangs("tool_cabinet")
	await _on_the_bench()
	await _drawer_unit()
	await _garage_yard()

# Each row: a part and its scrap, in an order that takes them apart. `locked` waits for others.
func _garage_piece(key: String, rows: Array, fasteners: int, locked: String) -> void:
	await _stage_one(key)
	var count := 0
	var mounted := 0
	for id: String in parts:
		if line.catalog[id].object_id == TABLE:
			mounted += 1
			count += parts[id].bolts.size()
	check(mounted == rows.size() and count == fasteners,
		"The %s is %d loads with %d fasteners: %d and %d" % [key, rows.size(), fasteners, mounted, count])
	check(not line.blocker(TABLE + "/" + locked).is_empty(), "The %s of the %s waits its turn" % [locked, key])
	var total := 0
	for row: Array in rows:
		var id: String = TABLE + "/" + row[0]
		if row[0] == "legs":
			check(line.blocker(id) == "Turn it over first", "The bench legs are screwed on from below")
			await _turn_over(Vector3(0, 0, -66))
		var scrap := ScrapLine.scrap_for(line.catalog[id])
		check(strip(id) and scrap == row[1], "Take the %s off the %s for %d scrap: %d" % [row[0], key, row[1], scrap])
		total += scrap
		if line.catalog[id].get("material", "") == "wood":
			_burn_wood_held(id)
		else:
			check(line.accept_component(id), "The Recycler takes the " + row[0])
			line.advance(30)
	check(total == (60 if key == "workbench" else 80), "The %s gives %d scrap in all" % [key, total])

func _burn_wood_held(id: String) -> void:
	var collected := line.scrap
	game.use_station(game.get_node("Crawler/Compactor"))
	check(line.held.is_empty() and line.scrap == collected and line.detached(id), "The wood burns and pays nothing")

# What is screwed on touches another part, and what only rests has one right under it.
func _nothing_hangs(key: String) -> void:
	await _stage_one(key)
	var boxes := {}
	for id: String in parts:
		boxes[id] = _drawn(parts[id])
	var hanging: Array[String] = []
	for id: String in boxes:
		var rests: bool = parts[id].bolts.is_empty()
		if boxes[id].any(func(own: AABB) -> bool: return own.position.y < 0.002):
			continue
		if not boxes.keys().any(func(other: String) -> bool: return other != id and boxes[id].any(
				func(own: AABB) -> bool: return boxes[other].any(
				func(under: AABB) -> bool: return _holds(own, under, rests)))):
			hanging.append(parts[id].data.key)
	check(hanging.is_empty(), "Nothing on the %s hangs in the air: %s" % [key, hanging])

static func _holds(own: AABB, under: AABB, rests: bool) -> bool:
	if not rests:
		return own.grow(0.002).intersects(under)
	return (absf(own.position.y - under.end.y) < 0.002 and own.position.x < under.end.x
			and under.position.x < own.end.x and own.position.z < under.end.z and under.position.z < own.end.z)

# The space each drawn piece of a part takes.
func _drawn(part: ScrapComponent) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for node: Node in part.shell.find_children("*", "GeometryInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh:
			boxes.append(mesh.global_transform * mesh.get_aabb())
			continue
		var batch := node as MultiMeshInstance3D
		if batch:
			for i in batch.multimesh.instance_count:
				boxes.append(batch.global_transform * batch.multimesh.get_instance_transform(i)
						* batch.multimesh.mesh.get_aabb())
	return boxes

func _on_the_bench() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[TABLE] = {"key": "workbench", "x": 0, "z": -700, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "microwave", "x": 30, "z": -700, "turn": 0}
	layout.floor_devices["device_3"] = {"key": "tool_cabinet", "x": -30, "z": -700, "turn": 0}
	check(layout.save(slot).is_empty(), "Stage a microwave and the cabinet beside the bench")
	await restore()
	check(game.town.pick_up_device(parts["device_2/shell"]), "Carry the microwave to the bench")
	var over: Vector3 = parts[TABLE + "/top"].global_position + Vector3(0.35, 0.025, 0)
	player.global_position = Vector3(over.x, 0.01, over.z + 1.2)
	await physics_frame
	look(over)
	press_e()
	await physics_frame
	await physics_frame
	check(line.held_device.is_empty() and line.load_blocker(TABLE + "/top") == "Take the load off the top first"
		and not game.town.pick_up_device(parts[TABLE + "/legs"]), "The microwave rests on the bench top")
	var whole: ScrapComponent = parts["device_3/box"]
	check(game.town.pick_up_device(whole) and game.town.device.members.size() == 8, "The cabinet is carried whole")
	for goal: Array in [[Vector3(0, 0, -70), false, "into the bench"], [Vector3(-3, 0, -66), true, "on open ground"]]:
		player.global_position = goal[0] + Vector3(0, 0.01, 1.8)
		look(goal[0] + Vector3.UP * 0.5)
		await physics_frame
		check(game.town.drop_at(goal[0]) == goal[1], "The cabinet %s %s" %
				["is set down" if goal[1] else "is not set down", goal[2]])
	await physics_frame

# The drawer unit's case clears the frame it hangs on, and whichever way the player faces, it is
# taken with its drawers towards them.
func _drawer_unit() -> void:
	var id := TABLE + "/drawer_unit"
	await _stage_one("workbench")
	var case: AABB = _drawn_sized(parts[id], Vector3(0.5, 0.27, 0.54))[0]
	check(not _drawn(parts[TABLE + "/legs"]).any(func(steel: AABB) -> bool: return steel.intersects(case.grow(-0.001))),
		"The drawer unit's case passes through nothing on the frame")
	for heading: float in [0.0, PI / 2, PI, -PI / 2]:
		await _stage_one("workbench")
		check(strip(id), "Take the drawer unit")
		player.rotation.y = heading
		# Taken anew at this heading.
		tool._shelf.sync("")
		tool.scan(0)
		var view: Transform3D = player.eyes.global_transform.affine_inverse()
		var middle: Vector3 = view * _drawn_sized(parts[id], Vector3(0.5, 0.27, 0.54))[0].get_center()
		var fronts := _drawn_sized(parts[id], Vector3(0.47, 0.118, 0.022))
		check(fronts.size() == 2 and fronts.all(func(leaf: AABB) -> bool:
				return ((view * leaf.get_center() - middle) * Vector3(1, 0, 1)).normalized().z > 0.6),
			"The drawers face the player in the hands, heading %.0f" % rad_to_deg(heading))

# The space taken by each drawn box of this size on a part, wherever the part is.
func _drawn_sized(part: ScrapComponent, size: Vector3) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for node: Node in (part.bundle if part.packed else part.shell).find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_aabb().size.is_equal_approx(size):
			boxes.append(mesh.global_transform * mesh.get_aabb())
	return boxes

# The preview yard holds both and reads and writes only its own layout.
func _garage_yard() -> void:
	game.queue_free()
	await process_frame
	var yard := (load("res://tools/garage_preview.tscn") as PackedScene).instantiate()
	yard.interactive = false
	yard.yard_path = folder + "/yard.json"
	root.add_child(yard)
	game = yard.game
	player = game.player
	await physics_frame
	await physics_frame
	var objects := {}
	for spec: Dictionary in game.state.line.catalog.values():
		objects[spec.object_title] = true
	check(objects.keys() == ["Workbench", "Tool cabinet"] and game.plot_path == yard.yard_path
		and game.save.path.is_empty(), "The garage furniture yard holds both and touches no save of the player's")
