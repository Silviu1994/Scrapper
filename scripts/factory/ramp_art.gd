extends RefCounted

# The ramp in its two halves. The long one hangs from the trailer's floor, its end folds back
# onto it. Both are drawn down the ramp along -Z, the walking surface at Y = 0 of the long one.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const RUN := Vector2(4, 1.08) # Out and down, lowered.
const INNER := 3.0 # To the fold: the height of the back it closes.
const HINGE := 0.115 # The fold's pin, over the walking surface, so the two sets of curbs clear.

static func length() -> float:
	return RUN.length()

static func outer() -> float:
	return length() - INNER

static func build(inner: Node3D, flap: Node3D) -> void:
	# `from` and `to` are distances down the ramp. A piece across the fold is cut in two there.
	var run := func(width: float, height: float, x: float, y: float, from: float, to: float, color: String) -> void:
		if from < INNER:
			var end := minf(to, INNER - 0.004)
			Geo.box(inner, Vector3(width, height, end - from), Vector3(x, y, -(from + end) * 0.5), color)
		if to > INNER:
			var start := maxf(from, INNER + 0.004)
			Geo.box(flap, Vector3(width, height, to - start), Vector3(x, y - HINGE, -(start + to) * 0.5 + INNER), color)
	var whole := length()
	run.call(3.95, 0.18, 0.0, -0.09, 0.0, whole, Geo.EDGE)
	run.call(3.45, 0.04, 0.0, -0.19, whole * 0.5 - 1.89, whole * 0.5 + 1.89, Finish.IRON)
	for i in 8:
		run.call(0.08, 0.075, (i - 3.5) * 0.42, -0.22, whole * 0.5 - 1.775, whole * 0.5 + 1.775, Geo.STEEL)
	for side: int in [-1, 1]:
		run.call(0.21, 0.09, side * 1.82, -0.22, whole * 0.5 - 1.955, whole * 0.5 + 1.955, Sol.ORANGE)
		run.call(0.24, 0.12, side * 1.85, 0.05, 0.0, whole, Sol.ORANGE)
		for i in 9:
			var at := 0.2 + i * 0.46
			var half := flap if at > INNER else inner
			var shift := Vector3(0, -HINGE, INNER) if at > INNER else Vector3.ZERO
			Geo.box(half, Vector3(0.25, 0.012, 0.14), Vector3(side * 1.85, 0.11, -at) + shift, Geo.DARK, false, Vector3(0, 20, 0))
	for i in 13:
		var at := 0.16 + i * 0.31
		run.call(3.23, 0.014, 0.0, 0.004, at - 0.045, at + 0.045, Geo.STEEL)
	Geo.box(inner, Vector3(3.46, 0.09, 0.88), Vector3(0, -0.29, -2.19), Geo.DARK)
	var fleet_name := Geo.label(inner, "S U N F I N C H", Vector3(0, -0.34, -2.19), 0.34, Geo.PAINT, 180)
	fleet_name.rotation.x = PI / 2
	_fold_hinges(inner, flap)
	_floor_hinges(inner)
	Geo.batch_static(inner)
	Geo.batch_static(flap)

# One on each curb: a leaf on each half and the knuckle they turn on.
static func _fold_hinges(inner: Node3D, flap: Node3D) -> void:
	var across := Vector3(0, 0, 90)
	for side: int in [-1, 1]:
		var x := side * 1.85
		Geo.box(inner, Vector3(0.2, 0.014, 0.17), Vector3(x, 0.117, -INNER + 0.11), Finish.IRON)
		Geo.box(flap, Vector3(0.2, 0.014, 0.17), Vector3(x, 0.002, -0.11), Finish.IRON)
		Geo.drum(inner, 0.042, 0.27, Vector3(x, HINGE, -INNER), Finish.STEEL, across, 16)
		for end: int in [-1, 1]:
			Geo.drum(inner, 0.052, 0.035, Vector3(x + end * 0.13, HINGE, -INNER), Geo.DARK, across, 16)
		for bolt in [0.07, 0.15]:
			Geo.drum(inner, 0.018, 0.012, Vector3(x, 0.127, -INNER + bolt), Geo.DARK, Vector3.ZERO, 6)
			Geo.drum(flap, 0.018, 0.012, Vector3(x, 0.012, -bolt), Geo.DARK, Vector3.ZERO, 6)

# Strap hinges along the bottom of the closed back.
static func _floor_hinges(inner: Node3D) -> void:
	for x: float in [-1.45, -0.55, 0.55, 1.45]:
		Geo.drum(inner, 0.075, 0.34, Vector3(x, -0.22, -0.08), Geo.DARK, Vector3(0, 0, 90), 16)
		Geo.drum(inner, 0.04, 0.39, Vector3(x, -0.22, -0.08), Finish.STEEL, Vector3(0, 0, 90), 12)
		Geo.box(inner, Vector3(0.17, 0.035, 0.52), Vector3(x, -0.275, -0.36), Geo.DARK)
		for bolt in [0.25, 0.53]:
			Geo.drum(inner, 0.028, 0.018, Vector3(x, -0.3, -bolt), Finish.STEEL, Vector3.ZERO, 6)
