class_name RemovalEffects
extends Node3D

var bursts: Array[CPUParticles3D] = []
var index := 0

func _ready() -> void:
	for i in 3:
		var burst := CPUParticles3D.new()
		burst.emitting = false
		burst.one_shot = true
		burst.explosiveness = 0.94
		burst.amount = 28
		burst.lifetime = 0.38
		burst.gravity = Vector3.DOWN * 8
		burst.initial_velocity_min = 1.0
		burst.initial_velocity_max = 3.8
		burst.spread = 78
		burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fragment := BoxMesh.new()
		fragment.size = Vector3(0.023, 0.066, 0.022)
		burst.mesh = fragment
		add_child(burst)
		bursts.append(burst)

func play(part: SalvagePart, cut_position: Vector3) -> void:
	var burst := bursts[index]
	index = (index + 1) % bursts.size()
	var normal := part.global_basis.z
	burst.global_position = part.global_position + normal * (part.definition.size.z / 2.0 + 0.03)
	if part.definition.kind == "structure":
		burst.global_position = cut_position
		normal = Vector3.UP
	burst.direction = (normal + Vector3.UP).normalized()
	burst.mesh.material = Geo.material("ffbb52", true)
	burst.scale_amount_max = 1.3
	burst.restart()
	burst.emitting = true
