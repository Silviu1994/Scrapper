class_name SolKiosk
extends Station

# Sol's kiosk: a narrow cabinet with a screen under a small roof, and nobody inside. A piece of scenery
# that a map places (`MapPlan.kiosk`) and that only answers E. Local +Z is the front.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const WIDTH := 1.5
const DEPTH := 0.8
const HEIGHT := 2.4
const LEDGE := 0.2 # How far the shelf under the screen stands out from the front.
const TITLE := "Sol kiosk"

var save: SolSave

func setup(source: SolSave) -> void:
	save = source
	name = "SolKiosk"
	title = TITLE
	var frame := Geo.group(self, Vector3.ZERO, "Frame")
	_cabinet(frame)
	_front(frame)
	_back(frame)
	Geo.batch_static(frame)
	# Sol keeps its own things clean.
	Geo.clean_salvage_finish(frame)
	Geo.lamp(self, Vector3(0, 1.85, DEPTH * 0.5 + 0.4), "ffd9a0", 0.6, 1.8)
	# One block to the shelf's edge and the roof, so there is nothing to stand on.
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, HEIGHT, DEPTH + LEDGE)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, HEIGHT * 0.5, LEDGE * 0.5)
	add_child(collider)

func prompt() -> String:
	return "[ E ]   Hand in the job" if save.waiting_job() else "[ E ]   Open"

func _cabinet(frame: Node3D) -> void:
	Finish.plate(frame, Vector3(WIDTH, 0.14, DEPTH), Vector3(0, 0.07, 0), Finish.IRON, 0.02)
	Finish.plate(frame, Vector3(WIDTH - 0.1, 2.08, DEPTH - 0.1), Vector3(0, 1.18, 0), Finish.CREAM, 0.02)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var corner := Vector3(x * (WIDTH * 0.5 - 0.06), 1.18, z * (DEPTH * 0.5 - 0.06))
			Finish.plate(frame, Vector3(0.12, 2.08, 0.12), corner, Finish.IRON, 0.02)
		# An orange line and a vent on each side.
		var side := x * (WIDTH * 0.5 - 0.045)
		Geo.box(frame, Vector3(0.012, 0.09, DEPTH - 0.22), Vector3(side, 0.82, 0), Sol.ORANGE)
		for i in 5:
			Geo.box(frame, Vector3(0.016, 0.026, 0.4), Vector3(side, 1.45 + 0.07 * i, 0), Finish.IRON)
	# The roof overhangs the front, with a lit strip under its edge and an amber light on top.
	Finish.plate(frame, Vector3(WIDTH + 0.18, 0.11, DEPTH + 0.44), Vector3(0, 2.27, 0.15), Sol.ORANGE, 0.025)
	Geo.box(frame, Vector3(WIDTH + 0.2, 0.05, DEPTH + 0.46), Vector3(0, 2.345, 0.15), Finish.IRON)
	Geo.box(frame, Vector3(WIDTH - 0.3, 0.015, 0.05), Vector3(0, 2.208, DEPTH * 0.5 + 0.27), "ffe8bd", false, Vector3.ZERO, true)
	Geo.box(frame, Vector3(0.13, 0.11, 0.13), Vector3(-WIDTH * 0.5 + 0.18, 2.42, 0), "ffb458", false, Vector3.ZERO, true)

# Seen from the workshop's side of the bay as much as the front: Sol's plate on it.
func _back(frame: Node3D) -> void:
	var back := Geo.group(frame, Vector3.ZERO, "Back")
	back.rotation.y = PI
	var face := DEPTH * 0.5 - 0.05
	Finish.plate(back, Vector3(0.9, 0.82, 0.02), Vector3(0, 1.42, face + 0.01), Finish.CREAM, 0.008)
	Sol.badge(back, Vector3(0, 1.42, face + 0.022), 0.66)
	Geo.box(back, Vector3(WIDTH - 0.22, 0.09, 0.012), Vector3(0, 0.82, face + 0.006), Sol.ORANGE)

func _front(frame: Node3D) -> void:
	var face := DEPTH * 0.5 - 0.05
	Finish.plate(frame, Vector3(WIDTH - 0.14, 0.32, 0.05), Vector3(0, 2.02, face + 0.02), Sol.ORANGE, 0.012)
	# The logo's orange sun needs a cream field on the orange header.
	Finish.plate(frame, Vector3(0.32, 0.26, 0.012), Vector3(-0.48, 2.02, face + 0.05), Finish.CREAM, 0.004)
	Sol.badge(frame, Vector3(-0.48, 2.02, face + 0.058), 0.25)
	Geo.label(frame, "SOL  KIOSK", Vector3(0.17, 2.02, face + 0.048), 0.13, Geo.PAINT)
	# Sol's screen.
	Finish.plate(frame, Vector3(1.14, 0.66, 0.05), Vector3(0, 1.48, face + 0.015), Finish.IRON, 0.02)
	Geo.box(frame, Vector3(1.0, 0.54, 0.012), Vector3(0, 1.48, face + 0.043), "13313a", false, Vector3.ZERO, true)
	Geo.label(frame, "DEPOT DESK", Vector3(0, 1.61, face + 0.052), 0.1, "8ff0df")
	Geo.label(frame, "Jobs   Sell   Buy", Vector3(0, 1.45, face + 0.052), 0.074, "d8efe9")
	Geo.label(frame, "Your bill", Vector3(0, 1.33, face + 0.052), 0.074, "d8efe9")
	Finish.plate(frame, Vector3(1.2, 0.06, LEDGE + 0.06), Vector3(0, 1.04, face + LEDGE * 0.5), Finish.STEEL, 0.012)
	Geo.box(frame, Vector3(1.22, 0.028, 0.025), Vector3(0, 1.04, face + LEDGE + 0.035), Sol.ORANGE)
	Finish.plate(frame, Vector3(0.9, 0.56, 0.02), Vector3(0, 0.55, face + 0.01), Finish.CREAM, 0.008)
	Sol.badge(frame, Vector3(0, 0.55, face + 0.022), 0.44)
