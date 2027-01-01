extends GearStand

# The one place of one of the player's things, to aim at only while that thing is in the hands.
func _init() -> void:
	name = "BelongingSpot"
	title = "its place"
	collision_layer = 0

func fit(box: AABB) -> void:
	var shape := BoxShape3D.new()
	shape.size = box.size
	var space := CollisionShape3D.new()
	space.shape = shape
	space.position = box.get_center()
	add_child(space)
