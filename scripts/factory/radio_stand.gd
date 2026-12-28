extends GearStand

# The radio's shelf on the cab's house side. It stays when the radio is away. E here puts the radio
# back, or brings it back from anywhere. Local +Z is out from the wall.
# The place over the plate where the radio stands, to aim at when it is empty. Just inside the
# radio's own box, so that the radio is what is aimed at while it is there.
const PLACE := Vector3(0.8, 0.42, 0.3)

func _ready() -> void:
	title = "radio shelf"
	name = "RadioStand"
	rotation.y = PI * 0.5
	var art := Geo.group(self, Vector3.ZERO, "Art")
	_part(art, Vector3(1.02, 0.046, 0.66), Vector3(0, -0.267, -0.09), Geo.STEEL)
	Geo.box(art, Vector3(1.024, 0.019, 0.012), Vector3(0, -0.26, 0.24), Sol.ORANGE)
	for side: int in [-1, 1]:
		var x := side * 0.327
		Geo.box(art, Vector3(0.102, 0.48, 0.036), Vector3(x, -0.35, -0.343), Geo.DARK)
		Geo.box(art, Vector3(0.058, 0.052, 0.59), Vector3(x, -0.425, -0.132), Geo.STEEL, false, Vector3(-28, 0, 0))
		Geo.drum(art, 0.023, 0.014, Vector3(x, -0.16, -0.32), Geo.EDGE, Vector3(90, 0, 0), 6)
	Geo.batch_static(art)
	var box := BoxShape3D.new()
	box.size = PLACE
	var space := CollisionShape3D.new()
	space.shape = box
	add_child(space)

func _word() -> String:
	return "Radio"
