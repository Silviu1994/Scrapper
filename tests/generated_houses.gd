extends RefCounted

const Generator := preload("res://scripts/salvage/generated_house.gd")
const Porch := preload("res://scripts/salvage/porch.gd")
const PLOT := preload("res://scenes/plot.tscn")
const SAMPLES := 28
const FLAT := ["flat_skin", "flat_ridge", "flat_flashing"]
const PITCHED := ["slope", "ridge"]

func run(test: Variant) -> void:
	if "--generated-diagnostics" in OS.get_cmdline_user_args():
		for size: String in Generator.SIZES:
			for house_seed in [0, 1, 2, 42]:
				var problems: Array[String] = []
				var plan := Generator.generate(size, house_seed, problems)
				test.check(plan != null, "%s %d: %s" % [size, house_seed,
					"generated a plan" if problems.is_empty() else "; ".join(problems)])
		return
	for size: String in Generator.SIZES:
		_catalog_samples(test, size)
	var shown := {}
	for size: String in Generator.SIZES:
		var style := await _play(test, size, 42)
		shown[style] = true
	if not (shown.has(0) and shown.has(1)):
		for house_seed in SAMPLES:
			var plan := Generator.generate("small", house_seed)
			if plan and not shown.has(int(plan.pitched_roof)):
				var style := await _play(test, "small", house_seed)
				shown[style] = true
				break
	test.check(shown.has(0) and shown.has(1), "Mounted both finished roof styles in the same batch")

func _catalog_samples(test: Variant, size: String) -> void:
	var range_of_rooms: Vector2i = Generator.SIZES[size]
	var counts := {}
	var footprints := {}
	var roofs := {}
	var finishes := {}
	var roof_colours := [{}, {}]
	var windows := {}
	var furnishings := {}
	var seeds := range(SAMPLES)
	seeds.append(42)
	for house_seed: int in seeds:
		var problems: Array[String] = []
		var plan := Generator.generate(size, house_seed, problems)
		if not plan:
			test.check(false, "%s seed %d: %s" % [size, house_seed, "; ".join(problems)])
			continue
		var facts := _facts(plan)
		if house_seed in [0, 42]:
			var fresh := Generator.generate(size, house_seed)
			test.check(fresh and _facts(fresh) == facts and fresh.fittings == plan.fittings
				and fresh.furnishings() == plan.furnishings(), "%s %d repeats its plan" % [size, house_seed])
		var cover := {}
		var tiled := true
		var recipe := plan.expand()
		var window_slots := {}
		for spec: Dictionary in recipe.parts:
			if spec.kind == "wall" and spec.get("opening", Vector2.ZERO).y >= 0.85:
				window_slots[spec.frame_slot] = true
		var daylight := true
		for entry: Dictionary in plan.rooms:
			var room: Room = entry.room
			daylight = daylight and _daylit(entry, facts.span, window_slots)
			var rect := Rect2i(entry.at, room.size)
			for x in range(rect.position.x, rect.end.x):
				for z in range(rect.position.y, rect.end.y):
					var cell := Vector2i(x, z)
					tiled = tiled and not cover.has(cell)
					cover[cell] = true
		var keys: Array = plan.furnishings().map(func(row: Array) -> String: return row[0])
		var doors := 0
		for fitting: String in plan.fittings:
			doors += int(fitting.begins_with("inner:") and plan.fittings[fitting].begins_with("door"))
		test.check(tiled and cover.size() == facts.span.x * facts.span.y and doors == plan.rooms.size() - 1
			and facts.windows > 0 and "shower" in keys and "toilet" in keys and "sink" in keys
			and ("bed" in keys or "double_bed" in keys) and "oven" in keys and "sofa" in keys,
			"%s %d has a tiled, connected furnished home" % [size, house_seed])
		var front_windows := _front_windows(recipe.parts)
		var minimum := 1 if plan.width == 1 else 2
		test.check(daylight and front_windows.x >= minimum and front_windows.x == front_windows.y,
			"%s %d has an exterior window in every room and %d framed front windows" % [size, house_seed, front_windows.y])
		counts[plan.rooms.size()] = true
		footprints[facts.span] = true
		roofs[facts.pitched] = true
		finishes[facts.finish] = true
		roof_colours[int(plan.pitched_roof)][facts.roof_colour] = true
		windows[str(plan.fittings.keys().filter(func(slot: String) -> bool: return plan.fittings[slot] == "window_panel"))] = true
		furnishings[str(keys)] = true
	for count in range(range_of_rooms.x, range_of_rooms.y + 1):
		test.check(counts.has(count), "%s seeds include %d rooms" % [size, count])
	test.check(footprints.size() > 1 and roofs.size() == 2 and finishes.size() > 1
		and windows.size() > 1 and furnishings.size() > 1, "%s varies proportions, roof, finish, windows and fittings" % size)
	test.check(roof_colours[0].size() > 1 and roof_colours[1].size() > 1, "%s varies colour on both roof styles" % size)

func _facts(plan: HousePlan) -> Dictionary:
	return {"span": Vector2i(plan.width, plan.depth) * BuildingBlueprint.SPACING,
		"pitched": plan.pitched_roof, "finish": plan.siding_finish.board,
		"roof_colour": plan.roof_finish.iron,
		"windows": plan.fittings.values().count("window_panel")}

func _daylit(entry: Dictionary, span: Vector2i, panels: Dictionary) -> bool:
	var room: Room = entry.room
	var low: Vector2i = entry.at
	var high := low + room.size
	var exterior := {"front": high.y == span.y, "rear": low.y == 0, "left": low.x == 0, "right": high.x == span.x}
	var found := false
	for wall: String in room.windows:
		if not exterior.get(wall, false):
			return false
		var start := low.x if wall in ["front", "rear"] else low.y
		for metre: int in room.windows[wall]:
			if not panels.has("%s:%d:0" % [wall, start + metre]):
				return false
			found = true
	return found

# Count the steel openings and the matching window trim in the siding independently.
func _front_windows(parts: Array) -> Vector2i:
	var count := Vector2i.ZERO
	for spec: Dictionary in parts:
		var opening: Vector2 = spec.get("opening", Vector2.ZERO)
		if opening.y < 0.85:
			continue
		if spec.kind == "wall" and spec.get("frame_slot", "").begins_with("front:"):
			count.x += 1
		elif spec.kind == "siding" and spec.key.begins_with("siding_front_"):
			count.y += 1
	return count

func _play(test: Variant, size: String, house_seed: int) -> int:
	var game := PLOT.instantiate()
	game.interactive = false
	game.test_house = "%s:%d" % [size, house_seed]
	test.root.add_child(game)
	await test.physics_frame
	await test.physics_frame
	if not game.plot or game.plot.items.is_empty():
		test.check(false, "Playable %s yard loaded" % size)
		game.queue_free()
		await test.process_frame
		return -1
	test.game = game
	test.player = game.player
	test.tool = game.player.tool
	test.state = game.state
	test.line = game.state.line
	test.parts = game.town.parts
	test.player.set_physics_process(false)
	test.tool.set_physics_process(false)
	var plan: HousePlan = game.plot.items[0].plan
	var pose: Transform3D = game.plot.pose(0)
	var catalog: Dictionary = test.line.catalog
	var salvage := JobRule.tally(catalog, 0)
	var front_windows := _front_windows(catalog.values())
	test.check(front_windows.x == front_windows.y and front_windows.y >= (1 if plan.width == 1 else 2),
		"%s seed %d mounts %d visible windows in the front siding" % [size, house_seed, front_windows.y])
	test.check(game.plot.items.size() == 1 and game.plot_path.is_empty() and game.save_path.is_empty()
		and test.parts.size() == catalog.size(), "%s loads the entire house in its own unsaved yard" % size)
	var floors := game.get_node_or_null("RoomFloors/House")
	test.check(floors != null and floors.get_child_count() == plan.rooms.size(),
		"%s has a finished floor in every room and a raised foundation" % size)
	test.check(salvage.iron > 0 and salvage.components > 0 and game.plot.floor_devices.size() == plan.furnishings().size(),
		"%s mounted house offers %d iron and %d intact components" % [size, salvage.iron, salvage.components])
	var porch := Porch.door_at(plan.fittings, Vector2i(plan.width, plan.depth))
	var front := plan.depth * BuildingBlueprint.SPACING * 0.5
	var first: ScrapComponent
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if spec.get("exterior_door", false) and spec.kind == "door" and not spec.get("right_hinge", false):
			first = test.parts[id]
			break
	test.check(is_instance_valid(first), "%s has a front door at the porch" % size)
	if test.pictures:
		var name := size if house_seed == 42 else "%s_%d" % [size, house_seed]
		await _pictures(test, name, pose, plan, catalog)
	var opened := 0
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if spec.get("inner_door", false) and spec.kind == "door":
			var leaf: ScrapComponent = test.parts[id]
			if leaf.toggle_door().is_empty() and leaf.door_open:
				opened += 1
	test.check(opened == plan.rooms.size() - 1, "%s inner doors all swing clear of furnishings and partitions" % size)
	if first:
		test.player.global_position = pose * Vector3(porch - 0.34, 0.025, front + 1.8)
		test.look(first.global_position)
		var aimed: bool = test.tool.target == first
		if aimed:
			test.press_e()
		for i in 25:
			await test.physics_frame
		var inside := pose * Vector3(porch - 0.34, 0.025, front - 0.9)
		test.check(aimed and first.door_open and (await test.walk_to(Vector2(inside.x, inside.z))),
			"%s player can use the front door and walk into the house" % size)
	var siding: Array = catalog.keys().filter(func(id: String) -> bool: return catalog[id].kind == "siding")
	test.check(siding.any(func(id: String) -> bool: return test.sight(id, 1)), "%s siding has a reachable screw" % size)
	test.put_ladder_back()
	_check_roof(test, plan, catalog)
	var style := int(plan.pitched_roof)
	game.queue_free()
	test.game = null
	test.camera = null
	await test.process_frame
	await test.process_frame
	return style

func _check_roof(test: Variant, plan: HousePlan, catalog: Dictionary) -> void:
	var surface := PITCHED if plan.pitched_roof else FLAT
	var other := FLAT if plan.pitched_roof else PITCHED
	var style := "pitched" if plan.pitched_roof else "flat"
	var colour := plan.roof_finish
	var visible := {}
	var matches := true
	var deck := 0
	var caps: Array[String] = []
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if spec.kind in surface or spec.key.begins_with("porch_roof_"):
			matches = matches and spec.get("finish", {}) == colour
			visible[spec.kind] = true
		elif spec.kind == "roof":
			deck += 1
			matches = matches and not spec.requires.is_empty()
			if not plan.pitched_roof:
				matches = matches and spec.has("flat_support") and catalog[spec.requires[0]].kind == "flat_skin"
		elif spec.kind in other:
			matches = false
		if spec.kind == ("ridge" if plan.pitched_roof else "flat_flashing") and spec.requires.is_empty():
			caps.append(id)
	test.check(matches and deck > 0 and not caps.is_empty() and visible.has("porch")
		and surface.all(func(kind: String) -> bool: return visible.has(kind)),
		"%s roof and porch use the finish, cover the deck and mount the required trim" % style)
	if caps.is_empty():
		return
	var id := caps[0]
	var part: ScrapComponent = test.parts[id]
	var spec: Dictionary = catalog[id]
	var blocked := catalog.keys().any(func(other_id: String) -> bool:
		return id in catalog[other_id].requires and not test.line.blocker(other_id, 0).is_empty())
	var removable := true
	for i in spec.bolts:
		removable = removable and test.game.town.turn(part, i, 10.0, "auto")
	var yielded := ScrapLine.scrap_for(spec)
	test.check(blocked and removable and yielded > 0 and test.game.town.pick_up(part) and test.process_load(id, yielded),
		"%s roof flashing comes off before the cover it holds and recycles for %d scrap" % [style, yielded])

func _pictures(test: Variant, size: String, pose: Transform3D, plan: HousePlan, catalog: Dictionary) -> void:
	test.picture_dir = "user://testing_mode/generated_houses/" + size
	test._prepare_pictures()
	var span := Vector2(plan.width, plan.depth) * BuildingBlueprint.SPACING
	var distance := maxf(span.x, span.y)
	var truck := test.game.get_node("Crawler") as Node3D
	truck.hide()
	await test._view("front", pose * Vector3(-distance * 0.40, 4.5, span.y * 0.5 + distance * 1.25),
			pose * Vector3(0, 1.8, 0))
	await test._view("roof_pitched" if plan.pitched_roof else "roof_flat",
		pose * Vector3(-distance * 0.62, distance * 0.92, distance * 0.96), pose * Vector3(0, 2.8, 0))
	var roof := catalog.keys().filter(func(id: String) -> bool:
		return (catalog[id].kind in FLAT + PITCHED + ["roof", "truss", "gable_end"]
			or (catalog[id].kind == "rail" and not catalog[id].get("ground", false))))
	for id: String in roof:
		test.parts[id].hide()
	await test._view("overview", pose * Vector3(0, distance * 2.2, 0.1), pose.origin)
	truck.show()
	for id: String in roof:
		test.parts[id].show()
	for entry: Dictionary in plan.rooms:
		if entry.room.title in ["Entry hall", "Living room", "Living kitchen", "Studio"]:
			var middle := Vector2(entry.at) + Vector2(entry.room.size) * 0.5 - span * 0.5
			var target := Vector3(middle.x, 1.05, middle.y)
			var corner := Vector3(entry.room.size.x * 0.32, 0.8, entry.room.size.y * 0.32)
			await test._view(entry.room.title.to_snake_case(), pose * (target + corner), pose * (target - corner * 0.5))
