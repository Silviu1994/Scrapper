extends "res://tests/play_fixture.gd"

# The car: its own library, three ways in, every fastener reachable and nothing left over.
const CarArt := preload("res://scripts/vehicles/car_art.gd")
const VehicleParts := preload("res://data/vehicles/vehicle_parts.tres")
const Slots := preload("res://scripts/factory/workshop_slots.gd")
const CAR := "device_1"
const HOME := Vector3(0, 0, -70)
const WHEELS := ["wheel_fl", "wheel_rl", "wheel_fr", "wheel_rr"]
const PACKS := ["battery_front", "battery_middle", "battery_rear"]
const KEPT := ["drive", "charger", "computer", "fan", "battery_front", "battery_middle", "battery_rear"]
const METAL := {"hood": 15, "wing_l": 5, "wing_r": 5, "door_l": 10, "door_r": 10, "tailgate": 10,
	"front_bumper": 10, "rear_bumper": 10, "wheel_fl": 10, "wheel_fr": 10, "wheel_rl": 10, "wheel_rr": 10,
	"roof": 25, "side_l": 15, "side_r": 15, "frame": 15}
const BURNT := {"windshield": "glass", "rear_window": "glass", "seat_l": "fabric", "seat_r": "fabric",
	"bench": "fabric", "carpet": "fabric", "dash": "fabric"}
# The same car, started from each of the three ways in.
const HOOD_FIRST := ["hood", "charger", "drive", "front_bumper", "fan", "wing_l", "wing_r", "windshield",
	"door_l", "door_r", "dash", "computer", "seat_l", "seat_r", "bench", "carpet", "battery_front",
	"battery_middle", "battery_rear", "rear_window", "tailgate", "rear_bumper", "roof", "side_l", "side_r",
	"wheel_fl", "wheel_rl", "wheel_fr", "wheel_rr", "frame"]
const DOOR_FIRST := ["door_r", "seat_r", "door_l", "seat_l", "bench", "carpet", "battery_rear", "battery_middle",
	"battery_front", "dash", "computer", "rear_window", "tailgate", "rear_bumper", "hood", "charger", "drive",
	"front_bumper", "fan", "windshield", "roof", "wing_r", "side_r", "wing_l", "side_l", "wheel_fr", "wheel_rr",
	"wheel_fl", "wheel_rl", "frame"]
const WHEELS_FIRST := ["wheel_fl", "wheel_rl", "wheel_fr", "wheel_rr", "door_l", "door_r", "seat_l", "seat_r",
	"bench", "rear_window", "tailgate", "rear_bumper", "carpet", "battery_front", "battery_middle",
	"battery_rear", "dash", "computer", "hood", "front_bumper", "wing_l", "wing_r", "windshield", "roof",
	"side_l", "side_r", "charger", "drive", "fan", "frame"]

func run() -> void:
	_library()
	await _stage()
	_shape()
	await _stays_put()
	await _take_apart("hood first", HOOD_FIRST)
	await _stage()
	await _take_apart("doors first", DOOR_FIRST)
	await _stage()
	await _take_apart("wheels first", WHEELS_FIRST)
	finish()

func _stage() -> void:
	var layout := PlotLayout.new()
	var car := {"key": "car", "x": 0, "z": -700, "turn": 0}
	var room := layout.floor_problem(car).is_empty()
	layout.floor_devices[CAR] = car
	check(room and layout.save(slot).is_empty()
		and PlotLayout.new().read(slot), "Place the car, save it and read it back")
	await restore()

func _spec(key: String) -> Dictionary:
	return line.catalog[CAR + "/" + key]

func _library() -> void:
	var box := Devices.bounds("car")
	check(absf(box.size.x - 1.74) < 0.01 and absf(box.size.y - 1.5) < 0.01 and absf(box.size.z - 4.2) < 0.01
		and absf(box.position.y) < 0.001, "The car is about 1.8 by 4.2 by 1.5 m and stands on the ground: " + str(box))
	var recipe: ModularObject = Devices.recipe("car")
	var appliance_modules: Dictionary = load("res://data/objects/standard_components.tres").components
	check(recipe.assembly.size() == 30 and recipe.assembly.all(func(entry: Dictionary) -> bool:
		return VehicleParts.components.has(entry.module) and not appliance_modules.has(entry.module)),
		"30 loads, all from the car's own library")
	var layout := PlotLayout.new()
	check(layout.recipes.car.group == "Vehicles" and layout.recipes.car.size == Vector2i(1, 2),
		"The editor offers the car and keeps two squares for it")
	check(layout.place({"key": "car", "cell": Vector2i(1, 8), "turn": 0, "size": Vector2i(1, 2)})
		and layout.catalog().has_all(["plot_000/hood", "plot_000/frame"]), "The editor places a car")
	check(not layout.place({"key": "car", "cell": Vector2i(1, 9), "turn": 0, "size": Vector2i(1, 2)}),
		"A second car cannot go through it")

# World boxes of one part, as the player and the tools meet it.
func _boxes(key: String) -> Array[AABB]:
	var spec := _spec(key)
	var pose := Transform3D(spec.basis, spec.center)
	var result: Array[AABB] = []
	for box in CarArt.part_sections(spec):
		result.append(pose * box)
	return result

func _shape() -> void:
	var keys: Array = Devices.recipe("car").assembly.map(func(entry: Dictionary) -> String: return entry.key)
	var boxes := {}
	for key: String in keys:
		boxes[key] = _boxes(key)
	var clashes: Array[String] = []
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			for a: AABB in boxes[keys[i]]:
				for b: AABB in boxes[keys[j]]:
					var shared := a.intersection(b).size
					var depth: float = shared[shared.min_axis_index()]
					var pair := "%s+%s" % [keys[i], keys[j]]
					if depth > 0.025 and not clashes.any(func(text: String) -> bool: return text.begins_with(pair)):
						clashes.append("%s %.3f at %s" % [pair, depth, a.intersection(b).get_center()])
	check(clashes.is_empty(), "No part sits inside another: " + str(clashes))
	var lowest := INF
	for box: AABB in boxes.frame:
		lowest = minf(lowest, box.position.y)
	var wheels := INF
	for box: AABB in boxes.wheel_fl:
		wheels = minf(wheels, box.position.y)
	check(absf(lowest) < 0.001 and absf(wheels) < 0.001, "The frame's feet and the wheels both reach the ground")
	var drawn := 0
	for key: String in keys:
		drawn += parts[CAR + "/" + key].find_children("*", "GeometryInstance3D", true, false).filter(
			func(node: Node) -> bool: return not node is Label3D).size()
	print("Car drawn objects: ", drawn)
	check(drawn < 110, "The whole car is drawn with %d objects" % drawn)
	var scrap := 0
	var right := true
	for key: String in keys:
		var spec := _spec(key)
		if key in KEPT:
			right = right and Slots.accepts(spec) and line.waste_destination(CAR + "/" + key).is_empty()
			var size := Slots.size_of(spec)
			right = right and Slots.standard_size(spec).is_equal_approx(spec.size) and Slots.fits(size, 0) and Slots.fits(size, 1)
			for ingredient: String in ["Motor", "Motherboard", "Power unit", "Power module"]:
				right = right and not Slots.matches_ingredient(spec, ingredient)
		elif key in BURNT:
			right = right and not Slots.accepts(spec) and spec.material == BURNT[key] and ScrapLine.scrap_for(spec) == 0
		else:
			right = right and not Slots.accepts(spec) and ScrapLine.scrap_for(spec) == METAL[key]
			scrap += ScrapLine.scrap_for(spec)
	check(right and KEPT.size() + BURNT.size() + METAL.size() == keys.size(),
		"Seven loads are kept for the rack, seven burn and sixteen are steel")
	check(scrap == 185, "The car's steel is worth 185 scrap: %d" % scrap)

# It cannot be carried off, walked through or used as a shelf.
func _stays_put() -> void:
	var open: Array[String] = []
	for id: String in line.catalog:
		if line.blocker(id).is_empty():
			open.append(id.get_slice("/", 1))
	open.sort()
	var expected: Array = ["door_l", "door_r", "hood"] + WHEELS
	expected.sort()
	check(open == Array(expected, TYPE_STRING, "", null), "Hood, doors and wheels are the ways in: " + str(open))
	check(line.blocker(CAR + "/frame") != "" and not game.town.pick_up(parts[CAR + "/frame"]), "The frame is locked")
	var door: ScrapComponent = parts[CAR + "/door_l"]
	check(not game.town.pick_up_device(door) and line.held_device.is_empty(), "The whole car cannot be carried")
	check(not preload("res://scripts/player/support_surface.gd").under(
		{"collider": parts[CAR + "/roof"], "normal": Vector3.UP, "position": HOME + Vector3.UP * 1.5}),
		"Nothing is stacked on the car")
	for z: float in [1.32, 0.3, -0.9, -1.32]:
		player.global_position = HOME + Vector3(2.2, 0.01, z)
		await physics_frame
		await walk_to(Vector2(0, HOME.z + z))
		check(player.position.x > 1.0, "The car stops a walking player at %.2f: %.2f" % [z, player.position.x])
		check(await walk_to(Vector2(2.2, HOME.z + z)), "And lets them walk away again")

# Stand somewhere outside the car, on the ground, and get the fastener under the crosshair.
func _reach(id: String, index: int) -> bool:
	if sight(id, index):
		return true
	var part: ScrapComponent = parts[id]
	var point := part.bolts[index].global_position
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	for x: float in [1.25, 1.5, 1.9, 0.6, 0.0]:
		for side: int in [1, -1]:
			for z in range(-30, 31, 3):
				var at := Vector3(x * side, 0.01, HOME.z + z * 0.1)
				if x < 1.0 and absf(z * 0.1) < 2.4:
					continue
				query.transform.origin = at + player.get_node("Collider").position
				if not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
					continue
				player.global_position = at
				look(point)
				if tool.target == part and tool.bolt_index == index:
					return true
	return false

func _take_apart(label: String, order: Array) -> void:
	await physics_frame
	var missed: Array[String] = []
	var kept := 0
	var burnt := 0
	var early := false
	var iron := state.refined.metal
	var scrap := line.scrap
	var total := 0
	for key: String in order:
		var id := CAR + "/" + key
		var part: ScrapComponent = parts[id]
		if key != "frame":
			early = early or line.blocker(CAR + "/frame").is_empty()
		if not line.blocker(id).is_empty():
			missed.append("%s blocked: %s" % [key, line.blocker(id)])
			break
		for i in part.bolts.size():
			if not _reach(id, i):
				missed.append("%s fastener %d" % [key, i + 1])
				game.town.turn(part, i, 10)
			else:
				turn_bolt(10)
		if not game.town.pick_up(part):
			missed.append("take " + key)
			break
		if line.is_valuable(id):
			var rack: WorkshopRack = game.town.component_rack
			# Any shelf that still has room.
			for row: float in [0.3, 1.3, 1.9]:
				for x: float in [-0.7, 0.0, 0.7]:
					if id not in line.racked_parts:
						rack.store(game.town, {"collider": rack, "position": rack.to_global(Vector3(x, row, 0.4))})
			if id in line.racked_parts:
				kept += 1
			else:
				missed.append("rack " + key)
				break
		elif not line.waste_destination(id).is_empty():
			game.use_station(game.get_node("Crawler/Burner"))
			if line.held.is_empty() and line.scrap == scrap + total:
				burnt += 1
		else:
			total += ScrapLine.scrap_for(part.data)
			if not use_machine("Recycler") or line.shredding != id:
				missed.append("recycle " + key)
				break
			var feed := (game.town.recycler.inlet as Node3D).get_node("FeedLoad") as Node3D
			if absf(feed.basis.get_scale().x - 1.0) > 0.001:
				missed.append("%s shrunk to fit the Recycler: %.2f" % [key, feed.basis.get_scale().x])
			line.advance(10)
			line.advance(30)
			await process_frame
		await physics_frame
	check(missed.is_empty(), "Take the car apart, %s: %s" % [label, missed])
	check(not early, "The floor frame stays locked until the end, %s" % label)
	check(kept == KEPT.size() and burnt == BURNT.size() and total == 185
		and state.refined.metal == iron and line.scrap == scrap + total,
		"%d parts racked, %d burned for nothing, %d scrap paid once, %s" % [kept, burnt, total, label])
	check(order.all(func(key: String) -> bool:
		return line.detached(CAR + "/" + key) and (key in KEPT or not game.town.pick_up(parts[CAR + "/" + key])))
		and order.size() == 30, "Nothing is left over, %s" % label)
