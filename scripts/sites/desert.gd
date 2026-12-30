extends Node3D

var rng := RandomNumberGenerator.new()
var rock_materials := {}
var soil := ShaderMaterial.new()
const PLAY_AREA := Rect2(-34, -104, 76, 72)
var ruins := true # The far skyline. A map with scenery of its own leaves it out.

func _ready() -> void:
	rng.seed = 829
	var bounds := PLAY_AREA
	var mid := bounds.get_center()
	var ground := Geo.box(self, Vector3(bounds.size.x + 180, 1, bounds.size.y + 180), Vector3(mid.x, -0.5, mid.y), Geo.DARK, true)
	soil.shader = preload("res://data/materials/quarry.gdshader")
	soil.set_shader_parameter("soil", preload("res://data/materials/quarry.png"))
	soil.set_shader_parameter("strata_offset", Vector2(rng.randf(), rng.randf()))
	ground.material_override = soil
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_border(bounds)
	Geo.batch_static(self)

func _border(bounds: Rect2) -> void:
	var mid := bounds.get_center()
	for side: int in [-1, 1]:
		var edge := bounds.position if side < 0 else bounds.end
		Geo.solid(self, Vector3(bounds.size.x + 2, 8, 1), Vector3(mid.x, 3, edge.y))
		Geo.solid(self, Vector3(1, 8, bounds.size.y + 2), Vector3(edge.x, 3, mid.y))
		for i in 8:
			var x := bounds.position.x + bounds.size.x * i / 7.0
			var z := bounds.position.y + bounds.size.y * i / 7.0
			_cliff(Vector3(x, 0, edge.y + side * 67))
			_cliff(Vector3(edge.x + side * 67, 0, z))
	if ruins:
		_skyline(bounds)

func _skyline(bounds: Rect2) -> void:
	var mid := bounds.get_center()
	# Both skyline silhouettes sit beyond the fence. Their lowest beams
	# cannot be reached by walking past the crawler.
	var horizon := Geo.group(self, Vector3.ZERO, "IndustrialHorizon")
	for i in 2:
		var refinery := preload("res://scripts/sites/industrial_horizon.gd").new()
		horizon.add_child(refinery)
		refinery.build(i == 1)
		refinery.position = Vector3(0, 0, bounds.position.y - 65 if i == 0 else bounds.end.y + 65)
		refinery.scale = Vector3(1.5, 1.8, 1.0)

func _cliff(pos: Vector3) -> void:
	var radius := rng.randf_range(19, 25)
	var h := rng.randf_range(5, 14)
	_rock(pos + Vector3.UP*h*0.35, radius, h, "775644", Vector3(0,rng.randf_range(0,180),0))
	_rock(pos + Vector3.UP*h*0.82, radius*0.62, h*0.3, "987157", Vector3(0,rng.randf_range(0,180),0))

func track_crawler(crawler: Node3D) -> Vector4:
	var center := crawler.to_global(Vector3(0, 0, 6))
	var pose := Vector4(center.x, center.z, crawler.global_basis.z.x, crawler.global_basis.z.z)
	soil.set_shader_parameter("home_pose", pose)
	return pose

func _rock(pos: Vector3, r: float, h: float, color: String, rot: Vector3) -> void:
	if not rock_materials.has(color):
		var stone := ShaderMaterial.new()
		stone.shader = preload("res://data/materials/rock.gdshader")
		stone.set_shader_parameter("tint", Color(color))
		stone.set_shader_parameter("stone", preload("res://data/materials/quarry.png"))
		rock_materials[color] = stone
	var rock := Geo.drum(self, r, h, pos, Geo.DARK, rot, 11, 0.64)
	rock.material_override = rock_materials[color]
