class_name ModularBuilding
extends ModularObject

## Large shells share the normal joint and composition rules. Unlike a small
## appliance, each part needs a local drop zone.
@export var paint := "49777b"
var footprint := Vector2.ZERO
var house_surfaces := false

func _prefix(instance_id: String) -> String:
	return instance_id + "_"

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	var plan := {"pose": Transform3D(Basis(Vector3.UP, yaw), origin), "size": footprint}
	for entry: Dictionary in parts:
		var spec: Dictionary = catalog[_prefix(instance_id) + entry.key]
		spec.paint = paint
		spec.sign = title.to_upper()
		spec.large_fasteners = entry.kind in ["door", "wall", "roof", "beam", "rail"] and not entry.has("hardware")
		spec.drop_at_joint = entry.kind in ["wall", "roof", "rail"]
		spec.footprint = plan
		if house_surfaces:
			if entry.kind in ["wall", "lining", "siding"]:
				spec.house_surface = 1
			elif entry.kind in ["roof", "slope", "ridge"] or entry.key.begins_with("porch_roof_"):
				spec.house_surface = 2
		if entry.get("connection") == "steel":
			spec.art = preload("res://scripts/salvage/steel_art.gd")
			spec.ground = entry.get("ground", false)
		if entry.has("art"):
			spec.art = entry.art
		if entry.has("under"):
			spec.under = _prefix(instance_id) + entry.under
		if entry.has("behind"):
			spec.behind = _prefix(instance_id) + entry.behind
			spec.spans = entry.spans
		for field: String in ["inner_cover", "outer_sheets"]:
			if entry.has(field):
				spec[field] = entry[field].map(func(key: String) -> String: return _prefix(instance_id) + key)
		if entry.has("seat_depth"):
			spec.seat_depth = entry.seat_depth
		if entry.has("hardware"):
			spec.hardware = entry.hardware
		if entry.has("pitch"):
			spec.art = preload("res://scripts/salvage/frame_stair_art.gd")
			spec.pitch = entry.pitch
		for field: String in ["frame_slot", "right_hinge", "quadrant", "sheet", "edge", "index",
				"two_sided", "inner_door", "ceiling", "post_cover",
				"gabled", "flat_support", "batten_at", "seat", "top", "half", "hint", "ends", "socket_depth", "finish",
				"deck", "cleats", "at_wall", "ribs", "casings",
				"exterior_door", "house_hinge", "door_clear", "leaf_base", "leaf_height"]:
			if entry.has(field):
				spec[field] = entry[field]
		# Roof bolts sit at the front eave, several metres from the frame origin.
		var face: Vector3 = spec.center + spec.approach * spec.size.z * 0.5
		face.y = origin.y
		var outward: Vector3 = spec.approach
		if spec.kind == "rail" and spec.get("frame_slot", "").begins_with("stairs_"):
			# Send sloped supports out into the yard at ground level.
			spec.drop_at_joint = false
		elif spec.kind == "rail":
			outward = spec.basis.y
		elif entry.has("quadrant"):
			# Drop a detached plate inside the bay, clear of the perimeter.
			outward = plan.pose.basis.z * (1 if entry.quadrant.y % 2 == 0 else -1)
		spec.drop_origin = face
		spec.release = face + outward * release_radius
