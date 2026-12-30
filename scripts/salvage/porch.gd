extends RefCounted

# The porch of a home, timber under an iron roof: what stands at the front door of a lined house. It is never saved.
# It follows from the fittings, and a plain steel frame gets none. Local Y 0 is the house floor.
const DOOR_WIDE := 2.0
const BACK := 0.3 # The deck starts this far from the frame line, clear of the wall.
const FRONT := 2.3 # And ends here, beyond the swing of the door.
const BOARDS := 0.04
const NEAR := 1.25 # From the middle of the door to the posts beside the steps.
const FAR := 3.6 # And to the post at the sitting end.
const SHORTEST := 0.8 # Less room than this beside the door gets no sitting end.
const LIP := 0.1 # Deck beyond the posts.
const STEPS_WIDE := 2.36

# Where the first front door is, in metres from the middle of the house, or INF.
static func door_at(fittings: Dictionary, bays: Vector2i) -> float:
	if fittings.has("lining"):
		for index in bays.x * BuildingModules.FRAME_CELL:
			if fittings.get("front:%d:0" % index, "") == "single_door":
				return index + DOOR_WIDE * 0.5 - bays.x * BuildingModules.FRAME_CELL * 0.5
	return INF

# {} without a porch, or the middle of the door, the posts from left to right and the deck.
static func plan(fittings: Dictionary, bays: Vector2i) -> Dictionary:
	var door := door_at(fittings, bays)
	if not is_finite(door):
		return {}
	var half := Vector2(bays) * BuildingModules.FRAME_CELL * 0.5
	# The sitting end goes where there is more wall.
	var side := 1.0 if door <= 0.001 else -1.0
	var posts: Array[float] = [door - side * NEAR, door + side * NEAR]
	var reach := minf(FAR, half.x - side * door)
	if reach - NEAR >= SHORTEST:
		posts.append(door + side * reach)
	posts.sort()
	var from: float = posts[0] - LIP
	return {"door": door, "side": side, "posts": posts,
			"deck": Rect2(from, half.y + BACK, posts[-1] + LIP - from, FRONT - BACK)}

const POST := 0.11
const POST_AT := 2.2 # From the frame line to the middle of the posts.
const EAVE_HEIGHT := 2.44 # Underside of the little roof over the posts. It rises to the wall.
const PITCH := 12.5
const ROOF_FROM := 0.32
const ROOF_TO := 2.55
const ROOF_THICK := 0.07 # Of the timber frame.
const SHEET_DEEP := 0.055 # Of the iron on it, ribs and all.
const ROOF_LIP := 0.25
const BEAM := Vector2(0.14, 0.06) # Tall, deep. It runs across the front of the posts.
const BEAM_GAP := 0.025 # From the roof underside at the posts to the top of the beam.
const CLEAT := 0.03 # Blocks behind the beam that the roof is screwed up through.
const CLEAT_LENGTH := 0.14 # Reaches past the back face of the beam.
const DOOR_TALL := 2.25 # The door has to swing under the porch roof. A light fills the rest.
const RAIL_TOP := 0.95
const RAIL_LOW := 0.1
const RAIL_THICK := 0.07
const MAILBOX := Vector3(0.26, 0.34, 0.13)
const MAT := Vector3(1.0, 0.55, 0.012)
const SKIN := (BuildingModules.POST + BuildingModules.SKIN * 0.5) * 0.5 # Middle of the wall sheets.

# Adds the parts, outermost first. They mount before the walls, which wait for them in hold().
static func attach(recipe: ModularBuilding, fittings: Dictionary, bays: Vector2i, finish := {}) -> void:
	var porch := plan(fittings, bays)
	if not porch:
		return
	var wall := bays.y * BuildingModules.FRAME_CELL * 0.5
	var door: float = porch.door
	var posts: Array = porch.posts
	var roofs := _roof(recipe, posts, wall, finish)
	_add(recipe, "porch_head", "Light over the front door", Vector3(DOOR_WIDE, BuildingModules.HEIGHT - DOOR_TALL - 0.01, 0.08),
			Vector3(door, (BuildingModules.HEIGHT + DOOR_TALL + 0.01) * 0.5, wall + SKIN), Vector3.ZERO,
			[Vector2(-0.93, -0.25), Vector2(0.93, -0.25)], [])
	var length: float = posts[-1] - posts[0] + 0.3
	var middle: float = (posts[0] + posts[-1]) * 0.5
	var joints := posts.map(func(x: float) -> Vector2: return Vector2(x - middle, 0))
	_add(recipe, "porch_beam", "Porch beam", Vector3(length, BEAM.x, BEAM.y),
			Vector3(middle, EAVE_HEIGHT - BEAM_GAP - BEAM.x * 0.5, wall + POST_AT + (POST + BEAM.y) * 0.5),
			Vector3.ZERO, joints, roofs)
	recipe.parts.back().cleats = _roof_screws(posts).map(func(x: float) -> float: return x - middle)
	var rails := _railings(recipe, porch, wall)
	var box_post: float = door + porch.side * NEAR
	_add(recipe, "porch_mailbox", "Mailbox", MAILBOX,
			Vector3(box_post, 1.2, wall + POST_AT + (POST + MAILBOX.z) * 0.5), Vector3.ZERO, [], [])
	for i in posts.size():
		var holds: Array = ["porch_beam"]
		for key: String in rails:
			if posts[i] in rails[key]:
				holds.append(key)
		if is_equal_approx(posts[i], box_post):
			holds.append("porch_mailbox")
		var tall := EAVE_HEIGHT - 0.015
		_add(recipe, "porch_post_%d" % i, "Porch post %d" % (i + 1), Vector3(POST, tall, POST),
				Vector3(posts[i], tall * 0.5, wall + POST_AT), Vector3.ZERO,
				[Vector2(0, 0.24 - tall * 0.5), Vector2(0, 0.08 - tall * 0.5)], holds)
	_add(recipe, "porch_mat", "Doormat", MAT, Vector3(door, MAT.z * 0.5, wall + 0.75), Vector3(-90, 0, 0), [], [])
	recipe.parts.back().material = "fabric"
	_deck(recipe, porch)

static func _add(recipe: ModularBuilding, key: String, title: String, size: Vector3, center: Vector3,
		turn: Vector3, points: Array, requires: Array) -> void:
	var part := {"key": key, "title": title, "kind": "porch", "material": "wood", "size": size, "center": center,
			"rotation": turn, "requires": requires.duplicate(), "art": load("res://scripts/salvage/porch_art.gd")}
	if points.is_empty():
		part.freestanding = true
	else:
		part.connection = "screw"
		part.points = PackedVector2Array(points)
	recipe.parts.append(part)

# Where the roof is screwed up through the blocks on the beam, for each panel in turn.
static func _roof_screws(posts: Array) -> Array:
	var from: float = posts[0] - ROOF_LIP
	var wide: float = (posts[-1] + ROOF_LIP - from) * 0.5
	var result := []
	for i in 2:
		for side: int in [-1, 1]:
			result.append(from + wide * (i + 0.5) + side * (wide * 0.5 - 0.5))
	return result

# The cleats start at the sloped underside directly over the post line.
static func cleat_center(beam: Vector3) -> Vector3:
	var down := Vector3.DOWN.rotated(Vector3.RIGHT, deg_to_rad(PITCH))
	var top := Vector3(0, BEAM_GAP + beam.y * 0.5, -(POST + beam.z) * 0.5)
	return top + down * CLEAT * 0.5

# Two halves, as the main roof is built: a timber frame, hooked over the wall at the back and screwed
# from below to the beam, and an iron sheet screwed on top of it. Returns the frames, which carry it all.
static func _roof(recipe: ModularBuilding, posts: Array, wall: float, finish: Dictionary) -> Array:
	var from: float = posts[0] - ROOF_LIP
	var wide: float = (posts[-1] + ROOF_LIP - from) * 0.5
	var lean := deg_to_rad(PITCH)
	var out := (ROOF_FROM + ROOF_TO) * 0.5
	var long := (ROOF_TO - ROOF_FROM) / cos(lean)
	var up := Vector3(0, cos(lean), sin(lean))
	var under := Vector3(0, EAVE_HEIGHT + (POST_AT - out) * tan(lean), wall + out)
	var middle := under + up * ROOF_THICK * 0.5
	var screw_y := (POST_AT - out) / cos(lean)
	var screws := _roof_screws(posts)
	var art: Script = load("res://scripts/salvage/gable_roof_art.gd") # Loaded late: the gable roof asks for BuildingBlueprint, which asks for this.
	var pitch: float = art.RIB_PITCH
	var rib_deep: float = art.RIB_DEEP
	var sheet_area: float = art.Roof.SHEET_AREA
	var keys := []
	for i in 2:
		middle.x = from + wide * (i + 0.5)
		var iron := "porch_roof_%d" % i
		var ribs := PackedFloat32Array()
		for k in range(ceili((middle.x - wide * 0.5) / pitch - 0.001), ceili((middle.x + wide * 0.5) / pitch - 0.001)):
			ribs.append(k * pitch - middle.x)
		# Its own screws go between the ribs, into the same batten as the frame's.
		var points := [0, 1].map(func(j: int) -> Vector2:
			return Vector2((floorf(screws[i * 2 + j] / pitch) + 0.5) * pitch - middle.x, -screw_y))
		_add(recipe, iron, "Porch roof %d" % (i + 1), Vector3(wide, long, SHEET_DEEP),
				middle + up * (ROOF_THICK + SHEET_DEEP) * 0.5, Vector3(PITCH - 90, 0, 0), points, [])
		recipe.parts.back().merge({"material": "metal", "ribs": ribs, "seat_depth": rib_deep, "scrap": 1, "finish": finish,
				"scrap_yield": roundi(ScrapLine.SETTINGS.wall_scrap * wide * long / sheet_area)}, true)
		keys.append("porch_frame_%d" % i)
		_add(recipe, keys[i], "Porch roof frame %d" % (i + 1), Vector3(wide, long, ROOF_THICK),
				middle, Vector3(90 + PITCH, 0, 0), [Vector2(screws[i * 2] - middle.x, screw_y),
				Vector2(screws[i * 2 + 1] - middle.x, screw_y)], [iron])
		recipe.parts.back().seat_depth = -CLEAT
	return keys

# The railing at each end and the one along the sitting end. Returns the posts each is screwed to.
static func _railings(recipe: ModularBuilding, porch: Dictionary, wall: float) -> Dictionary:
	var posts: Array = porch.posts
	var y := (RAIL_TOP + RAIL_LOW) * 0.5
	var from := BACK # Siding may stand 10 cm out from the wall.
	var deep := POST_AT - POST * 0.5 - from
	var result := {}
	for i in 2:
		var key := "porch_rail_%s" % ["left", "right"][i]
		_rail(recipe, key, deep, Vector3(posts[-i], y, wall + from + deep * 0.5), [-90, 90][i])
		recipe.parts.back().at_wall = [1, -1][i] # Which end, along its own width, meets the wall.
		result[key] = [posts[-i]]
	if posts.size() > 2:
		var a: float = posts[1] if porch.side > 0 else posts[0]
		var b: float = posts[2] if porch.side > 0 else posts[1]
		_rail(recipe, "porch_rail_front", b - a - POST, Vector3((a + b) * 0.5, y, wall + POST_AT), 0)
		result.porch_rail_front = [a, b]
	return result

static func _rail(recipe: ModularBuilding, key: String, length: float, at: Vector3, yaw: int) -> void:
	var screw := Vector2(length * 0.5 - 0.09, (RAIL_TOP - RAIL_LOW) * 0.5 - 0.035)
	_add(recipe, key, "Porch railing", Vector3(length, RAIL_TOP - RAIL_LOW, RAIL_THICK), at, Vector3(0, yaw, 0),
			[Vector2(-screw.x, screw.y), screw], [])

# Two halves on the concrete. They stay until nothing stands on them.
static func _deck(recipe: ModularBuilding, porch: Dictionary) -> void:
	var deck: Rect2 = porch.deck
	var posts: Array = porch.posts
	var wide := deck.size.x * 0.5
	for i in 2:
		var x := deck.position.x + wide * (i + 0.5)
		var standing := []
		for j in posts.size():
			if absf(posts[j] - x) < (wide + POST) * 0.5:
				standing.append("porch_post_%d" % j)
		if absf(porch.door - x) < (wide + MAT.x) * 0.5:
			standing.append("porch_mat")
		var points := []
		for side: int in [-1, 1]:
			for end: int in [-1, 1]:
				points.append(Vector2(side * (wide * 0.5 - 0.25), end * 0.7))
		_add(recipe, "porch_deck_%d" % i, "Porch floor %d" % (i + 1), Vector3(wide, deck.size.y, BOARDS),
				Vector3(x, -BOARDS * 0.5, deck.get_center().y), Vector3(-90, 0, 0), points, standing)
		recipe.parts.back().deck = true

# The front siding waits for whatever leans on it, and the steel behind waits for the siding.
static func hold(recipe: ModularBuilding, fittings: Dictionary, bays: Vector2i) -> void:
	var porch := plan(fittings, bays)
	if not porch:
		return
	var leaning := recipe.parts.filter(func(part: Dictionary) -> bool:
		return part.key.begins_with("porch_frame") or part.has("at_wall"))
	for part: Dictionary in recipe.parts:
		if not part.key.begins_with("siding_front"):
			continue
		for other: Dictionary in leaning:
			var reach: float = other.size.z if other.has("at_wall") else other.size.x
			if absf(part.center.x - other.center.x) < (part.size.x + reach) * 0.5 - 0.001:
				part.requires = part.get("requires", []) + [other.key]
