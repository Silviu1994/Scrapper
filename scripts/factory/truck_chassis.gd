extends RefCounted

# What the truck rolls on: big wheels under arched mudguards, the frame beams that run under trailer
# and cab alike, side skirts, a fuel tank and the rear bumper. All of it stays below the floor.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Layout := preload("res://scripts/factory/truck_layout.gd")
const RADIUS := 0.54 # The tyre's top is level with the floor.
const WIDTH := 0.42
const AXLE := Vector3(0, 0, 90)
const CAB_AXLE := 1.15 # From the cab's rear face.
const REACH := RADIUS + 0.09 # Of a mudguard, forward and back of its axle.

static func build(truck: Node3D, panels: int) -> void:
	var long := Layout.length(panels)
	var cab := Layout.cab_start(panels)
	var end := Layout.front(panels)
	var axle := Layout.GROUND + RADIUS
	for side: int in [-1, 1]:
		# The frame rail, one piece from the ramp to the front bumper.
		Geo.box(truck, Vector3(0.28, 0.3, end - 0.35), Vector3(side * 1.55, -0.5, end * 0.5), Geo.DARK)
		Geo.box(truck, Vector3(0.3, 0.035, end - 0.35), Vector3(side * 1.55, -0.34, end * 0.5), Finish.IRON)
		for z: float in Layout.axles(panels):
			wheel(truck, Vector3(side * 2.96, axle, z), side)
		wheel(truck, Vector3(side * 2.72, axle, cab + CAB_AXLE), side)
		var spans := _spans(Layout.axles(panels))
		for span: Vector2 in spans:
			_guard(truck, side, 3.0, span)
		_guard(truck, side, 2.8, Vector2(cab + CAB_AXLE - REACH, cab + CAB_AXLE + REACH))
		# Skirts close the sides between the wheels.
		var from := 0.3
		for span: Vector2 in spans + [Vector2(long - 0.06, long - 0.06)]:
			if span.x - from > 0.2:
				_skirt(truck, side, from, span.x)
			from = span.y
		# One collision along each side keeps everyone out from under the floor.
		Geo.solid(truck, Vector3(0.9, 0.98, long - 0.4), Vector3(side * 2.72, -0.57, long * 0.5 + 0.2))
		Geo.solid(truck, Vector3(0.9, 0.98, Layout.CAB_DEPTH), Vector3(side * 2.4, -0.57, cab + Layout.CAB_DEPTH * 0.5))
		# Tail lamps and mud flaps.
		Geo.box(truck, Vector3(0.62, 0.3, 0.16), Vector3(side * 2.4, -0.44, 0.16), Geo.DARK)
		Geo.box(truck, Vector3(0.22, 0.14, 0.04), Vector3(side * 2.52, -0.44, 0.07), "e2502c", false, Vector3.ZERO, true)
		Geo.box(truck, Vector3(0.22, 0.14, 0.04), Vector3(side * 2.27, -0.44, 0.07), "ffb458", false, Vector3.ZERO, true)
	for z: float in Layout.axles(panels) + [cab + CAB_AXLE]:
		Geo.drum(truck, 0.09, 5.3, Vector3(0, axle, z), Geo.DARK, AXLE, 10)
		Geo.drum(truck, 0.24, 0.34, Vector3(0, axle, z), Finish.IRON, AXLE, 16)
	# Cross members, and the coupling the trailer rides on under the passage.
	for i in int(end / 1.9):
		Geo.box(truck, Vector3(3.1, 0.14, 0.16), Vector3(0, -0.5, 0.9 + i * 1.9), Geo.DARK)
	Geo.drum(truck, 0.58, 0.1, Vector3(0, -0.34, long + 0.3), Geo.STEEL, Vector3.ZERO, 24)
	Geo.drum(truck, 0.18, 0.16, Vector3(0, -0.34, long + 0.3), Sol.ORANGE, Vector3.ZERO, 12)
	# A fuel tank on the far side, between the axle groups.
	var tank := (3.45 + REACH + long - 1.4 - REACH) * 0.5 if panels < 5 else 5.4
	Geo.drum(truck, 0.33, 1.3, Vector3(2.66, -0.45, tank), Geo.STEEL, Vector3(90, 0, 0), 24)
	for end_cap: int in [-1, 1]:
		Geo.drum(truck, 0.345, 0.07, Vector3(2.66, -0.45, tank + end_cap * 0.5), Geo.DARK, Vector3(90, 0, 0), 24)
	Geo.drum(truck, 0.07, 0.06, Vector3(2.88, -0.21, tank + 0.25), Sol.ORANGE, Vector3(0, 0, -45), 10)

# Neighbouring axles share one mudguard.
static func _spans(axles: Array[float]) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	for z in axles:
		if spans and z - REACH <= spans[-1].y + 0.1:
			spans[-1].y = z + REACH
		else:
			spans.append(Vector2(z - REACH, z + REACH))
	return spans

static func _guard(truck: Node3D, side: int, body: float, span: Vector2) -> void:
	var mid := (span.x + span.y) * 0.5
	var long := span.y - span.x
	var x := side * (body + 0.01)
	Geo.box(truck, Vector3(0.38, 0.045, long), Vector3(x, 0.022, mid), Geo.DARK)
	Geo.box(truck, Vector3(0.03, 0.05, long), Vector3(side * (body + 0.19), 0.02, mid), Sol.ORANGE)
	for end: int in [-1, 1]:
		var at := mid + end * (long * 0.5 + 0.1)
		Geo.box(truck, Vector3(0.38, 0.045, 0.33), Vector3(x, -0.095, at), Geo.DARK, false, Vector3(end * 50, 0, 0))

static func _skirt(truck: Node3D, side: int, from: float, to: float) -> void:
	var mid := (from + to) * 0.5
	var long := to - from - 0.1
	Geo.box(truck, Vector3(0.12, 0.34, long), Vector3(side * 2.9, -0.19, mid), Geo.DARK)
	Geo.box(truck, Vector3(0.015, 0.06, long - 0.1), Vector3(side * 2.968, -0.26, mid), Finish.STEEL)
	for i in int(long / 0.5):
		Geo.box(truck, Vector3(0.014, 0.075, 0.12), Vector3(side * 2.968, -0.1, from + 0.3 + i * 0.5), "ffb458" if i == 0 else Geo.RUBBER, false, Vector3.ZERO, i == 0)

# A tyre with tread blocks, a dished rim and a capped hub. "side" says which way its face looks.
static func wheel(truck: Node3D, at: Vector3, side: int) -> void:
	var face := at + Vector3(side * WIDTH * 0.5, 0, 0)
	Geo.drum(truck, RADIUS - 0.035, WIDTH, at, Geo.RUBBER, AXLE, 32)
	for i in 22:
		var angle := TAU * i / 22.0
		var out := Vector3(0, cos(angle), sin(angle))
		for row: int in [-1, 1]:
			Geo.box(truck, Vector3(WIDTH * 0.46, 0.05, 0.095), at + out * (RADIUS - 0.03) + Vector3(row * WIDTH * 0.25, 0, 0),
					Geo.RUBBER, false, Vector3(rad_to_deg(angle), row * 9, 0))
	Geo.drum(truck, RADIUS - 0.11, 0.03, face + Vector3(side * 0.004, 0, 0), Geo.DARK, AXLE, 32)
	Geo.drum(truck, RADIUS - 0.21, 0.04, face + Vector3(side * 0.012, 0, 0), Finish.STEEL, AXLE, 32)
	Geo.drum(truck, RADIUS - 0.29, 0.046, face + Vector3(side * 0.016, 0, 0), Geo.STEEL, AXLE, 32)
	Geo.drum(truck, 0.11, 0.09, face + Vector3(side * 0.04, 0, 0), Sol.ORANGE, AXLE, 16)
	Geo.drum(truck, 0.065, 0.13, face + Vector3(side * 0.05, 0, 0), Geo.DARK, AXLE, 12)
	for i in 8:
		var angle := TAU * i / 8.0
		var out := Vector3(0, cos(angle), sin(angle))
		Geo.drum(truck, 0.024, 0.05, face + out * 0.165 + Vector3(side * 0.035, 0, 0), Geo.EDGE, AXLE, 6)
		Geo.drum(truck, 0.038, 0.012, face + out.rotated(Vector3.RIGHT, TAU / 16.0) * (RADIUS - 0.155) + Vector3(side * 0.024, 0, 0), Geo.DARK, AXLE, 10)
