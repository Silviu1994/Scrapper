extends RefCounted

const WOOD := preload("res://data/materials/furniture_wood.gdshader")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const LEG := 0.06
const RAIL := 0.06
const RAIL_DEPTH := 0.036
const TAB := Vector3(0.14, 0.008, 0.2)
# The legs face down, towards their screws. Draw them standing up.
const STANDING := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
const TWILL := "696f54"
const PIPING := "a2a283"
static var _wood_horizontal: ShaderMaterial
static var _wood_vertical: ShaderMaterial
const MATTRESS := "c9c3ae"
const BLANKET := "8a5f52"
const PILLOW := "ddd8c6"
# Chair and bed frames: square tube, the back posts or headboard at local -Z.
const TUBE := 0.045
const BED_TUBE := 0.06
static var _cloths := {}
const CERAMIC := "e4e2da"
const CHROME := "bfc7cb"
static var _glass: StandardMaterial3D

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"legs":
			_legs(root, spec)
		"top":
			_wood(root, size, Vector3.ZERO, 0.021)
			# Three join lines read as wide laminated boards without raised trim.
			for y: float in [-size.y * 0.256, 0.0, size.y * 0.256]:
				Geo.box(root, Vector3(size.x - 0.045, 0.002, 0.001), Vector3(0, y, size.z * 0.5), "8c6241")
			for hole: Vector3 in spec.get("holes", []):
				Geo.drum(root, 0.009, 0.002, Vector3(hole.x, hole.y, -size.z * 0.5), Sol.INK, Vector3(90, 0, 0), 12)
		"chair_seat":
			_seat(root, size)
		"bowl":
			_toilet(root)
		"tap":
			_tap(root)
		"basin":
			_basin(root, size)
		"sofa_seat", "sofa_back":
			_cushions(root, size, spec.key == "sofa_seat", true)
		"armchair_seat", "armchair_back":
			_cushions(root, size, spec.key == "armchair_seat", false)
		"mattress":
			_cloth(root, size, Vector3.ZERO, MATTRESS, 0.045)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(0.005, 0.008, size.z - 0.1), Vector3(side * (size.x * 0.5 - 0.0015), 0, 0), TWILL)
				Geo.box(root, Vector3(size.x - 0.1, 0.008, 0.005), Vector3(0, 0, side * (size.z * 0.5 - 0.0015)), TWILL)
		"bedding":
			# The load is the pillow and the blanket turned down below it.
			var floor_y := -size.y * 0.5
			var length := size.z * 0.7
			_cloth(root, Vector3(size.x, 0.035, length), Vector3(0, floor_y + 0.0175, (size.z - length) * 0.5), BLANKET, 0.015)
			_cloth(root, Vector3(size.x, 0.02, 0.16), Vector3(0, floor_y + 0.038, size.z * 0.5 - length + 0.08), PILLOW, 0.008)
			# A double bed has two pillows side by side.
			var pillows := [-0.37, 0.37] if size.x > 1.2 else [0.0]
			for x: float in pillows:
				_cloth(root, Vector3(0.62, size.y, 0.36), Vector3(x, 0, -size.z * 0.5 + 0.22), PILLOW, 0.045)
		"screen":
			_screen(root)
		"shower_pipe":
			_shower_pipe(root)
		"tray":
			_tray(root, size)
		"side_plinth":
			_wood(root, size, Vector3.ZERO, 0.024, true)
			# A dark recessed grip and rubber pads stay with the pedestal.
			Geo.box(root, Vector3(0.15, 0.017, 0.004), Vector3(0, 0.125, size.z * 0.5), "503827")
			for x: float in [-0.16, 0.16]:
				for z: float in [-0.16, 0.16]:
					Geo.drum(root, 0.025, 0.009, Vector3(x, size.y * 0.5 - 0.004, z), Geo.RUBBER)
		"chair_back", "headboard":
			_wood(root, size, Vector3.ZERO, 0.012)
		"chair_frame", "bed_frame", "sofa_frame", "armchair_frame", "sink_stand":
			_frame(root, spec)
		_:
			_wood(root, size, Vector3.ZERO, 0.012, true)

# Four legs, the rails between them, then a tab in each corner for a screw up into the top.
static func leg_sections(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	var size := Vector3(spec.size.x, spec.size.z, spec.size.y)
	var foot := (size - Vector3.ONE * LEG) * 0.5
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			sections.append(_centered(Vector3(x * foot.x, 0, z * foot.z), Vector3(LEG, size.y, LEG)))
	var y := (size.y - RAIL) * 0.5
	for side: int in [-1, 1]:
		var z := side * (size.z * 0.5 - 0.005 - RAIL_DEPTH * 0.5)
		sections.append(_centered(Vector3(0, y, z), Vector3(size.x - LEG * 2, RAIL, RAIL_DEPTH)))
		sections.append(_centered(Vector3(side * foot.x, y, 0), Vector3(LEG, RAIL, size.z - LEG * 2)))
	for point: Vector2 in spec.points:
		sections.append(_centered(Vector3(point.x, (size.y - TAB.y) * 0.5, point.y), TAB))
	return sections

static func collision(spec: Dictionary) -> Array[AABB]:
	if spec.key == "tap":
		return tap_sections()
	if spec.key == "screen":
		return screen_sections()
	if spec.key == "shower_pipe":
		return shower_pipe_sections()
	if spec.key != "legs":
		return frame_sections(spec)
	var sections: Array[AABB] = []
	for section in leg_sections(spec):
		sections.append(Transform3D(STANDING, Vector3.ZERO) * section)
	return sections

# Legs and posts first, then the rails and slats.
static func frame_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key in ["sofa_frame", "armchair_frame"]:
		return _sofa_sections(spec.size)
	if spec.key == "sink_stand":
		return _stand_sections(spec.size)
	var sections: Array[AABB] = []
	var size: Vector3 = spec.size
	var floor_y := -size.y * 0.5
	var bed: bool = spec.key == "bed_frame"
	var tube := BED_TUBE if bed else TUBE
	var x := (size.x - tube) * 0.5
	var z := (size.z - tube) * 0.5
	# The back pair holds the backrest or headboard. The front pair stops under the load.
	var front := 0.36 if bed else 0.47
	var deck := 0.32 if bed else 0.415
	var side_rail := deck - 0.03 if bed else 0.44
	var side_width := tube * 0.8 if bed else tube
	for side: int in [-1, 1]:
		sections.append(_centered(Vector3(side * x, 0, -z), Vector3(tube, size.y, tube)))
		sections.append(_centered(Vector3(side * x, floor_y + front * 0.5, z), Vector3(tube, front, tube)))
	for side: int in [-1, 1]:
		sections.append(_centered(Vector3(side * x, floor_y + side_rail, 0), Vector3(side_width, 0.06, size.z - tube * 2)))
		sections.append(_centered(Vector3(0, floor_y + deck - 0.03, side * z), Vector3(size.x - tube * 2, 0.06, tube * 0.8)))
	if bed:
		for i in 7:
			sections.append(_centered(Vector3(0, floor_y + deck - 0.01, -0.75 + i * 0.25), Vector3(size.x - tube * 2, 0.02, 0.09)))
	# A wide bed would sag: a beam under the slats, standing on a middle leg.
	if bed and size.x > 1.2:
		sections.append(_centered(Vector3(0, floor_y + deck - 0.05, 0), Vector3(tube * 0.8, 0.06, size.z - tube * 2)))
		sections.append(_centered(Vector3(0, floor_y + (deck - 0.08) * 0.5, 0), Vector3(tube, deck - 0.08, tube)))
	return sections

# Base plate, column and spout. Local Z is up and -Y is the front.
static func tap_sections() -> Array[AABB]:
	return [_centered(Vector3(0, 0, -0.034), Vector3(0.18, 0.06, 0.012)),
		_centered(Vector3(0, 0, -0.003), Vector3(0.036, 0.036, 0.07)),
		_centered(Vector3(0, -0.05, 0.026), Vector3(0.028, 0.09, 0.024))]

static func _tap(root: Node3D) -> void:
	for section in tap_sections():
		Geo.rounded_box(root, section.size, section.get_center(), CHROME, 0.004)
	Geo.box(root, Vector3(0.07, 0.014, 0.008), Vector3(0, 0.004, 0.036), Sol.ORANGE)

# Two panes round one corner, with a gap at the front to step in.
static func screen_sections() -> Array[AABB]:
	return [_centered(Vector3(0.25, 0, 0.485), Vector3(0.5, 1.9, 0.02)),
		_centered(Vector3(0.485, 0, -0.01), Vector3(0.02, 1.9, 0.97))]

static func _screen(root: Node3D) -> void:
	if not _glass:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color("a9d3d955")
		_glass.roughness = 0.08
	for section in screen_sections():
		var pane := Geo.rounded_box(root, section.size, section.get_center(), CHROME, 0.006)
		pane.material_override = _glass
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Metal edges show where the glass is.
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(section.size.x + 0.004, 0.025, section.size.z + 0.004),
				section.get_center() + Vector3(0, side * (section.size.y - 0.025) * 0.5, 0), CHROME)
	for at: Vector3 in [Vector3(0.01, 0, 0.485), Vector3(0.485, 0, 0.485), Vector3(0.485, 0, -0.485)]:
		Geo.box(root, Vector3(0.024, 1.9, 0.024), at, CHROME)

# Base plate, riser, arm, head and mixer. Local Z is up and -Y is the front.
static func shower_pipe_sections() -> Array[AABB]:
	return [_centered(Vector3(0, 0.1, -0.984), Vector3(0.2, 0.12, 0.012)),
		_centered(Vector3(0, 0.1, -0.012), Vector3(0.04, 0.04, 1.93)),
		_centered(Vector3(0, -0.02, 0.955), Vector3(0.03, 0.24, 0.03)),
		_centered(Vector3(0, -0.08, 0.93), Vector3(0.16, 0.16, 0.025)),
		_centered(Vector3(0, 0.06, -0.01), Vector3(0.14, 0.05, 0.07))]

static func _shower_pipe(root: Node3D) -> void:
	var sections := shower_pipe_sections()
	for i in sections.size():
		if i != 3:
			Geo.rounded_box(root, sections[i].size, sections[i].get_center(), CHROME, 0.004)
	# A round rose under the arm, and the mixer handle.
	Geo.drum(root, 0.085, 0.025, sections[3].get_center(), CHROME, Vector3(90, 0, 0))
	Geo.box(root, Vector3(0.03, 0.03, 0.09), Vector3(0, 0.02, -0.01), Sol.ORANGE)

# A shallow basin with a raised rim, and a ledge at the back for the pipe.
static func _tray(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Geo.rounded_box(root, Vector3(size.x, 0.07, size.z), Vector3(0, -half.y + 0.035, 0), CERAMIC, 0.02)
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(0.05, size.y, size.z), Vector3(side * (half.x - 0.025), 0, 0), CERAMIC, 0.018)
		Geo.rounded_box(root, Vector3(size.x, size.y, 0.05), Vector3(0, 0, side * (half.z - 0.025)), CERAMIC, 0.018)
	Geo.rounded_box(root, Vector3(0.3, size.y, 0.18), Vector3(0, 0, -half.z + 0.09), CERAMIC, 0.018)
	Geo.drum(root, 0.05, 0.004, Vector3(0, -half.y + 0.072, 0), CHROME)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.011, 0.002, Vector3(side * 0.065, half.y + 0.001, -0.42), Sol.INK)

# A closed surface through rings listed as [height, half width, half depth, forward].
# Power 2 gives an oval, higher powers a rounded rectangle. Y is up.
static func _loft(root: Node3D, rings: Array, power: float, color: String) -> void:
	const SIDES := 32
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in rings:
		for i in SIDES:
			var turn := Vector2.from_angle(TAU * i / SIDES)
			var at := Vector3(signf(turn.x) * pow(absf(turn.x), 2.0 / power) * ring[1], ring[0],
				signf(turn.y) * pow(absf(turn.y), 2.0 / power) * ring[2] + (ring[3] if ring.size() > 3 else 0.0))
			surface.set_uv(Vector2(at.x, at.z))
			surface.add_vertex(at)
	for row in rings.size() - 1:
		for i in SIDES:
			var a := row * SIDES + i
			var b := row * SIDES + (i + 1) % SIDES
			for index: int in [a, b, b + SIDES, a, b + SIDES, a + SIDES]:
				surface.add_index(index)
	surface.generate_normals()
	Geo.mesh_node(root, surface.commit(), Vector3.ZERO, color, Vector3.ZERO, false)

# All one casting: foot, waist, oval bowl and water, seat, tank and lid.
static func _toilet(root: Node3D) -> void:
	# Heights below are measured from 0.21 m above the floor.
	var base := Geo.group(root, Vector3(0, -0.19, 0), "Base")
	_loft(base, [[-0.21, 0.0, 0.0, -0.04], [-0.21, 0.11, 0.185, -0.04], [-0.185, 0.115, 0.19, -0.04],
		[-0.15, 0.095, 0.165, -0.04], [-0.06, 0.085, 0.14, -0.025], [0.02, 0.115, 0.17, 0.02],
		[0.09, 0.163, 0.215, 0.085], [0.15, 0.186, 0.24, 0.105], [0.195, 0.19, 0.245, 0.105],
		[0.21, 0.175, 0.228, 0.105], [0.21, 0.138, 0.18, 0.115], [0.195, 0.125, 0.165, 0.115],
		[0.14, 0.1, 0.13, 0.11], [0.09, 0.05, 0.06, 0.1], [0.09, 0.0, 0.0, 0.1]], 2.2, CERAMIC)
	_loft(base, [[0.02, 0.0, 0.0, -0.18], [0.02, 0.07, 0.07, -0.18], [0.11, 0.11, 0.09, -0.23],
		[0.17, 0.168, 0.11, -0.238], [0.2, 0.17, 0.112, -0.238], [0.21, 0.16, 0.102, -0.238],
		[0.21, 0.0, 0.0, -0.238]], 3.5, CERAMIC)
	_loft(base, [[0.148, 0.105, 0.138, 0.11], [0.149, 0.0, 0.0, 0.11]], 2.2, "7f9aa0")
	# The seat ring and its hinge.
	_loft(base, [[0.205, 0.125, 0.165, 0.115], [0.205, 0.186, 0.236, 0.105], [0.224, 0.19, 0.24, 0.105],
		[0.235, 0.174, 0.224, 0.107], [0.235, 0.14, 0.182, 0.113], [0.224, 0.125, 0.165, 0.115],
		[0.205, 0.125, 0.165, 0.115]], 2.2, CERAMIC)
	Geo.rounded_box(base, Vector3(0.25, 0.03, 0.064), Vector3(0, 0.22, -0.12), CERAMIC, 0.012)
	# Tank and lid.
	_loft(base, [[0.2, 0.0, 0.0, -0.255], [0.2, 0.178, 0.078, -0.255], [0.23, 0.19, 0.087, -0.255],
		[0.54, 0.2, 0.095, -0.255], [0.54, 0.0, 0.0, -0.255]], 4.0, CERAMIC)
	_loft(base, [[0.54, 0.0, 0.0, -0.255], [0.54, 0.192, 0.087, -0.255], [0.557, 0.2, 0.095, -0.255],
		[0.575, 0.2, 0.095, -0.255], [0.586, 0.19, 0.086, -0.255], [0.59, 0.17, 0.07, -0.255],
		[0.59, 0.0, 0.0, -0.255]], 4.0, CERAMIC)

# Four walls round a floor, with a wide deck at the back for the tap.
static func _basin(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Geo.rounded_box(root, Vector3(size.x, 0.04, size.z), Vector3(0, -half.y + 0.02, 0), CERAMIC, 0.015)
	Geo.rounded_box(root, Vector3(size.x, size.y, 0.14), Vector3(0, 0, -half.z + 0.07), CERAMIC, 0.015)
	Geo.rounded_box(root, Vector3(size.x, size.y, 0.04), Vector3(0, 0, half.z - 0.02), CERAMIC, 0.015)
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(0.05, size.y, size.z - 0.14), Vector3(side * (half.x - 0.025), 0, 0.05), CERAMIC, 0.015)
	Geo.drum(root, 0.022, 0.004, Vector3(0, -half.y + 0.041, 0.05), CHROME)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.011, 0.002, Vector3(side * 0.065, half.y + 0.001, -0.17), Sol.INK)

static func _stand_sections(size: Vector3) -> Array[AABB]:
	var sections: Array[AABB] = []
	var floor_y := -size.y * 0.5
	var x := (size.x - TUBE) * 0.5
	var z := (size.z - TUBE) * 0.5
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			sections.append(_centered(Vector3(side * x, 0, end * z), Vector3(TUBE, size.y, TUBE)))
	# Rails under the basin, and a low pair that stiffens the legs.
	for height: float in [size.y - 0.025, 0.18]:
		for side: int in [-1, 1]:
			sections.append(_centered(Vector3(0, floor_y + height, side * z), Vector3(size.x - TUBE * 2, 0.05, TUBE * 0.8)))
			sections.append(_centered(Vector3(side * x, floor_y + height, 0), Vector3(TUBE * 0.8, 0.05, size.z - TUBE * 2)))
	return sections

# The front posts carry the arm rails, the back posts the backrest.
static func _sofa_sections(size: Vector3) -> Array[AABB]:
	var sections: Array[AABB] = []
	var floor_y := -size.y * 0.5
	var x := (size.x - BED_TUBE) * 0.5
	var z := (size.z - BED_TUBE) * 0.5
	var across := size.x - BED_TUBE * 2
	var along := size.z - BED_TUBE * 2
	for side: int in [-1, 1]:
		sections.append(_centered(Vector3(side * x, 0, -z), Vector3(BED_TUBE, size.y, BED_TUBE)))
		sections.append(_centered(Vector3(side * x, floor_y + 0.29, z), Vector3(BED_TUBE, 0.58, BED_TUBE)))
	for side: int in [-1, 1]:
		sections.append(_centered(Vector3(0, floor_y + 0.25, side * z), Vector3(across, 0.06, BED_TUBE * 0.8)))
		sections.append(_centered(Vector3(side * x, floor_y + 0.55, 0), Vector3(BED_TUBE, 0.06, along)))
	for side: int in [-1, 1]:
		sections.append(_centered(Vector3(side * x, floor_y + 0.25, 0), Vector3(BED_TUBE * 0.8, 0.06, along)))
	for height: float in [0.5, 0.77]:
		sections.append(_centered(Vector3(0, floor_y + height, -z), Vector3(across, 0.06, BED_TUBE * 0.8)))
	# A slat every 0.2 m, centred: nine in the sofa, three in the armchair.
	var slats := int((across - 0.09) / 0.2) + 1
	for i in slats:
		sections.append(_centered(Vector3((i - (slats - 1) * 0.5) * 0.2, floor_y + 0.27, 0), Vector3(0.09, 0.02, along)))
	return sections

# One load: a single cushion, or a pair side by side.
static func _cushions(root: Node3D, size: Vector3, seat: bool, pair: bool) -> void:
	var width := size.x * 0.5 - 0.006 if pair else size.x
	for side: int in ([-1, 1] if pair else [0]):
		var at := Vector3(side * (size.x - width) * 0.5, 0, 0)
		_cloth(root, Vector3(width, size.y, size.z), at, TWILL, 0.05)
		# Piping round the face people see.
		var face := Vector3(0, size.y * 0.5 - 0.004, 0) if seat else Vector3(0, 0, size.z * 0.5 - 0.004)
		var run := size.z if seat else size.y
		for edge: int in [-1, 1]:
			var rise := Vector3(0, 0, edge * (run * 0.5 - 0.045)) if seat else Vector3(0, edge * (run * 0.5 - 0.045), 0)
			Geo.box(root, Vector3(width - 0.09, 0.006, 0.006), at + face + rise, PIPING)

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var floor_y := -size.y * 0.5
	var bed: bool = spec.key == "bed_frame"
	var sections := frame_sections(spec)
	for i in sections.size():
		var center := sections[i].get_center()
		var tint := Sol.IRON if i < 4 else (Sol.CREAM if i < 8 else Sol.STEEL)
		Sol.plate(root, sections[i].size, center, tint, 0.008 if i < 8 else 0.002)
		if i < 4:
			var tube := sections[i].size.x
			Geo.box(root, Vector3(tube + 0.008, 0.03, tube + 0.008), Vector3(center.x, floor_y + 0.015, center.z), Geo.RUBBER)
			Geo.box(root, Vector3(tube + 0.004, 0.02, tube + 0.004), Vector3(center.x, floor_y + 0.12, center.z), Sol.ORANGE)
	# Empty holes on the back of the posts, seen once the screws are out.
	for hole: Vector3 in spec.get("holes", []):
		Geo.drum(root, 0.009, 0.002, Vector3(hole.x, hole.y, -size.z * 0.5), Sol.INK, Vector3(90, 0, 0), 12)
	# And where the seat screws went through the side rails.
	for tab: Dictionary in spec.get("lid_tabs", []):
		Geo.drum(root, 0.009, 0.002, tab.rim, Sol.INK, Vector3(0, 0, 90), 12)
	var sofa: bool = spec.key in ["sofa_frame", "armchair_frame"]
	var stand: bool = spec.key == "sink_stand"
	var tag_height := 0.29 if bed else (0.25 if sofa else (size.y - 0.025 if stand else 0.39))
	Sol.tag(root, Vector3(0, floor_y + tag_height, size.z * 0.5 - 0.003), 0.12,
		"B1" if bed else (("A1" if spec.key == "armchair_frame" else "S1") if sofa else ("W1" if stand else "C1")))

# The part lies on its side so its rim screws face left and right. Draw it flat.
static func _seat(root: Node3D, part: Vector3) -> void:
	var pad := Geo.group(root, Vector3.ZERO, "Seat")
	pad.basis = Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)
	var size := Vector3(part.y, part.z, part.x)
	_cloth(pad, size, Vector3.ZERO, TWILL, 0.025)
	for side: int in [-1, 1]:
		Geo.box(pad, Vector3(size.x - 0.07, 0.005, 0.004), Vector3(0, 0.018, side * (size.z * 0.5 - 0.002)), PIPING)
		Geo.box(pad, Vector3(0.004, 0.005, size.z - 0.07), Vector3(side * (size.x * 0.5 - 0.002), 0.018, 0), PIPING)

static func _cloth(root: Node3D, size: Vector3, center: Vector3, color: String, radius: float) -> void:
	if not _cloths.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(color)
		material.roughness = 0.98
		_cloths[color] = material
	Geo.rounded_box(root, size, center, color, radius).material_override = _cloths[color]

static func _centered(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func _legs(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Stand")
	stand.basis = STANDING
	var height: float = spec.size.z
	var sections := leg_sections(spec)
	for i in sections.size():
		var center := sections[i].get_center()
		var tint := Sol.IRON if i < 4 else (Sol.CREAM if i < 8 else Sol.STEEL)
		Sol.plate(stand, sections[i].size, center, tint, 0.008 if i < 8 else 0.002)
		if i < 4:
			Geo.box(stand, Vector3(LEG + 0.008, 0.03, LEG + 0.008), Vector3(center.x, 0.015 - height * 0.5, center.z), Geo.RUBBER)
			Geo.box(stand, Vector3(LEG + 0.004, 0.02, LEG + 0.004), Vector3(center.x, 0.12 - height * 0.5, center.z), Sol.ORANGE)
	Sol.tag(stand, Vector3(0, (height - RAIL) * 0.5, spec.size.y * 0.5 - 0.003), 0.12, "T1")

static func _wood(root: Node3D, size: Vector3, center: Vector3, radius: float, upright := false) -> void:
	if not _wood_horizontal:
		_wood_horizontal = ShaderMaterial.new()
		_wood_horizontal.shader = WOOD
		_wood_vertical = _wood_horizontal.duplicate()
		_wood_vertical.set_shader_parameter("vertical_grain", true)
	var board := Geo.rounded_box(root, size, center, "9e6843", radius)
	board.material_override = _wood_vertical if upright else _wood_horizontal
