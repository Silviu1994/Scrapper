class_name Scrapper
extends Station

# The Recycler: a bed of rollers that folds down out of a wall, like a wall bed. Closed, it is
# one more panel of that wall. Loads ride along the rollers into the cutting rolls behind it,
# and the line collects the scrap for the smelter.
# Local +X points out of the wall, Y = 0 is the top of the lowered rollers.

# Something came into the way while the bed was moving, so it waits.
signal held_up(reason: String)

const Art := preload("res://scripts/factory/scrapper_art.gd")
const Clip := preload("res://scripts/factory/feed_clip.gd")
const CUT_PLANE_X := Art.CUT_X
const FEED_START := 0.12
const FEED_CLEARANCE := 0.015
const SECONDS := 1.7
const CHECKS := 12 # Poses tried along the way for anything that stands in it.

var line: ScrapLine
var inlet: Node3D
var button: RollerButton
var rollers: Array[Node3D] = []
var cutters: Array[Node3D] = []
var embers := CPUParticles3D.new()
# 0 folded up, 1 down. The goal is where the button last sent it.
var progress := 0.0
var goal := 0.0
var waiting := "" # Why the bed waits part way, or nothing.
var feed_start := 0.0
var feed_end := 0.0
var _feed_bounds := AABB()
var feed_bounds: AABB:
	get: return _feed_bounds
var _bed: Node3D
var _legs: Array[Node3D] = []
var _flap: Node3D
var _mouth: Node3D
var _sill: Node3D
var _solid: Array[CollisionShape3D] = [] # The panel, then the two legs.

# Without "usable" it is only a panel of the wall: nothing to press or to aim at.
func setup(source: ScrapLine, usable: bool) -> void:
	line = source
	title = "Recycler"
	name = title
	_mouth = Art.mouth(self)
	_sill = Art.sill(self)
	_flap = Art.flap(self)
	_bed = Art.bed(self, rollers)
	for side: int in [-1, 1]:
		_legs.append(Art.leg(_bed, side))
	cutters = Art.cutters(self)
	inlet = Geo.group(self, Vector3.ZERO, "Feed")
	_sparks()
	_add_solid(Vector3(Art.OUTER + 0.019 - Art.INNER, Art.TOP - Art.FOOT, Art.WIDTH))
	for i in 2:
		_add_solid(Vector3(0.07, Art.LEG_LENGTH, 0.065))
	# The wall around it already shadows the recessed machinery.
	for roll: Node3D in cutters:
		for mesh: GeometryInstance3D in roll.find_children("*", "GeometryInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pose()
	if not usable:
		collision_layer = 0
		set_process(false)
		set_physics_process(false)
		return
	_add_button()
	line.state.inventory_changed.connect(_refresh)
	_refresh()
	_process(0.0)

func _add_button() -> void:
	button = RollerButton.new()
	add_child(button)
	# On the cover beside it, towards the ramp, clear of the way the bed takes.
	button.position = Vector3(0.13, 0.52, 1.46)
	button.rotation.y = -PI / 2
	button.setup(self)

func _add_solid(size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	add_child(collider)
	_solid.append(collider)

func is_down() -> bool:
	return progress >= 1.0

func moving() -> bool:
	return progress != goal

# The poses of the panel and legs, this far down, in the scrapper's frame.
func _parts_at(amount: float) -> Array[Transform3D]:
	var eased := smoothstep(0.0, 1.0, amount)
	var panel := Transform3D(Basis(Vector3.BACK, -PI / 2 * eased), Art.PIVOT)
	var poses: Array[Transform3D] = [panel * Transform3D(Basis.IDENTITY,
			Vector3((Art.INNER + Art.OUTER + 0.019) * 0.5, (Art.FOOT + Art.TOP) * 0.5, 0))]
	for side: int in [-1, 1]:
		var hip := Transform3D(Basis(Vector3.BACK, PI / 2 * eased),
				Vector3(Art.LEG_PIVOT.x, Art.LEG_PIVOT.y, side * Art.LEG_Z))
		poses.append(panel * hip * Transform3D(Basis.IDENTITY, Vector3(0, -Art.LEG_LENGTH * 0.5, 0)))
	return poses

func _pose() -> void:
	var eased := smoothstep(0.0, 1.0, progress)
	_bed.rotation.z = -PI / 2 * eased
	for leg: Node3D in _legs:
		leg.rotation.z = PI / 2 * eased
	_flap.rotation.z = -PI / 2 * eased
	# Folded up, only wall shows round the panel.
	_mouth.visible = progress > 0.0
	_flap.visible = progress > 0.0
	_sill.visible = progress == 0.0
	var poses := _parts_at(progress)
	for i in _solid.size():
		_solid[i].transform = poses[i]
		# Nothing is pushed or lifted by a moving bed: it is only solid at rest.
		_solid[i].disabled = progress > 0.0 and progress < 1.0

# Why the button would not move it now.
func blocker() -> String:
	return _blocker(1.0 - goal)

func _blocker(to: float) -> String:
	if to == 0.0:
		if line.shredding:
			return "Still shredding   /   Wait for the load"
		var on_top := _overlaps(Vector3(2.5, 0.34, 1.8), Transform3D(Basis.IDENTITY, Vector3(1.28, 0.18, 0)))
		if progress > 0.0 and not is_down():
			on_top = []
		if on_top:
			return "Step off the rollers first" if _has_player(on_top) else "Clear the rollers first"
	return _path_blocker(to)

# Anything standing where the panel or a leg has still to go.
func _path_blocker(to: float) -> String:
	for step in CHECKS + 1:
		var poses := _parts_at(lerpf(progress, to, float(step) / CHECKS))
		# The painted panel alone: its rollers start out inside the wall.
		var found := _overlaps(Vector3(0.06, Art.TOP - Art.FOOT - 0.02, Art.WIDTH - 0.02),
				poses[0].translated_local(Vector3((Art.OUTER - Art.INNER) * 0.5 - 0.02, 0, 0)))
		# The legs, thinner than they are so that folded up they stay clear of the wall, and
		# stopping just short of the ground they stand on.
		for leg in [1, 2]:
			found.append_array(_overlaps(Vector3(0.03, Art.LEG_LENGTH - 0.07, 0.055),
					poses[leg].translated_local(Vector3(0, 0.02, 0))))
		if found:
			return "Step out of the way first" if _has_player(found) else "Something is in the way"
	return ""

func _has_player(found: Array) -> bool:
	return found.any(func(contact: Dictionary) -> bool: return contact.collider is FirstPersonController)

func _overlaps(size: Vector3, pose: Transform3D) -> Array:
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = global_transform * pose
	query.collision_mask = 7
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 8)

# The button. Returns why it refused, or nothing when it started.
func press() -> String:
	var reason := blocker()
	if reason:
		return reason
	goal = 1.0 - goal
	waiting = ""
	button.set_lit(goal > 0.0)
	return ""

# Down or up at once, for staging a scene.
func snap(down: bool) -> void:
	goal = 1.0 if down else 0.0
	progress = goal
	waiting = ""
	button.set_lit(down)
	_pose()

func _physics_process(delta: float) -> void:
	if not moving():
		return
	var reason := _path_blocker(goal)
	if reason:
		if waiting.is_empty():
			held_up.emit(reason)
		waiting = reason
		return
	waiting = ""
	progress = move_toward(progress, goal, delta / SECONDS)
	_pose()

# The disposable feed visual keeps its real size. A long one hangs out past the end of the bed;
# only one too wide or too tall for the mouth is scaled.
func stage_load(visual: Node3D, fallback_bounds := AABB()) -> void:
	var surfaces: Array[GeometryInstance3D] = []
	var bounds := AABB()
	var inverse := visual.global_transform.affine_inverse()
	for geometry: GeometryInstance3D in visual.find_children("*", "GeometryInstance3D", true, false):
		if geometry is Label3D:
			# Pallet tags are readable in hand. The feed only needs the part.
			geometry.hide()
		if not geometry.is_visible_in_tree() or not (geometry is MeshInstance3D or geometry is MultiMeshInstance3D):
			continue
		var extent: AABB = (inverse * geometry.global_transform) * geometry.get_aabb()
		if extent.has_volume():
			bounds = bounds.merge(extent) if bounds.has_volume() else extent
		surfaces.append(geometry)
	if surfaces.is_empty():
		return
	# The headless renderer supplies no computed bounds for batched meshes.
	if not bounds.has_volume():
		bounds = fallback_bounds
	var orientation := Basis(Vector3.UP, PI / 2) if bounds.size.z > bounds.size.x else Basis.IDENTITY
	var aligned := Transform3D(orientation, Vector3.ZERO) * bounds
	var mouth := Vector2(Art.FEED_HEIGHT, Art.FEED_WIDTH) - Vector2.ONE * FEED_CLEARANCE * 2.0
	var visual_scale := minf(1.0, minf(mouth.x / maxf(aligned.size.y, 0.001), mouth.y / maxf(aligned.size.z, 0.001)))
	_feed_bounds = Transform3D(Basis.from_scale(Vector3.ONE * visual_scale), Vector3.ZERO) * aligned
	visual.transform = Transform3D(orientation.scaled(Vector3.ONE * visual_scale),
		Vector3(0, FEED_CLEARANCE - feed_bounds.position.y, -feed_bounds.get_center().z))
	feed_start = FEED_START - feed_bounds.position.x
	feed_end = CUT_PLANE_X - feed_bounds.end.x - FEED_CLEARANCE
	var normal := global_basis.x.normalized()
	var cut := to_global(Vector3(CUT_PLANE_X, 0, 0))
	Clip.clip(surfaces, Vector4(normal.x, normal.y, normal.z, -normal.dot(cut)))
	inlet.position.x = lerpf(feed_start, feed_end, line.shred_fraction)
	cutters[1].position.y = clampf(FEED_CLEARANCE + feed_bounds.size.y + Art.CUT_RADIUS,
			Art.PRESS_REST, Art.FEED_HEIGHT + Art.CUT_RADIUS)

func _sparks() -> void:
	embers.emitting = false
	embers.amount = 18
	embers.lifetime = 0.38
	embers.local_coords = true
	embers.position = Vector3(CUT_PLANE_X + 0.2, 0.09, 0)
	embers.direction = Vector3(0.3, 1, 0)
	embers.spread = 58
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.5
	embers.gravity = Vector3.DOWN * 5
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var chip := BoxMesh.new()
	chip.size = Vector3(0.014, 0.03, 0.014)
	chip.material = Geo.material("ffcc63", true)
	embers.mesh = chip
	add_child(embers)

func _refresh() -> void:
	embers.emitting = not line.shredding.is_empty()
	set_process(true)

func _process(_delta: float) -> void:
	inlet.position.x = lerpf(feed_start, feed_end, line.shred_fraction)
	var distance := (feed_start - feed_end) * line.shred_fraction
	for roll: Node3D in rollers:
		roll.rotation.z = distance / Art.ROLL_RADIUS
	cutters[0].rotation.z = distance / Art.CUT_RADIUS
	cutters[1].rotation.z = -distance / Art.CUT_RADIUS
	if line.shredding.is_empty():
		cutters[1].position.y = Art.PRESS_REST
	set_process(not line.shredding.is_empty())
