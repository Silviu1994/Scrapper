extends "res://tests/play_fixture.gd"

const PREFIX := "mill_01_"
const DECK := PREFIX + "floor"
const FLIGHT := PREFIX + "stairs"
const ORIGIN := Vector3(30.5, 0, -87.8)

func run() -> void:
	await restore()
	plans()
	if not failures:
		await old_drops()
	if not failures:
		await strip_mill()
	finish()

func old_drops() -> void:
	var old := saves._snapshot().duplicate(true)
	old.line.wide_cells = false
	old.line.erase("mill_layout")
	var near := "garage_01_wall_rear_0"
	var far := "garage_01_wall_rear_1"
	old.line.bolts[near] = [1, 1, 1, 1]
	old.line.bolts[far] = [1, 1, 1, 1]
	old.line.dropped[near] = [24.85, 0.14, -89]
	old.line.dropped[far] = [0, 0.14, -76]
	write_slot(old)
	await restore()
	check(line.dropped.has_all([near, far]) and parts[near].global_position.x < 21.5
		and parts[FLIGHT].global_position.is_equal_approx(Vector3(24.85, 1.5, -92))
		and line.catalog[FLIGHT].size.z == 6
		and parts[far].global_position.distance_to(Vector3(0, 0.14, -76)) < 0.05
		and aim(near, -1, 0) and saves.save() and read_file(slot).line.mill_layout
		and not read_file(slot).line.wide_cells,
		"Rescue an old pallet at the new stair base without moving unrelated cargo")
	slot = folder + "/clear_mill.json"
	await restore()

func plans() -> void:
	var plan := BuildingBlueprint.new()
	plan.wide_grid = true
	plan.floors = 2
	plan.depth = 4
	check(not plan.expand(), "Require space to walk around the stairwell")
	plan.width = 3
	plan.depth = 3
	check(not plan.expand(), "Require both landings")
	plan.depth = 5
	var other := {}
	plan.mount(other, "wide", Vector3.ZERO, PI / 2)
	check(other.wide_stairs.approach.is_equal_approx(Vector3.RIGHT)
		and other.wide_floor.size.is_equal_approx(Vector3(14.76, 24.76, 0.22))
		and other.wide_upper_front_1.approach.is_equal_approx(Vector3.LEFT)
		and other.wide_upper_front_1.center.is_equal_approx(Vector3(12.5, 4.5, 0))
		and other.wide_roof_2.approach.is_equal_approx(Vector3.DOWN)
		and other.wide_stairs.requires.size() == 19,
		"Rotate a wider mill with inward screw faces and three overhead roof strips")
	plan.partitions = [Vector4i(0, 0, 1, 0)]
	check(not plan.expand(), "Block unverified stair and partition combinations")
	var bad := saves._snapshot().duplicate(true)
	bad.line.bolts[FLIGHT] = [1, 1]
	bad.refined.metal = 4
	check(not saves.validate(bad), "Reject a missing flight before upper disassembly")
	var deck: Dictionary = line.catalog[DECK]
	var roof: Dictionary = line.catalog[PREFIX + "roof_0"]
	check(deck.footprint.size == Vector2(10, 20) and deck.footprint.stair_opening == Vector2(1.8, 10)
		and deck.points == PackedVector2Array([Vector2(-1.12, 7.5), Vector2(1.12, 7.5)])
		and deck.drop_origin.is_equal_approx(ORIGIN + Vector3(0, 0, 7.5))
		and roof.points == PackedVector2Array([Vector2(-2.12, -7.5), Vector2(2.12, -7.5)]),
		"Deck bolts and drop stay at the entrance, roof bolts over the upper landing")
	var space := player.get_world_3d().direct_space_state
	for z: float in [-7.5, -2.5, 0.0, 2.5, 7.5]:
		var high := ORIGIN + Vector3(0, 4, z)
		var ray := PhysicsRayQueryParameters3D.create(high, high + Vector3.DOWN * 3.8, 3)
		var hit := space.intersect_ray(ray)
		var flight := absf(z) < 5
		check(hit.get("collider") == parts[FLIGHT if flight else DECK]
			and is_equal_approx(hit.position.y, 1.5 - z * 0.3 if flight else 3.0),
			"Deck opening and pitch at local z = " + str(z))

# Each fastener must be visible from a real standing position on the right
# level, even before a single wall comes off. Never stand over the cutout.
func aim(id: String, index: int, level: float) -> bool:
	var part: ScrapComponent = parts[id]
	var point := part.global_position if index < 0 else part.bolts[index].global_position
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	for radius: float in [1.32, 0.82, 1.95, 0.56]:
		for i in 16:
			var pos := point + Vector3.BACK.rotated(Vector3.UP, TAU * i / 16) * radius
			pos.y = level + 0.01
			var local := (pos - ORIGIN).abs()
			if not inside(pos) or (level > 0 and (local.x > 4.5 or local.z > 9.5 or (local.x < 1.25 and local.z < 5.35))):
				continue
			query.transform.origin = pos + player.get_node("Collider").position
			if not space.intersect_shape(query, 1).is_empty():
				continue
			player.global_position = pos
			look(point)
			if tool.target == part and tool.bolt_index == index:
				return true
	printerr("No standing target ", id, " joint ", index, " at ", point)
	return false

func strip_mill() -> void:
	var keys: Array[String] = []
	var fasteners := 0
	var total := 0
	for id: String in line.catalog:
		if not id.begins_with(PREFIX):
			continue
		keys.append(id)
		var spec: Dictionary = line.catalog[id]
		total += spec.metal
		for index in spec.bolts:
			if not aim(id, index, 3.0 if spec.get("upper", false) else 0.0):
				check(false, "Reach mounted joint " + id)
				return
			fasteners += 1
	check(keys.size() == 39 and total == 115 and fasteners == 124, "All 124 fasteners on 39 loads are reachable")
	for id: String in keys:
		var spec: Dictionary = line.catalog[id]
		var level := 3.0 if spec.get("upper", false) else 0.0
		if id == FLIGHT:
			player.global_position = ORIGIN + Vector3(0, 3.01, -7.5)
			check(not line.blocker(id) and not game.town.turn(parts[id], 0, 5) and not line.progress(id, 0),
				"Even after removing both roofs an upstairs player retains the flight")
		if id == DECK:
			check(line.detached(FLIGHT) and not line.blocker(id) and line.blocker(PREFIX + "post_0_0"),
				"Landing releases only after the stair flight and retains the columns")
		var before: int = state.refined.metal
		for i in spec.bolts:
			if not aim(id, i, level):
				check(false, "Access " + id)
				return
			turn_bolt(4)
			if line.progress(id, i) < 1:
				check(false, "Release %s joint %d (%s)" % [id, i, line.blocker(id)])
				return
		for i in 42:
			await physics_frame
		if not line.dropped.has(id) or state.refined.metal != before or not aim(id, -1, level):
			check(false, "Recover unpaid pallet at its original level " + id)
			return
		press_e()
		if not process_load(id, spec.metal) or line.pick_up(id):
			check(false, "Process exactly once " + id)
			return
	check(state.refined.metal == 115 and not state.pending() and saves.save(),
		"The mill pays 115 Metal through the two machines")
	await restore()
	for id: String in keys:
		if parts[id].collision_layer or parts[id].visible or not line.detached(id) or line.pick_up(id):
			check(false, "Removed load on restart " + id)
			return
	check(state.refined.metal == 115 and line.dropped.is_empty() and not line.held,
		"Empty footprint stays clear after reloading")
