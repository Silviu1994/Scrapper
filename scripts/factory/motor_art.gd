extends RefCounted

# The mat is XZ at Y = 0. Pivots sit inside each part, while aim() gives
# a visible point on the top surface in the mat's coordinate system.
const TEAL := "246361"
const RIB := "3f8780"
const CAST := "193f40"
const IVORY := "e8dfc7"
const ALLOY := "838e8c"
const SILVER := "a5b2b7"
const BRASS := "e5af55"
const COPPER := "e77b38"
const LUGS := [
	Vector3(-0.149, 0, -0.149), Vector3(0.149, 0, -0.149),
	Vector3(-0.149, 0, 0.149), Vector3(0.149, 0, 0.149)
]

static func aim(key: String) -> Vector3:
	match key:
		"s0", "s1", "s2", "s3":
			return LUGS[int(key.right(1))] + Vector3.UP * 0.2645
		"cover":
			return Vector3(0, 0.2805, 0)
		"terminal":
			return Vector3(0, 0.209, 0.124)
		"rotor":
			return Vector3(0, 0.212, 0)
		"windings":
			return Vector3(0.1335, 0.169, 0)
		"housing":
			return Vector3(0, 0.042, 0)
	return Vector3.ZERO

static func hit(key: String, offset: Vector2) -> bool:
	match key:
		"cover":
			return offset.length() <= 0.205
		"terminal":
			return absf(offset.x) < 0.083 and absf(offset.y) < 0.043
		"rotor":
			return offset.length() < 0.086
		"windings":
			var radius := (offset + Vector2(aim(key).x, 0)).length()
			return radius >= 0.078 and radius <= 0.174
		"housing":
			return offset.length() <= 0.22
	return offset.length() <= 0.039

static func build(parent: Node3D) -> Dictionary:
	var parts := {
		"housing": Geo.group(parent, Vector3(0, 0.108, 0), "housing"),
		"windings": Geo.group(parent, Vector3(0, 0.103, 0), "windings"),
		"rotor": Geo.group(parent, Vector3(0, 0.122, 0), "rotor"),
		"terminal": Geo.group(parent, Vector3(0, 0.191, 0.124), "terminal"),
		"cover": Geo.group(parent, Vector3(0, 0.248, 0), "cover")
	}
	_housing(parts.housing)
	_windings(parts.windings)
	_rotor(parts.rotor)
	_terminal(parts.terminal)
	_cover(parts.cover)
	for i in LUGS.size():
		var key := "s%d" % i
		parts[key] = Geo.group(parent, LUGS[i] + Vector3.UP * 0.235, key)
		_screw(parts[key])
	for part: Node3D in parts.values():
		Geo.batch_static(part)
	return parts

static func _screw(root: Node3D) -> void:
	Geo.drum(root, 0.010, 0.039, Vector3(0, -0.011, 0), Geo.STEEL)
	Geo.drum(root, 0.024, 0.012, Vector3(0, 0.013, 0), "178484", Vector3.ZERO, 24)
	Geo.drum(root, 0.024, 0.009, Vector3(0, 0.023, 0), "56e1d6", Vector3.ZERO, 24, 0.88)
	Geo.box(root, Vector3(0.033, 0.002, 0.008), Vector3(0, 0.028, 0), Geo.RUBBER)
	Geo.box(root, Vector3(0.008, 0.003, 0.033), Vector3(0, 0.028, 0), Geo.RUBBER)

static func _cover(root: Node3D) -> void:
	# Cast cap, raised radial cooling vanes, central vent and a brass witness band.
	Geo.drum(root, 0.197, 0.016, Vector3(0, -0.024, 0), TEAL, Vector3.ZERO, 48)
	Geo.drum(root, 0.19, 0.015, Vector3(0, -0.009, 0), CAST, Vector3.ZERO, 48, 0.91)
	for i in 32:
		var yaw := i * 360.0 / 32
		var pos := Vector3(0, 0.002, 0.128).rotated(Vector3.UP, deg_to_rad(yaw))
		Geo.box(root, Vector3(0.013, 0.023, 0.103), pos, RIB, false, Vector3(0, yaw, 0))
	Geo.drum(root, 0.088, 0.023, Vector3(0, 0.004, 0), TEAL, Vector3.ZERO, 36, 0.92)
	Geo.drum(root, 0.076, 0.007, Vector3(0, 0.018, 0), ALLOY, Vector3.ZERO, 36)
	Geo.drum(root, 0.069, 0.009, Vector3(0, 0.023, 0), Geo.ORANGE, Vector3.ZERO, 36, 0.93)
	for i in 5:
		var offset := i - 2
		var width := 0.099 - 0.016 * absf(offset)
		Geo.box(root, Vector3(width, 0.007, 0.009), Vector3(0, 0.029, offset * 0.018), Geo.RUBBER)
	for lug: Vector3 in LUGS:
		Geo.drum(root, 0.041, 0.024, lug + Vector3.DOWN * 0.020, TEAL, Vector3.ZERO, 16)
		Geo.drum(root, 0.032, 0.004, lug + Vector3.DOWN * 0.006, ALLOY, Vector3.ZERO, 24)
		Geo.drum(root, 0.027, 0.005, lug + Vector3.DOWN * 0.005, Geo.RUBBER, Vector3.ZERO, 24)
		Geo.drum(root, 0.011, 0.006, lug + Vector3.DOWN * 0.004, "100f0e")

static func _terminal(root: Node3D) -> void:
	Geo.box(root, Vector3(0.134, 0.012, 0.061), Vector3(0, -0.017, 0), Geo.RUBBER)
	Geo.box(root, Vector3(0.12, 0.019, 0.058), Vector3(0, -0.003, 0), IVORY)
	for i in 3:
		Geo.box(root, Vector3(0.009, 0.032, 0.064), Vector3((i - 1) * 0.056, 0.002, 0), IVORY)
	for side: int in [-1, 1]:
		var x := 0.028 * side
		Geo.box(root, Vector3(0.037, 0.006, 0.045), Vector3(x, 0.008, 0), "a86329")
		Geo.drum(root, 0.016, 0.009, Vector3(x, 0.015, 0), BRASS, Vector3.ZERO, 6)
		Geo.drum(root, 0.009, 0.004, Vector3(x, 0.020, 0), SILVER)
		Geo.box(root, Vector3(0.014, 0.002, 0.003), Vector3(x, 0.022, 0), Geo.STEEL)
		var insulation := "c34528" if side > 0 else "21425e"
		Geo.drum(root, 0.008, 0.044, Vector3(0.075 * side, -0.011, -0.011), insulation, Vector3(0, 0, 90))
		Geo.drum(root, 0.009, 0.022, Vector3(0.094 * side, -0.015, -0.011), insulation)

static func _rotor(root: Node3D) -> void:
	# Laminated iron stack, teeth and keyed steel shaft.
	Geo.drum(root, 0.075, 0.107, Vector3(0, -0.027, 0), Geo.STEEL, Vector3.ZERO, 32)
	for i in 7:
		Geo.drum(root, 0.078, 0.011, Vector3(0, -0.068 + i * 0.014, 0), Geo.EDGE, Vector3.ZERO, 32)
	for i in 16:
		var yaw := i * 22.5
		var pos := Vector3(0, 0.024, 0.059).rotated(Vector3.UP, deg_to_rad(yaw))
		Geo.box(root, Vector3(0.015, 0.02, 0.035), pos, ALLOY, false, Vector3(0, yaw, 0))
	Geo.drum(root, 0.045, 0.019, Vector3(0, 0.032, 0), "96542b", Vector3.ZERO, 24)
	Geo.drum(root, 0.04, 0.009, Vector3(0, 0.042, 0), BRASS, Vector3.ZERO, 24)
	Geo.drum(root, 0.031, 0.011, Vector3(0, 0.047, 0), Geo.RUBBER, Vector3.ZERO, 24)
	Geo.drum(root, 0.024, 0.172, Vector3(0, 0.001, 0), ALLOY, Vector3.ZERO, 24)
	Geo.drum(root, 0.024, 0.005, Vector3(0, 0.0875, 0), SILVER, Vector3.ZERO, 24, 0.89)
	Geo.box(root, Vector3(0.009, 0.035, 0.008), Vector3(0, 0.073, 0.021), Geo.STEEL)

static func _windings(root: Node3D) -> void:
	# Wind all twelve iron teeth with a single instanced mesh. Its loops
	# stand on edge, tangent to the stator, at eight increasing radii.
	const TURNS := 8
	var loop := TorusMesh.new()
	loop.inner_radius = 0.0175
	loop.outer_radius = 0.024
	loop.rings = 24
	loop.ring_segments = 8
	var wire := MultiMesh.new()
	wire.transform_format = MultiMesh.TRANSFORM_3D
	wire.mesh = loop
	wire.instance_count = 12 * TURNS
	for i in 12:
		var yaw := i * 30.0
		var turn := Basis(Vector3.UP, deg_to_rad(yaw))
		var rot := Vector3(0, yaw, 0)
		Geo.box(root, Vector3(0.028, 0.079, 0.073), turn.z * 0.128, Geo.STEEL, false, rot)
		Geo.box(root, Vector3(0.044, 0.095, 0.012), turn.z * 0.093, Geo.EDGE, false, rot)
		Geo.box(root, Vector3(0.058, 0.12, 0.01), turn.z * 0.162 + Vector3.DOWN * 0.012, CAST, false, rot)
		var oval := turn * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1, 1, 2.75))
		for j in TURNS:
			var radius := 0.1055 + 0.007 * j
			wire.set_instance_transform(i * TURNS + j, Transform3D(oval, turn.z * radius))
	var coils := MultiMeshInstance3D.new()
	coils.multimesh = wire
	coils.material_override = Geo.material(COPPER)
	root.add_child(coils)

static func _housing(root: Node3D) -> void:
	# Hollow shell with a pressed bearing seat and aligned corner bosses.
	Geo.drum(root, 0.198, 0.024, Vector3(0, -0.096, 0), TEAL, Vector3.ZERO, 48)
	Geo.drum(root, 0.175, 0.009, Vector3(0, -0.081, 0), Geo.STEEL, Vector3.ZERO, 48)
	Geo.drum(root, 0.063, 0.009, Vector3(0, -0.074, 0), Geo.EDGE, Vector3.ZERO, 24)
	Geo.drum(root, 0.043, 0.01, Vector3(0, -0.073, 0), ALLOY, Vector3.ZERO, 24)
	Geo.drum(root, 0.025, 0.012, Vector3(0, -0.072, 0), Geo.RUBBER, Vector3.ZERO, 24)
	for i in 36:
		var yaw := i * 10.0
		var radial := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
		var rot := Vector3(0, yaw, 0)
		Geo.box(root, Vector3(0.035, 0.186, 0.023), radial * 0.183 + Vector3.UP * 0.009, CAST, false, rot)
		Geo.box(root, Vector3(0.035, 0.009, 0.026), radial * 0.183 + Vector3.UP * 0.1005, ALLOY, false, rot)
		Geo.box(root, Vector3(0.01, 0.165, 0.023), radial * 0.204 + Vector3.UP * 0.005, TEAL, false, rot)
	for lug: Vector3 in LUGS:
		Geo.drum(root, 0.04, 0.216, lug, TEAL, Vector3.ZERO, 16)
		Geo.drum(root, 0.043, 0.025, lug + Vector3.DOWN * 0.095, CAST, Vector3.ZERO, 16)
		Geo.drum(root, 0.019, 0.008, lug + Vector3.UP * 0.105, Geo.EDGE)
		Geo.drum(root, 0.011, 0.009, lug + Vector3.UP * 0.106, Geo.RUBBER)
