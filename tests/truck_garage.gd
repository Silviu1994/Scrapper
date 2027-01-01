extends RefCounted

# The complete place runs inside testing_mode, with the same entry point as its launcher.
const Preview := preload("res://tools/truck_garage_preview.tscn")
const MiningCheck := preload("res://tests/mining_truck.gd")
const Fixture := preload("res://tests/play_fixture.gd")
const Layout := preload("res://scripts/salvage/plot_layout.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const RampArt := preload("res://scripts/factory/ramp_art.gd")
const TRUCK := "mining_truck/"

var fixture: Variant
var game: Node
var line: ScrapLine
var lift: VehicleLift
var parts: Dictionary
var hall: Transform3D
var used_ladder := false

## All the scrap in the garage and its truck.
const SCRAP := 10315
## What was taken out of a full tank.
var poured := 0

func run(test: Variant) -> void:
	fixture = test
	if is_instance_valid(fixture.game):
		await _close()
	var previous_slot: String = fixture.slot
	var previous_pictures: String = fixture.picture_dir
	fixture.slot = fixture.folder + "/garage-street.json"
	var edited := Layout.new()
	var cell := Vector2i(1, 1)
	edited.place({"key": "road", "cell": cell, "turn": 0, "size": Vector2i.ONE})
	fixture.check(edited.save(fixture.slot).is_empty(), "An edited street was saved in the check's own folder")
	var bytes := FileAccess.get_file_as_bytes(fixture.slot)
	var save_path: String = fixture.folder + "/untouched-sol.json"
	var sentinel := FileAccess.open(save_path, FileAccess.WRITE)
	sentinel.store_string("Preview must leave this file alone")
	sentinel.close()
	await _open(save_path)
	var original := _inventory()
	fixture.check(original.size() == 144 and line.job.components == 10 and line.job.iron == 103
			and line.job.minimum_iron == 51 and line.contract.title == "Truck garage",
			"Truck garage opens with 144 loads, 10 components, 103 iron and a 51 iron minimum (got %d loads, job %s)"
			% [original.size(), line.job])
	fixture.check(game.editor == null and game.fitter == null and game.plot_path.is_empty() and game.save.path.is_empty()
			and game.state.purchased.is_empty(), "The preview has hand tools, no editor or fitter, and no save paths")
	_placement()
	if fixture.pictures:
		fixture.picture_dir = fixture.PICTURES + "/truck_garage"
		fixture._prepare_pictures()
		fixture.camera.fov = 58.0
		await _view("01-yard", Vector3(-8.5, 5.2, 15.0), Vector3(1.0, 1.8, 4.0), true)
	var raised := await _raise_lift()
	if fixture.pictures and raised:
		await _view("02-hall-raised", Vector3(-3.9, 1.65, 4.8), Vector3(2.6, 1.9, 0), true)
		await _view("03-bench-and-cabinet", Vector3(-1.0, 1.65, -1.6), Vector3(-3.0, 0.9, -5.7), false)
	if raised:
		await _strip_job()
	await _close()
	await _open(save_path)
	fixture.check(_inventory() == original and lift.progress == 0.0 and line.bolts.is_empty()
			and line.racked_parts.is_empty() and line.melted == 0,
			"Opening again sets out the same loads at the same poses with the lift down and a fresh job")
	fixture.check(FileAccess.get_file_as_bytes(fixture.slot) == bytes
			and FileAccess.get_file_as_string(save_path) == "Preview must leave this file alone",
			"Opening, dismantling and finishing the garage leaves the street and Sol files byte-for-byte unchanged")
	await _close()
	await fixture.restore()
	fixture.check(fixture.game.plot.items.size() == 1 and fixture.game.plot.items[0].cell == cell
			and fixture.game.plot.items[0].key == "road" and Layout.VERSION == 18,
			"The edited version 18 street opens again with its edit")
	await _close()
	fixture.slot = previous_slot
	fixture.picture_dir = previous_pictures

func _open(save_path: String) -> void:
	game = Preview.instantiate()
	game.interactive = false
	game.plot_path = fixture.slot
	game.save_path = save_path
	fixture.root.add_child(game)
	fixture.game = game
	fixture.player = game.player
	fixture.tool = game.player.tool
	fixture.state = game.state
	line = game.state.line
	fixture.line = line
	parts = game.town.parts
	fixture.parts = parts
	lift = game.town.get_node("VehicleLift")
	hall = game.plot.pose(0)
	fixture.player.set_physics_process(false)
	fixture.tool.set_physics_process(false)
	await fixture.physics_frame
	await fixture.physics_frame

func _close() -> void:
	fixture.game.queue_free()
	fixture.game = null
	fixture.player = null
	fixture.tool = null
	fixture.state = null
	fixture.line = null
	fixture.parts = {}
	fixture.camera = null
	game = null
	parts = {}
	line = null
	lift = null
	await fixture.process_frame

func _inventory() -> Dictionary:
	var found := {}
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		if not spec.get("stays", false):
			found[id] = Transform3D(spec.basis, spec.center)
	return found

func _placement() -> void:
	var yard: Rect2 = game.map.boards()
	var local := hall.affine_inverse() * lift.global_position
	var truck_floor: Rect2 = Rect2(Vector2(local.x - 1.5, local.z - 3.5), Vector2(3.0, 7.0))
	var hall_box: AABB = hall * AABB(Vector3(-6, 0, -6), Vector3(12, 4.2, 12))
	var clearance := Rect2(Vector2(hall_box.position.x, hall_box.position.z), Vector2(12, 12)).grow(3.0)
	var ramp: Vector3 = game.map.workshop_pose().origin
	var door := hall * Vector3(3, 0, 6)
	var rollers := Fixture.machine_approach(game.town.scrapper)
	var distance := lift.global_position.distance_to(rollers)
	var compactor := game.get_node("Crawler/Compactor") as Node3D
	var compactor_shape := compactor.get_child(0) as CollisionShape3D
	var compactor_size := (compactor_shape.shape as BoxShape3D).size
	var compactor_box := compactor_shape.global_transform * AABB(-compactor_size * 0.5, compactor_size)
	fixture.check(yard.size.is_equal_approx(Vector2(51, 29)) and yard.encloses(clearance)
			and game.map.paving == "dirt" and game.map.fence == "steel" and game.has_node("Road")
			and compactor_box.position.x >= clearance.end.x and ramp.x - RampArt.RUN.x >= clearance.end.x,
			"The 51 × 29 m dirt yard has its steel fence, road and three metres around the hall")
	fixture.check(local.is_equal_approx(Vector3(3, 0, 1.2)) and truck_floor.end.y <= 4.0 + 0.7
			and is_equal_approx(door.z, ramp.z) and door.x < ramp.x
			and hall.basis.z.dot(-lift.global_basis.z) > 0.999 and distance >= 15.0 and distance <= 20.0,
			"Truck on the lift faces the ramp through the wide door. The rollers are %.1f m away" % distance)
	var furniture_clear := true
	for key: String in ["workbench", "tool_cabinet"]:
		var id := "device_1" if key == "workbench" else "device_2"
		var device: Dictionary = game.plot.floor_devices[id]
		var bounds: AABB = hall.affine_inverse() * game.plot.floor_pose(device) * Devices.bounds(key)
		furniture_clear = furniture_clear and device.key == key and absf(bounds.position.z + 6.0) < 0.15 \
				and bounds.end.x < 0.0 and bounds.end.z + 1.0 < truck_floor.position.y
	fixture.check(furniture_clear, "Bench and cabinet have their backs to the wall in the other bay and a metre free in front")

func _view(label: String, eye: Vector3, aim: Vector3, measure: bool) -> void:
	await fixture._view(label, hall * eye, hall * aim)
	if not measure:
		return
	fixture.camera.make_current()
	for i in 12:
		await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	for i in 60:
		await RenderingServer.frame_post_draw
	print("Truck garage %s: %.1f FPS over 60 rendered frames" % [label, 60.0 * 1000000.0 / (Time.get_ticks_usec() - start)])
	fixture.player.eyes.make_current()

func _raise_lift() -> bool:
	var button: FoldButton = lift.buttons[0]
	var at := lift.to_global(Vector3(3.3, 0.02, 0))
	fixture.player.global_position = Vector3(at.x, 0.02, at.z)
	await fixture.physics_frame
	fixture.look(button.global_position + lift.global_basis.x * 0.05)
	var aimed: bool = fixture.tool.target == button
	if aimed:
		fixture.press_e()
	for i in 450:
		await fixture.physics_frame
		if not lift.moving():
			break
	var raised := aimed and is_equal_approx(lift.progress, 1.0)
	fixture.check(raised, "The lift button raises the truck in the hall: %.2f, aimed %s, %s"
			% [lift.progress, aimed, lift.waiting])
	return raised

func _strip_job() -> void:
	var order: Array[String] = []
	for key: String in MiningCheck.TOP_FIRST:
		order.append(TRUCK + key)
	var sheets := _inventory().keys().filter(func(id: String) -> bool: return id.begins_with("plot_"))
	for kind: String in ["strip_", "sheet_", "window_", "door_", "roof_"]:
		order.append_array(sheets.filter(func(id: String) -> bool: return String(line.catalog[id].key).begins_with(kind)))
	order.append_array(_inventory().keys().filter(func(id: String) -> bool: return id.begins_with("device_")))
	var phases := {}
	for row: Dictionary in Devices.recipe("mining_truck").assembly:
		phases[TRUCK + row.key] = row.lift
	var missed: Array[String] = []
	for id in order:
		if await _strip_part(id, phases):
			await fixture.physics_frame
			continue
		missed.append(id)
		break
	fixture.check(missed.is_empty() and order.size() == 144 and used_ladder
			and order.all(func(id: String) -> bool: return line.detached(id)),
			"All 144 loads come away with the screwdriver, wrench and ladder: %s" % [missed])
	if not missed.is_empty():
		return
	var keeps := []
	for id: String in line.catalog:
		if line.catalog[id].get("stays", false) and not line.detached(id):
			keeps.append(id)
	fixture.check(keeps.size() == line.catalog.size() - 144 and line.racked_parts.size() == 10
			and line.melted == ScrapLine.SETTINGS.iron_capacity and line.job_met()
			and line.melted * ScrapLine.SCRAP_PER_INGOT + poured + line.scrap == SCRAP,
			"The frame stays, the ten components and a full rack of ingots are kept, and every load pays once: %d of %d scrap"
					% [line.melted * ScrapLine.SCRAP_PER_INGOT + poured + line.scrap, SCRAP])
	fixture.check(game.save.jobs.is_empty(),
			"The preview job counts nothing")

func _strip_part(id: String, phases: Dictionary) -> bool:
	var part: ScrapComponent = parts.get(id)
	if part and line.blocker(id) == "Turn it over first":
		var open_floor := hall * Vector3(-3.9, 0, -2.5)
		if not await fixture._turn_over({"name": "Workbench"}, [id], open_floor):
			printerr("Workbench flip: holding ", line.held_device, ", upside down ", line.device_flips)
			return false
	if not part or not line.blocker(id).is_empty():
		printerr("Blocked: ", id, " ", line.blocker(id))
		return false
	var up: bool = phases.get(id) == "up"
	if (lift.progress == 1.0) != up:
		lift.snap(up)
		await fixture.physics_frame
		await fixture.physics_frame
	for i in part.bolts.size():
		var fixing: String = part.data.connections[i]
		fixture.select_key(KEY_1 if fixing == "screw" else KEY_2)
		if not fixture._reach(id, i):
			printerr("Unreachable fastener: ", id, " ", i + 1)
			return false
		used_ladder = used_ladder or game.town.ladder.in_use()
		fixture.turn_bolt(10)
		if line.progress(id, i) < 1.0:
			printerr("Fastener did not turn: ", id, " ", i + 1)
			return false
	fixture.put_ladder_back()
	if not fixture._reach(id):
		printerr("Unreachable load: ", id)
		return false
	fixture.press_e()
	if line.held != id:
		printerr("Not taken: ", id)
		return false
	if line.is_valuable(id):
		var stored := _rack(id)
		if not stored:
			printerr("No rack slot for ", id, "; stored ", line.racked_parts)
		return stored
	if line.waste_destination(id):
		return game.town.use_machine("Compactor")
	# The place holds more iron than the rack and the tank take. Once the rack is full, what is in the tank
	# is set aside here, and counted, so that every load is still fed and paid.
	if line.storage_blocker(id):
		poured += line.scrap
		line.scrap = 0
	if not fixture.use_machine("Recycler") or line.shredding != id:
		return false
	line.advance(90)
	while line.scrap >= ScrapLine.SCRAP_PER_INGOT and line.racked_iron < ScrapLine.SETTINGS.iron_capacity:
		if not game.town.press_furnace():
			return false
		line.advance(60)
		if not line.take_iron(false) or not line.put_iron(true):
			return false
	return not line.hands_full()

func _rack(id: String) -> bool:
	var rack: WorkshopRack = game.town.component_rack
	# Leave the taller shelves free for the traction motors coming off later.
	for index: int in [2, 1, 0]:
		var row: float = WorkshopRack.Slots.HEIGHTS[index]
		for x: float in [-0.75, -0.25, 0.25, 0.75]:
			if rack.store(game.town, {"collider": rack, "position": rack.to_global(Vector3(x, row, 0.4))}):
				return line.racked_parts.has(id)
	return false
