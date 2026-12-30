extends "res://scripts/salvage/appliance.gd"

# A vehicle is a list of parts from its own library. It stays where it is placed
# and only its parts are carried.
const Parts := preload("res://data/vehicles/vehicle_parts.tres")

## What a lift's messages call it.
@export var word := "car"
## The height of its belly over the ground, wheels and feet aside. A lift raises it by what this is short of its clearance.
@export var belly := 0.0
## Where a lift's arms carry it, at the underside: two on the left (+X), two on the right.
@export var lift_points := PackedVector3Array()
## Too big to work on everywhere from the ground: a fastener high over the player's feet is out of reach.
@export var high_work := false

func _library() -> Resource:
	return Parts

# A sized component of the appliance library, such as a pump, is drawn here by its own name and needs
# no steel seats from the appliance frame.
func _component(id: String) -> Dictionary:
	var part := super(id)
	part.erase("units")
	return part

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	for entry: Dictionary in parts:
		var spec: Dictionary = catalog[_prefix(instance_id) + entry.key]
		spec.fixed = true
		spec.high_work = high_work
		# What a lift's arms hold.
		spec.carried = entry.get("carried", false)
		# What the aim card says, where its usual line would be wrong.
		if entry.has("hint"):
			spec.hint = entry.hint
		# A load hung from below: its bolts go through the other face.
		if entry.has("under_seat"):
			spec.seat_depth = entry.under_seat
		# The right hand twin of a part whose bolts are all towards one end.
		if entry.get("mirrored", false):
			var points: PackedVector2Array = spec.points.duplicate()
			for i in points.size():
				points[i].x = -points[i].x
			spec.points = points
		# The art picks its drawing by this. "module" belongs to the appliance library.
		spec.vehicle_part = spec.module
		spec.erase("module")
