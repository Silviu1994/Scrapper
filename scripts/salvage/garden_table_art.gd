extends RefCounted

# A slat top on two cross battens, over a thin dark frame welded in one piece.
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const TUBE := 0.045
const RAIL := 0.05
const RAIL_DEPTH := 0.03
# Welded to the front and back rails, under the battens.
const TAB := Vector3(0.09, 0.008, 0.12)
const SLATS := 7
const GAP := 0.012
const BOARD := 0.025
const BATTEN := 0.07

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key == "legs":
		_legs(root, spec)
	else:
		_top(root, spec)

# Four legs, the rails between them, then a tab under each screw. Drawn standing up.
static func leg_sections(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	var size := Vector3(spec.size.x, spec.size.z, spec.size.y)
	var foot := (size - Vector3.ONE * TUBE) * 0.5
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			sections.append(Home._centered(Vector3(x * foot.x, 0, z * foot.z), Vector3(TUBE, size.y, TUBE)))
	var y := (size.y - RAIL) * 0.5
	for side: int in [-1, 1]:
		sections.append(Home._centered(Vector3(0, y, side * foot.z), Vector3(size.x - TUBE * 2, RAIL, RAIL_DEPTH)))
		sections.append(Home._centered(Vector3(side * foot.x, y, 0), Vector3(RAIL_DEPTH, RAIL, size.z - TUBE * 2)))
	for point: Vector2 in spec.points:
		sections.append(Home._centered(Vector3(point.x, (size.y - TAB.y) * 0.5, point.y), TAB))
	return sections

# Only the steel is solid, so the space between the legs stays open.
static func collision(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	for section in leg_sections(spec):
		sections.append(Transform3D(Home.STANDING, Vector3.ZERO) * section)
	return sections

static func _legs(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Stand")
	stand.basis = Home.STANDING
	var height: float = spec.size.z
	var sections := leg_sections(spec)
	for i in sections.size():
		var center := sections[i].get_center()
		Sol.plate(stand, sections[i].size, center, Sol.IRON if i < 8 else Sol.STEEL, 0.008 if i < 8 else 0.002)
		if i < 4:
			Geo.box(stand, Vector3(TUBE + 0.008, 0.03, TUBE + 0.008), Vector3(center.x, 0.015 - height * 0.5, center.z), Geo.RUBBER)
			Geo.box(stand, Vector3(TUBE + 0.004, 0.02, TUBE + 0.004), Vector3(center.x, 0.12 - height * 0.5, center.z), Sol.ORANGE)
	Sol.tag(stand, Vector3(0, (height - RAIL) * 0.5, spec.size.y * 0.5 - 0.003), 0.11, "G1")

# Local Z is up. The slats run left to right, the battens front to back.
static func _top(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var width := (size.y - GAP * (SLATS - 1)) / SLATS
	for i in SLATS:
		var y := (i - (SLATS - 1) * 0.5) * (width + GAP)
		Home._wood(root, Vector3(size.x, width, BOARD), Vector3(0, y, (size.z - BOARD) * 0.5), 0.008)
	var holes: Array = spec.get("holes", [])
	for side: int in [-1, 1]:
		var at := Vector3(side * size.x * 0.3, 0, (BOARD - size.z) * 0.5)
		Home._wood(root, Vector3(BATTEN, size.y - 0.08, size.z - BOARD), at, 0.006, true)
	# Where the screws went into the battens, seen once the legs are off.
	for hole: Vector3 in holes:
		Geo.drum(root, 0.009, 0.002, Vector3(hole.x, hole.y, -size.z * 0.5), Sol.INK, Vector3(90, 0, 0), 12)
