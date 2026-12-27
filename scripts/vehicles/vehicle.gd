extends "res://scripts/salvage/appliance.gd"

# A vehicle is a list of parts from its own library. It stays where it is placed
# and only its parts are carried.
const Parts := preload("res://data/vehicles/vehicle_parts.tres")

func _library() -> Resource:
	return Parts

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	for entry: Dictionary in parts:
		var spec: Dictionary = catalog[_prefix(instance_id) + entry.key]
		spec.fixed = true
		# The art picks its drawing by this. "module" belongs to the appliance library.
		spec.vehicle_part = spec.module
		spec.erase("module")
		if spec.recovery == "intact":
			# No upgrade is built from these yet.
			spec.no_upgrade = true
