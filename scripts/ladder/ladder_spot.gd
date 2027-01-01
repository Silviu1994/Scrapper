extends RefCounted

# Where a carried ladder would stand. Out in the open beside an outer wall or eave it leans;
# indoors, under a porch roof or away from any house it stands by itself as a step ladder.
const Art := preload("res://scripts/ladder/ladder_art.gd")
const REACH := 4.0
const ALONG := [0.65, 0.85, 1.05] # How far out from the frame a step ladder can stand beside a wall.
const LEAN := 0.27 # Out per metre of height, about 15 degrees.
const LOWEST := 2.0 # Nothing lower than this to lean on.
const TALLEST := 3.7
const SAMPLE := 0.05
const COVERED := 2.9 # A roof this low over the spot keeps the ladder standing by itself.
const NEAR := 1.2 # How far from a lean's foot the aimed spot may be.

# {"problem"} and, when a spot was found at all, {"form", "pose", "run", "rise"}.
static func find(ladder: Ladder) -> Dictionary:
	var player := ladder.player
	var eyes := player.eyes.global_transform
	var forward := -eyes.basis.z
	var flat := (-player.global_basis.z).slide(Vector3.UP).normalized()
	var space := player.get_world_3d().direct_space_state
	var aim := PhysicsRayQueryParameters3D.create(eyes.origin, eyes.origin + forward * REACH, 3, [player.get_rid()])
	var hit := space.intersect_ray(aim)
	var point := Vector3.INF
	var wall := false
	if hit and hit.normal.y > 0.7 and _is_floor(hit.collider):
		point = hit.position
	elif hit and hit.normal.y > 0.7 and not _building(hit.collider):
		return {"problem": "Set it on the ground or on a floor"}
	elif hit:
		wall = _building(hit.collider) != null
		var out: Vector3 = hit.normal.slide(Vector3.UP)
		out = out.normalized() if out.length() > 0.3 else -flat
		point = _floor_below(space, hit.position + out * 1.0 + Vector3.UP * 0.1, [player.get_rid()])
	else:
		point = _floor_below(space, eyes.origin + flat * 1.8, [player.get_rid()])
	if not point.is_finite():
		return {"problem": "Set it on the ground or on a floor"}
	var face := _outer_face(ladder.plot, point)
	if face and not _covered(space, point):
		var lean := _lean(ladder, face)
		if lean and (wall or absf(face.away - lean.away) < NEAR):
			lean = _checked(ladder, lean)
			if not lean.problem:
				return lean
			# A fence close by leaves no room to lean it: stand it open along the wall instead.
			var along := Basis(Vector3.UP, atan2(face.out.x, face.out.z) + PI / 2)
			for off: float in ALONG:
				var beside := _floor_below(space, face.base + face.out * off + Vector3.UP * 0.6, [player.get_rid()])
				if beside.is_finite():
					var open := _checked(ladder, {"form": Ladder.Form.STEP, "pose": Transform3D(along, beside), "run": 0.0, "rise": 0.0})
					if not open.problem:
						return open
			return lean
	var toward := -flat
	var yaw := snappedf(atan2(toward.x, toward.z), PI / 2) + ladder.turn * PI / 2
	return _checked(ladder, {"form": Ladder.Form.STEP, "pose": Transform3D(Basis(Vector3.UP, yaw), point), "run": 0.0, "rise": 0.0})

static func _is_floor(body: Object) -> bool:
	var part := body as ScrapComponent
	if body is Station:
		return false
	if not part or part.is_deck() or part.data.get("ground", false):
		return true
	# A rug or a mat lies flat enough to stand on.
	return not part.packed and (part.global_transform * AABB(-part.data.size * 0.5, part.data.size)).size.y < 0.06

# The floor under a point, or INF where there is none.
static func _floor_below(space: PhysicsDirectSpaceState3D, from: Vector3, exclude: Array[RID]) -> Vector3:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0, 3, exclude))
	if hit.is_empty() or hit.normal.y < 0.99 or not _is_floor(hit.collider):
		return Vector3.INF
	return hit.position

static func _building(body: Object) -> ScrapComponent:
	var part := body as ScrapComponent
	return part if part and not part.packed and part.data.has("footprint") else null

# The outer face of the nearest house the point is outside of. Empty indoors or out in the yard.
static func _outer_face(plot: RefCounted, point: Vector3) -> Dictionary:
	var best := {}
	for item: Dictionary in plot.items:
		if item.key != "frame":
			continue
		var pose: Transform3D = plot.pose_of(item)
		var local := pose.affine_inverse() * point
		var half := Vector2(item.size) * (BuildingModules.FRAME_CELL * 0.5)
		var past := Vector2(absf(local.x) - half.x, absf(local.z) - half.y)
		if past.x <= 0 and past.y <= 0:
			return {}
		var across := past.y >= past.x # Front or rear, not a side.
		var away := maxf(past.x, past.y)
		if away > REACH or (best and away >= best.away):
			continue
		var out := Vector3(0, 0, signf(local.z)) if across else Vector3(signf(local.x), 0, 0)
		var along := local.x if across else local.z
		var limit := (half.x if across else half.y) - Art.HALF
		var at := Vector3(clampf(along, -limit, limit), 0, out.z * half.y) if across \
				else Vector3(out.x * half.x, 0, clampf(along, -limit, limit))
		# A hall says how high its roof is, so that the ladder can reach on up to it.
		var hall := item.get("plan") as HallPlan
		best = {"base": pose * at, "out": pose.basis * out, "away": away, "height": point.y,
				"roof": hall.frame_height() if hall else 0.0}
	return best

# Lay a straight ladder against whatever sticks out furthest for its height.
static func _lean(ladder: Ladder, face: Dictionary) -> Dictionary:
	var space := ladder.player.get_world_3d().direct_space_state
	var exclude: Array[RID] = [ladder.player.get_rid(), ladder.get_rid()]
	var out: Vector3 = face.out
	var side := Vector3.UP.cross(out)
	var floor_y: float = face.height
	# Seen from where the player stands, so a porch beam behind them is not what it leans on.
	var near := clampf((ladder.player.global_position - face.base).dot(out), 1.2, 4.0)
	for attempt in 2:
		var contact := _contact(space, face, near, floor_y, TALLEST, exclude)
		# A tall hall with its upper sheets off offers only the middle beam: the ladder goes on to the top one.
		if face.roof > 0.0 and contact.y < face.roof - Ladder.STEP_UP:
			contact = _contact(space, face, near, floor_y, face.roof, exclude)
		var best := contact.x
		var rise := contact.y
		var reached := contact.z
		if rise < LOWEST:
			return {}
		var foot: Vector3 = face.base + out * best
		foot.y = floor_y
		var under := _floor_below(space, foot + Vector3.UP * 0.6, exclude)
		if not under.is_finite():
			return {}
		if absf(under.y - floor_y) < 0.02:
			return {"form": Ladder.Form.LEAN, "pose": Transform3D(Basis(side, Vector3.UP, out), under),
					"run": best - reached, "rise": rise, "away": best}
		floor_y = under.y
	return {}

# The contact that holds a ladder farthest out, up to `limit`: how far out the foot is, how high
# the contact is and how far it sticks out of the frame.
static func _contact(space: PhysicsDirectSpaceState3D, face: Dictionary, near: float, floor_y: float,
		limit: float, exclude: Array[RID]) -> Vector3:
	var out: Vector3 = face.out
	var side := Vector3.UP.cross(out)
	var contact := Vector3.ZERO
	for i in int(limit / SAMPLE):
		var height := (i + 1) * SAMPLE
		for x: float in [-Art.HALF, 0.0, Art.HALF]:
			var from: Vector3 = face.base + side * x + out * near
			from.y = floor_y + height
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - out * (near + 0.8), 3, exclude))
			if hit.is_empty() or not _building(hit.collider):
				continue
			var sticks: float = (hit.position - face.base).dot(out)
			if sticks + height * LEAN > contact.x:
				contact = Vector3(sticks + height * LEAN, height, sticks)
	return contact

static func _covered(space: PhysicsDirectSpaceState3D, point: Vector3) -> bool:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.1,
			point + Vector3.UP * COVERED, 3))
	return not hit.is_empty() and _building(hit.collider) != null

static func _checked(ladder: Ladder, spot: Dictionary) -> Dictionary:
	spot.problem = problem(ladder, spot)
	return spot

# `ignore_player`: they are about to be moved out of the way.
static func problem(ladder: Ladder, spot: Dictionary, ignore_player := false) -> String:
	var pose: Transform3D = spot.pose
	if not ScrapLine.valid_drop(pose.origin):
		return "Keep it on the plot"
	if not supported(ladder, spot, false):
		return "Both sides need level ground"
	var space := ladder.player.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	var at: Transform3D
	if spot.form == Ladder.Form.STEP:
		box.size = Vector3(0.56, Art.STEP_TOP - 0.1, Art.STEP_SPREAD * 2 + 0.04)
		at = pose.translated_local(Vector3(0, (Art.STEP_TOP - 0.1) * 0.5 + 0.09, 0))
	else:
		var along := Vector3(0, spot.rise, -spot.run)
		box.size = Vector3(0.54, along.length() - 0.3, 0.07)
		at = pose * Transform3D(Basis(Vector3.RIGHT, -atan2(spot.run, spot.rise)), along * 0.5 + Vector3(0, 0, 0.1))
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = at
	query.collision_mask = 7
	query.exclude = [ladder.get_rid()]
	if ignore_player:
		query.exclude = [ladder.get_rid(), ladder.player.get_rid()]
	if not space.intersect_shape(query, 1).is_empty():
		return "Something is in the way"
	var claimed: String = ladder.town.belongings.claim(at * AABB(box.size * -0.5, box.size)) if ladder.town.belongings else ""
	if claimed:
		return claimed
	if not ladder.fits(pose * ladder.local_stand(0.0, spot.form, spot.run, spot.rise)):
		return "No room to climb on"
	return ""

# Are the feet on something, and is a leaning ladder's top still against the house?
static func supported(ladder: Ladder, spot: Dictionary, leaning := true) -> bool:
	var pose: Transform3D = spot.pose
	var space := ladder.player.get_world_3d().direct_space_state
	var exclude: Array[RID] = [ladder.player.get_rid(), ladder.get_rid()]
	var deep: Array = [Art.STEP_SPREAD, -Art.STEP_SPREAD] if spot.form == Ladder.Form.STEP else [0.0]
	for x: float in [-Art.HALF, Art.HALF]:
		for z: float in deep:
			var foot := pose * Vector3(x, 0, z)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.12,
					foot + Vector3.DOWN * 0.08, 3, exclude))
			if hit.is_empty() or hit.normal.y < 0.99:
				return false
	if spot.form != Ladder.Form.LEAN or not leaning:
		return true
	for x: float in [-Art.HALF, 0.0, Art.HALF]:
		var from := pose * Vector3(x, spot.rise, -spot.run + 0.2)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - pose.basis.z * 0.45, 3, exclude))
		if hit and _building(hit.collider):
			return true
	return false
