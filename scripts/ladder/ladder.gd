class_name Ladder
extends Station

# The workshop's folding ladder. A tool, not salvage: it has no parts and nothing takes it.
# It starts on its hooks every session and is never saved. Local +Z is the side you climb.
signal notice(message: String)
signal cue(sound: String)

enum Form { FOLDED, STEP, LEAN, LYING }
const Art := preload("res://scripts/ladder/ladder_art.gd")
const Spot := preload("res://scripts/ladder/ladder_spot.gd")
const STEP_CLIMB := 1.4 # High enough for a gable screw from level ground.
const SPEED := 1.4
const BIG := 1.0 # A load longer than this needs both hands.

var player: FirstPersonController
var town: ScrapTown
var plot: RefCounted
var home: Transform3D
var form := Form.FOLDED
var run := 0.0
var rise := 0.0
var climb := 0.0
var turn := 0 # Quarter turns of a step ladder, chosen with R.
var carried := false
var spot := {} # Where the carried ladder would go.
var _art: Node3D
var _ghost: Node3D
var _ghost_shape := ""
var _fill := StandardMaterial3D.new()
var _held: Node3D
var _check := 0.0

func setup(world: ScrapTown, hooks: Transform3D) -> void:
	title = "ladder"
	name = "Ladder"
	town = world
	player = world.player
	home = hooks
	collision_mask = 0
	_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost = Geo.group(town, Vector3.ZERO, "LadderPreview")
	_ghost.hide()
	_held = Geo.group(world.hand.get_parent(), Vector3(0.34, -0.42, -0.62), "HeldLadder")
	_held.rotation_degrees = Vector3(-22, 0, -14)
	_held.scale = Vector3.ONE * 0.36
	Art.folded(_held, null)
	Geo.batch_static(_held)
	for mesh: GeometryInstance3D in _held.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_held.hide()
	go_home()

func at_home() -> bool:
	return not carried and form == Form.FOLDED

func in_use() -> bool:
	return player.ladder == self

func go_home() -> void:
	stand(Form.FOLDED, home)

# Put it down in one of its shapes.
func stand(shape: Form, pose: Transform3D, out := 0.0, height := 0.0) -> void:
	form = shape
	run = out
	rise = height
	climb = 0.0
	carried = false
	global_transform = pose
	collision_layer = 2
	if _art:
		remove_child(_art)
		_art.queue_free()
	for child in get_children():
		if child is CollisionShape3D:
			remove_child(child)
			child.queue_free()
	_art = Geo.group(self, Vector3.ZERO, "Art")
	_build(_art, self, form, run, rise)
	Geo.batch_static(_art)
	_held.hide()
	_ghost.hide()
	town.line.held_ladder = false
	show()

static func _build(parent: Node3D, body: CollisionObject3D, shape: Form, out: float, height: float) -> void:
	match shape:
		Form.FOLDED: Art.folded(parent, body)
		Form.STEP: Art.step(parent, body)
		Form.LEAN: Art.lean(parent, body, out, height)
		Form.LYING: Art.lying(parent, body)

func take() -> bool:
	if in_use():
		notice.emit("Climb down first")
		return false
	if town.line.hands_full():
		return false
	carried = true
	town.line.held_ladder = true
	collision_layer = 0
	hide()
	_held.show()
	cue.emit("pickup")
	notice.emit("")
	return true

func aim() -> void:
	spot = Spot.find(self)
	if not spot.has("pose"):
		_ghost.hide()
		return
	var shape := "%d %.2f %.2f" % [spot.form, spot.run, spot.rise]
	if shape != _ghost_shape:
		_ghost_shape = shape
		for child in _ghost.get_children():
			_ghost.remove_child(child)
			child.queue_free()
		_build(_ghost, null, spot.form, spot.run, spot.rise)
		for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
			mesh.material_override = _fill
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill.albedo_color = Color(Color("ff6754") if spot.problem else Color("71f4d0"), 0.6)
	_ghost.global_transform = spot.pose
	_ghost.show()

func put() -> bool:
	aim()
	var issue: String = spot.get("problem", "")
	if issue:
		notice.emit(issue)
		return false
	stand(spot.form, spot.pose, spot.run, spot.rise)
	cue.emit("detach")
	notice.emit("")
	return true

func rotate_quarter() -> void:
	if spot.get("form") == Form.LEAN:
		notice.emit("It leans square to the wall")
		return
	turn = (turn + 1) % 4
	aim()

# Where the climber's feet are, this high up.
func local_stand(height: float, shape := form, out := run, top := rise) -> Vector3:
	if shape == Form.LEAN:
		return Vector3(0, height, 0.36 - out * height / top)
	return Vector3(0, height, 0.7 - 0.55 * height / STEP_CLIMB)

func stand_point(height: float) -> Vector3:
	return global_transform * local_stand(height)

func top_climb() -> float:
	return rise if form == Form.LEAN else STEP_CLIMB

# Is there room for the player with their feet here?
func fits(feet: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.74
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.91)
	query.collision_mask = 3
	query.exclude = [get_rid(), player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func big_load() -> bool:
	var line := town.line
	if line.held_device or line.held_iron:
		return true
	if not line.held:
		return false
	return is_big(town.parts[line.held])

static func is_big(part: ScrapComponent) -> bool:
	var size := part.loose_size()
	return size == Vector3.ZERO or size[size.max_axis_index()] > BIG

func _mount(height: float) -> bool:
	if big_load():
		notice.emit("Set the big load down before climbing")
		return false
	player.ladder = self
	climb = height
	_move_player()
	return true

func _move_player() -> void:
	player.velocity = Vector3.ZERO
	player.global_position = stand_point(climb)

# Walking into the foot, or off the roof into the top, gets on. `move` is in world space.
func try_mount(move: Vector3) -> bool:
	if carried or form not in [Form.STEP, Form.LEAN]:
		return false
	var feet := to_local(player.global_position)
	var way := global_basis.z
	if (absf(feet.y) < 0.35 and absf(feet.x) < 0.45 and feet.z > -0.1 and feet.z < 0.95
			and move.dot(-way) > 0.6):
		return _mount(0.0)
	if (form == Form.LEAN and absf(feet.y - rise) < 0.7 and absf(feet.x) < 0.55
			and feet.z + run > -0.9 and feet.z + run < 0.5 and move.dot(way) > 0.6):
		return _mount(rise)
	return false

# W and S climb. `direction` is the walking input, forward being -Z.
func climb_move(direction: Vector3, delta: float) -> void:
	var way := -signf(direction.z)
	if climb < 0.06 and (way < 0 or absf(direction.x) > 0.5):
		dismount()
		return
	if way == 0:
		return
	if way > 0 and climb > top_climb() - 0.001:
		if form == Form.LEAN:
			step_off()
		return
	var next := clampf(climb + way * SPEED * delta, 0.0, top_climb())
	if way > 0 and not fits(stand_point(next)):
		return
	climb = next
	_move_player()

# Get down to the floor beside the foot. Never a fall.
func dismount() -> void:
	player.ladder = null
	climb = 0.0
	var foot := stand_point(0.0)
	var back := foot + global_basis.z * 0.2
	player.global_position = back if fits(back) else foot
	player.velocity = Vector3.ZERO

# From the top of a leaning ladder onto the roof, where there is room to stand.
func step_off() -> bool:
	var space := player.get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid(), player.get_rid()]
	var feet := player.global_position
	for inward: float in [0.45, 0.7, 1.0, 1.3]:
		for aside: float in [0.0, -0.4, 0.4]:
			var over := to_global(Vector3(aside, rise + 1.0, -run - inward))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 1.7, 3, exclude))
			if hit.is_empty() or hit.normal.y < 0.75 or hit.position.y < feet.y - 0.45 or hit.position.y > feet.y + 0.8:
				continue
			var landing: Vector3 = hit.position + Vector3.UP * 0.04
			var sight := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 1.4, landing + Vector3.UP * 1.4, 3, exclude)
			if fits(landing) and space.intersect_ray(sight).is_empty():
				player.ladder = null
				player.global_position = landing
				player.velocity = Vector3.ZERO
				return true
	notice.emit("No room to step off here")
	return false

# What it rested on is gone: it comes down, standing if there is room, else flat.
func come_to_rest() -> void:
	var was_on := in_use()
	if was_on:
		dismount()
	var space := player.get_world_3d().direct_space_state
	var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3,
			global_position + Vector3.DOWN * 8.0, 3, [get_rid(), player.get_rid()]))
	var point: Vector3 = under.position if under else Vector3(global_position.x, 0, global_position.z)
	var pose := Transform3D(global_basis, point)
	var upright := {"form": Form.STEP, "pose": pose, "run": 0.0, "rise": 0.0}
	if Spot.problem(self, upright, was_on):
		# Flat, away from the wall it stood against.
		stand(Form.LYING, pose * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	else:
		stand(Form.STEP, pose)
		if was_on:
			# Just behind it, not inside it.
			var behind := to_global(Vector3(0, 0, 0.95))
			if fits(behind):
				player.global_position = behind
	cue.emit("detach")
	notice.emit("The ladder came down")

func _physics_process(delta: float) -> void:
	_check -= delta
	if _check > 0 or carried or form not in [Form.STEP, Form.LEAN]:
		return
	_check = 0.2
	if not Spot.supported(self, {"form": form, "pose": global_transform, "run": run, "rise": rise}):
		come_to_rest()
