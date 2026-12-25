extends RefCounted

# Workbench service view of the washer's SRF-16 control board. Local +Y
# points out of the mat, +Z toward the operator. All distances in metres.
const GREEN := "126d50"
const TRACE := "61b178"
const GOLD := "d9af58"
const INK := "eae5c9"
const DARK := "20292c"
const SILVER := "9eaead"
const SIDE := 0.172
const PITCH := 0.067
const LUG := 0.087

static func aim(key: String) -> Vector3:
	match key:
		"s0", "s1":
			return Vector3(-LUG if key == "s0" else LUG, 0.073, 0)
		"heatsink":
			return Vector3(0, 0.091, 0)
		"chip":
			return Vector3(0, 0.044, 0)
		"capacitors":
			return Vector3(-SIDE, 0.085, 0)
		"connectors":
			return Vector3(SIDE, 0.056, 0)
		"board":
			return Vector3(0, 0.016, 0)
	return Vector3.ZERO

# The view ray hits a plane through aim(). Keep the whole row grabbable
# when the three cans or three sockets lift as one assembly.
static func hit(key: String, offset: Vector2) -> bool:
	var d := offset.abs()
	match key:
		"s0", "s1":
			return d.length() <= 0.034
		"heatsink":
			return (d.x <= 0.065 and d.y <= 0.073) or (d.x <= 0.113 and d.y <= 0.035)
		"chip":
			return d.x <= 0.063 and d.y <= 0.062
		"capacitors", "connectors":
			return d.x <= 0.041 and d.y <= PITCH + 0.04
		"board":
			return d.x <= 0.245 and d.y <= 0.16
	return false

static func build(parent: Node3D) -> Dictionary:
	var parts := {
		"board": Geo.group(parent, Vector3.ZERO, "board"),
		"capacitors": Geo.group(parent, Vector3(-SIDE, 0.016, 0), "capacitors"),
		"connectors": Geo.group(parent, Vector3(SIDE, 0.016, 0), "connectors"),
		"chip": Geo.group(parent, Vector3(0, 0.018, 0), "chip"),
		"heatsink": Geo.group(parent, Vector3(0, 0.044, 0), "heatsink")
	}
	_board(parts.board)
	_chip(parts.chip)
	_heatsink(parts.heatsink)
	for i in 3:
		_capacitor(parts.capacitors, (i - 1) * PITCH)
		_connector(parts.connectors, (i - 1) * PITCH)
	for key: String in ["s0", "s1"]:
		parts[key] = Geo.group(parent, aim(key) - Vector3.UP * 0.017, key)
		_screw(parts[key])
	for part: Node3D in parts.values():
		Geo.batch_static(part)
	return parts

static func _print(root: Node3D, text: String, pos: Vector3, height: float) -> void:
	var mark := Geo.label(root, text, pos, height, INK)
	mark.rotation_degrees.x = -90

static func _board(root: Node3D) -> void:
	Geo.box(root, Vector3(0.49, 0.014, 0.32), Vector3(0, 0.003, 0), "174336")
	Geo.box(root, Vector3(0.49, 0.006, 0.32), Vector3(0, 0.011, 0), GREEN)
	# Edge connector and parallel traces fanning into the controller pads.
	for i in 13:
		var x := 0.015 * (i - 6)
		Geo.box(root, Vector3(0.01, 0.002, 0.026), Vector3(x, 0.015, 0.146), GOLD)
		Geo.box(root, Vector3(0.002, 0.001, 0.024), Vector3(x, 0.0145, 0.121), TRACE)
		var delta := x * 0.4
		var length := Vector2(delta, 0.051).length()
		Geo.box(root, Vector3(0.002, 0.001, length), Vector3(x - delta / 2, 0.0145, 0.084), TRACE,
			false, Vector3(0, rad_to_deg(atan2(delta, 0.051)), 0))
	_print(root, "SRF-16    /    REV  02", Vector3(0, 0.016, -0.132), 0.016)
	_print(root, "C1   C2   C3", Vector3(-SIDE, 0.016, -0.14), 0.012)
	_print(root, "J1   J2   J3", Vector3(SIDE, 0.016, -0.122), 0.012)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var hole := Vector3(side * 0.221, 0.014, end * 0.136)
			Geo.drum(root, 0.013, 0.003, hole, GOLD)
			Geo.drum(root, 0.008, 0.004, hole, DARK)
		# Standoffs remain with the substrate after lifting the heat sink.
		Geo.drum(root, 0.017, 0.03, Vector3(LUG * side, 0.029, 0), GOLD)
		Geo.drum(root, 0.008, 0.003, Vector3(LUG * side, 0.044, 0), DARK)
		for i in 7:
			var z := (i - 3) * 0.021
			Geo.box(root, Vector3(0.107, 0.001, 0.003), Vector3(side * 0.104, 0.0145, z), TRACE)
			Geo.drum(root, 0.0045, 0.002, Vector3(side * 0.114, 0.015, z), GOLD)
		for i in 3:
			var z := PITCH * (i - 1)
			for j in 3:
				var x := side * SIDE + (j - 1) * 0.018
				Geo.drum(root, 0.006, 0.002, Vector3(x, 0.015, z), GOLD)
			Geo.box(root, Vector3(0.078, 0.002, 0.002), Vector3(SIDE * side, 0.015, z - 0.032), INK)
		# Small surface mount resistors and their soldered end caps.
		for i in 5:
			var x := side * (0.112 + i * 0.018)
			Geo.box(root, Vector3(0.009, 0.006, 0.022), Vector3(x, 0.017, 0.128), SILVER)
			Geo.box(root, Vector3(0.01, 0.008, 0.013), Vector3(x, 0.018, 0.128), DARK)
	# Land grid revealed by the controller.
	for i in 8:
		for j in 8:
			Geo.box(root, Vector3(0.007, 0.002, 0.007),
				Vector3((i - 3.5) * 0.012, 0.015, (j - 3.5) * 0.012), GOLD)

static func _chip(root: Node3D) -> void:
	Geo.box(root, Vector3(0.1, 0.022, 0.1), Vector3(0, 0.009, 0), DARK)
	Geo.box(root, Vector3(0.092, 0.006, 0.092), Vector3(0, 0.023, 0), "364048")
	Geo.drum(root, 0.005, 0.002, Vector3(-0.035, 0.026, -0.035), GOLD)
	_print(root, "SRF-16", Vector3(0, 0.027, -0.006), 0.019)
	_print(root, "MCU   04", Vector3(0, 0.027, 0.015), 0.011)
	for side: int in [-1, 1]:
		for i in 9:
			var p := (i - 4) * 0.01
			Geo.box(root, Vector3(0.016, 0.008, 0.005), Vector3(side * 0.054, 0.001, p), SILVER)
			Geo.box(root, Vector3(0.005, 0.008, 0.016), Vector3(p, 0.001, side * 0.054), SILVER)

static func _heatsink(root: Node3D) -> void:
	Geo.box(root, Vector3(0.218, 0.012, 0.05), Vector3(0, 0.006, 0), SILVER)
	Geo.box(root, Vector3(0.123, 0.013, 0.13), Vector3(0, 0.0065, 0), Geo.STEEL)
	for i in 9:
		Geo.box(root, Vector3(0.007, 0.034, 0.13), Vector3((i - 4) * 0.014, 0.03, 0), SILVER)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.008, 0.002, Vector3(side * LUG, 0.012, 0), DARK)

static func _screw(root: Node3D) -> void:
	Geo.drum(root, 0.007, 0.026, Vector3(0, -0.011, 0), Geo.STEEL)
	Geo.drum(root, 0.019, 0.009, Vector3(0, 0.0045, 0), "178484", Vector3.ZERO, 24)
	Geo.drum(root, 0.019, 0.006, Vector3(0, 0.012, 0), "56e1d6", Vector3.ZERO, 24, 0.88)
	Geo.box(root, Vector3(0.026, 0.002, 0.006), Vector3(0, 0.016, 0), Geo.RUBBER)
	Geo.box(root, Vector3(0.006, 0.003, 0.026), Vector3(0, 0.016, 0), Geo.RUBBER)

static func _capacitor(root: Node3D, z: float) -> void:
	Geo.drum(root, 0.029, 0.009, Vector3(0, 0.004, z), DARK, Vector3.ZERO, 24)
	Geo.drum(root, 0.027, 0.056, Vector3(0, 0.036, z), "224b79", Vector3.ZERO, 24)
	Geo.drum(root, 0.027, 0.004, Vector3(0, 0.064, z), "285e8b", Vector3.ZERO, 24, 0.91)
	Geo.drum(root, 0.021, 0.004, Vector3(0, 0.067, z), SILVER, Vector3.ZERO, 24)
	Geo.box(root, Vector3(0.004, 0.05, 0.013), Vector3(-0.026, 0.035, z), INK)
	for angle: int in [-45, 45]:
		Geo.box(root, Vector3(0.034, 0.001, 0.002), Vector3(0, 0.069, z), Geo.STEEL, false, Vector3(0, angle, 0))

static func _connector(root: Node3D, z: float) -> void:
	Geo.box(root, Vector3(0.068, 0.035, 0.048), Vector3(0, 0.0175, z), INK)
	Geo.box(root, Vector3(0.056, 0.002, 0.032), Vector3(0, 0.035, z), DARK)
	Geo.box(root, Vector3(0.026, 0.013, 0.009), Vector3(0, 0.032, z + 0.023), Geo.ORANGE)
	for i in 3:
		Geo.box(root, Vector3(0.007, 0.008, 0.016), Vector3((i - 1) * 0.018, 0.036, z), GOLD)
