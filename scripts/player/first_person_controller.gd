class_name FirstPersonController
extends CharacterBody3D

const PullUp := preload("res://scripts/player/pull_up.gd")
const GRAVITY := 15.0
const JUMP_EXTRA := 0.14
const CLIMB_SPEED := 4.0 # Metres a second, pulling up over a ledge.
# Where "I'm stuck" looks for room on the truck's floor: up from it, then along it and across.
const AISLE_UP: Array[float] = [0.02, 0.45, 0.9, 1.3]
const AISLE_ALONG: Array[float] = [3.0, 4.0, 2.0, 5.0, 6.0]
const AISLE_ACROSS: Array[float] = [0.0, -0.7, 0.7]

@export var walk_speed := 4.4
@export var sprint_speed := 7.0
@export var crouch_speed := 2.2
@export var crouch_height := 1.10
@export var crouch_seconds := 0.16
@export var jump_speed := 5.3
@export var sensitivity := 0.0023

var is_crouching := false
var climbable: Ladder # The workshop's ladder.
var ladder: Ladder # The one being climbed, or null.
var pushing: Cart # The cart whose handle is held, or null.
var climbing := PackedVector3Array() # Where the feet still go, pulling up over a ledge.
var _ctrl_held := false
var _standing_height: float
var _eye_height: float
var _capsule: CapsuleShape3D
var _headroom := PhysicsShapeQueryParameters3D.new()
@onready var collider: CollisionShape3D = $Collider
@onready var eyes: Camera3D = $Eyes
@onready var tool: SalvageTool = $Eyes/Tool

func _ready() -> void:
	_capsule = collider.shape.duplicate() as CapsuleShape3D
	collider.shape = _capsule
	_standing_height = _capsule.height
	_eye_height = eyes.position.y
	# Sweep the upper hemisphere to standing height, clear of the floor.
	var clearance := CapsuleShape3D.new()
	clearance.radius = _capsule.radius
	clearance.height = _standing_height - crouch_height + 2.0 * clearance.radius
	_headroom.shape = clearance
	_headroom.exclude = [get_rid()]

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_ctrl_held = false

func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		handle_control(event)

# How high the eyes are above the feet of the player standing, crouched or not.
func standing_eyes() -> float:
	return _eye_height

func handle_control(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x * sensitivity)
		eyes.rotation.x = clampf(eyes.rotation.x - event.screen_relative.y * sensitivity, -1.51, 1.51)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		tool.trigger = event.pressed
		if event.pressed:
			tool.throw_held()
	elif event is InputEventMouseButton and event.pressed and tool.target is WorkshopRack:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			tool.target.shift_depth(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			tool.scan(0)
	elif event is InputEventKey and event.physical_keycode == KEY_CTRL:
		_ctrl_held = event.pressed
	elif event is InputEventKey and event.pressed and not event.echo:
		if (event.physical_keycode == KEY_SPACE and is_on_floor() and not ladder and not pushing
				and climbing.is_empty() and not _pull_up()):
			velocity.y = jump_speed
		if event.physical_keycode == KEY_E and climbing.is_empty():
			tool.interact()
		if event.physical_keycode == KEY_G:
			tool.drop()
		if event.physical_keycode == KEY_R:
			tool.rotate_device()
		if event.physical_keycode == KEY_T:
			tool.turn_over()
		if event.physical_keycode == KEY_H:
			tool.adjust_worktable(event.shift_pressed)
		if event.physical_keycode == KEY_V:
			tool.mechanic.toggle()
		if Connections.SLOTS.has(event.physical_keycode):
			tool.select_mode(Connections.SLOTS[event.physical_keycode])

func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	var speed := walk_speed
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# A modal overlay can consume the release event.
		_ctrl_held = Input.is_physical_key_pressed(KEY_CTRL)
		direction.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		direction.z = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		if Input.is_physical_key_pressed(KEY_SHIFT):
			speed = sprint_speed
	# The way was swept with the shape as it is, so it stays so until the top.
	if climbing.is_empty():
		_update_stance(delta)
	step(direction.normalized(), speed, delta)

func _update_stance(delta: float) -> void:
	if not _ctrl_held and not is_crouching:
		return
	var target := crouch_height
	if not _ctrl_held:
		var center := (_standing_height + crouch_height) * 0.5 - _capsule.radius
		_headroom.transform = global_transform.translated_local(Vector3.UP * center)
		_headroom.collision_mask = collision_mask
		if get_world_3d().direct_space_state.intersect_shape(_headroom, 1).is_empty():
			target = _standing_height
	var travel := _standing_height - crouch_height
	_set_height(move_toward(_capsule.height, target, travel * delta / maxf(crouch_seconds, 0.001)))

func _set_height(height: float) -> void:
	is_crouching = height < _standing_height
	if height != _capsule.height:
		_capsule.height = height
		collider.position.y = height * 0.5
		eyes.position.y = _eye_height - (_standing_height - height)

# True where Space found a ledge to climb. Not with a big load, as on the ladder.
func _pull_up() -> bool:
	var found := PullUp.way(self, tool.throwing.yard, is_crouching)
	if found.is_empty():
		return false
	if Ladder.loaded(tool.town):
		# Silent where the jump that follows gets them there anyway.
		if not _jump_reaches():
			var held := tool.town.line.held_gear
			tool.notice.emit("Set the %s down before climbing" % (held if held else "big load"))
		return false
	climbing = found
	velocity = Vector3.ZERO
	return true

# Whether a jump carries the player onto the ledge ahead: the way is clear at the height of one, with
# the little more that the rounded feet ride up.
func _jump_reaches() -> bool:
	var top := jump_speed * jump_speed / (2.0 * GRAVITY) + JUMP_EXTRA
	return not test_move(global_transform.translated(Vector3.UP * top), -global_basis.z * PullUp.NEAR)

# "I'm stuck": off whatever holds them and onto the truck's floor. What is in the hands stays.
# False where there is no room there, and they stay.
func into_truck(truck: Node3D) -> bool:
	if ladder:
		ladder.dismount()
	if pushing:
		pushing.let_go()
	climbing.clear()
	velocity = Vector3.ZERO
	var standing := _capsule.duplicate() as CapsuleShape3D
	standing.height = _standing_height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	for up in AISLE_UP:
		for along in AISLE_ALONG:
			for across in AISLE_ACROSS:
				var feet := truck.to_global(Vector3(across, up, along))
				query.transform.origin = feet + Vector3.UP * _standing_height * 0.5
				if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
					_set_height(_standing_height)
					global_position = feet
					# Facing the way out, over the ramp.
					rotation.y = truck.global_rotation.y
					eyes.rotation.x = 0.0
					return true
	return false

func step(direction: Vector3, speed: float, delta: float) -> void:
	if climbing:
		global_position = global_position.move_toward(climbing[0], CLIMB_SPEED * delta)
		if global_position.is_equal_approx(climbing[0]):
			climbing.remove_at(0)
		return
	if ladder:
		ladder.climb_move(direction, delta)
		return
	if pushing:
		pushing.roll(direction, delta)
		return
	if climbable and direction and climbable.try_mount(basis * direction.normalized()):
		return
	if is_crouching:
		speed = minf(speed, crouch_speed)
	var move := basis * direction * speed
	velocity.x = move.x
	velocity.z = move.z
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
