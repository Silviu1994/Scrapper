extends RefCounted

const Devices := preload("res://scripts/salvage/device_catalog.gd")
const Surface := preload("res://scripts/player/support_surface.gd")
const DEVICE_GRID := 0.1
const COMPONENT_GRID := WorkshopRack.Slots.UNIT
const EPSILON := 0.0001

var shelf_id := ""
var hint := ""
var turn := Basis.IDENTITY
var _held := ""
# Just taken: a part with a front is turned to show it, once.
var _fresh := false
var _marker: Node3D
var _edge := StandardMaterial3D.new()

func sync(held: String) -> void:
	shelf_id = ""
	hint = ""
	if is_instance_valid(_marker):
		_marker.hide()
		if held != _held:
			_marker.queue_free()
			_marker = null
	if held != _held:
		turn = Basis.IDENTITY
		_held = held
		_fresh = true

func aim(town: ScrapTown, eyes: Camera3D, reach: float, hit: Dictionary) -> Vector3:
	var whole := not town.line.held_device.is_empty()
	var bounds := town.device.bounds
	var facing := town.device.orientation
	var part := town.parts.get(_held) as ScrapComponent
	var loose := part != null and ScrapLine.device_part(part.data)
	if loose:
		var size := part.loose_size()
		bounds = AABB(-size * 0.5, size)
		if _fresh:
			_fresh = false
			_show_front(part.data, town.player)
		facing = turn
		town.device.align_load(town, facing, bounds)
	var shelf := hit.get("collider") as ScrapComponent
	if (whole or loose) and Surface.under(hit):
		return _on_object(town, eyes, reach, hit, bounds, facing, whole)
	if not shelf or shelf.data.kind != "shelf" or not shelf.data.has("storage"):
		return Vector3.INF
	shelf_id = shelf.id
	if not whole and not loose:
		hint = "Shelf   /   Appliances and device parts only"
		return Vector3.INF

	var half: Vector3 = shelf.data.size * 0.5
	var box := Transform3D(shelf.global_basis.inverse() * facing, Vector3.ZERO) * bounds
	var hit_local := shelf.to_local(hit.position)
	# Snap loose parts by their footprint so odd and even widths share edges.
	# Whole appliances keep their existing centre grid.
	# Aiming at the thin front lip centers small parts in depth.
	if absf(hit_local.z) >= half.z - 0.001:
		hit_local.z = 0
	var grid := COMPONENT_GRID if loose else DEVICE_GRID
	var offset := -half - box.position if loose else Vector3.ZERO
	var lower := ((-half - box.position - offset - Vector3.ONE * EPSILON) / grid).ceil() * grid + offset
	var upper := ((half - box.end - offset + Vector3.ONE * EPSILON) / grid).floor() * grid + offset
	var local := Vector3(0, half.y - box.position.y, 0)
	if lower.x <= upper.x:
		local.x = clampf(snappedf(hit_local.x - offset.x, grid) + offset.x, lower.x, upper.x)
	if lower.z <= upper.z:
		local.z = clampf(snappedf(hit_local.z - offset.z, grid) + offset.z, lower.z, upper.z)
	var point := shelf.to_global(local)
	var pose := Transform3D(facing, point)
	if shelf.packed or shelf.id in town.line.bolts:
		hint = "Shelf   /   Needs a fully secured plate"
	elif hit.normal.y < -0.5:
		hint = "Aim at the shelf edge or top"
	elif lower.x > upper.x or lower.z > upper.z:
		hint = "Shelf   /   Does not fit"
	elif not ScrapLine.valid_drop(point) or eyes.global_position.distance_to(point) > reach:
		hint = "Shelf   /   Move closer"
	elif not _clear(shelf, pose, bounds):
		hint = "Shelf   /   Clear more space"
	return _finish(town, pose, bounds, whole, "shelf   /   %s grid" % ("1 U" if loose else "10 cm"))

# The quarter turn that brings the part's front closest to the player.
func _show_front(spec: Dictionary, player: Node3D) -> void:
	if not spec.art.has_method("front"):
		return
	var front: Vector3 = spec.art.front(spec)
	if front:
		var angle := front.signed_angle_to(player.global_basis.z, Vector3.UP)
		turn = Basis(Vector3.UP, snappedf(angle, PI / 2))

# The worktable, or the flat top of an appliance or a table.
func _on_object(town: ScrapTown, eyes: Camera3D, reach: float, hit: Dictionary, bounds: AABB, facing: Basis, whole: bool) -> Vector3:
	var base := hit.collider as CollisionObject3D
	var part := base as ScrapComponent
	shelf_id = part.id if part else Worktable.ID
	var spot := Surface.place(base, hit.position, facing, bounds, DEVICE_GRID if whole else COMPONENT_GRID)
	var pose := Transform3D(facing, spot.point)
	if part and part.id in town.line.bolts:
		hint = part.data.title + "   /   Loose, find a firm surface"
	elif not spot.fits:
		hint = "Too big for this surface"
	elif not ScrapLine.valid_drop(spot.point) or eyes.global_position.distance_to(hit.position) > reach:
		hint = "Move closer"
	elif not _clear(base, pose, bounds):
		hint = "Clear more space on top"
	return _finish(town, pose, bounds, whole, part.data.object_title.to_lower() if part else Worktable.ID)

func _finish(town: ScrapTown, pose: Transform3D, bounds: AABB, whole: bool, place: String) -> Vector3:
	var point := pose.origin
	var valid := hint.is_empty()
	if whole:
		town.device.preview(point, valid, false)
	else:
		if not is_instance_valid(_marker):
			_marker = Geo.group(town, Vector3.ZERO, "PartFootprint")
			_edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			Devices.draw_footprint(_marker, bounds, _edge)
		_marker.global_transform = pose.translated_local(Vector3.UP * bounds.position.y)
		_edge.albedo_color = Color("71f4d0") if valid else Color("ff6754")
		_marker.show()
	if valid:
		hint = "Place on " + place
		return point
	return Vector3.INF

func _clear(shelf: CollisionObject3D, pose: Transform3D, bounds: AABB) -> bool:
	# Check the actual load, including its height. Leave a millimetre at each
	# face for contact with uprights or the adjoining appliance.
	var shape := BoxShape3D.new()
	shape.size = (bounds.size - Vector3.ONE * 0.002).max(Vector3.ONE * 0.001)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 7
	query.exclude = [shelf.get_rid()]
	query.transform = pose.translated_local(bounds.get_center())
	return shelf.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
