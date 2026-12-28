class_name CordlessTool
extends Node3D

# A chunky cordless tool in Sol's colours, with its battery under the grip. The origin is the mouth of the
# bit or socket; the tool points along -Z and everything on "spin" turns while it works.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const CREAM := "e2d4b8"
const SIZE := 0.72 # In the hand, beside the hand tools.
const AXIS := Vector3(90, 0, 0) # Lays a drum along the tool.

# Set by each tool before it enters the tree.
var rest := Vector3.ZERO
var working_offset := Vector3.ZERO
var pose := Vector3.ZERO # Degrees: nose up, then turned in towards the aim.
var turns := 6.0 # Of the bit, each second.
var spin: Node3D
var weight := 0.0

func _ready() -> void:
	scale = Vector3.ONE * SIZE
	spin = Geo.group(self, Vector3.ZERO, "Spin")
	var body := Geo.group(self, Vector3.ZERO, "Body")
	_build(spin, body)
	Geo.batch_static(spin)
	Geo.batch_static(body)
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animate(0.0, false)

func _build(_spin: Node3D, _body: Node3D) -> void:
	pass

func animate(delta: float, working: bool) -> void:
	if not visible and weight == 0.0:
		return
	weight = move_toward(weight, 1.0 if working else 0.0, delta * 9.0)
	if working:
		spin.rotation.z = fmod(spin.rotation.z - TAU * turns * delta, TAU)
	position = rest + weight * working_offset + _shake() * weight
	rotation_degrees = pose

func _shake() -> Vector3:
	return Vector3.ZERO

# The rubber grip with its orange trigger, and the battery it stands on. "at" is where it leaves the housing.
func _grip(body: Node3D, at: Vector3, width: float) -> void:
	var grip := Geo.group(body, at, "Grip")
	grip.rotation_degrees.x = -13
	Geo.rounded_box(grip, Vector3(width, 0.092, 0.042), Vector3(0, -0.047, 0), Geo.RUBBER, 0.012)
	Geo.box(grip, Vector3(width + 0.002, 0.05, 0.012), Vector3(0, -0.052, 0.016), Geo.DARK)
	Geo.rounded_box(grip, Vector3(0.014, 0.028, 0.016), Vector3(0, -0.026, -0.024), Sol.ORANGE, 0.005)
	var pack := width + 0.022
	Geo.rounded_box(grip, Vector3(pack - 0.008, 0.016, 0.06), Vector3(0, -0.092, -0.004), Geo.STEEL, 0.006)
	Geo.rounded_box(grip, Vector3(pack, 0.042, 0.078), Vector3(0, -0.118, -0.006), Geo.DARK, 0.009)
	Geo.box(grip, Vector3(pack + 0.002, 0.007, 0.064), Vector3(0, -0.102, -0.006), Sol.ORANGE)
	for side: int in [-1, 1]:
		Geo.box(grip, Vector3(0.002, 0.017, 0.04), Vector3(side * pack * 0.5, -0.119, -0.006), CREAM)

# Sol's mark on the side towards the player.
func _badge(body: Node3D, at: Vector3, width: float) -> void:
	var side := Geo.group(body, at, "Maker")
	side.rotation_degrees.y = -90
	Sol.badge(side, Vector3.ZERO, width)
