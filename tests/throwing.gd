extends "res://tests/play_fixture.gd"

# The left click with a loose part: how far it goes, where it comes to lie from the roof and at a wall,
# the Recycler and the Compactor, the cart and the car, a reload mid-flight and a held mouse button.
# With -- --pictures and a window it saves demo_throw_*.png instead of the longer checks.
const Throwing := preload("res://scripts/player/throwing.gd")
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const OPEN := Vector3(12, 0.02, -55)

var cues: Array[String] = []
var said: Array[String] = []
var camera: Camera3D

func run() -> void:
	await _load()
	if "--pictures" in OS.get_cmdline_user_args():
		await _pictures()
	else:
		await _distances()
		await _roof()
		await _clear_roof("front", [0, 1, 2])
		await _clear_roof("rear", [2, 1, 0])
		await _clear_roof("front", [2, 1, 0])
		await _clear_roof("rear", [0, 1, 2])
		await _wall()
		await _rollers()
		await _aimed()
		await _obstacles()
		await _click()
		await _reload()
	DirAccess.remove_absolute(slot)
	finish()

func _load() -> void:
	DirAccess.remove_absolute(slot)
	await restore(true)
	cues.clear()
	said.clear()
	game.town.cue.connect(func(sound: String) -> void: cues.append(sound))
	game.town.notice.connect(func(text: String) -> void: said.append(text))

# Every screw out without the climbing, and into the hands.
func _take(id: String) -> ScrapComponent:
	if not line.dropped.has(id) and id not in line.ready:
		var work := []
		work.resize(line.catalog[id].bolts)
		work.fill(1.0)
		line.bolts[id] = work
		var part: ScrapComponent = parts[id]
		for i in part.bolts.size():
			part.update_bolt(i, 1.0)
		line.ready.append(id)
	check(game.town.pick_up(parts[id]) and line.held == id, "Take %s: %s" % [id, said.slice(-1)])
	return parts[id]

func _sheets(count: int) -> Array[String]:
	var found: Array[String] = []
	for id: String in line.catalog:
		if "gable_sheet" in id and id.ends_with("_0") and found.size() < count:
			found.append(id)
	return found

func _small() -> String:
	for id: String in line.catalog:
		if line.catalog[id].get("map_symbol") == "washer" and line.catalog[id].key == "motor":
			return id
	return ""

func _wooden() -> String:
	for id: String in line.catalog:
		if line.catalog[id].get("key", "") == "porch_post_0":
			return id
	return ""

func _click_button(pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = pressed
	player.handle_control(mouse)

func _aim(yaw: float, pitch: float) -> void:
	player.rotation.y = yaw
	player.eyes.rotation.x = pitch
	player.force_update_transform()
	player.eyes.force_update_transform()

func _click_throw() -> void:
	_click_button(true)
	_click_button(false)

func _settle() -> void:
	for i in 900:
		await physics_frame
		if tool.throwing.flights.is_empty():
			break
	for i in 45:
		await physics_frame

func _stand(point: Vector3) -> void:
	player.global_position = point
	await physics_frame

# Lying level, on something, in nothing, and where the line says.
func _lies(part: ScrapComponent) -> String:
	if not line.dropped.has(part.id) or line.held == part.id:
		return "not set down in the line"
	if not part.visible or part.collision_layer != 2 or part.bundle.get_parent() != part:
		return "not whole"
	if part.global_basis.y.y < 0.999:
		return "not level %s" % part.global_basis.y
	var xyz: Array = line.dropped[part.id]
	if part.global_position.distance_to(Vector3(xyz[0], xyz[1], xyz[2])) > 0.08:
		return "moved from %s to %s" % [xyz, part.global_position]
	if part.linear_velocity.length() > 0.05:
		return "still moving"
	var box := (part.shape.shape as BoxShape3D).size
	var shape := BoxShape3D.new()
	shape.size = box - Vector3.ONE * 0.012
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = part.shape.global_transform
	query.collision_mask = 7
	query.exclude = [part.get_rid()]
	var inside := player.get_world_3d().direct_space_state.intersect_shape(query, 2)
	if not inside.is_empty():
		return "inside %s" % [inside.map(func(one: Dictionary) -> Object: return one.collider)]
	var middle := part.shape.global_position
	var ray := PhysicsRayQueryParameters3D.create(middle, middle + Vector3.DOWN * (box.y * 0.5 + 0.06), 3, [part.get_rid()])
	if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return "over nothing"
	return ""

# Is there somewhere to stand from which E finds it?
func _pickable(part: ScrapComponent) -> bool:
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	for radius: float in [1.2, 0.8, 1.7, 2.2]:
		for i in 12:
			var at := part.shape.global_position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12) * radius
			var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 3.0, 3, [part.get_rid()])
			var floor_hit := space.intersect_ray(down)
			if floor_hit.is_empty():
				continue
			at = floor_hit.position + Vector3.UP * 0.02
			if not game.map.boards().has_point(Vector2(at.x, at.z)):
				continue
			query.transform = Transform3D(Basis.IDENTITY, at + player.collider.position + Vector3.UP * 0.02)
			if not space.intersect_shape(query, 1).is_empty():
				continue
			player.global_position = at
			look(part.shape.global_position)
			if tool.target == part:
				return true
	return false

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# Throw what is in the hands from here and say how far it went over the ground.
func _throw_from(point: Vector3, yaw: float, pitch: float) -> ScrapComponent:
	await _stand(point)
	_aim(yaw, pitch)
	var part: ScrapComponent = parts[line.held]
	_click_throw()
	check(not line.hands_full() and line.dropped.has(part.id), "It left the hands: %s" % [said.slice(-1)])
	await _settle()
	return part

func _distances() -> void:
	var sheet := _take(_sheets(1)[0])
	check(KeyBar.entries(tool).any(func(entry: Dictionary) -> bool: return entry.text == "Throw"), "The bar says Throw")
	await _throw_from(OPEN, 0.0, 0.0)
	var far := _flat(OPEN, sheet.shape.global_position)
	check(far > 2.6 and far < 3.5 and _lies(sheet).is_empty(), "A 3 m sheet lands %.2f m away %s" % [far, _lies(sheet)])
	check(cues.has("thud_metal"), "It clangs: %s" % [cues])
	check(_pickable(sheet), "And E picks it up again")
	var small := _take(_small())
	await _throw_from(OPEN + Vector3(3, 0, 0), 0.0, 0.0)
	var near := _flat(OPEN + Vector3(3, 0, 0), small.shape.global_position)
	check(near > 4.3 and near < 5.3 and near > far + 1.0 and _lies(small).is_empty(),
		"A motor lands %.2f m away %s" % [near, _lies(small)])
	check(_pickable(small), "And is picked up too")

# Stood on the iron roof near each eave, thrown outwards in all sorts of directions.
func _roof() -> void:
	await _load()
	var sheets := _sheets(3)
	var small := _small()
	var frame: Transform3D = game.plot.pose(0)
	var half := Vector2(game.plot.items[0].size) * BuildingModules.FRAME_CELL * 0.5
	var sides := [[Vector3(0, 0, 1), half.y, half.x], [Vector3(0, 0, -1), half.y, half.x],
			[Vector3(1, 0, 0), half.x, half.y], [Vector3(-1, 0, 0), half.x, half.y]]
	var thrown := 0
	var bad: Array[String] = []
	var indoors: Array[String] = []
	var kept := 0
	for n in sides.size():
		var out: Vector3 = sides[n][0]
		for i in 6:
			var id: String = small if i == 5 else sheets[i % 3]
			if line.held != id:
				_take(id)
			var along: float = (i - 2.5) / 3.0 * float(sides[n][2]) * 0.8
			var local := out * (float(sides[n][1]) - 0.2) + out.cross(Vector3.UP) * along
			var above := frame * local + Vector3.UP * 9.0
			var down := PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 9.0, 3)
			var roof := player.get_world_3d().direct_space_state.intersect_ray(down)
			if roof.is_empty() or roof.position.y < 2.0:
				continue
			await _stand(roof.position + Vector3.UP * 0.05)
			var way := frame.basis * out
			var yaw: float = atan2(-way.x, -way.z) + [-0.6, -0.25, 0.0, 0.25, 0.6, 0.1][i]
			_aim(yaw, [-0.15, -0.5, 0.0, 0.25, -0.3, -0.8][i])
			var part: ScrapComponent = parts[id]
			_click_throw()
			if line.held == id:
				bad.append("side %d throw %d refused: %s" % [n, i, said.slice(-1)])
				continue
			await _settle()
			thrown += 1
			var issue := _lies(part)
			var spot := frame.affine_inverse() * part.shape.global_position
			if issue:
				bad.append("side %d throw %d: %s at %s" % [n, i, issue, spot])
			var over := part.shape.global_position
			if not game.map.boards().has_point(Vector2(over.x, over.z)):
				bad.append("side %d throw %d past the fence at %s" % [n, i, over])
			if spot.y > 1.0 or (absf(spot.x) < half.x and absf(spot.z) < half.y):
				indoors.append("side %d throw %d at %s" % [n, i, spot])
			if not _pickable(part):
				bad.append("side %d throw %d out of reach at %s" % [n, i, spot])
			if game.town.pick_up(part):
				kept += 1
				game.town.drop_at(Vector3(-20 - kept % 6, 0.4, -36 - kept / 6))
	check(thrown >= 20, "Twenty or more throws off the roof: %d" % thrown)
	check(bad.is_empty(), "Each lies level, in nothing and in reach: %s" % [bad])
	check(indoors.is_empty(), "Each lands in the yard or on the porch: %s" % [indoors])
	check(kept == thrown, "Each is picked up again: %d of %d" % [kept, thrown])

# One whole slope taken off bay by bay and thrown straight outwards from where each sheet was, on
# the iron or, once it is gone, on whatever is under it.
func _clear_roof(side: String, order: Array) -> void:
	await _load()
	var frame: Transform3D = game.plot.pose(0)
	var ids: Array[String] = []
	var places := {}
	for bay in 6:
		for row: int in order:
			var id := "plot_000_gable_sheet_%s_%d_%d" % [side, bay, row]
			ids.append(id)
			places[id] = parts[id].global_position
	var out := frame.basis * (Vector3.BACK if side == "front" else Vector3.FORWARD)
	var up: Array[String] = []
	var bad: Array[String] = []
	var longest := 0.0
	var fastest := 0.0
	var falls := 0
	var floated: Array[String] = []
	var uneven: Array[String] = []
	for id in ids:
		var part := _take(id)
		var above: Vector3 = places[id] + Vector3.UP * 4.0
		var under := player.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 9.0, 3, [part.get_rid()]))
		await _stand(under.position + Vector3.UP * 0.05)
		_aim(atan2(-out.x, -out.z), -0.15)
		_click_throw()
		if line.held == id:
			bad.append("%s refused: %s" % [id, said.slice(-1)])
			break
		var flight: Dictionary = tool.throwing.flights[0]
		var shown := clampf((flight.points.size() - 1) * Throwing.STEP, Throwing.HAND_OFF, Throwing.LONGEST)
		var long := 0.0
		var last: Vector3 = flight.points.back()
		for point: Vector3 in flight.tail:
			long += last.distance_to(point)
			last = point
		var fall: Dictionary = flight.fall
		var tail: Array = flight.tail
		if fall.is_empty() and tail.size() > 2 and _flat(tail[-1], tail[-2]) < 0.01:
			floated.append(id.right(3))
		var off: float = shown + long / Throwing.SLIDE # When it leaves the eave.
		var down: float = off + fall.get("time", 0.0)
		if fall:
			falls += 1
			long += (fall.land as Vector3).distance_to(flight.spot.point)
			check(Vector2(fall.velocity.x, fall.velocity.z).length() <= Throwing.FAST + 0.01 and fall.velocity.y <= 0.0,
					"It leaves the eave outward and down: %s" % fall.velocity)
		longest = maxf(longest, long)
		last = flight.mover.global_position
		var before: float = flight.time
		var falling := 0.0
		while flight in tool.throwing.flights:
			await physics_frame
			if flight in tool.throwing.flights:
				var now: Vector3 = flight.mover.global_position
				var moved: float = now.distance_to(last) / (flight.time - before)
				if before >= shown and (flight.time <= off or fall and before >= down):
					fastest = maxf(fastest, moved)
				if fall and before >= off and flight.time <= down:
					# Lower each frame, and faster downwards than the frame before.
					var drop: float = (last.y - now.y) / (flight.time - before)
					if drop <= 0.0 or drop < falling - 0.01:
						uneven.append("%s at %.2f: %.2f after %.2f" % [id.right(3), before, drop, falling])
					falling = drop
				if fall and before >= down and absf(now.y - flight.spot.point.y) > 0.01:
					uneven.append("%s off the ground while sliding" % id.right(3))
				last = now
				before = flight.time
		for i in 30:
			await physics_frame
		var issue := _lies(part)
		if issue:
			bad.append("%s: %s" % [id, issue])
		if part.global_position.y > 1.0:
			up.append("%s at %s" % [id.right(3), frame.affine_inverse() * part.global_position])
	check(up.is_empty(), "%s %s: all 18 on the ground, not %s" % [side, order, up])
	var lost: Array[String] = []
	var spread: Array[Vector3] = []
	for id in ids:
		if line.dropped.has(id):
			spread.append(frame.affine_inverse() * parts[id].global_position)
			if not _pickable(parts[id]):
				lost.append(id.right(3))
	check(bad.is_empty() and lost.is_empty(), "%s %s: each lies well and is in reach: %s %s" % [side, order, bad, lost])
	var low := Vector3.INF
	var high := -Vector3.INF
	for spot in spread:
		low = low.min(spot)
		high = high.max(spot)
	print("%s %s: %d on the ground, longest slide %.1f m at %.1f m/s, between %s and %s" %
			[side, order, spread.size() - up.size(), longest, fastest, low, high])
	check(fastest > 0.0 and fastest <= Throwing.SLIDE * 1.1, "Nothing zips: %.1f m/s" % fastest)
	print("%s %s: %d fell, %d let down level" % [side, order, falls, floated.size()])
	check(falls > 0 and floated.is_empty() and uneven.is_empty(),
			"Off the eave they fall: %s %s" % [floated, uneven.slice(0, 5)])

func _wall() -> void:
	await _load()
	var frame: Transform3D = game.plot.pose(0)
	var half := Vector2(game.plot.items[0].size) * BuildingModules.FRAME_CELL * 0.5
	var out := frame.basis * Vector3.LEFT
	var sheet := _take(_sheets(1)[0])
	var wall := frame * Vector3(-half.x, 0, 1.0)
	var yaw := atan2(out.x, out.z)
	await _stand(wall + out * 0.8)
	_aim(yaw, 0.0)
	_click_throw()
	check(line.held == sheet.id and said.back() == Throwing.NO_ROOM and tool.throwing.flights.is_empty(),
		"Against a wall it is refused: %s" % [said.slice(-1)])
	check(not await _bar_throws(), "And the bar does not say Throw")
	await _stand(wall + out * 2.0)
	check(await _bar_throws(), "A step back it says it again")
	await _throw_from(wall + out * 2.0, yaw, 0.0)
	var spot := frame.affine_inverse() * sheet.shape.global_position
	check(_lies(sheet).is_empty() and spot.x < -half.x, "A step back it strikes the wall and lies this side: %s %s" % [spot, _lies(sheet)])

func _bar_throws() -> bool:
	for i in Throwing.ROOM_FRAMES:
		await physics_frame
	return KeyBar.entries(tool).any(func(entry: Dictionary) -> bool: return entry.text == "Throw")

# Stood at this place and looking at that one, both in the Recycler's frame, on open ground. True
# when it went in.
func _fed(id: String, stand: Vector3, aim: Vector3) -> bool:
	var scrapper: Scrapper = game.town.scrapper
	if line.held != id:
		_take(id)
	var from := scrapper.to_global(stand)
	await _stand(Vector3(from.x, 0.02, from.z))
	look(scrapper.to_global(aim))
	_click_throw()
	await _settle()
	var fed := line.shredding == id
	line.advance(30)
	line.scrap = 0
	await physics_frame
	return fed

# Thrown from a normal distance at what one looks at.
func _aimed() -> void:
	await _load()
	var scrapper: Scrapper = game.town.scrapper
	scrapper.snap(true)
	await physics_frame
	var end := Throwing.BED.end.x
	var side := Throwing.BED.end.z
	var middle := Vector3(1.4, 0, 0)
	var sheets := _sheets(8)
	var bits: Array[String] = []
	for i in 4:
		var bit := _scrap_bit_after(bits)
		bits.append(bit)
	check(sheets.size() >= 6 and not bits.has(""), "Enough to throw: %d sheets" % sheets.size())
	check(await _fed(sheets[0], Vector3(end + 2.5, 0, 0), middle), "A sheet from 2.5 m goes in")
	check(await _fed(sheets[1], Vector3(end + 4.0, 0, 0), middle), "A sheet from 4 m")
	check(await _fed(sheets[2], Vector3(1.4, 0, side + 2.0), middle), "A sheet from the side")
	check(await _fed(sheets[3], Vector3(1.4, 0, -side - 1.0), middle), "And from the other side, close")
	check(await _fed(sheets[4], Vector3(end + 1.0, 0, 0), Vector3(1.4, 0.43, 0)), "A sheet, looking level over the bed")
	check(await _fed(bits[0], Vector3(end + 4.0, 0, 0), middle), "A small part from 4 m: %s" % bits[0])
	check(await _fed(bits[1], Vector3(end + 5.5, 0, 0), middle), "A small part from 5.5 m: %s" % [said.slice(-1)])
	check(await _fed(bits[2], Vector3(end + 2.0, 0, side + 1.0), middle), "A small part from a corner")
	check(not await _fed(sheets[5], Vector3(end + 2.5, 0, 0), Vector3(1.4, 0, side + 1.5)), "Aimed 1.5 m beside it, no")
	check(not await _fed(bits[3], Vector3(end + 4.0, 0, 0), Vector3(1.4, 0, -side - 1.5)), "Nor a small part")
	check(not await _fed(sheets[6], Vector3(end + 8.0, 0, 0), middle), "From 8 m it falls short")

func _scrap_bit_after(used: Array[String]) -> String:
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		if (id not in used and spec.has("size") and spec.size[spec.size.max_axis_index()] < 0.45
				and spec.get("material", "metal") == "metal" and ScrapLine.device_part(spec)
				and not spec.get("fixed", false) and not line.is_valuable(id) and spec.get("bolts", 0) > 0
				and ScrapLine.scrap_for(spec) > 0):
			return id
	return ""

# Open ground before the end of the lowered rollers, throwing along them at the wall.
func _at_rollers(back: float) -> float:
	var scrapper: Scrapper = game.town.scrapper
	var from := scrapper.to_global(Vector3(back, 0, 0))
	var out := scrapper.global_basis.x
	await _stand(Vector3(from.x, 0.02, from.z))
	return atan2(out.x, out.z)

func _rollers() -> void:
	await _load()
	var scrapper: Scrapper = game.town.scrapper
	scrapper.snap(true)
	await physics_frame
	var sheets := _sheets(3)
	var sheet := _take(sheets[0])
	var yaw: float = await _at_rollers(3.6)
	var scrap := line.scrap
	_aim(yaw, 0.2)
	_click_throw()
	await _settle()
	check(line.shredding == sheet.id and not line.dropped.has(sheet.id) and line.held.is_empty(),
		"A sheet thrown into the rollers is shredded: %s %s" % [line.shredding, said.slice(-1)])
	line.advance(30)
	await physics_frame
	check(line.scrap == scrap + ScrapLine.scrap_for(line.catalog[sheet.id]) and line.shredding.is_empty(), "Paid once")
	line.advance(30)
	check(line.scrap == scrap + ScrapLine.scrap_for(line.catalog[sheet.id]) and not line.feed_dropped(sheet.id), "And not twice")
	sheet = _take(sheets[1])
	line.scrap = line.workshop.storage
	yaw = await _at_rollers(3.6)
	await _throw_from(player.global_position, yaw, 0.2)
	check(line.shredding.is_empty() and line.scrap == line.workshop.storage and _lies(sheet).is_empty(),
		"With the tank full it bounces off and lies in front: %s" % _lies(sheet))
	var box := (sheet.shape.shape as BoxShape3D).size
	check(not (scrapper.global_transform * Throwing.UNDER_ROLLERS).intersects(sheet.shape.global_transform * AABB(-box * 0.5, box)),
		"Not under the rollers")
	check(scrapper.to_local(sheet.global_position).x > 1.0, "Out from the rollers: %s" % scrapper.to_local(sheet.global_position))
	line.scrap = 0
	var wood := _take(_wooden())
	yaw = await _at_rollers(3.6)
	await _throw_from(player.global_position, yaw, 0.2)
	check(line.shredding.is_empty() and line.scrap == 0 and _lies(wood).is_empty(), "Wood bounces off: %s" % _lies(wood))
	check(cues.has("thud_wood"), "With a knock")
	await _compactor(wood)

func _compactor(wood: ScrapComponent) -> void:
	check(game.town.pick_up(wood), "Take the post again")
	var press: Station = game.town.crawler.get_node("Compactor")
	for back: float in [2.6, 3.2, 2.0, 3.8]:
		var out := -press.global_basis.z
		var from := press.global_position + out * back
		await _stand(Vector3(from.x, 0.02, from.z))
		_aim(atan2(out.x, out.z), -0.1)
		_click_throw()
		await _settle()
		if not line.dropped.has(wood.id):
			break
		check(game.town.pick_up(wood), "Try again")
	check(not line.dropped.has(wood.id) and line.held.is_empty() and not wood.visible and cues.has("deposit"),
		"Wood thrown into the Compactor is taken: %s" % [said.slice(-1)])

func _obstacles() -> void:
	await _load()
	var cart: Cart = game.town.cart
	cart.stand_at(Transform3D(Basis.IDENTITY, OPEN + Vector3(0, 0, -3.3)))
	await physics_frame
	var sheets := _sheets(2)
	var small := _take(_small())
	var was := cart.global_transform
	await _throw_from(OPEN + Vector3(0, 0, 1.0), 0.0, -0.05)
	check(line.carted.is_empty() and cart.global_transform.is_equal_approx(was) and _lies(small).is_empty(),
		"Thrown at the cart it lies beside it: %s" % _lies(small))
	var sheet := _take(sheets[0])
	await _throw_from(OPEN, 0.0, -0.05)
	check(line.carted.is_empty() and cart.global_transform.is_equal_approx(was) and _lies(sheet).is_empty(),
		"A sheet too: %s" % _lies(sheet))
	var car: Array = parts.values().filter(func(part: ScrapComponent) -> bool: return part.data.get("map_symbol") == "vehicle")
	var middle := Vector3.ZERO
	var before: Array[Transform3D] = []
	for part: ScrapComponent in car:
		middle += part.global_position / car.size()
		before.append(part.global_transform)
	var radio_at: Transform3D = game.radio.global_transform
	var ladder_at: Transform3D = game.town.ladder.global_transform
	sheet = _take(sheets[1])
	for yaw: float in [0.0, PI / 2, PI, -PI / 2]:
		var from := middle + Vector3.BACK.rotated(Vector3.UP, yaw) * 3.0
		await _stand(Vector3(from.x, 0.02, from.z))
		_aim(yaw, -0.1)
		_click_throw()
		if line.held == sheet.id:
			continue
		await _settle()
		check(_lies(sheet).is_empty() and _pickable(sheet), "At the car from %.1f it lies beside: %s" % [yaw, _lies(sheet)])
		check(game.town.pick_up(sheet), "And is taken up")
	var still := true
	for i in car.size():
		still = still and car[i].global_transform.is_equal_approx(before[i])
	check(car.size() > 4 and still and game.radio.global_transform.is_equal_approx(radio_at)
		and game.town.ladder.global_transform.is_equal_approx(ladder_at), "Nothing else moved")

# A button held from the screwdriver never throws, and only loose parts are thrown.
func _click() -> void:
	check(appliances().save(slot).is_empty(), "Stage the appliances")
	await restore()
	var id := _small().get_slice("/", 0) + "/left"
	check(sight(id, 0), "Aim at a screw")
	_click_button(true)
	for i in parts[id].bolts.size():
		if i:
			check(sight(id, i), "Aim at the next screw")
		tool.scan(20.0)
	check(id in line.ready and game.town.pick_up(parts[id]), "The part comes free and E takes it, the button still down")
	for i in 5:
		tool.scan(0.2)
		await physics_frame
	check(line.held == id and tool.throwing.flights.is_empty(), "The held button does not throw it")
	_click_button(false)
	check(line.held == id, "Nor does letting go")
	await _stand(OPEN)
	_aim(0.0, 0.0)
	_click_button(true)
	check(line.held.is_empty() and line.dropped.has(id) and not tool.trigger, "A fresh press throws, and unscrews nothing")
	check(tool.throwing.flights.size() == 1 and parts[id].collision_layer == 0, "In the air it is the line's and nothing's to hit")
	_click_button(false)
	await _settle()
	var shell := device_id_of("microwave")
	check(game.town.pick_up_device(parts[shell]), "Carry a whole appliance")
	check(not KeyBar.entries(tool).any(func(entry: Dictionary) -> bool: return entry.text == "Throw"), "No Throw in the bar")
	_click_throw()
	check(line.held_device != "" and tool.throwing.flights.is_empty(), "Left click does nothing with it")
	check(tool.drop() or game.town.drop_at(Vector3(-20, 0, -60)), "Set it down")
	check(game.town.ladder.take(), "Take the ladder")
	_click_throw()
	check(line.held_gear != "" and tool.throwing.flights.is_empty(), "Nor with the ladder")
	game.town.ladder.go_home()

func device_id_of(symbol: String) -> String:
	for id: String in line.catalog:
		if line.catalog[id].get("map_symbol") == symbol and ScrapLine.device_part(line.catalog[id]) and not line.catalog[id].get("fixed", false):
			return id
	return ""

func _reload() -> void:
	await _load()
	var sheet := _take(_sheets(1)[0])
	await _stand(OPEN)
	_aim(0.0, 0.0)
	_click_throw()
	await physics_frame
	await physics_frame
	var old := line
	check(tool.throwing.flights.size() == 1 and old.dropped.has(sheet.id) and old.held.is_empty()
		and old.shredding.is_empty() and sheet.id not in old.ready, "Mid-flight it has one owner")
	await _load()
	for i in 60:
		await physics_frame
	check(line.held.is_empty() and line.dropped.is_empty() and tool.throwing.flights.is_empty(), "A new map holds nothing of it")

func _pictures() -> void:
	camera = Camera3D.new()
	game.add_child(camera)
	var frame: Transform3D = game.plot.pose(0)
	var half := Vector2(game.plot.items[0].size) * BuildingModules.FRAME_CELL * 0.5
	var sheets := _sheets(4)
	var out := frame.basis * Vector3.LEFT
	var yaw := atan2(-out.x, -out.z)
	var above := frame * Vector3(-half.x + 0.3, 0, 1.0) + Vector3.UP * 9.0
	var roof := player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 9.0, 3))
	_take(sheets[0])
	await _stand(roof.position + Vector3.UP * 0.05)
	_aim(yaw, -0.45)
	game.hud.queue_redraw()
	await _shot("bar")
	_click_throw()
	for i in 30:
		await physics_frame
	await _shot("air_roof")
	camera.look_at_from_position(roof.position + out * 2.5 + out.cross(Vector3.UP) * 9.0 + Vector3.UP * 1.0,
			roof.position + out * 2.0 + Vector3.DOWN * 0.8)
	camera.make_current()
	game.hud.hide()
	await _shot("air_side")
	await _settle()
	for i in range(1, 4):
		player.eyes.make_current()
		_take(sheets[i])
		await _stand(roof.position + out.cross(Vector3.UP) * (i - 2) * 1.6 + Vector3.UP * 0.05)
		_aim(yaw + (i - 2) * 0.2, -0.3)
		_click_throw()
		await _settle()
	camera.look_at_from_position(roof.position + out * 7.0 + Vector3.UP * 9.0, roof.position + out * 1.0 + Vector3.DOWN * 3.5)
	camera.make_current()
	await _shot("yard")
	await _picture_slide()
	await _picture_fall()
	await _picture_rollers()

# A sheet going over the eave, then the front yard from eye height with the front slope off.
func _picture_slide() -> void:
	await _load()
	camera = Camera3D.new()
	game.add_child(camera)
	var frame: Transform3D = game.plot.pose(0)
	var out := frame.basis * Vector3.BACK
	var eave := 0.0
	for bay in 6:
		for row in 3:
			var id := "plot_000_gable_sheet_front_%d_%d" % [bay, row]
			var at: Vector3 = parts[id].global_position
			_take(id)
			var above := at + Vector3.UP * 4.0
			var under := player.get_world_3d().direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 9.0, 3, [parts[id].get_rid()]))
			await _stand(under.position + Vector3.UP * 0.05)
			_aim(atan2(-out.x, -out.z), -0.15)
			player.eyes.make_current()
			_click_throw()
			if bay == 2 and row == 2:
				var flight: Dictionary = tool.throwing.flights[0]
				var over: Vector3 = flight.tail[1]
				eave = over.z
				camera.look_at_from_position(over + Vector3(4.5, 1.6, 3.0), over + Vector3(0, -0.1, -0.8))
				camera.make_current()
				game.hud.hide()
				while flight in tool.throwing.flights and flight.mover.global_position.z < over.z - 0.9:
					await physics_frame
				await _shot("eave")
				game.hud.show()
			await _settle()
	var stand := Vector3(frame.origin.x - 10.9, 2.0, eave + 4.6)
	camera.look_at_from_position(stand, Vector3(frame.origin.x, 0.2, eave + 1.2))
	camera.make_current()
	game.hud.hide()
	await _shot("front_yard")
	game.hud.show()
	player.eyes.make_current()

# One upper sheet from the slope to the ground in four frames, seen from the yard.
func _picture_fall() -> void:
	await _load()
	camera = Camera3D.new()
	game.add_child(camera)
	var frame: Transform3D = game.plot.pose(0)
	var out := frame.basis * Vector3.BACK
	var id := "plot_000_gable_sheet_front_1_2"
	var at: Vector3 = parts[id].global_position
	_take(id)
	var above := at + Vector3.UP * 4.0
	var under := player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 9.0, 3, [parts[id].get_rid()]))
	await _stand(under.position + Vector3.UP * 0.05)
	_aim(atan2(-out.x, -out.z), -0.15)
	_click_throw()
	var flight: Dictionary = tool.throwing.flights[0]
	var long := 0.0
	var last: Vector3 = flight.points.back()
	for point: Vector3 in flight.tail:
		long += last.distance_to(point)
		last = point
	var shown := clampf((flight.points.size() - 1) * Throwing.STEP, Throwing.HAND_OFF, Throwing.LONGEST)
	var off: float = shown + long / Throwing.SLIDE
	var air: float = flight.fall.get("time", 0.0)
	camera.look_at_from_position(Vector3(at.x, 6.8, last.z) + frame.basis * Vector3(6.5, 0, 6.5), Vector3(at.x, 2.4, last.z - 0.8))
	camera.make_current()
	game.hud.hide()
	var frames: Array[Image] = []
	for moment: float in [shown + 0.15, off - 0.05, off + air * 0.6, 99.0]:
		while flight in tool.throwing.flights and flight.time < moment:
			await physics_frame
		if moment == 99.0:
			await _settle()
		await process_frame
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	var size := frames[0].get_size()
	var page := Image.create(size.x * 2, size.y * 2, false, frames[0].get_format())
	for i in 4:
		page.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % 2, i / 2) * size)
	page.resize(size.x * 3 / 2, size.y * 3 / 2)
	var file := ProjectSettings.globalize_path("user://demo_throw_fall.png")
	print(file, " fell for %.2f s" % air)
	page.save_png(file)
	game.hud.show()
	player.eyes.make_current()

func _picture_rollers() -> void:
	await _load()
	camera = Camera3D.new()
	game.add_child(camera)
	var scrapper: Scrapper = game.town.scrapper
	scrapper.snap(true)
	await physics_frame
	_take(_sheets(1)[0])
	var from := scrapper.to_global(Vector3(Throwing.BED.end.x + 3.0, 0, 0))
	await _stand(Vector3(from.x, 0.02, from.z))
	look(scrapper.to_global(Vector3(1.4, 0, 0)))
	_click_throw()
	for i in 24:
		await physics_frame
	camera.look_at_from_position(scrapper.to_global(Vector3(4.5, 1.0, 4.5)), scrapper.to_global(Vector3(2.2, 0.1, 0)))
	camera.make_current()
	game.hud.hide()
	await _shot("rollers")

func _shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://demo_throw_" + label + ".png")
	print(file)
	root.get_texture().get_image().save_png(file)
