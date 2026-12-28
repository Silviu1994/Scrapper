extends RefCounted

const Fridge := preload("res://scripts/salvage/fridge_art.gd")
static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

# Match the main steel sections in fridge_chassis_art.gd. Its dimensions
# start at the floor, while the shell body is centred 30 mm above it.
static func _fridge_frame_sections() -> Array[AABB]:
	var sections: Array[AABB] = [
		_box(Vector3(0, 0.063, -0.024), Vector3(0.934, 0.05, 0.888)),
		_box(Vector3(0, 0.09, -0.021), Vector3(0.85, 0.008, 0.78)),
		_box(Vector3(0, 0.109, -0.44), Vector3(0.932, 0.049, 0.057)),
		_box(Vector3(0, 0.086, 0.399), Vector3(0.938, 0.094, 0.055)),
		_box(Vector3(0, 0.0895, 0.459), Vector3(0.993, 0.101, 0.074)),
		_box(Vector3(0, 1.36, 0.389), Vector3(0.936, 0.077, 0.056)),
	]
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * 0.44, 0.088, -0.018), Vector3(0.06, 0.091, 0.874)))
		sections.append(_box(Vector3(side * 0.365, 0.116, 0.185), Vector3(0.038, 0.05, 0.39)))
		for z: float in [0.354, -0.435]:
			sections.append(_box(Vector3(side * 0.44, 1.05, z), Vector3(0.06, 1.84, 0.069)))
		sections.append(_box(Vector3(side * 0.445, 1.05, 0.393), Vector3(0.049, 1.84, 0.039)))
	for y: float in [1.36, 1.935]:
		sections.append(_box(Vector3(0, y, -0.44), Vector3(0.838, 0.07, 0.05)))
		sections.append(_box(Vector3(0, y, 0.344), Vector3(0.838, 0.07, 0.044)))
		for side: int in [-1, 1]:
			sections.append(_box(Vector3(side * 0.448, y, -0.04), Vector3(0.041, 0.068, 0.764)))
	for i in sections.size():
		sections[i].position.y -= 0.03
	return sections

static func frame_sections(_symbol: String) -> Array[AABB]:
	return _fridge_frame_sections()

static func build(root: Node3D, spec: Dictionary) -> void:
	Fridge.build(root, spec)
