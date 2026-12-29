extends GearStand

# The picture's little wooden shelf beside the radio's. Local +Z is out from the wall.
const Sizes := preload("res://scripts/gear/picture_art.gd")
const WOOD := "925635"
const BACK := -0.295 # The wall.

func _ready() -> void:
	title = "picture shelf"
	name = "PictureStand"
	rotation.y = -PI * 0.5
	turned = deg_to_rad(-24) # The picture is angled towards the door.
	var art := Geo.group(self, Vector3.ZERO, "Art")
	var top := -Sizes.SIZE.y * 0.5
	_part(art, Vector3(0.3, 0.022, 0.05 - BACK), Vector3(0, top - 0.011, (BACK + 0.05) * 0.5), WOOD)
	for side: int in [-1, 1]:
		Geo.box(art, Vector3(0.022, 0.12, 0.022), Vector3(side * 0.11, top - 0.08, BACK + 0.011), Geo.DARK)
		Geo.box(art, Vector3(0.018, 0.018, 0.2), Vector3(side * 0.11, top - 0.074, BACK + 0.085), Geo.DARK, false, Vector3(-36, 0, 0))
	Geo.batch_static(art)
	# Something to aim at while it is away, inside the picture's own box while it is there.
	var box := BoxShape3D.new()
	box.size = Vector3(0.12, 0.1, 0.02)
	var space := CollisionShape3D.new()
	space.shape = box
	space.position.z = -0.015
	add_child(space)

func _word() -> String:
	return "Picture"
