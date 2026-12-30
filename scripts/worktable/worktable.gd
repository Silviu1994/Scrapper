class_name Worktable
extends Gear

# The workshop's folding worktable, carried as every Gear is. Set down on its legs it holds objects and
# parts, and it can't be taken or fetched until it is cleared. Local +Z is its front.
const Art := preload("res://scripts/worktable/worktable_art.gd")
const Spot := preload("res://scripts/worktable/worktable_spot.gd")
const ID := "worktable"
const HEIGHTS := [Art.SIZE.y, 0.90, 1.20]

var folded := true
var _height_index := 0
var _check := 0.0

func _init() -> void:
	title = ID
	name = "Worktable"

func at_home() -> bool:
	return folded and not carried

func go_home() -> void:
	stand(true, home)

# Hang it folded, or stand it on its legs.
func stand(hung: bool, pose: Transform3D) -> void:
	folded = hung
	var art := _place(pose, hung)
	if hung:
		Art.folded(art, self)
	else:
		Art.open(art, self, height())
	_placed()

func take_blocker() -> String:
	if player.ladder:
		return ScrapTown.TOO_BIG
	return fetch_blocker()

func fetch_blocker() -> String:
	if folded or carried:
		return ""
	if _touching(global_transform, _above(), []).has(player):
		return "Step off the worktable first"
	var laden: bool = not load_on_top().is_empty() or ID in town.shelf_loads.values()
	return "Clear the worktable first" if laden else ""

func top() -> AABB:
	return global_transform * _top_box()

func height() -> float:
	return HEIGHTS[_height_index]

func cycle_height(backwards := false) -> void:
	if folded or carried:
		return
	var next := posmod(_height_index + (-1 if backwards else 1), HEIGHTS.size())
	var rise: float = HEIGHTS[next] - height()
	var cargo := load_on_top()
	var reason := _height_blocker(rise, cargo)
	if reason:
		notice.emit(reason)
		return
	_height_index = next
	stand(false, global_transform)
	_lower(cargo, Vector3.UP * rise)
	cue.emit("detach")
	notice.emit("")

func _height_blocker(rise: float, cargo: Array[ScrapComponent]) -> String:
	if _touching(global_transform, _above(), []).has(player):
		return "Step off the worktable first"
	if not Spot.supported(self, global_transform):
		return "All four legs need level ground"
	var surfaces := [ID]
	for part in cargo:
		surfaces.append(part.id)
	# Only move loads assigned to this stack. A neighboring or fitted part can touch
	# the top without being supported by it, and standing gear has its own support.
	for part in cargo:
		if part.door_moving or part.data.get("fixed", false) or not town.shelf_loads.get(part.id, "") in surfaces:
			return "Clear the worktable first"
	for id in town.shelf_loads:
		if town.shelf_loads[id] in surfaces and not id in surfaces:
			return "Clear the worktable first"
	if not _touching(global_transform, _above(), cargo).is_empty():
		return "Clear the worktable first"
	var shift := Vector3.UP * rise
	var slab := _top_box()
	var top_sweep := slab.merge(AABB(slab.position + shift, slab.size)).grow(-0.003)
	if not _touching(global_transform, top_sweep, cargo).is_empty():
		return "Something is in the way"
	for part in cargo:
		var bounds := _load_bounds(part)
		var sweep := bounds.merge(AABB(bounds.position + shift, bounds.size)).grow(-0.003)
		# Include feet standing on top of a load even when the table moves down.
		sweep.size.y += 0.02
		if not _touching(Transform3D.IDENTITY, sweep, cargo).is_empty():
			return "Something is in the way"
	return ""

func _load_bounds(part: ScrapComponent) -> AABB:
	var recipe_size: Vector3 = part.data.size
	var bounds := AABB() if part.packed else part.global_transform * AABB(-recipe_size * 0.5, recipe_size)
	for child in part.get_children():
		if child is CollisionShape3D and not child.disabled and child.shape is BoxShape3D:
			var size: Vector3 = child.shape.size
			var section: AABB = child.global_transform * AABB(-size * 0.5, size)
			bounds = section if not bounds.has_volume() else bounds.merge(section)
	return bounds

func _top_box() -> AABB:
	return AABB(Vector3(-Art.SIZE.x * 0.5, height() - Art.SLAB, -Art.SIZE.z * 0.5),
			Vector3(Art.SIZE.x, Art.SLAB, Art.SIZE.z))

# Everything that rests on the top, even partly, and whatever rests on that.
func load_on_top() -> Array[ScrapComponent]:
	var found: Array[ScrapComponent] = []
	var seen := [self]
	# What touches the top, and what was set on it: a wide load can stand clear of it on its own legs.
	# A record left by something since fallen off it no longer counts.
	var column := global_transform * AABB(Vector3(-Art.SIZE.x * 0.5, height() - Art.SLAB, -Art.SIZE.z * 0.5),
			Vector3(Art.SIZE.x, 3.0, Art.SIZE.z))
	var waiting := _touching(global_transform, _above(), seen) + _set_on([ID]).filter(func(part: ScrapComponent) -> bool:
		return column.intersects(_load_bounds(part)))
	while not waiting.is_empty():
		var part := waiting.pop_back() as ScrapComponent
		if not part or part in found or not _movable(part):
			continue
		# The whole object it belongs to, apart from what was taken off it.
		var members: Array[ScrapComponent] = [part]
		if not town.line.dropped.has(part.id):
			for other: ScrapComponent in town.parts.values():
				if (other != part and not other.packed and not town.line.dropped.has(other.id)
						and other.data.get("object_id", "") == part.data.object_id):
					members.append(other)
		for member in members:
			found.append(member)
			seen.append(member)
		for member in members:
			var box := _load_bounds(member)
			box = AABB(Vector3(box.position.x, box.end.y - 0.01, box.position.z), Vector3(box.size.x, 0.05, box.size.z))
			waiting.append_array(_touching(Transform3D.IDENTITY, box.grow(-0.003), seen))
		waiting.append_array(_set_on(members.map(func(member: ScrapComponent) -> String: return member.id)))
	return found

func _set_on(surfaces: Array) -> Array:
	# The radio and the picture are loads too, but no parts.
	return town.shelf_loads.keys().filter(func(id: String) -> bool:
		return town.shelf_loads[id] in surfaces and town.parts.has(id)).map(
			func(id: String) -> ScrapComponent: return town.parts[id])

func _movable(part: ScrapComponent) -> bool:
	# A load on the cart beside it belongs to the cart.
	if part.id in town.line.carted or (not town.line.dropped.has(part.id)
			and part.data.get("object_id", "") in town.line.carted_devices):
		return false
	return town.line.dropped.has(part.id) or part.data.has("object_id") and ScrapLine.device_part(part.data)

# The thin space just over the top, in its own coordinates.
func _above() -> AABB:
	return AABB(Vector3(-Art.SIZE.x * 0.5 + 0.005, height() - 0.008, -Art.SIZE.z * 0.5 + 0.005),
			Vector3(Art.SIZE.x - 0.01, 0.06, Art.SIZE.z - 0.01))

func _touching(frame: Transform3D, box: AABB, ignored: Array) -> Array:
	var shape := BoxShape3D.new()
	shape.size = box.size.max(Vector3.ONE * 0.001)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = frame.translated_local(box.get_center())
	query.collision_mask = 7
	var rids: Array[RID] = [get_rid()]
	for body: CollisionObject3D in ignored:
		rids.append(body.get_rid())
	query.exclude = rids
	return get_world_3d().direct_space_state.intersect_shape(query, 64).map(
			func(contact: Dictionary) -> Object: return contact.collider)

func _draw_held(parent: Node3D) -> void:
	parent.position = Vector3(0.4, -0.44, -0.75)
	parent.rotation_degrees = Vector3(-18, -22, -8)
	parent.scale = Vector3.ONE * 0.24
	Art.folded(parent, null)

func _find_spot() -> Dictionary:
	return Spot.find(self)

func _draw_preview(parent: Node3D) -> void:
	Art.open(parent, null, height())

func _spot_shape() -> String:
	return "%s%d" % [ID, _height_index]

func _set_down() -> void:
	stand(false, spot.pose)

# What it stood on is gone: it comes down to the ground below, with everything on it.
func come_to_rest() -> void:
	var cargo := load_on_top()
	var lowest := global_position.y
	for from: Vector3 in Spot.feet(global_transform) + [global_position]:
		var rids: Array[RID] = [get_rid(), player.get_rid()]
		for part in cargo:
			rids.append(part.get_rid())
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				from + Vector3.UP * 0.05, from + Vector3.DOWN * 8.0, 3, rids))
		if hit:
			lowest = minf(lowest, hit.position.y)
	var fall := global_position.y - lowest
	if fall < 0.02:
		return
	global_position.y = lowest
	_lower(cargo, Vector3.DOWN * fall)
	cue.emit("detach")
	notice.emit("The worktable came down")

# The load keeps its place on the top. Every part stays the one part it was.
func _lower(cargo: Array[ScrapComponent], by: Vector3) -> void:
	var moved := {}
	for part in cargo:
		part.global_position += by
		if town.line.dropped.has(part.id):
			var at := part.global_position
			town.line.dropped[part.id] = [at.x, at.y, at.z]
		else:
			var origin: Vector3 = part.data.origin + by
			town.device.relocate(part.data, origin, Basis.IDENTITY)
			moved[part.data.object_id] = [origin.x, origin.y, origin.z]
	for id: String in moved:
		town.line.device_positions[id] = moved[id]

func _physics_process(delta: float) -> void:
	_check -= delta
	if _check > 0 or carried or folded:
		return
	_check = 0.2
	if not Spot.supported(self, global_transform):
		come_to_rest()
