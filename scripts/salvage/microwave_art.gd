extends RefCounted

const IVORY := "e8dfc7"
const RED := "34332f"
const INK := "34332f"
const BRASS := "dba052"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"door":
			Geo.box(root, size, Vector3.ZERO, INK)
			Geo.box(root, Vector3(0.52, 0.34, 0.014), Vector3(0, 0, 0.035), Geo.EDGE)
			Geo.box(root, Vector3(0.50, 0.32, 0.018), Vector3(0, 0, 0.037), "133547")
			for i in 12:
				Geo.box(root, Vector3(0.454, 0.004, 0.004), Vector3(0, i * 0.025 - 0.138, 0.047), INK)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(0.046, 0.045, 0.088), Vector3(0.323, side * 0.155, 0.071), Geo.EDGE)
			Geo.box(root, Vector3(0.047, 0.362, 0.04), Vector3(0.323, 0, 0.12), IVORY)
		"top":
			Geo.box(root, size, Vector3.ZERO, RED)
			for i in 12:
				Geo.box(root, Vector3(0.018, 0.19, 0.004), Vector3(i * 0.041 - 0.223, 0.154, 0.025), INK)
			Geo.box(root, Vector3(0.35, 0.087, 0.004), Vector3(0, -0.19, 0.025), INK)
			Geo.label(root, "SERVICE", Vector3(0, -0.19, 0.029), 0.062, IVORY)
		"board":
			_control_board(root, size)
		"shell":
			# Rear mounting bolts face local +Z, the controls face the door.
			Geo.box(root, size, Vector3.ZERO, IVORY)
			for i in 6:
				Geo.box(root, Vector3(0.68, 0.015, 0.008), Vector3(0, i * 0.04 - 0.053, 0.35), INK)
			var front := Geo.group(root, Vector3(0, 0, -0.35), "Controls")
			front.rotation.y = PI
			_controls(front)
			Geo.batch_static(front)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(1.1, 0.098, 0.04), Vector3(0, 0.304, side * 0.36 - 0.03), IVORY)
				Geo.box(root, Vector3(0.03, 0.098, 0.68), Vector3(side * 0.535, 0.304, -0.03), IVORY)
			Geo.label(root, "SOL", Vector3(0, 0.305, -0.414), 0.069, INK, 180)
		"stand":
			Geo.box(root, Vector3(1.18, 0.065, 0.82), Vector3(0, 0.2975, 0), RED)
			Geo.box(root, Vector3(1.17, 0.145, 0.82), Vector3(0, -0.16, 0), Geo.STEEL)
			Geo.box(root, Vector3(1.04, 0.36, 0.72), Vector3(0, 0.09, 0), IVORY)
			Geo.box(root, Vector3(0.28, 0.04, 0.044), Vector3(0, 0.163, 0.38), Geo.STEEL)
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					Geo.box(root, Vector3(0.071, 0.595, 0.071), Vector3(x * 0.54, -0.0325, z * 0.362), Geo.STEEL)

static func _controls(front: Node3D) -> void:
	Geo.box(front, Vector3(0.74, 0.407, 0.004), Vector3(-0.15, 0, 0), Geo.STEEL)
	Geo.box(front, Vector3(0.70, 0.37, 0.005), Vector3(-0.15, 0, 0.002), INK)
	Geo.box(front, Vector3(0.49, 0.021, 0.006), Vector3(-0.15, -0.124, 0.003), Geo.EDGE)
	Geo.box(front, Vector3(0.277, 0.48, 0.057), Vector3(0.4, 0, 0.028), RED)
	Geo.box(front, Vector3(0.235, 0.104, 0.024), Vector3(0.4, 0.158, 0.06), INK)
	preload("res://scripts/salvage/appliance_art.gd")._sol_badge(front, Vector3(0.4, -0.01, 0.067))
	Geo.label(front, "12:00", Vector3(0.4, 0.158, 0.074), 0.08, "9ed9b3")
	for i in 6:
		Geo.box(front, Vector3(0.054, 0.037, 0.031), Vector3(0.329 + (i % 3) * 0.071, 0.064 - floori(i / 3.0) * 0.057, 0.063), IVORY)
	Geo.drum(front, 0.081, 0.048, Vector3(0.4, -0.128, 0.072), INK, AXIS, 16)
	Geo.drum(front, 0.056, 0.055, Vector3(0.4, -0.128, 0.088), IVORY, AXIS, 16)
	Geo.box(front, Vector3(0.012, 0.05, 0.009), Vector3(0.4, -0.104, 0.116), INK)

static func _control_board(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, "126d50")
	Geo.box(root, Vector3(0.18, 0.15, 0.029), Vector3(0, 0, 0.034), INK)
	for side: int in [-1, 1]:
		for i in 6:
			Geo.box(root, Vector3(0.15, 0.008, 0.005), Vector3(side * 0.165, i * 0.023 - 0.06, 0.022), BRASS)
		for i in 4:
			Geo.box(root, Vector3(0.103, 0.056, 0.043), Vector3(i * 0.14 - 0.21, side * 0.17, 0.041), IVORY if side > 0 else INK)
		Geo.drum(root, 0.04, 0.052, Vector3(side * 0.24, 0, 0.046), Geo.EDGE, AXIS)
