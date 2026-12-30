class_name Ladder
extends Gear

# The workshop's folding ladder, carried as every Gear is. It starts on its hooks every session.
# Local +Z is the side you climb.
enum Form { FOLDED, STEP, LEAN, LYING }
const Art := preload("res://scripts/ladder/ladder_art.gd")
const Spot := preload("res://scripts/ladder/ladder_spot.gd")
const STEP_CLIMB := 1.4 # High enough for a gable screw from level ground.
const SPEED := 1.4
const STEP_UP := 0.8 # A roof this far above the feet is still stepped onto.
const BIG := 1.0 # A load longer than this needs both hands.

var plot: RefCounted
var form := Form.FOLDED
var run := 0.0
var rise := 0.0
var climb := 0.0
var _check := 0.0

func _init() -> void:
	title = "ladder"
	name = "Ladder"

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
	_build(_place(pose, shape == Form.FOLDED), self, form, run, rise)
	Geo.batch_static(_art)
	_placed()

static func _build(parent: Node3D, body: CollisionObject3D, shape: Form, out: float, height: float) -> void:
	match shape:
		Form.FOLDED: Art.folded(parent, body)
		Form.STEP: Art.step(parent, body)
		Form.LEAN: Art.lean(parent, body, out, height)
		Form.LYING: Art.lying(parent, body)

func take_blocker() -> String:
	return "Climb down first" if in_use() else ""

func _draw_held(parent: Node3D) -> void:
	parent.position = Vector3(0.34, -0.42, -0.62)
	parent.rotation_degrees = Vector3(-22, 0, -14)
	parent.scale = Vector3.ONE * 0.36
	Art.folded(parent, null)
	Geo.batch_static(parent)

func _find_spot() -> Dictionary:
	return Spot.find(self)

func _spot_shape() -> String:
	return "%d %.2f %.2f" % [spot.form, spot.run, spot.rise]

func _draw_preview(parent: Node3D) -> void:
	_build(parent, null, spot.form, spot.run, spot.rise)

func _set_down() -> void:
	stand(spot.form, spot.pose, spot.run, spot.rise)

func rotate_quarter() -> void:
	if spot.get("form") == Form.LEAN:
		notice.emit("It leans square to the wall")
		return
	super()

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
	return loaded(town)

static func loaded(town: ScrapTown) -> bool:
	var line := town.line
	if line.held_device or line.held_iron or line.held_gear:
		return true
	if not line.held:
		return false
	return is_big(town.parts[line.held])

static func is_big(part: ScrapComponent) -> bool:
	var size := part.loose_size()
	return size == Vector3.ZERO or size[size.max_axis_index()] > BIG

func _mount(height: float) -> bool:
	if big_load():
		var held := town.line.held_gear
		notice.emit("Set the %s down before climbing" % (held if held else "big load"))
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
			if hit.is_empty() or hit.normal.y < 0.75 or hit.position.y < feet.y - 0.45 or hit.position.y > feet.y + STEP_UP:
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
