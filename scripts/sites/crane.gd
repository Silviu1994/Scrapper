extends Node3D

# A tower crane over the neighbouring works. Its jib swings slowly, so that the view is not a picture.
# Scenery only: nothing to walk into, and nobody in its cab.
const SWING := 35.0 # Degrees to each side.
const PERIOD := 80.0 # Seconds there and back.
const JIB := 17.0
const TAIL := 6.0
const DEPTH := 1.1 # Of the jib's truss.
const BAY := 1.0 # One diagonal of it.
const HOOK_AT := 12.0 # Along the jib.
const DROP := 5.0 # Length of the cable.

var _top: Node3D
var _home := 0.0
var _time := 0.0

# `degrees` is where the jib points in the middle of its swing, local +Z at 0.
func build(height: float, degrees: float, frame: String, iron: String, paint: String) -> void:
	_home = degrees
	Geo.box(self, Vector3(3.2, 0.6, 3.2), Vector3(0, 0.3, 0), iron)
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.7, 0.7]:
			Geo.box(self, Vector3(0.2, height, 0.2), Vector3(x, height * 0.5, z), paint)
	var rise := 2.0
	var long := Vector2(1.4, rise).length()
	var lean := rad_to_deg(atan2(1.4, rise))
	for i in int(height / rise):
		var y := rise * (i + 0.5)
		var way := 1.0 if i % 2 else -1.0
		for side: float in [-0.7, 0.7]:
			Geo.box(self, Vector3(1.4, 0.09, 0.09), Vector3(0, y + rise * 0.5, side), frame)
			Geo.box(self, Vector3(0.09, 0.09, 1.4), Vector3(side, y + rise * 0.5, 0), frame)
			Geo.box(self, Vector3(0.08, long, 0.08), Vector3(0, y, side), frame, false, Vector3(0, 0, way * lean))
			Geo.box(self, Vector3(0.08, long, 0.08), Vector3(side, y, 0), frame, false, Vector3(way * lean, 0, 0))
	Geo.batch_static(self)
	_top = Geo.group(self, Vector3(0, height, 0), "Top")
	_top.rotation.y = deg_to_rad(_home)
	_head(frame, iron, paint)
	Geo.batch_static(_top)

func _head(frame: String, iron: String, paint: String) -> void:
	Geo.drum(_top, 1.2, 0.4, Vector3(0, 0.2, 0), iron)
	# The cab, with dark windows.
	Geo.box(_top, Vector3(1.3, 1.5, 1.7), Vector3(1.25, 1.1, 0.5), paint)
	Geo.box(_top, Vector3(1.34, 0.65, 1.2), Vector3(1.25, 1.3, 0.8), "3a4a52")
	Geo.box(_top, Vector3(1.5, 0.14, 1.9), Vector3(1.25, 1.92, 0.5), iron)
	# The jib and its tail: two lower chords, one above and diagonals between.
	var whole := JIB + TAIL
	var middle := (JIB - TAIL) * 0.5
	for x: float in [-0.45, 0.45]:
		Geo.box(_top, Vector3(0.14, 0.14, whole), Vector3(x, 0.5, middle), paint)
	Geo.box(_top, Vector3(0.14, 0.14, whole - 2.0), Vector3(0, 0.5 + DEPTH, middle), paint)
	var long := Vector2(BAY * 0.5, DEPTH).length()
	var lean := rad_to_deg(atan2(BAY * 0.5, DEPTH))
	for i in int((whole - 2.0) / BAY):
		var z := -TAIL + 1.0 + BAY * (i + 0.5)
		for half: int in [-1, 1]:
			Geo.box(_top, Vector3(0.07, long, 0.07), Vector3(0, 0.5 + DEPTH * 0.5, z + half * BAY * 0.25), frame,
					false, Vector3(-half * lean, 0, 0))
		Geo.box(_top, Vector3(0.9, 0.08, 0.08), Vector3(0, 0.5, z), frame)
	# The mast head and the two stays that hang the jib from it.
	var peak := 3.6
	Geo.box(_top, Vector3(0.3, peak, 0.3), Vector3(0, peak * 0.5, 0), paint)
	for end: float in [JIB * 0.7, -TAIL + 0.6]:
		var run := Vector2(end, peak - 0.5 - DEPTH)
		Geo.box(_top, Vector3(0.06, 0.06, run.length()), Vector3(0, 0.5 + DEPTH + run.y * 0.5, end * 0.5), iron,
				false, Vector3(rad_to_deg(atan2(run.y, end)) if end > 0.0 else rad_to_deg(atan2(-run.y, -end)), 0, 0))
	Geo.box(_top, Vector3(1.4, 1.0, 1.6), Vector3(0, 0.2, -TAIL + 1.0), iron)
	# The trolley, its cable, the hook block and a crate under it.
	Geo.box(_top, Vector3(1.0, 0.25, 0.8), Vector3(0, 0.3, HOOK_AT), iron)
	Geo.box(_top, Vector3(0.05, DROP, 0.05), Vector3(0, 0.2 - DROP * 0.5, HOOK_AT), iron)
	Geo.box(_top, Vector3(0.45, 0.6, 0.3), Vector3(0, -DROP, HOOK_AT), "e0a92f")
	Geo.box(_top, Vector3(0.05, 1.0, 0.05), Vector3(0, -DROP - 0.8, HOOK_AT), iron)
	Geo.box(_top, Vector3(1.8, 1.2, 1.8), Vector3(0, -DROP - 1.9, HOOK_AT), "c2ad8c")
	Geo.box(_top, Vector3(1.86, 0.16, 1.86), Vector3(0, -DROP - 1.6, HOOK_AT), paint)

func _process(delta: float) -> void:
	_time += delta
	_top.rotation.y = deg_to_rad(_home + SWING * sin(TAU * _time / PERIOD))
