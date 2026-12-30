extends RefCounted

# Where a carried worktable would stand: on any flat ground or floor with room for it, facing the
# player in quarter turns.
const Art := preload("res://scripts/worktable/worktable_art.gd")
const REACH := 4.0
const OFF_WALL := 0.8 # How far out from a wall it goes when the wall is aimed at.
const LEVEL := 0.99
const GAP := 0.025 # A rug is thinner than this, a floor that has gone is deeper.

static func find(table: Worktable) -> Dictionary:
	var player := table.player
	var eyes := player.eyes.global_transform
	var flat := (-player.global_basis.z).slide(Vector3.UP).normalized()
	var space := player.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			eyes.origin, eyes.origin - eyes.basis.z * REACH, 3, [player.get_rid()]))
	var point := Vector3.INF
	if hit and hit.normal.y > 0.7:
		# A slope, the ramp or a piece of furniture is no floor.
		if hit.normal.y >= LEVEL and _is_floor(table, hit):
			point = hit.position
	elif hit:
		var out: Vector3 = hit.normal.slide(Vector3.UP)
		out = out.normalized() if out.length() > 0.3 else -flat
		point = _floor_below(table, hit.position + out * OFF_WALL + Vector3.UP * 0.1)
	else:
		point = _floor_below(table, eyes.origin + flat * 1.8)
	if not point.is_finite():
		return {"problem": "Set it on the ground or on a floor"}
	var yaw := snappedf(atan2(-flat.x, -flat.z), PI / 2) + table.turn * PI / 2
	var pose := Transform3D(Basis(Vector3.UP, yaw), point)
	return {"pose": pose, "problem": problem(table, pose)}

static func problem(table: Worktable, pose: Transform3D) -> String:
	if not ScrapLine.valid_drop(pose.origin):
		return "Keep it on the plot"
	if not supported(table, pose):
		return "All four legs need level ground"
	var box := BoxShape3D.new()
	# A little over the top as well, so nothing is on it from the start.
	box.size = Vector3(Art.SIZE.x, table.height() + 0.04, Art.SIZE.z)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = pose.translated_local(Vector3.UP * (0.025 + box.size.y * 0.5))
	query.collision_mask = 7
	query.exclude = [table.get_rid()]
	var found := table.player.get_world_3d().direct_space_state.intersect_shape(query, 8)
	if found.any(func(contact: Dictionary) -> bool: return contact.collider == table.player):
		return "Step out of the way first"
	return "" if found.is_empty() else "Something is in the way"

# Is there a floor under all four feet?
static func supported(table: Worktable, pose: Transform3D) -> bool:
	for foot: Vector3 in feet(pose):
		var hit := _cast(table, foot + Vector3.UP * 0.12, foot + Vector3.DOWN * GAP)
		if hit.is_empty() or hit.normal.y < LEVEL or not _is_floor(table, hit):
			return false
	return true

static func feet(pose: Transform3D) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for x: float in [-Art.LEG_X, Art.LEG_X]:
		for z: float in [-Art.LEG_Z, Art.LEG_Z]:
			found.append(pose * Vector3(x, 0, z))
	return found

static func _cast(table: Worktable, from: Vector3, to: Vector3) -> Dictionary:
	return table.player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, 3, [table.player.get_rid(), table.get_rid()]))

static func _floor_below(table: Worktable, from: Vector3) -> Vector3:
	var hit := _cast(table, from, from + Vector3.DOWN * 8.0)
	if hit.is_empty() or hit.normal.y < LEVEL or not _is_floor(table, hit):
		return Vector3.INF
	return hit.position

static func _is_floor(table: Worktable, hit: Dictionary) -> bool:
	var body: Object = hit.collider
	if body is Station:
		return false
	var part := body as ScrapComponent
	if not part:
		# Of the workshop, only its own floor: not a track, a rib or the roof.
		var crawler := table.town.crawler
		return not crawler.is_ancestor_of(body as Node) or absf(crawler.to_local(hit.position).y) < 0.02
	if part.is_deck() or part.data.get("ground", false):
		return true
	if part.packed or ScrapLine.device_part(part.data) or String(part.data.kind).begins_with("stair"):
		return false
	# A rug or a mat lies flat enough to stand on.
	return (part.global_transform * AABB(-part.data.size * 0.5, part.data.size)).size.y < 0.06
