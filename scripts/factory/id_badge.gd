class_name IdBadge
extends Station

# Sol's ID card, clipped by its top edge: the logo, the holder's name and their job title. It is only
# seen, until it is made renamable and answers E. Its face looks along local +Z.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const SIZE := Vector3(0.26, 0.185, 0.008)
const FACE := SIZE.z * 0.5 + 0.0015 # Where the print lies.
const TEXT_WIDTH := SIZE.x - 0.016
const NAME_HEIGHT := 0.044
const PIXELS := 64 # The size the letters are drawn at.

var job := "Trainee"
var font := SystemFont.new()
var name_label: Label3D
var job_label: Label3D
var _collider := CollisionShape3D.new()

static func hang(parent: Node3D, at: Vector3, turned := 0.0) -> IdBadge:
	var badge := IdBadge.new()
	parent.add_child(badge)
	badge.position = at
	badge.rotation_degrees.y = turned
	return badge

func _init() -> void:
	name = "IdBadge"
	title = "ID badge"
	collision_layer = 0 # Nothing to aim at yet.
	font.font_names = SalvageHUD.FONTS
	font.font_weight = 700

func _ready() -> void:
	var art := Geo.group(self, Vector3.ZERO, "Art")
	Geo.rounded_box(art, SIZE, Vector3.ZERO, Geo.PAINT, 0.004)
	# An orange stripe along the top and the bottom, and the clip over the top edge.
	for side: int in [-1, 1]:
		Geo.box(art, Vector3(SIZE.x - 0.008, 0.016, 0.002), Vector3(0, side * (SIZE.y * 0.5 - 0.012), SIZE.z * 0.5), Sol.ORANGE)
	Sol.badge(art, Vector3(0, 0.043, FACE), 0.07)
	Geo.box(art, Vector3(0.05, 0.022, 0.018), Vector3(0, SIZE.y * 0.5 + 0.004, -0.001), Finish.STEEL)
	Geo.box(art, Vector3(0.018, 0.014, 0.02), Vector3(0, SIZE.y * 0.5 + 0.017, -0.001), Geo.DARK)
	Geo.batch_static(art)
	name_label = _print("", Vector3(0, -0.021, FACE), NAME_HEIGHT, Sol.INK)
	job_label = _print(job, Vector3(0, -0.062, FACE), 0.029, "8a4a22")
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x, SIZE.y, 0.03)
	_collider.shape = shape
	add_child(_collider)
	show_name()

# Writes the signed name, smaller if it is long.
func show_name() -> void:
	name_label.text = PlayerName.current()
	var wide := font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, PIXELS).x
	name_label.pixel_size = minf(NAME_HEIGHT / PIXELS, TEXT_WIDTH / maxf(wide, 1.0))

func make_renamable() -> void:
	collision_layer = 1

func prompt() -> String:
	return "[ E ]   Change your name"

func _print(caption: String, at: Vector3, height: float, color: String) -> Label3D:
	var label := Geo.label(self, caption, at, height, color)
	label.font = font
	return label
