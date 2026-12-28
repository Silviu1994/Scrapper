extends Node3D

const REST := Vector3(0.126, -0.035, -0.342)
const STEEL := "bfc7cb"
const ENAMEL := "e2d4b8"

var weight := 0.0
var turn := 0.0

func _ready() -> void:
	name = "Screwdriver"
	# The local origin is the point of the cross tip. Everything turns on the shank.
	for i in 2:
		Geo.box(self, Vector3(0.011, 0.012, 0.0028), Vector3(0, -0.009, 0), Geo.STEEL, false, Vector3(0, i * 90, 0))
	Geo.drum(self, 0.0058, 0.016, Vector3(0, -0.008, 0), Geo.DARK, Vector3.ZERO, 8, 0.25)
	Geo.drum(self, 0.0065, 0.094, Vector3(0, -0.062, 0), STEEL, Vector3.ZERO, 8)
	Geo.drum(self, 0.009, 0.016, Vector3(0, -0.102, 0), Geo.STEEL, Vector3.ZERO, 6)
	Geo.drum(self, 0.016, 0.012, Vector3(0, -0.113, 0), Geo.RUBBER, Vector3.ZERO, 12, 0.7)
	# Flared safety collar, ridged ferrule and cream enamel grip with rubber ribs.
	Geo.drum(self, 0.026, 0.012, Vector3(0, -0.124, 0), Geo.ORANGE, Vector3.ZERO, 12, 0.8)
	Geo.drum(self, 0.023, 0.019, Vector3(0, -0.139, 0), ENAMEL)
	for i in 3:
		Geo.drum(self, 0.024, 0.002, Vector3(0, -0.133 - i * 0.005, 0), Geo.RUBBER)
	Geo.drum(self, 0.031, 0.018, Vector3(0, -0.157, 0), ENAMEL, Vector3.ZERO, 12, 0.74)
	Geo.drum(self, 0.031, 0.112, Vector3(0, -0.222, 0), ENAMEL)
	for i in 6:
		var angle := i * TAU / 6.0
		var rot := Vector3(0, rad_to_deg(angle), 0)
		var edge := Vector3.BACK.rotated(Vector3.UP, angle)
		Geo.box(self, Vector3(0.014, 0.104, 0.005), edge * 0.03 + Vector3.DOWN * 0.217, Geo.RUBBER, false, rot)
		# A single amber index mark makes each revolution easy to follow.
		Geo.box(self, Vector3(0.009, 0.013, 0.002), edge * 0.033 + Vector3.DOWN * 0.18,
				Geo.ORANGE if i == 0 else Geo.PAINT, false, rot)
	Geo.drum(self, 0.028, 0.012, Vector3(0, -0.284, 0), Geo.ORANGE, Vector3.ZERO, 12, 1.1)
	Geo.drum(self, 0.018, 0.003, Vector3(0, -0.292, 0), STEEL, Vector3.ZERO, 12)
	Geo.batch_static(self)
	for mesh: GeometryInstance3D in get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animate(0.0, false)

func animate(delta: float, working: bool) -> void:
	if not visible and weight == 0.0:
		return
	weight = move_toward(weight, 1.0 if working else 0.0, delta * 9.0)
	if working:
		turn = fmod(turn + TAU * 2.0 * delta / ScrapLine.SETTINGS.hand_seconds.screwdriver, TAU)
	position = REST + weight * Vector3(-0.078, 0.016, -0.018)
	basis = Basis(Vector3.BACK, 0.58) * Basis(Vector3.RIGHT, -0.52) * Basis(Vector3.UP, turn)
