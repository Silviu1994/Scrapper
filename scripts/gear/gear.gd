class_name Gear
extends Station

# A thing of the workshop's that is carried: the ladder, the worktable, the radio and the picture. It has a home on
# the workshop, shows where it would stand and is set down there. Not salvage: it has no parts,
# nothing takes it and it is never saved. `title` is its name in every message.
signal notice(message: String)
signal cue(sound: String)

var player: FirstPersonController
var town: ScrapTown
var hooks: GearStand
# Where it hangs, wherever the workshop is by then.
var home: Transform3D:
	get: return hooks.global_transform * Transform3D(Basis(Vector3.UP, hooks.turned), hooks.hang)
var turn := 0 # Quarter turns where it stands, chosen with R.
var carried := false
# E works it where it stands, and only G takes it into the hands. The others are taken with E.
var worked := false
var home_word := "hooks" # What it goes home to.
var spot := {} # Where the carried tool would go.
var _ghost: Node3D
var _ghost_shape := ""
var _fill := StandardMaterial3D.new()
var _held: Node3D
var _art: Node3D

func setup(world: ScrapTown, on: GearStand) -> void:
	town = world
	player = world.player
	hooks = on
	on.gear = self
	collision_mask = 0
	_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost = Geo.group(town, Vector3.ZERO, name + "Preview")
	_ghost.hide()
	_held = Geo.group(world.hand.get_parent(), Vector3.ZERO, "Held" + name)
	_draw_held(_held)
	for mesh: GeometryInstance3D in _held.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_held.hide()
	go_home()

# What each tool says for itself.
func at_home() -> bool:
	return false

func go_home() -> void:
	pass

# Someone is on it.
func in_use() -> bool:
	return false

# Why it can't be taken into the hands, or nothing.
func take_blocker() -> String:
	return ""

# Why the hooks can't bring it back, or nothing.
func fetch_blocker() -> String:
	return ""

# Draw it as it looks in the hands, and place that in the view.
func _draw_held(_parent: Node3D) -> void:
	pass

# {"problem"} and, when a spot was found at all, {"pose"}.
func _find_spot() -> Dictionary:
	return {}

# Changes when the preview has to be drawn anew.
func _spot_shape() -> String:
	return ""

func _draw_preview(_parent: Node3D) -> void:
	pass

func _set_down() -> void:
	pass

func take() -> bool:
	var reason := take_blocker()
	if reason:
		notice.emit(reason)
		return false
	if town.line.hands_full():
		return false
	carried = true
	town.line.held_gear = title
	collision_layer = 0
	hide()
	_held.show()
	cue.emit("pickup")
	notice.emit("")
	return true

# E on the hooks with empty hands.
func fetch() -> void:
	if at_home() or in_use():
		return
	var reason := fetch_blocker()
	if reason:
		notice.emit(reason)
		return
	go_home()
	cue.emit("pickup")
	notice.emit("The %s is back on its %s" % [title, home_word])

func aim() -> void:
	spot = _find_spot()
	if not spot.has("pose"):
		_ghost.hide()
		return
	var shape := _spot_shape()
	if shape != _ghost_shape:
		_ghost_shape = shape
		for child in _ghost.get_children():
			_ghost.remove_child(child)
			child.queue_free()
		_draw_preview(_ghost)
		for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
			if mesh is Label3D:
				mesh.hide()
				continue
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
	_set_down()
	cue.emit("detach")
	notice.emit("")
	return true

func rotate_quarter() -> void:
	turn = (turn + 1) % 4
	aim()

# Stand or hang it at `pose`. Returns the node to draw it under; _placed() finishes the job.
func _place(pose: Transform3D, hung: bool) -> Node3D:
	carried = false
	# Hung up it belongs to the hooks and goes where the workshop goes.
	var keeper: Node = hooks if hung else town
	if get_parent() != keeper:
		reparent(keeper)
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
	return _art

func _placed() -> void:
	_held.hide()
	_ghost.hide()
	if town.line.held_gear == title:
		town.line.held_gear = ""
	show()
