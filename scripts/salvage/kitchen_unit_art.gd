extends RefCounted

# Fitted kitchen units. Local +Z is the front.
const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const BOARD := 0.025
const RAIL := Vector3(0.94, 0.04, 0.02)

static func build(root: Node3D, spec: Dictionary) -> void:
	var key: String = spec.key
	var size: Vector3 = spec.size
	if key == "tap" or key == "basin":
		Furniture.build(root, spec)
	elif key.ends_with("carcass") or key.ends_with("box"):
		for section in collision(spec):
			Sol.plate(root, section.size, section.get_center(), Sol.STEEL, 0.004)
	elif key == "worktop" or key == "sink_top":
		_worktop(root, size, key == "sink_top")
	else:
		# Doors and drawers: a flat front with a handle. A drawer brings its tray.
		var drawer := key.begins_with("drawer")
		var face := size.z * 0.5 - 0.01 if drawer else 0.0
		Sol.plate(root, Vector3(size.x, size.y, 0.02), Vector3(0, 0, face), Sol.CREAM, 0.008)
		var grip := size.y * 0.5 - 0.07
		if key.begins_with("door_high"):
			grip = -grip
		Geo.box(root, Vector3(0.24, 0.022, 0.026), Vector3(0, grip, face + 0.022), Sol.INK)
		if drawer:
			Geo.box(root, Vector3(size.x - 0.08, 0.015, size.z - 0.04), Vector3(0, -size.y * 0.5 + 0.03, -0.02), Sol.STEEL)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(0.015, size.y * 0.5, size.z - 0.04), Vector3(side * (size.x * 0.5 - 0.05), -size.y * 0.2, -0.02), Sol.STEEL)

# A wooden slab with a lip under its front, which the screws go through.
static func _worktop(root: Node3D, size: Vector3, sink: bool) -> void:
	var top := size.y * 0.5 - BOARD
	if sink:
		var hole := Vector2(0.58, 0.48)
		for side: int in [-1, 1]:
			var wide := (size.x - hole.x) * 0.5
			var deep := (size.z - hole.y) * 0.5
			Furniture._wood(root, Vector3(wide, BOARD * 2, size.z), Vector3(side * (size.x - wide) * 0.5, top, 0), 0.004)
			Furniture._wood(root, Vector3(hole.x, BOARD * 2, deep), Vector3(0, top, side * (size.z - deep) * 0.5), 0.004)
	else:
		Furniture._wood(root, Vector3(size.x, BOARD * 2, size.z), Vector3(0, top, 0), 0.004)
	Geo.box(root, Vector3(size.x - 0.06, 0.04, 0.02), Vector3(0, -size.y * 0.5 + 0.02, size.z * 0.5 - 0.07), Sol.IRON)

# Open at the front: sides, back, floor, and the rail the worktop screws to.
static func collision(spec: Dictionary) -> Array[AABB]:
	if spec.key == "tap":
		return Furniture.tap_sections()
	var size: Vector3 = spec.size
	var half := size * 0.5
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_at(Vector3(side * (half.x - BOARD * 0.5), 0, 0), Vector3(BOARD, size.y, size.z)))
	sections.append(_at(Vector3(0, 0, -half.z + BOARD * 0.5), Vector3(size.x - BOARD * 2, size.y, BOARD)))
	# A floor unit stands its floor on a plinth.
	var plinth := 0.1 if spec.key == "carcass" else 0.0
	sections.append(_at(Vector3(0, -half.y + plinth + BOARD * 0.5, 0), Vector3(size.x - BOARD * 2, BOARD, size.z - BOARD)))
	if spec.key == "carcass" and size.y < 1.5:
		sections.append(_at(Vector3(0, half.y - RAIL.y * 0.5, half.z - 0.08), RAIL))
	else:
		sections.append(_at(Vector3(0, half.y - BOARD * 0.5, 0), Vector3(size.x - BOARD * 2, BOARD, size.z - BOARD)))
	return sections

static func _at(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)
