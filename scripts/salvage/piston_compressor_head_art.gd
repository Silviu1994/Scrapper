extends RefCounted

const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, -90)
const IRON := "373735"
const STEEL := "585653"
const SATIN := "a8a397"
const DARK := "252421"
const BRASS := "ad763a"
const DRIVE_CENTER := Vector3(0, -0.057, 0.175)
const DRIVE_RADIUS := 0.126
const DISCHARGE := Vector3(0.152, 0.157, -0.018)

# The shared component has an upward service face when bolted to a machine.
static func build(root: Node3D, spec: Dictionary) -> void:
	var head := Geo.group(root, Vector3.ZERO, "UprightHead")
	head.rotation_degrees.x = 90
	for point: Vector2 in spec.points:
		var foot := Vector3(point.x, -0.211, -point.y)
		_plate(head, Vector3(0.072, 0.029, 0.065), foot, IRON, 0.008)
		_drum(head, 0.024, 0.004, foot + Vector3.UP * 0.016, SATIN)
	_plate(head, Vector3(0.236, 0.024, 0.197), Vector3(0, -0.188, 0), STEEL, 0.009)
	_plate(head, Vector3(0.187, 0.112, 0.164), Vector3(0, -0.126, 0), IRON, 0.020)
	_drum(head, 0.067, 0.035, Vector3(0, DRIVE_CENTER.y, 0.094), STEEL, AXIS)
	_drum(head, 0.029, 0.084, Vector3(0, DRIVE_CENTER.y, 0.126), SATIN, AXIS)
	_plate(head, Vector3(0.182, 0.227, 0.151), Vector3(0, 0.034, -0.009), IRON, 0.020)
	for i in 8:
		var shade := STEEL if i % 3 == 0 else IRON
		_plate(head, Vector3(0.268 - i * 0.003, 0.012, 0.209 - i * 0.002),
			Vector3(0, -0.073 + i * 0.026, -0.008), shade, 0.005)
	_plate(head, Vector3(0.246, 0.047, 0.202), Vector3(0, 0.151, -0.008), STEEL, 0.015)
	_plate(head, Vector3(0.215, 0.020, 0.172), Vector3(0, 0.179, -0.010), IRON, 0.008)
	for x: float in [-0.093, 0.093]:
		for z: float in [-0.074, 0.062]:
			Geo.drum(head, 0.014, 0.012, Vector3(x, 0.185, z), Geo.rust(SATIN, true), Vector3.ZERO, 6)
	_drum(head, 0.046, 0.012, Vector3(0, 0.195, -0.013), DARK)
	_drum(head, 0.043, 0.022, Vector3(0, 0.209, -0.013), SATIN)
	_drum(head, 0.036, 0.006, Vector3(0, 0.223, -0.013), STEEL)
	for i in 24:
		var angle := TAU * i / 24
		var point := Vector3(cos(angle), 0, sin(angle)) * 0.042 + Vector3(0, 0.209, -0.013)
		Geo.box(head, Vector3(0.003, 0.013, 0.003), point, DARK)
	Geo.drum(head, 0.031, 0.023, DISCHARGE - Vector3.RIGHT * 0.018, Geo.rust(SATIN, true), CROSS, 6)
	Geo.drum(head, 0.022, 0.023, DISCHARGE - Vector3.RIGHT * 0.005, BRASS, CROSS, 12)
	Geo.drum(head, 0.013, 0.001, DISCHARGE + Vector3.RIGHT * 0.007, DARK, CROSS, 24)
	_flywheel(head)

static func _flywheel(root: Node3D) -> void:
	# Two turned rims form the groove. The openings run right through the wheel.
	var wheel := Geo.group(root, DRIVE_CENTER, "SpokedFlywheel")
	_ring(wheel, 0.116, 0.107, 0.027, DARK)
	_ring(wheel, DRIVE_RADIUS, 0.111, 0.008, SATIN, -0.018)
	_ring(wheel, DRIVE_RADIUS, 0.111, 0.009, SATIN, 0.018)
	for i in 9:
		var angle := i * TAU / 9
		var spoke := Geo.rounded_box(wheel, Vector3(0.015, 0.089, 0.023),
			Vector3.UP.rotated(Vector3.BACK, angle) * 0.073, STEEL, 0.004)
		spoke.rotation.z = angle
		spoke.material_override = Geo.rust_material(STEEL, true)
	_drum(wheel, 0.039, 0.047, Vector3.ZERO, STEEL, AXIS)
	_drum(wheel, 0.027, 0.012, Vector3.BACK * 0.028, SATIN, AXIS)
	Geo.drum(wheel, 0.013, 0.014, Vector3.BACK * 0.035, SATIN, AXIS, 6)

static func _ring(root: Node3D, radius: float, inner: float, depth: float, color: String, z := 0.0) -> void:
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius
	mesh.inner_radius = inner
	mesh.rings = 48
	mesh.ring_segments = 12
	var rim := Geo.mesh_node(root, mesh, Vector3(0, 0, z), color, AXIS, false)
	rim.scale.y = depth / (radius - inner)
	rim.material_override = Finish.finish(color, 0.62, 0.37)

static func _plate(root: Node3D, size: Vector3, at: Vector3, color: String, bevel: float) -> void:
	Geo.rounded_box(root, size, at, color, bevel).material_override = Geo.rust_material(color, true)

static func _drum(root: Node3D, radius: float, depth: float, at: Vector3, color: String,
		axis := Vector3.ZERO) -> void:
	Geo.drum(root, radius, depth, at, color, axis, 40).material_override = Finish.finish(color, 0.6, 0.37)
