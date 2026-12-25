extends RefCounted

const WOOD := preload("res://data/materials/furniture_wood.gdshader")
const TWILL := "696f54"
const PIPING := "a2a283"
static var _wood_horizontal: ShaderMaterial
static var _wood_vertical: ShaderMaterial
static var _fabric: StandardMaterial3D
static var _glass: StandardMaterial3D

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"dining_top":
			_wood(root, size, Vector3.ZERO, 0.021)
			# Three join lines read as wide laminated boards without raised trim.
			for y: float in [-0.205, 0.0, 0.205]:
				Geo.box(root, Vector3(size.x - 0.045, 0.002, 0.001), Vector3(0, y, size.z * 0.5), "8c6241")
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

static func _wood(root: Node3D, size: Vector3, center: Vector3, radius: float, upright := false) -> void:
	if not _wood_horizontal:
		_wood_horizontal = ShaderMaterial.new()
		_wood_horizontal.shader = WOOD
		_wood_vertical = _wood_horizontal.duplicate()
		_wood_vertical.set_shader_parameter("vertical_grain", true)
	var board := Geo.rounded_box(root, size, center, "9e6843", radius)
	board.material_override = _wood_vertical if upright else _wood_horizontal
