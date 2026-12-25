extends RefCounted

const CREAM := "f3deb4"
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const INK := Sol.INK
const BRASS := "c8914f"
const AMBER := "ffc26a"
const FACE := Vector3(90, 0, 0)

var _dial: MeshInstance3D
var _needle: MeshInstance3D
var _station: Label3D
var _volume: Node3D
var _tuner: Node3D
var _bars: Array[MeshInstance3D] = []

func build(root: Node3D) -> void:
	# All dimensions are local to the set, with the speaker facing +Z.
	var fixed := Geo.group(root, Vector3.ZERO, "Receiver")
	_shelf(fixed)
	_case(fixed)
	_speaker(fixed)
	_controls(fixed, root)
	Geo.batch_static(fixed)

func display(power: bool, level: int, station: String) -> void:
	var fm := station == "Frontier FM"
	_dial.material_override = Geo.material(AMBER if power else "66533f", power, true)
	_station.text = station.to_upper() if power else "OFF"
	_station.modulate = Color("492713" if power else CREAM)
	_needle.position.x = 0.276 if fm else 0.097
	_volume.rotation_degrees.z = 134 - (level - 1) * 67 if power else 151
	_tuner.rotation_degrees.z = -72 if fm else 72
	for i in _bars.size():
		var lit := power and i < level
		_bars[i].material_override = Geo.material("a6f5ce" if lit else "485250", lit, true)

func _shelf(root: Node3D) -> void:
	Geo.box(root, Vector3(1.02, 0.046, 0.66), Vector3(0, -0.267, -0.09), Geo.STEEL)
	Geo.box(root, Vector3(1.024, 0.019, 0.012), Vector3(0, -0.26, 0.24), Sol.ORANGE)
	for side in [-1, 1]:
		var x: float = side * 0.327
		Geo.box(root, Vector3(0.102, 0.48, 0.036), Vector3(x, -0.35, -0.343), Geo.DARK)
		Geo.box(root, Vector3(0.058, 0.052, 0.59), Vector3(x, -0.425, -0.132), Geo.STEEL, false, Vector3(-28, 0, 0))
		Geo.drum(root, 0.023, 0.014, Vector3(x, -0.16, -0.32), Geo.EDGE, FACE, 6)
		Geo.box(root, Vector3(0.091, 0.03, 0.221), Vector3(x, -0.23, 0), Geo.RUBBER)

func _case(root: Node3D) -> void:
	# The rounded corners of the pressed shell continue around the back.
	Sol.Finish.plate(root, Vector3(0.82, 0.44, 0.32), Vector3.ZERO, Sol.Finish.CREAM, 0.042)
	for side in [-1, 1]:
		var x: float = side * 0.402
		Geo.box(root, Vector3(0.024, 0.302, 0.04), Vector3(x, 0, -0.105), Sol.Finish.IRON)
		for i in 6:
			Geo.box(root, Vector3(0.006, 0.011, 0.115), Vector3(side * 0.411, 0.063 - i * 0.026, 0.018), INK)
		for y: float in [-0.176, 0.176]:
			Geo.drum(root, 0.009, 0.007, Vector3(side * 0.37, y, 0.161), Geo.STEEL, FACE, 6)
		Geo.box(root, Vector3(0.05, 0.026, 0.087), Vector3(side * 0.193, 0.228, 0), Geo.STEEL)
		Geo.box(root, Vector3(0.032, 0.069, 0.054), Vector3(side * 0.193, 0.267, 0), Sol.Finish.IRON)
	Geo.box(root, Vector3(0.418, 0.036, 0.054), Vector3(0, 0.3, 0), Sol.Finish.IRON)
	Geo.box(root, Vector3(0.313, 0.042, 0.06), Vector3(0, 0.301, 0), Geo.RUBBER)
	Geo.drum(root, 0.033, 0.024, Vector3(-0.318, 0.227, -0.085), Geo.DARK)
	var aerial := Geo.group(root, Vector3(-0.318, 0.237, -0.085), "Aerial")
	aerial.rotation_degrees.z = 19
	Geo.drum(aerial, 0.011, 0.259, Vector3.UP * 0.125, Geo.EDGE)
	Geo.drum(aerial, 0.014, 0.017, Vector3.UP * 0.25, BRASS)
	Geo.drum(aerial, 0.006, 0.26, Vector3.UP * 0.386, CREAM)
	Geo.drum(aerial, 0.014, 0.032, Vector3.UP * 0.52, Sol.ORANGE)

func _speaker(root: Node3D) -> void:
	const X := -0.201
	Geo.drum(root, 0.178, 0.021, Vector3(X, 0, 0.166), Sol.Finish.IRON, FACE, 48)
	Geo.drum(root, 0.162, 0.011, Vector3(X, 0, 0.18), BRASS, FACE, 48)
	Geo.drum(root, 0.155, 0.012, Vector3(X, 0, 0.185), Geo.RUBBER, FACE, 48)
	# Each louvre ends inside the brass ring, with the dark cone visible through it.
	for i in range(-7, 8):
		var y := 0.02 * i
		var width := 2.0 * sqrt(0.155 * 0.155 - y * y)
		Geo.box(root, Vector3(width, 0.011, 0.01), Vector3(X, y, 0.194), Sol.Finish.IRON, false, Vector3(-15, 0, 0))
	Sol.Finish.plate(root, Vector3(0.116, 0.109, 0.018), Vector3(X, 0, 0.204), Sol.Finish.CREAM, 0.009)
	Sol.badge(root, Vector3(X, 0, 0.215), 0.093)

func _controls(fixed: Node3D, root: Node3D) -> void:
	Geo.label(fixed, "S U N F I N C H", Vector3(0.18, 0.174, 0.163), 0.034, INK)
	Geo.box(fixed, Vector3(0.359, 0.132, 0.022), Vector3(0.177, 0.072, 0.163), Sol.Finish.IRON)
	_dial = Geo.box(root, Vector3(0.331, 0.103, 0.009), Vector3(0.177, 0.072, 0.176), AMBER)
	for i in 31:
		var length := 0.024 if i % 5 == 0 else 0.012
		Geo.box(fixed, Vector3(0.003, length, 0.004), Vector3(0.027 + i * 0.01, 0.118 - length / 2, 0.182), INK)
	Geo.box(fixed, Vector3(0.314, 0.003, 0.004), Vector3(0.177, 0.09, 0.182), INK)
	_needle = Geo.box(root, Vector3(0.007, 0.048, 0.005), Vector3(0, 0.103, 0.187), "cd4323")
	_station = Geo.label(root, "", Vector3(0.177, 0.051, 0.184), 0.045, INK)
	_volume = _knob(fixed, root, 0.067, "VOL", Sol.ORANGE)
	_tuner = _knob(fixed, root, 0.287, "TUNE", Sol.Finish.IRON)
	Geo.box(fixed, Vector3(0.056, 0.104, 0.015), Vector3(0.177, -0.082, 0.164), INK)
	for i in 5:
		_bars.append(Geo.box(root, Vector3(0.035, 0.011, 0.007), Vector3(0.177, -0.116 + i * 0.017, 0.174), INK))

func _knob(fixed: Node3D, root: Node3D, x: float, caption: String, color: String) -> Node3D:
	var pos := Vector3(x, -0.082, 0.166)
	Geo.drum(fixed, 0.057, 0.016, pos, Geo.RUBBER, FACE, 24)
	Geo.drum(fixed, 0.054, 0.01, pos + Vector3.BACK * 0.012, Sol.Finish.STEEL, FACE, 36)
	Geo.drum(fixed, 0.049, 0.034, pos + Vector3.BACK * 0.029, color, FACE, 36, 0.94)
	Geo.label(fixed, caption, Vector3(x, -0.169, 0.163), 0.028, INK)
	for i in range(-4, 5):
		var angle := i * 33.5
		var tick := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(angle)) * 0.066
		Geo.box(fixed, Vector3(0.004, 0.011, 0.004), pos + tick, INK, false, Vector3(0, 0, angle))
	var marker := Geo.group(root, pos + Vector3.BACK * 0.046, caption)
	Geo.box(marker, Vector3(0.009, 0.032, 0.006), Vector3.UP * 0.03, CREAM)
	return marker
