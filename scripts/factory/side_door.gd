class_name SideDoor
extends Folding

# A door in the side wall of a cab, hinged at its front edge, with a flight of steps that slides out
# from under it. Progress 0 is shut, 1 open. The origin is the outer face of the wall at the floor,
# at the hinge: the door runs back along -Z and `side` says which way along X is out.

const Art := preload("res://scripts/factory/side_door_art.gd")
const Layout := preload("res://scripts/factory/truck_layout.gd")
const SWING := 95.0 # Degrees, open.
const RUN := 1.45 # How far the open flight reaches out, shallow enough to walk up.
const OUT_BY := 0.6 # The steps are out by here.

var locked := "" # Why it never opens here, or nothing.
var _side := 1
var _width := 0.0
var _height := 0.0
var _drop := 0.0 # From the floor to the ground.
var _leaf: Node3D
var _leaf_shape := CollisionShape3D.new()
var _steps: Node3D
var _flight := StaticBody3D.new() # The slope under the open steps, walked on only.

func setup(side: int, width: float, height: float, drop: float) -> void:
	_side = side
	_width = width
	_height = height
	_drop = drop
	title = "Door"
	card = title
	seconds = 1.0
	_leaf = Geo.group(self, Vector3.ZERO, "Leaf")
	Art.leaf(_leaf, side, width, height)
	_steps = Geo.group(self, Vector3.ZERO, "Steps")
	Art.steps(_steps, side, width)
	var box := BoxShape3D.new()
	box.size = Vector3(Art.THICK, height - 0.03, width)
	_leaf_shape.shape = box
	add_child(_leaf_shape)
	_flight.name = "Flight"
	add_child(_flight)
	var slope := BoxShape3D.new()
	slope.size = Vector3(Vector2(RUN, drop).length(), 0.1, width)
	var collider := CollisionShape3D.new()
	collider.shape = slope
	collider.transform = _slope(-0.05)
	_flight.add_child(collider)
	_pose()

func action() -> String:
	return "Close the door" if goal > 0.0 else "Open the door"

# Whether this line of sight goes through the open doorway or onto the head of the steps. No body
# stands there, so nothing is walked into, thrown against or set down on it.
func seen_through(from: Vector3, to: Vector3, feet: Vector3) -> bool:
	# Whoever stands in the doorway or on the steps is already through it: only the door itself counts.
	if progress == 0.0 or _stood_in(feet):
		return false
	var deep := Layout.CAB_WIDTH - Layout.CAB_INSIDE
	var doorway := AABB(Vector3(-_side * deep, -0.05, -_width), Vector3(_side * deep, _height + 0.05, _width)).abs()
	var head := AABB(Vector3(0, -0.45, -_width), Vector3(_side * 0.6, 0.45, _width)).abs()
	var a := to_local(from)
	var b := to_local(to)
	return doorway.intersects_segment(a, b) != null or head.intersects_segment(a, b) != null

func _stood_in(feet: Vector3) -> bool:
	var at := to_local(feet)
	var out := at.x * _side
	return (out > -(Layout.CAB_WIDTH - Layout.CAB_INSIDE) - 0.15 and out < RUN and at.z > -_width and at.z < 0.0
			and at.y > -_drop - 0.1 and at.y < _height)

func _own() -> Array[RID]:
	return [get_rid(), _flight.get_rid()]

# The middle of something lying along the flight, this far over its walking line.
func _slope(over: float) -> Transform3D:
	var turn := Basis(Vector3.BACK, -_side * atan(_drop / RUN))
	return Transform3D(turn, Vector3(_side * RUN * 0.5, -_drop * 0.5, -_width * 0.5) + turn.y * over)

func _swung(amount: float) -> Basis:
	return Basis(Vector3.UP, -_side * deg_to_rad(SWING) * smoothstep(0.0, 1.0, amount))

func _middle() -> Vector3:
	return Vector3(-_side * Art.THICK * 0.5, _height * 0.5, -_width * 0.5)

func _pose() -> void:
	var swung := _swung(progress)
	_leaf.basis = swung
	_leaf_shape.transform = Transform3D(swung, swung * _middle())
	Art.place(_steps, _side, _width, smoothstep(0.0, OUT_BY, progress), RUN, _drop)
	for shape: CollisionShape3D in _flight.get_children():
		shape.disabled = progress < 1.0

func _probes(amount: float) -> Array[Array]:
	var swung := _swung(amount)
	return [[Vector3(Art.THICK - 0.02, _height - 0.08, _width - 0.04), Transform3D(swung, swung * _middle())]]

func _blocker(to: float) -> String:
	if locked:
		return locked
	# Whoever or whatever is on the steps would drop with them.
	if to == 0.0 and progress == 1.0:
		var long := Vector2(RUN, _drop).length()
		var on_it := _overlaps(Vector3(long - 0.3, 0.5, _width - 0.04), _slope(0.3))
		if on_it:
			return "Step off the steps first" if _has_player(on_it) else "Clear the steps first"
	return _path_blocker(to)

# Coming out, the steps must not land on anyone or anything.
func _path_blocker(to: float) -> String:
	var reason := super(to)
	if reason or to <= progress:
		return reason
	var found := _overlaps(Vector3(RUN - 0.1, _drop - 0.15, _width - 0.04),
			Transform3D(Basis.IDENTITY, Vector3(_side * (RUN * 0.5 + 0.05), -_drop * 0.5 - 0.02, -_width * 0.5)))
	if found:
		return "Step out of the way first" if _has_player(found) else "Something is in the way"
	return ""
