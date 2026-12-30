extends ModularObject

const Library := preload("res://data/objects/standard_components.tres")
const PanelLibrary := preload("res://data/objects/standard_panels.tres")
const ModuleArt := preload("res://scripts/salvage/device_module_art.gd")

# Vehicles keep their own library.
func _library() -> Resource:
	return Library

func _component(id: String) -> Dictionary:
	return _library().component(id)

# Resolve once, so placement, previews, physics and salvage see the same sizes.
@export var assembly: Array[Dictionary]:
	set(value):
		assembly = value
		parts = []
		for entry: Dictionary in assembly:
			var part := entry.duplicate(true)
			if entry.has("panel"):
				part = PanelLibrary.panel(entry.panel)
				part.merge(entry, true)
				if not entry.has("scrap_yield"):
					part.scrap_yield = PanelLibrary.scrap_for(part)
			if entry.has("module"):
				part.merge(_component(entry.module), true)
				# A purpose-built housing can keep the shared module's recovery and
				# hardware while supplying its own size, feet and integral mounting seats.
				if entry.get("custom_mount", false):
					part.size = entry.size
					part.points = entry.points
					part.erase("units")
			parts.append(part)
		# The final entry is the supporting frame. A new component always
		# locks it, even if a designer adds that component to an existing recipe.
		# A last entry that is one of a pair of supports keeps its own list.
		if parts.back().get("own_requires", false):
			return
		var supported: Array[String] = []
		for i in range(parts.size() - 1):
			supported.append(parts[i].key)
		parts.back().requires = supported

## The fasteners sit underneath, so the player turns the whole object over first.
@export var undone_from_below := false
## Screws through the back posts leave holes in the frame.
@export var holes_in_frame := false

# A variant shares the service points of an existing appliance. Replace only
# the changed entries before expanding modules and building the frame lock.
@export var variant: Dictionary:
	set(value):
		variant = value
		if value.is_empty():
			return
		var entries: Array[Dictionary] = []
		for source: Dictionary in value.template.assembly:
			var changes: Variant = value.parts.get(source.key, {})
			if changes == null:
				continue
			var entry := source.duplicate(true)
			entry.merge(changes, true)
			entries.append(entry)
		assembly = entries

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	var prefix := _prefix(instance_id)
	var frame: Dictionary = catalog[prefix + parts.back().key]
	var frame_pose := Transform3D(frame.basis, frame.center)
	if not frame.has("module"):
		frame.brackets = []
	for entry: Dictionary in parts:
		var spec: Dictionary = catalog[prefix + entry.key]
		if entry.get("custom_mount", false):
			# A kept one is made from this recipe again.
			spec.made_for = resource_path.get_file().get_basename()
		if spec.bolts > 0:
			spec.hardware = _library().hardware[entry.connection]
		# One part can be screwed from below on its own, marked "from_below".
		if undone_from_below or entry.get("from_below", false):
			spec.underside = true
		if spec.bolts > 0 and (undone_from_below or holes_in_frame) and not entry.has("edge_screws"):
			# The empty holes show on the piece the screws went into.
			var local := frame_pose.affine_inverse() * Transform3D(spec.basis, spec.center)
			frame.holes = Array(spec.points).map(func(point: Vector2) -> Vector3:
				return local * Vector3(point.x, point.y, ScrapComponent.seat_plane(spec)))
		if spec.get("edge_screws", false):
			# Rim screws go through a lid into tabs on the frame, or through the
			# frame's side rails into a seat. "rim" is where the heads sit.
			spec.rim = entry.get("rim", spec.size.y * 0.5)
			var local := frame_pose.affine_inverse() * Transform3D(spec.basis, spec.center)
			frame.lid_tabs = Array(spec.points).map(func(point: Vector2) -> Dictionary:
				var side := signf(point.y)
				return {"rim": local * Vector3(point.x, side * spec.rim, 0),
					"out": local.basis * Vector3(0, side, 0), "height": spec.size.z})
		# What the card says instead of "Aim at a fastener", where they are out of sight.
		if entry.has("hint"):
			spec.hint = entry.hint
		if entry.has("units"):
			spec.module = entry.module
			spec.art = ModuleArt
			if map_symbol in ["washer", "dryer"] and spec.module == "motor":
				# Clock and flatten the mounting pattern to clear the tub and base sill.
				var points: PackedVector2Array = spec.points.duplicate()
				for i in points.size():
					points[i] = points[i].rotated(deg_to_rad(40.0)) * Vector2(1.0, 0.72)
				spec.points = points
			if map_symbol == "washer" and spec.module == "generic_pump":
				# The front cradle and tub flank the pump's narrow service slot.
				var points: PackedVector2Array = spec.points.duplicate()
				for i in points.size():
					points[i] = Vector2(-0.024, points[i].x)
				spec.points = points
			# The bracket stays under the frame node when the load is packed.
			var pose := frame_pose.affine_inverse() * Transform3D(spec.basis, spec.center)
			var seat: float = -spec.size.z * 0.5
			if spec.module == "drum":
				if map_symbol in ["washer", "dryer"]:
					frame.cradle = art.washer_drum_cradle(pose.origin, spec.size, frame.size.y * 0.5)
					var motor: Dictionary = catalog[prefix + "motor"]
					spec.drive_offset = spec.basis.inverse() * (motor.center - spec.center)
				else:
					frame.cradle = art.drum_cradle(pose.origin, spec.size, frame.size.y * 0.5)
				seat = spec.size.z * 0.5 - ModuleArt.DRUM_EAR_DEPTH
			frame.brackets.append({"module": spec.module, "pose": pose.translated_local(Vector3.BACK * seat),
				"points": spec.points})
