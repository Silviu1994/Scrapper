extends RefCounted

const WEB := "233946"
const STEEL := "587381"
const GRIP := "82949a"
const SAFETY := "efb331"
const STEPS := 5

# The collision ramp and the two cuttable stringers belong to the assembly.
# These pressed treads, their side plates and bolt seats travel as one load.
static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var top := size.y * 0.5
	var width := size.z - 0.074
	if spec.kind == "stair_treads":
		var pitch: float = spec.pitch
		var interval := size.x / STEPS
		var run := interval * cos(pitch)
		# Center each level step on the walking plane. The half-rise at
		# either end keeps the same rhythm across adjoining sections.
		var uphill := -1.0 if pitch < 0 else 1.0
		var level := Basis(Vector3.BACK, -pitch)
		var rotation := Vector3(0, 0, -rad_to_deg(pitch))
		for i in STEPS:
			var center := Vector3((i + 0.5) * interval - size.x * 0.5, top, 0)
			_tread(root, center, level, rotation, run, width, uphill)
	else:
		_landing(root, size.x, width, top)
	for side: int in [-1, 1]:
		var edge := side * (size.z * 0.5 - 0.02)
		Geo.box(root, Vector3(size.x, size.y, 0.034), Vector3(0, 0, edge), WEB)
		Geo.box(root, Vector3(size.x, 0.024, 0.056), Vector3(0, -top + 0.012, edge - side * 0.012), STEEL)
	# Flush reinforcement pads leave room for the interactive heads on +Z.
	for point: Vector2 in spec.points:
		Geo.box(root, Vector3(0.16, 0.15, 0.012), Vector3(point.x, point.y, size.z * 0.5 - 0.006), GRIP)

static func _tread(root: Node3D, center: Vector3, level: Basis, rotation: Vector3,
		run: float, width: float, uphill: float) -> void:
	Geo.box(root, Vector3(run - 0.008, 0.045, width), center + level * Vector3(0, -0.027, 0),
		STEEL, false, rotation)
	# The leading fold faces down the stairs and is visible on the descent.
	Geo.box(root, Vector3(0.05, 0.058, width), center + level * Vector3(uphill * (0.026 - run * 0.5), -0.029, 0),
		SAFETY, false, rotation)
	for fraction: float in [-0.12, 0.1, 0.32]:
		Geo.box(root, Vector3(0.018, 0.009, width - 0.06), center + level * Vector3(uphill * run * fraction, -0.0045, 0),
			GRIP, false, rotation)

static func _landing(root: Node3D, length: float, width: float, top: float) -> void:
	Geo.box(root, Vector3(length, 0.06, width), Vector3(0, top - 0.035, 0), STEEL)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.055, 0.06, width), Vector3(side * (length - 0.055) * 0.5, top - 0.03, 0), SAFETY)
		Geo.box(root, Vector3(0.07, 0.11, width), Vector3(side * (length - 0.07) * 0.5, -0.035, 0), WEB)
	Geo.box(root, Vector3(length - 0.11, 0.01, 0.046), Vector3(0, top - 0.005, width * 0.5 - 0.023), SAFETY)
	var count := maxi(2, roundi(length / 0.1))
	for i in count:
		var x := ((i + 0.5) / count - 0.5) * (length - 0.12)
		Geo.box(root, Vector3(0.019, 0.01, width - 0.13), Vector3(x, top - 0.005, -0.023), GRIP)
