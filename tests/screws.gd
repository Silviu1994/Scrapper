extends "res://tests/play_fixture.gd"

# A screw that was started turns until it is out while the button is held and the view stays still.
# Every fastener is aimed at with the tool's own ray from a few places, held, and has to come out.
# The part is then taken away, so that what lies under it can be aimed at next.
const Stage := preload("res://tests/testing_stage.gd")
const Pieces := preload("res://tests/testing_pieces.gd")

const DISTANCES := [1.3, 0.8, 1.8]
const TURNS := 16
const OPEN_GROUND := Vector3(-24, 0, -94) # Where a piece is turned over, with room all round.
const LAST_TRIES := [0.55, 2.2, 2.7] # For a screw that no place above can see.
# The feet against a high fastener, on a stand. The last ones look down on it from above.
const RAISED := [-1.6, -0.9, -2.1, -0.4, 0.0]
# Where these are worked, every place found is tried: the screws the tester lost.
const CLOSELY := ["compressor", "freezer_liner", "fridge_liner"]
const CLOSE_PLACES := 12
const PLACES := 2
const STEPS := 4 # Scans in one hold.

var stage: RefCounted
var stand: StaticBody3D
var count := {"fasteners": 0, "holds": 0, "lost": 0, "unseen": 0}
var lost_parts := {}
var unseen_parts := {}
var kinds := {}
var looked_away := false

func run() -> void:
	spare_tools = GameState.sold_tools()
	var groups: Array = [["manual", "car"], ["house:family_house"], ["hall:tall_hall", "mining_truck"]]
	var arguments := OS.get_cmdline_user_args()
	if "--pieces" in arguments:
		groups = [Array(arguments[arguments.find("--pieces") + 1].split(","))]
	for names: Array in groups:
		if not await _set_out(names):
			break
		await _strip()
	print("Fasteners aimed at %d, holds %d, lost %d, never seen %d" % [count.fasteners, count.holds,
			count.lost, count.unseen])
	print("Kinds: ", kinds)
	print("Lost: ", lost_parts)
	print("Never seen: ", unseen_parts)
	check(count.lost == 0, "Every held screw comes out without moving the view: %d of %d holds lost"
			% [count.lost, count.holds])
	if "--pieces" not in arguments:
		check(looked_away, "Looking away stops the screw, and it keeps its progress")
		check(count.unseen == 0, "Every fastener was aimed at: %s" % [unseen_parts])
	finish()

func _set_out(names: Array) -> bool:
	stage = Stage.new()
	for name: String in names:
		var problem := ""
		if name == "manual":
			problem = ", ".join(stage.set_out_manual())
		else:
			var found := Pieces.piece(name)
			if name.begins_with("house:"):
				found.bare = true # Walls, roof and porch. The furniture stands in the other group.
			problem = stage.add(found)
		if problem:
			check(false, "Cannot set out " + problem)
			return false
	var error: String = stage.layout.save(slot)
	check(error.is_empty(), "Set out %s %s" % [names, error])
	await restore()
	stage.finish(game)
	_build_stand()
	await physics_frame
	await physics_frame
	return error.is_empty()

# Something to stand on at any height, so that high work needs no ladder here.
func _build_stand() -> void:
	stand = StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.05, 0.5)
	var shape := CollisionShape3D.new()
	shape.shape = box
	stand.add_child(shape)
	stand.collision_layer = 1
	game.add_child(stand)
	stand.position = Vector3.DOWN * 50.0

func _strip() -> void:
	var flipped := {}
	while true:
		var taken := false
		var under: Array[String] = []
		for id: String in line.catalog.keys():
			if line.detached(id) or not parts.has(id):
				continue
			var reason := line.blocker(id)
			if reason == "Turn it over first":
				under.append(id)
				continue
			if reason or game.town.access_blocker(id):
				continue
			var part: ScrapComponent = parts[id]
			if part.bolts.is_empty():
				line.bolts[id] = []
			else:
				await _lift(part)
				for i in part.bolts.size():
					await _unscrew(part, i)
			_away(id)
			await physics_frame
			taken = true
		if taken:
			continue
		var turned := false
		for id: String in under:
			var object: String = line.catalog[id].object_id
			if not flipped.has(object):
				flipped[object] = true
				turned = await _turn_over(id)
				if turned:
					break # Stripped before the next one is set down there.
		if not turned:
			break

func _lift(part: ScrapComponent) -> void:
	var lift := part.data.get("lift") as VehicleLift
	if not lift:
		return
	for row: Dictionary in Devices.recipe(part.data.map_symbol if Devices.FLOOR.has(part.data.map_symbol)
			else "mining_truck").assembly:
		if row.key == part.data.key:
			lift.snap(row.get("lift", "") == "up")
	await physics_frame

func _away(id: String) -> void:
	var part: ScrapComponent = parts[id]
	if not line.detached(id):
		# A screw that no hold could turn. Take the part all the same and carry on.
		var work := []
		work.resize(line.catalog[id].bolts)
		work.fill(1.0)
		line.bolts[id] = work
	line.ready.erase(id)
	line.dropped[id] = [-24.0, 0.4, -99.0]
	# Packed, so that turning the rest over does not bring it back into the way.
	part.pack()
	part.collision_layer = 0
	part.collision_mask = 0
	part.freeze = true
	part.hide()
	line.state.inventory_changed.emit()

func _turn_over(id: String) -> bool:
	var object: String = line.catalog[id].object_id
	stand.position = Vector3.DOWN * 50.0
	if not game.town.pick_up_device(parts[id]):
		return false
	select_key(KEY_T)
	var done := false
	for shift: float in [0.0, 3.0, 6.0, 9.0]:
		var goal := OPEN_GROUND + Vector3(shift, 0, 0)
		player.global_position = goal + Vector3(0, 0.01, -1.4)
		look(goal + Vector3.UP * 0.4)
		if game.town.drop_at(goal):
			done = true
			break
	await physics_frame
	await physics_frame
	return done

# Every place a player could stand and put the crosshair on this head.
func _places(part: ScrapComponent, i: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var head := part.bolts[i].global_position
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.collision_mask = player.collision_mask
	query.exclude = [stand.get_rid()]
	var ground: float = game.plot.Platform.height_at(game.plot, head) + 0.01
	var heights: Array = [ground]
	for below: float in RAISED:
		if head.y + below > ground + 0.2:
			heights.append(head.y + below)
	if part.data.map_symbol == "refrigerator":
		heights = [ground, ground + 0.25, ground + 0.45]
	for distances: Array in [DISTANCES, LAST_TRIES]:
		_look_round(part, i, heights, distances, query, found)
		if found:
			break
	return found

func _look_round(part: ScrapComponent, i: int, heights: Array, distances: Array,
		query: PhysicsShapeQueryParameters3D, found: Array[Dictionary]) -> void:
	var head := part.bolts[i].global_position
	var out := part.bolts[i].global_basis.z.normalized()
	var space := player.get_world_3d().direct_space_state
	for feet: float in heights:
		stand.position = Vector3.DOWN * 50.0
		for distance: float in distances:
			for step in TURNS:
				var spot := head + Vector3.FORWARD.rotated(Vector3.UP, step * TAU / TURNS) * distance
				spot.y = feet
				query.transform.origin = spot + player.collider.position
				if not space.intersect_shape(query, 1).is_empty():
					continue
				if _stand_at(spot, part, i, head):
					var towards := (player.eyes.global_position - head).normalized()
					found.append({"spot": spot, "facing": towards.dot(out)})
		if found.size() >= PLACES and part.data.get("key", "") not in CLOSELY:
			break

func _stand_at(spot: Vector3, part: ScrapComponent, i: int, head: Vector3) -> bool:
	var ground: float = game.plot.Platform.height_at(game.plot, spot) + 0.01
	stand.position = spot + Vector3.DOWN * 0.035 if spot.y > ground + 0.05 else Vector3.DOWN * 50.0
	stand.force_update_transform()
	player.global_position = spot
	look(head)
	return tool.target == part and tool.bolt_index == i and tool.too_far.is_empty()

# A spread from straight on to as slanting as the screw can still be seen.
func _chosen(places: Array[Dictionary], most: int) -> Array[Dictionary]:
	places.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.facing < b.facing)
	if places.size() <= most:
		return places
	var picked: Array[Dictionary] = []
	for n in most:
		picked.append(places[roundi(n * (places.size() - 1.0) / (most - 1))])
	return picked

func _unscrew(part: ScrapComponent, i: int) -> void:
	var id := part.id
	count.fasteners += 1
	var kind: String = part.data.connections[i] + " " + ("edge" if part.data.get("edge_screws", false)
			else "large" if part.large_fasteners else "roof" if part.roof_plate else part.data.kind)
	kinds[kind] = kinds.get(kind, 0) + 1
	var places := _places(part, i)
	var title: String = "%s/%s" % [part.data.map_symbol, part.data.get("key", id)]
	if places.is_empty():
		count.unseen += 1
		unseen_parts[title] = unseen_parts.get(title, 0) + 1
		return
	places = _chosen(places, CLOSE_PLACES if part.data.get("key", "") in CLOSELY else PLACES)
	for n in places.size():
		var last := n == places.size() - 1
		if not _stand_at(places[n].spot, part, i, part.bolts[i].global_position):
			continue
		if not looked_away:
			await _look_away(part, i, places[n].spot)
			continue
		count.holds += 1
		if not await _hold(part, i, 1.0 if last else 0.9):
			count.lost += 1
			lost_parts[title] = lost_parts.get(title, 0) + 1
		if not last or line.progress(id, i) < 1.0:
			_screw_back(part, i)
			await physics_frame
			if last:
				# Out of the way for the next screw, as if this one had come out.
				line.turn(id, i, 100.0, Vector3(-24, 0.4, -99))
				part.update_bolt(i, line.progress(id, i))
		await physics_frame

func _screw_back(part: ScrapComponent, i: int) -> void:
	if line.bolts.has(part.id):
		line.bolts[part.id][i] = 0.0
	part.update_bolt(i, 0.0)

# The button is held and nothing moves, one scan at a time as the game does it.
func _hold(part: ScrapComponent, i: int, until: float) -> bool:
	var seconds := Connections.seconds(tool.active_tool, state.purchased)
	tool.trigger = true
	for n in (STEPS + 1 if until == 1.0 else STEPS - 1):
		if line.progress(part.id, i) >= 1.0:
			break
		tool.scan(seconds / STEPS)
		await physics_frame
	tool.stop()
	return line.progress(part.id, i) >= (1.0 if until == 1.0 else (STEPS - 1.01) / STEPS)

func _look_away(part: ScrapComponent, i: int, spot: Vector3) -> void:
	tool.trigger = true
	tool.scan(Connections.seconds(tool.active_tool, state.purchased) * 0.3)
	await physics_frame
	var started := line.progress(part.id, i)
	player.rotation.y += PI
	for n in 5:
		tool.scan(0.5)
		await physics_frame
	looked_away = started > 0.0 and started < 1.0 and line.progress(part.id, i) == started
	tool.stop()
	_screw_back(part, i)
	player.global_position = spot
	await physics_frame
