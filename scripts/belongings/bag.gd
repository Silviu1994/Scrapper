extends Station

# The player's bag, to aim at. Its front looks along local +Z and it rests on its own base.
const Art := preload("res://scripts/belongings/bag_art.gd")

func _init() -> void:
	name = "Bag"
	title = "Your bag"
	var shape := BoxShape3D.new()
	shape.size = Art.SIZE
	var space := CollisionShape3D.new()
	space.shape = shape
	space.position.y = Art.SIZE.y * 0.5
	add_child(space)

func _ready() -> void:
	Art.build(Geo.group(self, Vector3.ZERO, "Art"))
