extends Node3D

var rng := RandomNumberGenerator.new()
var rock_materials := {}
var soil := ShaderMaterial.new()
const PLAY_AREA := Rect2(-34, -104, 76, 72)
var drift: CPUParticles3D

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
	_dust()
	Geo.batch_static(self)

func _border(bounds: Rect2) -> void:
	var mid := bounds.get_center()
	for side: int in [-1, 1]:
		var edge := bounds.position if side < 0 else bounds.end
		Geo.solid(self, Vector3(bounds.size.x + 2, 8, 1), Vector3(mid.x, 3, edge.y))
		Geo.solid(self, Vector3(1, 8, bounds.size.y + 2), Vector3(edge.x, 3, mid.y))
		# A low striped parapet marks the playable edge beyond the salvage fence.
		for axis in 2:
			var start := Vector3(mid.x, 0, edge.y) if axis == 0 else Vector3(edge.x, 0, mid.y)
			var rail := Geo.group(self, start, "Boundary")
			rail.rotation.y = axis * PI / 2
			var width := bounds.size[axis]
			Geo.box(rail, Vector3(width, 0.95, 0.94), Vector3(0, 0.475, 0), "685e52")
			Geo.box(rail, Vector3(width, 0.18, 0.98), Vector3(0, 0.86, 0), Geo.DARK)
			for i in int(width / 4):
				var x := 2.0 + i * 4 - width / 2
				Geo.box(rail, Vector3(1.7, 0.19, 0.99), Vector3(x, 0.86, 0), Geo.ORANGE)
			Geo.batch_static(rail)
		for i in 8:
			var x := bounds.position.x + bounds.size.x * i / 7.0
			var z := bounds.position.y + bounds.size.y * i / 7.0
			_cliff(Vector3(x, 0, edge.y + side * 67))
			_cliff(Vector3(edge.x + side * 67, 0, z))
	# Both skyline silhouettes sit beyond the wall. Their lowest beams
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
	drift.position = Vector3(center.x - 7, 0.6, center.z - 10)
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

static func dust_mesh() -> QuadMesh:
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://data/materials/dust.gdshader")
	haze.set_shader_parameter("clouds", preload("res://data/materials/wear.png"))
	var puff := QuadMesh.new()
	puff.size = Vector2(10, 2.2)
	puff.material = haze
	return puff

func _dust() -> void:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0,0.28,0.68,1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT,Color.WHITE,Color.WHITE,Color.TRANSPARENT])
	drift = CPUParticles3D.new()
	drift.name = "WindblownDust"
	drift.amount = 94
	drift.lifetime = 9
	drift.preprocess = 9
	drift.mesh = dust_mesh()
	drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(32,0.6,15)
	drift.direction = Vector3.RIGHT
	drift.spread = 4
	drift.gravity = Vector3.UP*0.02
	drift.initial_velocity_min = 0.85
	drift.initial_velocity_max = 2.2
	drift.color_ramp = fade
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift.position = Vector3(-7,0.6,-18)
	add_child(drift)
