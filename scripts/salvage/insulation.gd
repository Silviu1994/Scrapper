extends RefCounted

# Mineral wool in the outer walls of a lined house, one batt behind each lining panel.
# It pulls out by hand and only burns. It is worked out from the lining and never saved.
const Art := preload("res://scripts/salvage/insulation_art.gd")
const THICK := 0.09
# Metres out from the frame line to the back of a batt, just inside the braces of the sheets.
const BACK := 0.088
const BOTTOM := 0.03
const TOP := 2.855 # Under the top beams.
const POST_CLEAR := BuildingModules.POST * 0.5 + 0.005
# Wider than the hole in the lining, so that no wool shows round a window.
const MARGIN := 0.07

static func key_for(lining: String) -> String:
	return "insulation_" + lining.trim_prefix("lining_")

# `covers` names the lining panel over each wall slot. Call before the steel sheets are added.
static func attach(recipe: ModularBuilding, covers: Dictionary) -> void:
	var done := {}
	for slot: String in covers:
		var key: String = covers[slot]
		if done.has(key):
			continue
		var lining: Dictionary = recipe.parts.filter(func(part: Dictionary) -> bool: return part.key == key)[0]
		done[key] = _batt(lining, recipe.footprint)
		for other: String in covers:
			if covers[other] == key:
				done[key].slots.append(other)
		recipe.parts.append(done[key])

# The lining and wool cover the rear nuts. Any sheet removed opens the cavity from outside.
static func link_sheets(recipe: ModularBuilding) -> void:
	var batts := recipe.parts.filter(func(part: Dictionary) -> bool: return part.kind == "insulation")
	for part: Dictionary in recipe.parts:
		if part.kind != "wall" or not part.has("frame_slot"):
			continue
		for batt: Dictionary in batts:
			if part.frame_slot in batt.slots:
				part.inner_cover = [batt.behind, batt.key]
				batt.outer_sheets.append(part.key)

static func _batt(lining: Dictionary, footprint: Vector2) -> Dictionary:
	var turn := Basis(Vector3.UP, deg_to_rad(lining.rotation.y))
	var across: bool = absf(turn.x.x) > 0.5
	var axis := Vector3.RIGHT if across else Vector3.BACK
	var way := signf(turn.x.dot(axis))
	var length := footprint.x if across else footprint.y
	# Metres along the wall from its low end, kept clear of the corner posts.
	var middle: float = lining.center.dot(axis) + length * 0.5
	var from: float = maxf(middle - lining.size.x * 0.5, POST_CLEAR)
	var to: float = minf(middle + lining.size.x * 0.5, length - POST_CLEAR)
	var centre := (from + to) * 0.5
	# The lining faces into the room.
	var at: Vector3 = lining.center - turn.z * (BuildingModules.LINING_INSET + BACK - THICK * 0.5)
	at += axis * (centre - middle)
	at.y = (BOTTOM + TOP) * 0.5
	var size := Vector3(to - from, TOP - BOTTOM, THICK)
	var part := {
		"key": key_for(lining.key), "title": "Insulation", "kind": "insulation",
		"material": "fabric", "freestanding": true, "art": Art, "size": size, "center": at,
		"rotation": lining.rotation, "behind": lining.key, "outer_sheets": [], "slots": [],
		"spans": _spans(from, to, way, centre),
	}
	if lining.has("opening"):
		var hole: float = middle + way * lining.opening_x
		var left := maxf(hole - lining.opening.x * 0.5 - MARGIN, from + 0.015)
		var right := minf(hole + lining.opening.x * 0.5 + MARGIN, to - 0.015)
		part.opening = Vector2(right - left, lining.opening.y + MARGIN * 2.0)
		part.opening_x = way * ((left + right) * 0.5 - centre)
		part.opening_y = lining.center.y + lining.opening_y - at.y
	return part

# The stretches of a batt between the posts, in its own X.
static func _spans(from: float, to: float, way: float, centre: float) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var start := from
	var bay := float(BuildingModules.FRAME_CELL)
	var post := ceilf(from / bay) * bay
	while start < to:
		var end := minf(to, post - POST_CLEAR)
		if end - start > 0.05:
			var a := way * (start - centre)
			var b := way * (end - centre)
			spans.append(Vector2(minf(a, b), maxf(a, b)))
		start = post + POST_CLEAR
		post += bay
	return spans
