extends RefCounted

const SHACK := preload("res://scripts/salvage/shack_art.gd")
const INK := "263c47"
const SUN := "edab41"
const OXIDE := "ae482c"
const IVORY := "e7daba"
const OFFICE := "286961"

static func build(root: Node3D, spec: Dictionary) -> void:
	var art_size: Vector3 = spec.get("art_size", spec.size)
	if spec.has("art_size"):
		root = Geo.group(root, Vector3.ZERO, "Insert")
		root.scale = spec.size / art_size
	match spec.get("fitting", spec.kind):
		"window":
			_window(root, art_size)
		"guard":
			_guard(root, art_size, spec.bay)
		"fan":
			# The same shallow extractor fits the Metal Shack's duct.
			SHACK.build(root, {"key": "fan", "size": art_size})
		"wall":
			if spec.get("partition", false):
				_partition(root, spec)
			elif spec.has("sheet"):
				_sheet(root, spec)
			else:
				_wall(root, spec)
		"door":
			_personnel_door(root, spec)
		"shelf":
			_shelf(root, spec)
		"roof":
			if spec.has("frame_slot"):
				_plate(root, spec)
			else:
				_roof(root, spec)
		"beam":
			_post(root, spec.size)
	if spec.has("art_size"):
		Geo.batch_static(root)

# Folded shelf tray. A recessed label strip leaves both bolt seats visible
# from inside, even with shelves above and below.
static func _shelf(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	Geo.box(root, Vector3(size.x, 0.048, size.z), Vector3(0, size.y * 0.5 - 0.024, 0), Geo.EDGE)
	Geo.box(root, Vector3(size.x, 0.18, 0.04), Vector3(0, 0, face - 0.02), INK)
	Geo.box(root, Vector3(0.35, 0.088, 0.012), Vector3(0, 0, face), IVORY)
	Geo.box(root, Vector3(0.22, 0.028, 0.012), Vector3(-0.02, 0, face + 0.006), OXIDE)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.047, 0.14, size.z), Vector3(side * 0.464, 0, 0), Geo.STEEL)
		Geo.box(root, Vector3(0.074, 0.15, 0.012), Vector3(side * 0.438, 0, face), SUN)
	for point: Vector2 in spec.points:
		Geo.box(root, Vector3(0.1, 0.2, size.z - 0.04), Vector3(point.x, -0.02, -0.02), Geo.STEEL)

# The sockets slide off the two short brackets that stay on the panel.
# Keep the bracket arms inboard of the columns at both ends of a bay.
static func _shelf_brackets(root: Node3D, row: int, face: float) -> void:
	var y: float = BuildingModules.SHELF_HEIGHTS[row - 1] - BuildingModules.HEIGHT * 0.5
	var arm := BuildingModules.POST + 0.01
	for side: int in [-1, 1]:
		var x := side * 0.28
		Geo.box(root, Vector3(0.15, 0.22, 0.04), Vector3(x, y, -face - 0.02), INK)
		Geo.box(root, Vector3(0.083, 0.092, arm), Vector3(x, y, -face - arm * 0.5), Geo.STEEL)
		Geo.box(root, Vector3(0.093, 0.102, 0.025), Vector3(x, y, -face - arm + 0.013), SUN)

# The two exposed hinge straps attach to a jamb supplied with the door.
# The recessed window, handle and kick plate stay with it on removal.
static func _personnel_door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var hand := -1.0 if spec.get("right_hinge", false) else 1.0
	var half := size.x * 0.5
	var jamb := hand * (0.05 - half)
	var width := size.x - 0.14
	Geo.box(root, size, Vector3.ZERO, INK)
	Geo.box(root, Vector3(width, 2.86, size.z + 0.014), Vector3(hand * 0.015, 0, 0), "c9ac89")
	Geo.box(root, Vector3(0.095, size.y, size.z + 0.036), Vector3(jamb, 0, 0), Geo.STEEL)
	for hinge: Vector2 in spec.points:
		Geo.box(root, Vector3(0.41, 0.28, 0.025), Vector3(hinge.x + hand * 0.03, hinge.y, face), Geo.STEEL)
		Geo.drum(root, 0.04, 0.32, Vector3(jamb, hinge.y, face + 0.024), INK)
	var window := Vector3(hand * 0.045, 0.36, 0)
	Geo.box(root, Vector3(size.x - 0.41, 0.57, size.z + 0.044), window, IVORY)
	Geo.box(root, Vector3(size.x - 0.49, 0.49, size.z + 0.052), window, "183740")
	Geo.box(root, Vector3(size.x - 0.46, 0.038, size.z + 0.062), window + Vector3.UP * 0.04, INK)
	if size.x > 1.0:
		Geo.box(root, Vector3(0.04, 0.5, size.z + 0.064), window, INK)
	Geo.box(root, Vector3(width, 0.29, size.z + 0.024), Vector3(hand * 0.015, -1.285, 0), INK)
	var stripes := floori(width / 0.16)
	for i in stripes:
		var x := 0.02 + (i - (stripes - 1) * 0.5) * 0.16
		Geo.box(root, Vector3(0.085, 0.21, size.z + 0.032), Vector3(hand * x, -1.285, 0),
			SUN, false, Vector3(0, 0, -28 * hand))
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.105, 0.21, 0.07), Vector3(hand * (half - 0.18), -0.36, side * (face + 0.036)), INK)
		Geo.box(root, Vector3(0.22, 0.045, 0.038), Vector3(hand * (half - 0.25), -0.32, side * (face + 0.082)), IVORY)

# Three independent plates form one square. The darker perimeter seams
# and yellow ticks mark the 3 m boundaries from either side of the roof.
static func _plate(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var lane: int = spec.index % BuildingModules.SHEETS
	Geo.box(root, size, Vector3.ZERO, spec.paint)
	for i in 3:
		# End the center rib short of the bolt washers on the top flange.
		var run := size.y - (0.25 if i == 1 else 0.16)
		Geo.box(root, Vector3(0.052, run, 0.038), Vector3((i - 1) * 0.28, 0, face), Geo.STEEL)
	for side: int in [-1, 1]:
		var boundary := (side == -1 and lane == 0) or (side == 1 and lane == 2)
		var seam := 0.063 if boundary else 0.025
		Geo.box(root, Vector3(seam, size.y, size.z + 0.02), Vector3(side * (size.x - seam) * 0.5, 0, 0), INK)
		if boundary:
			Geo.box(root, Vector3(seam, 0.38, size.z + 0.026), Vector3(side * (size.x - seam) * 0.5, 0, 0), SUN)
		Geo.box(root, Vector3(size.x, 0.12, 0.016), Vector3(0, side * (size.y - 0.12) * 0.5, face), INK)

# A pressed steel divider with bay stencils on the two service faces.
static func _partition(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	Geo.box(root, size, Vector3.ZERO, "944428")
	var ribs := roundi((size.x - 0.28) / 0.225)
	for i in ribs:
		var x := (i - (ribs - 1) * 0.5) * 0.225
		Geo.box(root, Vector3(0.055, size.y - 0.24, size.z + 0.028), Vector3(x, 0, 0), OXIDE)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.12, size.z + 0.07), Vector3(0, side * (size.y - 0.12) / 2, 0), INK)
		Geo.box(root, Vector3(0.39, size.y - 0.24, size.z + 0.04), Vector3(side * (size.x * 0.5 - 0.24), 0, 0), OXIDE)
		var caption: String = spec.bay + ("  A" if side < 0 else "  B")
		Geo.label(root, caption, Vector3(0, 0.29, side * (face + 0.033)), 0.59, INK, 180 if side < 0 else 0)
	Geo.box(root, Vector3(size.x, 0.73, size.z + 0.052), Vector3(0, 0.29, 0), IVORY)
	Geo.box(root, Vector3(size.x, 0.115, size.z + 0.052), Vector3(0, -0.22, 0), IVORY)
	Geo.box(root, Vector3(size.x, 0.2, size.z + 0.055), Vector3(0, -0.92, 0), INK)
	var stripes := floori(size.x / 0.19)
	for i in stripes:
		Geo.box(root, Vector3(0.093, 0.17, size.z + 0.068), Vector3((i - (stripes - 1) * 0.5) * 0.19, -0.92, 0),
			SUN, false, Vector3(0, 0, -27))

# Each sheet carries its own folded edges, inner liner and section of livery.
# Stop the bands at the vertical seams so the middle sheet reads as a door-sized load.
static func _sheet(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var span := size.x - 0.06
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.03, size.y, size.z + 0.044),
				Vector3(side * (size.x - 0.03) * 0.5, 0, 0), INK)
		Geo.box(root, Vector3(span, 0.19, size.z + 0.044),
				Vector3(0, side * (size.y - 0.19) * 0.5, 0), INK)
	Geo.box(root, Vector3(span, 0.28, size.z + 0.04), Vector3(0, -0.78, 0), IVORY)
	Geo.box(root, Vector3(span, 0.095, size.z + 0.04), Vector3(0, -0.99, 0), OXIDE)
	if spec.has("opening"):
		_cutout(root, size, spec.opening, spec.opening_y, spec.paint)
		return
	Geo.box(root, size, Vector3.ZERO, spec.paint)
	var ribs := maxi(1, roundi(span / 0.23))
	for i in ribs:
		var x := ((i + 0.5) / ribs - 0.5) * span
		Geo.box(root, Vector3(0.048, size.y - 0.38, size.z + 0.032), Vector3(x, 0, 0), spec.paint)
	var run := span - 0.08
	var slope := -1.0 if spec.sheet == 1 else 1.0
	Geo.box(root, Vector3(Vector2(run, 1.72).length(), 0.072, 0.036), Vector3(0, 0.4, -face - 0.012),
			INK, false, Vector3(0, 0, slope * rad_to_deg(atan2(1.72, run))))
	if spec.has("frame_slot"):
		for row: int in spec.get("shelf_rows", []):
			_shelf_brackets(root, row, face)
		return
	var first_solid := 0
	if spec.has("footprint") and spec.footprint.entry.x + spec.footprint.size.x * 0.5 < 3.0 * size.x:
		first_solid = 1
	var marking_scale := roundf(size.x * BuildingModules.SHEETS) / BuildingModules.WIDE_CELL
	if spec.edge == "front" and spec.index == first_solid:
		_sheet_badge(root, spec, span, face, marking_scale)
	elif spec.edge == "rear" and spec.index == 0 and spec.sheet == 1:
		Geo.box(root, Vector3(span - 0.1, 0.59, 0.024), Vector3(0, 0.4, -face - 0.036), INK)
		Geo.label(root, "BAY  /  " + spec.bay, Vector3(0, 0.4, -face - 0.052), 0.27 * marking_scale, IVORY, 180)

# The wheel, BAY stencil and number are separate pressed plaques.
static func _sheet_badge(root: Node3D, spec: Dictionary, span: float, face: float, marking_scale: float) -> void:
	var center := Vector3(0, 0.3, face + 0.024)
	Geo.box(root, Vector3(span - 0.06, 1.08 * marking_scale, 0.032), center, IVORY)
	Geo.box(root, Vector3(span - 0.14, marking_scale, 0.016), center + Vector3.BACK * 0.02, OXIDE)
	if spec.sheet == 0:
		if not is_equal_approx(marking_scale, 1.0):
			root = Geo.group(root, center, "Wheel")
			root.scale = Vector3(marking_scale, marking_scale, 1)
			center = Vector3.ZERO
		var axis := Vector3(90, 0, 0)
		var hub := center + Vector3.BACK * 0.033
		Geo.drum(root, 0.4, 0.016, hub, INK, axis, 24)
		Geo.drum(root, 0.25, 0.012, hub + Vector3.BACK * 0.011, IVORY, axis, 24)
		Geo.drum(root, 0.095, 0.012, hub + Vector3.BACK * 0.02, INK, axis, 12)
		for side: int in [-1, 1]:
			for i in 2:
				Geo.box(root, Vector3(0.22, 0.048, 0.008),
						center + Vector3(side * 0.53, 0.055 - i * 0.11, 0.03), IVORY)
	else:
		var number: bool = spec.sheet == 2
		Geo.label(root, spec.bay if number else "BAY", center + Vector3.BACK * 0.032,
				(0.82 if number else 0.61) * marking_scale, IVORY)

# The liner and diagonal brace belong to the same load as the outer skin.
# Only the exposed face carries the four oversized screw heads.
static func _wall(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var half := size.y * 0.5
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.13, size.z + 0.056), Vector3(0, side * (half - 0.065), 0), INK)
		Geo.box(root, Vector3(0.096, size.y - 0.26, 0.054),
				Vector3(side * (size.x * 0.5 - 0.06), 0, -face), INK)
	# A faded racing stripe wraps around the bay, continuing inside below the braces.
	Geo.box(root, Vector3(size.x, 0.28, size.z + 0.05), Vector3(0, -0.78, 0), IVORY)
	var repair: bool = spec.get("style", "") == "repair"
	Geo.box(root, Vector3(size.x, 0.095, size.z + 0.05), Vector3(0, -0.99, 0), OFFICE if repair else OXIDE)
	if repair and spec.edge == "right" and spec.index == 1:
		_office_arrows(root, face)
	if spec.has("opening"):
		_cutout(root, size, spec.opening, spec.opening_y, spec.paint)
		return
	Geo.box(root, size, Vector3.ZERO, spec.paint)
	var ribs := maxi(1, roundi(size.x / 0.23))
	for i in ribs:
		var x := ((i + 0.5) / ribs - 0.5) * size.x
		Geo.box(root, Vector3(0.048, size.y, 0.034), Vector3(x, 0, face), spec.paint)
	var rise := size.y - 1.36
	var run := size.x - 0.22
	var slope := -1.0 if spec.index % 2 == 1 else 1.0
	Geo.box(root, Vector3(Vector2(run, rise).length(), 0.085, 0.048), Vector3(0, 0.49, -face),
			INK, false, Vector3(0, 0, slope * rad_to_deg(atan2(rise, run))))
	for y: float in [-0.38, 1.32]:
		Geo.box(root, Vector3(run, 0.086, 0.058), Vector3(0, y, -face), INK)
	if repair:
		# Stencils travel with their wall. A window takes the whole sign's place.
		if spec.edge == "left" and spec.index == 1:
			_repair_mark(root, face, spec.bay, 1)
		elif spec.edge == "rear" and spec.index == 0:
			_repair_mark(root, face, spec.bay, -1)
		elif spec.edge == "rear" and spec.index == 1:
			_job_board(root, face)
		return
	# The entry takes the first front bay of a two-cell garage.
	var first_solid := 0
	if spec.has("footprint") and spec.footprint.entry.x + spec.footprint.size.x * 0.5 < size.x:
		first_solid = 1
	if spec.edge == "front" and spec.index == first_solid:
		_badge(root, face, "BAY  " + spec.bay)
	elif spec.edge == "right" and spec.index == 0:
		_badge(root, face, "AUTO")
	elif spec.edge == "rear" and spec.index == 0:
		# Visible from the service entrance. This stencil leaves with the wall.
		Geo.box(root, Vector3(1.76, 0.69, 0.032), Vector3(0, 0.42, -face - 0.034), INK)
		Geo.label(root, "BAY  /  " + spec.bay, Vector3(0, 0.42, -face - 0.053), 0.34, IVORY, 180)

# This strip fits below the window sill on the return wall. Local +X on
# this face points into the recessed office, even when the site rotates.
static func _office_arrows(root: Node3D, face: float) -> void:
	Geo.box(root, Vector3(1.82, 0.32, 0.014), Vector3(0, -0.78, face + 0.03), OFFICE)
	Geo.label(root, "OFFICE", Vector3(-0.3, -0.78, face + 0.043), 0.24, IVORY)
	for i in 3:
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.135, 0.055, 0.01), Vector3(0.26 + 0.21 * i, -0.78 + side * 0.043, face + 0.04),
					IVORY, false, Vector3(0, 0, -side * 42))

# A painted combination wrench and bay number, facing either the yard
# or the inside of the bay. Keep the four screw heads outside the badge.
static func _repair_mark(root: Node3D, face: float, bay: String, side: int) -> void:
	var origin := Vector3(0, 0.43, (face + 0.034) * side)
	Geo.box(root, Vector3(2.28, 1.14, 0.026), origin, IVORY)
	Geo.box(root, Vector3(2.21, 1.07, 0.016), origin + Vector3(0, 0, 0.014 * side), INK)
	Geo.label(root, bay, origin + Vector3(0.48 * side, 0, 0.03 * side), 0.86, IVORY, 0 if side > 0 else 180)
	var shaft := Vector3(0, 0, 42 * side)
	var wrench := Transform3D(Basis.from_euler(shaft * (PI / 180)), origin + Vector3(-0.54 * side, 0, 0.026 * side))
	var axis := Vector3(90, 0, 0)
	var ring := wrench * Vector3(-0.34 * side, 0, 0)
	Geo.drum(root, 0.155, 0.012, ring, SUN, axis)
	Geo.drum(root, 0.078, 0.016, ring, INK, axis, 6)
	Geo.box(root, Vector3(0.55, 0.114, 0.009), wrench.origin, SUN, false, shaft)
	Geo.box(root, Vector3(0.12, 0.32, 0.012), wrench * Vector3(0.26 * side, 0, 0), SUN, false, shaft)
	for jaw: int in [-1, 1]:
		var tip := wrench * Vector3(0.39 * side, 0.118 * jaw, 0)
		Geo.box(root, Vector3(0.21, 0.084, 0.01), tip, SUN, false, shaft)

static func _job_board(root: Node3D, face: float) -> void:
	var back := -face - 0.038
	Geo.box(root, Vector3(2.12, 1.24, 0.032), Vector3(0, 0.4, back), INK)
	Geo.box(root, Vector3(2.02, 0.32, 0.012), Vector3(0, 0.81, back - 0.02), OFFICE)
	Geo.label(root, "WORK  ORDERS", Vector3(0, 0.81, back - 0.03), 0.216, IVORY, 180)
	for i in 5:
		Geo.box(root, Vector3(1.94, 0.012, 0.008), Vector3(0, 0.565 - i * 0.167, back - 0.017), IVORY)
	for i in 3:
		var x := 0.68 * (i - 1)
		Geo.box(root, Vector3(0.012, 0.67, 0.008), Vector3(x + 0.18, 0.23, back - 0.018), IVORY)
		for j in 3 - i:
			Geo.box(root, Vector3(0.33 - j * 0.06, 0.08, 0.008), Vector3(x - 0.09, 0.48 - j * 0.167, back - 0.019), SUN)

# The four sections follow ScrapComponent's collision boxes. Stop the
# corrugations at the folded lip and leave the inner face clear as well.
static func _cutout(root: Node3D, size: Vector3, opening: Vector2, y: float, paint: String) -> void:
	var width := (size.x - opening.x) * 0.5
	var ribs := maxi(1, roundi(size.x / 0.23))
	for side: int in [-1, 1]:
		var height := (size.y - opening.y) * 0.5 - side * y
		var center := side * (size.y - height) * 0.5
		Geo.box(root, Vector3(size.x, height, size.z), Vector3(0, center, 0), paint)
		Geo.box(root, Vector3(width, opening.y, size.z), Vector3(side * (size.x - width) * 0.5, y, 0), paint)
		for i in ribs:
			var x := ((i + 0.5) / ribs - 0.5) * size.x
			if absf(x) < opening.x * 0.5 + 0.12:
				Geo.box(root, Vector3(0.048, height, 0.034), Vector3(x, center, size.z * 0.5), paint)
			elif side > 0:
				Geo.box(root, Vector3(0.048, size.y, 0.034), Vector3(x, 0, size.z * 0.5), paint)
	_frame(root, opening, 0.115, size.z + 0.1, Vector3(0, y, 0.015), INK)

static func _frame(root: Node3D, clear: Vector2, width: float, depth: float, center: Vector3, paint: String) -> void:
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(clear.x + 2 * width, width, depth),
				center + Vector3.UP * side * (clear.y + width) * 0.5, paint)
		Geo.box(root, Vector3(width, clear.y, depth),
				center + Vector3.RIGHT * side * (clear.x + width) * 0.5, paint)

static func _window(root: Node3D, size: Vector3) -> void:
	var clear := Vector2(size.x, size.y) - Vector2.ONE * 0.32
	_frame(root, clear, 0.16, size.z, Vector3.ZERO, IVORY)
	_frame(root, clear - Vector2.ONE * 0.06, 0.03, 0.11, Vector3.ZERO, "31615f")
	Geo.box(root, Vector3(clear.x, clear.y, 0.026), Vector3.ZERO, "133547")
	Geo.box(root, Vector3(0.05, clear.y, 0.12), Vector3.ZERO, IVORY)
	Geo.box(root, Vector3(clear.x, 0.06, 0.13), Vector3(0, 0.18, 0), IVORY)
	# A taped pane travels with the glazing and its muntins.
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.04, 0.55, 0.005), Vector3(0.26, -0.14, 0.016 + side * 0.002),
				"cfb472", false, Vector3(0, 0, side * 35))

static func _guard(root: Node3D, size: Vector3, bay: String) -> void:
	var clear := Vector2(size.x, size.y) - Vector2.ONE * 0.32
	_frame(root, clear, 0.16, size.z, Vector3.ZERO, OXIDE)
	# A raised wire grille reveals the rotor while shielding both hub bolts.
	for i in 11:
		Geo.box(root, Vector3(0.026, clear.y, 0.034), Vector3((i - 5) * clear.x / 12, 0, -0.014), INK)
	for i in 9:
		Geo.box(root, Vector3(clear.x, 0.028, 0.032), Vector3(0, (i - 4) * clear.y / 10, 0.018), Geo.EDGE)
	var face := size.z * 0.5
	Geo.box(root, Vector3(0.8, 0.115, 0.012), Vector3(0, 0.54, face), INK)
	Geo.label(root, "EXHAUST  /  " + bay, Vector3(0, 0.54, face + 0.008), 0.085, IVORY)

static func _badge(root: Node3D, face: float, title: String) -> void:
	# Wheel and speed stripes are painted onto a single pressed sign.
	Geo.box(root, Vector3(2.42, 1.09, 0.038), Vector3(0, 0.25, face + 0.021), IVORY)
	Geo.box(root, Vector3(2.35, 1.02, 0.018), Vector3(0, 0.25, face + 0.043), OXIDE)
	var axis := Vector3(90, 0, 0)
	var hub := Vector3(-0.664, 0.25, face + 0.056)
	Geo.drum(root, 0.395, 0.016, hub, INK, axis, 24)
	Geo.drum(root, 0.247, 0.012, hub + Vector3.BACK * 0.012, IVORY, axis, 24)
	Geo.drum(root, 0.094, 0.012, hub + Vector3.BACK * 0.021, INK, axis, 12)
	for i in 2:
		Geo.box(root, Vector3(1.14 - i * 0.17, 0.035, 0.009), Vector3(0.4 - i * 0.085, 0.025 - i * 0.074, face + 0.055), IVORY)
	Geo.label(root, title, Vector3(0.4, 0.37, face + 0.058), 0.375, IVORY)

static func _roof(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var front := size.z * 0.5
	var top := size.y * 0.5
	Geo.box(root, size, Vector3.ZERO, INK)
	# Folded seams on top and longitudinal runners under each strip.
	var seams := maxi(1, roundi(size.x / 0.375))
	for i in seams:
		var x := ((i + 0.5) / seams - 0.5) * size.x
		Geo.box(root, Vector3(0.053, 0.046, size.z), Vector3(x, top, 0), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.104, 0.105, size.z), Vector3(side * (size.x * 0.5 - 0.09), -top, 0), Geo.STEEL)
	var crossbars := maxi(1, roundi(size.z / 1.5))
	for i in crossbars:
		var z := ((i + 0.5) / crossbars - 0.5) * size.z
		Geo.box(root, Vector3(size.x - 0.24, 0.074, 0.094), Vector3(0, -top, z), Geo.STEEL)
	var repair: bool = spec.get("style", "") == "repair"
	var office: bool = repair and spec.key == "roof_1"
	var stripe := OFFICE if office else SUN
	Geo.box(root, Vector3(size.x, size.y, 0.038), Vector3(0, 0, front), stripe if repair else OXIDE)
	Geo.box(root, Vector3(size.x, 0.042, 0.068), Vector3(0, top, front), IVORY)
	if spec.entrance:
		if repair:
			# Raised nameplate fits between the two exposed roof bolts.
			var caption: String = "OFFICE" if office else spec.sign + "  /  " + spec.bay
			Geo.box(root, Vector3(2.04, 0.42, 0.036), Vector3(0, 0.02, front + 0.04), INK)
			Geo.label(root, caption, Vector3(0, 0.02, front + 0.064), 0.29, IVORY)
		else:
			Geo.label(root, spec.sign, Vector3(0, 0, front + 0.024), 0.283, IVORY)
		Geo.box(root, Vector3(size.x - 0.24, 0.112, 0.101), Vector3(0, -top - 0.048, front - 0.038), INK)
		var stripes := floori((size.x - 0.24) / 0.204)
		for i in stripes:
			var x := (i - (stripes - 1) * 0.5) * 0.204
			Geo.box(root, Vector3(0.103, 0.084, 0.018), Vector3(x, -top - 0.048, front + 0.02),
					IVORY if office else SUN, false, Vector3(0, 0, -26))

static func _post(root: Node3D, size: Vector3) -> void:
	Geo.box(root, Vector3(0.094, size.y, size.z), Vector3.ZERO, INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, size.y, 0.045), Vector3(0, 0, side * (size.z - 0.045) * 0.5), INK)
		Geo.box(root, Vector3(size.x, 0.165, size.z + 0.022), Vector3(0, side * (size.y - 0.165) * 0.5, 0), INK)
	# The low safety bands leave both fastener seats fully exposed.
	for i in 4:
		Geo.box(root, Vector3(size.x, 0.071, size.z + 0.026), Vector3(0, 0.266 - size.y * 0.5 + i * 0.142, 0), SUN)
