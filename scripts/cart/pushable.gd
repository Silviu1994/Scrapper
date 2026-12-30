class_name Pushable
extends Station

# A thing on wheels that is pushed by its grip, never carried: the cart and the compactor. The grip
# transform has its origin on the ground under the grip and looks along -Z, where it rolls.
# cart_push.gd rolls it from what is told here.
signal notice(message: String)
signal cue(sound: String)

const Push := preload("res://scripts/cart/cart_push.gd")

var town: ScrapTown
var player: FirstPersonController
var pushed := false
var gear_id := "" # What ScrapLine holds while it is pushed.

func grip() -> Transform3D:
	return global_transform

func set_grip(at: Transform3D) -> void:
	global_transform = at

# The room it takes while rolling, in the grip's frame.
func bulk() -> Array[AABB]:
	return []

# Half the width between its wheels, how far ahead of the grip its front is, and where its axles are.
func half_track() -> float:
	return 0.0

func front() -> float:
	return 0.0

func axles() -> Array[float]:
	return []

# What it turns about when there is no room to swing round the player.
func middle() -> Vector3:
	return Vector3(0, 0, front() * 0.5)

# How slow it is, from 0 to 1.
func fill() -> float:
	return 0.0

# It rolled this far forward.
func spin(_distance: float) -> void:
	pass

func own_bodies() -> Array[RID]:
	return [get_rid()]

# The bodies the player walks through while pushing: it is in front of them, never in their way.
func _held_bodies() -> Array:
	return [self]

func roll(direction: Vector3, delta: float) -> void:
	Push.roll(self, direction, delta)

# Take hold where it stands.
func grab() -> bool:
	if player.ladder:
		notice.emit(ScrapTown.TOO_BIG)
		return false
	var at := grip() * Vector3(0, 0, Push.HOLD)
	at.y = player.global_position.y
	if not _room_for_player(at):
		notice.emit("No room to stand at the handle")
		return false
	_take_hold(at)
	return true

func _room_for_player(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.transform = Transform3D(Basis.IDENTITY, at + player.collider.position + Vector3.UP * 0.02)
	query.collision_mask = player.collision_mask
	query.exclude = own_bodies() + [player.get_rid()]
	var space := get_world_3d().direct_space_state
	return space.intersect_shape(query, 1).is_empty() and not space.intersect_ray(PhysicsRayQueryParameters3D.create(
			at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3, 3, query.exclude)).is_empty()

func _take_hold(at: Vector3) -> void:
	pushed = true
	town.line.held_gear = gear_id
	player.global_position = at
	player.global_rotation.y = grip().basis.get_euler().y
	player.velocity = Vector3.ZERO
	player.pushing = self
	for body: CollisionObject3D in _held_bodies():
		player.add_collision_exception_with(body)
	cue.emit("pickup")
	notice.emit("")

# It stays exactly where it is.
func let_go() -> void:
	if not pushed:
		return
	pushed = false
	town.line.held_gear = ""
	player.pushing = null
	player.velocity = Vector3.ZERO
	for body: CollisionObject3D in _held_bodies():
		player.remove_collision_exception_with(body)
	cue.emit("detach")
