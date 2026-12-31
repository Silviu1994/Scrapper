extends Node

# The left click with a loose part in the hands. The part is set down at once, in the line, at the
# spot it will come to rest, so a map change, a reload or quitting can't lose or double it. What flies
# there is only its art: the body stays stowed until the art arrives.
const Surface := preload("res://scripts/player/support_surface.gd")
const Platform := preload("res://scripts/sites/platform.gd")
const RoofSlide := preload("res://scripts/player/roof_slide.gd")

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
const SETTLE := 0.3 # The least seconds from where it struck to where it lies,
const SLIDE := 4.0 # and the fastest it slides there, in metres a second.
const FAST := 5.0 # The fastest a falling part travels over the ground,
const DIP := 1.0 # how fast it may be heading down as it leaves an eave,
const LEAVE := 0.5 # and how far beyond that it comes down, at least.
const BEND := 1.0 # A spot this much farther than where it would strike bends the whole arc to it,
const BEND_MOST := 5.0 # but no farther than this.
const TURN := 0.7 # Radians it turns on the way.
const SEARCH := 30.0 # How far from where it struck a free spot is looked for,
const BACK := 2.0 # and how far back the way it came.
const RING := 0.4 # The spacing of the places tried, twice that farther out than
const CLOSE := 4.0 # this, which is also as far as a second try from higher up looks.
const TRIES := 150 # Overlap questions in one search,
const GLANCES := 800 # and places whose ground is asked for,
const ASIDE := 1.5 # A metre to the side counts as this many further on,
const AGAIN := 2.5 # and a metre back as this many.
const ROOM_FRAMES := 12 # The key bar asks for room this often, in physics frames.
const GAP := 0.005
const EDGE := 0.2 # Kept clear along the inside of the fence.
const NO_ROOM := "No room to throw   /   Step back"
const NOWHERE := "Nowhere for it to land   /   Aim elsewhere"
# The truck, seen from the ramp: nothing lands under it, on its ramp or beside its wheels.
const TRUCK_SIDE := 3.4
const RAMP_END := -4.6
const CAB_LONG := 4.5
const DOORWAY := AABB(Vector3(-2.1, -0.2, -0.35), Vector3(4.2, 0.6, 0.85)) # Where the ramp closes.
# Looking at the lowered rollers or the Compactor's trough, this near to them and no farther off than
# the part flies plus EXTRA, the arc is bent into them.
const AIM_MARGIN := 0.4
const AIM_HIGHER := 0.45 # Above them: a level look over the rollers from the ground counts.
const EXTRA := 1.0
const RISE := 0.35 # The bent arc peaks this far over its higher end, and higher from farther off.
const RISE_PER_METRE := 0.08
const BED := AABB(Vector3(0.1, -0.2, -1.04), Vector3(2.45, 0.2, 2.08)) # In the Recycler's frame.
const BED_TARGET := Rect2(0.7, -0.4, 1.1, 0.8) # X and Z where a bent arc may end.
const MOUTH := AABB(Vector3(-1.0, 0.0, -0.58), Vector3(2.0, 0.54, 1.16)) # In the Compactor's frame.
const MOUTH_TARGET := Rect2(-0.6, -0.25, 1.2, 0.5)
const UNDER_ROLLERS := AABB(Vector3(-0.1, -1.4, -1.1), Vector3(2.6, 1.3, 2.2)) # In the Recycler's frame.

var tool: SalvageTool
var yard := Rect2() # World X and Z inside the plot's fence. Nothing lands past it.
var flights: Array[Dictionary] = []
var _asked := 0 # Overlap questions so far.
var _room := false
var _room_held := ""
var _room_asked := 0
static var _places: Array[Vector2] = [] # Sideways and onward from where it struck, the best first.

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
	var plan := _plan(part, path)
	if plan.is_empty() or not line.drop_at(plan.spot.point):
		town.notice.emit(NOWHERE)
		return false
	var mover := Geo.group(town, Vector3.ZERO, "Thrown")
	mover.global_transform = part.bundle.global_transform
	var start := mover.global_transform
	part.bundle.reparent(mover, false)
	part.bundle.transform = Transform3D.IDENTITY
	part.global_position = plan.spot.point
	var lie: Basis = plan.spot.basis
	if plan.at_rollers:
		# It comes in lengthwise.
		var box := (part.shape.shape as BoxShape3D).size
		var along := town.scrapper.global_basis.x
		lie = Basis(Vector3.UP, atan2(along.x, along.z) + (PI / 2 if box.x > box.z else 0.0))
	plan.merge({"part": part, "id": part.id, "mover": mover, "start": start, "lie": lie, "time": 0.0})
	flights.append(plan)
	town.cue.emit("pickup")
	town.notice.emit("")
	tool.clear_focus()
	return true

# Where it will lie and the way there: the arc, then "tail", gone along no faster than SLIDE.
func _plan(part: ScrapComponent, path: Dictionary) -> Dictionary:
	var line := tool.town.line
	var points: Array = path.points
	var impact: Vector3 = points.back()
	var normal: Vector3 = path.hit.get("normal", Vector3.UP)
	var struck: Object = path.hit.get("collider")
	var at_rollers := struck != null and _rollers(struck, impact)
	var at_press := struck != null and _press(struck, impact)
	var taken: bool = (at_press and line.waste_destination(part.id) == "Compactor"
			or at_rollers and not line.shredding and not line.is_valuable(part.id)
			and line.waste_destination(part.id).is_empty() and line.storage_blocker(part.id).is_empty())
	var prefer: Vector3 = path.ahead
	if at_rollers:
		prefer = tool.town.scrapper.global_basis.x
	elif path.hit and absf(normal.y) < 0.5:
		prefer = -prefer
	var from := impact + normal * 0.1 + Vector3.UP * 0.3
	var slide := {}
	if not at_rollers and not at_press and path.hit:
		slide = RoofSlide.way_off(line.catalog, points, normal, path.ahead,
				func(a: Vector3, b: Vector3) -> bool: return _ray(a, b, part).is_empty())
	if slide:
		points = points.slice(0, slide.upto)
		prefer = slide.out
		from = slide.tail.back() + prefer * 0.6
	var spot := _find(part, from, prefer)
	if spot.is_empty():
		return {}
	var end: Vector3 = spot.point
	var over := Vector3(end.x, spot.from.y, end.z)
	var tail: Array = []
	var fall := {}
	if slide:
		tail = slide.tail
		fall = _off_the_edge(part, tail, end, slide.out)
		if fall.is_empty():
			tail = tail + [spot.from, over, end]
	elif not taken:
		var bent := _bend(part, points[0], impact, end, path.ahead)
		var lifted := impact + Vector3.UP * 0.15
		if bent:
			points = bent
		elif impact.y - end.y < 0.3 and _ray(lifted, end + Vector3.UP * 0.15, part).is_empty():
			tail = [end]
		else:
			# Down off a wall it simply falls; over something low it is lobbed.
			var up := _lob(lifted, end).y
			fall = _fall(part, lifted, end, Vector3.ZERO, [0.0, up] if impact.y - end.y >= 0.3 else [up, up * 1.5])
			if fall.is_empty():
				tail = [spot.from, over, end]
	return {"points": points, "tail": tail, "fall": fall, "spot": spot, "prefer": prefer, "taken": taken,
			"at_rollers": at_rollers, "at_press": at_press}

# The fall from the eave. Where a lower roof is in the way, it slides on over that and falls from its
# edge: those places are added to "tail".
func _off_the_edge(part: ScrapComponent, tail: Array, end: Vector3, out: Vector3) -> Dictionary:
	for i in 14:
		var fall := _fall(part, tail.back(), end, out, [-DIP, 0.0])
		if fall:
			return fall
		var here: Vector3 = tail.back()
		var next := here + out * 0.25
		var under := _ray(next + Vector3.UP * 0.3, next + Vector3.DOWN * 1.2, part)
		next.y = minf(here.y, under.position.y + RoofSlide.OVER) if under else here.y - 0.1
		if _ray(here, next, part):
			break
		tail.append(next)
	return {}

# One arc under gravity, leaving with one of these upward speeds, to the place or, where that is too
# far for FAST, part of the way there, the rest slid. {"from", "velocity", "time", "land"}, or {}
# where something is in the way. "out" is the way it has to leave, or none.
func _fall(part: ScrapComponent, from: Vector3, end: Vector3, out: Vector3, ups: Array) -> Dictionary:
	for up: float in ups:
		var under := up * up + 2.0 * GRAVITY * (from.y - end.y)
		if under < 0.0:
			continue
		var time := (up + sqrt(under)) / GRAVITY
		var flat := Vector3(end.x - from.x, 0, end.z - from.z)
		if out and flat.dot(out) < LEAVE:
			flat += out * (LEAVE - flat.dot(out))
		flat = flat.limit_length(FAST * time)
		var land := Vector3(from.x + flat.x, end.y, from.z + flat.z)
		var velocity := flat / time + Vector3.UP * up
		var last := from
		var clear := true
		for i in range(1, ceili(time / 0.08) + 1):
			var t := minf(i * 0.08, time)
			var point := from + velocity * t + Vector3.DOWN * GRAVITY * t * t * 0.5
			var hit := _ray(last, point, part)
			if not _inside(point) or hit and hit.position.distance_to(land) > 0.3:
				clear = false
				break
			last = point
		if clear and (land.distance_to(end) < 0.3
				or _ray(land + Vector3.UP * 0.15, end + Vector3.UP * 0.15, part).is_empty()):
			return {"from": from, "velocity": velocity, "time": time, "land": land}
	return {}

# The arc that goes straight to a spot well away from where it would have struck, or nothing where
# that is behind the player or something is in the way.
func _bend(part: ScrapComponent, start: Vector3, impact: Vector3, end: Vector3, ahead: Vector3) -> Array:
	var off := impact.distance_to(end)
	if off < BEND or off > BEND_MOST or (end - start).dot(ahead) <= 0.0:
		return []
	var target := end + Vector3.UP * 0.05
	var velocity := _lob(start, target)
	var time := velocity.y / GRAVITY + sqrt(2.0 * maxf(0.0, start.y + velocity.y * velocity.y / (2.0 * GRAVITY) - target.y) / GRAVITY)
	var points: Array = [start]
	for i in range(1, ceili(time / STEP) + 1):
		var t := minf(i * STEP, time)
		var point := start + velocity * t + Vector3.DOWN * GRAVITY * t * t * 0.5
		var hit := _ray(points.back(), point, part)
		if not _inside(point) or hit and hit.position.distance_to(target) > 0.3:
			return []
		points.append(point)
	return points

# The speed of an arc from one point that comes down on another.
func _lob(start: Vector3, target: Vector3) -> Vector3:
	var over := target - start
	var peak := maxf(start.y, target.y) + RISE + RISE_PER_METRE * Vector2(over.x, over.z).length()
	var up := sqrt(2.0 * GRAVITY * (peak - start.y))
	var time := up / GRAVITY + sqrt(2.0 * (peak - target.y) / GRAVITY)
	return Vector3(over.x / time, up, over.z / time)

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
	var press := town.compactor
	if not found.is_finite() and press and town.line.waste_destination(part.id) == "Compactor":
		found = _aimed_at(part, press, MOUTH, MOUTH_TARGET, within)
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

# Would a click throw what is in the hands? Asked a few times a second.
func ready_to_throw() -> bool:
	var held := tool.town.line.held
	var now := Engine.get_physics_frames()
	if held != _room_held or now - _room_asked >= ROOM_FRAMES:
		_room_held = held
		_room_asked = now
		_room = held != "" and not _release(tool.town.parts[held]).is_empty()
	return _room

# Where it leaves the hands, which way, and where a bent arc ends. Empty without room to let go.
func _release(part: ScrapComponent) -> Dictionary:
	var eyes := tool.eyes
	var origin := eyes.global_position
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
	return {"start": start, "ahead": ahead, "target": target}

# The points of the arc every STEP, and what it struck. Empty without room to let go.
func _path(part: ScrapComponent) -> Dictionary:
	var release := _release(part)
	if release.is_empty():
		return {}
	var eyes := tool.eyes
	var look := -eyes.global_basis.z
	var ahead: Vector3 = release.ahead
	var start: Vector3 = release.start
	var target: Vector3 = release.target
	var reach := _distance(part) - AHEAD
	# The speed that lands it there, from where the hands are over the feet.
	var high := eyes.position.y - BELOW
	var speed := sqrt(GRAVITY * reach * reach / (2.0 * pow(cos(LOFT), 2) * (high + reach * tan(LOFT))))
	var pitch := clampf(asin(clampf(look.y, -1.0, 1.0)) + LOFT, LOWEST, HIGHEST)
	var velocity := (ahead * cos(pitch) + Vector3.UP * sin(pitch)) * speed
	if target.is_finite():
		velocity = _lob(start, target)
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

# Only what comes down in the trough goes in, not on the ram's housing or the bin.
func _press(collider: Object, point: Vector3) -> bool:
	var press := tool.town.compactor
	return press != null and collider == press and absf(press.to_local(point).x) < Compactor.END + 0.08

# The best free, level place from where it struck: {"point", "basis", "shelf", "bounds", "from"},
# or {}. Places further on the way it is going, and close to that line, come first.
func _find(part: ScrapComponent, from: Vector3, prefer: Vector3) -> Dictionary:
	var space := part.get_world_3d().direct_space_state
	# Struck from under something, as under the cart's deck: a ray that starts in or on a body goes
	# nowhere, so the search starts above it.
	var ball := SphereShape3D.new()
	ball.radius = 0.03
	var inside := PhysicsShapeQueryParameters3D.new()
	inside.shape = ball
	inside.collision_mask = 3
	inside.exclude = [part.get_rid()]
	inside.transform.origin = from
	for lift in 20:
		if space.intersect_shape(inside, 1).is_empty():
			break
		inside.transform.origin += Vector3.UP * 0.15
	from = inside.transform.origin
	# Struck down among walls, as in the cart's bin, the search goes again from higher up, under
	# whatever roof there is.
	for height: float in [0.0, 0.8, 1.6]:
		var start := from + Vector3.UP * height
		if height and _ray(from, start, part):
			break
		var spot := _around(space, part, start, prefer, CLOSE if height else SEARCH)
		if spot:
			spot.from = start
			return spot
	return {}

static func _order() -> Array[Vector2]:
	if _places.is_empty():
		var wide := int(SEARCH / RING)
		for x in range(-wide, wide + 1):
			for z in range(-int(BACK / RING), wide + 1):
				var at := Vector2(x, z) * RING
				if at.length() <= CLOSE or x % 2 == 0 and z % 2 == 0:
					_places.append(at)
		var cost := func(at: Vector2) -> float: return absf(at.x) * ASIDE + (at.y if at.y >= 0 else -at.y * AGAIN)
		_places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return cost.call(a) < cost.call(b))
	return _places

func _around(space: PhysicsDirectSpaceState3D, part: ScrapComponent, from: Vector3, prefer: Vector3,
		far: float) -> Dictionary:
	var onward := Vector3(prefer.x, 0, prefer.z).normalized()
	var aside := onward.cross(Vector3.UP)
	var yaw := atan2(onward.x, onward.z)
	# Grown by what a part covers either way round, or where it lies askew by what it always covers.
	var size := (part.shape.shape as BoxShape3D).size
	var least := minf(size.x, size.z) * 0.5
	var square := minf(absf(onward.x), absf(onward.z)) < 0.01
	var taken: Array = [[], []]
	var lying := _taken(part)
	for quarter in 2:
		var turned := Basis(Vector3.UP, yaw + quarter * PI / 2)
		var half := Vector2(absf(turned.x.x) * size.x + absf(turned.z.x) * size.z,
				absf(turned.x.z) * size.x + absf(turned.z.z) * size.z) * 0.5 if square else Vector2(least, least)
		for rect in lying:
			taken[quarter].append(rect.grow_individual(half.x, half.y, half.x, half.y))
	var glances := 0
	var asked := _asked
	var share := 1 if far == SEARCH else 4 # A second try gets less.
	for at: Vector2 in _order():
		var over := from + aside * at.x + onward * at.y
		if at.length() > far or not _inside(over):
			continue
		var flat := Vector2(over.x, over.z)
		var ways: Array[int] = []
		for quarter in 2:
			if not _covered(taken[quarter], flat):
				ways.append(quarter)
		if ways.is_empty():
			continue
		glances += 1
		if glances > GLANCES / share or _asked - asked >= TRIES / share:
			break
		var floor_hit := _ray(over, Vector3(over.x, -1.0, over.z), part)
		if floor_hit.is_empty() or not _holds(floor_hit) or at != Vector2.ZERO and _ray(from, over, part):
			continue
		for quarter in ways:
			var spot := _rest(space, part, floor_hit, Basis(Vector3.UP, yaw + quarter * PI / 2))
			if spot:
				return spot
	return {}

static func _covered(rects: Array, point: Vector2) -> bool:
	for rect: Rect2 in rects:
		if rect.has_point(point):
			return true
	return false

# Where the ground is already covered by what lies or will lie there: known without asking the
# world, so a full yard costs little.
func _taken(part: ScrapComponent) -> Array[Rect2]:
	var town := tool.town
	var found: Array[Rect2] = []
	var boxes: Array[AABB] = []
	for id: String in town.line.dropped:
		var other: ScrapComponent = town.parts.get(id)
		if other and other != part and other.visible and other.collision_layer:
			var size := (other.shape.shape as BoxShape3D).size
			boxes.append(other.shape.global_transform * AABB(size * -0.5, size))
	for flight: Dictionary in flights:
		if flight.part != part:
			boxes.append(flight.spot.bounds)
	for box in boxes:
		if box.get_center().y < 1.0:
			found.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	return found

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
	var bounds := Transform3D(turn, middle) * AABB(-size * 0.5, size)
	# The ground under the lowered rollers is no place for a part: it would be in the way of their legs.
	var scrapper := tool.town.scrapper
	if scrapper and scrapper.is_down() and (scrapper.global_transform * UNDER_ROLLERS).intersects(bounds):
		return {}
	# A sheet on its way in would end up in the closing ramp.
	var crawler := tool.town.crawler
	if crawler.ramp.goal > 0.0 and (crawler.global_transform * DOORWAY).intersects(bounds):
		return {}
	# Nor does a part come to lie on a place that waits for one of the player's own things.
	if tool.town.belongings and tool.town.belongings.claim(bounds):
		return {}
	for other: Dictionary in flights:
		if other.part != part and bounds.intersects(other.spot.bounds):
			return {}
	var shape := BoxShape3D.new()
	shape.size = size + Vector3(0.02, -0.004, 0.02)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 7
	query.transform = Transform3D(turn, middle + Vector3.UP * 0.002)
	query.exclude = [part.get_rid()]
	_asked += 1
	if not space.intersect_shape(query, 1).is_empty():
		return {}
	for x: float in [-0.48, 0.48]:
		for z: float in [-0.48, 0.48]:
			var corner := floor_point + turn * Vector3(size.x * x, 0, size.z * z)
			var under := _ray(corner + Vector3.UP * 0.05, corner + Vector3.DOWN * 0.05, part)
			if under.is_empty() or absf(under.position.y - floor_point.y) > 0.02 or not _holds(under):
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
		var points: Array = flight.points
		# Struck as it left the hands, it still takes that long to leave them.
		var shown := clampf((points.size() - 1) * STEP, HAND_OFF, LONGEST)
		var way: Array = [points.back()] + flight.tail
		var long := 0.0
		for i in flight.tail.size():
			long += (way[i] as Vector3).distance_to(way[i + 1])
		var fall: Dictionary = flight.fall
		var air: float = fall.get("time", 0.0)
		var skid: float = (fall.land as Vector3).distance_to(flight.spot.point) / SLIDE if fall else 0.0
		var sliding: float = long / SLIDE if fall or long == 0.0 else maxf(long / SLIDE, SETTLE)
		if flight.time >= shown + sliding + air + skid:
			_arrive(flight)
			continue
		var rest := Transform3D(flight.lie, flight.spot.point)
		var u := minf(flight.time / (shown + minf(sliding + air, SETTLE)), 1.0)
		var mover: Node3D = flight.mover
		var at: Vector3 = way.back()
		if flight.time < shown:
			var index: float = flight.time / shown * (points.size() - 1)
			var i := clampi(int(index), 0, maxi(points.size() - 2, 0))
			at = (points[i] as Vector3).lerp(points[mini(i + 1, points.size() - 1)], index - i)
		elif flight.time < shown + sliding:
			var gone: float = (flight.time - shown) * SLIDE if fall else (flight.time - shown) / sliding * long
			for i in flight.tail.size():
				var leg := (way[i] as Vector3).distance_to(way[i + 1])
				if gone <= leg:
					at = (way[i] as Vector3).lerp(way[i + 1], gone / maxf(leg, 0.001))
					break
				gone -= leg
		elif fall:
			var t: float = flight.time - shown - sliding
			if t < air:
				at = fall.from + fall.velocity * t + Vector3.DOWN * GRAVITY * t * t * 0.5
			else:
				at = (fall.land as Vector3).lerp(flight.spot.point, (t - air) / skid)
		var turning := rest
		turning.basis = Basis(Vector3.UP, TURN * (1.0 - u)) * Basis(Vector3.RIGHT, sin(u * PI) * 0.25) * rest.basis
		var pose: Transform3D = (flight.start as Transform3D).interpolate_with(turning, smoothstep(0.0, 1.0, u))
		pose.origin = (flight.start as Transform3D).origin.lerp(at, minf(flight.time / HAND_OFF, 1.0))
		mover.global_transform = pose

func _arrive(flight: Dictionary) -> void:
	var town := tool.town
	var line := town.line
	var part: ScrapComponent = flight.part
	var id: String = flight.id
	flights.erase(flight)
	part.bundle.reparent(part, false)
	part.bundle.transform = Transform3D.IDENTITY
	flight.mover.queue_free()
	var material: String = part.data.get("material", "metal")
	if flight.taken and flight.at_press and line.compact_dropped(id):
		town.compactor.take(part)
		town.cue.emit("deposit")
		town.notice.emit("%s %s" % [material.capitalize(), "crushed" if material in ["ceramic", "glass"] else "pressed"])
		return
	if flight.at_rollers:
		if flight.taken and line.feed_dropped(id):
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
		var again := _find(part, spot.from, flight.prefer)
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
