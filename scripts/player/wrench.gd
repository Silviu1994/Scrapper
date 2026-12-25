extends Node3D

const REST := Vector3(0.157, -0.067, -0.285)
const STEEL := "bfc7cb"

var collar: Node3D
var grip: Node3D
var phase := 0.0
var weight := 0.0

func _ready() -> void:
	name = "ManualWrench"
	# Pivot at the jaw opening. The knurled adjuster and sliding jaw face the player.
	var head := Geo.group(self, Vector3.ZERO, "Jaws")
	head.rotation_degrees.z = 13
	Geo.box(head, Vector3(0.071, 0.038, 0.021), Vector3(0, -0.037, 0), Geo.EDGE)
	for side: int in [-1, 1]:
		Geo.box(head, Vector3(0.027, 0.025, 0.019), Vector3(0.029 * side, -0.023, 0), STEEL, false, Vector3(0, 0, side * -30))
		Geo.box(head, Vector3(0.019, 0.041, 0.018), Vector3(0.032 * side, 0, 0), STEEL)
		Geo.box(head, Vector3(0.014, 0.014, 0.017), Vector3(0.032 * side, 0.02, 0), STEEL, false, Vector3(0, 0, 45))
		Geo.box(head, Vector3(0.003, 0.035, 0.017), Vector3(0.022 * side, 0.003, 0), Geo.STEEL)
	Geo.box(head, Vector3(0.065, 0.007, 0.022), Vector3(0, -0.019, 0), Geo.STEEL)
	Geo.box(head, Vector3(0.035, 0.019, 0.022), Vector3(0, -0.036, 0), Geo.RUBBER)
	for i in 6:
		Geo.drum(head, 0.009, 0.0035, Vector3(0.005 * (i - 2.5), -0.036, 0.008), STEEL, Vector3(0, 0, 80))
	Geo.box(self, Vector3(0.032, 0.1, 0.018), Vector3(0, -0.088, 0), STEEL)
	Geo.box(self, Vector3(0.039, 0.144, 0.024), Vector3(0, -0.147, 0), "e2d4b8")
	Geo.box(self, Vector3(0.026, 0.09, 0.026), Vector3(0, -0.155, 0), Geo.RUBBER)
	Geo.box(self, Vector3(0.034, 0.009, 0.027), Vector3(0, -0.1, 0), Geo.ORANGE)
	Geo.box(self, Vector3(0.034, 0.009, 0.027), Vector3(0, -0.207, 0), Geo.ORANGE)
	for i in 7:
		Geo.box(self, Vector3(0.04, 0.006, 0.027), Vector3(0, -0.116 - i * 0.014, 0), Geo.DARK, false, Vector3(0, 0, -15))
	Geo.drum(self, 0.007, 0.027, Vector3(0, -0.092, 0), Geo.DARK, Vector3(90, 0, 0), 6)
	Geo.drum(self, 0.0045, 0.028, Vector3(0, -0.092, 0), STEEL, Vector3(90, 0, 0), 6)
	collar = Geo.group(self, Vector3(0, -0.074, 0), "QuickRelease")
	Geo.box(collar, Vector3(0.048, 0.024, 0.03), Vector3.ZERO, "59666a")
	for y: float in [-0.005, 0.005]:
		Geo.box(collar, Vector3(0.049, 0.003, 0.031), Vector3(0, y, 0), Geo.LIGHT, false, Vector3.ZERO, true)
	collar.hide()
	grip = Geo.group(self, Vector3(0, -0.11, 0), "SpeedGrip")
	for i in 3:
		Geo.box(grip, Vector3(0.044, 0.005, 0.029), Vector3(0, -0.009 * i, 0), "ffce64", false, Vector3.ZERO, true)
	grip.hide()
	Geo.batch_static(head)
	Geo.batch_static(self)
	for child in find_children("*", "GeometryInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animate(0, false, 1)

func animate(delta: float, working: bool, rate: float) -> void:
	if working:
		phase = fmod(phase + TAU * delta * rate * 2.0, TAU)
	elif weight == 0:
		phase = 0.0
	weight = move_toward(weight, 1.0 if working else 0.0, delta * 9)
	position = REST + weight * Vector3(-0.045, 0.034, -0.036)
	rotation_degrees = Vector3(-12, -16 + weight * sin(phase) * 7, 24 - weight * cos(phase) * 22)
