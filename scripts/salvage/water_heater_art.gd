extends RefCounted

# A tall Sol tank in a two-piece jacket, with the element and thermostat behind a low cover.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const COPPER := "a4663f"
const WALL := 0.02
# The service opening, measured on the front jacket from its middle.
const HOLE_WIDTH := 0.52
const HOLE_BOTTOM := -0.7
const HOLE_TOP := -0.14

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"cover":
			_cover(root, spec.size)
		"tank":
			_tank(root, spec)
		_:
			_jacket(root, spec)

# Solid only where there is steel, so the tool reaches in through the opening.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key == "cover":
		return [_box(Vector3.ZERO, size)]
	if spec.key == "tank":
		return [_box(Vector3(0, -0.8, 0), Vector3(0.6, 0.1, 0.6)), _box(Vector3(0, -0.025, 0), Vector3(0.3, 1.45, 0.3))]
	var face := (size.z - WALL) * 0.5
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * (size.x - WALL) * 0.5, 0, 0), Vector3(WALL, size.y, size.z)))
	sections.append(_box(Vector3(0, (size.y - WALL) * 0.5, 0), Vector3(size.x, WALL, size.z)))
	if spec.key == "back":
		sections.append(_box(Vector3(0, 0, face), Vector3(size.x, size.y, WALL)))
		return sections
	var strip := (size.x - HOLE_WIDTH) * 0.5
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * (size.x - strip) * 0.5, 0, face), Vector3(strip, size.y, WALL)))
	var below := HOLE_BOTTOM + size.y * 0.5
	var above := size.y * 0.5 - HOLE_TOP
	sections.append(_box(Vector3(0, HOLE_BOTTOM - below * 0.5, face), Vector3(HOLE_WIDTH, below, WALL)))
	sections.append(_box(Vector3(0, HOLE_TOP + above * 0.5, face), Vector3(HOLE_WIDTH, above, WALL)))
	return sections

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _jacket(root: Node3D, spec: Dictionary) -> void:
	var front: bool = spec.key == "front"
	for section in part_sections(spec):
		Sol.plate(root, section.size, section.get_center(), Sol.CREAM, 0.004)
	var face: float = spec.size.z * 0.5
	# The band wraps the middle, above the opening.
	Sol.plate(root, Vector3(spec.size.x - 0.05, 0.05, 0.004), Vector3(0, 0.1, face - 0.001), Sol.ORANGE, 0.001)
	if front:
		Sol.tag(root, Vector3(0, 0.3, face - 0.003), 0.18, "H1")

static func _cover(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.STEEL, 0.006)
	for i in 3:
		Geo.box(root, Vector3(0.24, 0.012, 0.004), Vector3(0, 0.06 - i * 0.05, size.z * 0.5), Sol.INK)

static func _tank(root: Node3D, spec: Dictionary) -> void:
	Sol.plate(root, Vector3(0.6, 0.1, 0.6), Vector3(0, -0.8, 0), Sol.IRON, 0.008)
	Sol.cylinder(root, 0.22, 1.45, Vector3(0, -0.025, 0), Sol.STEEL, Vector3.ZERO)
	Geo.drum(root, 0.17, 0.04, Vector3(0, 0.72, 0), Sol.IRON, Vector3.ZERO, 24)
	# Capped pipe stubs. Nothing is connected to them yet.
	for x: float in [-0.09, 0.09]:
		Geo.drum(root, 0.025, 0.07, Vector3(x, 0.775, 0), COPPER, Vector3.ZERO, 12)
	# The flat the thermostat sits on, and the flange round the element.
	Geo.box(root, Vector3(0.36, 0.26, 0.02), Vector3(0, -0.23, 0.21), Sol.STEEL)
	Geo.box(root, Vector3(0.5, 0.17, 0.02), Vector3(0, -0.49, 0.222), Sol.IRON)
	# Arms from the tank to the eight tabs that take the jacket screws.
	for x: int in [-1, 1]:
		for y: float in [-0.65, 0.75]:
			for z: int in [-1, 1]:
				var tab := Vector3(x * 0.255, y, z * 0.268)
				Geo.box(root, Vector3(0.05, 0.05, 0.014), tab, Sol.STEEL)
				var inner := Vector3(x * 0.1, y, z * 0.12)
				var arm := tab - inner
				var bar := Geo.box(root, Vector3(0.02, 0.02, arm.length()), (tab + inner) * 0.5, Sol.IRON)
				bar.rotation.y = atan2(arm.x, arm.z)
				Geo.drum(root, 0.008, 0.002, tab + Vector3(x * 0.015, 0, z * 0.008), Sol.INK, Vector3(90, 0, 0), 12)
