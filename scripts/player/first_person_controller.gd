class_name FirstPersonController
extends CharacterBody3D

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
		if event.physical_keycode == KEY_SPACE and is_on_floor() and not ladder and not pushing:
			velocity.y = jump_speed
		if event.physical_keycode == KEY_E:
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
	var height := move_toward(_capsule.height, target, travel * delta / maxf(crouch_seconds, 0.001))
	is_crouching = height < _standing_height
	if height != _capsule.height:
		_capsule.height = height
		collider.position.y = height * 0.5
		eyes.position.y = _eye_height - (_standing_height - height)

func step(direction: Vector3, speed: float, delta: float) -> void:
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
		velocity.y -= 15.0 * delta
	move_and_slide()
