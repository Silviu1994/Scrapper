extends RefCounted

# The outdoor half of a Sol air conditioner: a fan behind a round grille, a compressor
# behind the service cover, and the condenser coil across the back.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const ModuleArt := preload("res://scripts/salvage/device_module_art.gd")
const COPPER := "a4663f"
const FIN := "9ba3a3"
const AXIS := Vector3(90, 0, 0)
# The fan, seen from the middle of the front sheet.
const FAN := Vector2(-0.23, 0.015)
const OPENING := 0.44
# The middle of the base, which the frame is measured from.
const BASE := Vector3(0, 0.04, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"top":
			_top(root, spec.size)
		"grille":
			_grille(root, spec.size)
		"left", "cover":
			_side(root, spec.size, spec.key == "cover")
		"fan":
			_fan(root)
		"coil":
			_coil(root, spec.size)
		_:
			_chassis(root, spec)

# The frame is solid only where there is steel, so the tool reaches between the posts.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key != "chassis":
		return [_box(Vector3.ZERO, spec.size)]
	var sections: Array[AABB] = [_box(Vector3(0, 0.025, 0), Vector3(1, 0.03, 0.5))]
	for x: float in [-0.36, 0.36]:
		sections.append(_box(Vector3(x, -0.015, 0), Vector3(0.08, 0.05, 0.5)))
	for x: float in [-0.447, 0.447]:
		for z: float in [-0.175, 0.195]:
			sections.append(_box(Vector3(x, 0.405, z) - BASE, Vector3(0.045, 0.65, 0.045)))
	sections.append(_box(Vector3(0.021, 0.405, 0.01) - BASE, Vector3(0.012, 0.65, 0.42)))
	sections.append(_box(Vector3(0.235, 0.629, 0) - BASE, Vector3(0.42, 0.012, 0.24)))
	return sections

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _top(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.CREAM, 0.008)
	Sol.plate(root, Vector3(size.x - 0.14, size.y - 0.14, 0.004), Vector3(0, 0, size.z * 0.5), Sol.CREAM, 0.001)

# A sheet with a square hole over the fan, guarded by wire rings and spokes.
static func _grille(root: Node3D, size: Vector3) -> void:
	var half := Vector2(size.x, size.y) * 0.5
	var low := FAN - Vector2.ONE * OPENING * 0.5
	var high := FAN + Vector2.ONE * OPENING * 0.5
	_strip(root, Vector2(-half.x, -half.y), Vector2(low.x, half.y), size.z)
	_strip(root, Vector2(high.x, -half.y), half, size.z)
	_strip(root, Vector2(low.x, high.y), Vector2(high.x, half.y), size.z)
	_strip(root, Vector2(low.x, -half.y), Vector2(high.x, low.y), size.z)
	var face := size.z * 0.5
	var middle := Vector3(FAN.x, FAN.y, face)
	for radius: float in [0.065, 0.11, 0.155, 0.2, 0.232]:
		var length := radius * TAU / 32.0 + 0.004
		for i in 32:
			var angle := i * TAU / 32.0
			var at := middle + Vector3(cos(angle), sin(angle), 0) * radius
			Geo.box(root, Vector3(length, 0.009, 0.007), at, Sol.IRON, false,
				Vector3(0, 0, rad_to_deg(angle) + 90))
	for i in 8:
		var angle := i * TAU / 8.0 + PI / 8.0
		Geo.box(root, Vector3(0.235, 0.008, 0.006), middle + Vector3(cos(angle), sin(angle), 0) * 0.117, Sol.IRON,
			false, Vector3(0, 0, rad_to_deg(angle)))
	Geo.drum(root, 0.05, 0.012, middle + Vector3.BACK * 0.002, Sol.ORANGE, AXIS, 24)
	# The plain half of the sheet carries the badge and a louvre.
	Sol.tag(root, Vector3(0.23, 0.14, face), 0.2, "A2")
	for i in 5:
		Geo.box(root, Vector3(0.3, 0.012, 0.004), Vector3(0.23, -0.06 - i * 0.035, face), Sol.INK)

static func _strip(root: Node3D, from: Vector2, to: Vector2, depth: float) -> void:
	var span := to - from
	var middle := (from + to) * 0.5
	Sol.plate(root, Vector3(span.x, span.y, depth), Vector3(middle.x, middle.y, 0), Sol.CREAM, 0.003)

static func _side(root: Node3D, size: Vector3, service: bool) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.CREAM, 0.008)
	var face := size.z * 0.5
	Sol.plate(root, Vector3(size.x - 0.06, 0.04, 0.004), Vector3(0, 0.19, face - 0.001), Sol.ORANGE, 0.001)
	if service:
		# A recessed grip over the refrigerant taps.
		Geo.box(root, Vector3(0.18, 0.05, 0.004), Vector3(0, -0.05, face), Sol.INK)
		Geo.box(root, Vector3(0.18, 0.012, 0.014), Vector3(0, -0.02, face + 0.004), Sol.STEEL)
		return
	for i in 7:
		Geo.box(root, Vector3(0.26, 0.012, 0.004), Vector3(0, 0.08 - i * 0.04, face), Sol.INK)

static func _fan(root: Node3D) -> void:
	for i in 3:
		var arm := Geo.group(root, Vector3.ZERO, "Blade%d" % i)
		arm.rotation.z = i * TAU / 3.0
		Geo.box(arm, Vector3(0.11, 0.15, 0.012), Vector3(0.015, 0.115, 0), Sol.IRON, false, Vector3(0, 24, 0))
		Geo.box(arm, Vector3(0.035, 0.06, 0.014), Vector3(0, 0.04, 0), Sol.STEEL)
	Geo.drum(root, 0.045, 0.078, Vector3.ZERO, Sol.STEEL, AXIS, 24)

# Aluminium fins on copper tube, between two end plates that take the screws.
static func _coil(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(0.08, size.y, size.z), Vector3(side * 0.46, 0, 0), Sol.STEEL, 0.004)
	for i in 42:
		Geo.box(root, Vector3(0.006, size.y - 0.04, size.z - 0.012), Vector3(-0.41 + i * 0.02, 0, 0), FIN)
	for i in 7:
		var y := -0.24 + i * 0.08
		Geo.drum(root, 0.009, 0.85, Vector3(0, y, face - 0.004), COPPER, Vector3(0, 0, 90), 12)

# The base pan on two feet, a post in each corner, the wall between the fan and the
# compressor, and the steel the motor, board and compressor are bolted to.
static func _chassis(root: Node3D, spec: Dictionary) -> void:
	var sections := part_sections(spec)
	for i in sections.size():
		var section := sections[i]
		Sol.plate(root, section.size, section.get_center(), Sol.IRON if i < 3 else Sol.STEEL, 0.004)
	ModuleArt.lid_tabs(root, spec)
	# Two arms carry the board tray to the right hand posts.
	for z: float in [-0.175, 0.195]:
		var inner := signf(z) * 0.11
		Geo.box(root, Vector3(0.035, 0.012, absf(z - inner)), Vector3(0.427, 0.629, (z + inner) * 0.5) - BASE, Sol.STEEL)
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		var axis := Vector3.ZERO if absf(pose.basis.z.y) > 0.9 else Vector3(0, 0, 90) if absf(pose.basis.z.x) > 0.9 else AXIS
		for point: Vector2 in mount.points:
			var at := pose * Vector3(point.x, point.y, 0)
			Geo.drum(root, 0.022, 0.016, at - pose.basis.z * 0.005, FIN, axis, 12)
			Geo.drum(root, 0.009, 0.003, at + pose.basis.z * 0.003, Sol.INK, axis, 12)
		if mount.module == "motor":
			# Two uprights on the base stand behind the motor's four seats.
			for x: float in [mount.points[0].x, -mount.points[0].x]:
				var top: float = pose.origin.y + absf(mount.points[0].y) + 0.025
				Geo.box(root, Vector3(0.034, top - 0.04, 0.012),
					Vector3(pose.origin.x + x, (top + 0.04) * 0.5, pose.origin.z - 0.012), Sol.STEEL)
