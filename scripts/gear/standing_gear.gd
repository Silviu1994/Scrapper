class_name StandingGear
extends Gear

# Gear that lives on a little shelf and stands on anything flat: the radio and the family picture. G
# takes it into the hands, E never does. Where the workshop has no kit it stays on its shelf.
const Spot := preload("res://scripts/gear/standing_spot.gd")

var portable := false
var bounds: AABB # Around its own middle, down to the soles of its feet.
var feet: Array[Vector2] # Where those are, x and z.
var _check := 0.0

func _init() -> void:
	worked = true
	home_word = "shelf"

# Draw it as it stands.
func _draw_stood(_parent: Node3D) -> void:
	pass

func at_home() -> bool:
	return not carried and get_parent() == hooks

func go_home() -> void:
	town._lift_from_shelf(title)
	_stand(true, home)

# On its shelf, or standing wherever it was set down.
func _stand(shelved: bool, pose: Transform3D) -> void:
	_draw_stood(_place(pose, shelved))
	var box := BoxShape3D.new()
	box.size = bounds.size
	var hit := CollisionShape3D.new()
	hit.shape = box
	hit.position = bounds.get_center()
	add_child(hit)
	_placed()

func take_blocker() -> String:
	return ScrapTown.TOO_BIG if player.ladder else ""

func take() -> bool:
	if not portable or not super():
		return false
	# It comes to face the player again.
	turn = 0
	town._lift_from_shelf(title)
	return true

func _find_spot() -> Dictionary:
	return Spot.find(self)

func _spot_shape() -> String:
	return title

func _set_down() -> void:
	if spot.get("home", false):
		go_home()
		return
	_stand(false, spot.pose)
	if spot.on:
		town._rest_on_shelf(title, spot.on)

# With its stand gone it goes home.
func _physics_process(delta: float) -> void:
	_check -= delta
	if _check <= 0 and not carried and not at_home():
		_check = 0.2
		if not Spot.supported(self, global_transform):
			go_home()
			cue.emit("detach")
			notice.emit("The %s is back on its %s" % [title, home_word])
