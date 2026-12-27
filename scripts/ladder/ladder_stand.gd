extends Station

# The ladder's hooks by the workshop. E here hangs it back up, or brings it back from anywhere.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const PLACE := Vector3(-4.4, 0, -91.5) # Across the ramp from the service bench.

func _ready() -> void:
	title = "ladder hooks"
	name = "LadderStand"
	position = PLACE
	# The front faces the ramp side of the yard.
	rotation.y = PI / 2
	var art := Geo.group(self, Vector3.ZERO, "Art")
	for side: int in [-1, 1]:
		var x := side * 0.42
		_part(art, Vector3(0.08, 1.7, 0.08), Vector3(x, 0.85, -0.2), Geo.STEEL)
		_part(art, Vector3(0.2, 0.03, 0.34), Vector3(x, 0.015, -0.16), Geo.DARK)
		# The hooks carry it by the rails.
		_part(art, Vector3(0.06, 0.05, 0.3), Vector3(side * 0.36, 1.36, -0.08), Sol.ORANGE)
		_part(art, Vector3(0.06, 0.12, 0.04), Vector3(side * 0.36, 1.41, 0.06), Sol.ORANGE)
	_part(art, Vector3(0.92, 0.2, 0.05), Vector3(0, 1.66, -0.2), Geo.DARK)
	Geo.label(art, "LADDER", Vector3(0, 1.66, -0.168), 0.1, Geo.PAINT)
	Geo.batch_static(art)

func _part(art: Node3D, size: Vector3, at: Vector3, color: String) -> void:
	Geo.box(art, size, at, color)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	add_child(shape)
