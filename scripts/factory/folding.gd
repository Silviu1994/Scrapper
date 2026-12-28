class_name Folding
extends Station

# A part of the truck that a button folds open and shut: the Recycler's rollers and the ramp.
# It never pushes anyone: whatever is in the way makes it refuse, or wait part way.

# Something came into the way while it was moving, so it waits.
signal held_up(reason: String)

const CHECKS := 12 # Poses tried along the way for anything that stands in it.

var card: String # The name on the card of its buttons.
var seconds: float
var buttons: Array[FoldButton] = []
# 0 as it rests at the start, 1 folded the other way. The goal is where a button last sent it.
var progress := 0.0
var goal := 0.0
var waiting := "" # Why it waits part way, or nothing.

func moving() -> bool:
	return progress != goal

# Why the button would not move it now.
func blocker() -> String:
	return _blocker(1.0 - goal)

# A button. Returns why it refused, or nothing when it started.
func press() -> String:
	var reason := blocker()
	if reason:
		return reason
	goal = 1.0 - goal
	waiting = ""
	_light_buttons()
	return ""

# There at once, for staging a scene.
func snap(on: bool) -> void:
	goal = 1.0 if on else 0.0
	progress = goal
	waiting = ""
	_light_buttons()
	_pose()

# What E would do, for the card.
func action() -> String:
	return ""

func _blocker(to: float) -> String:
	return _path_blocker(to)

# The boxes that must be free this far along, each [size, pose in this node's frame].
func _probes(_amount: float) -> Array[Array]:
	return []

func _pose() -> void:
	pass

# Its own bodies, which are never in its way.
func _own() -> Array[RID]:
	return [get_rid()]

func _light_buttons() -> void:
	for button: FoldButton in buttons:
		button.set_lit(goal > 0.0)

# Does this box reach into a part of it that is on the move? Nothing is solid then.
func reaches(size: Vector3, at: Transform3D) -> bool:
	if not moving():
		return false
	return _probes(progress).any(func(probe: Array) -> bool:
		return _meet(size, at, probe[0], global_transform * probe[1]))

# Do two boxes overlap? They do unless some line has them apart: an edge of either, or one square
# to an edge of each.
static func _meet(a: Vector3, at: Transform3D, b: Vector3, other: Transform3D) -> bool:
	var mine: Array[Vector3] = [at.basis.x, at.basis.y, at.basis.z]
	var theirs: Array[Vector3] = [other.basis.x, other.basis.y, other.basis.z]
	var lines: Array[Vector3] = mine + theirs
	for i: Vector3 in mine:
		for j: Vector3 in theirs:
			lines.append(i.cross(j))
	var apart := other.origin - at.origin
	for line: Vector3 in lines:
		if line.length_squared() < 0.000001:
			continue
		var reach := 0.0
		for n in 3:
			reach += (absf(mine[n].dot(line)) * a[n] + absf(theirs[n].dot(line)) * b[n]) * 0.5
		if absf(apart.dot(line)) >= reach:
			return false
	return true

# Anything standing where a part of it has still to go.
func _path_blocker(to: float) -> String:
	for step in CHECKS + 1:
		var found := []
		for probe: Array in _probes(lerpf(progress, to, float(step) / CHECKS)):
			found.append_array(_overlaps(probe[0], probe[1]))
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
	query.exclude = _own()
	return get_world_3d().direct_space_state.intersect_shape(query, 8)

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
	progress = move_toward(progress, goal, delta / seconds)
	_pose()
