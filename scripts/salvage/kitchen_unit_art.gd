extends RefCounted

# Fitted kitchen units. Local +Z faces the room, except on the tap.
const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Case := preload("res://scripts/salvage/wardrobe_art.gd")
const Storage := preload("res://scripts/salvage/storage_art.gd")
const BOARD := 0.025
const RAIL := Vector3(0.94, 0.04, 0.02)
static var _cream := Rails._metal("f3dfb9", 0.0, 0.42)
static var _inset := Rails._metal("dfcaa7", 0.0, 0.49)
static var _bead := Rails._metal("b39268", 0.12, 0.43)
static var _ceramic := Rails._metal("fff9e8", 0.0, 0.19)
static var _fronts: Dictionary[Vector3, ArrayMesh] = {}
static var _pull: ArrayMesh
static var _bowl: ArrayMesh

static func build(root: Node3D, spec: Dictionary) -> void:
	var key: String = spec.key
	var size: Vector3 = spec.size
	if key == "tap":
		_tap(root)
	elif key == "basin":
		_basin(root, size)
	elif key == "carcass" or key.ends_with("_box"):
		_cabinet(root, spec)
	elif key == "worktop" or key == "sink_top":
		_worktop(root, size, key == "sink_top")
	else:
		var drawer := key.begins_with("drawer")
		var face := size.z * 0.5 - 0.01
		var grip := 0.0 if drawer else size.y * 0.5 - 0.072
		if key == "door_high" or key.ends_with("_door"):
			grip = -grip
		if not _fronts.has(size):
			_fronts[size] = _make_front(size, drawer)
		_place(root, "CreamPanel", _fronts[size], Vector3.BACK * face)
		if not _pull:
			_pull = _make_pull()
		_place(root, "BrassPull", _pull, Vector3(0, grip, face + 0.01))
		if drawer:
			_tray(root, size)

static func _place(root: Node3D, label: String, mesh: ArrayMesh, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.position = at
	root.add_child(part)

# A recessed centre, fine inner bead and raised rails within the original
# 20 mm panel thickness. The rails are narrower on the shallow drawers.
static func _make_front(size: Vector3, drawer: bool) -> ArrayMesh:
	var field := Rails._surface(_inset)
	var rim := Rails._surface(_cream)
	var bead := Rails._surface(_bead)
	var border := 0.034 if drawer else 0.062
	var inside := Vector2(size.x, size.y) - Vector2.ONE * (border * 2)
	Rails._bar(field, Vector3.FORWARD * 0.004, Vector3.RIGHT, size.x, size.y, 0.012)
	for side: int in [-1, 1]:
		var y := (size.y - border) * 0.5 * side
		var x := (size.x - border) * 0.5 * side
		Rails._bar(rim, Vector3(0, y, 0.005), Vector3.RIGHT, inside.x, border, 0.01)
		Rails._bar(rim, Vector3(x, 0, 0.005), Vector3.UP, size.y, 0.01, border)
		Rails._bar(bead, Vector3(0, side * (inside.y * 0.5 - 0.002), 0.003), Vector3.RIGHT, inside.x, 0.006, 0.005)
		Rails._bar(bead, Vector3(side * (inside.x * 0.5 - 0.002), 0, 0.003), Vector3.UP, inside.y, 0.005, 0.006)
	return Bed._mesh([field, rim, bead])

# The brass feet sink into the recessed centre as well as the frame.
static func _make_pull() -> ArrayMesh:
	var brass := Rails._surface(Case._brass)
	for side: int in [-1, 1]:
		var x := side * 0.092
		Rails._bar(brass, Vector3(x, 0, -0.003), Vector3.BACK, 0.013, 0.034, 0.03)
		Rails._bar(brass, Vector3(x, 0, 0.012), Vector3.BACK, 0.021, 0.014, 0.016)
	Rails._bar(brass, Vector3.BACK * 0.021, Vector3.RIGHT, 0.224, 0.018, 0.012)
	return Bed._mesh([brass])

# The front is the fourth wall. Each open tray leaves with its own pull.
static func _tray(root: Node3D, size: Vector3) -> void:
	var tray := Geo.group(root, Vector3.ZERO, "DrawerTray")
	var width := size.x - 0.052
	var depth := size.z - 0.02
	var bottom := -size.y * 0.5 + 0.032
	var height := size.y - 0.115
	for side: int in [-1, 1]:
		Case._board(tray, Vector3(0.014, height, depth),
				Vector3(side * (width - 0.014) * 0.5, bottom + height * 0.5, -0.01), Storage._lining, 0.002)
	Case._board(tray, Vector3(width - 0.028, height, 0.014),
			Vector3(0, bottom + height * 0.5, -size.z * 0.5 + 0.007), Storage._lining, 0.002)
	Case._board(tray, Vector3(width - 0.028, 0.012, depth - 0.014),
			Vector3(0, bottom + 0.006, -0.003), Storage._lining, 0.002)

# Match the five open box sections. The toe kick is set back from the
# door plane, and the enamel back carries the hung unit's existing screws.
static func _cabinet(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var hung: bool = spec.key != "carcass"
	var sections := collision(spec)
	var inside := size.x - 2 * BOARD
	var depth := size.z - BOARD
	for i in sections.size():
		var section := sections[i]
		var at := section.get_center()
		var dims := section.size
		var finish := Case._steel
		if i <= 2 and not hung and size.y < 1.5:
			# Meet the underside of the walnut, level with the receiver.
			dims.y += RAIL.y
			at.y += RAIL.y * 0.5
		if i == 2:
			finish = Case._enamel
		elif i == 3 or (i == 4 and (hung or size.y > 1.5)):
			at.z = BOARD * 0.5
		elif i < 2 and not hung:
			dims.y -= 0.1
			at.y += 0.05
		Case._board(root, dims, at, finish, 0.003)
	if hung:
		for point: Vector2 in spec.points:
			Geo.drum(root, 0.021, 0.008, Vector3(point.x, point.y, -size.z * 0.5 + 0.029),
					Sol.IRON, Vector3(90, 0, 0), 16)
	else:
		var plinth := Case._board(root, Vector3(size.x - 0.018, 0.1, size.z - 0.075),
				Vector3(0, -size.y * 0.5 + 0.05, -0.034), Case._steel, 0.006)
		plinth.name = "ToeKick"
	# The front rail carries a folded receiver behind the worktop lip.
	if not hung and size.y < 1.5:
		var seat := Vector3(0, size.y * 0.5 + 0.02, size.z * 0.5 - 0.04)
		Case._board(root, Vector3(RAIL.x, 0.08, 0.03), seat + Vector3(0, -0.02, -0.015), Case._steel, 0.003)
		for side: int in [-1, 1]:
			Geo.drum(root, 0.008, 0.002, seat + Vector3.RIGHT * side * 0.3, Sol.INK, Vector3(90, 0, 0), 16)
	if spec.get("requires", []).any(func(id: String) -> bool: return id.ends_with("/drawer_1")):
		for side: int in [-1, 1]:
			for i in 3:
				Case._board(root, Vector3(0.038, 0.019, 0.83),
						Vector3(side * (inside - 0.038) * 0.5, 0.1375 + i * 0.28 - size.y * 0.5, 0.02),
						Case._enamel, 0.003)
	elif hung or size.y > 1.5:
		var rows := 1 if hung else 3
		# Set the wall shelf back at the front for a clear view of the upper screws.
		var setback := 0.065 if hung else 0.0
		for i in rows:
			var y := 0.0 if hung else (i - 1) * 0.46 + 0.05
			Case._board(root, Vector3(inside, 0.024, depth - 0.02 - setback),
					Vector3(0, y, 0.0025 - setback * 0.5), Case._enamel, 0.003)

# A solid walnut slab, or four strips surrounding the drop-in sink. All
# upper faces lie exactly on the same support plane as before.
static func _worktop(root: Node3D, size: Vector3, sink: bool) -> void:
	var top := size.y * 0.5 - BOARD
	var wood := Geo.group(root, Vector3.UP * top, "WalnutWorktop")
	if sink:
		var hole := Vector2(0.58, 0.48)
		for side: int in [-1, 1]:
			var wide := (size.x - hole.x) * 0.5
			var deep := (size.z - hole.y) * 0.5
			Case._board(wood, Vector3(wide, BOARD * 2, size.z), Vector3(side * (size.x - wide) * 0.5, 0, 0), Storage._walnut, 0.004)
			Case._board(wood, Vector3(hole.x, BOARD * 2, deep), Vector3(0, 0, side * (size.z - deep) * 0.5), Storage._walnut, 0.004)
	else:
		Case._board(wood, Vector3(size.x, BOARD * 2, size.z), Vector3.ZERO, Storage._walnut, 0.006)
	Case._board(root, RAIL, Vector3(0, -size.y * 0.5 + 0.02, size.z * 0.5 - 0.07), Storage._walnut, 0.003)

# Local Z is up and -Y points out over the bowl. Keep both bolt seats
# exposed on the original mounting plate, clear of the brass mixer.
static func _tap(root: Node3D) -> void:
	var plate := Furniture.tap_sections()[0]
	Case._board(root, plate.size, plate.get_center(), Case._brass, 0.005).name = "MixerPlate"
	var upright := Vector3(90, 0, 0)
	Geo.drum(root, 0.022, 0.009, Vector3(0, 0, -0.024), Sol.BRASS, upright)
	Geo.drum(root, 0.016, 0.057, Vector3(0, 0, 0.007), Geo.rust(Sol.IRON, true), upright)
	Geo.drum(root, 0.017, 0.011, Vector3(0, 0, 0.035), Sol.BRASS, upright)
	Case._board(root, Vector3(0.068, 0.015, 0.009), Vector3(0, 0, 0.044), Case._brass, 0.004)
	Case._board(root, Vector3(0.024, 0.105, 0.021), Vector3(0, -0.053, 0.022), Case._brass, 0.007)
	Geo.drum(root, 0.011, 0.015, Vector3(0, -0.094, 0.009), Geo.rust(Sol.IRON, true), upright)
	Geo.drum(root, 0.009, 0.004, Vector3(0, -0.094, 0), Sol.BRASS, upright)

static func _basin(root: Node3D, size: Vector3) -> void:
	if not _bowl:
		_bowl = _porcelain(size * 0.5)
	_place(root, "InsetBowl", _bowl, Vector3.ZERO)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.011, 0.002, Vector3(side * 0.065, size.y * 0.5, -0.17), Sol.INK)
	var drain := Vector3(0, -size.y * 0.5 + 0.017, 0.05)
	Geo.drum(root, 0.032, 0.004, drain, Geo.rust(Furniture.CHROME, true))
	Geo.drum(root, 0.024, 0.005, drain, Sol.INK)
	Geo.drum(root, 0.017, 0.006, drain, Sol.BRASS)

# Draw a single continuous ceramic shell. The lip sits on the counter,
# while the belly fits through the opening and curves into the drain bed.
static func _porcelain(half: Vector3) -> ArrayMesh:
	var clay := Rails._surface(_ceramic)
	var x := half.x
	var z := half.z
	var h := half.y
	# Half width, half depth, elevation, forward offset of each loop.
	var profile: Array[Vector4] = [
		Vector4(x - 0.046, z - 0.052, -h, 0.024),
		Vector4(x - 0.018, z - 0.022, -h + 0.018, 0),
		Vector4(x - 0.014, z - 0.014, h - 0.01, 0),
		Vector4(x, z, h - 0.01, 0), Vector4(x, z, h - 0.003, 0),
		Vector4(x - 0.003, z - 0.003, h, 0),
		Vector4(x - 0.032, z - 0.073, h, 0.041),
		Vector4(x - 0.041, z - 0.082, h - 0.009, 0.041),
		Vector4(x - 0.053, z - 0.094, -h + 0.032, 0.041),
		Vector4(x - 0.077, z - 0.118, -h + 0.016, 0.041)]
	var loops: Array[PackedVector3Array] = []
	for index in profile.size():
		var p := profile[index]
		# The lip overlaps the square opening by 10 mm. Its 3 mm bevel
		# follows the same corner centre, clear of the cutout on all sides.
		var radius := 0.041
		if index in [3, 4, 5]:
			radius = 0.020 if index == 5 else 0.023
		var ring := PackedVector3Array()
		for corner in 4:
			var start := corner * PI * 0.5
			var centre := Vector2.from_angle(start + PI * 0.25).sign() * (Vector2(p.x, p.y) - Vector2.ONE * radius)
			for i in 7:
				var point := centre + Vector2.from_angle(start + PI * i / 12.0) * radius
				ring.append(Vector3(point.x, p.z, point.y + p.w))
		loops.append(ring)
	for i in loops[0].size():
		var j := (i + 1) % loops[0].size()
		clay.add_vertex(Vector3.DOWN * h)
		clay.add_vertex(loops[0][j])
		clay.add_vertex(loops[0][i])
		for k in loops.size() - 1:
			var row := loops[k]
			var next := loops[k + 1]
			for v: Vector3 in [row[i], row[j], next[j], row[i], next[j], next[i]]:
				clay.add_vertex(v)
		clay.add_vertex(Vector3(0, -h + 0.016, 0.041))
		clay.add_vertex(loops[-1][i])
		clay.add_vertex(loops[-1][j])
	return Bed._mesh([clay])

# Open at the front: sides, back, floor, and the rail the worktop screws to.
static func collision(spec: Dictionary) -> Array[AABB]:
	if spec.key == "tap":
		return Furniture.tap_sections()
	var size: Vector3 = spec.size
	var half := size * 0.5
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_at(Vector3(side * (half.x - BOARD * 0.5), 0, 0), Vector3(BOARD, size.y, size.z)))
	sections.append(_at(Vector3(0, 0, -half.z + BOARD * 0.5), Vector3(size.x - BOARD * 2, size.y, BOARD)))
	# A floor unit stands its floor on a plinth.
	var plinth := 0.1 if spec.key == "carcass" else 0.0
	sections.append(_at(Vector3(0, -half.y + plinth + BOARD * 0.5, 0), Vector3(size.x - BOARD * 2, BOARD, size.z - BOARD)))
	if spec.key == "carcass" and size.y < 1.5:
		sections.append(_at(Vector3(0, half.y - RAIL.y * 0.5, half.z - 0.08), RAIL))
	else:
		sections.append(_at(Vector3(0, half.y - BOARD * 0.5, 0), Vector3(size.x - BOARD * 2, BOARD, size.z - BOARD)))
	return sections

static func _at(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)
