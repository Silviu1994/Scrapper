extends RefCounted

# Inner walls and doors of a frame. A fitting "inner:x1:z1:x2:z2" runs in centimetres from the
# rear left corner. Its kind says what stands there and which way it faces: "+" is towards +X or +Z.
const KINDS := ["wall+", "wall-", "door+", "door-"]
const THICK := 0.1
const SKIRTING := BuildingModules.LINING_BOTTOM
const HEIGHT := BuildingModules.LINING_TOP - SKIRTING
const PIECE := 2.0 # Longest wall panel, so that one load is never too much to carry.

static func is_slot(slot: String) -> bool:
	return slot.begins_with("inner:")

static func valid(slot: String, kind: String, bays: Vector2i) -> bool:
	var fields := slot.split(":")
	if fields.size() != 5 or kind not in KINDS:
		return false
	for i in range(1, 5):
		if not fields[i].is_valid_int() or fields[i] != str(fields[i].to_int()):
			return false
	var from := Vector2i(fields[1].to_int(), fields[2].to_int())
	var to := Vector2i(fields[3].to_int(), fields[4].to_int())
	var inside := Rect2i(Vector2i.ZERO, bays * BuildingModules.FRAME_CELL * 100 + Vector2i.ONE)
	if not inside.has_point(from) or not inside.has_point(to):
		return false
	# Straight along one axis, from the lower end.
	return (from.x == to.x and from.y < to.y) or (from.y == to.y and from.x < to.x)

static func attach(recipe: ModularBuilding, modules: BuildingModules, slot: String, kind: String,
		bays: Vector2i, spans: Dictionary) -> void:
	var fields := slot.split(":")
	var from := Vector2(fields[1].to_int(), fields[2].to_int()) * 0.01
	var to := Vector2(fields[3].to_int(), fields[4].to_int()) * 0.01
	var along_z := is_equal_approx(from.x, to.x)
	var normal := (Vector3.RIGHT if along_z else Vector3.BACK) * (1.0 if kind.ends_with("+") else -1.0)
	var angle := rad_to_deg(Vector3.BACK.signed_angle_to(normal, Vector3.UP))
	var door := kind.begins_with("door")
	var length := from.distance_to(to)
	var pieces := 1 if door else ceili(length / PIECE - 0.001)
	var middle_of_house := Vector2(bays) * BuildingModules.FRAME_CELL * 0.5
	var name := slot.replace(":", "_")
	for i in pieces:
		var start := from.lerp(to, float(i) / pieces)
		var end := from.lerp(to, float(i + 1) / pieces)
		var at := (start + end) * 0.5 - middle_of_house
		var width := length / pieces
		var center := Vector3(at.x, SKIRTING + HEIGHT * 0.5, at.y)
		var part: Dictionary
		if door:
			part = modules.frame_door.duplicate(true)
			var hinge := -(width * 0.5 - 0.23)
			part.merge({"key": name, "title": "Inner door", "size": Vector3(width - 0.01, HEIGHT, 0.08),
					"points": PackedVector2Array([Vector2(hinge, 0.85), Vector2(hinge, -0.85)]),
					"inner_door": true}, true)
		else:
			part = {"key": "%s_%d" % [name, i], "title": "Inner wall", "kind": "lining", "material": "wood",
					"connection": "screw", "size": Vector3(width, HEIGHT, THICK), "two_sided": true,
					"points": BuildingModules.corner_screws(width * 0.5 - minf(0.22, width * 0.25), BuildingModules.SCREW_HEIGHTS, center.y)}
		part.center = center
		part.rotation = Vector3(0, angle, 0)
		if door and width >= 0.36:
			for module: Dictionary in modules.house_doorway(part, false, BuildingModules.LINING_TOP):
				recipe.parts.append(module)
				_stand_on_beams(module.key, start, end, along_z, bays, spans)
			continue
		if not door:
			_hold_jambs(recipe, part)
		var post := end + (Vector2.DOWN if along_z else Vector2.RIGHT) * BuildingModules.POST * 0.5
		# Where two walls end at one post, the first one boxes it in.
		if not door and _ends_at_post(end, along_z, bays) and not recipe.parts.any(
				func(other: Dictionary) -> bool: return other.has("post_at") and other.post_at.is_equal_approx(post)):
			part.post_at = post
			# Which end of the panel, along its own width, boxes in the post.
			var forward := Vector3(end.x - start.x, 0, end.y - start.y)
			part.post_cover = signf(forward.dot(Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(angle))))
		recipe.parts.append(part)
		_stand_on_beams(part.key, start, end, along_z, bays, spans)

# The side panels support a jamb where their edges meet. Either panel must wait for it.
static func _hold_jambs(recipe: ModularBuilding, panel: Dictionary) -> void:
	var axis := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(panel.rotation.y))
	for jamb: Dictionary in recipe.parts:
		if jamb.kind != "door_jamb" or jamb.exterior_door:
			continue
		var along := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(jamb.rotation.y))
		if absf(axis.dot(along)) < 0.99:
			continue
		var offset: Vector3 = panel.center - jamb.center
		var distance := absf(offset.dot(axis))
		offset.y = 0.0
		if offset.slide(axis).length() < 0.01 and absf(distance - (panel.size.x + jamb.size.x) * 0.5) < 0.011:
			panel.requires = panel.get("requires", []) + [jamb.key]

# Posts stand where bay lines cross. Outer ones are already behind the lining.
static func _ends_at_post(end: Vector2, along_z: bool, bays: Vector2i) -> bool:
	var across := end.x if along_z else end.y
	var post := (end.y if along_z else end.x) + BuildingModules.POST * 0.5
	var bay := float(BuildingModules.FRAME_CELL)
	return absf(across - roundf(across / bay) * bay) < 0.01 and absf(post - roundf(post / bay) * bay) < 0.01 \
			and roundi(post / bay) > 0 and roundi(post / bay) < (bays.y if along_z else bays.x)

# A ground beam under a wall cannot be cut away until the wall is gone.
static func _stand_on_beams(key: String, start: Vector2, end: Vector2, along_z: bool,
		bays: Vector2i, spans: Dictionary) -> void:
	var across := start.x if along_z else start.y
	var line := roundi(across / BuildingModules.FRAME_CELL)
	if absf(across - line * BuildingModules.FRAME_CELL) > 0.15:
		return
	for bay in (bays.y if along_z else bays.x):
		var low := bay * BuildingModules.FRAME_CELL
		var high := low + BuildingModules.FRAME_CELL
		if (end.y if along_z else end.x) > low and (start.y if along_z else start.x) < high:
			var edge := Vector4i(line, bay, line, bay + 1) if along_z else Vector4i(bay, line, bay + 1, line)
			spans[edge][0].requires.append(key)
