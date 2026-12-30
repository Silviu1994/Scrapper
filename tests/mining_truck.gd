extends "res://tests/play_fixture.gd"

# The mining truck: its own parts, both heights of the lift, two ways through it and nothing left over.
const Lift := preload("res://scripts/vehicles/vehicle_lift.gd")
const CarArt := preload("res://scripts/vehicles/car_art.gd")
const MiningArt := preload("res://scripts/vehicles/mining_truck_art.gd")
const LiftArt := preload("res://scripts/vehicles/lift_art.gd")
const VehicleParts := preload("res://data/vehicles/vehicle_parts.tres")
const Fixings := preload("res://tests/fixings.gd")
const TRUCK := "device_1"
const HOME := Vector3(0, 0, -72)
const WHEELS := ["fl", "fr", "rl", "rr"]
const BURNT := {"windscreen": "glass", "seat": "fabric", "dash": "fabric", "tyre_fl": "rubber", "tyre_fr": "rubber",
	"tyre_rl": "rubber", "tyre_rr": "rubber"}
const KEPT := ["battery_1", "battery_2", "battery_3", "battery_4", "motor_front", "motor_rear", "pump", "charger",
	"fan", "computer"]
const METAL := {"roof": 40, "door_l": 15, "door_r": 15, "back": 25, "side_l": 10, "side_r": 10, "nose": 20,
	"tailgate": 30, "bed_side_l": 35, "bed_side_r": 35, "headboard": 35, "floor_front": 40, "floor_mid": 40,
	"floor_rear": 40, "guard_fl": 10, "guard_fr": 10, "guard_rl": 10, "guard_rr": 10, "rim_fl": 25, "rim_fr": 25,
	"rim_rl": 25, "rim_rr": 25, "belly_front": 30, "belly_rear": 30, "tray": 40, "cover_front": 20, "cover_rear": 20,
	"axle_front": 60, "axle_rear": 60, "cylinder_l": 15, "cylinder_r": 15, "cross_front": 20, "cross_mid": 20,
	"cross_rear": 20, "cab_frame": 40, "rail_fl": 30, "rail_fr": 30, "rail_rl": 50, "rail_rr": 50}
# The cab and bed first, then the belly from below, then the chassis.
const TOP_FIRST := ["roof", "windscreen", "door_l", "door_r", "back", "side_l", "side_r", "dash", "computer", "seat",
	"nose", "charger", "fan", "tailgate", "bed_side_l", "bed_side_r", "headboard", "floor_front", "floor_mid",
	"floor_rear", "guard_fl", "guard_fr", "guard_rl", "guard_rr", "tyre_fl", "rim_fl", "tyre_fr", "rim_fr", "tyre_rl",
	"rim_rl", "tyre_rr", "rim_rr", "belly_front", "belly_rear", "battery_1", "battery_2", "battery_3", "battery_4",
	"tray", "cover_front", "motor_front", "axle_front", "cover_rear", "motor_rear", "axle_rear", "pump",
	"cylinder_l", "cylinder_r", "cross_front", "cross_mid", "cross_rear", "cab_frame", "rail_fl", "rail_fr", "rail_rl", "rail_rr"]
# Exposed covers, one belly plate at a time, then the rear chassis with the cab still standing.
const BELLY_FIRST := ["cover_rear", "motor_rear", "cover_front", "motor_front", "tyre_rr", "rim_rr", "tyre_rl", "rim_rl",
	"axle_rear", "belly_rear", "cylinder_r", "cylinder_l", "pump", "battery_4", "battery_3", "belly_front",
	"battery_2", "battery_1", "tray", "guard_rr", "guard_rl", "tailgate", "bed_side_r", "bed_side_l", "floor_rear",
	"cross_rear", "floor_mid", "cross_mid", "headboard", "floor_front", "rail_rl", "windscreen", "back", "side_r", "side_l",
	"door_l", "seat", "dash", "computer", "door_r", "roof", "nose", "fan", "charger", "tyre_fr", "rim_fr", "tyre_fl",
	"rim_fl", "axle_front", "guard_fr", "guard_fl", "cross_front", "cab_frame", "rail_fr", "rail_rr", "rail_fl"]

const FRONT_RAILS := ["rail_fl", "rail_fr"]

var lift: VehicleLift
var lifts := {} # Part key to "up", "down" or "either".

func run() -> void:
	_library()
	await _stage()
	_shape()
	_tread()
	_fixings()
	_local_blockers()
	_arms()
	await _from_the_ground()
	await _high_work()
	await _stage()
	await _take_apart("top first", TOP_FIRST)
	await _stage()
	await _take_apart("belly first", BELLY_FIRST)
	finish()

func _stage() -> void:
	await restore()
	lift = Lift.stand(game.town, "mining_truck", TRUCK, HOME, 0.0)
	await physics_frame
	await physics_frame

func _spec(key: String) -> Dictionary:
	return line.catalog[TRUCK + "/" + key]

func _part(key: String) -> ScrapComponent:
	return parts[TRUCK + "/" + key]

func _library() -> void:
	var box := Devices.bounds("mining_truck")
	print("Truck bounds ", box)
	var recipe: ModularObject = Devices.recipe("mining_truck")
	for entry: Dictionary in recipe.assembly:
		lifts[entry.key] = entry.lift
	var outside: Array = recipe.assembly.filter(func(entry: Dictionary) -> bool:
		return not VehicleParts.components.has(entry.module))
	check(recipe.assembly.size() == 56 and outside.is_empty(), "56 loads, all from the vehicle library")
	check(recipe.lift_points.size() == 4 and is_equal_approx(recipe.belly, 0.6), "The data says how a lift carries it")
	check(not Devices.KEYS.has("mining_truck"), "No list offers it for the bare ground")
	var tall: Array = MiningArt.sections("mine_rail_front", Vector3(0.59, 0, 0)).filter(
		func(box: AABB) -> bool: return box.end.y > 1.13 or box.size.y > 0.3)
	check(tall.is_empty(), "A front rail carries nothing of the cab")

# In any order the recipe allows, so with the wheels, the bed or the cab off in whatever turn.
func _fixings() -> void:
	var loose := Fixings.loose_bolts(line, parts, TRUCK)
	check(loose.is_empty(), "Every bolt goes into something that cannot leave first: %s" % [loose])
	# The plate over a cross member hides its top bolts, so the card has to name it.
	check(TRUCK + "/floor_front" in _spec("cross_front").requires and TRUCK + "/floor_mid" in _spec("cross_mid").requires,
		"A cross member waits for the bed floor plate over it")
	var unheld := Fixings.unheld(line, TRUCK)
	check(unheld.is_empty(), "Every part rests on something that cannot leave first: %s" % [unheld])

func _local_blockers() -> void:
	var expected := {
		"battery_1": ["belly_front"], "battery_2": ["belly_front"], "battery_3": ["belly_rear"],
		"battery_4": ["belly_rear"], "cover_front": [], "cover_rear": [], "motor_front": ["cover_front"],
		"motor_rear": ["cover_rear"], "windscreen": [], "back": [], "side_l": [], "side_r": [], "seat": [],
		"dash": [], "computer": ["dash"], "cross_front": ["floor_front"], "cross_mid": ["floor_mid"],
		"cross_rear": ["floor_rear"], "floor_mid": ["bed_side_l", "bed_side_r"],
		"floor_rear": ["bed_side_l", "bed_side_r"], "floor_front": ["bed_side_l", "bed_side_r", "headboard"]}
	var wrong: Array[String] = []
	for key: String in expected:
		var local: Array = _spec(key).requires.map(func(id: String) -> String: return id.get_slice("/", 1))
		if local != expected[key]:
			wrong.append(key)
	check(wrong.is_empty(), "Only the cover or fastening at this part can lock it: %s" % [wrong])
	check("device_1/cab_frame" in _spec("rail_fl").requires and "device_1/cab_frame" in _spec("rail_fr").requires
		and "device_1/cab_frame" not in _spec("rail_rl").requires and "device_1/cab_frame" not in _spec("rail_rr").requires,
		"The cab is bolted to the front rails, clear of the standalone rear rail")

# The lift's arms reach under the belly and hold the rails, without a part of the truck in their way.
func _arms() -> void:
	var at: float = Devices.recipe("mining_truck").belly - LiftArt.UNDER
	check(at + LiftArt.ARM.y * 0.5 < 0.6 and at + LiftArt.ARM.y * 0.5 > 0.5,
		"The arms lie just under the belly: their top at %.2f m" % (at + LiftArt.ARM.y * 0.5))
	var space := player.get_world_3d().direct_space_state
	var crossed: Array[String] = []
	for arm: Dictionary in LiftArt.arms(Devices.recipe("mining_truck").lift_points, at):
		var box := BoxShape3D.new()
		box.size = arm.size
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = box
		query.transform = lift.global_transform * arm.pose
		query.collision_mask = 7
		for contact: Dictionary in space.intersect_shape(query, 8):
			if contact.collider is ScrapComponent:
				crossed.append((contact.collider as ScrapComponent).data.title)
	check(crossed.is_empty(), "No arm runs through a part of the truck: %s" % [crossed])
	check(LiftArt.POST_X - LiftArt.SLEEVE.x * 0.5 - Devices.bounds("mining_truck").size.x * 0.5 >= 0.7,
		"A player fits between the truck and a carriage")

# World boxes of one part, as the player and the tools meet it.
func _boxes(key: String) -> Array[AABB]:
	var spec := _spec(key)
	var pose := Transform3D(spec.basis, spec.center)
	var result: Array[AABB] = []
	for box in CarArt.part_sections(spec):
		result.append(pose * box)
	return result

func _tread() -> void:
	var mesh := MiningArt.M.new()
	MiningArt._tyre(mesh, 1.0)
	var holder := Node3D.new()
	var surface := mesh.commit(holder)
	var arrays := surface.mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tint := MiningArt.M.tint(MiningArt.TREAD)
	var left := false
	var right := false
	var body_radius := 0.0
	var lug_radius := 0.0
	for i in points.size():
		var radius := Vector2(points[i].y, points[i].z).length()
		if colors[i].is_equal_approx(tint):
			lug_radius = maxf(lug_radius, radius)
			left = left or points[i].x < -0.02
			right = right or points[i].x > 0.02
		else:
			body_radius = maxf(body_radius, radius)
	check(left and right and lug_radius - body_radius >= 0.025
		and lug_radius >= MiningArt.TREAD_RADIUS and lug_radius <= MiningArt.TREAD_RADIUS + 0.003,
		"Two contrasting rows of treads stand proud of the tyre, within its original radius")
	holder.free()

func _shape() -> void:
	var keys: Array = lifts.keys()
	var boxes := {}
	for key: String in keys:
		boxes[key] = _boxes(key)
	var whole: AABB = boxes.nose[0]
	var clashes: Array[String] = []
	for i in keys.size():
		for a: AABB in boxes[keys[i]]:
			whole = whole.merge(a)
		for j in range(i + 1, keys.size()):
			for a: AABB in boxes[keys[i]]:
				for b: AABB in boxes[keys[j]]:
					var shared := a.intersection(b).size
					var depth: float = shared[shared.min_axis_index()]
					var pair := "%s+%s" % [keys[i], keys[j]]
					if depth > 0.025 and not clashes.any(func(text: String) -> bool: return text.begins_with(pair)):
						clashes.append("%s %.3f at %s" % [pair, depth, a.intersection(b).get_center() - HOME])
	check(clashes.is_empty(), "No part sits inside another: " + str(clashes))
	check(absf(whole.size.x - 3.0) < 0.02 and absf(whole.size.y - 2.4) < 0.02 and absf(whole.size.z - 7.0) < 0.02
		and absf(whole.position.y) < 0.001, "3 by 7 by 2.4 m on its wheels: %s" % whole)
	var lowest := INF
	for key: String in keys:
		if not key.begins_with("tyre") and lifts[key] == "up":
			for box: AABB in boxes[key]:
				lowest = minf(lowest, box.position.y)
	check(lowest >= 0.4, "Nothing under the belly hangs lower than the motors may: %.3f" % lowest)
	var skyward: Array[String] = []
	var fasteners := 0
	var drawn := 0
	for key: String in keys:
		var part := _part(key)
		fasteners += part.bolts.size()
		drawn += part.find_children("*", "GeometryInstance3D", true, false).filter(
			func(node: Node) -> bool: return not node is Label3D).size()
		for head: Node3D in part.bolts:
			var out := head.global_position - part.global_position
			if head.global_basis.z.normalized().y > 0.7 and head.global_position.y > 1.5:
				skyward.append(key)
	check(skyward.is_empty(), "No fastener on a face that looks up above 1.5 m: %s" % [skyward])
	print("Truck fasteners: ", fasteners, "   drawn objects: ", drawn)
	check(fasteners >= 160 and fasteners <= 180, "About 170 fasteners: %d" % fasteners)
	var scrap := 0
	var right := true
	for key: String in keys:
		var spec := _spec(key)
		var size := Slots.size_of(spec)
		if key in KEPT:
			right = right and Slots.accepts(spec) and line.waste_destination(TRUCK + "/" + key).is_empty()
			right = right and Slots.standard_size(spec).is_equal_approx(spec.size) and Slots.fits(size, 0)
		elif key in BURNT:
			right = right and not Slots.accepts(spec) and spec.material == BURNT[key] and ScrapLine.scrap_for(spec) == 0
		else:
			right = right and METAL.has(key) and not Slots.accepts(spec) and ScrapLine.scrap_for(spec) == METAL[key]
			scrap += ScrapLine.scrap_for(spec)
	check(right and KEPT.size() + BURNT.size() + METAL.size() == keys.size(),
		"Ten loads are kept for the rack, seven burn and the rest is metal")
	check(scrap == 1080, "The truck's metal is worth 1080 scrap: %d" % scrap)

# Lowered, nothing under the belly can be seen by someone standing or crouching around it.
func _from_the_ground() -> void:
	var open: Array[String] = []
	for id: String in line.catalog:
		if line.blocker(id).is_empty():
			open.append(id.get_slice("/", 1))
	open.sort()
	var expected: Array = ["roof", "windscreen", "door_l", "door_r", "back", "side_l", "side_r", "dash", "seat", "nose",
		"tailgate", "belly_front", "belly_rear", "cover_front", "cover_rear"]
	for wheel: String in WHEELS:
		expected.append_array(["guard_" + wheel, "tyre_" + wheel])
	expected.sort()
	check(open == Array(expected, TYPE_STRING, "", null), "The ways in: " + str(open))
	check(not game.town.pick_up_device(_part("door_l")) and line.held_device.is_empty(), "The truck cannot be carried")
	check(not preload("res://scripts/player/support_surface.gd").under(
		{"collider": _part("roof"), "normal": Vector3.UP, "position": HOME + Vector3.UP * 2.26}), "Nothing is stacked on it")
	var seen := _seen_crouching()
	check(seen.is_empty(), "Lowered, nothing under the belly is in reach, crouching included: %s" % [seen])

# Every fastener of a part for below that some standing or crouched player can point the tool at.
func _seen_crouching() -> Array[String]:
	var below: Array = lifts.keys().filter(func(key: String) -> bool:
		return lifts[key] == "up" and parts.has(TRUCK + "/" + key) and not line.detached(TRUCK + "/" + key))
	var found: Array[String] = []
	var space := player.get_world_3d().direct_space_state
	var tall: float = player.eyes.position.y
	for eye: float in [player.crouch_height - 0.2, tall]:
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.34
		capsule.height = eye + 0.2
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.collision_mask = player.collision_mask
		player.eyes.position.y = eye
		for x in range(-16, 17):
			for z in range(-24, 25):
				var at := HOME + Vector3(x * 0.2, 0.01, z * 0.2)
				query.transform.origin = at + Vector3.UP * capsule.height * 0.5
				if not space.intersect_shape(query, 1).is_empty():
					continue
				player.global_position = at
				for key: String in below:
					var part := _part(key)
					for i in part.bolts.size():
						var point := part.bolts[i].global_position
						if point.distance_to(at + Vector3.UP * eye) > tool.reach:
							continue
						look(point)
						if tool.target == part and tool.bolt_index == i and not found.has("%s %d" % [key, i + 1]):
							found.append("%s %d" % [key, i + 1])
	player.eyes.position.y = tall
	return found

# With the truck up, the cab is over head height; a ladder or the button solves it.
func _high_work() -> void:
	lift.snap(true)
	await physics_frame
	await physics_frame
	var id := TRUCK + "/roof"
	var roof := _part("roof")
	var point := roof.bolts[0].global_position
	var side := signf(point.x - HOME.x)
	player.global_position = Vector3(point.x + side * 1.0, 0.01, point.z)
	look(point)
	check(tool.target == roof and tool.too_far == "Too high   /   Needs the ladder",
		"Raised, the cab roof is too high: '%s'" % tool.too_far)
	var climbed := ladder_sight(id, 0)
	check(climbed and tool.too_far.is_empty(), "From the ladder it is in reach: %s '%s' from %s at %s" % [
		climbed, tool.too_far, player.global_position - HOME, point - HOME])
	put_ladder_back()
	lift.snap(false)
	await physics_frame
	await physics_frame
	check(sight(id, 0) and tool.too_far.is_empty(), "Lowered, from the ground")
	lift.snap(true)
	await physics_frame
	var walked := true
	for x: float in [0.0, 0.9, -0.9]:
		player.global_position = HOME + Vector3(x, 0.01, 4.6)
		await physics_frame
		walked = walked and await walk_to(Vector2(HOME.x + x, HOME.z - 4.6))
	check(walked, "Raised, a standing player walks the length of it underneath")
	lift.snap(false)

# Stand somewhere around the fastener and get it under the crosshair.
func _reach(id: String, bolt := -1) -> bool:
	if sight(id, bolt):
		return true
	var part: ScrapComponent = parts[id]
	var points: Array[Vector3] = []
	if bolt >= 0:
		points.append(part.bolts[bolt].global_position)
	else:
		for child in part.get_children():
			if child is CollisionShape3D and not child.disabled:
				points.append(child.global_position)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	for point: Vector3 in points:
		for radius: float in [0.9, 1.4, 0.55, 2.0, 0.25, 2.7]:
			for step in 16:
				var spot := point + Vector3.FORWARD.rotated(Vector3.UP, step * TAU / 16) * radius
				spot.y = 0.01
				query.transform.origin = spot + player.get_node("Collider").position
				if not space.intersect_shape(query, 1).is_empty():
					continue
				player.global_position = spot
				look(point)
				if tool.target == part and (bolt < 0 or tool.bolt_index == bolt) and tool.too_far.is_empty():
					return true
	return false

func _take_apart(label: String, order: Array) -> void:
	await physics_frame
	var missed: Array[String] = []
	var burnt := 0
	var paid := 0
	var iron := state.refined.metal
	var emptied := 0
	var adrift := {}
	for key: String in order:
		var id := TRUCK + "/" + key
		if not line.blocker(id).is_empty():
			missed.append("%s blocked: %s" % [key, line.blocker(id)])
			break
		# Where the table says the lift is.
		lift.snap(lifts[key] == "up")
		await physics_frame
		var part: ScrapComponent = parts[id]
		# What the table calls "either" is in reach with the truck up as well.
		if lifts[key] == "either":
			lift.snap(true)
			await physics_frame
			for i in part.bolts.size():
				if not _reach(id, i):
					missed.append("%s fastener %d, truck up" % [key, i + 1])
			put_ladder_back()
			lift.snap(false)
			await physics_frame
		var held := key == "cab_frame" and FRONT_RAILS.all(func(rail: String) -> bool:
			return not line.blocker(TRUCK + "/" + rail).is_empty())
		for i in part.bolts.size():
			if _reach(id, i):
				turn_bolt(10)
			if line.progress(id, i) < 1.0:
				missed.append("%s fastener %d" % [key, i + 1])
				game.town.turn(part, i, 10)
		put_ladder_back()
		if part.bolts.is_empty() and not _reach(id):
			missed.append("reach " + key)
		if not game.town.pick_up(part):
			missed.append("take " + key)
			break
		if line.is_valuable(id):
			var rack: WorkshopRack = game.town.component_rack
			for row: float in [1.9, 1.3, 0.3]:
				for x: float in [-0.75, -0.25, 0.25, 0.75]:
					if id not in line.racked_parts:
						rack.store(game.town, {"collider": rack, "position": rack.to_global(Vector3(x, row, 0.4))})
			if id not in line.racked_parts:
				missed.append("rack " + key)
				break
		elif not line.waste_destination(id).is_empty():
			var before := line.scrap
			use_machine("Recycler")
			if line.held != id:
				missed.append("the Recycler took " + key)
			game.use_station(game.get_node("Crawler/Compactor"))
			if line.held.is_empty() and line.scrap == before:
				burnt += 1
		else:
			if line.storage_blocker(id):
				emptied += line.scrap
				line.scrap = 0
			var before := line.scrap
			if not use_machine("Recycler") or line.shredding != id:
				missed.append("recycle " + key)
				break
			line.advance(30)
			line.advance(60)
			paid += line.scrap - before
			await process_frame
		for loose: String in Fixings.unheld(line, TRUCK, false):
			if not adrift.has(loose):
				adrift[loose] = key
		if key == "cab_frame":
			check(held and FRONT_RAILS.all(func(rail: String) -> bool:
				return not line.detached(TRUCK + "/" + rail) and line.blocker(TRUCK + "/" + rail).is_empty()),
				"The cab frame comes off alone and frees the bare rails, %s" % label)
		# The truck comes down again between parts, so the next one is judged from the ground.
		lift.snap(false)
		await physics_frame
	check(missed.is_empty(), "Take the truck apart, %s: %s" % [label, missed])
	check(adrift.is_empty(), "No remaining part touches nothing, %s (part: after taking) %s" % [label, adrift])
	var racked := KEPT.filter(func(key: String) -> bool: return (TRUCK + "/" + key) in line.racked_parts).size()
	check(racked == 10 and burnt == BURNT.size() and paid == 1080 and state.refined.metal == iron,
		"%d components racked, %d burned for nothing, %d scrap paid once, %s" % [racked, burnt, paid, label])
	var again := 0
	for key: String in KEPT:
		var id := TRUCK + "/" + key
		var slot: Array = line.racked_parts.get(id, [])
		if game.town.pick_up(parts[id]) and line.held == id:
			again += 1
			var rack: WorkshopRack = game.town.component_rack
			for x: float in [-0.75, -0.25, 0.25, 0.75]:
				for row: float in [1.9, 1.3, 0.3]:
					if id not in line.racked_parts:
						rack.store(game.town, {"collider": rack, "position": rack.to_global(Vector3(x, row, 0.4))})
			if id not in line.racked_parts:
				game.town.drop_at(Vector3(-24 + again, 0.4, -90))
	check(again == 10, "All ten lie on the rack together and each can be taken again: %d, %s" % [again, label])
	check(order.size() == 56 and order.all(func(key: String) -> bool: return line.detached(TRUCK + "/" + key)),
		"Nothing is left over, %s" % label)
