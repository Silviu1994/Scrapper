extends RefCounted

# Local +Z points out of each panel, including the side doors and wheel hubs.
const FRONT := Vector3(90, 0, 0)
const GLASS := "193645"
const INK := "20292b"
const BRASS := "d09740"

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var paint: String = spec.paint
	match spec.key:
		"door_l", "door_r":
			_door(root, paint, 1 if spec.key == "door_l" else -1, spec.vehicle_index)
		"hood":
			# The service face stays flush with the front of the full hood
			# envelope. Its top now fits on the pallet after release.
			var front := Geo.group(root, Vector3(0, 0, size.z * 0.5 - 0.05), "Hood")
			_hood(front, paint, spec.vehicle_index)
			Geo.batch_static(front)
		"fender_l", "fender_r":
			_fender(root, size, paint, 1 if spec.key == "fender_l" else -1)
		"control":
			_control(root, size)
		"radiator":
			_radiator(root, size)
		"engine":
			_engine(root)
		"wheel_1", "wheel_2", "wheel_3", "wheel_4":
			_wheel(root, paint)

static func _door(root: Node3D, paint: String, side: int, variant: int) -> void:
	Geo.box(root, Vector3(1.26, 0.59, 0.14), Vector3(0, -0.36, 0), paint)
	Geo.box(root, Vector3(1.26, 0.72, 0.092), Vector3(0, 0.295, 0), INK)
	Geo.box(root, Vector3(1.105, 0.562, 0.106), Vector3(0, 0.298, 0), GLASS)
	for s: int in [-1, 1]:
		Geo.box(root, Vector3(0.06, 0.72, 0.114), Vector3(0.598 * s, 0.295, 0), paint)
		Geo.box(root, Vector3(1.245, 0.055, 0.114), Vector3(0, 0.295 + s * 0.331, 0), paint)
	# Raised mirror on the leading edge and recessed latch toward the bed.
	Geo.box(root, Vector3(0.104, 0.068, 0.27), Vector3(-0.561 * side, 0.046, 0.171), Geo.STEEL)
	Geo.box(root, Vector3(0.132, 0.32, 0.166), Vector3(-0.561 * side, 0.169, 0.294), INK)
	Geo.box(root, Vector3(0.018, 0.257, 0.119), Vector3(-0.498 * side, 0.169, 0.294), Geo.EDGE)
	Geo.box(root, Vector3(0.25, 0.083, 0.027), Vector3(0.423 * side, -0.167, 0.076), INK)
	Geo.box(root, Vector3(0.18, 0.03, 0.038), Vector3(0.423 * side, -0.152, 0.092), Geo.EDGE)
	Geo.box(root, Vector3(1.235, 0.075, 0.013), Vector3(0, -0.355, 0.07), Geo.PAINT)
	Geo.box(root, Vector3(0.411, 0.223, 0.023), Vector3(0, -0.355, 0.08), INK)
	Geo.label(root, "0%d" % (variant + 1), Vector3(0, -0.355, 0.095), 0.173, Geo.PAINT)

static func _hood(root: Node3D, paint: String, variant: int) -> void:
	# The top and grille lift together. All four screws face forward.
	Geo.box(root, Vector3(2.42, 0.66, 0.1), Vector3.ZERO, paint)
	Geo.box(root, Vector3(2.44, 0.08, 1.07), Vector3(0, 0.29, -0.585), paint)
	Geo.box(root, Vector3(1.34, 0.51, 0.046), Vector3(0, 0, 0.059), INK)
	for i in 5:
		Geo.box(root, Vector3(1.253, 0.025, 0.025), Vector3(0, (i - 2) * 0.091, 0.084), Geo.EDGE)
	Geo.box(root, Vector3(0.369, 0.195, 0.037), Vector3(0, 0, 0.109), Geo.DARK)
	Geo.label(root, ["U  4", "V  6", "T  8"][variant], Vector3(0, 0, 0.132), 0.12, Geo.PAINT)
	for side: int in [-1, 1]:
		var x := 0.894 * side
		Geo.box(root, Vector3(0.361, 0.393, 0.066), Vector3(x, 0, 0.072), INK)
		if variant == 1:
			Geo.box(root, Vector3(0.304, 0.198, 0.06), Vector3(x, 0.045, 0.109), "ecd4a0")
		else:
			Geo.drum(root, 0.132, 0.068, Vector3(x, 0.039, 0.113), "ecd4a0", FRONT, 16)
		Geo.box(root, Vector3(0.296, 0.046, 0.04), Vector3(x, -0.144, 0.113), BRASS)
		Geo.box(root, Vector3(0.067, 0.035, 0.89), Vector3(0.505 * side, 0.337, -0.567), paint)

static func _fender(root: Node3D, size: Vector3, paint: String, side: int) -> void:
	Geo.box(root, size, Vector3.ZERO, paint)
	Geo.box(root, Vector3(1.06, 0.075, 0.015), Vector3(0, 0.05, 0.06), Geo.PAINT)
	Geo.box(root, Vector3(0.497, 0.223, 0.023), Vector3(0.09 * side, 0.05, 0.07), INK)
	for i in 5:
		Geo.box(root, Vector3(0.038, 0.181, 0.017), Vector3((i - 1) * 0.084 * side, 0.05, 0.087),
				Geo.STEEL, false, Vector3(0, 0, -20 * side))
	Geo.box(root, Vector3(0.175, 0.071, 0.031), Vector3(-0.371 * side, 0.05, 0.08), BRASS)

static func _control(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, "126d50")
	Geo.box(root, Vector3(0.184, 0.135, 0.043), Vector3(0, 0, 0.067), INK)
	Geo.label(root, "ECU", Vector3(0, 0, 0.092), 0.066, Geo.PAINT)
	for i in 6:
		Geo.box(root, Vector3(0.068, 0.054, 0.033), Vector3((i - 2.5) * 0.094, 0.173, 0.061), Geo.PAINT)
		Geo.box(root, Vector3(0.032, 0.052, 0.009), Vector3((i - 2.5) * 0.07, -0.216, 0.052), BRASS)
		Geo.box(root, Vector3(0.3, 0.008, 0.008), Vector3(0, (i - 2.5) * 0.036, 0.05), BRASS)
		var x := -0.164 if i < 3 else 0.164
		Geo.drum(root, 0.03, 0.058, Vector3(x, (i % 3 - 1) * 0.082, 0.077), INK, FRONT)
		Geo.drum(root, 0.023, 0.008, Vector3(x, (i % 3 - 1) * 0.082, 0.108), Geo.EDGE, FRONT)

static func _radiator(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, Geo.STEEL)
	Geo.box(root, Vector3(0.876, 0.499, 0.021), Vector3(0, 0, 0.07), INK)
	for i in 18:
		Geo.box(root, Vector3(0.019, 0.425, 0.026), Vector3((i - 8.5) * 0.048, 0, 0.084), Geo.EDGE)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(1.075, 0.052, 0.048), Vector3(0, 0.231 * side, 0.073), BRASS)
		Geo.box(root, Vector3(0.846, 0.031, 0.021), Vector3(0, 0.109 * side, 0.096), Geo.STEEL)

static func _engine(root: Node3D) -> void:
	Geo.box(root, Vector3(2.04, 0.192, 0.79), Vector3(0, -0.184, 0), INK)
	Geo.box(root, Vector3(1.342, 0.351, 0.43), Vector3(0, 0.086, -0.08), Geo.STEEL)
	Geo.box(root, Vector3(1.421, 0.094, 0.521), Vector3(0, 0.229, -0.045), "ad452c")
	for i in 6:
		var x := (i - 2.5) * 0.203
		Geo.drum(root, 0.075, 0.301, Vector3(x, 0.043, 0.188), INK)
		Geo.drum(root, 0.081, 0.065, Vector3(x, 0.162, 0.188), Geo.EDGE)
		Geo.drum(root, 0.035, 0.186, Vector3(x, 0.049, 0.274), BRASS)
	Geo.drum(root, 0.064, 1.261, Vector3(0, -0.043, 0.327), Geo.STEEL, Vector3(0, 0, 90))
	# The ECU screws seat on this rail, which stays with the engine.
	Geo.box(root, Vector3(0.69, 0.082, 0.146), Vector3(-0.635, 0.015, 0.322), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.149, 0.52, Vector3(0.811 * side, 0.084, -0.052), Geo.DARK, FRONT, 16)
		Geo.drum(root, 0.113, 0.065, Vector3(0.811 * side, 0.084, 0.24), Geo.EDGE, FRONT, 16)
		Geo.drum(root, 0.052, 0.045, Vector3(0.811 * side, 0.084, 0.287), Geo.DARK, FRONT, 16)

static func _wheel(root: Node3D, paint: String) -> void:
	Geo.drum(root, 0.51, 0.46, Vector3.ZERO, Geo.RUBBER, FRONT, 16)
	for i in 16:
		var angle := i * 22.5
		var radial := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.163, 0.08, 0.47), radial * 0.51, "3b3532", false, Vector3(0, 0, angle))
	Geo.drum(root, 0.344, 0.054, Vector3(0, 0, 0.231), Geo.EDGE, FRONT, 16)
	Geo.drum(root, 0.277, 0.04, Vector3(0, 0, 0.26), paint, FRONT, 16)
	Geo.drum(root, 0.094, 0.066, Vector3(0, 0, 0.296), INK, FRONT, 8)
