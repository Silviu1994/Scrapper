extends RefCounted

# Local +Z points out from the wall. The landing meets the top of a roof plate.
const RUN := 4.65
const RISE := BuildingModules.HEIGHT + BuildingModules.SKIN * 0.5
const WIDTH := 1.4
const OFFSET := 0.32
const BAY := BuildingModules.FRAME_CELL
const NORMALS := {"front": Vector3.BACK, "rear": Vector3.FORWARD, "left": Vector3.LEFT, "right": Vector3.RIGHT}

static func slot(edge: String, bay: int) -> String:
	return "stairs_%s:%d:0" % [edge, bay]

static func valid(key: String, kind: String, size: Vector2i) -> bool:
	var edge := key.get_slice(":", 0).trim_prefix("stairs_")
	var bay := key.get_slice(":", 1).to_int()
	return kind in ["stairs", "stairs_reverse"] and edge in NORMALS and key == slot(edge, bay) \
		and bay >= 0 and bay < (size.x if edge in ["front", "rear"] else size.y)

static func blocks_door(key: String, fittings: Dictionary) -> bool:
	var edge := key.get_slice(":", 0).trim_prefix("stairs_")
	var start := key.get_slice(":", 1).to_int() * BAY
	for i in BAY:
		if fittings.get("%s:%d:0" % [edge, start + i]) in ["door", "single_door", "double_door"]:
			return true
	return false

static func pose(edge: String, bay: int, size: Vector2i) -> Transform3D:
	var normal: Vector3 = NORMALS[edge]
	var half := Vector2(size) * (BAY * 0.5)
	var along := (bay + 0.5) * BAY
	var origin := Vector3(along - half.x, 0, normal.z * half.y) if normal.z else Vector3(normal.x * half.x, 0, along - half.y)
	return Transform3D(Basis(Vector3.UP.cross(normal), Vector3.UP, normal), origin)

static func from_slot(key: String, size: Vector2i) -> Transform3D:
	return pose(key.get_slice(":", 0).trim_prefix("stairs_"), key.get_slice(":", 1).to_int(), size)

static func area(root: Transform3D) -> Rect2:
	var box := root * AABB(Vector3(-BAY * 0.5, 0, 0), Vector3(BAY, RISE, WIDTH + OFFSET))
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-0.005)

# Return the modules in dismantling order. Both stringers stay until all
# three step sections are gone. The landing anchors them to the top span.
static func pieces(modules: BuildingModules, reverse: bool) -> Array[Dictionary]:
	var sign_x := -1.0 if reverse else 1.0
	var pitch := atan2(RISE, RUN) * sign_x
	var angle := Vector3(0, 0, rad_to_deg(pitch))
	var slope := Basis(Vector3.BACK, pitch)
	var length := Vector2(RUN, RISE).length()
	var start := Vector3(-sign_x * BAY * 0.5, 0, OFFSET + WIDTH * 0.5)
	var center := start + slope.x * sign_x * length * 0.5
	var result: Array[Dictionary] = []
	for i in [2, 1, 0]:
		var part := modules.frame_steps.duplicate(true)
		part.key = "steps_%d" % i
		part.title = "Stair section %d" % (i + 1)
		part.pitch = pitch
		part.rotation = angle
		part.size = Vector3(length / 3, 0.18, WIDTH)
		part.center = center + slope.x * sign_x * (i - 1) * length / 3 - slope.y * 0.09
		part.requires = [] if i == 2 else ["steps_%d" % (i + 1)]
		result.append(part)
	for i in 2:
		var support := modules.rail.duplicate(true)
		support.key = "stringer_%d" % i
		support.title = "Outer stair support" if i == 0 else "Inner stair support"
		support.rotation = angle
		support.size = Vector3(length - 0.46, 0.24, 0.14)
		support.center = center - slope.y * 0.30 + slope.x * sign_x * 0.23 + Vector3.BACK * (0.60 if i == 0 else -0.60)
		var cut: Vector2 = Vector2.RIGHT * (support.size.x * 0.5 - 0.30)
		support.points = PackedVector2Array([-cut, cut])
		support.requires = ["steps_0"] if i == 0 else ["stringer_0"]
		result.append(support)
	var landing := modules.frame_landing.duplicate(true)
	landing.key = "landing"
	landing.title = "Stair landing"
	landing.pitch = 0.0
	landing.size = Vector3(BAY - RUN, 0.18, OFFSET + WIDTH - 0.12)
	landing.center = Vector3(sign_x * RUN / 2, RISE - 0.09, OFFSET + WIDTH - landing.size.z / 2)
	landing.requires = ["stringer_1"]
	result.append(landing)
	return result

static func attach(recipe: ModularBuilding, modules: BuildingModules, key: String, reverse: bool,
		size: Vector2i, spans: Dictionary) -> void:
	var edge := key.get_slice(":", 0).trim_prefix("stairs_")
	var bay := key.get_slice(":", 1).to_int()
	var root := pose(edge, bay, size)
	var prefix := "stairs_%s_%d_" % [edge, bay]
	for part: Dictionary in pieces(modules, reverse):
		part.frame_slot = key
		part.key = prefix + part.key
		part.center = root * part.center
		part.rotation = Vector3(0, rad_to_deg(root.basis.get_euler().y), part.get("rotation", Vector3.ZERO).z)
		for i in part.requires.size():
			part.requires[i] = prefix + part.requires[i]
		recipe.parts.append(part)
	var x := size.x if edge == "right" else 0
	var z := size.y if edge == "front" else 0
	var span := Vector4i(bay, z, bay + 1, z) if edge in ["front", "rear"] else Vector4i(x, bay, x, bay + 1)
	for rail: Dictionary in spans[span]:
		rail.requires.append(prefix + "landing")
