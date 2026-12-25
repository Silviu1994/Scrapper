extends RefCounted

const WEB := "1c303c"
const FLANGE := "547182"
const BAND := "edab41"
const PLASMA := "40edff"

# Roll the same I section along local X for a rail or Y for a column.
# The exposed flange always faces +Z, even on the recessed entrance beam.
static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var vertical: bool = spec.kind == "beam"
	var length := size.y if vertical else size.x
	var width := size.x if vertical else size.y
	var axis := Vector3.UP if vertical else Vector3.RIGHT
	var turn := Vector3(0, 0, 90 if vertical else 0)
	var cap := 0.075
	var lip := 0.025
	var span := length - 2.0 * cap
	var depth := size.z - 2.0 * lip
	Geo.box(root, Vector3(span, 0.045, depth), Vector3.ZERO, WEB, false, turn)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(span, width, lip),
				Vector3.BACK * side * (size.z - lip) * 0.5, FLANGE, false, turn)
		Geo.box(root, Vector3(cap, width, size.z),
				axis * side * (length - cap) * 0.5, WEB, false, turn)
		# Stiffeners inside the channel and a painted band on each end plate.
		Geo.box(root, Vector3(0.035, width, depth), axis * side * span * 0.27, FLANGE, false, turn)
		Geo.box(root, Vector3(0.036, width + 0.002, size.z + 0.002),
				axis * side * (length - cap) * 0.5, BAND, false, turn)
	# The dark seam remains visible when the plasma guide disappears.
	for point: Vector2 in spec.points:
		Geo.box(root, Vector3(0.034, width + 0.004, size.z + 0.004),
				Vector3(point.x, point.y, 0), WEB, false, turn)

static func cut_mark(parent: Node3D, point: Vector3, vertical: bool) -> Node3D:
	var mark := Geo.group(parent, point, "PlasmaCut")
	if vertical:
		mark.rotation.z = PI * 0.5
	# One luminous stripe across the flange, bracketed by inward chevrons.
	Geo.box(mark, Vector3(0.038, 0.24, 0.006), Vector3(0, 0, 0.006),
			PLASMA, false, Vector3.ZERO, true)
	for side: int in [-1, 1]:
		for half: int in [-1, 1]:
			Geo.box(mark, Vector3(0.021, 0.086, 0.006), Vector3(side * 0.063, half * 0.033, 0.006),
					PLASMA, false, Vector3(0, 0, -side * half * 32), true)
	Geo.batch_static(mark)
	return mark
