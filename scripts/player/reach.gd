extends RefCounted

# The one rule for high work: a joint of a house this far above the player's feet is out of reach.
# Appliances and furniture are never held to it, wherever they stand, the bench included. On a
# ladder the feet are on the rung. Furniture and loads underfoot don't count, so they are no ladder.
const HIGH := 2.2
# From one spot on a ladder, this far to each side. About 3 m of wall.
const SIDE := 1.55
const SPAN := 1.8
const Bench := preload("res://scripts/factory/service_bench.gd")

# A caller with many points to ask about passes floor_under once, as `floor`.
static func problem(player: FirstPersonController, point: Vector3, part: ScrapComponent, floor := INF) -> String:
	if player.ladder:
		var away := point - player.global_position
		# Leaning, measured along the wall. A step ladder stands free, so all round.
		var aside := Vector2(away.x, away.z).length()
		if player.ladder.form == Ladder.Form.LEAN:
			aside = absf(away.dot(player.ladder.global_basis.x))
		if aside > (SIDE if player.ladder.form == Ladder.Form.LEAN else SPAN):
			return "Too far to the side   /   Move the ladder"
		return "Too high   /   Climb higher" if away.y > HIGH else ""
	if part.data.has("footprint") and point.y - (floor if is_finite(floor) else floor_under(player)) > HIGH:
		return "Too high   /   Needs the ladder"
	return ""

static func floor_under(player: FirstPersonController) -> float:
	var feet := player.global_position
	var ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.3, feet + Vector3.DOWN * 8.0, 3, [player.get_rid()])
	var space := player.get_world_3d().direct_space_state
	while true:
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			break
		var part := hit.collider as ScrapComponent
		if hit.collider is Bench or (hit.collider is Station) or (part and (part.packed
				or part.data.get("storage", false) or ScrapLine.device_part(part.data))):
			ray.exclude = ray.exclude + [hit.rid]
			continue
		return hit.position.y
	return feet.y
