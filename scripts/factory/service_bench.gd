extends StaticBody3D

# A fixed bench in the yard for taking things apart. It stands in the strip kept
# clear of buildings and devices, so the player can always walk all the way around.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const ID := "service_bench"
const TITLE := "service bench"
const PLACE := Vector3(-4.4, 0, -87.5)
const SIZE := Vector3(1.4, 0.6, 1.0)
const SLAB := 0.07
const LEG := 0.1

func _init() -> void:
	name = "ServiceBench"
	position = PLACE
	# The front faces the ramp.
	rotation.y = PI

func _ready() -> void:
	var under := SIZE.y - SLAB
	# Steel with a rubber mat, so it never looks like a table to take apart.
	Finish.plate(self, Vector3(SIZE.x, SLAB - 0.004, SIZE.z), Vector3(0, SIZE.y - SLAB * 0.5 - 0.002, 0), Finish.STEEL, 0.012)
	Geo.rounded_box(self, Vector3(SIZE.x - 0.12, 0.02, SIZE.z - 0.12), Vector3(0, SIZE.y - 0.01, 0), Geo.RUBBER, 0.008)
	_solid(Vector3(SIZE.x, SLAB, SIZE.z), Vector3(0, SIZE.y - SLAB * 0.5, 0))
	var frame := Geo.group(self, Vector3.ZERO, "Frame")
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var foot := Vector3(x * (SIZE.x * 0.5 - 0.09), 0, z * (SIZE.z * 0.5 - 0.09))
			var leg := Vector3(LEG, under, LEG)
			Finish.plate(frame, leg, foot + Vector3.UP * under * 0.5, Finish.IRON, 0.01)
			_solid(leg, foot + Vector3.UP * under * 0.5)
			Finish.plate(frame, Vector3(0.17, 0.025, 0.17), foot + Vector3.UP * 0.0125, Finish.STEEL, 0.006)
			Finish.plate(frame, Vector3(0.12, SLAB + 0.004, 0.12),
				Vector3(x * (SIZE.x * 0.5 - 0.057), SIZE.y - SLAB * 0.5 - 0.002, z * (SIZE.z * 0.5 - 0.057)), Sol.ORANGE, 0.012)
			Geo.box(frame, Vector3(LEG + 0.006, 0.05, LEG + 0.006), foot + Vector3.UP * 0.1, Sol.ORANGE)
	for side: int in [-1, 1]:
		Finish.plate(frame, Vector3(SIZE.x - 0.28, 0.12, 0.05),
			Vector3(0, under - 0.06, side * (SIZE.z * 0.5 - 0.075)), Finish.CREAM, 0.008)
		Finish.plate(frame, Vector3(0.05, 0.12, SIZE.z - 0.28),
			Vector3(side * (SIZE.x * 0.5 - 0.075), under - 0.06, 0), Finish.CREAM, 0.008)
		# Low braces keep the frame stiff under heavy machines.
		Finish.plate(frame, Vector3(0.05, 0.05, SIZE.z - 0.28),
			Vector3(side * (SIZE.x * 0.5 - 0.09), 0.18, 0), Finish.IRON, 0.008)
	Finish.plate(frame, Vector3(SIZE.x - 0.23, 0.05, 0.05), Vector3(0, 0.18, 0), Finish.IRON, 0.008)
	Geo.label(self, "SERVICE", Vector3(0, under - 0.06, SIZE.z * 0.5 - 0.047), 0.07, Sol.INK)

func _solid(size: Vector3, center: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = center
	add_child(collider)

func top() -> AABB:
	return global_transform * AABB(Vector3(-SIZE.x * 0.5, SIZE.y - SLAB, -SIZE.z * 0.5), Vector3(SIZE.x, SLAB, SIZE.z))
