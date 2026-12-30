class_name WheelSeat
extends Station

# The driver's seat and its wheel, to aim at: E sits down there. It holds where a sitter looks from
# and where they get up to, all in the cab's own coordinates.
const Layout := preload("res://scripts/factory/truck_layout.gd")
const Cabin := preload("res://scripts/factory/cabin.gd")
const SEAT := Vector3(0.74, 0, Layout.CAB_DEPTH - 1.71)
const EYE := Vector3(0.74, 1.68, SEAT.z - 0.12)
const PITCH := -13.0 # Degrees down, over the wheel.
const YAW := 20.0 # Turned off the road, away from the screen, so the road stays in the free part.
## Beside the seat on the aisle, behind it, and towards the door. The first with room is taken.
const STANDS: Array[Vector3] = [Vector3(0.05, 0, SEAT.z), Vector3(SEAT.x, 0, SEAT.z - 0.75),
	Vector3(0.05, 0, SEAT.z - 0.6), Vector3(1.55, 0, SEAT.z - 0.1)]

func _init() -> void:
	name = "Wheel"
	title = "Driver's seat"
	# Close round the seat and round the wheel, just proud of what is drawn.
	# The seat in two, its pan and its back, so that the ID badge beyond is aimed at over the cushion.
	for box: AABB in [AABB(Vector3(SEAT.x - 0.28, 0.3, SEAT.z - 0.36), Vector3(0.56, 0.24, 0.64)),
			AABB(Vector3(SEAT.x - 0.28, 0.54, SEAT.z - 0.36), Vector3(0.56, 0.76, 0.18)),
			AABB(Vector3(SEAT.x - 0.26, 0.94, Layout.CAB_DEPTH - 1.4), Vector3(0.52, 0.52, 0.22))]:
		var shape := BoxShape3D.new()
		shape.size = box.size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = box.get_center()
		add_child(collider)

# The dash's own screen would show half behind the road computer, so it is put away for the sitter.
func show_dash_screen(shown: bool) -> void:
	(get_parent().get_node(Cabin.DASH_SCREEN) as Node3D).visible = shown

# The view from the seat, as a camera stands.
func view() -> Transform3D:
	var cab := get_parent() as Node3D
	# A camera looks along -Z and the cab's nose is at +Z.
	var turned := Basis(Vector3.UP, PI - deg_to_rad(YAW)) * Basis(Vector3.RIGHT, deg_to_rad(PITCH))
	return cab.global_transform * Transform3D(turned, EYE)

# Where this capsule has room to get up to, with its feet there. INF: nowhere beside the seat.
func room_to_stand(shape: CapsuleShape3D, mask: int, exclude: Array[RID]) -> Vector3:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = mask
	query.exclude = exclude
	for spot: Vector3 in STANDS:
		var feet: Vector3 = (get_parent() as Node3D).to_global(spot + Vector3.UP * 0.02)
		query.transform.origin = feet + Vector3.UP * shape.height * 0.5
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return feet
	return Vector3.INF
