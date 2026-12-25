extends RefCounted

const Art := preload("res://scripts/salvage/rack_art.gd")
const DEPTH := 0.6
const POST := 0.04
const THICKNESS := 0.06
const ARM := 0.10
const OFFSET := Art.SETBACK + BuildingModules.SKIN * 0.25 + DEPTH * 0.5
const HARDWARE := {"diameter": 0.030, "height": 0.016, "target": 0.048}

# Store positions in millimetres. A 1 m usable bay has 1.04 m between
# upright centres, so adjoining bays can reuse a single steel side.
static func row(kind: String, pose: Transform3D, width := 1) -> Dictionary:
	var p := pose.origin * 1000
	return {"kind": kind, "width": width, "x": roundi(p.x), "y": roundi(p.y), "z": roundi(p.z),
		"turn": posmod(roundi(atan2(pose.basis.z.x, pose.basis.z.z) / (PI * 0.5)), 4)}

static func pose(item: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, item.turn * PI * 0.5), Vector3(item.x, item.y, item.z) / 1000)

static func size(item: Dictionary) -> Vector3:
	match item.kind:
		"rack_side": return Vector3(POST, 2, DEPTH)
		"bracket": return Vector3(0.05, ARM, DEPTH)
		_: return Vector3(item.width, THICKNESS, DEPTH)

static func add(rows: Dictionary, item: Dictionary) -> String:
	var i := 1
	while rows.has("storage/%d" % i):
		i += 1
	var id := "storage/%d" % i
	rows[id] = item
	return id

static func bracket(wall: Transform3D, side: int, height: float) -> Dictionary:
	var at := wall * Vector3(side * 0.5, 0, -OFFSET)
	at.y = height - THICKNESS - ARM * 0.5
	return row("bracket", Transform3D(wall.basis * Basis(Vector3.UP, PI), at))

static func plate(rows: Dictionary, left: String, right: String, width: int, height: float) -> Dictionary:
	var a := pose(rows[left])
	var b := pose(rows[right])
	var at := (a.origin + b.origin) * 0.5
	at.y = height - THICKNESS * 0.5
	var item := row("shelf", Transform3D(a.basis, at), width)
	item.left = left
	item.right = right
	return item

static func compatible(a: Dictionary, b: Dictionary, width: int) -> bool:
	if a.kind != b.kind or a.kind == "shelf" or a.turn != b.turn or a.y != b.y:
		return false
	var gap := float(width) + (POST if a.kind == "rack_side" else 0.0)
	return (pose(a) * Vector3(gap, 0, 0)).distance_to(pose(b).origin) < 0.002

static func mount(rows: Dictionary) -> Dictionary:
	var parts := {}
	for id: String in rows:
		var item: Dictionary = rows[id]
		var at := pose(item)
		var span := size(item)
		var points := PackedVector2Array()
		var title := ""
		match item.kind:
			"rack_side":
				title = "Rack side frame"
				points = PackedVector2Array([Vector2(0, -0.84), Vector2(0, 0.84)])
			"bracket":
				title = "Shelf bracket"
				points = PackedVector2Array([Vector2(0, -0.026), Vector2(0, 0.026)])
			"shelf":
				title = "%d m shelf plate" % item.width
				for side in [-1, 1]:
					for inset: float in [0.055, 0.145]:
						points.append(Vector2(side * (span.x * 0.5 - inset), 0))
		var connections: Array[String] = []
		connections.resize(points.size())
		connections.fill("bolt")
		parts[id] = {"object_id": "storage", "object_title": "Storage", "map_symbol": "shelving",
			"key": id.get_slice("/", 1), "title": title, "kind": item.kind, "storage": true,
			"origin": at.origin, "center": at.origin, "basis": at.basis, "approach": at.basis.z,
			"setback": Art.SETBACK if item.kind == "bracket" else 0.0,
			"size": span, "art": Art, "interior": "", "hardware": HARDWARE,
			"points": points, "connections": connections, "bolts": points.size(), "requires": [],
			"metal": item.width if item.kind == "shelf" else (2 if item.kind == "rack_side" else 1),
			"electronics": 0, "board_count": 0}
	for id: String in rows:
		var item: Dictionary = rows[id]
		if item.kind == "shelf":
			parts[item.left].requires.append(id)
			parts[item.right].requires.append(id)
	return parts

static func wall_supports(wall: Dictionary, item: Dictionary) -> bool:
	if item.kind != "bracket" or wall.kind != "wall" or not wall.has("frame_slot"):
		return false
	var at := pose(item)
	var local: Vector3 = wall.basis.inverse() * (at.origin - wall.center)
	return at.basis.z.dot(wall.basis.z) < -0.99 and absf(absf(local.x) - 0.5) < 0.002 and absf(local.z + OFFSET) < 0.002

# The bracket centres may also be the edges of a door or an empty slot.
# Check each metre behind the tray before bridging the two supports.
static func backed(parts: Dictionary, tray: Dictionary) -> bool:
	var at := pose(tray)
	for slot in tray.width:
		var point := at * Vector3(slot + 0.5 - tray.width * 0.5, 0, -OFFSET)
		var found := false
		for wall: Dictionary in parts.values():
			if wall.kind != "wall" or not wall.has("frame_slot") or at.basis.z.dot(wall.basis.z) > -0.99:
				continue
			if Vector2(point.x, point.z).distance_to(Vector2(wall.center.x, wall.center.z)) < 0.002:
				found = true
				break
		if not found:
			return false
	return true

static func link_walls(parts: Dictionary, rows: Dictionary) -> void:
	for wall: Dictionary in parts.values():
		if wall.kind != "wall" or not wall.has("frame_slot"):
			continue
		for old: String in wall.requires.duplicate():
			if old.begins_with("storage/"):
				wall.requires.erase(old)
		for id: String in rows:
			if wall_supports(wall, rows[id]):
				wall.requires.append(id)

static func valid(rows: Dictionary) -> bool:
	var used := {}
	for id in rows:
		var item: Variant = rows[id]
		if not id is String or not id.begins_with("storage/") or not id.trim_prefix("storage/").is_valid_int():
			return false
		if not item is Dictionary or not item.get("kind") in ["shelf", "rack_side", "bracket"]:
			return false
		for field in ["x", "y", "z", "turn", "width"]:
			if typeof(item.get(field)) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(item[field]) or item[field] != int(item[field]):
				return false
			item[field] = int(item[field])
		if item.turn < 0 or item.turn > 3 or item.width not in [1, 2] or not ScrapLine.valid_drop(pose(item).origin):
			return false
		var key := [item.x, item.y, item.z]
		if used.has(key):
			return false
		used[key] = true
		if item.kind == "rack_side" and item.y != 1000:
			return false
		if item.kind == "bracket" and (item.y < 90 or item.y > 2690 or (item.y + 110) % 100 != 0):
			return false
	for item: Dictionary in rows.values():
		if item.kind != "shelf":
			continue
		if not rows.has(item.get("left")) or not rows.has(item.get("right")):
			return false
		var a: Dictionary = rows[item.left]
		var b: Dictionary = rows[item.right]
		if not compatible(a, b, item.width) or a.turn != item.turn:
			return false
		if a.x + b.x != item.x * 2 or a.z + b.z != item.z * 2 or (item.y + 30) % 100 != 0:
			return false
		if a.kind == "bracket" and item.y != a.y + 80:
			return false
		if a.kind == "rack_side" and (item.y < 70 or item.y > 1870):
			return false
	return true
