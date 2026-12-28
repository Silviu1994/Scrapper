class_name RampDoor
extends Folding

# The ramp, which is also the back door: its end folds in and the whole swings up into the
# opening. Progress 0 is down, 1 is closed. The origin is the top edge of the ramp.

const Art := preload("res://scripts/factory/ramp_art.gd")
const FOLDED := 0.38 # The end has folded by here.
const SWINGS := 0.28 # The whole starts up from here.
const DIM := 0.5 # What is left of the daylight's fill inside the closed truck.
const WIDE := 3.9 # Probes stop short of the door posts.
const STEPS := 4 # Slices of the room under the lowered ramp.

var _inner: Node3D
var _flap: Node3D
var _solid := StaticBody3D.new() # What is walked on or bumped into; this node is not aimed at.
var _lowered: Array[CollisionShape3D] = []
var _closed: Array[CollisionShape3D] = []
var _tilt := atan(Art.RUN.y / Art.RUN.x)
var _front := 0.0
var _world: WorldEnvironment
var _daylight := 0.0

# `front` is how far the inside of the truck reaches from the ramp.
func setup(front: float) -> void:
	title = "Ramp"
	name = title
	card = title
	seconds = 3.0
	_front = front
	collision_layer = 0
	_inner = Geo.group(self, Vector3.ZERO, "Inner")
	_flap = Geo.group(_inner, Vector3(0, Art.HINGE, -Art.INNER), "Flap")
	Art.build(_inner, _flap)
	_solid.name = "Solid"
	add_child(_solid)
	var long := Art.length()
	var slope := Transform3D(Basis(Vector3.RIGHT, -_tilt), Vector3.ZERO)
	_lowered.append(_shape(Vector3(3.95, 0.18, long), slope * Transform3D(Basis.IDENTITY, Vector3(0, -0.09, -long / 2))))
	for side: int in [-1, 1]:
		_lowered.append(_shape(Vector3(0.24, 0.12, long),
				slope * Transform3D(Basis.IDENTITY, Vector3(side * 1.85, 0.05, -long / 2))))
	# The door, and the folded end that hangs inside its top.
	_closed.append(_shape(Vector3(3.95, 3.26, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 1.58, -0.15))))
	_closed.append(_shape(Vector3(3.95, Art.outer(), 0.5),
			Transform3D(Basis.IDENTITY, Vector3(0, Art.INNER - Art.outer() * 0.5, 0.25))))
	set_process(false)
	_pose()

# Only where the workshop is the player's: a button outside on the back, and one inside on
# the end rib beside the opening. `world` dims while they are shut inside.
func add_buttons(world: WorldEnvironment) -> void:
	_button("Ramp button outside", Vector3(2.5, 0.2, -0.085), 0.0)
	_button("Ramp button inside", Vector3(2.565, 1.3, 0.44), PI)
	_world = world
	# A copy, as the scene's own is shared with the next map.
	_world.environment = _world.environment.duplicate()
	_daylight = _world.environment.ambient_light_energy
	set_process(true)

func _button(caption: String, at: Vector3, turn: float) -> void:
	var button := FoldButton.new()
	add_child(button)
	button.position = at
	button.rotation.y = turn
	button.setup(self, caption, "RAMP")
	buttons.append(button)

func _shape(size: Vector3, pose: Transform3D) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.transform = pose
	_solid.add_child(collider)
	return collider

func action() -> String:
	return "Open the back" if goal > 0.0 else "Close the back"

func _own() -> Array[RID]:
	return [get_rid(), _solid.get_rid()]

func _folded(amount: float) -> float:
	return smoothstep(0.0, FOLDED, amount)

# The long half, and the end relative to it, this far up.
func _halves(amount: float) -> Array[Transform3D]:
	var swing := lerpf(-_tilt, PI / 2, smoothstep(SWINGS, 1.0, amount))
	return [Transform3D(Basis(Vector3.RIGHT, swing), Vector3.ZERO),
			Transform3D(Basis(Vector3.RIGHT, PI * _folded(amount)), Vector3(0, Art.HINGE, -Art.INNER))]

func _pose() -> void:
	var halves := _halves(progress)
	_inner.transform = halves[0]
	_flap.transform = halves[1]
	# Nothing is pushed or lifted by a moving ramp: it is only solid at rest.
	for shape in _lowered:
		shape.disabled = progress > 0.0
	for shape in _closed:
		shape.disabled = progress < 1.0

func _probes(amount: float) -> Array[Array]:
	var halves := _halves(amount)
	# The long half with what hangs under it, clear of the trailer's floor at the hinge.
	var long := Art.INNER - 0.22
	var probes: Array[Array] = [[Vector3(WIDE, 0.29, long),
			halves[0] * Transform3D(Basis.IDENTITY, Vector3(0, -0.095, -0.2 - long * 0.5))]]
	# The end, thin while it is out so that it stays clear of the ground it lies on.
	var deep := lerpf(0.04, 0.34, _folded(amount))
	var end := Art.outer() - 0.17
	probes.append([Vector3(WIDE, deep, end), halves[0] * halves[1]
			* Transform3D(Basis.IDENTITY, Vector3(0, 0.02 - Art.HINGE - deep * 0.5 + 0.02, -0.02 - end * 0.5))])
	return probes

func _blocker(to: float) -> String:
	# Anything lying or standing on the lowered ramp would be thrown by it.
	if to == 1.0 and progress == 0.0:
		var long := Art.length() - 0.04
		var on_it := _overlaps(Vector3(WIDE, 0.5, long), Transform3D(Basis(Vector3.RIGHT, -_tilt), Vector3.ZERO)
				* Transform3D(Basis.IDENTITY, Vector3(0, 0.28, -0.02 - long * 0.5)))
		if on_it:
			return "Step off the ramp first" if _has_player(on_it) else "Clear the ramp first"
	return _path_blocker(to)

# Coming down, it must not cover what was left on the ground under it either.
func _path_blocker(to: float) -> String:
	var reason := super(to)
	if reason or to > 0.0:
		return reason
	var step := Art.RUN.x / STEPS
	for i in STEPS:
		# From just over the ground up to the underside of the lowered ramp.
		var high := Art.RUN.y * (1.0 - (i + 0.5) / STEPS) - 0.2
		if high < 0.05:
			continue
		var found := _overlaps(Vector3(WIDE, high, step),
				Transform3D(Basis.IDENTITY, Vector3(0, -Art.RUN.y + 0.03 + high * 0.5, -(i + 0.5) * step)))
		# Only loose things, the cart and the rest a player leaves lying; not the ground or the truck.
		if found.any(func(contact: Dictionary) -> bool: return contact.collider.collision_layer & 2):
			return "Something is in the way"
	return ""

# Less daylight falls on someone shut inside.
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var shut := smoothstep(0.6, 1.0, progress)
	if shut > 0.0 and camera:
		var at := to_local(camera.global_position)
		if absf(at.x) > 2.9 or at.y < -0.1 or at.y > 3.3 or at.z < 0.0 or at.z > _front:
			shut = 0.0
	_world.environment.ambient_light_energy = _daylight * lerpf(1.0, DIM, shut)
