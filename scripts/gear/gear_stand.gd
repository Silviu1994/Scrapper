class_name GearStand
extends Station

# The two hooks on the side of the workshop that one carried tool hangs on. E here hangs it back up,
# or brings it back from anywhere. Local +Z is out from the wall.
const Sol := preload("res://scripts/salvage/washer_casing.gd")

var gear: Gear # Null where the tool is only seen.
var hang := Vector3.ZERO # Where the tool hangs, from here.
var turned := 0.0 # And how far it is turned from the stand's own front.

# Seen but never used: a tool that only hangs there, and nothing to aim at.
func decorate() -> void:
	collision_layer = 0
	var art := Geo.group(self, hang, "Hung" + _word())
	_draw_hung(art)
	Geo.batch_static(art)
	_block(_bulk())

# What hangs there is not walked through, and is still nothing to aim at.
func _block(bulk: AABB) -> void:
	if not bulk.has_volume():
		return
	var body := StaticBody3D.new()
	body.name = "Block"
	add_child(body)
	body.position = bulk.get_center()
	Geo.hitbox(body, bulk.size)

# The room the hung tool and its hooks take, from the stand.
func _bulk() -> AABB:
	return AABB()

func _word() -> String:
	return ""

func _draw_hung(_parent: Node3D) -> void:
	pass

# A dark plate with the tool's name on it.
func _sign(art: Node3D, width: float, height: float) -> void:
	_part(art, Vector3(width, 0.19, 0.1), Vector3(0, height, -0.025), Geo.DARK)
	Geo.label(art, _word().to_upper(), Vector3(0, height, 0.028), 0.1, Geo.PAINT)

# Drawn and made solid in one go, so what is seen can be aimed at.
func _part(art: Node3D, size: Vector3, at: Vector3, color: String) -> void:
	Geo.box(art, size, at, color)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	add_child(shape)
