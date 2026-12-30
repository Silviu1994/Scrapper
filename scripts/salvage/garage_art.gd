extends RefCounted

const INK := "263c47"
const SUN := "edab41"
const OXIDE := "ae482c"
const IVORY := "e7daba"
const LINING_TRIM := "6b4830"
const FRONT_DOOR := "a8553f" # Painted by whoever lived here.
const INNER_DOOR := "d9c49a"
const EAVE := 0.34 # How far the roof reaches past the frame line.
const DOOR_GAP := 0.06 # Under an outer door, so that it swings over its doorstep.
const CEILING := "e9ddc2"
# Underside of a ceiling: under the top beams and just over the lining.
const CEILING_HEIGHT := 2.865
const Wood := preload("res://scripts/salvage/home_furniture_art.gd")

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.kind:
		"wall":
			_sheet(root, spec)
		"door":
			_personnel_door(root, spec)
		"roof":
			_plate(root, spec)
		"lining":
			_lining(root, spec)

# The two exposed hinge straps attach to a jamb supplied with the door.
# The recessed window, handle and kick plate stay with it on removal.
static func _personnel_door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var hand := -1.0 if spec.get("right_hinge", false) else 1.0
	var half := size.x * 0.5
	var jamb := hand * (0.05 - half)
	var width := size.x - 0.14
	var gap := 0.0 if spec.get("inner_door", false) else DOOR_GAP
	var body := Vector3(0, gap * 0.5, 0)
	# A front door under a porch roof is lower than the others.
	var low := size.y < 2.5
	var drop := (BuildingModules.HEIGHT - size.y) * 0.5 if low else 0.0
	Geo.box(root, size - Vector3(0, gap, 0), body, INK)
	Geo.box(root, Vector3(width, size.y - 0.14 if low else 2.86, size.z + 0.014), Vector3(hand * 0.015, 0, 0),
			INNER_DOOR if spec.get("inner_door", false) else FRONT_DOOR)
	Geo.box(root, Vector3(0.095, size.y - gap, size.z + 0.036), body + Vector3(jamb, 0, 0), Geo.STEEL)
	for hinge: Vector2 in spec.points:
		Geo.box(root, Vector3(0.41, 0.28, 0.025), Vector3(hinge.x + hand * 0.03, hinge.y, face), Geo.STEEL)
		Geo.drum(root, 0.04, 0.32, Vector3(jamb, hinge.y, face + 0.024), INK)
	var window := Vector3(hand * 0.045, 0.55 if low else 0.36, 0)
	Geo.box(root, Vector3(size.x - 0.41, 0.57, size.z + 0.044), window, IVORY)
	Geo.box(root, Vector3(size.x - 0.49, 0.49, size.z + 0.052), window, "183740")
	Geo.box(root, Vector3(size.x - 0.46, 0.038, size.z + 0.062), window + Vector3.UP * 0.04, INK)
	if size.x > 1.0:
		Geo.box(root, Vector3(0.04, 0.5, size.z + 0.064), window, INK)
	Geo.box(root, Vector3(width, 0.29, size.z + 0.024), Vector3(hand * 0.015, drop - 1.285, 0), INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.105, 0.21, 0.07), Vector3(hand * (half - 0.18), drop - 0.46 if low else -0.36, side * (face + 0.036)), INK)
		Geo.box(root, Vector3(0.22, 0.045, 0.038), Vector3(hand * (half - 0.25), drop - 0.42 if low else -0.32, side * (face + 0.082)), IVORY)

# Three independent plates form one square. The darker perimeter seams
# and yellow ticks mark the 3 m boundaries from either side of the roof.
static func _plate(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	if spec.get("ceiling", false):
		_ceiling(root, spec)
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
	if spec.has("flat_support"):
		var rail: Vector2 = spec.flat_support
		for i in 2:
			var side := 1.0 if i == 0 else -1.0
			Geo.box(root, Vector3(size.x, 0.14, rail[i]), Vector3(0, side * spec.batten_at, face + rail[i] * 0.5), Geo.STEEL)
	elif spec.has("footprint") and not spec.get("gabled", false):
		_eaves(root, spec)

# A plate at the edge of the roof carries its own length of overhang and fascia, so both
# leave with it. Local -Y faces the front of the house.
static func _eaves(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var span: Vector2 = spec.footprint.size
	var left: bool = spec.index == 0
	var right: bool = spec.index == roundi(span.x) - 1
	var rear: bool = spec.quadrant.y == 0
	var front: bool = spec.quadrant.y == roundi(span.y / size.y) - 1
	var deck := -size.z * 0.5 + 0.03
	var fascia := -size.z * 0.5 + 0.085
	for side: int in [-1, 1]:
		if (side == -1 and front) or (side == 1 and rear):
			var from := -size.x * 0.5 - (EAVE if left else 0.0)
			var to := size.x * 0.5 + (EAVE if right else 0.0)
			Geo.box(root, Vector3(to - from, EAVE, 0.06),
					Vector3((from + to) * 0.5, side * (size.y + EAVE) * 0.5, deck), INK)
			from -= 0.05 if left else 0.0
			to += 0.05 if right else 0.0
			Geo.box(root, Vector3(to - from, 0.05, 0.17),
					Vector3((from + to) * 0.5, side * (size.y * 0.5 + EAVE + 0.025), fascia), OXIDE)
		if (side == -1 and left) or (side == 1 and right):
			Geo.box(root, Vector3(EAVE, size.y, 0.06), Vector3(side * (size.x + EAVE) * 0.5, 0, deck), INK)
			var from := -size.y * 0.5 - (EAVE if front else 0.0)
			var to := size.y * 0.5 + (EAVE if rear else 0.0)
			Geo.box(root, Vector3(0.05, to - from, 0.17),
					Vector3(side * (size.x * 0.5 + EAVE + 0.025), (from + to) * 0.5, fascia), OXIDE)

# A painted board hung under the plate on two battens, with trim where boards meet.
static func _ceiling(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var thick := 0.01
	# The plate lies flat, so its own -Z points down.
	var under: float = spec.origin.y + CEILING_HEIGHT - spec.center.y
	Geo.box(root, Vector3(size.x, size.y, thick), Vector3(0, 0, under + thick * 0.5), CEILING)
	var drop := -size.z * 0.5 - under - thick
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.04, size.y - 0.3, drop), Vector3(side * 0.28, 0, -size.z * 0.5 - drop * 0.5), Geo.STEEL)
		Geo.box(root, Vector3(0.012, size.y, 0.008), Vector3(side * (size.x * 0.5 - 0.006), 0, under - 0.002), LINING_TRIM)

# Wooden boxing around a post, carried by the inner wall that ends against it.
static func _post_cover(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var wide := BuildingModules.POST + 0.03
	var at := Vector3(spec.post_cover * (size.x + BuildingModules.POST) * 0.5, 0, 0)
	Wood._wood(root, Vector3(wide, size.y, wide), at, 0.006, true)
	Geo.box(root, Vector3(wide + 0.02, 0.09, wide + 0.02), at + Vector3.DOWN * (size.y - 0.09) * 0.5, LINING_TRIM)

# Upright boards with a skirting, on the face that looks into the room.
static func _lining(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var hole := AABB()
	if spec.has("opening"):
		var opening: Vector2 = spec.opening
		var middle := Vector2(spec.get("opening_x", 0.0), spec.opening_y)
		hole = AABB(Vector3(middle.x - opening.x * 0.5, middle.y - opening.y * 0.5, -1), Vector3(opening.x, opening.y, 2))
		for section in ModularObject.opening_sections(size, opening, middle.y, middle.x):
			Wood._wood(root, section.size, section.get_center(), 0.006, true)
		_frame(root, opening, 0.055, size.z + 0.03, Vector3(middle.x, middle.y, 0), LINING_TRIM)
	else:
		Wood._wood(root, size, Vector3.ZERO, 0.006, true)
	# An inner wall is seen from both sides.
	for side: int in [1, -1] if spec.get("two_sided", false) else [1]:
		_boards(root, size, hole, face * side, side)
	if spec.has("post_cover"):
		_post_cover(root, spec)
	if spec.has("casings"):
		var casing := Geo.group(root, Vector3.ZERO, "Casing")
		for end: float in spec.casings:
			_casing(casing, size, end)

# The casing stays in the doorway: a loose board is only a flat board to carry and stack.
static func loosen(shell: Node3D) -> void:
	for casing: Node in shell.find_children("Casing", "Node3D", true, false):
		casing.free()

# A return from the board's end back to the steel, so nothing shows between it and a door.
static func _casing(root: Node3D, size: Vector3, end: float) -> void:
	var thick := 0.02
	var deep := BuildingModules.LINING_INSET + BuildingModules.POST * 0.5 - size.z * 0.5
	Wood._wood(root, Vector3(thick, size.y, deep), Vector3(end * (size.x - thick) * 0.5, 0, -(size.z + deep) * 0.5), 0.004, true)

static func _boards(root: Node3D, size: Vector3, hole: AABB, face: float, out: int) -> void:
	var boards := maxi(1, roundi(size.x / 0.25))
	for i in range(1, boards):
		var x := (float(i) / boards - 0.5) * size.x
		var ends := [Vector2(-size.y * 0.5, size.y * 0.5)]
		if hole.size and x > hole.position.x - 0.055 and x < hole.end.x + 0.055:
			ends = [Vector2(-size.y * 0.5, hole.position.y - 0.055), Vector2(hole.end.y + 0.055, size.y * 0.5)]
		for run: Vector2 in ends:
			if run.y > run.x:
				Geo.box(root, Vector3(0.007, run.y - run.x, 0.002), Vector3(x, (run.x + run.y) * 0.5, face), LINING_TRIM)
	# A cover strip down both edges shows where one panel ends.
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.028, size.y, 0.012), Vector3(side * (size.x * 0.5 - 0.014), 0, face + 0.002 * out), LINING_TRIM)
	# The skirting stops at a doorway.
	var skirting := [Vector2(-size.x * 0.5, size.x * 0.5)]
	if hole.size and hole.position.y <= -size.y * 0.5:
		skirting = [Vector2(-size.x * 0.5, hole.position.x), Vector2(hole.end.x, size.x * 0.5)]
	for run: Vector2 in skirting:
		Geo.box(root, Vector3(run.y - run.x, 0.09, 0.012), Vector3((run.x + run.y) * 0.5, -size.y * 0.5 + 0.045, face + 0.004 * out), LINING_TRIM)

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
	if spec.has("footprint") and spec.has("edge"):
		_corners(root, spec)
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

# The last sheet of a wall carries a folded strip that closes the corner of the box. The
# front and rear strips run past the side ones.
static func _corners(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var across: bool = spec.edge in ["front", "rear"]
	var length := roundi(spec.footprint.size.x if across else spec.footprint.size.y)
	# The rear and right sheets have their local X against the wall's numbering.
	var way := 1.0 if spec.edge in ["front", "left"] else -1.0
	var reach := 0.23 if across else 0.12
	for end: int in [-1, 1]:
		if spec.index == (0 if end < 0 else length - 1):
			Geo.box(root, Vector3(0.09 + reach, size.y + 0.002, size.z + 0.03),
					Vector3(end * way * (size.x * 0.5 + (reach - 0.09) * 0.5), 0, 0.015), INK)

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
	# Flat enough to stay behind the siding of a house, which brings the window trim.
	_frame(root, opening, 0.115, size.z + 0.05, Vector3(0, y, 0), INK)

static func _frame(root: Node3D, clear: Vector2, width: float, depth: float, center: Vector3, paint: String) -> void:
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(clear.x + 2 * width, width, depth),
				center + Vector3.UP * side * (clear.y + width) * 0.5, paint)
		Geo.box(root, Vector3(width, clear.y, depth),
				center + Vector3.RIGHT * side * (clear.x + width) * 0.5, paint)
