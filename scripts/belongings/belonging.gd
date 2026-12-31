extends Gear

# One of the player's own things while it is out of the bag: seen in both hands, with a faint outline
# where it goes. It can only be set down there, or go back in the bag. In its place the cab draws it.
const Cabin := preload("res://scripts/factory/cabin.gd")
const PictureArt := preload("res://scripts/gear/picture_art.gd")
const OUTLINE := Color("2fe6c4")
const FAINT := 0.42
const AIMED := 0.7
const PULSE := 0.12 # How far the fill breathes either way, once in PERIOD seconds.
const PERIOD := 2.4
const EDGE := Color("10b59a") # Corners round the place, to be seen on the cream pillow and the black dash alike.
const EDGE_THICK := 0.008
const EDGE_LONG := 0.05
const EDGE_OUT := 0.012

var row := {} # Its row of THINGS.
var belongings: Node3D
var _glow := FAINT
var _time := 0.0

func _draw_held(parent: Node3D) -> void:
	parent.position = row.held
	parent.scale = Vector3.ONE * float(row.size)
	if row.key == "car":
		parent.rotation_degrees = Vector3(10, -25, 0)
	_draw(parent)

# As it is drawn in its place, around that place.
func _draw(parent: Node3D) -> void:
	match row.key:
		"picture":
			PictureArt.build(parent)
		"bear":
			Cabin._toy(parent, "teddy_bear", Cabin.BEAR, "Toy", Vector3.ZERO, Vector3.ZERO)
		"car":
			Cabin._toy(parent, "toy_car", Cabin.CAR, "Toy", Vector3.ZERO, Vector3.ZERO)
		"plant":
			Cabin._plant(parent, Vector3.ZERO)
			Geo.batch_static(parent)

func at_home() -> bool:
	return not carried

# Home is the bag.
func go_home() -> void:
	carried = false
	if town.line.held_gear == title:
		town.line.held_gear = ""
	hooks.collision_layer = 0
	_held.hide()
	_ghost.hide()

func take() -> bool:
	if not super():
		return false
	hooks.collision_layer = 2
	aim()
	return true

# The outline shows its place all the while, and brighter when it is aimed at. "problem" is the line at
# the foot of the screen.
func aim() -> void:
	var there := player.tool.target == hooks
	spot = {"problem": label() if there else "%s   /   Set it on its outline" % label()}
	if not _ghost.get_child_count():
		_draw(_ghost)
		for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
			mesh.material_override = _fill
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_draw_corners(_ghost)
	_glow = AIMED if there else FAINT
	_fill.albedo_color = Color(OUTLINE, _glow)
	_ghost.global_transform = home
	_ghost.show()

func _process(delta: float) -> void:
	if carried:
		_time = fmod(_time + delta, PERIOD)
		_fill.albedo_color = Color(OUTLINE, _glow + PULSE * sin(TAU * _time / PERIOD))

# Three short bars at each corner of the box that is aimed at.
func _draw_corners(parent: Node3D) -> void:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = EDGE
	var box: AABB = (row.box as AABB).grow(EDGE_OUT)
	for i in 8:
		var corner := box.get_endpoint(i)
		var inward := (box.get_center() - corner).sign()
		for axis in 3:
			var size := Vector3.ONE * EDGE_THICK
			size[axis] = minf(EDGE_LONG, box.size[axis] * 0.3)
			var at := corner
			at[axis] += inward[axis] * size[axis] * 0.5
			var bar := Geo.box(parent, size, at, EDGE.to_html(false))
			bar.material_override = paint
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# G, and E on the outline.
func put() -> bool:
	if player.tool.target != hooks:
		notice.emit(elsewhere())
		return false
	return belongings.place(self)

# Its name as a card or a line begins with it.
func label() -> String:
	return title.left(1).to_upper() + title.substr(1)

func elsewhere() -> String:
	return "The %s goes on its own spot" % title

func rotate_quarter() -> void:
	pass
