extends CordlessTool

# The booth's wrench: a fat impact housing that drives a big round socket.
var _beat := 0.0

func _init() -> void:
	name = "ElectricWrench"
	rest = Vector3(0.124, -0.06, -0.37)
	working_offset = Vector3(-0.05, 0.022, -0.03)
	pose = Vector3(9, 27, 7)
	turns = 4.0

func animate(delta: float, working: bool) -> void:
	if working:
		_beat = fmod(_beat + delta * 17.0, 1.0)
	super(delta, working)

# The hammer's blows.
func _shake() -> Vector3:
	return Vector3(0, 0, sin(_beat * TAU) * 0.0035)

func _build(spin: Node3D, body: Node3D) -> void:
	# A deep socket with a six-sided mouth, on a square drive.
	Geo.drum(spin, 0.027, 0.044, Vector3(0, 0, 0.022), "bfc7cb", AXIS, 24)
	Geo.drum(spin, 0.018, 0.003, Vector3(0, 0, -0.0005), Geo.RUBBER, AXIS, 6)
	Geo.drum(spin, 0.028, 0.008, Vector3(0, 0, 0.03), Geo.DARK, AXIS, 24)
	Geo.box(spin, Vector3(0.008, 0.004, 0.02), Vector3(0, 0.0272, 0.013), Sol.ORANGE)
	Geo.box(spin, Vector3(0.017, 0.017, 0.024), Vector3(0, 0, 0.055), Geo.STEEL)
	Geo.drum(body, 0.026, 0.044, Vector3(0, 0, 0.086), Geo.STEEL, AXIS, 20, 1.45)
	Geo.drum(body, 0.042, 0.012, Vector3(0, 0, 0.113), Sol.ORANGE, AXIS, 24)
	Geo.drum(body, 0.042, 0.082, Vector3(0, 0, 0.158), CREAM, AXIS, 24)
	Geo.drum(body, 0.039, 0.022, Vector3(0, 0, 0.208), Geo.DARK, AXIS, 24, 0.78)
	for side: int in [-1, 1]:
		for i in 3:
			Geo.box(body, Vector3(0.004, 0.028, 0.005), Vector3(side * 0.0405, 0, 0.175 + i * 0.01), Geo.DARK)
	_badge(body, Vector3(-0.0428, 0.004, 0.144), 0.04)
	_grip(body, Vector3(0, -0.033, 0.168), 0.038)
