extends RefCounted

const INK := "263c47"
const SUN := "edab41"
const OXIDE := "ae482c"
const IVORY := "e7daba"
const LINING_TRIM := "6b4830"
const FRONT_DOOR := "a8553f" # Painted by whoever lived here.
const INNER_DOOR := "d9c49a"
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
	Geo.box(root, size, Vector3.ZERO, INK)
	Geo.box(root, Vector3(width, 2.86, size.z + 0.014), Vector3(hand * 0.015, 0, 0),
			INNER_DOOR if spec.get("inner_door", false) else FRONT_DOOR)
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
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.105, 0.21, 0.07), Vector3(hand * (half - 0.18), -0.36, side * (face + 0.036)), INK)
		Geo.box(root, Vector3(0.22, 0.045, 0.038), Vector3(hand * (half - 0.25), -0.32, side * (face + 0.082)), IVORY)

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

# A painted board hung under the plate on two battens, with trim where boards meet.
static func _ceiling(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var thick := 0.01
	# The plate lies flat, so its own -Z points down.
	var under: float = CEILING_HEIGHT - spec.center.y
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

static func _boards(root: Node3D, size: Vector3, hole: AABB, face: float, out: int) -> void:
	var boards := maxi(1, roundi(size.x / 0.25))
	for i in range(1, boards):
		var x := (float(i) / boards - 0.5) * size.x
		var ends := [Vector2(-size.y * 0.5, size.y * 0.5)]
		if hole.size and x > hole.position.x - 0.055 and x < hole.end.x + 0.055:
			ends = [Vector2(-size.y * 0.5, hole.position.y - 0.055), Vector2(hole.end.y + 0.055, size.y * 0.5)]
		for run: Vector2 in ends:
			Geo.box(root, Vector3(0.007, run.y - run.x, 0.002), Vector3(x, (run.x + run.y) * 0.5, face), LINING_TRIM)
	# A cover strip down both edges shows where one panel ends.
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.028, size.y, 0.012), Vector3(side * (size.x * 0.5 - 0.014), 0, face + 0.002 * out), LINING_TRIM)
	Geo.box(root, Vector3(size.x, 0.09, 0.012), Vector3(0, -size.y * 0.5 + 0.045, face + 0.004 * out), LINING_TRIM)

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
