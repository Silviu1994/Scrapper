extends Node3D

# Water and drain pipes inside the walls of lined houses. They are made from the appliances
# standing against those walls each time the plot loads, and are never saved.
# They can only be looked at: they are not salvage parts yet.
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const PIPED := ["washer", "dishwasher", "sink", "toilet", "shower", "kitchen_sink", "sink_counter"]
# Outward from the house centre, listed in the order a route walks round the walls.
const SIDES := {"rear": Vector3.FORWARD, "right": Vector3.RIGHT, "front": Vector3.BACK, "left": Vector3.LEFT}
# From the frame line in to the face of the lining.
const LINING_FACE := BuildingModules.LINING_INSET + BuildingModules.BOARD * 0.5
const REACH := 0.2
# Metres round the walls from the rear left corner to where water comes in and drain leaves.
const ENTRY := 0.5
# Height, distance in from the frame line, radius and colour. The two never touch.
const KINDS := {
	"water": {"height": 0.45, "inset": 0.08, "radius": 0.022, "color": "4f8fb0"},
	"drain": {"height": 0.25, "inset": 0.01, "radius": 0.05, "color": "3d4447"},
}
const STUB := 0.62

var _line: ScrapLine

# Straight runs of pipe in world space, each with the steel sheet it sits against.
static func plan(plot: RefCounted) -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	for index in plot.items.size():
		var item: Dictionary = plot.items[index]
		if item.key == "frame" and item.fittings.has(BuildingBlueprint.LINING):
			_house(runs, plot, index)
	return runs

static func _house(runs: Array[Dictionary], plot: RefCounted, index: int) -> void:
	var item: Dictionary = plot.items[index]
	var half := Vector2(item.size) * BuildingModules.FRAME_CELL * 0.5
	var pose: Transform3D = plot.pose(index)
	var targets := []
	for device: Dictionary in plot.floor_devices.values():
		if device.key in PIPED:
			var along := _against(pose.affine_inverse() * plot.floor_pose(device), device.key, half)
			if along >= 0.0:
				targets.append(along)
	if targets.is_empty():
		return
	var doors := _doors(item.fittings, half)
	var around := 4.0 * (half.x + half.y)
	# One entry usually serves the whole house. Doors on two sides cut the walls into stretches,
	# so what the first entry can't reach is fed by another just past a door.
	var entries: Array[float] = [ENTRY]
	for door: Array in doors:
		entries.append(door[1] + ENTRY)
	var id := "plot_%03d" % index
	for entry in entries:
		targets = _feed(runs, id, item, pose, half, doors, around, entry, targets)

# Lay pipes from one entry to what it can reach, and give back the rest.
static func _feed(runs: Array[Dictionary], id: String, item: Dictionary, pose: Transform3D, half: Vector2,
		doors: Array, around: float, entry: float, targets: Array) -> Array:
	# How far the shared pipe runs from the entry, each way round.
	var left := []
	var forward := 0.0
	var back := 0.0
	var reached: Array[float] = []
	for target: float in targets:
		var ahead := fposmod(target - entry, around)
		var ways := []
		if not _crosses(doors, entry, entry + ahead, around):
			ways.append(ahead)
		if not _crosses(doors, entry + ahead - around, entry, around):
			ways.append(ahead - around)
		if ways.is_empty():
			left.append(target)
			continue
		if ways.size() == 2 and absf(ways[1]) < absf(ways[0]):
			ways.reverse()
		forward = maxf(forward, ways[0])
		back = minf(back, ways[0])
		reached.append(target)
	if reached.is_empty():
		return left
	for pipe: String in KINDS:
		var kind: Dictionary = KINDS[pipe]
		var from := entry + back
		while from < entry + forward - 0.005:
			# Split at every metre, so each run belongs to one sheet.
			var to := minf(floorf(from + 0.001) + 1.0, entry + forward)
			var wall := _sheet(id, item.fittings, (from + to) * 0.5, half)
			_add(runs, pipe, wall, pose, _point(from, half, kind), _point(to, half, kind))
			from = to
		# A riser with a cap at the entry and behind each appliance.
		var risers: Array[float] = [entry]
		risers.append_array(reached)
		for along: float in risers:
			var at := _point(along, half, kind)
			var floor_point := Vector3(at.x, 0.05, at.z)
			var wall := _sheet(id, item.fittings, along, half)
			if along == entry:
				_add(runs, pipe, wall, pose, floor_point, at, true)
			else:
				_add(runs, pipe, wall, pose, at, Vector3(at.x, STUB, at.z), true)
	return left

static func _add(runs: Array[Dictionary], pipe: String, wall: String, pose: Transform3D,
		from: Vector3, to: Vector3, capped := false) -> void:
	runs.append({"pipe": pipe, "wall": wall, "from": pose * from, "to": pose * to, "capped": capped,
			# The end away from the run: the floor at the entry, the top behind an appliance.
			"end": pose * (from if from.y < 0.1 else to)})

# Where along the walls an appliance's back touches one, or -1.
static func _against(local: Transform3D, key: String, half: Vector2) -> float:
	var box := Devices.bounds(key)
	var back := local * Vector3(box.get_center().x, 0, box.position.z)
	var facing := local.basis * Vector3.FORWARD
	var start := 0.0
	for edge: String in SIDES:
		var out: Vector3 = SIDES[edge]
		var length := 2.0 * (half.x if out.z else half.y)
		var gap := (half.y if out.z else half.x) - LINING_FACE - back.dot(out)
		var along := back.dot(Vector3.UP.cross(out) * -1.0) + length * 0.5
		if facing.dot(out) > 0.99 and gap > -0.05 and gap <= REACH and along > 0.0 and along < length:
			return start + along
		start += length
	return -1.0

static func _walls(half: Vector2) -> Array:
	var width := half.x * 2.0
	var depth := half.y * 2.0
	return [["rear", 0.0, width], ["right", width, depth], ["front", width + depth, width],
			["left", 2.0 * width + depth, depth]]

# The point `along` metres round the walls, moved in from the frame line.
static func _point(along: float, half: Vector2, kind: Dictionary) -> Vector3:
	var around := 4.0 * (half.x + half.y)
	var s := fposmod(along, around)
	var x := -half.x + s
	var z := -half.y
	if s > 4.0 * half.x + 2.0 * half.y:
		x = -half.x
		z = half.y - (s - 4.0 * half.x - 2.0 * half.y)
	elif s > 2.0 * (half.x + half.y):
		x = half.x - (s - 2.0 * (half.x + half.y))
		z = half.y
	elif s > 2.0 * half.x:
		x = half.x
		z = -half.y + (s - 2.0 * half.x)
	var inset: float = kind.inset
	return Vector3(clampf(x, inset - half.x, half.x - inset), kind.height, clampf(z, inset - half.y, half.y - inset))

static func _sheet(id: String, fittings: Dictionary, along: float, half: Vector2) -> String:
	var around := 4.0 * (half.x + half.y)
	var s := fposmod(along, around)
	for wall: Array in _walls(half):
		if s < wall[1] + wall[2]:
			# Slots count towards +X or +Z, against the route on the front and left.
			var offset: float = s - wall[1]
			if wall[0] in ["front", "left"]:
				offset = wall[2] - offset
			var slot := BuildingBlueprint.wall_anchor(fittings, wall[0], int(offset))
			return "%s_wall_%s_%d" % [id, wall[0], slot]
	return ""

# Stretches of the walls taken by a doorway, as [start, end].
static func _doors(fittings: Dictionary, half: Vector2) -> Array:
	var doors := []
	for wall: Array in _walls(half):
		for index in int(wall[2]):
			var kind: String = fittings.get("%s:%d:0" % [wall[0], index], "")
			if kind not in ["single_door", "double_door"]:
				continue
			var width := BuildingBlueprint.wall_width(kind)
			var start: float = wall[1] + (wall[2] - index - width if wall[0] in ["front", "left"] else float(index))
			doors.append([start, start + width])
	return doors

static func _crosses(doors: Array, from: float, to: float, around: float) -> bool:
	for door: Array in doors:
		for turn: float in [-around, 0.0, around]:
			if from < door[1] + turn and to > door[0] + turn:
				return true
	return false

func setup(plot: RefCounted, model: ScrapLine) -> void:
	_line = model
	for run: Dictionary in plan(plot):
		var group := get_node_or_null(NodePath(run.wall)) as Node3D
		if not group:
			group = Geo.group(self, Vector3.ZERO, run.wall)
		_draw(group, run)
	for group in get_children():
		Geo.batch_static(group)
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Only seen from inside the house.
		mesh.visibility_range_end = 20.0
	model.state.inventory_changed.connect(_sync)

func _draw(group: Node3D, run: Dictionary) -> void:
	var kind: Dictionary = KINDS[run.pipe]
	var way: Vector3 = run.to - run.from
	var length := way.length()
	if length < 0.005:
		return
	var turn := Basis(Quaternion(Vector3.UP, way / length)).get_euler() * (180.0 / PI)
	var middle: Vector3 = (run.from + run.to) * 0.5
	Geo.drum(group, kind.radius, length, middle, kind.color, turn, 10)
	if run.capped:
		Geo.drum(group, kind.radius * 1.45, 0.045, run.end, Geo.ORANGE, turn, 10)
	else:
		Geo.drum(group, kind.radius * 1.3, 0.035, middle, "8b979e", turn, 10)

# A sheet that is gone takes its stretch of pipe with it, so nothing hangs in the air.
func _sync() -> void:
	for group in get_children():
		var wall := String(group.name)
		group.visible = not _line.detached(wall) or wall in _line.ready
