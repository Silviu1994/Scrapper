extends "res://tests/play_fixture.gd"

# The line that points to the ladder: in the demo job it names the fridge's motherboard once the top
# panel is off, from the floor on every side, and never where its screws can be turned from there.
# A building and a vehicle on a lift give no line. Also prints every other library part whose fasteners
# face up above the eyes. Only the test's own files are used.
const LadderHint := preload("res://scripts/ui/ladder_hint.gd")
const Stage := preload("res://tests/testing_stage.gd")
const Pieces := preload("res://tests/testing_pieces.gd")
const FRIDGE := "place_1"
const SIDES := 16

var sol := folder + "/sol.json"
var hint := LadderHint.new()
var new_games := true # Off for the yard of the list.

func _initialize() -> void:
	spare_tools = []
	node_added.connect(func(node: Node):
		if new_games and node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.new_game = true
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	await _demo_job()
	await _list()
	finish()

func _demo_job() -> void:
	PlayerName.forget()
	await restore(true)
	current_scene = game
	game._signed("Ana")
	var top := FRIDGE + "/top"
	var board := FRIDGE + "/board"
	var middle: Vector3 = parts[FRIDGE + "/shell"].data.origin

	check(_round(middle, board).named == 0, "With the top panel on there is no line, from any side")
	_take(top)
	var found := _round(middle, board)
	check(found.sides == SIDES and found.named == found.seen and found.seen >= SIDES,
			"Top off: every part of the fridge seen from the floor names the board, on every side: %s" % found)
	check(found.turnable == 0, "From the floor no screw of the board can be aimed at")

	var front: Vector3 = middle + (line.catalog[FRIDGE + "/door"].object_basis as Basis).z * 1.5
	front.y = middle.y
	_stand(front, parts[FRIDGE + "/freezer"])
	check(_find(FRIDGE + "/freezer") == parts[board], "The freezer door names the board")
	# As the line marks a part that a load rests on.
	line.catalog[board].occupied = true
	check(_find(FRIDGE + "/door") == null, "With a load on the board there is no line")
	line.catalog[board].erase("occupied")
	# A jump, crouching and standing on something.
	var floor_y := player.global_position.y
	player.global_position.y = floor_y + 0.9
	player.velocity.y = 3.0
	await physics_frame
	check(_find(FRIDGE + "/door") == parts[board], "A jump does not take the line away")
	player.velocity.y = 0.0
	check(_find(FRIDGE + "/door") == null, "Standing higher than the screws there is no line")
	player.global_position.y = floor_y
	player.eyes.position.y -= 0.5
	check(_find(FRIDGE + "/door") == parts[board], "Crouching changes nothing")
	player.eyes.position.y += 0.5

	var ladder: Ladder = game.town.ladder
	check(ladder_sight(board, 0) and ladder.in_use(), "From the ladder a screw of the board is aimed at")
	check(tool.bolt_index == 0 and _find(board) == null, "On the ladder there is no line")
	put_ladder_back()
	for i in parts[board].bolts.size():
		check(game.town.turn(parts[board], i, 10), "Undo the board's screw %d" % i)
		if i == 0:
			check(_find(FRIDGE + "/door") == parts[board], "One screw still in: the line stays")
	check(_find(FRIDGE + "/door") == null, "Screws out: no line")
	check(game.town.pick_up(parts[board]), "Take the board")
	hint.forget()
	check(_find(FRIDGE + "/door") == null, "The board off and in the hands: no line")
	check(game.town.drop_at(middle + Vector3(3, 0.3, 0)), "Set it down")
	hint.forget()
	check(_find(FRIDGE + "/door") == null, "The board off: no line")

func _find(id: String) -> ScrapComponent:
	return hint.find(game.town, parts[id])

func _take(id: String) -> void:
	for i in parts[id].bolts.size():
		check(game.town.turn(parts[id], i, 10), "Undo %s %d" % [id, i])
	check(game.town.pick_up(parts[id]), "Take " + id)
	check(game.town.drop_at(parts[id].data.origin + Vector3(3, 0.3, 1.5)), "Set it down")
	hint.forget()

func _stand(at: Vector3, part: ScrapComponent) -> void:
	player.global_position = at + Vector3.UP * 0.02
	look(part.global_position)

# Once round the fridge on the floor, looking at it at three heights.
func _round(middle: Vector3, board: String) -> Dictionary:
	var found := {"sides": 0, "seen": 0, "named": 0, "turnable": 0, "parts": {}}
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	for step in SIDES:
		var spot := middle + Vector3.FORWARD.rotated(Vector3.UP, step * TAU / SIDES) * 1.5
		spot.y = game.plot.Platform.height_at(game.plot, spot) + 0.02
		query.transform.origin = spot + player.collider.position
		if not space.intersect_shape(query, 1).is_empty():
			print("No room to stand at side ", step)
			found.sides += 1
			continue
		player.global_position = spot
		var here := 0
		for height: float in [0.4, 1.1, 1.7]:
			look(middle + Vector3.UP * height)
			var part := tool.target as ScrapComponent
			if not part or part.data.object_id != line.catalog[board].object_id:
				continue
			here += 1
			found.seen += 1
			found.parts[part.data.key] = true
			if hint.find(game.town, part) == parts[board]:
				found.named += 1
		found.sides += 1 if here else 0
		for i in parts[board].bolts.size():
			look(parts[board].bolts[i].global_position)
			if tool.target == parts[board] and tool.bolt_index >= 0:
				found.turnable += 1
	return found

# Every part of the libraries that has all its fasteners facing up above the eyes of someone standing.
func _list() -> void:
	new_games = false
	spare_tools = GameState.sold_tools()
	var listed := {}
	var near := {}
	var left_out := {} # By thing: parts that would be named, did it stand free.
	var named := {}
	var wanted := ["Sol hatchback", "Bay 01", "Truck hall", "Mining truck"]
	for names: Array in [["manual", "car"], ["vehicle_lift"], ["house:family_house"], ["hall:tall_hall", "mining_truck"]]:
		var stage := Stage.new()
		for name: String in names:
			var problem := ""
			if name == "manual":
				problem = ", ".join(stage.set_out_manual())
			else:
				var piece := Pieces.piece(name)
				if name.begins_with("house:"):
					piece.bare = true
				problem = stage.add(piece)
			check(problem.is_empty(), "Set out %s %s" % [name, problem])
		stage.layout.save(slot)
		await restore()
		stage.finish(game)
		await physics_frame
		await physics_frame
		for raised: bool in [false, true]:
			var lifts := stage.pieces.filter(func(entry: Dictionary) -> bool: return entry.has("lift"))
			if raised and lifts.is_empty():
				continue
			for entry: Dictionary in lifts:
				entry.lift.snap(raised)
			await physics_frame
			await physics_frame
			for id: String in line.catalog:
				var part: ScrapComponent = parts.get(id)
				if not part or part.bolts.is_empty():
					continue
				var height: float = LadderHint._height(line, part)
				if height == -INF:
					continue
				height -= game.plot.Platform.height_at(game.plot, part.global_position)
				if not LadderHint.applies(part):
					if height > player.standing_eyes() and (raised or part.data.has("footprint")):
						var thing: String = part.data.object_title
						left_out[thing] = left_out.get(thing, 0) + 1
						if _named(part):
							named[thing] = true
					continue
				var label := "%s / %s%s" % [part.data.object_title, part.data.title,
						"  (%s, lift %s)" % [names[0], "up" if raised else "down"] if not lifts.is_empty() else ""]
				var into: Dictionary = listed if height > player.standing_eyes() else near
				if height > 1.2:
					var was: Vector2 = into.get(label, Vector2(height, height))
					into[label] = Vector2(minf(was.x, height), maxf(was.y, height))
	for thing: String in wanted:
		check(left_out.get(thing, 0) > 0, "%s had parts to leave out: %d" % [thing, left_out.get(thing, 0)])
	check(named.is_empty(), "No line on a building or a vehicle on a lift: %s" % [named.keys()])
	print("LINE can appear (screws face up above %.2f m):" % player.standing_eyes())
	for label: String in listed:
		print("  LINE ", label, "  %.2f to %.2f m" % [listed[label].x, listed[label].y])
	print("Below the eyes, from 1.2 m, no line:")
	for label: String in near:
		print("  NEAR ", label, "  %.2f to %.2f m" % [near[label].x, near[label].y])
	check(listed.keys().any(func(label: String) -> bool: return "Motherboard" in label),
			"The fridge's motherboard is on the list")

# What the card of this part would say to someone on the floor under it, with nothing left in the way
# of any part of its thing.
func _named(part: ScrapComponent) -> bool:
	var needed := {}
	for id: String in line.catalog:
		if line.catalog[id].object_id == part.data.object_id:
			needed[id] = line.catalog[id].requires
			line.catalog[id].requires = [] as Array[String]
	player.global_position = Vector3(part.global_position.x,
			game.plot.Platform.height_at(game.plot, part.global_position) + 0.02, part.global_position.z)
	hint.forget()
	var found := hint.find(game.town, part) != null
	for id: String in needed:
		line.catalog[id].requires = needed[id]
	return found
