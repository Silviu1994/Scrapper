class_name ModularObject
extends Resource

const WorkshopSlots := preload("res://scripts/factory/workshop_slots.gd")

## Immutable object recipe. Every placement expands into ordinary ScrapComponent
## mounts. The namespaced IDs identify each part and its progress.
@export var title: String
@export_enum("washer", "dryer", "dishwasher", "oven", "countertop_oven", "refrigerator", "microwave",
		"building", "furniture", "television", "water_heater",
		"chest_freezer", "air_conditioner", "boiler", "vehicle", "home_battery",
		"air_compressor", "distribution_cabinet", "water_pump") var map_symbol := "washer"
@export var art: Script
## Use the same parts with or without salvage wear.
@export var weathered := true
@export var parts: Array[Dictionary]
@export var panel_inset := 0.095
## How far from the middle the screws stand on the front, the back and the lid rims, so each
## corner of a cabinet reads as one straight line. 0 leaves every panel to its own inset.
@export var screw_line := 0.0
@export var release_radius := 1.45

func _corners(size: Vector3, inset: float) -> PackedVector2Array:
	var half := Vector2(size.x, size.y) * 0.5 - Vector2.ONE * inset
	return PackedVector2Array([
		Vector2(-half.x, half.y), half, Vector2(half.x, -half.y), -half
	])

func _prefix(instance_id: String) -> String:
	return instance_id + "/"

# Fit resized meshes once, leaving the shell free to rotate when packed.
static func art_root(shell: Node3D, spec: Dictionary) -> Node3D:
	if not spec.has("source_size"):
		return shell
	var body := Geo.group(shell, Vector3.ZERO, "Body")
	body.scale = spec.size / spec.source_size
	return body

# The face and its collider must leave exactly the same space for the tool.
static func opening_sections(size: Vector3, opening: Vector2, height: float, offset_x := 0.0) -> Array[AABB]:
	var sections: Array[AABB] = []
	var width := (size.x - opening.x) * 0.5
	for side: int in [-1, 1]:
		var band := (size.y - opening.y) * 0.5 - side * height
		var edge := Vector3(size.x, band, size.z)
		var jamb := Vector3(width - side * offset_x, opening.y, size.z)
		sections.append(AABB(Vector3(0, side * (size.y - band) * 0.5, 0) - edge * 0.5, edge))
		sections.append(AABB(Vector3(side * (size.x - jamb.x) * 0.5, height, 0) - jamb * 0.5, jamb))
	return sections

# Placement previews and mounted components use the same authored geometry.
static func build_art(shell: Node3D, spec: Dictionary) -> Node3D:
	var body := art_root(shell, spec)
	_build_art(body, spec)
	if not spec.get("weathered", true):
		Geo.clean_salvage_finish(body)
	elif spec.get("map_symbol", "") == "furniture":
		Geo.soil_furniture(body, spec)
	elif spec.has("house_surface"):
		Geo.soil_house_surface(body, spec)
	return body

static func _build_art(body: Node3D, spec: Dictionary) -> void:
	if spec.kind == "panel" and spec.has("opening"):
		if spec.art.has_method("build_opening"):
			spec.art.build_opening(body, spec)
			return
		for section in opening_sections(spec.size, spec.opening, spec.opening_y, spec.get("opening_x", 0.0)):
			Geo.box(body, section.size, section.get_center(), spec.get("paint", Geo.STEEL))
		if spec.art.has_method("opening_trim"):
			spec.art.opening_trim(body, spec)
		return
	var recipe := spec
	if spec.has("source_size"):
		recipe = spec.duplicate()
		recipe.size = spec.source_size
		recipe.points = spec.source_points
	spec.art.build(body, recipe)

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	assert(not instance_id.is_empty() and not instance_id.contains("/"))
	assert(art and not parts.is_empty() and not title.is_empty())
	var root := Transform3D(Basis(Vector3.UP, yaw), origin)
	var prefix := _prefix(instance_id)
	for entry: Dictionary in parts:
		var id: String = prefix + entry.key
		assert(not catalog.has(id) and not entry.key.is_empty() and not entry.key.contains("/"), "Invalid mount " + id)
		var required: Array[String] = []
		for local_id: String in entry.get("requires", []):
			# Earlier entries only. This also keeps dependencies local to this instance.
			assert(catalog.has(prefix + local_id), "Unknown prerequisite for " + id)
			required.append(prefix + local_id)
		var size: Vector3 = entry.size
		var angles: Vector3 = entry.get("rotation", Vector3.ZERO)
		var pose := root * Transform3D(Basis.from_euler(angles * (PI / 180.0)), entry.center)
		var points: PackedVector2Array = entry.get("points", PackedVector2Array())
		var panel: bool = entry.kind in ["panel", "wall"]
		if panel:
			if points.is_empty():
				var inset: float = entry.get("inset", panel_inset)
				assert(inset > 0 and minf(size.x, size.y) > 2 * inset, id)
				points = _corners(size, inset)
			# Centred panels and lids that run across the cabinet, not its sides.
			# One too narrow to reach the line keeps its own corners.
			if (screw_line > 0 and screw_line < size.x / 2 and is_zero_approx(entry.center.x)
					and absf(pose.basis.x.dot(root.basis.x)) > 0.9):
				for i in points.size():
					points[i].x = signf(points[i].x) * screw_line
			assert(points.size() == 4 or (entry.has("panel") and points.size() == 2), id)
		# A frame that stays has nothing to undo, and is not lifted either.
		assert(points.is_empty() == (entry.get("freestanding", false) or entry.get("stays", false)) and size[size.min_axis_index()] > 0.0, id)
		assert(not entry.has("connections") or entry.connections.size() == points.size(), id)
		var connections: Array[String] = []
		for i in points.size():
			assert(absf(points[i].x) <= size.x / 2 and absf(points[i].y) <= size.y / 2, id)
			var joint: String = entry.connections[i] if entry.has("connections") else entry.connection
			assert(joint in ["bolt", "screw", "steel"], "Unknown fastener on " + id)
			assert(not panel or joint == ("bolt" if entry.has("sheet") else "screw"), id)
			connections.append(joint)
		var metal: int = entry.get("scrap", 0)
		var electronics: int = entry.get("electronics", 0)
		var material: String = entry.get("material", "metal")
		if entry.kind == "board":
			assert(material == "metal" and metal == 0 and electronics > 0, id)
		elif material != "metal":
			assert(material in ["wood", "fabric", "ceramic", "glass", "rubber"] and metal == 0 and electronics == 0, id)
		else:
			assert(metal > 0 and electronics >= 0 and (entry.kind != "motor" or electronics == 0), id)
		var outward := pose.basis.z.slide(Vector3.UP)
		if outward.length_squared() < 0.01:
			outward = root.basis.z
		catalog[id] = {
			"object_id": instance_id, "object_title": title, "map_symbol": map_symbol,
			"origin": origin, "object_basis": root.basis, "art": art, "weathered": entry.get("weathered", weathered),
			"key": entry.key, "title": entry.title, "kind": entry.kind,
			"center": pose.origin, "basis": pose.basis, "size": size, "approach": pose.basis.z,
			"release": origin + outward.normalized() * release_radius,
			"requires": required, "points": points, "bolts": points.size(), "connections": connections,
			"metal": metal, "electronics": electronics,
		}
		var spec: Dictionary = catalog[id]
		if entry.has("material"):
			spec.material = material
		if entry.get("edge_screws", false):
			spec.edge_screws = true
		if entry.has("seat_depth"):
			# Fasteners recessed behind the front of the part.
			spec.seat_depth = entry.seat_depth
		if entry.has("module"):
			spec.module = entry.module
			spec.recovery = entry.recovery
		if entry.has("scrap_yield"):
			spec.scrap_yield = int(entry.scrap_yield)
		if WorkshopSlots.accepts(spec):
			var fitted := WorkshopSlots.standard_size(spec)
			if not fitted.is_equal_approx(size):
				# Keep the original art recipe and move sockets with the resized face.
				spec.source_size = size
				spec.size = fitted
				spec.source_points = points
				var sockets := points.duplicate()
				var stretch := Vector2(fitted.x / size.x, fitted.y / size.y)
				for i in sockets.size():
					sockets[i] *= stretch
				spec.points = sockets
		if entry.get("freestanding", false):
			catalog[id].freestanding = true
		if entry.get("stays", false):
			spec.stays = true
		if entry.has("porthole"):
			catalog[id].porthole = entry.porthole
		if entry.has("opening"):
			var opening: Vector2 = entry.opening
			var height: float = entry.get("opening_y", 0.0)
			var offset_x: float = entry.get("opening_x", 0.0)
			assert(not entry.has("porthole") and opening.x > 0 and opening.y > 0
				and opening.x + 2.0 * absf(offset_x) < size.x and opening.y + 2.0 * absf(height) < size.y, id)
			spec.opening_x = offset_x
			spec.opening = opening
			spec.opening_y = height
			if entry.has("paint"):
				spec.paint = entry.paint
