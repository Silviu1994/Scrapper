extends RefCounted

# A worn canvas holdall: a soft body with leather ends and straps, a closed zip, two handles and a sewn
# patch. It lies along X on its base, its front towards +Z.
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const SIZE := Vector3(0.64, 0.33, 0.33) # With the handles.
const CANVAS := "8b7d55"
const WORN := "a19371"
const LEATHER := "5f3b25"
const BRASS := "c59b52"
const PATCH := "50706a"

static func build(root: Node3D) -> void:
	Home._cloth(root, Vector3(0.58, 0.245, 0.31), Vector3(0, 0.123, 0), CANVAS, 0.11)
	# Rubbed pale along the top.
	Home._cloth(root, Vector3(0.46, 0.03, 0.17), Vector3(-0.01, 0.233, 0), WORN, 0.014)
	for side: int in [-1, 1]:
		Home._cloth(root, Vector3(0.05, 0.2, 0.25), Vector3(side * 0.285, 0.12, 0), LEATHER, 0.024)
		# A strap over the top and down both faces, with its buckle in front.
		var x := side * 0.15
		Geo.box(root, Vector3(0.048, 0.008, 0.19), Vector3(x, 0.249, 0), LEATHER)
		for face: int in [-1, 1]:
			Geo.box(root, Vector3(0.048, 0.085, 0.01), Vector3(x, 0.213, face * 0.119), LEATHER, false, Vector3(face * -48, 0, 0))
			Geo.box(root, Vector3(0.048, 0.125, 0.01), Vector3(x, 0.122, face * 0.154), LEATHER)
		Geo.box(root, Vector3(0.06, 0.04, 0.01), Vector3(x, 0.14, 0.161), BRASS)
		Geo.box(root, Vector3(0.036, 0.018, 0.012), Vector3(x, 0.14, 0.162), LEATHER)
	# One handle stands up, the other has fallen to the back.
	for handle: Array in [[0.045, -8.0], [-0.075, -62.0]]:
		var loop := Geo.group(root, Vector3(0, 0.245, handle[0]), "Handle")
		loop.rotation_degrees.x = handle[1]
		for side: int in [-1, 1]:
			Geo.box(loop, Vector3(0.022, 0.082, 0.016), Vector3(side * 0.095, 0.036, 0), LEATHER, false, Vector3(0, 0, side * 14))
		Geo.box(loop, Vector3(0.17, 0.022, 0.024), Vector3(0, 0.078, 0), LEATHER)
		Geo.batch_static(loop)
	# The zip and its pull.
	Geo.box(root, Vector3(0.44, 0.006, 0.022), Vector3(0, 0.249, 0), Geo.DARK)
	Geo.box(root, Vector3(0.03, 0.008, 0.012), Vector3(0.19, 0.254, 0), BRASS)
	Geo.box(root, Vector3(0.012, 0.004, 0.04), Vector3(0.205, 0.253, 0.02), BRASS, false, Vector3(0, 35, 0))
	# A patch over an old tear, with its stitches.
	Geo.box(root, Vector3(0.095, 0.075, 0.006), Vector3(0.015, 0.105, 0.155), PATCH, false, Vector3(0, 0, -5))
	for i in 4:
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.011, 0.003, 0.002), Vector3(-0.015 + i * 0.022 + side * 0.002, 0.105 + side * 0.031, 0.159), WORN, false, Vector3(0, 0, -5))
	Geo.batch_static(root)
