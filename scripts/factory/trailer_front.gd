extends RefCounted

# The front wall of the trailer with its doorway, and the covered passage with flexible walls
# that bridges the gap to the cab.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Layout := preload("res://scripts/factory/truck_layout.gd")
const CANVAS := "4a4640"

static func build(truck: Node3D, panels: int) -> void:
	var long := Layout.length(panels)
	_wall(truck, long)
	_passage(truck, long)

static func _wall(truck: Node3D, long: float) -> void:
	var z := long - Layout.WALL_END * 0.5
	var half := Layout.DOOR_WIDTH * 0.5
	var high := Layout.DOOR_HEIGHT
	for side: int in [-1, 1]:
		var width := 3.0 - half
		Geo.box(truck, Vector3(width, 3.21, Layout.WALL_END), Vector3(side * (half + width * 0.5), 1.605, z), Finish.IRON, true)
		# Inside: a cream panel over a toe rail, and a lamp beside the door.
		Finish.plate(truck, Vector3(1.28, 2.05, 0.05), Vector3(side * 1.56, 1.3, long - 0.29), Finish.CREAM, 0.024)
		Geo.box(truck, Vector3(1.28, 0.14, 0.02), Vector3(side * 1.56, 2.57, long - 0.27), Sol.ORANGE)
		Geo.box(truck, Vector3(0.13, 0.42, 0.07), Vector3(side * 0.93, 1.78, long - 0.32), Geo.DARK)
		Geo.box(truck, Vector3(0.075, 0.32, 0.075), Vector3(side * 0.93, 1.78, long - 0.33), "ffdb8d", false, Vector3.ZERO, true)
		# Door frame, on both faces of the wall.
		for face: float in [long - 0.3, long + 0.035]:
			Geo.box(truck, Vector3(0.12, high + 0.06, 0.08), Vector3(side * (half + 0.055), high * 0.5, face), Sol.ORANGE)
		# Outside, towards the cab: ribbed cream panels and marker lamps.
		Finish.plate(truck, Vector3(1.66, 2.6, 0.06), Vector3(side * 2.05, 1.5, long + 0.01), Finish.CREAM, 0.028)
		for i in 4:
			Geo.box(truck, Vector3(1.4, 0.05, 0.03), Vector3(side * 2.05, 0.7 + i * 0.52, long + 0.052), Finish.STEEL)
		Geo.box(truck, Vector3(0.2, 0.1, 0.05), Vector3(side * 2.7, 3.02, long + 0.03), "ffb458", false, Vector3.ZERO, true)
	Geo.box(truck, Vector3(Layout.DOOR_WIDTH, 3.21 - high, Layout.WALL_END), Vector3(0, (3.21 + high) * 0.5, z), Finish.IRON, true)
	for face: float in [long - 0.3, long + 0.035]:
		Geo.box(truck, Vector3(Layout.DOOR_WIDTH + 0.22, 0.12, 0.08), Vector3(0, high + 0.05, face), Sol.ORANGE)
	Finish.plate(truck, Vector3(1.2, 0.3, 0.05), Vector3(0, 2.77, long - 0.29), Finish.CREAM, 0.024)
	Geo.label(truck, "S U N F I N C H", Vector3(0, 2.77, long - 0.322), 0.12, Sol.INK, 180)

static func _passage(truck: Node3D, long: float) -> void:
	var from := long
	var to := long + Layout.GAP
	var mid := (from + to) * 0.5
	var half := Layout.DOOR_WIDTH * 0.5
	var high := Layout.DOOR_HEIGHT
	# The floor runs from the trailer's deck to the cab's, with a hinged plate over each joint.
	Geo.box(truck, Vector3(Layout.DOOR_WIDTH + 0.4, 0.16, Layout.GAP + Layout.WALL_END * 2.0),
			Vector3(0, -0.085, mid), Geo.DARK, true)
	for i in 4:
		Geo.box(truck, Vector3(1.32, 0.008, 0.09), Vector3(0, 0.002, mid - 0.24 + i * 0.16), Geo.STEEL)
	for z: float in [from - 0.08, to + 0.08]:
		Geo.box(truck, Vector3(1.38, 0.014, 0.34), Vector3(0, 0.001, z), Finish.STEEL)
		for side: int in [-1, 1]:
			Geo.box(truck, Vector3(0.06, 0.018, 0.34), Vector3(side * 0.6, 0.002, z), Sol.ORANGE)
	# Canvas inside, and the folds of the bellows outside.
	for side: int in [-1, 1]:
		Geo.box(truck, Vector3(0.05, high, Layout.GAP + 0.06), Vector3(side * (half + 0.075), high * 0.5, mid), CANVAS)
		Geo.solid(truck, Vector3(0.24, high + 0.3, Layout.GAP + 0.04), Vector3(side * (half + 0.17), (high + 0.3) * 0.5, mid))
	Geo.box(truck, Vector3(Layout.DOOR_WIDTH + 0.2, 0.05, Layout.GAP + 0.06), Vector3(0, high + 0.075, mid), CANVAS)
	Geo.solid(truck, Vector3(Layout.DOOR_WIDTH + 0.5, 0.2, Layout.GAP + 0.04), Vector3(0, high + 0.2, mid))
	var folds := 7
	var deep := Layout.GAP / folds
	for i in folds:
		var z := from + deep * (i + 0.5)
		var out := 0.3 if i % 2 == 0 else 0.19
		var color := Geo.RUBBER if i % 2 == 0 else Geo.DARK
		for side: int in [-1, 1]:
			Geo.box(truck, Vector3(out, high + 0.1 + out, deep), Vector3(side * (half + 0.1 + out * 0.5), (high + 0.1 + out) * 0.5 - 0.06, z), color)
		Geo.box(truck, Vector3(Layout.DOOR_WIDTH + 0.2, out, deep), Vector3(0, high + 0.1 + out * 0.5, z), color)
	# A grab rail and a soft strip of light along one side.
	Geo.drum(truck, 0.022, Layout.GAP + 0.3, Vector3(half + 0.02, 1.05, mid), Finish.STEEL, Vector3(90, 0, 0), 10)
	Geo.box(truck, Vector3(0.02, 0.05, Layout.GAP - 0.1), Vector3(-half - 0.04, 2.2, mid), "ffdb8d", false, Vector3.ZERO, true)
	Geo.lamp(truck, Vector3(0, 2.15, mid), "ffd49c", 0.5, 2.0)
