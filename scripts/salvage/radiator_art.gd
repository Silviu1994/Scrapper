extends RefCounted

# A Sol panel radiator: enamelled steel with upright channels, a slotted top and a valve.
# Local +Z is the front. A lug stands out at each end, just behind the front face, so that
# its bolt shows from either side.
const ENAMEL := "d9d5c8"
const SHADE := "b4b0a4"
const SET_BACK := 0.022 # From the front face to the face of a lug.
const LUG := 0.012 # Thickness of a lug.
const BODY := Vector2(0.64, 0.5) # Width and height between the lugs.
const DEEP := 0.06

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	var half := size * 0.5
	var sections: Array[AABB] = [AABB(Vector3(-BODY.x * 0.5, -half.y, half.z - DEEP), Vector3(BODY.x, size.y, DEEP))]
	for point: Vector2 in spec.points:
		sections.append(AABB(Vector3(point.x - 0.03, point.y - 0.045, half.z - SET_BACK - LUG),
				Vector3(0.06, 0.09, LUG)))
	return sections

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var half := size * 0.5
	var middle := half.z - DEEP * 0.5
	Geo.box(root, Vector3(BODY.x, size.y - 0.02, DEEP - 0.016), Vector3(0, -0.01, middle - 0.004), SHADE)
	# Upright channels, proud of the panel.
	for i in 9:
		Geo.box(root, Vector3(0.048, size.y - 0.08, 0.014), Vector3((i - 4) * 0.068, -0.01, half.z - 0.007),
				ENAMEL)
	for y: float in [-half.y + 0.02, half.y - 0.045]:
		Geo.box(root, Vector3(BODY.x, 0.03, DEEP), Vector3(0, y, middle), Geo.rust(ENAMEL))
	# The grille on top.
	Geo.box(root, Vector3(BODY.x, 0.016, DEEP), Vector3(0, half.y - 0.008, middle), Geo.rust(ENAMEL))
	for i in 13:
		Geo.box(root, Vector3(0.028, 0.004, DEEP - 0.022), Vector3((i - 6) * 0.047, half.y - 0.001, middle), Geo.DARK)
	for point: Vector2 in spec.points:
		Geo.box(root, Vector3(0.06, 0.09, LUG), Vector3(point.x, point.y, half.z - SET_BACK - LUG * 0.5), Geo.rust(Geo.STEEL, true))
		# The wall bracket that carries the lug.
		var reach := size.z - SET_BACK - LUG
		Geo.box(root, Vector3(0.03, 0.05, reach), Vector3(point.x - signf(point.x) * 0.015, point.y,
				-half.z + reach * 0.5), Geo.rust(Geo.STEEL, true))
	# A valve at the lower right end.
	var low := Vector3(BODY.x * 0.5 + 0.018, -half.y + 0.05, middle)
	Geo.drum(root, 0.014, 0.04, low, Geo.rust(Geo.EDGE, true), Vector3(0, 0, 90), 10)
	Geo.drum(root, 0.024, 0.04, low + Vector3(0.02, 0.028, 0), Geo.ORANGE, Vector3.ZERO, 10)
