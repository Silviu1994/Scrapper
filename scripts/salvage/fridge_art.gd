extends RefCounted

const Interior := preload("res://scripts/salvage/fridge_interior_art.gd")
const Chassis := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const AXIS := Vector3(90, 0, 0)
const DOOR_ROLL := Vector2(0.078, 0.063) # Door roll, across and back from the face.
const STEPS := 12
static var _enamel := Chassis.finish("e4caa7", 0.08, 0.27)
static var _nickel := Chassis.finish(Chassis.SATIN, 0.68, 0.26)
static var _steel := Chassis.finish(Chassis.STEEL, 0.46, 0.36)
static var _seal := Chassis.finish("30271f", 0.0, 0.59)
static var _orange := Chassis.finish(Sol.ORANGE, 0.09, 0.29)
static var _patterns: Dictionary = {}

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"shell", "freezer_liner", "fridge_liner":
			Interior.build(root, spec)
		"door", "freezer":
			_door(root, spec)
		"console":
			_console(root, spec)
		"top":
			_lid(root, spec)
		"left", "right", "rear":
			_cover(root, spec)

static func _place(root: Node3D, title: String, mesh: Mesh, pos: Vector3, finish: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = mesh
	part.material_override = finish
	part.position = pos
	root.add_child(part)
	return part

# Rings run anticlockwise around the section, in order from back to front.
# Share vertices along the returns for a continuous reflection over the rim.
static func _join(tool: SurfaceTool, row: int, count: int) -> void:
	for i in count:
		var a := (row - 1) * count + i
		var b := (row - 1) * count + (i + 1) % count
		for index: int in [a, a + count, b + count, a, b + count, b]:
			tool.add_index(index)

# Offset in from the silhouette and distance behind the face.
static func _roll(radii: Vector2, angle: float) -> Vector2:
	return radii * (Vector2.ONE - Vector2.from_angle(angle))

# A pressed skin has independent plan and section radii. Its deep roll
# can use nearly the full thickness, leaving a short folded edge behind.
static func _skin(size: Vector3, radius: float, roll: Vector2) -> ArrayMesh:
	var key := [size, radius, roll]
	if _patterns.has(key):
		return _patterns[key]
	var half := size * 0.5
	var back := minf(0.007, minf(size.z - roll.y, radius) * 0.8)
	var stations: Array[Vector4] = []
	for i in 5:
		var angle := PI * 0.5 * (1.0 - i / 4.0)
		var inset := _roll(Vector2.ONE * back, angle)
		stations.append(Vector4(inset.x, -half.z + inset.y, cos(angle), -sin(angle)))
	for i in STEPS + 1:
		var angle := PI * 0.5 * i / STEPS
		var inset := _roll(roll, angle)
		var normal := (Vector2.from_angle(angle) / roll).normalized()
		stations.append(Vector4(inset.x, half.z - inset.y, normal.x, normal.y))

	const CORNER := 10
	const COUNT := 4 * (CORNER + 1)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in stations.size():
		var section := stations[row]
		for quadrant in 4:
			var corner := Vector2.from_angle((quadrant + 0.5) * PI * 0.5).sign()
			var center := corner * (Vector2(half.x, half.y) - Vector2.ONE * radius)
			for i in CORNER + 1:
				var radial := Vector2.from_angle((quadrant + float(i) / CORNER) * PI * 0.5)
				var p := center + radial * (radius - section.x)
				tool.set_normal(Vector3(radial.x * section.z, radial.y * section.z, section.w))
				tool.add_vertex(Vector3(p.x, p.y, section.y))
		if row > 0:
			_join(tool, row, COUNT)
	var last := (stations.size() - 1) * COUNT
	for i in range(1, COUNT - 1):
		for index: int in [0, i, i + 1, last, last + i + 1, last + i]:
			tool.add_index(index)
	_patterns[key] = tool.commit()
	return _patterns[key]

# Follow precisely the same stations as the enamel, over both rolled ends.
static func _pinstripe(size: Vector3) -> ArrayMesh:
	var key := ["stripe", size]
	if _patterns.has(key):
		return _patterns[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := 0
	for end: int in [-1, 1]:
		for i in range(3, STEPS + 1):
			var step := i if end < 0 else STEPS + 3 - i
			var angle := PI * 0.5 * step / STEPS
			var inset := _roll(DOOR_ROLL, angle)
			var n := (Vector2.from_angle(angle) / DOOR_ROLL).normalized()
			var normal := Vector3(0, end * n.x, n.y)
			for edge: int in [-1, 1]:
				var p := Vector3(0.362 + edge * 0.0045, end * (size.y * 0.5 - inset.x), size.z * 0.5 - inset.y)
				tool.set_normal(normal)
				tool.add_vertex(p + normal * 0.0009)
			if row > 0:
				var a := (row - 1) * 2
				for index: int in [a, a + 2, a + 3, a, a + 3, a + 1]:
					tool.add_index(index)
			row += 1
	_patterns[key] = tool.commit()
	return _patterns[key]

# Two mirrored bends. A flattened grip flares and rolls back onto each
# foot. Sweep normal to the tangent so the elbows keep their thickness.
static func _bow(span: float) -> ArrayMesh:
	if _patterns.has(span):
		return _patterns[span]
	const ROWS := 16
	const SIDES := 24
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in ROWS * 2 + 1:
		var side := -1.0 if row < ROWS else 1.0
		var t := 1.0 - absf(float(row - ROWS) / ROWS)
		var a := Vector3(0, side * span * 0.5, 0.009)
		var b := Vector3(0, a.y, 0.084)
		var c := Vector3(0, a.y - side * 0.036, 0.097)
		var d := Vector3(0, 0, 0.097)
		var center := a.bezier_interpolate(b, c, d, t)
		var tangent := a.bezier_derivative(b, c, d, t).normalized() * -side
		var across := tangent.cross(Vector3.RIGHT)
		var flare := pow(1.0 - t, 8.0)
		var w := 0.022 + 0.006 * flare
		var h := 0.015 + 0.009 * flare
		for i in SIDES:
			var v := Vector2.from_angle(TAU * i / SIDES)
			# The almost flat front catches a long highlight across the bow.
			var xy := v.sign() * Vector2(pow(absf(v.x), 0.75), pow(absf(v.y), 0.75))
			var n := v.sign() * Vector2(pow(absf(v.x), 1.25), pow(absf(v.y), 1.25))
			tool.set_normal((Vector3.RIGHT * n.x / w + across * n.y / h).normalized())
			tool.add_vertex(center + Vector3.RIGHT * w * xy.x + across * h * xy.y)
		if row > 0:
			_join(tool, row, SIDES)
	_patterns[span] = tool.commit()
	return _patterns[span]

static func _handle(root: Node3D, at: Vector3, span: float) -> void:
	_place(root, "BowHandle", _bow(span), at, _nickel)
	for end: int in [-1, 1]:
		var p := at + Vector3.UP * end * span * 0.5
		_place(root, "FootGasket%d" % end, _skin(Vector3(0.081, 0.076, 0.009),
				0.031, Vector2(0.004, 0.004)), p, _seal)
		_place(root, "Mount%d" % end, _skin(Vector3(0.077, 0.072, 0.021),
				0.029, Vector2(0.011, 0.013)), p + Vector3.BACK * 0.008, _nickel)

# A narrow leaf seats the actual hex head at the recipe's face plane.
# Offset only the bottom knuckle to keep it clear of the kick grille.
static func _hinge(root: Node3D, at: Vector3, index: int, low: bool) -> void:
	var lift := 0.024 if low else 0.0
	var leaf := at + Vector3(0.012, lift * 0.5, -0.02)
	_place(root, "Hinge%d" % index, _skin(Vector3(0.09, 0.065, 0.04),
			0.022, Vector2(0.006, 0.006)), leaf, _nickel)
	# The threaded sleeve bridges the rolled corner and seats on the post.
	Geo.drum(root, 0.019, 0.045, at + Vector3.FORWARD * 0.0575,
			Geo.EDGE, AXIS, 24).material_override = _nickel
	var pin := at + Vector3(0.058, lift, -0.022)
	Geo.drum(root, 0.012, 0.088, pin, Geo.RUBBER).material_override = _seal
	for end: int in [-1, 1]:
		var p := pin + Vector3.UP * end * 0.023
		Geo.drum(root, 0.014, 0.043, p, Geo.EDGE, Vector3.ZERO, 24).material_override = _nickel
		Geo.drum(root, 0.013, 0.004, p + Vector3.UP * end * 0.022, Geo.EDGE,
				Vector3.ZERO, 24, 0.85).material_override = _nickel

static func _door(root: Node3D, spec: Dictionary) -> void:
	var upper: bool = spec.key == "freezer"
	var size: Vector3 = spec.size
	# Lower skin ends at 145 mm. The grille belongs to the chassis.
	var trim := 0.0 if upper else 0.085
	size -= Vector3(0.006, trim + 0.003, 0)
	var center := Vector3.UP * (trim - 0.003) * 0.5
	_place(root, "EnamelDoor", _skin(size, 0.095, DOOR_ROLL), center, _enamel)
	_place(root, "Pinstripe", _pinstripe(size), center, _orange)
	var face := size.z * 0.5
	var seal_size := Vector3(size.x - 0.016, size.y - 0.012, 0.014)
	_place(root, "MagneticSeal", _skin(seal_size, 0.086, Vector2(0.004, 0.004)),
			center + Vector3.FORWARD * (face + 0.004), _seal)
	# A shallow cream return leaves the seal visible on the loose door.
	_place(root, "InnerSkin", _skin(seal_size - Vector3(0.11, 0.11, 0.002),
			0.05, Vector2(0.008, 0.005)), center + Vector3.FORWARD * (face + 0.007), _enamel)
	if upper:
		_handle(root, Vector3(-0.345, -0.078, face), 0.242)
		Sol.badge(root, Vector3(-0.235, 0.157, face + 0.001), 0.177)
		root.get_child(-1).name = "SolBadge"
	else:
		_handle(root, Vector3(-0.345, 0.286, face), 0.438)
	for i in spec.points.size():
		var p: Vector2 = spec.points[i]
		_hinge(root, Vector3(p.x, p.y, face), i, not upper and p.y < 0)

# The removable screws and their sockets are added by ScrapComponent.
# Only their thin cup washers are part of the panel.
static func _washers(root: Node3D, spec: Dictionary) -> void:
	var rim: bool = spec.get("edge_screws", false)
	for p: Vector2 in spec.points:
		var at := Vector3(p.x, p.y, spec.size.z * 0.5)
		var rot := AXIS
		if rim:
			at = Vector3(p.x, signf(p.y) * spec.rim, 0)
			rot = Vector3.ZERO
		Geo.drum(root, 0.019, 0.004, at, Geo.EDGE, rot, 24).material_override = _nickel

static func _console(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	# Fold 13 mm back to meet the cross rail, keeping both screw faces flush.
	_place(root, "ControlStrip", _skin(size + Vector3.BACK * 0.013, 0.012,
			Vector2(0.007, 0.007)), Vector3.FORWARD * 0.0065, _steel)
	_washers(root, spec)
	var screen := Vector3(-0.063, 0, size.z * 0.5)
	_place(root, "DisplayBezel", _skin(Vector3(0.374, 0.071, 0.009), 0.019,
			Vector2(0.004, 0.004)), screen, _seal)
	var glass := Chassis.finish("191818", 0.12, 0.14)
	_place(root, "DisplayGlass", _skin(Vector3(0.364, 0.062, 0.008), 0.016,
			Vector2(0.004, 0.004)), screen + Vector3.BACK * 0.004, glass)
	var readout := Geo.label(root, "-18° / 04°", screen + Vector3.BACK * 0.009, 0.045, "55edff")
	readout.name = "Temperature"
	readout.shaded = false
	var button := Vector3(0.277, 0, size.z * 0.5)
	_place(root, "SwitchBezel", _skin(Vector3(0.128, 0.071, 0.018), 0.015,
			Vector2(0.007, 0.007)), button, _seal)
	var cap := button + Vector3.BACK * 0.014
	_place(root, "Rocker", _skin(Vector3(0.103, 0.053, 0.02), 0.01,
			Vector2(0.006, 0.006)), cap, _orange)
	for i in 9:
		var at := cap + Vector3(0.009 * (i - 4), 0, 0.01)
		Geo.drum(root, 0.002, 0.037, at, Sol.ORANGE, Vector3.ZERO, 8).material_override = _orange

static func _lid(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	_place(root, "EnamelLid", _skin(size, 0.049, Vector2(0.041, 0.019)), Vector3.ZERO, _enamel)
	_place(root, "LidSeam", _skin(Vector3(size.x - 0.014, size.y - 0.014, 0.006),
			0.04, Vector2(0.002, 0.002)), Vector3.FORWARD * size.z * 0.5, _seal)
	_washers(root, spec)

static func _cover(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var rear: bool = spec.key == "rear"
	var skin := _skin(size, 0.022, Vector2(0.014, 0.015))
	_place(root, "ServiceCover" if rear else "EnamelSide", skin, Vector3.ZERO, _steel if rear else _enamel)
	_washers(root, spec)
	if rear:
		# A vented service panel behind the compressor. Group the louvres
		# by finish when ScrapComponent batches the shell.
		var face := size.z * 0.5
		service_louvres(root, face, 17, 0.075, 0.66, _seal, _steel)
		Geo.label(root, "SERVICE", Vector3(0, -size.y * 0.42, face + 0.003), 0.034, "e4caa7")

static func service_louvres(root: Node3D, face: float, rows: int, pitch: float, width: float,
		recess: Material, trim: Material) -> void:
	for i in rows:
		var p := Vector3(0, (i - (rows - 1) * 0.5) * pitch, face)
		Geo.box(root, Vector3(width, 0.019, 0.004), p, Geo.RUBBER).material_override = recess
		var lip := Geo.box(root, Vector3(width + 0.02, 0.011, 0.014), p + Vector3.UP * 0.01,
				Geo.EDGE, false, Vector3(30, 0, 0))
		lip.material_override = trim
