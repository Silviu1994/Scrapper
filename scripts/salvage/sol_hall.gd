extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Inserts := preload("res://scripts/salvage/shack_art.gd")

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.has("opening"):
		Inserts.build(root, spec)
		return
	var size: Vector3 = spec.size
	match spec.kind:
		"wall":
			_wall(root, size, spec)
		"door":
			_shutter(root, size, spec.shutter_paint)
		"beam":
			Geo.box(root, size * Vector3(0.35, 1, 1), Vector3.ZERO, Sol.INK)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(size.x, size.y, 0.06), Vector3(0, 0, side * 0.12), Finish.IRON)
				Geo.box(root, Vector3(0.32, 0.22, 0.32), Vector3(0, side * (size.y * 0.5 - 0.11), 0), Finish.STEEL)
		_:
			Inserts.build(root, spec)

static func _wall(root: Node3D, size: Vector3, spec: Dictionary) -> void:
	var face := size.z * 0.5
	var half := size.y * 0.5
	Finish.plate(root, size, Vector3.ZERO, spec.paint, 0.028)
	# Pressed seams stop short of the screw rails. Keep the inside finished too.
	var bays := maxi(2, roundi(size.x / 0.52))
	for i in range(1, bays):
		var x := size.x * (float(i) / bays - 0.5)
		Geo.box(root, Vector3(0.046, size.y - 0.42, size.z + 0.044), Vector3(x, 0, 0), spec.paint)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.21, 0.24), Vector3(0, side * (half - 0.105), 0), Finish.IRON)
	Geo.box(root, Vector3(size.x, 0.23, 0.23), Vector3(0, 0.54 - half, 0), Sol.ORANGE)
	Geo.box(root, Vector3(size.x, 0.052, 0.23), Vector3(0, 0.34 - half, 0), Sol.ORANGE)
	if spec.key == "rear":
		return
	var width := size.x - 0.84
	var center := Vector3(0, 0.31, face + 0.048)
	if spec.key.begins_with("side_"):
		Finish.plate(root, Vector3(width, 1.17, 0.088), center, Finish.IRON, 0.04)
		Finish.plate(root, Vector3(width - 0.1, 1.07, 0.064), center + Vector3.BACK * 0.052, spec.paint, 0.029)
		Sol.badge(root, center + Vector3(0.79 - width * 0.5, 0, 0.092), 1.05)
		Geo.box(root, Vector3(0.048, 0.85, 0.025), center + Vector3(1.57 - width * 0.5, 0, 0.08), Sol.ORANGE)
		Geo.label(root, spec.sign, center + Vector3(0.72, 0, 0.094), 0.68, Sol.INK)
	elif spec.key == "front_l":
		Finish.plate(root, Vector3(1.86, 1.65, 0.09), center, Finish.IRON, 0.044)
		Finish.plate(root, Vector3(1.76, 1.55, 0.07), center + Vector3.BACK * 0.05, spec.paint, 0.033)
		Sol.badge(root, center + Vector3.BACK * 0.093, 1.48)
	else:
		Finish.plate(root, Vector3(width, 1.38, 0.09), center, Sol.INK, 0.04)
		for i in 3:
			Geo.box(root, Vector3(0.12, 0.28, 0.024), center + Vector3((i - 1) * 0.23, 0.42, 0.05),
					Sol.ORANGE, false, Vector3(0, 0, -26))
		for i in 5:
			Geo.box(root, Vector3(width - 0.18, 0.115, 0.082), center + Vector3(0, 0.095 - i * 0.16, 0.066),
					Finish.STEEL, false, Vector3(30, 0, 0))

static func _shutter(root: Node3D, size: Vector3, paint: String) -> void:
	var face := size.z * 0.5
	var half := size.y * 0.5
	var width := size.x - 0.72
	Geo.box(root, size, Vector3.ZERO, Finish.IRON)
	var count := floori(size.y / 0.17)
	var step := size.y / count
	for i in count:
		var y := (i + 0.5) * step - half
		Geo.box(root, Vector3(width, step - 0.013, size.z + 0.027), Vector3(0, y, 0), paint)
	for side: int in [-1, 1]:
		var x := side * (size.x * 0.5 - 0.19)
		Geo.box(root, Vector3(0.32, size.y, 0.042), Vector3(x, 0, face), Finish.STEEL)
		Geo.box(root, Vector3(0.042, size.y, 0.058), Vector3(x + side * 0.12, 0, face), Finish.IRON)
	Geo.box(root, Vector3(size.x, 0.17, 0.09), Vector3(0, half - 0.09, face), Sol.INK)
	Geo.box(root, Vector3(size.x, 0.28, 0.065), Vector3(0, 0.14 - half, face), Geo.RUBBER)
	for i in floori((size.x - 0.24) / 0.28):
		Geo.box(root, Vector3(0.12, 0.24, 0.02), Vector3(0.26 - size.x * 0.5 + i * 0.28, 0.14 - half, face + 0.04),
				Finish.CREAM, false, Vector3(0, 0, -28))
	for i in 4:
		var p := Vector3((i - 1.5) * width / 4.0, 0.44, face + 0.022)
		Finish.plate(root, Vector3(width * 0.25 - 0.054, 0.51, 0.076), p, Finish.IRON, 0.036)
		Geo.box(root, Vector3(width * 0.25 - 0.16, 0.4, 0.016), p + Vector3.BACK * 0.035, "193645")
	Finish.plate(root, Vector3(0.62, 0.2, 0.073), Vector3(0, -0.49, face + 0.034), Sol.INK, 0.035)
	Geo.box(root, Vector3(0.48, 0.056, 0.05), Vector3(0, -0.49, face + 0.079), Finish.STEEL)
