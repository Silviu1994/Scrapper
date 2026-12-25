extends RefCounted

const WOOD := preload("res://data/materials/furniture_wood.gdshader")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const LEG := 0.06
const RAIL := 0.06
const RAIL_DEPTH := 0.036
const TAB := Vector3(0.14, 0.008, 0.2)
# The legs face down, towards their screws. Draw them standing up.
const STANDING := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
const TWILL := "696f54"
const PIPING := "a2a283"
static var _wood_horizontal: ShaderMaterial
static var _wood_vertical: ShaderMaterial
static var _fabric: StandardMaterial3D
static var _glass: StandardMaterial3D

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"legs":
			_legs(root, spec)
		"top":
			_wood(root, size, Vector3.ZERO, 0.021)
			# Three join lines read as wide laminated boards without raised trim.
			for y: float in [-size.y * 0.256, 0.0, size.y * 0.256]:
				Geo.box(root, Vector3(size.x - 0.045, 0.002, 0.001), Vector3(0, y, size.z * 0.5), "8c6241")
			for hole: Vector3 in spec.get("holes", []):
				Geo.drum(root, 0.009, 0.002, Vector3(hole.x, hole.y, -size.z * 0.5), Sol.INK, Vector3(90, 0, 0), 12)
		"chair_seat":
			var cushion := Geo.rounded_box(root, size, Vector3.ZERO, TWILL, 0.038)
			if not _fabric:
				_fabric = StandardMaterial3D.new()
				_fabric.albedo_color = Color(TWILL)
				_fabric.roughness = 0.98
			cushion.material_override = _fabric
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(size.x - 0.07, 0.005, 0.004), Vector3(0, -0.02, side * (size.z * 0.5 - 0.004)), PIPING)
				Geo.box(root, Vector3(0.004, 0.005, size.z - 0.07), Vector3(side * (size.x * 0.5 - 0.004), -0.02, 0), PIPING)
		"side_glass":
			var pane := Geo.rounded_box(root, size, Vector3.ZERO, "647e72", 0.008)
			if not _glass:
				_glass = StandardMaterial3D.new()
				_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_glass.albedo_color = Color("587e7196")
				_glass.roughness = 0.19
			pane.material_override = _glass
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"side_plinth":
			_wood(root, size, Vector3.ZERO, 0.024, true)
			# A dark recessed grip and rubber pads stay with the pedestal.
			Geo.box(root, Vector3(0.15, 0.017, 0.004), Vector3(0, 0.125, size.z * 0.5), "503827")
			for x: float in [-0.16, 0.16]:
				for z: float in [-0.16, 0.16]:
					Geo.drum(root, 0.025, 0.009, Vector3(x, size.y * 0.5 - 0.004, z), Geo.RUBBER)
		"chair_back":
			_wood(root, size, Vector3.ZERO, 0.022)
		_:
			_wood(root, size, Vector3.ZERO, 0.012, true)

# Four legs, the rails between them, then a tab in each corner for a screw up into the top.
static func leg_sections(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	var size := Vector3(spec.size.x, spec.size.z, spec.size.y)
	var foot := (size - Vector3.ONE * LEG) * 0.5
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			sections.append(_centered(Vector3(x * foot.x, 0, z * foot.z), Vector3(LEG, size.y, LEG)))
	var y := (size.y - RAIL) * 0.5
	for side: int in [-1, 1]:
		var z := side * (size.z * 0.5 - 0.005 - RAIL_DEPTH * 0.5)
		sections.append(_centered(Vector3(0, y, z), Vector3(size.x - LEG * 2, RAIL, RAIL_DEPTH)))
		sections.append(_centered(Vector3(side * foot.x, y, 0), Vector3(LEG, RAIL, size.z - LEG * 2)))
	for point: Vector2 in spec.points:
		sections.append(_centered(Vector3(point.x, (size.y - TAB.y) * 0.5, point.y), TAB))
	return sections

static func leg_collision(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	for section in leg_sections(spec):
		sections.append(Transform3D(STANDING, Vector3.ZERO) * section)
	return sections

static func _centered(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func _legs(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Stand")
	stand.basis = STANDING
	var height: float = spec.size.z
	var sections := leg_sections(spec)
	for i in sections.size():
		var center := sections[i].get_center()
		var tint := Sol.IRON if i < 4 else (Sol.CREAM if i < 8 else Sol.STEEL)
		Sol.plate(stand, sections[i].size, center, tint, 0.008 if i < 8 else 0.002)
		if i < 4:
			Geo.box(stand, Vector3(LEG + 0.008, 0.03, LEG + 0.008), Vector3(center.x, 0.015 - height * 0.5, center.z), Geo.RUBBER)
			Geo.box(stand, Vector3(LEG + 0.004, 0.02, LEG + 0.004), Vector3(center.x, 0.12 - height * 0.5, center.z), Sol.ORANGE)
	Sol.tag(stand, Vector3(0, (height - RAIL) * 0.5, spec.size.y * 0.5 - 0.003), 0.12, "T1")

static func _wood(root: Node3D, size: Vector3, center: Vector3, radius: float, upright := false) -> void:
	if not _wood_horizontal:
		_wood_horizontal = ShaderMaterial.new()
		_wood_horizontal.shader = WOOD
		_wood_vertical = _wood_horizontal.duplicate()
		_wood_vertical.set_shader_parameter("vertical_grain", true)
	var board := Geo.rounded_box(root, size, center, "9e6843", radius)
	board.material_override = _wood_vertical if upright else _wood_horizontal
