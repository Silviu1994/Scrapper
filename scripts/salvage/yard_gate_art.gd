extends RefCounted

const ENAMEL := "296260"
const FRAME := "344747"
const MESH := "596762"
const AMBER := "eda338"
const INK := "202e30"

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"latch":
			_latch(root, spec.size)
		"gate":
			_leaf(root, spec.points)
		"panel_l", "panel_r":
			_panel(root, -1 if spec.key == "panel_l" else 1)
		"post_l", "post_r":
			_post(root)

# Welded wire shares one batch per assembly. The frame and mesh travel
# together on one pallet, with a single box for the full pedestrian barrier.
static func _wire(root: Node3D, width: float, height: float, columns: int) -> void:
	for i in range(1, columns):
		var x := width * (float(i) / columns - 0.5)
		Geo.box(root, Vector3(0.019, height, 0.025), Vector3(x, 0, -0.035), MESH)
	for i in range(1, 8):
		var y := height * (i / 8.0 - 0.5)
		Geo.box(root, Vector3(width, 0.017, 0.017), Vector3(0, y, -0.017), MESH)

static func _leaf(root: Node3D, hinges: PackedVector2Array) -> void:
	_wire(root, 3.28, 1.4, 20)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(3.46, 0.14, 0.14), Vector3(0, side * 0.75, 0), ENAMEL)
		Geo.box(root, Vector3(0.116, 1.36, 0.14), Vector3(side * 1.672, 0, 0), ENAMEL)
		Geo.box(root, Vector3(2.12, 0.077, 0.064), Vector3(side * 0.813, 0, 0.032),
			ENAMEL, false, Vector3(0, 0, side * 40))
	Geo.box(root, Vector3(3.3, 0.16, 0.12), Vector3.ZERO, ENAMEL)
	# Caution paint on the kick rail differentiates it from the welded exit.
	Geo.box(root, Vector3(3.15, 0.118, 0.01), Vector3(0, -0.75, 0.071), INK)
	for i in 15:
		Geo.box(root, Vector3(0.091, 0.091, 0.012), Vector3(0.205 * (i - 7), -0.75, 0.076),
			AMBER, false, Vector3(0, 0, -33))
	for point: Vector2 in hinges:
		Geo.box(root, Vector3(0.391, 0.192, 0.12), Vector3(point.x, point.y, 0.06), Geo.EDGE)
		Geo.drum(root, 0.054, 0.26, Vector3(-1.738, point.y, 0.086), INK)
	# Back the latch against both the receiver post and the center rail.
	Geo.box(root, Vector3(0.43, 0.252, 0.074), Vector3(1.515, 0, 0.083), ENAMEL)
	Geo.box(root, Vector3(1.55, 0.53, 0.045), Vector3(0, 0, 0.087), AMBER)
	Geo.box(root, Vector3(1.49, 0.47, 0.016), Vector3(0, 0, 0.111), INK)
	Geo.label(root, "S C R A P", Vector3(0, 0, 0.125), 0.305, Geo.PAINT)

static func _latch(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, AMBER)
	Geo.box(root, Vector3(0.295, 0.203, 0.021), Vector3(0, 0, 0.059), INK)
	Geo.drum(root, 0.035, 0.312, Vector3(0, 0, 0.103), Geo.EDGE, Vector3(0, 0, 90))
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.054, 0.126, 0.086), Vector3(side * 0.101, 0, 0.103), FRAME)
	Geo.drum(root, 0.024, 0.146, Vector3(0, 0.068, 0.103), Geo.EDGE)
	Geo.drum(root, 0.038, 0.075, Vector3(0, 0.12, 0.103), Geo.RUBBER)

static func _panel(root: Node3D, outer: int) -> void:
	_wire(root, 2.3, 1.34, 14)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(2.48, 0.16, 0.16), Vector3(0, side * 0.67, 0), FRAME)
		# Rail ends bridge the narrow assembly seam to the main post.
		Geo.box(root, Vector3(0.08, 0.108, 0.094), Vector3(-outer * 1.244, side * 0.67, 0), FRAME)
	Geo.box(root, Vector3(0.176, 1.18, 0.14), Vector3(-outer * 1.145, 0, 0), FRAME)
	Geo.box(root, Vector3(2.28, 0.064, 0.065), Vector3(0, 0, 0.031), FRAME)
	# The outer foot stays on this panel, never on a separate mount.
	Geo.box(root, Vector3(0.18, 1.8, 0.139), Vector3(outer * 1.145, 0, 0), FRAME)
	Geo.box(root, Vector3(0.185, 0.104, 0.15), Vector3(outer * 1.145, 0.827, 0), AMBER)

static func _post(root: Node3D) -> void:
	Geo.box(root, Vector3(0.22, 2, 0.214), Vector3(0, -0.02, 0), ENAMEL)
	Geo.box(root, Vector3(0.26, 0.497, 0.24), Vector3(0, -0.7715, 0), FRAME)
	Geo.box(root, Vector3(0.26, 0.33, 0.24), Vector3(0, -0.02, 0), FRAME)
	Geo.box(root, Vector3(0.236, 0.19, 0.226), Vector3(0, 0.865, 0), AMBER)
	Geo.box(root, Vector3(0.26, 0.062, 0.24), Vector3(0, 0.989, 0), FRAME)
