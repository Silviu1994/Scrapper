extends RefCounted

const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const STEEL := "777d7c"
const ZINC := "aaa89d"
const GASKET := "353632"
const ORANGE := "b85f34"
const HEATER_OUT := Vector3(0, 0.680, -0.385)
const DRUM_IN := Vector3(0, 0.654, -0.299)
const DRUM_OUT := Vector3(0, 0.157, 0.306)
const FILTER_IN := Vector3(0, 0.157, 0.411)
const FLANGE_DEPTH := 0.009
const FLANGE_HALF := FLANGE_DEPTH * 0.5
static var _steel := Geo.rust_material(STEEL, true)
static var _zinc := Geo.rust_material(ZINC, true)
static var _gasket := Finish.finish(GASKET, 0.04, 0.65)

static func chassis(root: Node3D) -> void:
	var air := Geo.group(root, Vector3.ZERO, "AirDucts")
	# The supply elbow hangs below the heater between its two seat rails.
	var hot := Geo.group(air, Vector3.ZERO, "SupplyElbow")
	var heater_dock := HEATER_OUT + Vector3.DOWN * FLANGE_DEPTH
	var supply_dock := DRUM_IN + Vector3.FORWARD * FLANGE_HALF
	_duct(hot, [heater_dock, Vector3(0, 0.659, -0.374),
		Vector3(0, 0.654, -0.346), supply_dock],
		[Vector3(0.083, 0, 0.031), Vector3(0.083, 0.010, 0.022),
		Vector3(0.076, 0.016, 0.004), Vector3(0.067, 0.015, 0)])
	_flange(hot, "HeaterDock", heater_dock, Vector2(0.178, 0.070), true)
	_flange(hot, "DrumSupplyDock", supply_dock, Vector2(0.146, 0.041))
	for side: int in [-1, 1]:
		var stay := Vector3(side * 0.128, 0.666, -0.387)
		_plate(hot, "SupplyStay", Vector3(0.105, 0.009, 0.038), stay, _zinc)
		_rivet(hot, stay + Vector3(side * 0.035, 0.005, 0), true)
		_rivet(hot, stay + Vector3(-side * 0.039, 0.005, 0), true)
	# The front transfer shoe stands on the kick rail and stays with the frame.
	var exhaust := Geo.group(air, Vector3.ZERO, "ExhaustShoe")
	var exhaust_dock := DRUM_OUT + Vector3.BACK * FLANGE_HALF
	var filter_dock := FILTER_IN + Vector3.FORWARD * FLANGE_HALF
	_duct(exhaust, [exhaust_dock, Vector3(0, 0.154, 0.354), filter_dock],
		[Vector3(0.071, 0.017, 0), Vector3(0.084, 0.022, 0), Vector3(0.087, 0.020, 0)])
	_flange(exhaust, "DrumExhaustDock", exhaust_dock, Vector2(0.153, 0.045))
	_flange(exhaust, "FilterDock", filter_dock, Vector2(0.187, 0.049))
	for side: int in [-1, 1]:
		var x := side * 0.071
		_plate(exhaust, "ExhaustShoeStay", Vector3(0.028, 0.060, 0.046), Vector3(x, 0.102, 0.376), _steel)
		_plate(exhaust, "ExhaustShoeFoot", Vector3(0.047, 0.009, 0.058), Vector3(x, 0.080, 0.379), _zinc)
		_rivet(exhaust, Vector3(x, 0.086, 0.398), true)

static func drum(root: Node3D) -> void:
	var air := Geo.group(root, Vector3(0, -0.415, 0), "DrumAirPorts")
	_flange(air, "DrumSupplyPort", DRUM_IN + Vector3.BACK * FLANGE_HALF, Vector2(0.149, 0.045))
	_flange(air, "DrumExhaustPort", DRUM_OUT + Vector3.FORWARD * FLANGE_HALF, Vector2(0.155, 0.051))
	# Fixed intake diffuser at the back of the basket and return screen at its lip.
	_screen(air, "HotAirDiffuser", Vector3(0, 0.647, -0.246), Vector2(0.143, 0.038))
	_screen(air, "DrumReturnScreen", Vector3(0, 0.158, 0.303), Vector2(0.142, 0.037))

static func heater(root: Node3D, size: Vector3) -> void:
	# The cassette is installed face-up, so its lower local Z face meets the duct.
	var at := Vector3(0, 0, -size.z * 0.5)
	var collar := Geo.group(root, at, "HeaterOutlet")
	_flange(collar, "OutletCollar", Vector3.ZERO, Vector2(0.178, 0.070))
	for side: int in [-1, 1]:
		_plate(collar, "OutletClamp", Vector3(0.021, 0.086, 0.011),
			Vector3(side * 0.090, 0, 0.008), _zinc)

static func front(root: Node3D) -> void:
	var filter := Geo.group(root, Vector3(0, -0.400, -0.426), "LintFilter")
	var inlet := FILTER_IN + Vector3.BACK * FLANGE_HALF
	_duct(filter, [inlet, Vector3(0.13, 0.127, 0.423), Vector3(0.29, 0.125, 0.443)],
		[Vector3(0.087, 0.020, 0), Vector3(0.100, 0.014, 0), Vector3(0.106, 0.011, 0)])
	_flange(filter, "FilterInlet", inlet, Vector2(0.187, 0.050))
	# The pull tab sits into the lower return of the porthole, exposed with the door off.
	_plate(filter, "FilterHousing", Vector3(0.161, 0.071, 0.038), Vector3(0, 0.178, 0.412), _steel)
	_screen(filter, "RecessedLintFilter", Vector3(0, 0.200, 0.429), Vector2(0.148, 0.027))
	var tab := Geo.rounded_box(filter, Vector3(0.067, 0.010, 0.013), Vector3(0, 0.210, 0.435), ORANGE, 0.004)
	tab.name = "LintFilterPull"
	# Offset the grille so the deep chrome door does not shade its recess.
	var grille := Geo.group(filter, Vector3(0.29, 0.125, 0.447), "LintGrille")
	_plate(grille, "GrilleRecess", Vector3(0.229, 0.034, 0.012), Vector3.FORWARD * 0.004, _gasket)
	_flange(grille, "GrilleRim", Vector3.BACK * 0.002, Vector2(0.234, 0.034), false, _zinc)
	for i in 3:
		var blade := _plate(grille, "GrilleLouvre", Vector3(0.216, 0.003, 0.007),
			Vector3(0, (i - 1) * 0.008, 0), _zinc)
		blade.rotation_degrees.x = 23.0

# Rectangular sheet metal folded between open flanges. Each profile is a
# half-width along X and a half-height vector in the plane of the elbow.
static func _duct(root: Node3D, path: Array[Vector3], profiles: Array[Vector3]) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var signs := [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]
	for row in range(1, path.size()):
		var ring: Array[Vector3] = []
		for i in [row - 1, row]:
			var profile := profiles[i]
			for corner: Vector2 in signs:
				ring.append(path[i] + Vector3(profile.x * corner.x, profile.y * corner.y, profile.z * corner.y))
		for i in 4:
			var j := (i + 1) % 4
			for vertex: Vector3 in [ring[i], ring[j], ring[i + 4], ring[j], ring[j + 4], ring[i + 4]]:
				mesh.add_vertex(vertex)
	mesh.generate_normals()
	var skin := Geo.mesh_node(root, mesh.commit(), Vector3.ZERO, STEEL, Vector3.ZERO, false)
	skin.name = "DuctShell"
	var finish := Geo.rust_material(STEEL, true, false, true)
	skin.material_override = finish

static func _flange(root: Node3D, title: String, at: Vector3, size: Vector2,
		horizontal := false, finish: Material = null) -> void:
	var collar := Geo.group(root, at, title)
	if horizontal:
		collar.rotation_degrees.x = 90.0
	var material := finish if finish else _gasket
	for side: int in [-1, 1]:
		_plate(collar, "", Vector3(size.x, 0.006, FLANGE_DEPTH),
			Vector3(0, side * (size.y - 0.006) * 0.5, 0), material)
		_plate(collar, "", Vector3(0.006, size.y - 0.012, FLANGE_DEPTH),
			Vector3(side * (size.x - 0.006) * 0.5, 0, 0), material)

static func _screen(root: Node3D, title: String, at: Vector3, size: Vector2) -> void:
	var screen := Geo.group(root, at, title)
	_plate(screen, "ScreenWell", Vector3(size.x, size.y, 0.005), Vector3.ZERO, _gasket)
	_flange(screen, "ScreenFrame", Vector3.BACK * 0.003, size, false, _zinc)
	for i in 3:
		_plate(screen, "", Vector3(size.x - 0.012, 0.0015, 0.002),
			Vector3(0, (i - 1) * size.y * 0.23, 0.003), _zinc)
	for i in 16:
		_plate(screen, "", Vector3(0.0014, size.y - 0.012, 0.002),
			Vector3((i - 7.5) * (size.x - 0.022) / 15.0, 0, 0.003), _zinc)
	Geo.batch_static(screen)

static func _rivet(root: Node3D, at: Vector3, horizontal: bool) -> void:
	var axis := Vector3.ZERO if horizontal else Vector3(90, 0, 0)
	Geo.drum(root, 0.004, 0.004, at, ZINC, axis, 12).material_override = _zinc

static func _plate(root: Node3D, title: String, size: Vector3, at: Vector3, finish: Material) -> MeshInstance3D:
	var plate := Geo.box(root, size, at, STEEL)
	if not title.is_empty():
		plate.name = title
	plate.material_override = finish
	return plate
