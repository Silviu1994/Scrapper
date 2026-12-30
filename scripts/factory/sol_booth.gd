class_name SolBooth
extends Station

# Sol's walk-up cabin: a counter under a lit window with a screen, and nobody inside. Scenery that
# only answers E. Local +Z is the front.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const RackArt := preload("res://scripts/factory/workshop_rack_art.gd")
const WIDTH := 2.4
const DEPTH := 1.6
const HEIGHT := 2.66
const COUNTER := 0.32 # How far it stands out from the front.
const TITLE := "Sol booth"

var save: SolSave

func setup(source: SolSave) -> void:
	save = source
	name = "SolBooth"
	title = TITLE
	var frame := Geo.group(self, Vector3.ZERO, "Frame")
	_cabin(frame)
	_front(frame)
	_window(frame)
	Geo.batch_static(frame)
	var sample := RackArt.ingot(self)
	sample.position = Vector3(0.52, 1.17, DEPTH * 0.5 + 0.09)
	sample.rotation.y = deg_to_rad(12.0)
	sample.scale = Vector3.ONE * 0.62
	Geo.lamp(self, Vector3(0, 1.75, DEPTH * 0.5 + 0.45), "ffd9a0", 0.7, 2.2)
	# One block to the counter's edge and the roof, so there is nothing to stand on.
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, HEIGHT, DEPTH + COUNTER)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, HEIGHT * 0.5, COUNTER * 0.5)
	add_child(collider)

func prompt() -> String:
	return "[ E ]   Sell from the truck" if save.has_stock() else "[ E ]   Open"

func _cabin(frame: Node3D) -> void:
	Finish.plate(frame, Vector3(WIDTH, 0.16, DEPTH), Vector3(0, 0.08, 0), Finish.IRON, 0.02)
	Finish.plate(frame, Vector3(WIDTH - 0.1, 2.3, DEPTH - 0.1), Vector3(0, 1.31, 0), Finish.CREAM, 0.02)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var corner := Vector3(x * (WIDTH * 0.5 - 0.07), 1.31, z * (DEPTH * 0.5 - 0.07))
			Finish.plate(frame, Vector3(0.14, 2.3, 0.14), corner, Finish.IRON, 0.02)
		# A pressed panel, an orange line and a vent on each side.
		var side := x * (WIDTH * 0.5 - 0.045)
		Geo.box(frame, Vector3(0.012, 0.09, DEPTH - 0.28), Vector3(side, 0.82, 0), Sol.ORANGE)
		for i in 5:
			Geo.box(frame, Vector3(0.016, 0.026, 0.6), Vector3(side, 1.55 + 0.07 * i, 0), Finish.IRON)
	# The roof overhangs the front, with a lit strip under its edge.
	Finish.plate(frame, Vector3(WIDTH + 0.16, 0.12, DEPTH + 0.5), Vector3(0, 2.52, 0.17), Finish.STEEL, 0.025)
	Geo.box(frame, Vector3(WIDTH + 0.18, 0.05, DEPTH + 0.52), Vector3(0, 2.6, 0.17), Finish.IRON)
	Geo.box(frame, Vector3(WIDTH - 0.4, 0.015, 0.06), Vector3(0, 2.452, DEPTH * 0.5 + 0.32), "ffe8bd", false, Vector3.ZERO, true)
	Geo.box(frame, Vector3(0.16, 0.14, 0.16), Vector3(-WIDTH * 0.5 + 0.2, 2.695, 0), "ffb458", false, Vector3.ZERO, true)

func _front(frame: Node3D) -> void:
	var face := DEPTH * 0.5 - 0.05
	Finish.plate(frame, Vector3(WIDTH - 0.14, 0.36, 0.05), Vector3(0, 2.24, face + 0.02), Sol.ORANGE, 0.012)
	# The logo's orange sun needs a cream field on the orange header.
	Finish.plate(frame, Vector3(0.36, 0.29, 0.012), Vector3(-0.82, 2.24, face + 0.05), Finish.CREAM, 0.004)
	Sol.badge(frame, Vector3(-0.82, 2.24, face + 0.058), 0.28)
	Geo.label(frame, "SOL   BOOTH", Vector3(0.18, 2.24, face + 0.048), 0.19, Geo.PAINT)
	Finish.plate(frame, Vector3(2.0, 0.07, COUNTER + 0.06), Vector3(0, 1.08, face + COUNTER * 0.5), Finish.STEEL, 0.012)
	Geo.box(frame, Vector3(2.02, 0.03, 0.025), Vector3(0, 1.08, face + COUNTER + 0.035), Sol.ORANGE)
	for x: int in [-1, 1]:
		Geo.box(frame, Vector3(0.05, 0.05, 0.34), Vector3(x * 0.82, 0.93, face + 0.12), Finish.IRON, false, Vector3(36, 0, 0))
	Finish.plate(frame, Vector3(1.5, 0.56, 0.02), Vector3(0, 0.52, face + 0.01), Finish.CREAM, 0.008)
	Sol.badge(frame, Vector3(0, 0.52, face + 0.022), 0.44)

func _window(frame: Node3D) -> void:
	var face := DEPTH * 0.5 - 0.05
	Finish.plate(frame, Vector3(1.86, 0.9, 0.04), Vector3(0, 1.57, face + 0.012), Finish.IRON, 0.02)
	Geo.box(frame, Vector3(1.72, 0.76, 0.012), Vector3(0, 1.57, face + 0.034), "f4cf8c", false, Vector3.ZERO, true)
	# Sol's screen, behind the glass.
	Finish.plate(frame, Vector3(1.02, 0.56, 0.03), Vector3(-0.22, 1.6, face + 0.054), Finish.STEEL, 0.012)
	Geo.box(frame, Vector3(0.92, 0.46, 0.012), Vector3(-0.22, 1.6, face + 0.07), "13313a", false, Vector3.ZERO, true)
	Geo.label(frame, "WE BUY IRON", Vector3(-0.22, 1.68, face + 0.079), 0.105, "8ff0df")
	Geo.label(frame, "Sell your ingots here", Vector3(-0.22, 1.52, face + 0.079), 0.062, "d8efe9")
	for x: float in [0.36, 0.86]:
		Geo.box(frame, Vector3(0.03, 0.76, 0.02), Vector3(x, 1.57, face + 0.05), Finish.IRON)
