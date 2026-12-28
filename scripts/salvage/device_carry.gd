extends RefCounted

const QUARTER := Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT)
# Upside down, with the front still in front.
const OVER := Basis(Vector3.LEFT, Vector3.DOWN, Vector3.BACK)
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const GroundGrid := preload("res://scripts/player/ground_grid.gd")

# These are the original frozen bodies, including loose covers still on
# their mounts. A part already taken off is never gathered back up.
var members: Array[ScrapComponent] = []
var bounds := AABB()
var orientation := Basis.IDENTITY
var _pending := Basis.IDENTITY
var _marker: Node3D
var _grid: MeshInstance3D
var _edge := StandardMaterial3D.new()

func relocate(spec: Dictionary, origin: Vector3, turn: Basis) -> void:
	spec.center = origin + turn * (spec.center - spec.origin)
	spec.release = origin + turn * (spec.release - spec.origin)
	spec.basis = turn * spec.basis
	spec.object_basis = turn * spec.object_basis
	spec.approach = spec.basis.z
	spec.origin = origin

func restore_pose(spec: Dictionary, line: ScrapLine) -> void:
	var id: String = spec.get("object_id", "")
	if not line.device_positions.has(id) and not line.device_turns.has(id) and not line.device_flips.has(id):
		return
	var origin: Vector3 = spec.origin
	if id in line.device_positions:
		var xyz: Array = line.device_positions[id]
		origin = Vector3(xyz[0], xyz[1], xyz[2])
	var turn := Basis.IDENTITY
	for i in line.device_turns.get(id, 0):
		turn = QUARTER * turn
	if line.device_flips.has(id):
		turn = turn * spec.object_basis * OVER * spec.object_basis.inverse()
	relocate(spec, origin, turn)

func lift(town: ScrapTown, object_id: String) -> void:
	bounds = AABB()
	_pending = Basis.IDENTITY
	for part: ScrapComponent in town.parts.values():
		var spec := part.data
		if part.packed or spec.get("object_id") != object_id:
			continue
		members.append(part)
		orientation = spec.object_basis
		var local := Transform3D(orientation, spec.origin).affine_inverse() * Transform3D(spec.basis, spec.center)
		bounds = bounds.merge(local * AABB(-spec.size * 0.5, spec.size))
		# The washer and microwave base shapes cover only their bottom plates.
		for section in part.wall_sections:
			var size := (section.shape as BoxShape3D).size
			bounds = bounds.merge(local * AABB(section.position - size * 0.5, size))
		part.collision_layer = 0
		part.collision_mask = 0
		part.reparent(town.hand, false)
		part.transform = local
	town.line.held_device = object_id
	_marker = Geo.group(town, Vector3.ZERO, "DeviceFootprint")
	_edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Devices.draw_footprint(_marker, bounds, _edge)
	_grid = GroundGrid.add_to(_marker)
	_marker.hide()
	align_hand(town)

# Onto the cart and back: the same bodies, still gathered and not yet relocated.
func stow(holder: Node3D) -> void:
	_marker.hide()
	for part in members:
		part.reparent(holder, false)
		part.collision_layer = 2

func take_up(town: ScrapTown) -> void:
	for part in members:
		part.collision_layer = 0
		part.reparent(town.hand, false)
	align_hand(town)

# Its place is gone for good: the plot editor took the object away.
func forget() -> void:
	_marker.queue_free()
	members.clear()

func rotate_quarter(town: ScrapTown) -> void:
	var id := town.line.held_device
	var turns: int = town.line.device_turns.get(id, 0)
	town.line.device_turns[id] = (turns + 1) % 4
	_pending = QUARTER * _pending
	orientation = QUARTER * orientation
	align_hand(town)

# Something on it is undone from below, or it is already upside down.
func can_turn_over() -> bool:
	return upside_down() or members.any(func(part: ScrapComponent) -> bool: return part.data.get("underside", false))

func turn_over(town: ScrapTown) -> bool:
	if not can_turn_over():
		return false
	var id := town.line.held_device
	if not town.line.device_flips.erase(id):
		town.line.device_flips[id] = true
	var over := orientation * OVER
	_pending = over * orientation.inverse() * _pending
	orientation = over
	align_hand(town)
	return true

func upside_down() -> bool:
	return orientation.y.y < 0

# The origin is under the feet. Upside down, it ends up on top.
func rest(floor_point: Vector3) -> Vector3:
	return floor_point + Vector3.UP * bounds.end.y if upside_down() else floor_point

func align_hand(town: ScrapTown) -> void:
	align_load(town, orientation, bounds)

func align_load(town: ScrapTown, turn: Basis, box: AABB) -> void:
	# Match the facing on the ground while keeping the crosshair clear.
	var facing := town.player.global_basis.inverse() * turn
	var held := Transform3D(facing, Vector3.ZERO) * box
	town.hand.transform = Transform3D(facing, Vector3(
		0.16 - held.position.x, -0.12 - held.end.y, -0.63 - held.end.z))

func preview(point: Vector3, clear: bool, ground := true) -> void:
	_marker.visible = point.is_finite()
	_grid.visible = ground
	if _marker.visible:
		# Keep the outline flat under the object, whichever way up it is.
		var under := point if ground else point - rest(Vector3.ZERO)
		_marker.transform = Transform3D(orientation * OVER if upside_down() else orientation, under)
		_edge.albedo_color = Color("71f4d0") if clear else Color("ff6754")

func clear_position(space: PhysicsDirectSpaceState3D, origin: Vector3, eyes: Vector3, reach: float) -> bool:
	if not ScrapLine.valid_drop(origin) or eyes.distance_to(origin) > reach:
		return false
	var pose := Transform3D(orientation, origin)
	var center := Transform3D(orientation, rest(origin)) * bounds.get_center()
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, center, 3)).is_empty():
		return false
	# Leave a small tolerance at touching edges and clearance at the feet.
	var box := BoxShape3D.new()
	box.size = bounds.size + Vector3(-0.01, 0.04, -0.01)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 7
	query.transform = Transform3D(orientation, center + Vector3.UP * 0.04)
	if not space.intersect_shape(query, 1).is_empty():
		return false
	# Check support at all four corners, including the edges of upper decks.
	for x: float in [bounds.position.x + 0.01, bounds.end.x - 0.01]:
		for z: float in [bounds.position.z + 0.01, bounds.end.z - 0.01]:
			var foot := pose * Vector3(x, 0, z)
			var ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.05, foot - Vector3.UP * 0.05, 3)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < 0.999 or absf(hit.position.y - foot.y) > 0.015:
				return false
	return true

func set_down(town: ScrapTown, origin: Vector3) -> void:
	_marker.hide()
	_marker.queue_free()
	for part in members:
		relocate(part.data, origin, _pending)
		part.reparent(town, false)
		part.transform = Transform3D(part.data.basis, part.data.center)
		part.collision_layer = 2
		part.collision_mask = 3
	town.line.device_positions[town.line.held_device] = [origin.x, origin.y, origin.z]
	town.line.held_device = ""
	members.clear()
