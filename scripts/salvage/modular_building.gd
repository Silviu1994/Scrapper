class_name ModularBuilding
extends ModularObject

## Large shells share the normal joint and composition rules. Unlike a small
## appliance, each wall needs a local drop zone and may expose the interior.
@export var paint := "49777b"
@export var bay_number := "01"
var footprint := Vector2.ZERO
var spacing := BuildingModules.CELL
var entry_center := Vector3.ZERO
var stair_opening := Vector2.ZERO
var style := ""
var custom_shell_kinds := PackedStringArray()
var entries: Array[Vector3] = []
var tile_centers: Array[Vector3] = []
var furnishing: BuildingPreset
var furniture_center := Vector3.ZERO

func _prefix(instance_id: String) -> String:
	# Keep the original First Block save and map IDs.
	return instance_id + "_"

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float, hall := "") -> void:
	super.mount(catalog, instance_id, origin, yaw, hall)
	var plan := {"pose": Transform3D(Basis(Vector3.UP, yaw), origin), "size": footprint, "entry": entry_center, "spacing": spacing}
	if tile_centers:
		plan.tiles = tile_centers
	plan.entries = entries
	if style == "shutter_hall":
		plan.shutter = true
	if stair_opening != Vector2.ZERO:
		plan.stair_opening = stair_opening
	for entry: Dictionary in parts:
		var spec: Dictionary = catalog[_prefix(instance_id) + entry.key]
		spec.paint = paint
		spec.bay = bay_number
		spec.style = style
		spec.sign = title.to_upper()
		spec.large_fasteners = entry.kind in ["door", "wall", "roof", "beam", "rail", "machine", "floor", "stairs"]
		spec.drop_at_joint = entry.kind in ["wall", "roof", "rail"]
		if entry.get("connection") == "steel":
			spec.art = preload("res://scripts/salvage/steel_art.gd")
			spec.ground = entry.get("ground", false)
		if entry.has("pitch"):
			spec.art = preload("res://scripts/salvage/frame_stair_art.gd")
			spec.pitch = entry.pitch
		if footprint != Vector2.ZERO:
			spec.footprint = plan
			if entry.has("frame_slot"):
				spec.frame_slot = entry.frame_slot
				if entry.kind == "door":
					spec.right_hinge = entry.right_hinge
				if entry.kind == "roof":
					spec.quadrant = entry.quadrant
			if entry.has("sheet"):
				spec.sheet = entry.sheet
			if entry.has("shelf_rows"):
				spec.shelf_rows = entry.shelf_rows
			if entry.get("upper", false):
				spec.upper = true
			if entry.get("partition", false):
				spec.partition = true
			if entry.get("interior_post", false):
				spec.interior_post = true
			if entry.has("fitting"):
				spec.fitting = entry.fitting
				if entry.has("art_size"):
					spec.art_size = entry.art_size
			spec.edge = entry.get("edge", "")
			spec.index = entry.get("index", 0)
			spec.entrance = entry.get("entrance", false)
		if style == "shutter_hall" and spec.large_fasteners and not entry.has("opening") and entry.kind not in custom_shell_kinds:
			spec.use_hall_shell = true
		if entry.has("stack_height"):
			spec.stack_height = entry.stack_height
		if entry.get("clerestory", false):
			spec.clerestory = true
		if entry.has("shutter_paint"):
			spec.shutter_paint = entry.shutter_paint
		if entry.has("machine_model"):
			spec.machine_model = entry.machine_model
		if (entry.kind in ["door", "wall", "roof"] or entry.get("opens_hall", false)) and not spec.has("partition"):
			spec.enclosure = instance_id
		if entry.has("opening"):
			var opening: Vector2 = entry.opening
			var height: float = entry.opening_y
			assert(opening.x > 0 and opening.x < spec.size.x and opening.y > 0 and opening.y + 2 * absf(height) < spec.size.y)
			spec.opening = opening
			spec.opening_y = height
		# Roof bolts sit at the front eave, several metres from the hall origin.
		var face: Vector3 = spec.center + spec.approach * spec.size.z * 0.5
		face.y = origin.y + (BuildingModules.HEIGHT if spec.get("upper", false) else 0.0)
		var outward: Vector3 = spec.approach
		if spec.kind == "rail" and spec.get("frame_slot", "").begins_with("stairs_"):
			# Send sloped supports out into the yard at ground level.
			spec.drop_at_joint = false
		elif spec.kind == "rail":
			outward = spec.basis.y
		elif entry.has("quadrant"):
			# Drop a detached plate inside the bay, clear of the perimeter.
			outward = plan.pose.basis.z * (1 if entry.quadrant.y % 2 == 0 else -1)
		if spec.kind == "floor":
			face = plan.pose * Vector3(0, 0, spec.points[0].y)
			outward = -plan.pose.basis.z
		spec.drop_origin = face
		spec.release = face + outward * release_radius
		if spec.kind == "shelf":
			# Start the clearance ray inside both runs of low shelves at a
			# corner, even if the released shelf is on a higher row.
			var local: Vector3 = plan.pose.affine_inverse() * face
			var limit := footprint * 0.5 - Vector2.ONE * 0.78
			local.x = clampf(local.x, -limit.x, limit.x)
			local.z = clampf(local.z, -limit.y, limit.y)
			spec.drop_origin = plan.pose * local
	if furnishing:
		# The open bays do not need the visibility gate of a closed hall.
		var id := instance_id + "_" + furnishing.furniture_key
		furnishing.furniture.mount(catalog, id, plan.pose * furniture_center, yaw + deg_to_rad(furnishing.yaw_degrees))
		for item: Dictionary in furnishing.furniture.parts:
			catalog[id + "/" + item.key].furnished_by = instance_id
