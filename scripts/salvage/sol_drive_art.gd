extends RefCounted

const Sol := preload("res://scripts/salvage/sol_component.gd")
const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)

# Service faces point along +Z. The shared module builder adds the sleeves
# at the recipe points, including on assemblies removed from their mounts.
static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.module:
		"motor": _motor(root)
		"pump", "generic_pump": _pump(root)
		"compressor": _compressor(root, spec.points)
		"heat_pump": _heat_pump(root)
		"gas_burner": _gas_burner(root)

static func _motor(root: Node3D) -> void:
	# Long cooling ribs between the cast bells, with a copper winding visible
	# through the radial grille. Both bells overlap the four through sleeves.
	Sol.cylinder(root, 0.091, 0.211, Vector3.ZERO, Sol.IRON)
	for i in 20:
		var angle := i * 18.0
		var radial := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.009, 0.024, 0.204), radial * 0.099, Geo.rust(Sol.STEEL, true), false, Vector3(0, 0, angle))
	for side: int in [-1, 1]:
		Sol.cylinder(root, 0.109, 0.029, Vector3(0, 0, side * 0.115), Sol.CREAM)
		Geo.drum(root, 0.111, 0.009, Vector3(0, 0, side * 0.101), Sol.ORANGE, AXIS, 32)
		Geo.drum(root, 0.091, 0.01, Vector3(0, 0, side * 0.13), Geo.rust(Sol.STEEL, true), AXIS, 32)
	Geo.drum(root, 0.082, 0.006, Vector3(0, 0, 0.135), Sol.INK, AXIS, 32)
	Geo.drum(root, 0.069, 0.003, Vector3(0, 0, 0.138), Sol.COPPER, AXIS, 32)
	for i in 18:
		var angle := i * 20.0
		var radial := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.01, 0.041, 0.007), radial * 0.057 + Vector3.BACK * 0.141,
			Sol.IRON, false, Vector3(0, 0, angle - 12))
	Sol.cylinder(root, 0.042, 0.009, Vector3(0, 0, 0.142), Sol.CREAM)
	Sol.tag(root, Vector3(0, 0, 0.1465), 0.071, "M1")
	Geo.drum(root, 0.053, 0.012, Vector3(0, 0, -0.137), Geo.rust(Sol.IRON, true), AXIS, 32)
	Geo.drum(root, 0.026, 0.015, Vector3(0, 0, -0.142), Sol.BRASS, AXIS, 16)
	Geo.drum(root, 0.013, 0.004, Vector3(0, 0, -0.148), Sol.INK, AXIS, 16)

static func _gas_burner(root: Node3D) -> void:
	# Flange against the exchanger, fan scroll with its motor, gas valve below.
	Sol.plate(root, Vector3(0.27, 0.11, 0.016), Vector3(0, 0, -0.092), Sol.IRON, 0.006)
	Sol.cylinder(root, 0.062, 0.05, Vector3(0, 0, -0.06), Sol.STEEL)
	Sol.cylinder(root, 0.076, 0.085, Vector3(0, 0.01, 0.005), Sol.CREAM)
	Geo.drum(root, 0.078, 0.012, Vector3(0, 0.01, 0.028), Sol.ORANGE, AXIS, 32)
	Sol.cylinder(root, 0.045, 0.04, Vector3(0, 0.01, 0.066), Sol.IRON)
	for i in 5:
		Geo.drum(root, 0.049, 0.004, Vector3(0, 0.01, 0.052 + i * 0.007), Geo.rust(Sol.STEEL, true), AXIS, 24)
	Sol.plate(root, Vector3(0.09, 0.05, 0.07), Vector3(0, -0.098, 0.01), Sol.BRASS, 0.006)
	Geo.drum(root, 0.016, 0.075, Vector3(-0.075, -0.098, 0.01), Sol.COPPER, CROSS, 16)
	Geo.drum(root, 0.02, 0.05, Vector3(0, -0.07, 0.01), Sol.BRASS, Vector3.ZERO, 12)
	# The ears that carry the two bolts.
	Sol.plate(root, Vector3(0.2, 0.034, 0.012), Vector3(0, 0.01, 0.074), Sol.IRON, 0.004)
	# Spark lead to the electrode behind the flange.
	Geo.box(root, Vector3(0.01, 0.07, 0.01), Vector3(0.07, 0.07, -0.03), Sol.INK, false, Vector3(0, 0, 30))
	Geo.drum(root, 0.012, 0.035, Vector3(0.056, 0.1, -0.075), "eadaba", AXIS, 12)
	Sol.tag(root, Vector3(0, 0.01, 0.089), 0.064, "G1")

static func _pump(root: Node3D) -> void:
	# Offset suction port and upright discharge leave both side bolts free.
	Sol.cylinder(root, 0.061, 0.112, Vector3(0, 0, -0.039), Sol.IRON)
	for i in 5:
		Geo.drum(root, 0.068, 0.006, Vector3(0, 0, -0.082 + i * 0.017), Geo.rust(Sol.STEEL, true), AXIS, 32)
	var scroll := Vector3(0, -0.012, 0.039)
	Sol.cylinder(root, 0.076, 0.056, scroll, Sol.CREAM)
	Geo.drum(root, 0.078, 0.009, scroll + Vector3.BACK * 0.016, Sol.ORANGE, AXIS, 32)
	Sol.cylinder(root, 0.055, 0.012, scroll + Vector3.BACK * 0.029, Sol.STEEL)
	var port := Vector3(0, -0.022, 0.073)
	Geo.drum(root, 0.039, 0.014, port, Geo.rust(Sol.IRON, true), AXIS, 32)
	Geo.drum(root, 0.031, 0.022, port + Vector3.BACK * 0.013, Sol.BRASS, AXIS, 12)
	Geo.drum(root, 0.024, 0.006, port + Vector3.BACK * 0.023, Sol.COPPER, AXIS, 32)
	Geo.drum(root, 0.018, 0.004, port + Vector3.BACK * 0.025, Sol.INK, AXIS, 32)
	var outlet := Vector3(0.032, 0.063, 0.034)
	Geo.drum(root, 0.022, 0.06, outlet, Sol.COPPER)
	Geo.drum(root, 0.029, 0.013, outlet + Vector3.UP * 0.029, Sol.BRASS, Vector3.ZERO, 12)
	Geo.drum(root, 0.016, 0.002, outlet + Vector3.UP * 0.036, Sol.INK)
	Sol.plate(root, Vector3(0.091, 0.036, 0.016), Vector3(0, 0.042, 0.069), Sol.IRON, 0.005)
	Sol.tag(root, Vector3(0, 0.042, 0.077), 0.073, "P1")

static func _compressor(root: Node3D, points: PackedVector2Array) -> void:
	# Weld the upright pressure vessel to both crossbars below its rolled seam.
	for pt: Vector2 in points:
		Geo.box(root, Vector3(absf(pt.x), 0.036, 0.078), Vector3(pt.x * 0.5, pt.y, 0), Geo.rust(Sol.STEEL, true))
		Geo.box(root, Vector3(0.074, 0.036, 0.184), Vector3(pt.x * 0.76, pt.y, 0.06), Geo.rust(Sol.IRON, true))
		Geo.box(root, Vector3(0.064, 0.016, 0.176), Vector3(pt.x * 0.76, pt.y + 0.014, 0.06), Geo.rust(Sol.STEEL, true))
	Sol.cylinder(root, 0.126, 0.226, Vector3.ZERO, Sol.IRON, Vector3.ZERO, 40)
	for side: int in [-1, 1]:
		var axis := Vector3(90 - side * 90, 0, 0)
		Geo.drum(root, 0.126, 0.022, Vector3(0, side * 0.123, 0), Geo.rust(Sol.IRON, true), axis, 40, 0.88)
		Geo.drum(root, 0.111, 0.016, Vector3(0, side * 0.142, 0), Geo.rust(Sol.IRON, true), axis, 40, 0.61)
		Geo.drum(root, 0.131, 0.006, Vector3(0, side * 0.01, 0), Geo.rust(Sol.STEEL, true), Vector3.ZERO, 40)
	Geo.drum(root, 0.133, 0.015, Vector3.ZERO, Sol.ORANGE, Vector3.ZERO, 40)
	Sol.plate(root, Vector3(0.154, 0.092, 0.056), Vector3(0, -0.064, 0.122), Sol.CREAM, 0.011)
	Sol.tag(root, Vector3(0, -0.064, 0.15), 0.127, "C1")
	for side: int in [-1, 1]:
		var p := Vector3(side * 0.063, 0.058, 0.138)
		Geo.drum(root, 0.024, 0.024, p - Vector3.BACK * 0.026, Geo.rust(Sol.STEEL, true), AXIS, 24)
		Geo.drum(root, 0.014, 0.066, p, Sol.COPPER, AXIS, 24)
		Geo.drum(root, 0.023, 0.024, p + Vector3.BACK * 0.035, Sol.BRASS, AXIS, 12)
		Geo.drum(root, 0.014, 0.013, p + Vector3.BACK * 0.051, Sol.COPPER, AXIS, 24)
		Geo.drum(root, 0.01, 0.004, p + Vector3.BACK * 0.056, Sol.INK, AXIS, 24)

static func _heat_pump(root: Node3D) -> void:
	# Earlier dryer saves use a twin canister assembly and a finned condenser.
	Sol.plate(root, Vector3(0.35, 0.015, 0.25), Vector3(0, -0.0925, 0), Sol.IRON, 0.005)
	for side: int in [-1, 1]:
		var x := side * 0.049
		Sol.cylinder(root, 0.043, 0.15, Vector3(x, -0.012, -0.062), Sol.IRON, Vector3.ZERO)
		Geo.drum(root, 0.045, 0.013, Vector3(x, 0.058, -0.062), Geo.rust(Sol.STEEL, true))
		Geo.drum(root, 0.01, 0.024, Vector3(x, 0.073, -0.062), Sol.COPPER)
		Geo.drum(root, 0.009, 0.14, Vector3(x, 0.082, 0.001), Sol.COPPER, AXIS, 16)
		Sol.plate(root, Vector3(0.31, 0.014, 0.105), Vector3(0, side * 0.089, 0.06), Sol.CREAM, 0.006)
	for i in 15:
		Geo.box(root, Vector3(0.005, 0.17, 0.092), Vector3((i - 7) * 0.012, 0, 0.055), Geo.rust(Sol.STEEL, true))
	for i in 5:
		var y := 0.068 - i * 0.034
		Geo.drum(root, 0.008, 0.153, Vector3(0, y, 0.106), Sol.COPPER, CROSS, 16)
		if i < 4:
			var x := 0.076 if i % 2 == 0 else -0.076
			Geo.drum(root, 0.008, 0.04, Vector3(x, y - 0.017, 0.106), Sol.COPPER, Vector3.ZERO, 16)
