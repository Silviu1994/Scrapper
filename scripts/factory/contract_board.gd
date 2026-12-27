class_name ContractBoard
extends Station

# A company notice board on two steel posts, showing one contract. Local +Z is read.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const WIDTH := 1.7

var terms: ContractTerms

# "there" holds the titles of the parts on the street as last left. Empty: not known, so all are listed.
func setup(contract: ContractTerms, there: Array) -> void:
	terms = contract
	name = "ContractBoard"
	title = "Contract board"
	var frame := Geo.group(self, Vector3.ZERO, "Frame")
	for side: int in [-1, 1]:
		var x := side * (WIDTH * 0.5 - 0.12)
		Finish.plate(frame, Vector3(0.09, 1.0, 0.09), Vector3(x, 0.5, -0.05), Finish.IRON, 0.012)
		Geo.box(frame, Vector3(0.26, 0.03, 0.34), Vector3(x, 0.015, -0.05), Geo.DARK)
		Geo.box(frame, Vector3(0.11, 0.09, 0.11), Vector3(x, 0.2, -0.05), Sol.ORANGE)
	Finish.plate(frame, Vector3(WIDTH, 1.42, 0.08), Vector3(0, 1.53, -0.04), Finish.IRON, 0.025)
	Finish.plate(frame, Vector3(WIDTH - 0.12, 1.02, 0.02), Vector3(0, 1.4, 0.008), Finish.CREAM, 0.008)
	Finish.plate(frame, Vector3(WIDTH - 0.12, 0.23, 0.025), Vector3(0, 2.07, 0.01), Sol.ORANGE, 0.008)
	# A hood with a lit strip under it.
	Finish.plate(frame, Vector3(WIDTH + 0.08, 0.06, 0.24), Vector3(0, 2.27, 0.02), Finish.STEEL, 0.015)
	Geo.box(frame, Vector3(WIDTH - 0.3, 0.015, 0.05), Vector3(0, 2.233, 0.08), "ffe8bd", false, Vector3.ZERO, true)
	# The logo's orange sun needs a cream field on the orange header.
	Finish.plate(frame, Vector3(0.25, 0.195, 0.008), Vector3(-0.65, 2.07, 0.025), Finish.CREAM, 0.003)
	Sol.badge(frame, Vector3(-0.65, 2.07, 0.0305), 0.19)
	Geo.label(frame, "SOL   CONTRACTS", Vector3(0.09, 2.07, 0.027), 0.11, Geo.PAINT)
	_line(terms.title.to_upper(), 1.77, 0.16, Sol.INK)
	_line("Deliver at least %d iron" % terms.minimum_iron, 1.57, 0.085, Sol.INK)
	var found := terms.found.filter(func(row: Array) -> bool: return there.is_empty() or row[1] in there)
	if not found.is_empty():
		Geo.box(frame, Vector3(WIDTH - 0.5, 0.012, 0.004), Vector3(0, 1.45, 0.02), Sol.ORANGE)
		_line("FOUND THERE", 1.35, 0.065, "8a3a0c")
	for i in found.size():
		_line(found[i][0], 1.22 - 0.115 * i, 0.08, Sol.INK)
	_back(frame)
	Geo.batch_static(frame)
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, 2.3, 0.14)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, 1.15, -0.04)
	add_child(collider)

# A pressed steel sheet with its rails, and the posts running up behind, as on a real sign.
func _back(frame: Node3D) -> void:
	Finish.plate(frame, Vector3(WIDTH - 0.08, 1.34, 0.014), Vector3(0, 1.53, -0.085), Finish.CREAM, 0.006)
	Geo.box(frame, Vector3(WIDTH - 0.08, 0.1, 0.008), Vector3(0, 2.07, -0.095), Sol.ORANGE)
	for y: float in [1.1, 1.82]:
		Geo.box(frame, Vector3(WIDTH - 0.14, 0.07, 0.03), Vector3(0, y, -0.105), Finish.STEEL)
	for side: int in [-1, 1]:
		var x := side * (WIDTH * 0.5 - 0.12)
		Geo.box(frame, Vector3(0.09, 1.2, 0.05), Vector3(x, 1.55, -0.118), Finish.IRON)
		for y: float in [1.1, 1.82]:
			Geo.drum(frame, 0.022, 0.012, Vector3(x, y, -0.147), Geo.DARK, Sol.AXIS, 6)

func _line(text: String, height: float, size: float, color: String) -> void:
	Geo.label(self, text, Vector3(0, height, 0.026), size, color).add_to_group("board_text")
