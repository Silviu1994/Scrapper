extends "res://scripts/salvage/appliance.gd"

const Fridge := preload("res://scripts/salvage/fridge_art.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Tubes := preload("res://scripts/salvage/fridge_interior_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")

const AXIS := Vector3(90, 0, 0)
const CORNER_STEPS := 12
const RING := 4 * (CORNER_STEPS + 1)
const SCREEN := Vector3(-0.076, 0.023, 0)
const CONTROLS_X := 0.363
const DISPLAY_PORT := Vector3(-0.285, 0.192, 0.039)
const CONTROLS_PORT := Vector3(0.315, -0.170, 0.064)

static var _enamel := Geo.rust_material("e4caa7")
static var _graphite := Finish.finish("2e3232", 0.18, 0.37)
static var _trim := Finish.finish("777c76", 0.61, 0.31)
static var _gasket := Finish.finish("171b1b", 0.0, 0.69)
static var _back_finish := Geo.rust_material("4d514f")
static var _steel := Geo.rust_material("747e7d", true)
static var _alloy := Finish.finish("b1b4a5", 0.66, 0.30)
static var _ceramic := Finish.finish("d8c49e", 0.04, 0.38)
static var _orange := Finish.finish("ce5b28", 0.08, 0.29)
static var _blue := Finish.finish("3b5967", 0.0, 0.45)
static var _gold := Finish.finish("b99858", 0.65, 0.28)
static var _smoked_glass := _glass_finish()
static var _lens := _lens_finish()
static var _enamel_mesh: ArrayMesh
static var _glass_mesh: ArrayMesh
static var _rear_mesh: ArrayMesh

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	var prefix := _prefix(instance_id)
	catalog[prefix + "board"].art = art
	var back: Dictionary = catalog[prefix + "back"]
	var casing: Dictionary = catalog[prefix + "case"]
	var pose := Transform3D(casing.basis, casing.center).affine_inverse() * Transform3D(back.basis, back.center)
	# Project the fastener centres to the casing's inner flange.
	casing.back_tabs = Array(back.points).map(func(point: Vector2) -> Vector3:
		return pose * Vector3(point.x, point.y, -back.size.z * 0.5))

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"back": _back(root, spec)
		"case": _case(root, spec)
		"board":
			ModuleArt.build(root, spec)
			_board_adapter(root)

# The back masks the service opening while attached. Once it is off, keep
# collision around the housing and screen, clear of the board and its screws.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key == "board":
		var size: Vector3 = spec.size
		return [_section(Vector3.ZERO, size)]
	if spec.key == "back":
		var size: Vector3 = spec.size
		return [
			_section(Vector3(0, 0, -0.007), Vector3(size.x, size.y, 0.028)),
			_section(Vector3(0, 0.04, 0.012), Vector3(0.665, 0.455, 0.012)),
		]
	var sections: Array[AABB] = [
		_section(Vector3(0, 0.026, 0.128), Vector3(0.934, 0.602, 0.144)),
		_section(Vector3(0, 0.332, -0.006), Vector3(0.838, 0.036, 0.321)),
		_section(Vector3(0, -0.311, -0.006), Vector3(0.838, 0.036, 0.321)),
	]
	for side: int in [-1, 1]:
		sections.append(_section(Vector3(side * 0.482, 0.01, -0.006), Vector3(0.036, 0.518, 0.321)))
		for z: float in [-0.102, 0.104]:
			sections.append(_section(Vector3(side * 0.345, -0.338, z), Vector3(0.129, 0.024, 0.097)))
	return sections

static func _section(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func _glass_finish() -> StandardMaterial3D:
	var finish := Finish.finish("ffffff", 0.12, 0.205)
	finish.vertex_color_use_as_albedo = true
	finish.clearcoat_enabled = true
	finish.clearcoat = 0.72
	finish.clearcoat_roughness = 0.16
	return finish

static func _lens_finish() -> StandardMaterial3D:
	var finish := Finish.finish("e77c31", 0.04, 0.24)
	finish.emission_enabled = true
	finish.emission = Color("ec641f")
	finish.emission_energy_multiplier = 0.35
	return finish

static func _box(root: Node3D, title: String, size: Vector3, at: Vector3, finish: Material,
		radius := 0.0) -> MeshInstance3D:
	var mesh := Geo.rounded_box(root, size, at, Geo.EDGE, radius) if radius > 0 else Geo.box(root, size, at, Geo.EDGE)
	mesh.material_override = finish
	if not title.is_empty():
		mesh.name = title
	return mesh

static func _drum(root: Node3D, title: String, radius: float, length: float, at: Vector3,
		finish: Material, sides := 32) -> MeshInstance3D:
	var mesh := Geo.drum(root, radius, length, at, Geo.EDGE, AXIS, sides)
	mesh.material_override = finish
	mesh.name = title
	return mesh

static func _point(half: Vector2, radius: float, quadrant: int, step: int) -> Vector2:
	var corner := Vector2.from_angle((quadrant + 0.5) * PI * 0.5).sign()
	var radial := Vector2.from_angle((quadrant + float(step) / CORNER_STEPS) * PI * 0.5)
	return corner * (half - Vector2.ONE * radius) + radial * radius

# Each station gives the half size, corner radius and depth of one continuous
# profile. The last station closes against the first on the inner return.
static func _profile(stations: Array[Vector4]) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in stations.size():
		var section := stations[row]
		for quadrant in 4:
			for step in CORNER_STEPS + 1:
				var p := _point(Vector2(section.x, section.y), section.z, quadrant, step)
				mesh.add_vertex(Vector3(p.x, p.y, section.w))
		if row > 0:
			Fridge._join(mesh, row, RING)
	mesh.generate_normals()
	return mesh.commit()

static func _enamel_shell() -> ArrayMesh:
	if not _enamel_mesh:
		_enamel_mesh = _profile([
			Vector4(0.471, 0.306, 0.050, -0.164),
			Vector4(0.485, 0.319, 0.062, -0.163),
			Vector4(0.492, 0.327, 0.069, -0.159),
			Vector4(0.496, 0.333, 0.074, -0.140),
			Vector4(0.500, 0.341, 0.085, 0.074),
			Vector4(0.499, 0.340, 0.085, 0.111),
			Vector4(0.495, 0.336, 0.082, 0.137),
			Vector4(0.486, 0.328, 0.077, 0.153),
			Vector4(0.472, 0.314, 0.066, 0.163),
			Vector4(0.449, 0.294, 0.058, 0.166),
			Vector4(0.418, 0.270, 0.051, 0.166),
			Vector4(0.411, 0.264, 0.047, 0.154),
			Vector4(0.410, 0.263, 0.046, 0.138),
			Vector4(0.477, 0.321, 0.072, 0.091),
			Vector4(0.471, 0.306, 0.050, -0.164),
		])
	return _enamel_mesh

static func _glass_surface() -> ArrayMesh:
	if _glass_mesh:
		return _glass_mesh
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const HALF := Vector2(0.337, 0.247)
	const CENTRE := 0.200
	# Concentric rounded sections approximate an edge-ground, gently domed
	# face with the centre 19 mm ahead of the perimeter.
	for row in 14:
		var scale := 1.0 - row / 14.0
		for quadrant in 4:
			for step in CORNER_STEPS + 1:
				var p := _point(HALF, 0.052, quadrant, step) * scale
				var distance := p / HALF
				mesh.set_color(_smoke_tint(distance))
				mesh.add_vertex(Vector3(p.x, p.y, CENTRE - 0.0095 * distance.length_squared()))
		if row > 0:
			Fridge._join(mesh, row, RING)
	var centre_index := 14 * RING
	mesh.set_color(_smoke_tint(Vector2.ZERO))
	mesh.add_vertex(Vector3(0, 0, CENTRE))
	for i in RING:
		for index: int in [centre_index - RING + i, centre_index, centre_index - RING + (i + 1) % RING]:
			mesh.add_index(index)
	mesh.generate_normals()
	_glass_mesh = mesh.commit()
	return _glass_mesh

static func _smoke_tint(p: Vector2) -> Color:
	# A broad tint in the glass picks up the sky without looking like an image.
	var sheen := exp(-pow((p.y + p.x * 0.23 - 0.51) * 2.9, 2.0)) * (1.0 - smoothstep(-0.80, 0.95, p.x))
	return Color("252e2f").lerp(Color("586663"), sheen * 0.57)

static func _case(root: Node3D, spec: Dictionary) -> void:
	Fridge._place(root, "RolledEnamelHousing", _enamel_shell(), Vector3.UP * 0.009, _enamel)
	for side: int in [-1, 1]:
		for z: float in [-0.102, 0.104]:
			_box(root, "RubberFoot", Vector3(0.129, 0.026, 0.097), Vector3(side * 0.345, -0.337, z), _gasket, 0.011)
	_front(root)
	_services(root, spec)

static func _front(root: Node3D) -> void:
	var fascia := Fridge._skin(Vector3(0.886, 0.556, 0.035), 0.061, Vector2(0.010, 0.014))
	Fridge._place(root, "GraphiteFascia", fascia, Vector3(0, 0.038, 0.154), _graphite)
	# Nested rims go behind the glass far enough to catch its shallow corners.
	Fridge._place(root, "GunmetalScreenRim", Fridge._skin(Vector3(0.710, 0.528, 0.021),
			0.059, Vector2(0.008, 0.006)), SCREEN + Vector3.BACK * 0.167, Geo.rust_material("777c76", true))
	Fridge._place(root, "GlassSeal", Fridge._skin(Vector3(0.686, 0.505, 0.018),
			0.055, Vector2(0.005, 0.005)), SCREEN + Vector3.BACK * 0.174, _gasket)
	Fridge._place(root, "ConvexSmokedGlass", _glass_surface(), SCREEN, _smoked_glass)
	var speaker := Geo.group(root, Vector3(CONTROLS_X, 0.092, 0.172), "SpeakerGrille")
	_box(speaker, "GrilleRecess", Vector3(0.114, 0.305, 0.009), Vector3.ZERO, _gasket, 0.004)
	for row in 15:
		var at := Vector3(0, (row - 7) * 0.019, 0.007)
		_box(speaker, "", Vector3(0.103, 0.010, 0.011), at, _graphite)
	Geo.batch_static(speaker)
	_box(root, "KeyBed", Vector3(0.114, 0.089, 0.010), Vector3(CONTROLS_X, -0.142, 0.173), _gasket, 0.004)
	for row in 2:
		for column in 3:
			var at := Vector3(CONTROLS_X + (column - 1) * 0.034, -0.161 + row * 0.036, 0.184)
			var finish := _orange if row == 0 and column == 2 else _trim
			_box(root, "PushButton", Vector3(0.024, 0.024, 0.017), at, finish, 0.006)
	_drum(root, "IndicatorSocket", 0.010, 0.006, Vector3(0.403, -0.214, 0.173), _gasket)
	_drum(root, "OrangePowerIndicator", 0.006, 0.008, Vector3(0.403, -0.214, 0.177), _lens)
	Geo.label(root, "POWER", Vector3(0.350, -0.215, 0.174), 0.010, "c4c0af")
	Sol.badge(root, Vector3(-0.081, -0.279, 0.169), 0.052)
	root.get_child(-1).name = "SolBadge"
	Geo.label(root, "V-14", Vector3(0.342, -0.270, 0.168), 0.015, "544638")

static func _services(root: Node3D, spec: Dictionary) -> void:
	var service := Geo.group(root, Vector3.ZERO, "ServiceBay")
	var shield := Fridge._skin(Vector3(0.734, 0.543, 0.079), 0.090, Vector2(0.054, 0.046))
	Fridge._place(service, "DisplayShield", shield, Vector3(-0.081, 0.022, 0.087), _steel).rotation_degrees.y = 180
	for side: int in [-1, 1]:
		_box(service, "DisplayShieldFlange", Vector3(0.728, 0.031, 0.037),
				Vector3(-0.081, 0.022 + side * 0.258, 0.120), _alloy, 0.007)
	for i in 7:
		_box(service, "PressedRib", Vector3(0.012, 0.307, 0.020),
				Vector3(-0.081 + (i - 3) * 0.091, 0.023, 0.070), _steel, 0.005)

	var tabs := Geo.group(service, Vector3.ZERO, "CoverTabs")
	for at: Vector3 in spec.back_tabs:
		var heel := at + Vector3(-signf(at.x) * 0.009, signf(at.y) * 0.010, 0.017)
		_box(tabs, "CornerSeat", Vector3(0.067, 0.058, 0.032), heel, _steel, 0.009)
		_drum(tabs, "ThreadedCup", 0.016, 0.008, at + Vector3.BACK * 0.004, _alloy, 20)
		_drum(tabs, "CoverBore", 0.007, 0.0015, at - Vector3.BACK * 0.0007, _gasket, 16)

	var board_mount := Geo.group(service, Vector3.ZERO, "BoardMount")
	for mount_info: Dictionary in spec.brackets:
		var pose: Transform3D = mount_info.pose
		var rail := pose.origin + Vector3.BACK * 0.032
		_box(board_mount, "DisplayShieldRail", Vector3(0.356, 0.057, 0.037), rail, _alloy, 0.008)
		for point: Vector2 in mount_info.points:
			var seat := pose * Vector3(point.x, point.y, 0)
			_drum(board_mount, "BoardStandoff", 0.020, 0.019, seat + Vector3.BACK * 0.008, _steel, 24)
			_drum(board_mount, "BoardBore", 0.008, 0.0015, seat - Vector3.BACK * 0.002, _gasket, 16)
		_harness(service, pose.origin)

static func _board_adapter(root: Node3D) -> void:
	# The shared header stays intact. A short TV-specific edge connector
	# reaches the fixed receptacle on the shield as the board seats.
	_box(root, "DockTongue", Vector3(0.085, 0.031, 0.014), Vector3(0, 0.090, 0.017), _graphite, 0.003)
	for i in 5:
		var at := Vector3((i - 2) * 0.015, 0.097, 0.025)
		_box(root, "DockContact", Vector3(0.006, 0.014, 0.003), at, _gold, 0.001)

static func _harness(root: Node3D, board: Vector3) -> void:
	var wiring := Geo.group(root, Vector3.ZERO, "Harness")
	var dock := Vector3(board.x, board.y + 0.126, board.z - 0.024)
	_box(wiring, "ShieldSocketBracket", Vector3(0.131, 0.046, 0.077),
			dock + Vector3.BACK * 0.045, _alloy, 0.006)
	_box(wiring, "DockSocket", Vector3(0.106, 0.041, 0.032), dock, _graphite, 0.005)
	_box(wiring, "EmptySocketRecess", Vector3(0.084, 0.010, 0.003),
			dock + Vector3(0, -0.013, -0.016), _gasket, 0.001)
	_box(wiring, "DisplayLoomPlug", Vector3(0.035, 0.025, 0.026), dock + Vector3(-0.028, 0.018, 0), _ceramic, 0.004)
	_box(wiring, "ControlLoomPlug", Vector3(0.035, 0.025, 0.026), dock + Vector3(0.028, 0.018, 0), _blue, 0.004)
	_box(wiring, "DisplayPortBase", Vector3(0.087, 0.057, 0.040), DISPLAY_PORT + Vector3.BACK * 0.029, _alloy, 0.007)
	_box(wiring, "DisplayTerminal", Vector3(0.071, 0.036, 0.025), DISPLAY_PORT, _ceramic, 0.006)
	Geo.label(wiring, "DISPLAY", DISPLAY_PORT + Vector3(0, 0.040, -0.027), 0.013, "d6dccd", 180.0)

	_box(wiring, "FasciaBracket", Vector3(0.165, 0.438, 0.058), Vector3(0.352, 0.003, 0.139), _graphite, 0.016)
	_drum(wiring, "SpeakerBasket", 0.071, 0.042, Vector3(0.353, 0.067, 0.102), _steel)
	_drum(wiring, "SpeakerMagnet", 0.043, 0.023, Vector3(0.353, 0.067, 0.071), _gasket)
	_drum(wiring, "SpeakerStamp", 0.025, 0.002, Vector3(0.353, 0.067, 0.059), _alloy)
	_box(wiring, "SwitchBlock", Vector3(0.136, 0.111, 0.042), Vector3(0.350, -0.156, 0.098), _steel, 0.005)
	_box(wiring, "ControlTerminal", Vector3(0.053, 0.025, 0.031), CONTROLS_PORT, _blue, 0.004)
	for x: float in [0.341, 0.378]:
		_box(wiring, "SwitchCarrier", Vector3(0.023, 0.065, 0.025), Vector3(x, -0.153, 0.073), _gasket, 0.003)

	var display_clip := Vector3(-0.212, 0.207, 0.034)
	var upper_clip := Vector3(0.191, 0.168, 0.042)
	var lower_clip := Vector3(0.260, -0.065, 0.047)
	for i in 3:
		var delta := Vector3.RIGHT * ((i - 1) * 0.008)
		_lead(wiring, "DisplayLead", [
			DISPLAY_PORT + Vector3(0.020, 0.012, -0.005) + delta,
			display_clip + delta,
			dock + Vector3(-0.044, 0.068, 0.013) + delta,
			dock + Vector3(-0.028, 0.027, 0.002) + delta,
		], _orange if i == 1 else _gasket)
		_lead(wiring, "ControlLead", [
			dock + Vector3(0.028, 0.026, 0.001) + delta,
			dock + Vector3(0.044, 0.068, 0.027) + delta,
			upper_clip + delta,
			lower_clip + delta,
			CONTROLS_PORT + Vector3(-0.016, 0.010, -0.005) + delta,
		], _ceramic if i == 1 else _blue)
	_lead(wiring, "SpeakerLead", [
		CONTROLS_PORT + Vector3(0.016, 0.010, -0.009),
		Vector3(0.392, -0.084, 0.070),
		Vector3(0.394, 0.026, 0.066),
		Vector3(0.380, 0.042, 0.072),
	], _orange)
	for at: Vector3 in [display_clip, upper_clip]:
		_box(wiring, "ShieldClipPedestal", Vector3(0.041, 0.023, 0.046), at + Vector3.BACK * 0.025, _steel, 0.004)
		_box(wiring, "HarnessClip", Vector3(0.040, 0.011, 0.017), at, _alloy, 0.004)
	_box(wiring, "FasciaCableStay", Vector3(0.141, 0.025, 0.034),
			lower_clip + Vector3(0.062, 0, 0.019), _steel, 0.006)
	_box(wiring, "HarnessClip", Vector3(0.046, 0.012, 0.019), lower_clip, _alloy, 0.004)

static func _lead(root: Node3D, title: String, path: Array[Vector3], finish: Material) -> void:
	Tubes._tube(root, title, path, 0.0039, Vector3(1, 1, 1).normalized(), finish)

static func _back(root: Node3D, spec: Dictionary) -> void:
	if not _rear_mesh:
		_rear_mesh = _profile([
			Vector4(0.468, 0.301, 0.049, -0.018),
			Vector4(0.484, 0.319, 0.061, -0.016),
			Vector4(0.492, 0.328, 0.067, -0.012),
			Vector4(0.492, 0.328, 0.067, -0.004),
			Vector4(0.486, 0.322, 0.063, 0.003),
			Vector4(0.474, 0.311, 0.056, 0.007),
			Vector4(0.337, 0.226, 0.010, 0.007),
			Vector4(0.334, 0.222, 0.007, 0.003),
			Vector4(0.337, 0.225, 0.010, -0.015),
			Vector4(0.468, 0.301, 0.049, -0.018),
		])
	Fridge._place(root, "RolledRearCover", _rear_mesh, Vector3.ZERO, _back_finish)
	for point: Vector2 in spec.points:
		var at := Vector3(point.x, point.y, -0.005)
		_drum(root, "CornerScrewBoss", 0.027, 0.026, at, _back_finish, 24)

	var vents := Geo.group(root, Vector3.ZERO, "RearLouvres")
	_box(vents, "LowerApron", Vector3(0.680, 0.187, 0.020), Vector3(0, -0.132, 0.005), _back_finish, 0.006)
	_box(vents, "UpperApron", Vector3(0.680, 0.038, 0.020), Vector3(0, 0.207, 0.005), _back_finish, 0.006)
	_box(vents, "Rib", Vector3(0.026, 0.254, 0.024), Vector3(0, 0.079, 0.005), _back_finish, 0.006)
	for side: int in [-1, 1]:
		for row in 9:
			var at := Vector3(side * 0.174, -0.031 + row * 0.027, 0.008)
			var vane := _box(vents, "", Vector3(0.325, 0.015, 0.012), at, _back_finish)
			vane.rotation_degrees.x = 28
			# The inner baffles offset the openings and cut the straight glare
			# path while leaving air space through the louvres.
			_box(vents, "", Vector3(0.325, 0.016, 0.005), at + Vector3(0, 0.013, -0.021), _gasket)
	Geo.batch_static(vents)
	_box(root, "RatingPlate", Vector3(0.192, 0.065, 0.003), Vector3(-0.114, -0.145, 0.016), _ceramic, 0.001)
	Sol.badge(root, Vector3(-0.184, -0.145, 0.018), 0.048)
	Geo.label(root, "V-14  /  RECEIVER", Vector3(-0.091, -0.133, 0.019), 0.011, "36332c")
	Geo.label(root, "SOL ELECTRONICS", Vector3(-0.091, -0.155, 0.019), 0.009, "545047")
	_box(root, "InletHousing", Vector3(0.142, 0.062, 0.011), Vector3(0.221, -0.147, 0.012), _gasket, 0.005)
	for x: float in [0.184, 0.221, 0.258]:
		_drum(root, "SignalInlet", 0.010, 0.004, Vector3(x, -0.147, 0.017), _alloy, 16)
		_drum(root, "SignalInletBore", 0.005, 0.001, Vector3(x, -0.147, 0.019), _gasket, 16)
