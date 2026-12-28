extends RefCounted

const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const WasherWindow := preload("res://scripts/salvage/washer_window.gd")
const Routing := preload("res://scripts/salvage/fridge_interior_art.gd")
const DryerAir := preload("res://scripts/salvage/dryer_air_art.gd")
const AXIS := Vector3(90, 0, 0)
const ALLOY := "b6b9b1"
const DARK := "313636"
const BELT := "282421"
const DRIVE_Z := -0.424
const WHEEL := 0.211
const PINION := 0.037
static var _satin := Finish.finish(ALLOY, 0.74, 0.31)
static var _housing := Finish.finish("727777", 0.58, 0.41)
static var _belt := Finish.finish(BELT, 0.03, 0.57)
static var _band := Finish.finish("42434a", 0.37, 0.44)
static var _meshes: Dictionary = {}

static func drum(root: Node3D, size: Vector3, motor_offset: Vector3, dryer := false) -> void:
	var face := size.z * 0.5
	# Keep the library basket and paddles. Its rear disc
	# and the surround below are the fixed pressure vessel.
	WasherWindow.drum(root, face, 0.0)
	var vessel := WasherWindow._surface(root, "sol_washer_vessel", [
		Vector3(0.263, -0.288, 0), Vector3(0.275, -0.266, 0),
		Vector3(0.284, -0.244, 0), Vector3(0.284, 0.215, 0),
		Vector3(0.285, 0.222, 0), Vector3(0.285, 0.241, 0),
		Vector3(0.283, 0.265, 0)], ALLOY)
	vessel.name = "StainlessTub"
	vessel.material_override = _satin
	_disc(root, "TubBack", 0.267, 0.026, Vector3(0, 0, -0.277), _housing)
	_disc(root, "BasketBack", 0.244, 0.008, Vector3(0, 0, -0.251), _satin)
	for ring: int in [1, 2, 3]:
		for i in ring * 9:
			var p := Vector3(0, 0.065 * ring, -0.246).rotated(Vector3.BACK, i * TAU / (ring * 9))
			Geo.drum(root, 0.0045, 0.002, p, DARK, AXIS, 8).material_override = _housing
	for i in 4:
		var angle := i * 90.0 + 45.0
		var radial := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(angle))
		var ear := Geo.box(root, Vector3(0.103, 0.040, 0.042),
			radial * 0.312 + Vector3.BACK * (face - 0.026), ALLOY, false, Vector3(0, 0, angle))
		ear.material_override = _satin
	if dryer:
		DryerAir.drum(root)
	else:
		var sump := Geo.drum(root, 0.031, 0.063, Vector3(-0.15, -0.263, 0.18), ALLOY)
		sump.name = "TubSumpPort"
		sump.material_override = _satin
		Geo.drum(root, 0.025, 0.014, Vector3(-0.15, -0.278, 0.18), BELT).material_override = _belt
		# Gasketed pocket in the vessel back accepts the heater's short probe.
		_disc(root, "HeaterPocket", 0.035, 0.015, Vector3(0, 0.250, -0.292), _housing)
	_pulley(root)
	var motor := Vector2(motor_offset.x, motor_offset.y)
	var belt := _belt_mesh(root, "DriveBelt", motor.length())
	belt.rotation.z = Vector2.UP.angle_to(motor)
	_belt_mesh(root, "SlackBelt", 0.148).hide()

static func _disc(root: Node3D, title: String, radius: float, length: float,
		at: Vector3, finish: Material) -> MeshInstance3D:
	var disc := Geo.drum(root, radius, length, at, ALLOY, AXIS, 48)
	disc.name = title
	disc.material_override = finish
	return disc

static func _pulley(root: Node3D) -> void:
	_disc(root, "BearingBoss", 0.077, 0.035, Vector3(0, 0, -0.303), _satin)
	_disc(root, "BasketShaft", 0.032, 0.104, Vector3(0, 0, -0.363), _housing)
	var drive := Geo.group(root, Vector3.BACK * DRIVE_Z, "RearPulley")
	var rim := WasherWindow._surface(drive, "sol_washer_pulley", [
		Vector3(0.183, -0.016, 0), Vector3(0.203, -0.016, 0), Vector3(0.212, -0.013, 0),
		Vector3(0.212, -0.009, 0), Vector3(0.207, -0.006, 0), Vector3(0.207, 0.006, 0),
		Vector3(0.212, 0.009, 0), Vector3(0.212, 0.013, 0), Vector3(0.204, 0.016, 0),
		Vector3(0.183, 0.016, 0), Vector3(0.180, 0.011, 0), Vector3(0.180, -0.011, 0),
		Vector3(0.183, -0.016, 0)], ALLOY)
	rim.name = "PulleyRim"
	rim.material_override = _satin
	for i in 6:
		var angle := i * 60.0 + 18.0
		var radial := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(angle))
		var spoke := Geo.rounded_box(drive, Vector3(0.039, 0.157, 0.021), radial * 0.108, ALLOY, 0.007)
		spoke.rotation_degrees.z = angle
		spoke.material_override = _housing
	_disc(drive, "PulleyHub", 0.060, 0.039, Vector3.ZERO, _satin)
	_disc(drive, "AxleNut", 0.024, 0.011, Vector3.FORWARD * 0.023, _housing)

static func _belt_mesh(root: Node3D, title: String, drop: float) -> MeshInstance3D:
	if _meshes.has(drop):
		return Routing._piece(root, _meshes[drop], title, _belt)
	# Tangents meet the rims without a kink, with a tighter return at the pinion.
	# When unhooked the same belt sags into a broad loop close to the drive.
	var bottom := PINION if drop > 0.3 else 0.125
	var upper_angle := asin((WHEEL - bottom) / drop)
	var path := PackedVector2Array()
	for i in 34:
		var a := lerpf(-upper_angle, PI + upper_angle, i / 33.0)
		path.append(Vector2.from_angle(a) * WHEEL)
	for i in 18:
		var a := lerpf(PI + upper_angle, TAU - upper_angle, i / 17.0)
		path.append(Vector2(0, -drop) + Vector2.from_angle(a) * bottom)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section := [Vector2(-0.003, -0.0105), Vector2(0.003, -0.0105),
		Vector2(0.003, 0.0105), Vector2(-0.003, 0.0105)]
	for row in path.size() + 1:
		var i := row % path.size()
		var tangent := (path[(i + 1) % path.size()] - path[posmod(i - 1, path.size())]).normalized()
		var out := Vector2(tangent.y, -tangent.x)
		for edge: Vector2 in section:
			var p := path[i] + out * edge.x
			tool.add_vertex(Vector3(p.x, p.y, DRIVE_Z + edge.y))
		if row > 0:
			for j in 4:
				var a := (row - 1) * 4 + j
				var b := (row - 1) * 4 + (j + 1) % 4
				for index: int in [a, b + 4, a + 4, a, b, b + 4]:
					tool.add_index(index)
	tool.generate_normals()
	_meshes[drop] = tool.commit()
	return Routing._piece(root, _meshes[drop], title, _belt)

static func motor(root: Node3D) -> void:
	# Local +Z points into the rear service channel on the washer motor.
	_disc(root, "MotorShaft", 0.017, 0.036, Vector3(0, 0, 0.158), _satin)
	_disc(root, "DrivePinion", PINION + 0.001, 0.025, Vector3(0, 0, 0.174), _housing)
	for z: float in [0.163, 0.185]:
		_disc(root, "PinionCollar", PINION + 0.004, 0.004, Vector3(0, 0, z), _satin)

static func heater(root: Node3D) -> void:
	# The shared removable heater keeps its bolts and service envelope.
	# A washer-specific heat-transfer shoe enters the sealed tub pocket.
	var shoe := Geo.rounded_box(root, Vector3(0.059, 0.024, 0.048),
		Vector3(0, -0.074, -0.070), ALLOY, 0.008)
	shoe.name = "HeaterShoe"
	shoe.material_override = _satin
	var probe := Geo.drum(root, 0.023, 0.037, Vector3(0, -0.091, -0.070), ALLOY)
	probe.name = "HeatTransferProbe"
	probe.material_override = _band
