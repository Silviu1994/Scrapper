extends "res://tests/play_fixture.gd"

# The workshop ladder in the Family house: carried, leaned, stood up, climbed and worked from.
var at: Transform3D
var ladder: Ladder
var said: Array[String] = []

func run() -> void:
	var layout := PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(4, 7), "turn": 2, "size": layout.recipes.family_house.size})
	layout.floor_devices.clear() # Bare rooms, so there is floor to stand the ladder on.
	layout.save(slot)
	await restore()
	at = game.plot.pose(0)
	ladder = game.town.ladder
	tool.notice.connect(func(text: String) -> void: said.append(text))
	game.town.notice.connect(func(text: String) -> void: said.append(text))
	await _take_and_place()
	await _high_work()
	await _bad_spots()
	await _big_load()
	await _roof()
	await _wall_gone()
	await _fetch()
	await _whole_bay()
	await _bare_frame()
	finish()

# A clear patch of yard to put loads out of the way.
func far() -> Vector3:
	return Vector3(-30 + line.dropped.size() % 6 * 1.6, 0.3, -78 + line.dropped.size() / 6 * 1.6)

func yard(x: float, z: float) -> Vector3:
	var point := at * Vector3(x, 0, z)
	point.y = game.plot.Platform.height_at(game.plot, point) + 0.01
	return point

# On the ground before the hooks, out from the workshop's side.
func before_hooks() -> Vector3:
	return Vector3(ladder.home.origin.x, 0.01, ladder.home.origin.z + 1.3)

func _take_and_place() -> void:
	check(ladder.at_home(), "The ladder starts on its hooks")
	var hooks := ladder.home.origin
	check(not PlotLayout.new().floor_problem({"key": "microwave", "x": roundi(hooks.x * 10), "z": roundi(hooks.z * 10), "turn": 0}).is_empty(),
		"Nothing can be placed over them")
	var stand: Node3D = game.town.crawler.get_node("LadderStand")
	var table: Node3D = game.town.worktable
	check(ladder.get_parent() == stand and hooks.y > 1.0, "It hangs on the workshop, clear of the ground")
	var was := [ladder.global_position, table.global_position]
	game.town.crawler.position.x += 1.0
	check(ladder.global_position.is_equal_approx(was[0] + Vector3.RIGHT)
		and table.global_position.is_equal_approx(was[1] + Vector3.RIGHT)
		and ladder.home.origin.is_equal_approx(ladder.global_position), "The ladder and the worktable go where the workshop goes")
	game.town.crawler.position.x -= 1.0
	player.global_position = before_hooks()
	look(ladder.home.origin + Vector3.UP * 1.2)
	check(tool.target == ladder, "Aim at the ladder: %s" % [tool.target])
	press_e()
	check(ladder.carried and line.held_gear == "ladder" and line.hands_full(), "E takes it")
	check(not game.town.use_machine("Recycler") and not game.town.use_machine("Compactor"), "No machine takes it")
	# The back wall, open ground behind the house.
	player.global_position = yard(-5.0, -9.0)
	look(at * Vector3(-5.0, 0.6, -6.0))
	check(ladder.spot.form == Ladder.Form.LEAN and ladder.spot.problem.is_empty(), "Beside an outer wall it would lean")
	press_e()
	check(ladder.form == Ladder.Form.LEAN and line.held_gear.is_empty(), "E leans it: %s" % [said])
	check(ladder.get_parent() == game.town and game.find_children("Ladder", "", true, false).size() == 1,
		"Away from its hooks it no longer belongs to the workshop, and there is one of it")
	await physics_frame
	await physics_frame
	check(ladder.form == Ladder.Form.LEAN, "It stays against the wall")
	check(mount_ladder() and ladder.climb == 0.0, "Walking into the foot gets on")
	for i in 30:
		player.step(Vector3.FORWARD, 4.0, STEP)
	check(ladder.climb > 0.6 and player.global_position.y > ladder.global_position.y + 0.6, "W climbs: %.2f" % ladder.climb)
	for i in 200:
		player.step(Vector3.BACK, 4.0, STEP)
		if not ladder.in_use():
			break
	check(not ladder.in_use() and absf(player.global_position.y - ladder.global_position.y) < 0.05, "S climbs down and steps off")

# The highest or lowest screw of a part.
func _screw(id: String, highest := true) -> int:
	var best := 0
	for i in parts[id].bolts.size():
		if (parts[id].bolts[i].global_position.y > parts[id].bolts[best].global_position.y) == highest:
			best = i
	return best

# Stand on the ground before a screw and aim at it.
func _from_ground(id: String, bolt: int) -> bool:
	var point: Vector3 = parts[id].bolts[bolt].global_position
	var out: Vector3 = parts[id].bolts[bolt].global_basis.z.slide(Vector3.UP).normalized()
	for away: float in [1.2, 1.6, 2.2]:
		var pos := point + out * away
		pos.y = game.plot.Platform.height_at(game.plot, pos) + 0.01
		player.global_position = pos
		look(point)
		if tool.target == parts[id] and tool.bolt_index == bolt:
			return true
	return false

# Whatever the tool reaches can be undone, however high it is or far along from the ladder.
func _high_work() -> void:
	var id := "plot_000_siding_rear_0"
	var top := _screw(id)
	ladder.go_home()
	var head: Node3D = parts[id].bolts[top]
	var far_off := head.global_position + head.global_basis.z.slide(Vector3.UP).normalized() * (tool.reach + 0.4)
	far_off.y = game.plot.Platform.height_at(game.plot, far_off) + 0.01
	player.global_position = far_off
	look(head.global_position)
	turn_bolt(3.0)
	await process_frame
	check(tool.bolt_index < 0 and line.progress(id, top) == 0.0, "Farther than the tool reaches, it can't be worked")
	check(_from_ground(id, top) and tool._lit != null and head.global_position.y - player.global_position.y > 2.2,
		"A top screw glows from the ground: %.2f up" % (head.global_position.y - player.global_position.y))
	turn_bolt(3.0)
	check(line.progress(id, top) == 1.0 and not ladder.in_use(), "And comes out with no ladder")
	# The ladder stands well to the side of the next screw: further than one stride from the rung.
	var other := "plot_000_siding_rear_3"
	var next := _screw(other)
	var point: Vector3 = parts[other].bolts[next].global_position
	var out: Vector3 = parts[other].bolts[next].global_basis.z.slide(Vector3.UP).normalized()
	var reached := false
	for aside: float in [2.0, -2.0, 1.8, -1.8]:
		var beside := point + out.cross(Vector3.UP) * aside
		var foot := beside + out * 1.8
		foot.y = game.plot.Platform.height_at(game.plot, foot) + 0.01
		reached = place_ladder(foot, Vector3(beside.x, foot.y + 0.6, beside.z)) and mount_ladder() and climb_to(other, next)
		if reached:
			break
	var along := absf((point - player.global_position).dot(ladder.global_basis.x))
	check(reached and along > 1.55, "From the ladder a screw far along the wall is aimed at: %.2f" % along)
	turn_bolt(3.0)
	check(line.progress(other, next) == 1.0 and ladder.in_use(), "And it comes out")
	var from := player.global_position
	check(not ladder.take() and ladder.in_use(), "It can't be taken while someone stands on it")
	press_e()
	check(player.global_position == from, "E on a rung works as on the ground")
	ladder.dismount()

func _bad_spots() -> void:
	said.clear()
	check(ladder.take(), "Pick it up again")
	player.global_position = yard(-5.0, -9.0)
	look(at * Vector3(-5.0, 0.6, -6.0))
	ladder.rotate_quarter()
	tool.turn_over()
	check(said.has("It leans square to the wall") and said.has("This one stays upright"), "R and T answer: %s" % [said])
	var table: Worktable = game.town.worktable
	table.stand(false, Transform3D(Basis.IDENTITY, Vector3(-12, 0, -70)))
	await physics_frame
	player.global_position = table.to_global(Vector3(0, 0.01, 1.3))
	look(table.to_global(Vector3(0, 0.6, 0)))
	said.clear()
	check(not tool.drop() and line.held_gear == "ladder" and ladder.spot.problem == "Set it on the ground or on a floor",
		"Not on the worktable: %s" % [said])
	check(said.size() == 1, "A bad spot says why: %s" % [said])
	# Indoors, in the living room.
	player.global_position = at * Vector3(-1.0, 0.01, 1.0)
	look(at * Vector3(-1.0, 0.0, 3.0))
	check(ladder.spot.form == Ladder.Form.STEP and ladder.spot.problem.is_empty(), "Indoors it stands by itself: %s" % [ladder.spot])
	var before: float = ladder.spot.pose.basis.z.x
	tool.rotate_device()
	check(not is_equal_approx(ladder.spot.pose.basis.z.x, before), "R turns the step ladder")
	for i in 3:
		tool.rotate_device()
	check(tool.drop() and ladder.form == Ladder.Form.STEP, "Set down as a step ladder")
	await physics_frame
	check(mount_ladder(), "Get on the step ladder")
	for i in 120:
		player.step(Vector3.FORWARD, 4.0, STEP)
	check(ladder.climb > 0.9 and ladder.climb <= Ladder.STEP_CLIMB + 0.001, "Up to the top step: %.2f" % ladder.climb)
	for i in 120:
		player.step(Vector3.BACK, 4.0, STEP)
		if not ladder.in_use():
			break
	check(not ladder.in_use() and absf(player.global_position.y - at.origin.y) < 0.05, "And back down")

func _big_load() -> void:
	ladder.dismount() if ladder.in_use() else null
	var id := "plot_000_siding_rear_0"
	for i in parts[id].bolts.size():
		game.town.turn(parts[id], i, 10)
	check(game.town.pick_up(parts[id]) and ladder.big_load(), "A siding panel is a big load")
	said.clear()
	check(not mount_ladder() and said.has("Set the big load down before climbing"), "No climbing with it: %s" % [said])
	check(game.town.drop_at(far()), "Put it down")
	check(mount_ladder(), "Then climb")
	for i in 30:
		player.step(Vector3.FORWARD, 4.0, STEP)
	# A sheet cannot be taken on a rung, so nobody is stuck up there with it.
	id = "plot_000_siding_rear_3"
	for i in parts[id].bolts.size():
		game.town.turn(parts[id], i, 10)
	said.clear()
	check(not game.town.pick_up(parts[id]) and not line.hands_full() and said.has(ScrapTown.TOO_BIG),
		"A big load is not taken on a ladder: %s" % [said])
	ladder.dismount()

func _away(id: String) -> void:
	for i in parts[id].bolts.size():
		game.town.turn(parts[id], i, 10)
	check(game.town.pick_up(parts[id]) and game.town.drop_at(far()),
		"Take down " + line.catalog[id].title)

func _roof() -> void:
	# The sheets of the back, from the cap down, so the steel roof is open there.
	for i in 2:
		_away("plot_000_gable_ridge_%d" % i)
		for row in [2, 1, 0]:
			_away("plot_000_gable_sheet_rear_%d_%d" % [i, row])
	await physics_frame
	await physics_frame
	check(place_ladder(yard(-5.0, -9.0), at * Vector3(-5.0, 0.6, -6.0)) and ladder.form == Ladder.Form.LEAN,
		"Lean it on the open eave")
	await physics_frame
	check(mount_ladder(), "Get on")
	for i in 400:
		player.step(Vector3.FORWARD, 4.0, STEP)
		if not ladder.in_use():
			break
	var height := player.global_position.y - at.origin.y
	check(not ladder.in_use() and height > 2.9, "Step off at the top onto the roof: %.2f" % height)
	player.set_physics_process(false)
	for i in 30:
		await physics_frame
		player.step(Vector3.ZERO, 4.0, STEP)
	check(player.global_position.y - at.origin.y > 3.0, "Standing on it: %.2f" % (player.global_position.y - at.origin.y))
	player.rotation.y = ladder.global_rotation.y + PI
	var toward := ladder.to_global(Vector3(0, ladder.rise, -ladder.run)) - player.global_position
	player.rotation.y = atan2(-toward.x, -toward.z)
	for i in 200:
		await physics_frame
		player.step(Vector3.FORWARD, 2.0, STEP)
		if ladder.in_use():
			break
	check(ladder.in_use() and ladder.climb > ladder.rise - 0.5, "Walking to its top gets back on: %.2f" % ladder.climb)
	for i in 400:
		player.step(Vector3.BACK, 4.0, STEP)
		if not ladder.in_use():
			break
	check(not ladder.in_use() and absf(player.global_position.y - ladder.global_position.y) < 0.05, "Down to the yard")
	await _stranded()

# Left on the roof with the ladder gone, the edge is still a way down. Falling hurts nobody.
func _stranded() -> void:
	check(mount_ladder(), "Up once more")
	for i in 400:
		player.step(Vector3.FORWARD, 4.0, STEP)
		if not ladder.in_use():
			break
	check(ladder.take() and ladder.carried, "From the roof the ladder can be taken away")
	ladder.go_home()
	var goal := at * Vector3(-5.0, 0, -10.0)
	for i in 500:
		var delta := goal - player.global_position
		player.rotation.y = atan2(-delta.x, -delta.z)
		await physics_frame
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
		if player.global_position.y < 0.1 and player.is_on_floor():
			break
	check(player.global_position.y < 0.1 and player.is_on_floor(), "Walk off the edge and be down: %s" % player.global_position)

func _wall_gone() -> void:
	# Against the eave, then the steel plate it rests on goes.
	check(place_ladder(yard(-5.0, -9.0), at * Vector3(-5.0, 0.6, -6.0)) and ladder.form == Ladder.Form.LEAN, "Lean it again")
	await physics_frame
	check(mount_ladder(), "On it")
	var removed := []
	for attempt in 24:
		var from := ladder.to_global(Vector3((attempt % 3 - 1) * Ladder.Art.HALF, ladder.rise, -ladder.run))
		var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				from + ladder.global_basis.z * 0.2, from - ladder.global_basis.z * 0.25, 2, [ladder.get_rid(), player.get_rid()]))
		if hit:
			var part: ScrapComponent = hit.collider
			removed.append(part.id)
			part.collision_layer = 0
			await physics_frame
	for i in 30:
		await physics_frame
	check(not removed.is_empty() and ladder.form in [Ladder.Form.STEP, Ladder.Form.LYING], "What it rested on is gone: %s, now %d" % [removed, ladder.form])
	check(not ladder.in_use() and player.global_position.y < 0.1, "The player is set down, not dropped")
	check(absf(ladder.global_position.y) < 0.05, "The ladder is on the ground")
	for id: String in removed:
		parts[id].collision_layer = 2
	player.global_position = ladder.global_position + ladder.global_basis.z * 1.3 + Vector3.UP * 0.01
	look(ladder.to_global(Vector3(Ladder.Art.HALF, 0.55, 0.33) if ladder.form == Ladder.Form.STEP else Vector3(Ladder.Art.HALF, 0.04, -0.5)))
	check(tool.target == ladder, "It can be picked up again: %s" % [tool.target])
	press_e()
	check(ladder.carried, "Picked up")
	ladder.go_home()

func _fetch() -> void:
	check(place_ladder(Vector3(-12, 0.01, -70), Vector3(-12, 0, -68)) and ladder.form == Ladder.Form.STEP,
		"Left out in the yard it stands by itself")
	var hooks: Node3D = game.town.crawler.get_node("LadderStand")
	var sign := hooks.to_global(Vector3(0.2, Ladder.Art.FOLDED + 0.22, 0.03))
	player.global_position = before_hooks()
	look(sign)
	check(tool.target == hooks, "Aim at the hooks: %s" % [tool.target])
	press_e()
	check(ladder.at_home(), "E at the hooks brings it back")
	await physics_frame
	look(ladder.home.origin + Vector3.UP * 1.0)
	press_e()
	check(ladder.carried, "Take it")
	look(sign)
	press_e()
	check(ladder.at_home() and line.held_gear.is_empty() and ladder.get_parent() == hooks, "And hang it back")

# Everything of one rear bay and one inner room wall, each screw by hand and aim.
func _whole_bay() -> void:
	var ids := parts.keys().filter(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		if line.detached(id):
			return false
		var local: Vector3 = at.affine_inverse() * spec.center
		return ((spec.kind in ["siding", "lining", "insulation", "wall"] and local.z < -5.5 and local.x > 3.0)
				or (spec.title == "Inner wall" and local.x > 2.5 and local.x < 3.5 and local.z < 0.0)))
	var missed := []
	# The cupboards in that corner leave no room for a head, so they come down first.
	var hung := parts.keys().filter(func(part: String) -> bool:
		return "_hung_" in part and (at.affine_inverse() * line.catalog[part].center).x > 3.0)
	for id: String in hung:
		await _strip_by_hand(id, missed)
	for id: String in ids:
		await _strip_by_hand(id, missed)
	var left := ids.filter(func(id: String) -> bool: return not line.detached(id))
	check(ids.size() > 6 and left.is_empty() and missed.is_empty(), "A whole outer bay and a room wall come apart: left %s missed %s" % [left, missed])

func _strip_by_hand(id: String, missed: Array) -> void:
	if line.detached(id) and not id in line.ready:
		return
	for required: String in line.catalog[id].requires:
		if not line.detached(required) or required in line.ready:
			await _strip_by_hand(required, missed)
	var part: ScrapComponent = parts[id]
	for bolt in part.bolts.size():
		if line.progress(id, bolt) == 1.0:
			continue
		if not _from_ground(id, bolt) and not ladder_sight(id, bolt):
			missed.append([id, bolt])
			continue
		turn_bolt(10.0)
		await physics_frame
	if ladder.in_use():
		ladder.dismount()
	if game.town.pick_up(part):
		game.town.drop_at(far())
	await physics_frame

# A plain steel frame with a roof and no stairs comes apart too.
func _bare_frame() -> void:
	var layout := PlotLayout.new()
	var fittings := {}
	for x in 3:
		for row in 2:
			fittings["roof:%d:%d" % [x, row]] = "plate"
	layout.items.append({"key": "frame", "cell": Vector2i(8, 7), "turn": 0, "size": Vector2i.ONE, "fittings": fittings})
	layout.save(slot)
	await restore()
	at = game.plot.pose(0)
	ladder = game.town.ladder
	var plates := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "roof")
	var missed := []
	for id: String in plates:
		await _strip_by_hand(id, missed)
	check(plates.size() == 6 and missed.is_empty() and plates.all(func(id: String) -> bool: return line.detached(id)),
		"Every plate comes off, by ladder and from the roof: missed %s" % [missed])
	var rest := parts.keys().filter(func(id: String) -> bool: return not line.detached(id))
	for id: String in rest:
		await _strip_by_hand(id, missed)
	var left := parts.keys().filter(func(id: String) -> bool: return not line.detached(id))
	check(left.is_empty() and missed.is_empty(), "Then the steel frame: left %s missed %s" % [left, missed])
