extends "res://tests/play_fixture.gd"

# The tall hall of the truck garage: stripped to its frame with the ladder and the two hand tools,
# every sheet and every bolt by the game's own reach.
const HALL := preload("res://data/halls/tall_hall.tres")
const Lift := preload("res://scripts/vehicles/vehicle_lift.gd")
const CELL := Vector2i(1, 2)
const TURN := 3
const RUSTED_PART_NODES := 4 # Its steel, its bands and its rust, each one batch.
const TRUCK := Vector3(3.0, 3.85, 7.0) # The mining truck on the raised lift, to the top.
var pose: Transform3D
var sheets: Array = []
var frame: Array = []

func run() -> void:
	spare_tools = [] # The screwdriver and the wrench only.
	await restore()
	HALL.stand(game, CELL, TURN)
	pose = game.plot.pose(game.plot.items.size() - 1)
	await physics_frame
	await physics_frame
	for id: String in parts:
		if line.catalog[id].get("stays", false):
			frame.append(id)
		else:
			sheets.append(id)
	_counts()
	_frame_stays()
	_finish()
	_door_posts()
	_sizes()
	await _lift_room()
	_door()
	_climb_to_roof("With the hall whole")
	put_ladder_back()
	_half_undone()
	_climb_to_roof("With every upper bolt half undone")
	put_ladder_back()
	await _strip()
	await _real_lift()
	finish()

func _of(kind: String, prefix: String) -> Array:
	return sheets.filter(func(id: String) -> bool:
		return line.catalog[id].kind == kind and String(line.catalog[id].key).begins_with(prefix))

func _counts() -> void:
	var lower := _of("wall", "sheet_")
	var windows := _of("wall", "window_")
	var doors := _of("door", "door_")
	var strips := _of("wall", "strip_")
	var roof := _of("roof", "roof_")
	check(lower.size() == 20 and windows.size() == 4 and doors.size() == 2 and strips.size() == 24
			and roof.size() == 24 and sheets.size() == 74, "74 loads: %d sheets, %d windows, %d leaves, %d strips, %d roof"
			% [lower.size(), windows.size(), doors.size(), strips.size(), roof.size()])
	var scrap := 0
	var bolts := 0
	for id: String in sheets:
		scrap += ScrapLine.scrap_for(line.catalog[id])
		bolts += line.catalog[id].bolts
	check(scrap == 3520 and bolts == 292, "They bring %d scrap on %d bolts" % [scrap, bolts])
	var posts := frame.filter(func(id: String) -> bool: return String(line.catalog[id].key).begins_with("post_"))
	var top := 0.0
	for id: String in posts:
		top = maxf(top, parts[id].global_position.y + line.catalog[id].size.y * 0.5)
	check(posts.size() == 9 and is_equal_approx(top, 4.2), "Nine posts, one in the middle, stand 4.2 m high")
	var under := 9.0
	for id: String in frame:
		var rail: Dictionary = line.catalog[id]
		if rail.kind == "rail" and parts[id].global_position.y > 3.5:
			under = minf(under, parts[id].global_position.y - rail.size.z * 0.5)
	check(under > 4.099, "4.1 m stay free under the beams of the roof: %.3f" % under)

# The hall's frame brings its own finish; another blueprint's frame keeps steel_art's colours.
func _finish() -> void:
	var own := frame.all(func(id: String) -> bool: return line.catalog[id].get("finish", {}) == HALL.frame_finish)
	var other := BuildingBlueprint.new().expand()
	check(own and not HALL.frame_finish.is_empty()
			and other.parts.all(func(part: Dictionary) -> bool: return not part.has("finish")),
			"The hall's frame has its own finish and another steel frame keeps today's")
	# Hundreds of rust discs on a part must stay one batch, not a node each.
	var most := 0
	for id: String in frame:
		most = maxi(most, parts[id].find_children("*", "MeshInstance3D", true, false).size()
				+ parts[id].find_children("*", "MultiMeshInstance3D", true, false).size())
	check(most <= RUSTED_PART_NODES, "A rusted frame part draws as %d mesh nodes at most" % most)
	# Only a disc's outer face is seen: nothing closed, or each part costs thousands of triangles.
	var discs: Array = parts[frame[0]].find_children("*", "MultiMeshInstance3D", true, false).filter(
			func(node: MultiMeshInstance3D) -> bool: return node.multimesh.mesh is ArrayMesh)
	check(discs.size() == 1 and discs[0].multimesh.mesh.get_faces().size() == 5 * 3,
			"Each rust disc is one flat face of five triangles")

# Each leaf of the wide door hangs on a post that stays, clear of the 4 m doorway.
func _door_posts() -> void:
	var posts := frame.filter(func(id: String) -> bool: return String(line.catalog[id].key).begins_with("doorpost_"))
	var held := posts.size() == 2
	for id: String in _of("door", "door_"):
		var leaf: Dictionary = line.catalog[id]
		var half: float = leaf.size.x * 0.5
		var edge: Vector3 = parts[id].to_global(Vector3(signf(leaf.points[0].x) * half, 0, 0))
		var near := posts.filter(func(post: String) -> bool:
			var local: Vector3 = parts[post].to_local(edge)
			return absf(local.x) < line.catalog[post].size.x * 0.5 + 0.01)
		held = held and near.size() == 1
	check(held, "A door post stands at the hinges of each leaf")

# A strip's bolts follow its height, and a hall that the sheets don't fit is refused.
func _sizes() -> void:
	var tall: HallPlan = HALL.duplicate()
	tall.height = 5.0
	var strips: Array = tall.expand().parts.filter(func(part: Dictionary) -> bool: return String(part.key).begins_with("strip_"))
	var fit := not strips.is_empty()
	for part: Dictionary in strips:
		for point: Vector2 in part.points:
			fit = fit and is_equal_approx(absf(point.y), part.size.y * 0.5 - 0.09)
	check(fit and tall.validation_error().is_empty(), "In a 5 m hall the strips' bolts sit at their head and foot")
	tall.girt = 3.5
	var raised := tall.validation_error()
	tall.girt = 3.0
	tall.height = 3.3
	check(not raised.is_empty() and not tall.validation_error().is_empty(), "A raised girt or a hall too low is refused")

# From ladders set all along every wall, the corners included.
func _climb_everywhere(label: String) -> void:
	var stuck: Array[String] = []
	for edge: Array in [["front", Vector3(0, 0, 6), Vector3(0, 0, 1)], ["rear", Vector3(0, 0, -6), Vector3(0, 0, -1)],
			["left", Vector3(-6, 0, 0), Vector3(-1, 0, 0)], ["right", Vector3(6, 0, 0), Vector3(1, 0, 0)]]:
		var side := Vector3(edge[2].z, 0, edge[2].x).abs()
		for along: float in [-5.5, -4.5, -3.0, -1.5, 1.5, 3.0, 4.5, 5.5]:
			var base: Vector3 = edge[1] + side * along
			put_ladder_back()
			# Let the physics see the player at the new spot, not where they last stood.
			player.global_position = pose * (base + edge[2] * 2.0)
			await physics_frame
			var up: bool = place_ladder(pose * (base + edge[2] * 2.0), pose * (base + edge[2] * 0.2 + Vector3.UP)) and mount_ladder()
			if up:
				var ladder: Ladder = game.town.ladder
				for i in 100:
					ladder.climb_move(Vector3.FORWARD, STEP * 4)
					if not ladder.in_use():
						break
				up = not ladder.in_use() and player.global_position.y > 4.1
			if not up:
				stuck.append("%s %.1f" % [edge[0], along])
	put_ladder_back()
	check(stuck.is_empty(), "%s: a ladder anywhere along a wall leads onto the roof %s" % [label, stuck])

func _frame_stays() -> void:
	var loose: Array = frame.filter(func(id: String) -> bool:
		var part: ScrapComponent = parts[id]
		return (part.bolts.size() > 0 or line.blocker(id) != "The frame stays" or game.town.pick_up(part)
				or game.town.pick_up_device(part) or game.town.turn(part, 0, 10, "plasma")))
	check(loose.is_empty() and line.held.is_empty(), "The frame has nothing to undo, cut or carry: %s" % [loose])

# The lift itself, posts and column and all, with the truck in the half behind the door. It stands a
# little along the hall, clear of the middle post, with its column towards the middle.
func _real_lift() -> void:
	await restore()
	HALL.stand(game, CELL, TURN)
	var stood: Transform3D = game.plot.pose(game.plot.items.size() - 1)
	await physics_frame
	var lift := Lift.stand(game.town, "mining_truck", "hall_truck", stood * Vector3(3.0, 0, 1.2),
			stood.basis.get_euler().y + PI)
	player.global_position = stood * Vector3(-3.0, 0.05, 0)
	await physics_frame
	await physics_frame
	var refused := lift.press()
	for i in 500:
		await physics_frame
		if not lift.moving() or lift.waiting:
			break
	check(refused.is_empty() and lift.progress == 1.0,
			"The lift raises the mining truck inside the hall: '%s' '%s' at %.2f" % [refused, lift.waiting, lift.progress])

func _lift_room() -> void:
	var box := BoxShape3D.new()
	box.size = TRUCK - Vector3(0, 0.1, 0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 7
	query.transform = pose * Transform3D(Basis.IDENTITY, Vector3(3.0, 0.1 + box.size.y * 0.5, 0))
	var space := player.get_world_3d().direct_space_state
	check(space.intersect_shape(query, 4).is_empty(), "The raised truck stands free in the half behind the door")
	box.size = Vector3(TRUCK.x, 0.2, TRUCK.z)
	query.transform = pose * Transform3D(Basis.IDENTITY, Vector3(3.0, 3.85 + 0.11, 0))
	check(space.intersect_shape(query, 4).is_empty(), "There is free room above its top")
	# Once round it on foot: by the post, the wall and both ends.
	var round: Array[Vector3] = [Vector3(0.8, 0, -4.5), Vector3(0.8, 0, 0), Vector3(0.8, 0, 4.5),
			Vector3(3, 0, 4.6), Vector3(5.2, 0, 4.5), Vector3(5.2, 0, 0), Vector3(5.2, 0, -4.5), Vector3(3, 0, -4.6)]
	var walked := true
	player.global_position = pose * round[-1] + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	for point: Vector3 in round:
		var goal := pose * point
		walked = walked and await walk_to(Vector2(goal.x, goal.z))
	check(walked, "The player walks once round it")

func _door() -> void:
	var door: ScrapComponent = parts[_of("door", "door_")[0]]
	player.global_position = pose * Vector3(1.9, 0.02, 4.4)
	look(pose * Vector3(1.9, 1.4, 6.0))
	press_e()
	check(door.door_open, "A leaf of the door opens from inside")
	door.door_moving = false
	door.toggle_door()
	door.door_moving = false
	door.global_transform = Transform3D(door.data.basis, door.data.center)
	door.door_open = false

# Every strip bolt turned nearly out and left there, as when the player lets go too early.
func _half_undone() -> void:
	var turned := true
	for id: String in _of("wall", "strip_"):
		for i in parts[id].bolts.size():
			while turned and line.progress(id, i) < 0.8:
				turned = game.town.turn(parts[id], i, 0.02)
			turned = turned and line.progress(id, i) < 1.0
	check(turned, "Every upper bolt is left half undone")

# Is there something to stand on here, this high?
func _footing(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3, 3, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider is ScrapComponent and hit.normal.y > 0.9

# Aim at a roof bolt while standing on the roof or a beam beside it.
func _roof_bolt(id: String, bolt: int) -> bool:
	var point: Vector3 = parts[id].bolts[bolt].global_position
	for away: float in [0.7, 1.1, 0.45]:
		for i in 8:
			var at := point + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4) * away
			at.y = 4.3
			if not _footing(at):
				continue
			player.global_position = at
			look(point)
			if tool.target == parts[id] and tool.bolt_index == bolt and tool.too_far.is_empty():
				return true
	return false

# From the top of a ladder against a post, onto the roof.
func _climb_to_roof(label: String) -> void:
	var up := false
	for spot: Vector2 in [Vector2(0, 6), Vector2(6, 0), Vector2(-6, 0), Vector2(0, -6)]:
		var out := Vector3(signf(spot.x), 0, signf(spot.y))
		var stand: Vector3 = pose * (Vector3(spot.x, 0, spot.y) + out * 1.8)
		var aim: Vector3 = pose * (Vector3(spot.x, 0, spot.y) + out * 0.2)
		up = false
		if place_ladder(stand, aim + Vector3.UP) and mount_ladder():
			var ladder: Ladder = game.town.ladder
			for i in 100:
				ladder.climb_move(Vector3.FORWARD, STEP * 4)
				if not ladder.in_use():
					break
			up = not ladder.in_use() and player.global_position.y > 4.1
		if not up:
			check(false, "%s: no way up at %s, rise %.2f, feet %.2f" % [label, spot, game.town.ladder.rise,
					player.global_position.y])
			return
		# And back down it again: walking off the roof into its top gets on.
		var down := pose.basis * out
		player.rotation.y = atan2(-down.x, -down.z)
		if not game.town.ladder.try_mount(down):
			check(false, "%s: no way back down at %s" % [label, spot])
			return
		put_ladder_back()
	check(true, label + ": a ladder against the middle post of every wall leads onto the roof and back")

# Where the player can aim at an unbolted sheet and take it.
func _take(id: String) -> bool:
	put_ladder_back()
	var part: ScrapComponent = parts[id]
	var middle := part.global_position
	var out: Vector3 = line.catalog[id].approach
	var stands: Array[Vector3] = []
	if line.catalog[id].kind == "roof":
		for x: float in [0.0, 1.2, -1.2]:
			for z: float in [0.0, 1.2, -1.2]:
				stands.append(Vector3(middle.x + x, 0.02, middle.z + z))
	else:
		for away: float in [1.2, 0.8, 1.8]:
			for aside: float in [0.0, 0.7, -0.7]:
				var at := middle + out * away + out.cross(Vector3.UP) * aside
				stands.append(Vector3(at.x, 0.02, at.z))
	for at: Vector3 in stands:
		player.global_position = at
		var target := middle
		if line.catalog[id].kind != "roof":
			target.y = clampf(1.6, middle.y - line.catalog[id].size.y * 0.4, middle.y + line.catalog[id].size.y * 0.4)
		# Below a window, as the hole itself has nothing to aim at.
		if line.catalog[id].has("opening"):
			target.y = 0.7
		look(target)
		if tool.target == part:
			press_e()
			return line.held == id
	return false

# Every bolt aimed at the way the game allows it, then the sheet taken and put away.
func _remove(id: String) -> bool:
	var part: ScrapComponent = parts[id]
	var roof: bool = line.catalog[id].kind == "roof"
	for i in part.bolts.size():
		var seen: bool = _roof_bolt(id, i) if roof else sight(id, i)
		if not seen or not game.town.turn(part, i, 10):
			check(false, "%s: bolt %d is out of reach" % [line.catalog[id].title, i + 1])
			return false
	if not _take(id):
		check(false, "%s cannot be taken" % line.catalog[id].title)
		return false
	return true

func _put_away(id: String, recycle: bool) -> bool:
	if not recycle:
		var at := pose * Vector3(-10.0 - (line.dropped.size() % 6) * 0.8, 0.4, -7.0 + (line.dropped.size() / 6) * 1.1)
		if not game.town.drop_at(at):
			return false
		parts[id].hide()
		parts[id].collision_layer = 0
		return true
	var before := line.scrap
	game.town.scrapper.snap(true)
	if not use_machine("Recycler"):
		return false
	line.advance(30)
	line.advance(60)
	return line.scrap - before == ScrapLine.scrap_for(line.catalog[id])

# The walls first and the roof last: the worst order for getting up.
func _strip() -> void:
	var walls: Array = _of("wall", "sheet_") + _of("wall", "window_") + _of("door", "door_")
	# The strips first: the ladder then has only the frame to lean on, high up.
	var order: Array = _of("wall", "strip_") + walls
	var kinds := {}
	var strips := _of("wall", "strip_").size()
	for id: String in order:
		if strips == 0:
			await physics_frame
			await physics_frame
			await _climb_everywhere("With the upper sheets off")
		strips -= 1
		var kind: String = String(line.catalog[id].key).get_slice("_", 0)
		if not _remove(id):
			return
		var first := not kinds.has(kind)
		kinds[kind] = true
		if not _put_away(id, first):
			check(false, "%s goes to the Recycler or the ground" % line.catalog[id].title)
			return
	check(true, "Every sheet, leaf and strip comes off with the ladder and hand tools, one of each through the Recycler")
	await physics_frame
	await physics_frame
	_climb_to_roof("With every wall gone")
	await _climb_everywhere("With every wall gone")
	# Far sheets first, so that the player is never cut off from the rest.
	var roof := _of("roof", "roof_")
	roof.sort_custom(func(a: String, b: String) -> bool:
		return parts[a].global_position.x < parts[b].global_position.x)
	var done := 0
	for id: String in roof:
		if not _remove(id):
			return
		if not _put_away(id, done == 0):
			check(false, "%s goes to the Recycler or the ground" % line.catalog[id].title)
			return
		done += 1
		await physics_frame
	check(done == 24, "All 24 roof sheets come off, bolted from above")
	var standing := frame.filter(func(id: String) -> bool:
		return not line.detached(id) and parts[id].is_visible_in_tree())
	check(standing.size() == frame.size() and line.blocker(frame[0]) == "The frame stays", "The frame stands")
	# Whoever stood on the last sheet comes down on the hall floor, inside an open frame.
	player.global_position = pose * Vector3(3.0, 4.4, 1.0)
	player.velocity = Vector3.ZERO
	for i in 120:
		await physics_frame
		player.step(Vector3.ZERO, player.walk_speed, STEP)
	var fallen := player.global_position.y
	var goal := pose * Vector3(3.0, 0, 8.0)
	check(fallen < 0.2 and await walk_to(Vector2(goal.x, goal.z)), "Off the roof the player is on the floor and walks out")
