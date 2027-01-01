extends RefCounted

# Where a carried radio or picture would stand: on anything flat and level, facing the player in quarter turns, or
# back on its shelf. {"pose", "problem", "on"}: "on" names what then carries it as a load, or nothing.
const Surface := preload("res://scripts/player/support_surface.gd")
const OFF_WALL := 0.45 # How far out from a wall it goes when the wall is aimed at.
const LEVEL := 0.99
const GAP := 0.025
const GRID := 0.1

static func find(gear: StandingGear) -> Dictionary:
	var spot := _find(gear)
	# Never over the place of one of the player's things that is still in the bag.
	if gear.town.belongings and spot.has("pose") and not spot.has("home"):
		var claimed: String = gear.town.belongings.claim(spot.pose * gear.bounds)
		if claimed:
			spot.problem = claimed
	return spot

static func _find(gear: StandingGear) -> Dictionary:
	var player := gear.player
	var eyes := player.eyes.global_transform
	var flat := (-player.global_basis.z).slide(Vector3.UP).normalized()
	var reach := player.tool.reach
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			eyes.origin, eyes.origin - eyes.basis.z * reach, 3, [player.get_rid()]))
	if hit and hit.collider == gear.hooks:
		return {"pose": gear.home, "problem": "", "home": true}
	var yaw := snappedf(atan2(-flat.x, -flat.z), PI / 2) + gear.turn * PI / 2
	var facing := Basis(Vector3.UP, yaw)
	if hit and _carries(hit):
		return _on_top(gear, hit, facing)
	var point := Vector3.INF
	if hit and hit.normal.y > 0.7:
		if _is_floor(gear, hit):
			point = hit.position
	elif hit:
		var out: Vector3 = hit.normal.slide(Vector3.UP)
		out = out.normalized() if out.length() > 0.3 else -flat
		point = _floor_below(gear, hit.position + out * OFF_WALL + Vector3.UP * 0.1)
	else:
		point = _floor_below(gear, eyes.origin + flat * 1.6)
	if not point.is_finite():
		return {"problem": "Set it on something flat and level"}
	var pose := Transform3D(facing, point - Vector3.UP * gear.bounds.position.y)
	var problem := ""
	if not ScrapLine.valid_drop(point):
		problem = "Keep it on the plot"
	elif not _on_floor(gear, pose):
		problem = "It needs a flat, level spot"
	else:
		problem = _blocked(gear, pose, [])
	return {"pose": pose, "problem": problem, "on": ""}

# The worktable, the flat top of an appliance or furniture, or a storage shelf.
static func _carries(hit: Dictionary) -> bool:
	var part := hit.collider as ScrapComponent
	return Surface.under(hit) or (part != null and not part.packed and part.data.kind == "shelf"
			and part.data.get("storage", false) and hit.normal.y >= LEVEL)

static func _on_top(gear: StandingGear, hit: Dictionary, facing: Basis) -> Dictionary:
	var base := hit.collider as CollisionObject3D
	var part := base as ScrapComponent
	var found := Surface.place(base, hit.position, facing, gear.bounds, GRID)
	var pose := Transform3D(facing, found.point)
	var problem := ""
	if part and part.id in gear.town.line.bolts:
		problem = part.data.title + "   /   Loose, find a firm surface"
	elif not found.fits:
		problem = "Too big for this surface"
	elif not ScrapLine.valid_drop(found.point):
		problem = "Keep it on the plot"
	elif not _blocked(gear, pose, [base.get_rid()]).is_empty():
		problem = "Clear more space on top"
	return {"pose": pose, "problem": problem, "on": part.id if part else Worktable.ID}

static func _blocked(gear: StandingGear, pose: Transform3D, ignored: Array) -> String:
	# A little above its feet, so that what it stands on never counts.
	var shape := BoxShape3D.new()
	var bounds := gear.bounds
	var low := maxf(0.001 - bounds.end.y, bounds.position.y + 0.02)
	var high := bounds.end.y - 0.001
	shape.size = Vector3(bounds.size.x - 0.01, high - low, bounds.size.z - 0.01)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = pose.translated_local(Vector3(0, (low + high) * 0.5, bounds.get_center().z))
	query.collision_mask = 7
	query.exclude = [gear.get_rid()] + ignored
	var found := gear.player.get_world_3d().direct_space_state.intersect_shape(query, 8)
	if found.any(func(contact: Dictionary) -> bool: return contact.collider == gear.player):
		return "Step out of the way first"
	return "" if found.is_empty() else "Something is in the way"

# Is what it was set on still under it?
static func supported(gear: StandingGear, pose: Transform3D) -> bool:
	var town := gear.town
	var on: String = town.shelf_loads.get(gear.title, "")
	if on.is_empty():
		return _on_floor(gear, pose)
	var base: CollisionObject3D = town.worktable if on == Worktable.ID else town.parts.get(on)
	if base is Worktable and (base.carried or base.folded):
		return false
	if not base or base is ScrapComponent and base.packed:
		return false
	var top := Surface.top_of(base)
	var feet := pose.origin + Vector3.UP * gear.bounds.position.y
	return absf(feet.y - top.end.y) < 0.05 and top.grow(0.05).has_point(Vector3(feet.x, top.get_center().y, feet.z))

# A floor under all four feet.
static func _on_floor(gear: StandingGear, pose: Transform3D) -> bool:
	for foot: Vector2 in gear.feet:
		var sole := pose * Vector3(foot.x, gear.bounds.position.y, foot.y)
		var hit := _cast(gear, sole + Vector3.UP * 0.12, sole + Vector3.DOWN * GAP)
		if hit.is_empty() or not _is_floor(gear, hit):
			return false
	return true

static func _cast(gear: StandingGear, from: Vector3, to: Vector3) -> Dictionary:
	return gear.player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, 3, [gear.player.get_rid(), gear.get_rid()]))

static func _floor_below(gear: StandingGear, from: Vector3) -> Vector3:
	var hit := _cast(gear, from, from + Vector3.DOWN * 8.0)
	return hit.position if hit and _is_floor(gear, hit) else Vector3.INF

# Level, and neither a machine of the workshop, a loose thing nor an object's own side.
static func _is_floor(gear: StandingGear, hit: Dictionary) -> bool:
	if hit.normal.y < LEVEL or hit.collider is Station:
		return false
	var part := hit.collider as ScrapComponent
	if not part:
		return true
	var line := gear.town.line
	return not (part.packed or line.dropped.has(part.id) or ScrapLine.device_part(part.data)
			or part.data.get("storage", false))
