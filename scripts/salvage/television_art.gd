extends RefCounted

# A deep Sol set: a steel case with the screen in it, closed by a slotted back.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const BEZEL := "34332f"
const GLASS := "4d625c"

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key == "back":
		_back(root, spec.size)
	else:
		_case(root, spec)

# Feet, the four walls, then the block that holds the screen. The back is open.
static func frame_sections() -> Array[AABB]:
	var sections: Array[AABB] = []
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.13, 0.13]:
			sections.append(_box(Vector3(x, -0.34, z), Vector3(0.09, 0.02, 0.07)))
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * 0.49, 0.01, 0), Vector3(0.02, 0.68, 0.4)))
	for y: float in [-0.32, 0.34]:
		sections.append(_box(Vector3(0, y, 0), Vector3(0.96, 0.02, 0.4)))
	sections.append(_box(Vector3(0, 0.01, 0.13), Vector3(0.96, 0.64, 0.14)))
	return sections

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _case(root: Node3D, spec: Dictionary) -> void:
	var sections := frame_sections()
	for i in sections.size():
		var center := sections[i].get_center()
		if i < 4:
			Geo.box(root, sections[i].size, center, Geo.RUBBER)
		else:
			Sol.plate(root, sections[i].size, center, Sol.CREAM, 0.006)
	# The screen and its controls. No fastener shows from the front.
	Sol.plate(root, Vector3(0.7, 0.56, 0.012), Vector3(-0.11, 0.01, 0.198), BEZEL, 0.004)
	Geo.rounded_box(root, Vector3(0.62, 0.48, 0.012), Vector3(-0.11, 0.01, 0.203), GLASS, 0.04)
	for y: float in [0.22, 0.11]:
		Geo.drum(root, 0.035, 0.025, Vector3(0.365, y, 0.21), Sol.IRON, Vector3(90, 0, 0), 16)
	for i in 7:
		Geo.box(root, Vector3(0.15, 0.012, 0.006), Vector3(0.365, -0.02 - i * 0.034, 0.201), BEZEL)
	Sol.plate(root, Vector3(0.96, 0.022, 0.006), Vector3(0, -0.295, 0.201), Sol.ORANGE, 0.002)
	# A steel ear in each rear corner takes a screw from the back.
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var at := Vector3(x * 0.442, 0.01 + y * 0.282, -0.164)
			Geo.box(root, Vector3(0.076, 0.076, 0.012), at, Sol.STEEL)
			Geo.drum(root, 0.009, 0.002, Vector3(x * 0.43, 0.01 + y * 0.27, -0.171), Sol.INK, Vector3(90, 0, 0), 12)
	# Threaded seats on the back of the screen block hold the motherboard.
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		for point: Vector2 in mount.points:
			var seat := pose * Vector3(point.x, point.y, 0)
			Geo.drum(root, 0.022, 0.016, seat - pose.basis.z * 0.005, Sol.STEEL, Vector3(90, 0, 0), 12)
			Geo.drum(root, 0.009, 0.003, seat + pose.basis.z * 0.003, Sol.INK, Vector3(90, 0, 0), 12)

# Vent slots stay clear of the four screws. The rating plate sits low.
static func _back(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.IRON, 0.008)
	var face := size.z * 0.5
	for i in 6:
		Geo.box(root, Vector3(0.54, 0.014, 0.004), Vector3(0, 0.2 - i * 0.05, face), Geo.RUBBER)
	Sol.tag(root, Vector3(0, -0.2, face - 0.003), 0.16, "V1")
