extends RefCounted

# A double gate of a company yard. Local +Z faces into the yard. Open for the workshop to drive through,
# the leaves are swung out, and a short piece of fence closes each side to the body; the leaf on the side
# with the worktable and ladder is folded back along the outside of the fence. Shut, the two leaves meet
# in the middle. Each leaf turns on its own hinge. It is art only; the yard holds the collision.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Steel := preload("res://scripts/sites/steel_fence.gd")
const HEIGHT := 2.2

static func build(parent: Node3D, width: float, shut := false) -> void:
	var gate := Geo.group(parent, Vector3.ZERO, "Gate")
	for side: int in [-1, 1]:
		var x := side * (width * 0.5 - 0.17)
		Geo.box(gate, Vector3(0.34, HEIGHT + 0.5, 0.34), Vector3(x, (HEIGHT + 0.5) * 0.5, 0), Finish.IRON)
		Geo.box(gate, Vector3(0.38, 0.25, 0.38), Vector3(x, 0.5, 0), Sol.ORANGE)
		Geo.box(gate, Vector3(0.2, 0.16, 0.2), Vector3(x, HEIGHT + 0.58, 0), "ffb458", false, Vector3.ZERO, true)
		var leaf := Geo.group(gate, Vector3(x, 0, 0), "LeafLeft" if side < 0 else "LeafRight")
		# A leaf's own +X runs from its hinge. Shut, it runs to the middle; open, out of the yard.
		if shut:
			leaf.rotation.y = 0.0 if side < 0 else PI
		else:
			Steel.stretch(gate, Vector3(side * (MapPlan.BODY + 0.05), 0, 0), Vector3(x, 0, 0), false)
			if side > 0:
				leaf.position.z = -0.14 # Clear of the fence it lies against.
			else:
				leaf.rotation.y = PI / 2
		# The badge is on the face turned away from the workshop, or into the yard from a shut gate.
		_leaf(leaf, width * 0.5 - 0.37, -side if shut else side)
	Geo.batch_static(gate)

# One leaf from its hinge along local +X of its own, with the badge on its +Z or -Z face.
static func _leaf(leaf: Node3D, length: float, face: int) -> void:
	var middle := length * 0.5 + 0.17
	for y: float in [0.16, 0.95, HEIGHT]:
		Geo.box(leaf, Vector3(length, 0.11, 0.09), Vector3(middle, y, 0), Finish.STEEL)
	# A solid cream skirt under open bars.
	Geo.box(leaf, Vector3(length - 0.1, 0.74, 0.05), Vector3(middle, 0.56, 0), Finish.CREAM)
	Geo.box(leaf, Vector3(length - 0.1, 0.14, 0.065), Vector3(middle, 0.7, 0), Sol.ORANGE)
	var bars := int(length / 0.28)
	for i in bars + 1:
		Geo.box(leaf, Vector3(0.05, HEIGHT - 0.95, 0.05),
				Vector3(middle + (float(i) / bars - 0.5) * (length - 0.08), (HEIGHT + 0.95) * 0.5, 0), Finish.STEEL)
	var badge := Geo.group(leaf, Vector3(middle, 1.45, face * 0.06), "Badge")
	badge.rotation.y = 0.0 if face > 0 else PI
	Geo.box(badge, Vector3(0.86, 0.74, 0.04), Vector3.ZERO, Finish.CREAM)
	Sol.badge(badge, Vector3(0, 0, 0.026), 0.62)
	Geo.batch_static(leaf)
