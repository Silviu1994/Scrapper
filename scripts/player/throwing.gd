extends Node

# The left click with a loose part in the hands. The part is set down at once, in the line, at the
# spot it will come to rest, so a map change, a reload or quitting can't lose or double it. What flies
# there is only its art: the body stays stowed until the art arrives.
const Surface := preload("res://scripts/player/support_surface.gd")
const Platform := preload("res://scripts/sites/platform.gd")

# Metres from the player on level ground, looking level: the smallest parts go farthest.
const FAR := 5.0
const NEAR := 3.0
const SMALL_SIDE := 0.3 # The longest side that still goes FAR.
const LARGE_SIDE := 3.0 # And the one from which it goes only NEAR.
const LOFT := deg_to_rad(15.0) # The arc starts this far above the look.
const LOWEST := deg_to_rad(-70.0)
const HIGHEST := deg_to_rad(45.0)
const GRAVITY := 9.8
const AHEAD := 0.6 # The part leaves the hands this far out and this far under the eyes.
const BELOW := 0.3
const ROOM := 1.1 # Clear space needed in front, level with the eyes.
const STEP := 1.0 / 30.0
const LONGEST := 1.5 # Seconds in the air, shown faster when the way down is longer.
const HAND_OFF := 0.2 # Seconds from the pose in the hands to the path.
const SETTLE := 0.3 # Seconds from where it struck to where it lies.
const TURN := 0.7 # Radians it turns on the way.
const SEARCH := 8.0 # How far from where it struck a free spot is looked for.
const RING := 0.25
const GAP := 0.005
const EDGE := 0.2 # Kept clear along the inside of the fence.
const NO_ROOM := "No room to throw   /   Step back"
const NOWHERE := "Nowhere for it to land   /   Aim elsewhere"
# The truck, seen from the ramp: nothing lands under it, on its ramp or beside its wheels.
const TRUCK_SIDE := 3.4
const RAMP_END := -4.6
const CAB_LONG := 4.5
# Looking at the lowered rollers or the Burner's opening, this near to them and no farther off than
# the part flies plus EXTRA, the arc is bent into them.
const AIM_MARGIN := 0.4
const AIM_HIGHER := 0.45 # Above them: a level look over the rollers from the ground counts.
const EXTRA := 1.0
const RISE := 0.35 # The bent arc peaks this far over its higher end, and higher from farther off.
const RISE_PER_METRE := 0.08
const BED := AABB(Vector3(0.1, -0.2, -1.04), Vector3(2.45, 0.2, 2.08)) # In the Recycler's frame.
const BED_TARGET := Rect2(0.7, -0.4, 1.1, 0.8) # X and Z where a bent arc may end.
const MOUTH := AABB(Vector3(-0.9, 0.0, -0.6), Vector3(1.8, 0.54, 1.2)) # In the Burner's frame.
const MOUTH_TARGET := Rect2(-0.5, -0.25, 1.0, 0.5)
const UNDER_ROLLERS := AABB(Vector3(-0.1, -1.4, -1.1), Vector3(2.6, 1.3, 2.2)) # In the Recycler's frame.

var tool: SalvageTool
var yard := Rect2() # World X and Z inside the plot's fence. Nothing lands past it.
var flights: Array[Dictionary] = []

# True when it left the hands.
func launch() -> bool:
	var town := tool.town
	var line := town.line
	if line.held.is_empty():
		return false
	var part: ScrapComponent = town.parts[line.held]
	var path := _path(part)
	if path.is_empty():
		town.notice.emit(NO_ROOM)
		return false
	var box := (part.shape.shape as BoxShape3D).size
	var spot := _find(part, path, town.player.rotation.y + TURN * 0.35)
	if spot.is_empty() or not line.drop_at(spot.point):
		town.notice.emit(NOWHERE)
		return false
	var mover := Geo.group(town, Vector3.ZERO, "Thrown")
	mover.global_transform = part.bundle.global_transform
	var start := mover.global_transform
	part.bundle.reparent(mover, false)
	part.bundle.transform = Transform3D.IDENTITY
	part.global_position = spot.point
	var lie: Basis = spot.basis
	if path.hit and _rollers(path.hit.get("collider"), path.points.back()):
		# It comes in lengthwise.
		var along := town.scrapper.global_basis.x
		lie = Basis(Vector3.UP, atan2(along.x, along.z) + (PI / 2 if box.x > box.z else 0.0))
	flights.append({"part": part, "id": part.id, "mover": mover, "start": start, "path": path, "spot": spot,
			"lie": lie, "time": 0.0})
	town.cue.emit("pickup")
	town.notice.emit("")
	tool.clear_focus()
	return true

func _ray(from: Vector3, to: Vector3, part: ScrapComponent) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 3, [part.get_rid()])
	var player := tool.town.player
	if player.ladder:
		ray.exclude = ray.exclude + [player.ladder.get_rid()]
	return part.get_world_3d().direct_space_state.intersect_ray(ray)

# How far the part flies on level ground, by its longest side.
func _distance(part: ScrapComponent) -> float:
	var size := (part.shape.shape as BoxShape3D).size
	return remap(clampf(size[size.max_axis_index()], SMALL_SIDE, LARGE_SIDE), SMALL_SIDE, LARGE_SIDE, FAR, NEAR)

# Where a bent arc should end, or INF where the player aims at neither or stands too far off.
func _aimed(part: ScrapComponent) -> Vector3:
	var town := tool.town
	var within := _distance(part) + EXTRA
	var found := Vector3.INF
	if town.scrapper and town.scrapper.is_down():
		found = _aimed_at(part, town.scrapper, BED, BED_TARGET, within)
	var burner := town.crawler.get_node_or_null("Burner") as Node3D
	if not found.is_finite() and burner and town.line.waste_destination(part.id) == "Burner":
		found = _aimed_at(part, burner, MOUTH, MOUTH_TARGET, within)
	return found

# The look is at it when what is under the crosshair is near it, or when the look comes down past
# its top within the margin before it meets anything.
func _aimed_at(part: ScrapComponent, station: Node3D, box: AABB, target: Rect2, within: float) -> Vector3:
	var feet := station.to_local(tool.town.player.global_position)
	var gap := Vector2(feet.x - clampf(feet.x, box.position.x, box.end.x),
			feet.z - clampf(feet.z, box.position.z, box.end.z))
	if gap.length() > within:
		return Vector3.INF
	var eyes := tool.eyes.global_position
	var far := eyes - tool.eyes.global_basis.z * (within + 4.0)
	var hit := _ray(eyes, far, part)
	var from := station.to_local(eyes)
	var seen: Vector3 = station.to_local(hit.get("position", far))
	var near := box.grow(AIM_MARGIN)
	near.size.y += AIM_HIGHER - AIM_MARGIN
	var at := Vector3.INF
	if not hit.is_empty() and near.has_point(seen):
		at = seen
	var top := box.end.y
	if from.y > top and seen.y <= top:
		var down := from.lerp(seen, (from.y - top) / (from.y - seen.y))
		if near.has_point(down):
			at = down
	if not at.is_finite():
		return Vector3.INF
	return station.to_global(Vector3(clampf(at.x, target.position.x, target.end.x), top - 0.05,
			clampf(at.z, target.position.y, target.end.y)))

# The points of the arc every STEP, and what it struck. Empty without room to let go.
func _path(part: ScrapComponent) -> Dictionary:
	var eyes := tool.eyes
	var origin := eyes.global_position
	var look := -eyes.global_basis.z
	var ahead := Vector3(-eyes.global_basis.z.x, 0, -eyes.global_basis.z.z)
	# Looking straight up or down, the body still says where ahead is.
	ahead = ahead.normalized() if ahead.length() > 0.05 else -tool.town.player.global_basis.z
	var target := _aimed(part)
	var start := origin + ahead * AHEAD + Vector3.DOWN * BELOW
	if target.is_finite():
		# Crouched beside it, the hands still lift it over the edge.
		start.y = maxf(start.y, target.y + 0.2)
	elif _ray(origin, origin + ahead * ROOM, part):
		return {}
	if _ray(origin, start, part):
		return {}
	var reach := _distance(part) - AHEAD
	# The speed that lands it there, from where the hands are over the feet.
	var high := eyes.position.y - BELOW
	var speed := sqrt(GRAVITY * reach * reach / (2.0 * pow(cos(LOFT), 2) * (high + reach * tan(LOFT))))
	var pitch := clampf(asin(clampf(look.y, -1.0, 1.0)) + LOFT, LOWEST, HIGHEST)
	var velocity := (ahead * cos(pitch) + Vector3.UP * sin(pitch)) * speed
	if target.is_finite():
		var over := target - start
		var peak := maxf(start.y, target.y) + RISE + RISE_PER_METRE * Vector2(over.x, over.z).length()
		var up := sqrt(2.0 * GRAVITY * (peak - start.y))
		var time := up / GRAVITY + sqrt(2.0 * (peak - target.y) / GRAVITY)
		# A little past the target, so the arc is sure to strike.
		velocity = Vector3(over.x / time, up, over.z / time)
	var points: Array[Vector3] = [start]
	var hit := {}
	while hit.is_empty() and points.size() * STEP < 3.0:
		var from: Vector3 = points.back()
		var to := from + velocity * STEP + Vector3.DOWN * GRAVITY * STEP * STEP * 0.5
		velocity.y -= GRAVITY * STEP
		hit = _ray(from, to, part)
		var end: Vector3 = hit.position if hit else to
		if not _inside(end):
			# The fence holds it in, however high it flies.
			end = Vector3(clampf(end.x, yard.position.x + EDGE, yard.end.x - EDGE), end.y,
					clampf(end.z, yard.position.y + EDGE, yard.end.y - EDGE))
			hit = {"normal": (from - to).slide(Vector3.UP).normalized()}
		points.append(end)
	return {"points": points, "hit": hit, "ahead": ahead}

func _inside(point: Vector3) -> bool:
	return yard.grow(-EDGE * 0.5).has_point(Vector2(point.x, point.z))

func _rollers(collider: Object, point: Vector3) -> bool:
	var scrapper := tool.town.scrapper
	if not scrapper or collider != scrapper or not scrapper.is_down():
		return false
	var local := scrapper.to_local(point)
	return local.x > -0.1 and local.y > -0.1

func _burner(collider: Object) -> bool:
	return collider is Station and (collider as Station).title == "Burner"

# The nearest free, level place to where it struck: {"point", "basis", "shelf"}, or {}.
func _find(part: ScrapComponent, path: Dictionary, yaw: float) -> Dictionary:
	var hit: Dictionary = path.hit
	var impact: Vector3 = path.points.back()
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var prefer: Vector3 = path.ahead
	if hit and _rollers(hit.get("collider"), impact):
		prefer = tool.town.scrapper.global_basis.x
	elif hit and absf(normal.y) < 0.5:
		prefer = -prefer
	var from := impact + normal * 0.1 + Vector3.UP * 0.3
	var space := part.get_world_3d().direct_space_state
	var side := atan2(prefer.x, prefer.z)
	# Struck down among walls, as in the cart's bin, the search goes again from higher up, under
	# whatever roof there is.
	for height: float in [0.0, 0.8, 1.6]:
		var start := from + Vector3.UP * height
		if height and _ray(from, start, part):
			break
		var spot := _around(space, part, start, side, yaw)
		if spot:
			return spot
	return {}

func _around(space: PhysicsDirectSpaceState3D, part: ScrapComponent, from: Vector3, side: float, yaw: float) -> Dictionary:
	for ring in int(SEARCH / RING) + 1:
		for i in (12 if ring else 1):
			# The preferred way first, then further to either side of it.
			var angle := side + ceilf(i * 0.5) * TAU / 12.0 * (1 if i % 2 else -1)
			var over := from + Vector3(sin(angle), 0, cos(angle)) * ring * RING
			if ring and _ray(from, over, part):
				continue
			var floor_hit := _ray(over, Vector3(over.x, -1.0, over.z), part)
			if floor_hit.is_empty() or not _holds(floor_hit):
				continue
			for quarter in 2:
				var spot := _rest(space, part, floor_hit, Basis(Vector3.UP, yaw + quarter * PI / 2))
				if spot:
					return spot
	return {}

# May a part lie on what this ray found?
func _holds(hit: Dictionary) -> bool:
	if hit.normal.y < 0.999:
		return false
	var town := tool.town
	var point: Vector3 = hit.position
	var part := hit.collider as ScrapComponent
	if part:
		# The porch boards, the steel plates of a roof and the top of a standing object.
		return (part.is_deck() or part.roof_plate and not part.packed
				or Surface.under(hit) and part.data.get("map_symbol") != "vehicle")
	if hit.collider is Worktable:
		return Surface.under(hit)
	if hit.collider is Station or not hit.collider is StaticBody3D:
		return false
	var crawler := town.crawler
	var local := crawler.to_local(point)
	if absf(local.y) < 0.01 and crawler.is_floor(hit.collider):
		return true
	if absf(local.x) < TRUCK_SIDE and local.z > RAMP_END and local.z < crawler.front() + CAB_LONG:
		return false
	return absf(point.y) < 0.01 or hit.collider.is_in_group(Platform.GROUND)

# The part lying here, or {} where it would be in something or hang over an edge.
func _rest(space: PhysicsDirectSpaceState3D, part: ScrapComponent, floor_hit: Dictionary, turn: Basis) -> Dictionary:
	var size := (part.shape.shape as BoxShape3D).size
	var floor_point: Vector3 = floor_hit.position
	var middle := floor_point + Vector3.UP * (size.y * 0.5 + GAP)
	var point := middle - Vector3.UP * part.shape.position.y
	if not ScrapLine.valid_drop(point):
		return {}
	for x: float in [-0.48, 0.48]:
		for z: float in [-0.48, 0.48]:
			var corner := floor_point + turn * Vector3(size.x * x, 0, size.z * z)
			if not _inside(corner):
				return {}
			var under := _ray(corner + Vector3.UP * 0.05, corner + Vector3.DOWN * 0.05, part)
			if under.is_empty() or absf(under.position.y - floor_point.y) > 0.02 or not _holds(under):
				return {}
	var shape := BoxShape3D.new()
	shape.size = size + Vector3(0.02, -0.004, 0.02)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 7
	query.transform = Transform3D(turn, middle + Vector3.UP * 0.002)
	query.exclude = [part.get_rid()]
	if not space.intersect_shape(query, 1).is_empty():
		return {}
	var bounds := Transform3D(turn, middle) * AABB(-size * 0.5, size)
	# The ground under the lowered rollers is no place for a part: it would be in the way of their legs.
	var scrapper := tool.town.scrapper
	if scrapper and scrapper.is_down() and (scrapper.global_transform * UNDER_ROLLERS).intersects(bounds):
		return {}
	for other: Dictionary in flights:
		if other.part != part and bounds.intersects(other.spot.bounds):
			return {}
	var base := floor_hit.collider as CollisionObject3D
	var shelf := ""
	if base is Worktable:
		shelf = Worktable.ID
	elif base is ScrapComponent and not (base as ScrapComponent).is_deck() and not (base as ScrapComponent).roof_plate:
		shelf = (base as ScrapComponent).id
	return {"point": point, "basis": turn, "shelf": shelf, "bounds": bounds}

func _physics_process(delta: float) -> void:
	for flight: Dictionary in flights.duplicate():
		var part: ScrapComponent = flight.part if is_instance_valid(flight.part) else null
		# The plot editor or the fitter took it away, or it is somehow no longer lying there.
		if not part or not tool.town.line.dropped.has(flight.id):
			flights.erase(flight)
			flight.mover.queue_free()
			continue
		flight.time += delta
		var points: Array[Vector3] = flight.path.points
		var flown := (points.size() - 1) * STEP
		var shown := minf(flown, LONGEST)
		var struck: Object = flight.path.hit.get("collider") if is_instance_valid(flight.path.hit.get("collider")) else null
		var taken: bool = struck != null and (_rollers(struck, points.back()) or _burner(struck))
		var total := shown if taken else shown + SETTLE
		if flight.time >= total:
			_arrive(flight, struck)
			continue
		var spot: Dictionary = flight.spot
		var rest := Transform3D(flight.lie, spot.point)
		var u: float = flight.time / total
		var mover: Node3D = flight.mover
		var at: Vector3
		if flight.time < shown:
			var index: float = flight.time / shown * (points.size() - 1)
			var i := mini(int(index), points.size() - 2)
			at = points[i].lerp(points[i + 1], index - i)
		else:
			var v: float = (flight.time - shown) / SETTLE
			at = (points.back() as Vector3).lerp(spot.point, v) + Vector3.UP * sin(v * PI) * 0.12
		var turning := rest
		turning.basis = Basis(Vector3.UP, TURN * (1.0 - u)) * Basis(Vector3.RIGHT, sin(u * PI) * 0.25) * rest.basis
		var pose: Transform3D = (flight.start as Transform3D).interpolate_with(turning, smoothstep(0.0, 1.0, u))
		pose.origin = (flight.start as Transform3D).origin.lerp(at, minf(flight.time / HAND_OFF, 1.0))
		mover.global_transform = pose

func _arrive(flight: Dictionary, struck: Object) -> void:
	var town := tool.town
	var line := town.line
	var part: ScrapComponent = flight.part
	var id: String = flight.id
	flights.erase(flight)
	part.bundle.reparent(part, false)
	part.bundle.transform = Transform3D.IDENTITY
	flight.mover.queue_free()
	var material: String = part.data.get("material", "metal")
	if struck and _burner(struck) and line.burn_dropped(id):
		town.cue.emit("deposit")
		town.notice.emit("%s %s" % [material.capitalize(), "discarded" if material in ["ceramic", "glass"] else "burned"])
		return
	if struck and _rollers(struck, flight.path.points.back()):
		if line.feed_dropped(id):
			town._load_hopper(part)
			town.cue.emit("deposit")
			return
		if line.is_valuable(id):
			town.notice.emit("Keep intact   /   For the rack")
		elif line.shredding:
			town.notice.emit("The Recycler is busy")
		elif line.storage_blocker(id):
			town.notice.emit(line.storage_blocker(id))
	# Whatever came to stand or lie there meanwhile stays put, and this goes beside it.
	var spot: Dictionary = flight.spot
	var floor_hit := _ray(spot.point + Vector3.UP * 0.02, spot.point + Vector3.DOWN * 2.0, part)
	if floor_hit.is_empty() or _rest(part.get_world_3d().direct_space_state, part, floor_hit, spot.basis).is_empty():
		var again := _find(part, flight.path, spot.basis.get_euler().y)
		if again:
			spot = again
			line.dropped[id] = [spot.point.x, spot.point.y, spot.point.z]
	if spot.shelf:
		town._rest_on_shelf(id, spot.shelf)
	town._release(part, spot.point, spot.basis, not spot.shelf.is_empty())
	if part.get_parent() == town.crawler:
		part.basis = town.crawler.global_basis.inverse() * spot.basis
	part.linear_velocity = Vector3.ZERO
	part.angular_velocity = Vector3.ZERO
	town.cue.emit("thud_" + ("soft" if material == "fabric" else "wood" if material == "wood" else "metal" if material == "metal" else "hard"))
