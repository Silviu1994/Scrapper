extends RefCounted

const Chassis := preload("res://scripts/salvage/fridge_chassis_art.gd")
const IVORY := "f5dfbe"
const NICKEL := "d3c4af"
const COPPER := "c76a37"
const LAMP_LAYER := 1 << 19
const AXIS := Vector3(90, 0, 0)
const ACROSS := Vector3(0, 0, 90)
static var _molds: Dictionary[String, ArrayMesh] = {}

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key == "shell":
		var cage := Chassis.build(root, spec)
		var bay := cage.get_node_or_null("BoardBay") as Node3D
		if bay != null:
			_board_power(bay)
			_board_logic(bay)
		_compressor_lines(cage)
		Geo.batch_static(cage)
		return
	var freezer: bool = spec.key == "freezer_liner"
	# Use floor coordinates so the shelf tracks, pipe clips and gasket folds
	# meet the same frame rails in both bays. Only the recipe moves the load.
	var origin := Vector3(0, 1.675, 0.005) if freezer else Vector3(0, 0.724, 0.005)
	var tub := Geo.group(root, -origin, "Liner")
	_basin(tub, freezer)
	_lines(tub, freezer)
	if freezer:
		_freezer(tub)
	else:
		_fit_liner(root.get_parent() as ScrapComponent, origin)
		_shelves(tub)
		_lamp(tub)
	Geo.batch_static(tub)

static func _fit_liner(part: ScrapComponent, origin: Vector3) -> void:
	if part == null:
		return
	part.shape.disabled = true
	# Approximate the rounded step with two boxes that follow the packed liner.
	part._section(Vector3(0.85, 1.166, 0.42), Vector3(0, 0.724, 0.19) - origin, true)
	part._section(Vector3(0.85, 0.857, 0.37), Vector3(0, 0.8785, -0.205) - origin, true)

static func _nickel() -> StandardMaterial3D:
	return Chassis.finish(NICKEL, 0.66, 0.23)

static func _ivory() -> StandardMaterial3D:
	return Chassis.finish(IVORY, 0.03, 0.31)

static func _piece(parent: Node3D, mesh: Mesh, label: String, mat: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.material_override = mat
	parent.add_child(piece)
	return piece

# One rounded rectangle per depth station. Width is measured from the
# centre line. The two heights vary independently at the freezer ceiling.
static func _ring(p: Vector4, radius: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for corner in 4:
		var x := p.x - radius if corner in [0, 3] else -p.x + radius
		var y := p.z - radius if corner < 2 else p.y + radius
		for i in 9:
			var arc := Vector2.from_angle(PI * (corner + i / 8.0) * 0.5) * radius
			ring.append(Vector3(x + arc.x, y + arc.y, p.w))
	return ring

# Walk from the steel back, over the outer rim and into the food well.
# Only the two back walls are capped. Every profile between them stays open.
static func _mold(parent: Node3D, label: String, profile: Array[Vector4], radius: float,
		mat: Material, cap := 0) -> MeshInstance3D:
	var key := label + str(profile[0].y)
	if not _molds.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev := PackedVector3Array()
		for row in profile.size():
			var p := profile[row]
			var ring := _ring(p, radius)
			for i in ring.size():
				var j := (i + 1) % ring.size()
				if row > 0:
					for point: Vector3 in [prev[i], ring[i], ring[j], prev[i], ring[j], prev[j]]:
						tool.add_vertex(point)
				if (cap in [-1, 2] and row == 0) or (cap in [1, 2] and row == profile.size() - 1):
					tool.add_vertex(Vector3(0, (p.y + p.z) * 0.5, p.w))
					tool.add_vertex(ring[i] if row == 0 else ring[j])
					tool.add_vertex(ring[j] if row == 0 else ring[i])
			prev = ring
		tool.generate_normals()
		tool.index()
		_molds[key] = tool.commit()
	return _piece(parent, _molds[key], label, mat)

static func _basin(root: Node3D, freezer: bool) -> void:
	var bottom := 1.413 if freezer else 0.141
	var top := 1.966 if freezer else 1.307
	var roof := 1.896 if freezer else top
	var back := -0.39
	var joint := Vector4(0.399, bottom, roof, 0.37)
	var rear_floor := bottom if freezer else 0.45
	var outer: Array[Vector4] = [
		Vector4(0.373, rear_floor + 0.026, roof - 0.026, back),
		Vector4(0.39, rear_floor + 0.009, roof - 0.009, back + 0.004),
		Vector4(0.399, rear_floor, roof, back + 0.025)
	]
	if not freezer:
		# Round the underside from the compressor roof into the deep front skirt.
		outer.append_array([
			Vector4(0.399, 0.450, roof, -0.065), Vector4(0.399, 0.446, roof, -0.045),
			Vector4(0.399, 0.436, roof, -0.030), Vector4(0.399, 0.421, roof, -0.023),
			Vector4(0.399, 0.406, roof, -0.020), Vector4(0.399, 0.164, roof, -0.019),
			Vector4(0.399, 0.148, roof, -0.012), Vector4(0.399, bottom, roof, 0.006)
		])
	outer.append(joint)
	_mold(root, "InsulatedCase", outer, 0.046, Chassis.finish("635446", 0.25, 0.4), -1)
	var low := bottom + 0.055
	var high := minf(roof - 0.022, top - 0.055)
	var mouth := top - 0.055
	var inner: Array[Vector4] = [
		joint, Vector4(0.412, bottom, top - 0.006, 0.371),
		Vector4(0.419, bottom, top, 0.377), Vector4(0.419, bottom, top, 0.39),
		Vector4(0.416, bottom + 0.003, top - 0.003, 0.397),
		Vector4(0.409, bottom + 0.01, top - 0.01, 0.4),
		Vector4(0.355, low - 0.017, mouth + 0.017, 0.4),
		Vector4(0.345, low - 0.007, mouth + 0.007, 0.398),
		Vector4(0.34, low - 0.002, mouth + 0.002, 0.392),
		Vector4(0.338, low, mouth, 0.382),
		Vector4(0.338, low, high, 0.369)
	]
	var well_floor := low if freezer else 0.505
	if not freezer:
		# The step is part of the same pressing as the crisper floor and back wall.
		inner.append_array([
			Vector4(0.338, low, high, 0.055), Vector4(0.338, low + 0.005, high, 0.037),
			Vector4(0.338, low + 0.017, high, 0.027), Vector4(0.338, low + 0.032, high, 0.024),
			Vector4(0.338, 0.471, high, 0.023), Vector4(0.338, 0.484, high, 0.019),
			Vector4(0.338, 0.496, high, 0.009), Vector4(0.338, 0.503, high, -0.006),
			Vector4(0.338, well_floor, high, -0.027)
		])
	inner.append_array([
		Vector4(0.338, well_floor, high, back + 0.08),
		Vector4(0.336, well_floor + 0.002, high - 0.002, back + 0.065),
		Vector4(0.329, well_floor + 0.009, high - 0.009, back + 0.054),
		Vector4(0.32, well_floor + 0.018, high - 0.018, back + 0.047),
		Vector4(0.306, well_floor + 0.032, high - 0.032, back + 0.044)
	])
	var liner := _mold(root, "LinerBasin", inner, 0.046, _ivory(), 1)
	if not freezer:
		liner.layers |= LAMP_LAYER
	# Separate rolled, double-lipped gasket set inside the four bolt seats.
	var a := bottom + 0.028
	var b := top - 0.028
	_mold(root, "DoorSeal", [
		Vector4(0.364, a, b, 0.399), Vector4(0.364, a, b, 0.405),
		Vector4(0.361, a + 0.003, b - 0.003, 0.409),
		Vector4(0.358, a + 0.006, b - 0.006, 0.409),
		Vector4(0.356, a + 0.008, b - 0.008, 0.405),
		Vector4(0.353, a + 0.011, b - 0.011, 0.408),
		Vector4(0.349, a + 0.015, b - 0.015, 0.406),
		Vector4(0.348, a + 0.016, b - 0.016, 0.397)
	], 0.056, Chassis.finish("8a796c", 0.04, 0.46))
	for i in range(-4, 5):
		var rib := Geo.rounded_box(root, Vector3(0.023, high - well_floor - 0.109, 0.018),
			Vector3(i * 0.067, (well_floor + high) * 0.5, back + 0.042), IVORY, 0.0085)
		rib.material_override = _ivory()
		if not freezer:
			rib.layers |= LAMP_LAYER


static func _tracks(root: Node3D, rear: float, rows: Array[float], lit := false) -> void:
	for y: float in rows:
		for side: int in [-1, 1]:
			var rail := Geo.rounded_box(root, Vector3(0.026, 0.026, 0.349 - rear),
				Vector3(side * 0.329, y, (0.349 + rear) * 0.5), IVORY, 0.011)
			rail.material_override = _ivory()
			if lit:
				rail.layers |= LAMP_LAYER

static func _freezer(root: Node3D) -> void:
	_tracks(root, -0.293, [1.553, 1.625, 1.697, 1.769])
	# Weld the basket wires over full-width rolled end tubes.
	for z: float in [-0.29, 0.035, 0.354]:
		var bar := Geo.drum(root, 0.012, 0.664, Vector3(0, 1.65, z), NICKEL, ACROSS, 20)
		bar.material_override = _nickel()
		if z > 0.35:
			bar.name = "FreezerRack"
	for i in range(-8, 9):
		var wire := Geo.drum(root, 0.0042, 0.657, Vector3(i * 0.04, 1.661, 0.032), NICKEL, AXIS, 10)
		wire.material_override = _nickel()

static func _glass(tint: String) -> StandardMaterial3D:
	var mat := Chassis.finish(tint, 0.13, 0.16)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

static func _shelves(root: Node3D) -> void:
	_tracks(root, -0.307, [0.645, 0.699, 0.806, 0.888, 0.948, 1.055, 1.136], true)
	var levels := [0.722, 0.971]
	var back := -0.307
	var front := 0.349
	var middle := (back + front) * 0.5
	var depth := front - back
	for i in levels.size():
		var y: float = levels[i]
		var glass := Geo.rounded_box(root, Vector3(0.651, 0.012, depth),
			Vector3(0, y + 0.004, middle), "8daba4", 0.005)
		glass.name = "GlassShelf%d" % (i + 1)
		glass.material_override = _glass("85a29a66")
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.layers |= LAMP_LAYER
		for z: float in [back, front]:
			var edge := Geo.rounded_box(root, Vector3(0.659, 0.021, 0.019),
				Vector3(0, y, z), NICKEL, 0.006)
			edge.material_override = _nickel()
			edge.layers |= LAMP_LAYER
		# Fine anti-slip flutes are visible through the top of each pane.
		for k in range(-12, 13):
			var flute := Geo.drum(root, 0.0014, depth - 0.012,
				Vector3(k * 0.025, y + 0.0095, middle), IVORY, AXIS, 6)
			flute.material_override = Chassis.finish("bcb7a3", 0.32, 0.36)
			flute.layers |= LAMP_LAYER
		for side: int in [-1, 1]:
			var rail := Geo.box(root, Vector3(0.011, 0.02, depth + 0.016),
				Vector3(side * 0.325, y, middle), NICKEL)
			rail.material_override = _nickel()
	_crisper(root)

static func _crisper(root: Node3D) -> void:
	_tracks(root, 0.073, [0.399], true)
	var cover := Geo.rounded_box(root, Vector3(0.651, 0.012, 0.286),
		Vector3(0, 0.426, 0.206), "8daba4", 0.005)
	cover.name = "CrisperCover"
	cover.material_override = _glass("85a29a66")
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cover.layers |= LAMP_LAYER
	for z: float in [0.063, 0.351]:
		var edge := Geo.rounded_box(root, Vector3(0.659, 0.021, 0.019),
			Vector3(0, 0.422, z), NICKEL, 0.006)
		edge.material_override = _nickel()
		edge.layers |= LAMP_LAYER
	# Both sides of the molded drawer are visible through its shallow cover.
	var tray := _mold(root, "Crisper", [
		Vector4(0.277, -0.314, -0.09, 0.196),
		Vector4(0.295, -0.332, -0.072, 0.2),
		Vector4(0.302, -0.339, -0.065, 0.212),
		Vector4(0.309, -0.346, -0.058, 0.398),
		Vector4(0.311, -0.348, -0.056, 0.406),
		Vector4(0.302, -0.339, -0.065, 0.406),
		Vector4(0.296, -0.333, -0.071, 0.219),
		Vector4(0.288, -0.325, -0.079, 0.208)
	], 0.033, _glass("665e57a0"), 2)
	tray.rotation_degrees.x = -90
	tray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lip := Geo.rounded_box(root, Vector3(0.609, 0.017, 0.021),
		Vector3(0, 0.401, 0.343), NICKEL, 0.006)
	lip.material_override = Chassis.finish(Chassis.SATIN, 0.68, 0.26)
	var recess := Geo.rounded_box(root, Vector3(0.19, 0.042, 0.013), Vector3(0, 0.377, 0.345), IVORY, 0.006)
	recess.material_override = _glass("372d23aa")
	_tube(root, "DrawerPull", [
		Vector3(-0.097, 0.399, 0.346), Vector3(-0.089, 0.351, 0.354),
		Vector3(0.089, 0.351, 0.354), Vector3(0.097, 0.399, 0.346)
	], 0.003, Vector3.BACK, _nickel())

static func _lamp(root: Node3D) -> void:
	var socket := Vector3(0.236, 1.247, 0.184)
	var cap := Geo.drum(root, 0.069, 0.019, socket, NICKEL, Vector3.ZERO, 32, 1.04)
	cap.material_override = _nickel()
	var lens := SphereMesh.new()
	lens.radius = 0.049
	lens.height = 0.116
	lens.radial_segments = 24
	lens.rings = 12
	var bulb := _piece(root, lens, "LampGlass", Geo.material("ffe5af", true))
	bulb.position = socket + Vector3.DOWN * 0.028
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 12:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12)
		_tube(root, "Guard%d" % i, [
			socket + radial * 0.055,
			socket + radial * 0.055 + Vector3.DOWN * 0.059,
			socket + radial * 0.041 + Vector3.DOWN * 0.089,
			socket + Vector3.DOWN * 0.092
		], 0.0026, radial.cross(Vector3.UP), Chassis.finish("d9a661", 0.5, 0.31))
	# Keep the warm pool inside the liner even with the door still attached.
	var light := OmniLight3D.new()
	light.position = socket + Vector3.DOWN * 0.097
	light.light_cull_mask = LAMP_LAYER
	light.light_color = Color("ffc47a")
	light.light_energy = 0.33
	light.omni_range = 0.69
	light.omni_attenuation = 0.82
	light.light_specular = 0.24
	root.add_child(light)


# Smoothly bent round stock. A short quadratic elbow joins each pair of
# straight runs, so highlights follow the curve without seams at the bend.
static func _tube(root: Node3D, label: String, path: Array[Vector3], radius: float,
		normal: Vector3, mat: Material) -> void:
	var points := PackedVector3Array([path.front()])
	for i in range(1, path.size() - 1):
		var a := path[i - 1] - path[i]
		var b := path[i + 1] - path[i]
		var bend := minf(0.06, minf(a.length(), b.length()) * 0.45)
		for j in 7:
			var t := j / 6.0
			points.append(path[i] + bend * (a.normalized() * (1.0 - t) * (1.0 - t) + b.normalized() * t * t))
	points.append(path.back())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 10
	for row in points.size():
		var axis := (points[mini(row + 1, points.size() - 1)] - points[maxi(row - 1, 0)]).normalized()
		var arm := normal.slide(axis).normalized()
		for i in SIDES:
			var direction := arm.rotated(axis, TAU * i / SIDES)
			tool.set_normal(direction)
			tool.add_vertex(points[row] + direction * radius)
		if row > 0:
			for i in SIDES:
				var p := (row - 1) * SIDES + i
				var q := (row - 1) * SIDES + (i + 1) % SIDES
				for idx: int in [p, p + SIDES, q + SIDES, p, q + SIDES, q]:
					tool.add_index(idx)
	_piece(root, tool.commit(), label, mat)

static func _clip(root: Node3D, at: Vector3, axis: Vector3) -> void:
	var pad := Geo.rounded_box(root, Vector3(0.031, 0.024, 0.032),
		at - Vector3.RIGHT * signf(at.x) * 0.021, Chassis.STEEL, 0.004)
	pad.material_override = Chassis.finish(Chassis.STEEL, 0.46, 0.36)
	var collar := Geo.drum(root, 0.019, 0.023, at, NICKEL, axis, 18)
	collar.material_override = Chassis.finish(Chassis.SATIN, 0.68, 0.26)

static func _board_logic(bay: Node3D) -> void:
	var logic := Geo.group(bay, -bay.position, "BoardLogic")
	var rubber := Chassis.finish("211e1d", 0.04, 0.58)
	# The shared board's gold fingers wrap its forward edge at z = +0.099.
	# The fixed terminal bank meets them from below so the board can lift out.
	var shoe := Geo.rounded_box(bay, Vector3(0.184, 0.015, 0.025),
		Vector3(0, 0, 0.127), Chassis.STEEL, 0.003)
	shoe.material_override = Chassis.finish(Chassis.STEEL, 0.46, 0.36)
	var terminal := Geo.rounded_box(logic, Vector3(0.194, 0.022, 0.028),
		Vector3(0, 1.931, 0.126), NICKEL, 0.005)
	terminal.name = "LogicConnector"
	terminal.material_override = Chassis.finish("766858", 0.11, 0.34)
	var slot := Geo.box(terminal, Vector3(0.183, 0.008, 0.012),
		Vector3(0, -0.003, -0.014), Geo.RUBBER)
	slot.material_override = rubber
	for side: int in [-1, 1]:
		for i in 6:
			var x := side * (0.008 + i * 0.016)
			var blade := Geo.box(terminal, Vector3(0.005, 0.0026, 0.017),
				Vector3(x, -0.003, -0.019), "c29a62")
			blade.material_override = Chassis.finish("c29a62", 0.63, 0.32)
	var crimp := Chassis.finish("737069", 0.25, 0.36)
	var boot := _wiring_box(logic, "LogicCrimp", Vector3(0.044, 0.009, 0.026),
		Vector3(0, 1.936, 0.140), crimp)
	for i in 3:
		_wiring_box(boot, "Fold", Vector3(0.036, 0.002, 0.002),
			Vector3(0, 0.005, -0.006 + i * 0.005), crimp)
	_logic_ribbon(logic, "LogicRibbon", [
		Vector3(0, 1.936, 0.148), Vector3(0, 1.936, 0.226),
		Vector3(-0.407, 1.936, 0.226), Vector3(-0.407, 1.875, 0.226),
		Vector3(-0.454, 1.875, 0.226), Vector3(-0.454, 1.410, 0.226)
	])
	var steel := Chassis.finish(Chassis.STEEL, 0.46, 0.36)
	# A tongue from the front rail catches the ribbon before it folds under
	# the upper side rail. Two outboard stays pick up the vertical run.
	_wiring_box(logic, "UpperSupport", Vector3(0.058, 0.009, 0.126),
		Vector3(-0.258, 1.929, 0.274), steel)
	_logic_saddle(logic, Vector3(-0.258, 1.941, 0.226), Vector3(0, 90, 0))
	for y: float in [1.761, 1.522]:
		_wiring_box(logic, "SideStay", Vector3(0.006, 0.016, 0.123),
			Vector3(-0.450, y, 0.278), steel)
		_logic_saddle(logic, Vector3(-0.460, y, 0.226), Vector3(90, -90, 0))
	_logic_branches(logic, steel, rubber, crimp)

static func _board_power(bay: Node3D) -> void:
	var power := Geo.group(bay, -bay.position, "BoardPower")
	var rubber := Chassis.finish("211e1d", 0.04, 0.58)
	var crimp := Chassis.finish("737069", 0.25, 0.36)
	var contact := Chassis.finish("b39458", 0.59, 0.34)
	# The rear edge has its own gold strip behind the orange header.
	var terminal := _wiring_box(power, "PowerConnector", Vector3(0.055, 0.021, 0.024),
		Vector3(0, 1.931, -0.118), rubber)
	var colors := ["675341", "a65335", "485951"]
	for i in 3:
		var lane := i - 1
		_wiring_box(terminal, "Contact", Vector3(0.006, 0.002, 0.014),
			Vector3(lane * 0.012, 0.002, 0.013), contact)
		_tube(power, "BoardWire%d" % i, [
			Vector3(lane * 0.013, 1.932, -0.126), Vector3(lane * 0.013, 1.932, -0.162),
			Vector3(lane * 0.005, 1.932, -0.210)
		], 0.003, Vector3.UP, Chassis.finish(colors[i], 0.03, 0.44))
	var x := 0.188
	_tube(power, "PowerSleeve", [
		Vector3(0, 1.932, -0.198), Vector3(0, 1.932, -0.256),
		Vector3(x, 1.932, -0.329), Vector3(x, 1.932, -0.404),
		Vector3(x, 1.847, -0.404), Vector3(x, 1.815, -0.433)
	], 0.009, Vector3.RIGHT, rubber)
	_wiring_box(power, "PowerStay", Vector3(0.047, 0.016, 0.110),
		Vector3(0, 1.919, -0.174), crimp)
	var collar := Geo.drum(power, 0.011, 0.013, Vector3(0, 1.932, -0.216), NICKEL, AXIS, 16)
	collar.material_override = _nickel()
	# A bracket under the rear rail carries the socket with the rear cover off.
	_wiring_box(power, "SocketBracket", Vector3(0.056, 0.084, 0.021),
		Vector3(x, 1.868, -0.435), crimp)
	var socket := _wiring_box(power, "RearPowerSocket", Vector3(0.065, 0.051, 0.029),
		Vector3(x, 1.807, -0.436), crimp)
	_wiring_box(socket, "Recess", Vector3(0.048, 0.032, 0.004), Vector3(0, 0, -0.014), rubber)
	for side: int in [-1, 1]:
		_wiring_box(socket, "SocketLip", Vector3(0.006, 0.043, 0.008),
			Vector3(side * 0.027, 0, -0.016), crimp)
		_wiring_box(socket, "SocketLip", Vector3(0.050, 0.005, 0.008),
			Vector3(0, side * 0.019, -0.016), crimp)
	for i in 3:
		_wiring_box(socket, "Blade", Vector3(0.004, 0.009, 0.002),
			Vector3((i - 1) * 0.012, 0.003 if i == 1 else -0.004, -0.016), contact)

static func _logic_branches(logic: Node3D, steel: Material, rubber: Material, crimp: Material) -> void:
	# The divider rail carries a three-way junction outside the freezer liner.
	var split := _wiring_box(logic, "LogicJunction", Vector3(0.026, 0.040, 0.078),
		Vector3(-0.447, 1.396, 0.226), rubber)
	_wiring_box(split, "Latch", Vector3(0.006, 0.019, 0.031), Vector3(-0.014, 0, 0), crimp)
	_logic_ribbon(logic, "ControlRibbon", [
		Vector3(-0.445, 1.402, 0.249), Vector3(-0.445, 1.402, 0.287),
		Vector3(-0.307, 1.402, 0.287), Vector3(-0.307, 1.402, 0.419)
	])
	_wiring_box(logic, "ControlPlug", Vector3(0.051, 0.011, 0.026),
		Vector3(-0.307, 1.404, 0.415), rubber)
	_logic_saddle(logic, Vector3(-0.307, 1.408, 0.346), Vector3.ZERO)
	# The other leg follows the divider to a narrow spine behind the shallow
	# liner, then folds across to the compressor's electrical terminal.
	var spine := -0.260
	_logic_ribbon(logic, "CompressorRibbon", [
		Vector3(-0.445, 1.402, 0.199), Vector3(-0.445, 1.402, -0.306),
		Vector3(spine, 1.402, -0.306), Vector3(spine, 1.402, -0.403),
		Vector3(spine, 0.555, -0.403), Vector3(0, 0.555, -0.403),
		Vector3(0, 0.280, -0.403), Vector3(0, 0.280, -0.382)
	])
	# Narrow both saddles to leave 3 mm to the left cover.
	_logic_saddle(logic, Vector3(-0.445, 1.407, 0.011), Vector3.ZERO, 0.044)
	_logic_saddle(logic, Vector3(-0.445, 1.407, -0.212), Vector3.ZERO, 0.044)
	# Flat steel stays sit between the back of the food liner and the ribbon.
	_wiring_box(logic, "RearSpine", Vector3(0.057, 1.302, 0.008),
		Vector3(spine, 0.735, -0.395), steel)
	for y: float in [0.107, 1.357]:
		_wiring_box(logic, "SpineFoot", Vector3(0.061, 0.027, 0.060),
			Vector3(spine, y, -0.410), steel)
	_wiring_box(logic, "CompressorBridge", Vector3(0.311, 0.056, 0.008),
		Vector3(spine * 0.5, 0.555, -0.395), steel)
	_wiring_box(logic, "CompressorStay", Vector3(0.055, 0.287, 0.008),
		Vector3(0, 0.420, -0.395), steel)
	for y: float in [1.187, 0.758]:
		_logic_saddle(logic, Vector3(spine, y, -0.407), Vector3(-90, 0, 0))
	_logic_saddle(logic, Vector3(0, 0.387, -0.407), Vector3(-90, 0, 0))
	var plug := _wiring_box(logic, "CompressorPlug", Vector3(0.052, 0.035, 0.038),
		Vector3(0, 0.280, -0.392), rubber)
	# The front face is flush with the vessel clear of the two copper ports.
	_wiring_box(plug, "Latch", Vector3(0.026, 0.012, 0.006), Vector3(0, 0, -0.019), crimp)

static func _wiring_box(root: Node3D, label: String, size: Vector3, at: Vector3,
		finish: Material) -> MeshInstance3D:
	var radius := minf(0.004, minf(size.x, minf(size.y, size.z)) * 0.4)
	var box := Geo.rounded_box(root, size, at, Chassis.STEEL, radius)
	box.name = label
	box.material_override = finish
	return box

static func _logic_saddle(root: Node3D, at: Vector3, orient: Vector3, width := 0.052) -> void:
	var saddle := Geo.group(root, at, "LogicSaddle")
	saddle.rotation_degrees = orient
	var bridge := Geo.rounded_box(saddle, Vector3(width, 0.003, 0.013),
		Vector3.ZERO, NICKEL, 0.001)
	bridge.name = "Bridge"
	bridge.material_override = _nickel()
	var foot_width := (width - 0.036) * 0.5
	for side: int in [-1, 1]:
		var foot := Geo.rounded_box(saddle, Vector3(foot_width, 0.010, 0.013),
			Vector3(side * (width - foot_width) * 0.5, -0.004, 0), NICKEL, 0.001)
		foot.name = "Foot%d" % side
		foot.material_override = _nickel()

static func _logic_ribbon(root: Node3D, label: String, path: Array[Vector3]) -> void:
	var points := PackedVector3Array([path.front()])
	for i in range(1, path.size() - 1):
		var incoming := path[i - 1] - path[i]
		var outgoing := path[i + 1] - path[i]
		var bend := minf(0.040, minf(incoming.length(), outgoing.length()) * 0.45)
		for j in 9:
			var t := j / 8.0
			points.append(path[i] + bend * (incoming.normalized() * (1.0 - t) * (1.0 - t)
				+ outgoing.normalized() * t * t))
	points.append(path.back())
	# One bonded strip with three raised crowns, thin valleys and a marked edge.
	var section: Array[Vector2] = [
		Vector2(-0.018, 0), Vector2(-0.016, 0.0018), Vector2(-0.012, 0.0026),
		Vector2(-0.006, 0.0015), Vector2(0, 0.0026), Vector2(0.006, 0.0015),
		Vector2(0.012, 0.0026), Vector2(0.016, 0.0018), Vector2(0.018, 0),
		Vector2(0.015, -0.0015), Vector2(-0.015, -0.0015)
	]
	var tones: Array[Color] = [
		Color("a9563b"), Color("b55e41"), Color("d3c3a9"), Color("b4a893"),
		Color("dbd0b9"), Color("b4a893"), Color("c2c0ad"), Color("b2ad99"),
		Color("a59b85"), Color("bcb19b"), Color("b7a48b")
	]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := (path[1] - path[0]).normalized()
	var across := previous.cross(Vector3.UP).normalized()
	var count := section.size()
	for row in points.size():
		var tangent := (points[mini(row + 1, points.size() - 1)] - points[maxi(row - 1, 0)]).normalized()
		across = Quaternion(previous, tangent) * across
		previous = tangent
		var face := across.cross(tangent).normalized()
		for i in count:
			tool.set_color(tones[i])
			tool.add_vertex(points[row] + across * section[i].x + face * section[i].y)
		if row > 0:
			for i in count:
				var a := (row - 1) * count + i
				var b := (row - 1) * count + (i + 1) % count
				for index: int in [a, a + count, b + count, a, b + count, b]:
					tool.add_index(index)
	tool.generate_normals()
	var insulation := StandardMaterial3D.new()
	insulation.vertex_color_use_as_albedo = true
	insulation.vertex_color_is_srgb = true
	insulation.roughness = 0.59
	_piece(root, tool.commit(), label, insulation)

static func _compressor_lines(cage: Node3D) -> void:
	var copper := Chassis.finish(COPPER, 0.6, 0.27)
	var satin := Chassis.finish(Chassis.SATIN, 0.68, 0.26)
	for side: int in [-1, 1]:
		# Short elbow against each C1 port. The bore faces into the empty
		# cradle when disconnected. Keep the outside clear of the rear cover.
		var port := Vector3(side * 0.063, 0.308, -0.446)
		var elbow := port + Vector3.FORWARD * 0.009
		Geo.drum(cage, 0.015, 0.018, elbow, COPPER, AXIS, 24).material_override = copper
		Geo.drum(cage, 0.016, 0.005, port + Vector3.FORWARD * 0.002, NICKEL, AXIS, 24).material_override = satin
		var bore := Geo.drum(cage, 0.009, 0.002, port, Geo.RUBBER, AXIS, 24)
		bore.material_override = Chassis.finish("181310", 0, 0.8)
		# Rise inside the bolt columns, then sweep out above the heads to
		# swivel fittings set in the rear posts. Both runs stay on the cage.
		var socket := Vector3(side * 0.4, 0.429, -0.437)
		_tube(cage, "CompressorLine%d" % side, [
			elbow, Vector3(elbow.x, 0.498, elbow.z), Vector3(side * 0.235, 0.498, elbow.z),
			Vector3(side * 0.328, socket.y, socket.z), socket
		], 0.0085, Vector3.BACK, copper)
		var hub := Geo.drum(cage, 0.025, 0.032, socket, Chassis.STEEL, ACROSS, 24)
		hub.material_override = Chassis.finish(Chassis.STEEL, 0.46, 0.36)
		var collar := Geo.drum(cage, 0.016, 0.022, socket - Vector3.RIGHT * side * 0.026, NICKEL, ACROSS, 24)
		collar.material_override = satin

static func _lines(root: Node3D, freezer: bool) -> void:
	var copper := Chassis.finish(COPPER, 0.6, 0.27)
	var rubber := Chassis.finish("211e1d", 0.04, 0.58)
	var high := 1.72 if freezer else 1.218
	var low := 1.448 if freezer else 0.197
	var pipe_rear := 0.049 if freezer else -0.265
	var loom_rear := 0.15 if freezer else -0.155
	# Each liner carries both its pipework and its own terminal blocks.
	# Nothing bridges the join across the centre frame rail.
	for side: int in [-1, 1]:
		var x := side * 0.432
		var feed := "CoolingLine" if side < 0 else "ReturnLine"
		var loom := "WiringLoom" if side < 0 else "ReturnLoom"
		var top := Vector3(x, high, 0.278)
		var foot := Vector3(x, low, 0.248)
		var feed_path: Array[Vector3] = [top, Vector3(x, high, pipe_rear)]
		if not freezer:
			feed_path.append_array([Vector3(x, 0.560, pipe_rear), Vector3(x, 0.485, 0.049)])
		var lower_pipe := pipe_rear if freezer else 0.049
		feed_path.append_array([Vector3(x, low + 0.12, lower_pipe), Vector3(x, low + 0.064, 0.214), foot])
		_tube(root, feed, feed_path, 0.013, Vector3.RIGHT, copper)
		_clip(root, top, AXIS)
		_clip(root, foot, Vector3.ZERO)
		var start := Vector3(x, high - 0.061, 0.27)
		var end := Vector3(x, low + 0.135, 0.27)
		var loom_path: Array[Vector3] = [start, Vector3(x, start.y, loom_rear)]
		if not freezer:
			loom_path.append_array([Vector3(x, 0.600, loom_rear), Vector3(x, 0.525, 0.15)])
		loom_path.append_array([Vector3(x, end.y, 0.15), end])
		_tube(root, loom, loom_path, 0.012, Vector3.RIGHT, rubber)
		_clip(root, start, AXIS)
		_clip(root, end, AXIS)
		if freezer:
			_loop_ribs(root, x, end.y + 0.05, start.y - 0.04, loom_rear)
		else:
			_loop_ribs(root, x, end.y + 0.05, 0.49, 0.15)
			_loop_ribs(root, x, 0.64, start.y - 0.04, loom_rear)
		_clip(root, Vector3(x, (high + low) * 0.5 + 0.023, pipe_rear), Vector3.ZERO)
		if freezer:
			var inlet := Vector3(x, 1.835, 0.27)
			var outlet := Vector3(x, 1.465, -0.035)
			_tube(root, "Evaporator%d" % side, [
				inlet, Vector3(x, 1.835, -0.285), Vector3(x, 1.465, -0.285), outlet
			], 0.011, Vector3.RIGHT, rubber)
			_clip(root, inlet, AXIS)
			_clip(root, outlet, AXIS)
		else:
			_clip(root, Vector3(x, 1.07, pipe_rear), Vector3.ZERO)
			_clip(root, Vector3(x, 0.84, loom_rear), Vector3.ZERO)
			_clip(root, Vector3(x, 0.40, lower_pipe), Vector3.ZERO)

static func _loop_ribs(root: Node3D, x: float, bottom: float, top: float, z: float) -> void:
	for i in maxi(0, floori((top - bottom) / 0.015)):
		var rib := Geo.drum(root, 0.014, 0.006, Vector3(x, bottom + i * 0.015, z),
			Geo.RUBBER, Vector3.ZERO, 12)
		rib.material_override = Chassis.finish("342f2b", 0.08, 0.47)
