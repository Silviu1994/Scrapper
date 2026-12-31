class_name JobPage
extends VBoxContainer

# The kiosk's job page: the job waiting to be handed in, and the next one to take with what it asks and
# what it pays. It only shows what it is given and asks for the two.
signal hand_in_requested
signal take_requested(terms: ContractTerms)

const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const ACCENT := Color("ff9c46")
const TEAL := Color("7fdfce")
const ERROR := Color("ff7a6b")
const WIDTH := 820.0

var hand_in: Button # Only while a job waits, a new one each time the page is filled.
var take := {} # The title of a job to its button.
var _cards := VBoxContainer.new()
var _font: Font
var _bold: Font

func setup(normal: Font, bold: Font) -> void:
	_font = normal
	_bold = bold
	add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "Jobs"
	ContractScreen.add_line(self, title, bold, 32, WHITE)
	_cards.custom_minimum_size.x = WIDTH
	_cards.add_theme_constant_override("separation", 12)
	add_child(_cards)

# `jobs` holds, for each job: "terms", "job" (what KeptStock.asked_job gave, with its "refusal"), "pays"
# and "keeps". `said` is what has just been handed in, `error` why something did not happen.
func refresh(save: SolSave, jobs: Array[Dictionary], said := "", error := "", start := {}) -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	take.clear()
	hand_in = null
	if error:
		_line(_cards, error, _bold, 20, ERROR)
	var waiting := save.waiting_job()
	if start:
		_start(start)
	elif waiting:
		var column := _card(true)
		hand_in = Button.new()
		var row := _head(column, waiting, hand_in, "Hand in", hand_in_requested.emit)
		row.disabled = false
		var done := save.job()
		_line(column, "Done: %d iron melted, %d above the minimum" % [int(done.get("melted", 0)),
				maxi(0, int(done.get("melted", 0)) - int(done.get("minimum", 0)))], _bold, 20, TEAL)
	elif said:
		# Where the waiting job was, and as tall, so no second click on "Hand in" takes the next one.
		var column := _card(false)
		var head := HBoxContainer.new()
		head.custom_minimum_size.y = 42
		column.add_child(head)
		_line(head, "HANDED IN", _bold, 26, WHITE)
		_line(column, said, _bold, 20, TEAL)
	for entry: Dictionary in jobs:
		# The one waiting to be handed in has its card above. It is offered again once it is in.
		if entry.terms.title != waiting:
			_job(save, entry, start)

# The job that starts a game, done here in the depot: what is still missing, or the button that hands it in.
func _start(start: Dictionary) -> void:
	var lacking: Dictionary = start.lacking
	var left := JobRule.shortly(lacking)
	var column := _card(left.is_empty())
	hand_in = Button.new()
	_head(column, start.title, hand_in, "Hand in", hand_in_requested.emit)
	hand_in.disabled = not left.is_empty()
	if left:
		_line(column, "Still to bring: " + left, _bold, 20, ACCENT)
	else:
		_line(column, "Done: %d iron melted, %d above the minimum" % [start.melted,
				maxi(0, start.melted - start.minimum)], _bold, 20, TEAL)

# Everything the page says, line by line.
func said_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for label: Label in _cards.find_children("*", "Label", true, false):
		lines.append(label.text)
	return lines

func _job(save: SolSave, entry: Dictionary, start: Dictionary) -> void:
	var terms: ContractTerms = entry.terms
	var job: Dictionary = entry.job
	var reason := ""
	if start:
		reason = "Hand in the %s first" % start.title.to_lower()
	elif save.waiting_job():
		reason = "Hand in the finished job first"
	elif save.taken_job() == terms.title:
		reason = "Taken. Drive there from the wheel."
	elif save.taken_job():
		reason = "One job at a time"
	else:
		reason = job.get("refusal", "")
	var column := _card(reason.is_empty())
	var button := Button.new()
	_head(column, terms.title, button, "Take the job", take_requested.emit.bind(terms))
	button.disabled = not reason.is_empty()
	take[terms.title] = button
	if reason:
		_line(column, reason, _bold, 18, ACCENT)
	# A job can ask for fewer components than stand there: the rack has only so much room.
	var capped: bool = job.components < job.found
	var parts: String = ("%d of %d" % [job.components, job.found]) if capped else "all"
	_line(column, "Bring %s components and %d iron" % [parts, job.minimum_iron], _bold, 20, TEAL)
	var pays := "Pays at least %d credits" % entry.pays
	if entry.keeps:
		pays += "   /   Sol keeps %d for your debt" % entry.keeps
	_line(column, pays, _font, 17, WHITE)
	var found := "Bring these (there: %d components, %d iron)" if capped else "Found there: %d components, %d iron"
	_line(column, found % [job.found, job.iron], _font, 17, MUTED)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 0)
	column.add_child(grid)
	for kind: String in job.kinds:
		_line(grid, JobRule.counted(kind, job.kinds[kind]), _font, 17, MUTED).size_flags_horizontal = (
				Control.SIZE_EXPAND_FILL)

func _card(open: bool) -> VBoxContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("233f4c")
	style.border_color = ACCENT if open else Color("415660")
	style.border_width_left = 5
	style.set_corner_radius_all(4)
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)
	_cards.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	card.add_child(column)
	return column

func _head(column: Container, title: String, button: Button, caption: String, action: Callable) -> Button:
	var head := HBoxContainer.new()
	column.add_child(head)
	_line(head, title.to_upper(), _bold, 26, WHITE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ContractScreen.add_button(head, button, caption, _bold, "ff9c46", "132431", action)
	button.custom_minimum_size = Vector2(190, 42)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_disabled_color", Color("5c7880"))
	return button

func _line(parent: Control, text: String, font: Font, px: int, color: Color) -> Label:
	var label := Label.new()
	ContractScreen.add_line(parent, label, font, px, color)
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label
