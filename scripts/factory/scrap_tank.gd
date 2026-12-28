class_name ScrapTank
extends Node3D

# The smelter's scrap, waiting in a tank beside it: the pile behind a window marked at every
# hundred, and the count above it. Full, it lights up red. A pipe leads from its lid to the
# smelter. Local +Z faces out of the wall, local +X towards the ramp.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const AXIS := Vector3(90, 0, 0)
const WIDTH := 0.86
# How far it stands from the middle of the smelter: in the bay before it, clear of the rib between.
const BESIDE := 1.85
# The inside of the window: from the sill up to the full mark.
const LOW := 0.58
const HIGH := 1.74
const LEFT := -0.34
const RIGHT := 0.08
const LAYERS := 28
const PER_LAYER := 14
const METALS := ["8d9499", "6d747a", "b3b9ba", "55595c", "9e6a45", "c25a1c", "c9ac89", "7f8a8c"]

var line: ScrapLine
var readout: Label3D
var pile := MultiMesh.new()
var full := false
var _rim := StandardMaterial3D.new()
var _alarm: OmniLight3D

# "inlet" is the smelter's, seen from here. Without "usable" it only stands there, empty.
func setup(source: ScrapLine, inlet: Vector3, usable: bool) -> void:
	line = source
	name = "ScrapTank"
	var frame := Geo.group(self, Vector3.ZERO, "Casing")
	_casing(frame)
	_marks(frame)
	_pipe(frame, inlet)
	Geo.batch_static(frame)
	_pile()
	_glass()
	_alarm = OmniLight3D.new()
	_alarm.position = Vector3(0, 1.9, 0.7)
	_alarm.light_color = Color("ff3b24")
	_alarm.light_energy = 0.7
	_alarm.omni_range = 1.1
	add_child(_alarm)
	Geo.solid(self, Vector3(WIDTH, 2.1, 0.48), Vector3(0, 1.05, 0.24))
	if usable:
		line.state.inventory_changed.connect(_refresh)
	_refresh()

func _casing(frame: Node3D) -> void:
	Geo.box(frame, Vector3(WIDTH - 0.08, 0.1, 0.42), Vector3(0, 0.05, 0.23), Geo.DARK)
	Finish.plate(frame, Vector3(WIDTH, 0.34, 0.48), Vector3(0, 0.26, 0.24), Finish.IRON, 0.03)
	Geo.box(frame, Vector3(WIDTH + 0.01, 0.05, 0.47), Vector3(0, 0.45, 0.23), Sol.ORANGE)
	# Round the window: the sill, both sides, the top and the back.
	Finish.plate(frame, Vector3(WIDTH, 0.11, 0.46), Vector3(0, 0.525, 0.23), Finish.CREAM, 0.02)
	Finish.plate(frame, Vector3(0.09, 1.2, 0.46), Vector3(LEFT - 0.045, 1.17, 0.23), Finish.CREAM, 0.02)
	Finish.plate(frame, Vector3(WIDTH * 0.5 - RIGHT, 1.2, 0.46), Vector3((RIGHT + WIDTH * 0.5) * 0.5, 1.17, 0.23), Finish.CREAM, 0.02)
	Finish.plate(frame, Vector3(WIDTH, 0.33, 0.46), Vector3(0, 1.935, 0.23), Finish.CREAM, 0.035)
	Geo.box(frame, Vector3(RIGHT - LEFT, 1.2, 0.02), Vector3((LEFT + RIGHT) * 0.5, 1.17, 0.2), Geo.RUBBER)
	Finish.plate(frame, Vector3(WIDTH + 0.04, 0.07, 0.5), Vector3(0, 2.12, 0.25), Finish.IRON, 0.02)
	for side: int in [-1, 1]:
		for y: float in [0.17, 0.53, 1.82, 2.05]:
			Geo.drum(frame, 0.022, 0.012, Vector3(side * (WIDTH * 0.5 - 0.05), y, 0.482 if y < 0.42 else 0.462), Sol.INK, AXIS, 6)
	for i in 3:
		Geo.box(frame, Vector3(0.44, 0.028, 0.012), Vector3(0, 0.19 + i * 0.07, 0.483), Geo.RUBBER)
	# The counter.
	Geo.box(frame, Vector3(0.74, 0.17, 0.02), Vector3(0, 1.91, 0.465), Geo.RUBBER)
	Finish.plate(frame, Vector3(0.7, 0.13, 0.02), Vector3(0, 1.91, 0.472), Finish.CREAM, 0.008)
	readout = Geo.label(self, "", Vector3(0, 1.91, 0.486), 0.074, Sol.INK)

# A tick at every hundred, numbered at every fifth of the whole.
func _marks(frame: Node3D) -> void:
	var storage := line.workshop.storage
	@warning_ignore("integer_division")
	var numbered := maxi(100, storage / 5)
	for amount in range(100, storage + 1, 100):
		var y := LOW + (HIGH - LOW) * amount / storage
		var long := amount % numbered == 0
		Geo.box(frame, Vector3(0.09 if long else 0.05, 0.011, 0.008), Vector3(RIGHT + (0.06 if long else 0.04), y, 0.463), Sol.INK)
		if long:
			Geo.label(frame, str(amount), Vector3(RIGHT + 0.22, y, 0.465), 0.06, Sol.INK)

# From the wall into the lid, and over into the smelter.
func _pipe(frame: Node3D, inlet: Vector3) -> void:
	var high := maxf(inlet.y + 0.2, 2.4)
	var z := inlet.z
	Finish.plate(frame, Vector3(0.34, 0.2, z + 0.11), Vector3(0, 2.25, (z + 0.11) * 0.5), Finish.IRON, 0.04)
	Geo.drum(frame, 0.085, high - 2.15, Vector3(0, (high + 2.15) * 0.5, z), Finish.STEEL, Vector3.ZERO, 24)
	Geo.drum(frame, 0.085, absf(inlet.x), Vector3(inlet.x * 0.5, high, z), Finish.STEEL, Vector3(0, 0, 90), 24)
	Geo.drum(frame, 0.085, high - inlet.y, Vector3(inlet.x, (high + inlet.y) * 0.5, z), Finish.STEEL, Vector3.ZERO, 24)
	for x: float in [0.0, inlet.x]:
		Finish.plate(frame, Vector3(0.22, 0.2, 0.22), Vector3(x, high, z), Finish.IRON, 0.07)
	Geo.drum(frame, 0.115, 0.05, Vector3(0, 2.18, z), Sol.ORANGE, Vector3.ZERO, 24)
	Geo.drum(frame, 0.115, 0.05, Vector3(inlet.x, inlet.y + 0.03, z), Sol.ORANGE, Vector3.ZERO, 24)

# Offcuts, laid from the bottom up, so showing the first of them shows that much of a pile.
func _pile() -> void:
	var chip := BoxMesh.new()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.metallic = 0.35
	finish.roughness = 0.5
	chip.material = finish
	pile.transform_format = MultiMesh.TRANSFORM_3D
	pile.use_colors = true
	pile.mesh = chip
	pile.instance_count = LAYERS * PER_LAYER
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var step := (HIGH - LOW) / LAYERS
	for i in pile.instance_count:
		@warning_ignore("integer_division")
		var layer := i / PER_LAYER
		var spot := i % PER_LAYER
		@warning_ignore("integer_division")
		var deep := spot / 7
		var size := Vector3(rng.randf_range(0.055, 0.1), rng.randf_range(0.022, 0.045), rng.randf_range(0.05, 0.09))
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.8, 0.8),
				rng.randf_range(-0.5, 0.5)))
		var at := Vector3(LEFT + 0.05 + (spot % 7) * (RIGHT - LEFT - 0.1) / 6 + rng.randf_range(-0.015, 0.015),
				LOW + (layer + 0.5) * step + rng.randf_range(-0.008, 0.008), 0.29 + deep * 0.1 + rng.randf_range(-0.015, 0.015))
		pile.set_instance_transform(i, Transform3D(turn * Basis.from_scale(size), at))
		pile.set_instance_color(i, Color(METALS[rng.randi() % METALS.size()]))
	var heap := MultiMeshInstance3D.new()
	heap.name = "Pile"
	heap.multimesh = pile
	add_child(heap)

# The pane, and the rim round it that turns red.
func _glass() -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.55, 0.75, 0.8, 0.09)
	glass.roughness = 0.12
	var middle := Vector3((LEFT + RIGHT) * 0.5, 1.17, 0.445)
	var pane := Geo.box(self, Vector3(RIGHT - LEFT, 1.2, 0.008), middle, Geo.DARK)
	pane.material_override = glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for bar: Array in [[Vector3(RIGHT - LEFT + 0.05, 0.03, 0.02), Vector3(0, -0.6, 0)],
			[Vector3(RIGHT - LEFT + 0.05, 0.03, 0.02), Vector3(0, 0.6, 0)],
			[Vector3(0.03, 1.23, 0.02), Vector3((LEFT - RIGHT) * 0.5, 0, 0)],
			[Vector3(0.03, 1.23, 0.02), Vector3((RIGHT - LEFT) * 0.5, 0, 0)]]:
		Geo.box(self, bar[0], middle + bar[1] + Vector3(0, 0, 0.016), Geo.DARK).material_override = _rim
	var inside := OmniLight3D.new()
	inside.position = Vector3(middle.x, HIGH - 0.06, 0.4)
	inside.light_color = Color("ffe2b8")
	inside.light_energy = 0.25
	inside.omni_range = 0.8
	add_child(inside)

func _refresh() -> void:
	var storage := line.workshop.storage
	full = line.scrap >= storage
	readout.text = "SCRAP  %d / %d" % [line.scrap, storage]
	readout.modulate = Color("c8200f") if full else Color(Sol.INK)
	pile.visible_instance_count = ceili(clampf(line.scrap / float(storage), 0.0, 1.0) * pile.instance_count)
	_rim.albedo_color = Color("ff321c") if full else Color(Geo.DARK)
	_rim.emission_enabled = full
	_rim.emission = Color("ff321c")
	_rim.emission_energy_multiplier = 1.6
	_alarm.visible = full
