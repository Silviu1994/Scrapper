class_name Sitting
extends Node

# Sitting at the wheel. The player's body is set aside and a camera of its own settles over the
# wheel. Getting up puts them beside the seat, never inside something.
const SETTLE := 0.45 # Seconds the view takes to get there.

var seat: WheelSeat # The one sat in, or null.
var player: FirstPersonController
var camera := Camera3D.new()
var _from := Transform3D.IDENTITY
var _left := Vector3.ZERO # Where the player stood on sitting down, which was free.
var _move: Tween

func setup(sitter: FirstPersonController) -> void:
	player = sitter
	add_child(camera)

# "at_once" is for a player who is found sitting, as on arriving: no move to the view.
func sit(on: WheelSeat, at_once := false) -> void:
	seat = on
	seat.show_dash_screen(false)
	_left = player.global_position
	_from = player.eyes.global_transform
	player.velocity = Vector3.ZERO
	player.tool.clear_focus()
	player.tool.hide()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	camera.fov = player.eyes.fov
	camera.global_transform = seat.view() if at_once else _from
	camera.make_current()
	if at_once:
		return
	_move = create_tween().set_trans(Tween.TRANS_SINE)
	_move.tween_method(func(done: float): camera.global_transform = _from.interpolate_with(seat.view(), done),
			0.0, 1.0, SETTLE)

func stand() -> void:
	if not seat:
		return
	if _move:
		_move.kill()
	var capsule := (player.collider.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	var feet := seat.room_to_stand(capsule, player.collision_mask, [player.get_rid()])
	player.global_position = feet if feet.is_finite() else _left
	# Facing the nose, as they sat.
	var nose: Vector3 = (seat.get_parent() as Node3D).global_basis.z
	player.rotation.y = atan2(-nose.x, -nose.z)
	player.eyes.rotation.x = 0.0
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.tool.show()
	player.eyes.make_current()
	seat.show_dash_screen(true)
	seat = null
