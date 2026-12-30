extends RefCounted

const SLATE := "394553"
const EDGE := "4c5967"
const RECESS := "303a45"
const GLASS := "c2d1d9"
const NICKEL := "929da3"
const SEAL := "242c34"
const HINGE_Y := 0.81
const IVORY := "e7d8bd"
const IVORY_MOULDING := "dfcfb2"
const IVORY_PANEL := "e4d4b8"
const IVORY_STOP := "d1c0a3"
const DARK_STEEL := "33383b"
const BRASS := "a8884a"
const Wall := preload("res://scripts/salvage/garage_art.gd")
const Wood := preload("res://scripts/salvage/home_furniture_art.gd")

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.kind == "door_jamb":
		_jamb(root, spec)
	else:
		if spec.exterior_door:
			_glazed_leaf(root, spec.size, spec.right_hinge)
			if spec.right_hinge:
				# A flexible fin hides the center reveal. It compresses against the
				# meeting edge so each leaf can pass it in either order.
				var size: Vector3 = spec.size
				Geo.box(root, Vector3(0.030, size.y, 0.005), Vector3(-size.x * 0.5 - 0.004, 0, 0), SEAL)
		else:
			_panelled_leaf(root, spec.size)
		var hinge: Vector3 = spec.house_hinge
		var color := NICKEL if spec.exterior_door else DARK_STEEL
		for point: Vector2 in spec.points:
			Geo.rounded_box(root, Vector3(absf(hinge.x - point.x) + 0.028, 0.055, 0.012),
					Vector3((point.x + hinge.x) * 0.5, point.y, spec.size.z * 0.5), color, 0.005)
			Geo.drum(root, 0.012, 0.033, Vector3(hinge.x, point.y, hinge.z), color)
		if not spec.exterior_door:
			# The middle guide locates the leaf between the two removable hinges.
			Geo.rounded_box(root, Vector3(0.048, 0.046, 0.012),
					Vector3(hinge.x + 0.021, 0, spec.size.z * 0.5), DARK_STEEL, 0.004)
			Geo.drum(root, 0.012, 0.033, Vector3(hinge.x, 0, hinge.z), DARK_STEEL)
		if not spec.right_hinge:
			_handle(root, spec.size, spec.exterior_door)

# The stiles and rails form an open frame, with two thinner wooden panels seated
# between stepped beads. The construction is the same on both faces.
static func _panelled_leaf(root: Node3D, size: Vector3) -> void:
	var stile := minf(0.144, size.x * 0.25)
	var clear := size.x - stile * 2.0
	var top := 0.146
	var bottom := 0.191
	var rail := 0.144
	var opening := size.y - top - bottom - rail
	var panel_lower := opening * 0.39
	var panel_upper := opening - panel_lower
	var foot := -size.y * 0.5
	var rail_y := foot + bottom + panel_lower + rail * 0.5
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(stile, size.y, size.z),
				Vector3(side * (size.x - stile) * 0.5, 0, 0), IVORY, 0.005)
	Geo.rounded_box(root, Vector3(clear + 0.006, top, size.z),
			Vector3(0, (size.y - top) * 0.5, 0), IVORY, 0.005)
	Geo.rounded_box(root, Vector3(clear + 0.006, bottom, size.z),
			Vector3(0, foot + bottom * 0.5, 0), IVORY, 0.005)
	Geo.rounded_box(root, Vector3(clear + 0.006, rail, size.z),
			Vector3(0, rail_y, 0), IVORY, 0.005)
	_inset_panel(root, Vector2(clear, panel_lower), foot + bottom + panel_lower * 0.5, size.z)
	_inset_panel(root, Vector2(clear, panel_upper), rail_y + (rail + panel_upper) * 0.5, size.z)

static func _inset_panel(root: Node3D, clear: Vector2, height: float, thickness: float) -> void:
	Geo.rounded_box(root, Vector3(clear.x + 0.006, clear.y + 0.006, thickness - 0.022),
			Vector3(0, height, 0), IVORY_PANEL, 0.004)
	for face: int in [-1, 1]:
		_moulding(root, clear + Vector2.ONE * 0.004, height, face * (thickness * 0.5 - 0.005), 0.024, 0.010, IVORY)
		_moulding(root, clear - Vector2.ONE * 0.034, height, face * (thickness * 0.5 - 0.010), 0.015, 0.008, IVORY_MOULDING)

static func _moulding(root: Node3D, bounds: Vector2, y: float, z: float, width: float, depth: float, color: String) -> void:
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(width, bounds.y, depth),
				Vector3(side * (bounds.x - width) * 0.5, y, z), color, depth * 0.44)
		Geo.rounded_box(root, Vector3(bounds.x - width * 2.0, width, depth),
				Vector3(0, y + side * (bounds.y - width) * 0.5, z), color, depth * 0.44)

# Solid rails and stiles leave three openings. The beads overlap the glass edges.
static func _glazed_leaf(root: Node3D, size: Vector3, narrow: bool) -> void:
	var head := 0.115
	var rail := 0.055
	var pane_height := (size.y - head * 2.0 - rail * 2.0) / 3.0
	var pane_width := minf(0.38, size.x - 0.24)
	var stile := (size.x - pane_width) * 0.5
	for side: int in [-1, 1]:
		var x := side * (size.x - stile) * 0.5
		Geo.rounded_box(root, Vector3(stile + 0.002, size.y, size.z), Vector3(x, 0, 0), SLATE, 0.006)
		Geo.rounded_box(root, Vector3(pane_width, head, size.z), Vector3(0, side * (size.y - head) * 0.5, 0), SLATE, 0.005)
		Geo.rounded_box(root, Vector3(pane_width, rail, size.z), Vector3(0, side * (pane_height + rail) * 0.5, 0), SLATE, 0.005)
		if not narrow:
			for face: int in [-1, 1]:
				var inset := Vector3(x, 0, face * size.z * 0.5)
				Geo.rounded_box(root, Vector3(0.20, size.y - head * 1.65, 0.015), inset, EDGE, 0.006)
				Geo.rounded_box(root, Vector3(0.169, size.y - head * 1.95, 0.008), inset + Vector3.BACK * face * 0.008, RECESS, 0.003)
	for row in range(-1, 2):
		var y := row * (pane_height + rail)
		Geo.box(root, Vector3(pane_width + 0.005, pane_height + 0.005, 0.018), Vector3(0, y, 0), GLASS)
		for face: int in [-1, 1]:
			var z := face * (size.z * 0.5 - 0.005)
			for side: int in [-1, 1]:
				Geo.rounded_box(root, Vector3(0.026, pane_height + 0.024, 0.021),
						Vector3(side * pane_width * 0.5, y, z), EDGE, 0.008)
				Geo.rounded_box(root, Vector3(pane_width - 0.026, 0.026, 0.021),
						Vector3(0, y + side * pane_height * 0.5, z), EDGE, 0.008)

static func _handle(root: Node3D, size: Vector3, exterior: bool) -> void:
	for side: int in [-1, 1]:
		var x := size.x * 0.5 - 0.062
		var face := side * size.z * 0.5
		var y := -0.035
		var plate := 0.24 if exterior else 0.07
		var color := NICKEL if exterior else DARK_STEEL
		Geo.rounded_box(root, Vector3(0.042, plate, 0.015), Vector3(x, y - (0.036 if exterior else 0.0), face),
				RECESS if exterior else DARK_STEEL, 0.007)
		Geo.rounded_box(root, Vector3(0.025, 0.026, 0.048), Vector3(x, y, face + side * 0.026), color, 0.009)
		Geo.rounded_box(root, Vector3(0.126, 0.023, 0.027), Vector3(x - 0.047, y, face + side * 0.048), color, 0.009)
		if exterior:
			var lock := Vector3(x, y - 0.103, face + side * 0.01)
			Geo.drum(root, 0.010, 0.007, lock, "b69b6b", Vector3(90, 0, 0))
			Geo.box(root, Vector3(0.002, 0.009, 0.004), lock + Vector3.BACK * side * 0.004, RECESS)
		else:
			Geo.drum(root, 0.018, 0.005, Vector3(x, y, face + side * 0.012), BRASS, Vector3(90, 0, 0))

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.kind == "door":
		var leaf: Array[AABB] = [AABB(-size * 0.5, size)]
		if not spec.right_hinge:
			leaf.append(AABB(Vector3(size.x * 0.5 - 0.172, -0.07, -size.z * 0.5 - 0.063),
					Vector3(0.135, 0.07, size.z + 0.126)))
		return leaf
	var clear: Vector2 = spec.door_clear
	var side_width := (size.x - clear.x) * 0.5
	return [AABB(-size * 0.5, Vector3(side_width, size.y, size.z)),
			AABB(Vector3(size.x * 0.5 - side_width, -size.y * 0.5, -size.z * 0.5), Vector3(side_width, size.y, size.z)),
			AABB(Vector3(-clear.x * 0.5, clear.y - size.y * 0.5, -size.z * 0.5), Vector3(clear.x, size.y - clear.y, size.z))]

static func _jamb(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var sections := part_sections(spec)
	for section: AABB in sections:
		if spec.exterior_door:
			Geo.rounded_box(root, section.size, section.get_center(), SLATE, 0.006)
		else:
			# Beside and over an inner door it is the wall going on, so only the door stands out.
			Wood._wood(root, section.size, section.get_center(), 0.006, true)
	if not spec.exterior_door:
		var hole := AABB(Vector3(-spec.door_clear.x * 0.5, -size.y * 0.5, -1), Vector3(spec.door_clear.x, spec.door_clear.y, 2))
		for side: int in [1, -1]:
			Wall._boards(root, size, hole, size.z * 0.5 * side, side)
	var clear: Vector2 = spec.door_clear
	var face := size.z * 0.5
	var trim := 0.046
	var top := clear.y - size.y * 0.5
	var tall := clear.y
	var color := EDGE if spec.exterior_door else IVORY
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			Geo.rounded_box(root, Vector3(trim, tall + trim, 0.015),
					Vector3(side * (clear.x + trim) * 0.5, (tall + trim - size.y) * 0.5, end * face), color, 0.004)
		if side > 0 and not spec.exterior_door:
			continue
		var x := side * (clear.x * 0.5 + 0.027)
		var y: float = spec.leaf_base + spec.leaf_height * 0.5
		var hinges := [-HINGE_Y, 0.0, HINGE_Y]
		var metal := NICKEL if spec.exterior_door else DARK_STEEL
		for hinge_y: float in hinges:
			Geo.rounded_box(root, Vector3(0.042, 0.082, 0.016), Vector3(x, y + hinge_y, face + 0.007), metal, 0.004)
			for z: float in [-0.025, 0.025]:
				Geo.drum(root, 0.012, 0.017,
						Vector3(side * (clear.x - 0.012) * 0.5, y + hinge_y + z, face + 0.013), metal)
	for end: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(clear.x, trim, 0.015),
				Vector3(0, top + trim * 0.5, end * face), color, 0.004)
	# The stops sit behind the closed leaf. Its hinge points away from
	# them as it opens, leaving the full doorway clear for passage.
	var stop := 0.026
	var seat := face - (0.056 if spec.exterior_door else 0.044) - 0.006
	var stop_color := color if spec.exterior_door else IVORY_STOP
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(stop + 0.008, tall, 0.012),
				Vector3(side * (clear.x - stop + 0.008) * 0.5, (tall - size.y) * 0.5, seat), stop_color, 0.003)
	Geo.rounded_box(root, Vector3(clear.x - stop * 2.0, stop + 0.008, 0.012),
			Vector3(0, top - (stop - 0.008) * 0.5, seat), stop_color, 0.003)
