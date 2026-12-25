extends RefCounted

# A long Sol freezer: one insulated cabinet, a lid on two rear hinges and a basket.
# The tub floor steps up at the right end, over the compressor and thermostat.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const LINER := "d6dcda"
const WIRE := "c3ccd0"

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"lid":
			_lid(root, spec.size)
		"basket":
			_basket(root, spec.size)
		"control":
			_control(root, spec.size)
		"cover":
			_cover(root, spec.size)
		_:
			_cabinet(root, spec)

# Only the cabinet is hollow, so the tool reaches into the tub and the compartment.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key != "cabinet":
		return [AABB(-size * 0.5, size)]
	var sections: Array[AABB] = [
		# End walls. The right one is thin beside the compartment.
		_span(-0.7, -0.62, 0, 0.78, -0.35, 0.35),
		_span(0.62, 0.7, 0.43, 0.78, -0.35, 0.35),
		_span(0.68, 0.7, 0, 0.43, -0.35, 0.35),
		# Tub floor, the step and the floor of the compartment.
		_span(-0.62, 0.2, 0, 0.1, -0.27, 0.27),
		_span(0.14, 0.2, 0.1, 0.49, -0.27, 0.27),
		_span(0.2, 0.62, 0.43, 0.49, -0.27, 0.27),
		_span(0.2, 0.68, 0, 0.05, -0.35, 0.35),
	]
	for side: int in [-1, 1]:
		var near := minf(side * 0.27, side * 0.35)
		sections.append(_span(-0.62, 0.2, 0, 0.78, near, near + 0.08))
		sections.append(_span(0.2, 0.62, 0.43, 0.78, near, near + 0.08))
	return sections

# A box from floor-level coordinates, moved to the middle of the cabinet.
static func _span(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0 - 0.39, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))

static func _part(root: Node3D, box: AABB, color: String, radius := 0.002) -> void:
	Sol.plate(root, box.size, box.get_center(), color, radius)

# One shell, so it is scuffed only along its own outline, not where the sections meet.
static func _skin(root: Node3D, box: AABB) -> void:
	var mesh := Geo.rounded_box(root, box.size, box.get_center(), Sol.CREAM, 0.001)
	Sol.Sol.Finish.metal(mesh, Sol.CREAM)
	var finish: ShaderMaterial = mesh.material_override.duplicate()
	finish.set_shader_parameter("half_size", Vector3(0.7, 0.39, 0.35))
	finish.set_shader_parameter("center", -box.get_center())
	mesh.material_override = finish

static func _cabinet(root: Node3D, spec: Dictionary) -> void:
	for section in part_sections(spec):
		_skin(root, section)
	# White lining on every face of the tub.
	for side: int in [-1, 1]:
		var face := minf(side * 0.27, side * 0.267)
		_part(root, _span(-0.62, 0.62, 0.49, 0.77, face, face + 0.003), LINER, 0.001)
		_part(root, _span(-0.62, 0.14, 0.1, 0.49, face, face + 0.003), LINER, 0.001)
	_part(root, _span(-0.62, -0.617, 0.1, 0.77, -0.267, 0.267), LINER, 0.001)
	_part(root, _span(0.617, 0.62, 0.49, 0.77, -0.267, 0.267), LINER, 0.001)
	_part(root, _span(-0.617, 0.14, 0.1, 0.103, -0.267, 0.267), LINER, 0.001)
	_part(root, _span(0.137, 0.14, 0.103, 0.49, -0.267, 0.267), LINER, 0.001)
	_part(root, _span(0.14, 0.617, 0.49, 0.493, -0.267, 0.267), LINER, 0.001)
	# The rubber seat the lid closes on.
	for side: int in [-1, 1]:
		_part(root, _span(-0.66, 0.66, 0.776, 0.78, side * 0.31 - 0.012, side * 0.31 + 0.012), Sol.INK, 0.001)
		_part(root, _span(side * 0.66 - 0.012, side * 0.66 + 0.012, 0.776, 0.78, -0.298, 0.298), Sol.INK, 0.001)
	_part(root, _span(-0.66, 0.16, 0.6, 0.65, 0.347, 0.351), Sol.ORANGE, 0.001)
	Sol.tag(root, Vector3(-0.3, 0.05, 0.353), 0.18, "F1")
	# The fixed half of each hinge.
	for x: float in [-0.5, 0.5]:
		_part(root, _span(x - 0.05, x + 0.05, 0.71, 0.778, -0.354, -0.348), Sol.IRON)
		Geo.drum(root, 0.009, 0.11, Vector3(x, 0.39, -0.358), Sol.INK, Vector3(0, 0, 90), 12)
	_mounts(root)

# Every fastener has steel behind it.
static func _mounts(root: Node3D) -> void:
	# Two rails for the compressor bolts and one for the thermostat board.
	for y: float in [0.12, 0.32]:
		_part(root, _span(0.2, 0.68, y - 0.018, y + 0.018, 0.1, 0.115), Sol.STEEL)
	_part(root, _span(0.2, 0.68, 0.222, 0.258, 0.243, 0.255), Sol.STEEL)
	# Tabs behind the panel and cover screws.
	for x: float in [0.225, 0.655]:
		_tab(root, Vector3(x, 0.24, 0.325))
		for y: float in [0.08, 0.4]:
			_tab(root, Vector3(x, y, -0.325))

static func _tab(root: Node3D, at: Vector3) -> void:
	_part(root, _span(at.x - 0.025, at.x + 0.025, at.y - 0.025, at.y + 0.025, at.z - 0.005, at.z + 0.005), Sol.STEEL)
	Geo.drum(root, 0.008, 0.002, at + Vector3(0, -0.39, signf(at.z) * 0.006), Sol.INK, Vector3(90, 0, 0), 12)

# The lid is turned round, so its own -Z is the front with the grip.
static func _lid(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.CREAM, 0.02)
	Sol.plate(root, Vector3(0.4, 0.028, 0.025), Vector3(0, -0.012, -size.z * 0.5 - 0.008), Sol.INK, 0.008)
	for x: float in [-0.5, 0.5]:
		Sol.plate(root, Vector3(0.1, size.y, 0.004), Vector3(x, 0, size.z * 0.5), Sol.IRON, 0.001)

static func _basket(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.012, 0.012), Vector3(0, half.y - 0.006, side * (half.z - 0.012)), WIRE)
		Geo.box(root, Vector3(0.012, 0.012, size.z), Vector3(side * (half.x - 0.006), half.y - 0.006, 0), WIRE)
		Geo.box(root, Vector3(size.x, 0.008, 0.008), Vector3(0, -half.y + 0.004, side * (half.z - 0.012)), WIRE)
		for i in 5:
			Geo.box(root, Vector3(0.007, size.y - 0.012, 0.007),
				Vector3((i - 2) * (half.x - 0.008) * 0.5, 0, side * (half.z - 0.012)), WIRE)
		for i in 3:
			Geo.box(root, Vector3(0.007, size.y - 0.012, 0.007),
				Vector3(side * (half.x - 0.006), 0, (i - 1) * 0.12), WIRE)
	for i in 6:
		Geo.box(root, Vector3(0.008, 0.008, size.z - 0.024), Vector3((i - 2.5) * 0.095, -half.y + 0.004, 0), WIRE)

static func _control(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.STEEL, 0.006)
	var face := size.z * 0.5
	Geo.drum(root, 0.045, 0.02, Vector3(-0.06, 0.06, face + 0.01), Sol.ORANGE, Vector3(90, 0, 0), 24)
	Geo.box(root, Vector3(0.008, 0.04, 0.003), Vector3(-0.06, 0.08, face + 0.021), Sol.INK)
	Geo.drum(root, 0.012, 0.008, Vector3(0.07, 0.06, face + 0.003), "8fd07a", Vector3(90, 0, 0), 12)
	Sol.tag(root, Vector3(0, -0.09, face + 0.001), 0.14, "-18")

static func _cover(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.STEEL, 0.006)
	for i in 5:
		Geo.box(root, Vector3(0.26, 0.012, 0.004), Vector3(0, 0.08 - i * 0.04, size.z * 0.5), Sol.INK)
