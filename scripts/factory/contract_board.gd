class_name ContractBoard
extends Station

# A company notice board on two steel posts, showing one contract. Local +Z is read.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const WIDTH := 1.7

var terms: ContractTerms
var job := {} # What is asked there and what it holds. See KeptStock.asked_job.
## Lit and taking a contract. Dark while the truck has no room for it.
var open := true
var refusal := "" # Why it is dark.
var _keeps := 0 # What Sol would keep of the minimum payment. None once the debt is paid.

func setup(contract: ContractTerms, counted: Dictionary, why_not: String, keeps: int) -> void:
	terms = contract
	job = counted
	refusal = why_not
	open = refusal.is_empty()
	_keeps = keeps
	name = "ContractBoard"
	title = "Contract board"
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, 2.3, 0.14)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, 1.15, -0.04)
	add_child(collider)
	_draw_board()

# Draws the board again after a sale or a payment changed what it says.
func update(counted: Dictionary, why_not: String, keeps: int) -> void:
	var same: bool = counted.kinds == job.kinds and why_not.is_empty() == open and keeps == _keeps
	job = counted
	refusal = why_not
	if same:
		return
	open = refusal.is_empty()
	_keeps = keeps
	for child in get_children():
		if not child is CollisionShape3D:
			child.free()
	_draw_board()

func prompt() -> String:
	return "[ E ]   Start the contract" if open else refusal

func _draw_board() -> void:
	var sheet := Finish.CREAM if open else "4c4940"
	var header := Sol.ORANGE if open else "5e321b"
	var frame := Geo.group(self, Vector3.ZERO, "Frame")
	for side: int in [-1, 1]:
		var x := side * (WIDTH * 0.5 - 0.12)
		Finish.plate(frame, Vector3(0.09, 1.0, 0.09), Vector3(x, 0.5, -0.05), Finish.IRON, 0.012)
		Geo.box(frame, Vector3(0.26, 0.03, 0.34), Vector3(x, 0.015, -0.05), Geo.DARK)
		Geo.box(frame, Vector3(0.11, 0.09, 0.11), Vector3(x, 0.2, -0.05), Sol.ORANGE)
	Finish.plate(frame, Vector3(WIDTH, 1.42, 0.08), Vector3(0, 1.53, -0.04), Finish.IRON, 0.025)
	Finish.plate(frame, Vector3(WIDTH - 0.12, 1.02, 0.02), Vector3(0, 1.4, 0.008), sheet, 0.008)
	Finish.plate(frame, Vector3(WIDTH - 0.12, 0.23, 0.025), Vector3(0, 2.07, 0.01), header, 0.008)
	# A hood with a strip under it.
	Finish.plate(frame, Vector3(WIDTH + 0.08, 0.06, 0.24), Vector3(0, 2.27, 0.02), Finish.STEEL, 0.015)
	Geo.box(frame, Vector3(WIDTH - 0.3, 0.015, 0.05), Vector3(0, 2.233, 0.08), "ffe8bd" if open else "33312c",
			false, Vector3.ZERO, open)
	# The logo's orange sun needs a cream field on the orange header.
	Finish.plate(frame, Vector3(0.25, 0.195, 0.008), Vector3(-0.65, 2.07, 0.025), sheet, 0.003)
	Sol.badge(frame, Vector3(-0.65, 2.07, 0.0305), 0.19)
	Geo.label(frame, "SOL   CONTRACTS", Vector3(0.09, 2.07, 0.027), 0.11, Geo.PAINT if open else "8d877a")
	var ink := Sol.INK if open else "1d1b18"
	# With a share to show, the lines above the list close up.
	var owes := _keeps > 0
	_line(terms.title.to_upper(), 1.83, 0.12, ink)
	var parts: String = ("%d of %d" % [job.components, job.found]) if job.components < job.found else "all"
	_line("Bring %s components and %d iron" % [parts, job.minimum_iron], 1.72 if owes else 1.71, 0.075, ink)
	_line("Minimum payment %d credits" % (job.minimum_iron * SolSave.PRICES.iron), 1.63 if owes else 1.605, 0.062, ink)
	if owes:
		_line("Sol keeps %d for your debt" % _keeps, 1.55, 0.055, "8a3a0c" if open else ink)
	Geo.box(frame, Vector3(WIDTH - 0.5, 0.012, 0.004), Vector3(0, 1.495, 0.02), header)
	# A capped job's list is what to bring, not all that stands there.
	var capped: bool = job.components < job.found
	var head := "BRING THESE (THERE: %d COMPONENTS, %d IRON)" if capped else "FOUND THERE: %d COMPONENTS, %d IRON"
	_backed(_line(head % [job.found, job.iron], 1.43, 0.052 if capped else 0.06, "8a3a0c" if open else ink), sheet)
	_list(ink, sheet)
	_back(frame)
	Geo.batch_static(frame)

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

# Every kind of component with its number, down two columns. Many kinds stand closer.
func _list(color: String, sheet: String) -> void:
	var titles: Array = job.kinds.keys()
	var rows := ceili(titles.size() / 2.0)
	var step := minf(0.072, 0.43 / maxf(rows - 1, 1))
	for i in titles.size():
		@warning_ignore("integer_division")
		# A capped job can list long names on the right, which need to stand a little further out.
		var across := -0.33 if i < rows else (0.37 if job.components < job.found else 0.33)
		_backed(_line(JobRule.counted(titles[i], job.kinds[titles[i]]), 1.355 - step * (i % rows), minf(0.064, step * 0.9),
				color, across), sheet)

# The small lines carry the sheet's own colour round each letter, so no number is lost in the rust.
func _backed(label: Label3D, sheet: String) -> void:
	label.outline_size = 14
	label.outline_modulate = Color(sheet)

func _line(text: String, height: float, size: float, color: String, across := 0.0) -> Label3D:
	var label := Geo.label(self, text, Vector3(across, height, 0.026), size, color)
	label.add_to_group("board_text")
	return label
