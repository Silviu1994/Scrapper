class_name TravelPage
extends VBoxContainer

# The places the truck can drive to. See Travel.entries for what an entry holds.
signal travel_requested(place: TravelPlace)

const Travel := preload("res://scripts/factory/travel.gd")
const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const ACCENT := Color("ff9c46")
const TEAL := Color("7fdfce")
# The most kinds still missing that the top line names. The job's own card lists them all.
const NAMED := 4

var buttons := {} # The title of a place to its button.
var _font: Font
var _bold: Font

func setup(normal: Font, bold: Font) -> void:
	_font = normal
	_bold = bold
	add_theme_constant_override("separation", 10)

# `lacking` is what the running job still needs, or empty with none running.
func show_entries(entries: Array[Dictionary], lacking: Dictionary) -> void:
	for child in get_children():
		child.free()
	buttons.clear()
	if not lacking.is_empty():
		var left := JobRule.listed(lacking)
		if lacking.kinds.size() > NAMED:
			left = "%d components%s to go." % [lacking.components,
					" and %d iron" % lacking.iron if lacking.iron else ""]
		_line(self, "Finish this job first: " + (left if left else "press FINISH at the back of the workshop"), _bold, 19,
				ACCENT)
	for entry: Dictionary in entries:
		_card(entry)

# Everything the page says, line by line.
func said() -> PackedStringArray:
	var lines := PackedStringArray()
	for label: Label in find_children("*", "Label", true, false):
		lines.append(label.text)
	return lines

func _card(entry: Dictionary) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("103540")
	style.border_color = ACCENT if not entry.closed and entry.reason == "" else Color("2d4a52")
	style.border_width_left = 5
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)
	add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	card.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	_line(head, entry.title.to_upper(), _bold, 26, WHITE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var button := Button.new()
	ContractScreen.add_button(head, button, "Drive there", _bold, "ff9c46", "132431",
			travel_requested.emit.bind(entry.place))
	button.custom_minimum_size = Vector2(170, 42)
	button.add_theme_font_size_override("font_size", 19)
	button.disabled = entry.closed or entry.reason != ""
	button.add_theme_color_override("font_disabled_color", Color("5c7880"))
	buttons[entry.title] = button
	if entry.here:
		_line(column, Travel.HERE, _bold, 18, TEAL)
	if entry.reason and entry.reason != Travel.HERE:
		_line(column, entry.reason, _bold, 18, ACCENT)
	var job: Dictionary = entry.job
	if job.is_empty():
		return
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
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 0)
	column.add_child(grid)
	for kind: String in job.kinds:
		_line(grid, JobRule.counted(kind, job.kinds[kind]), _font, 17, MUTED).size_flags_horizontal = (
				Control.SIZE_EXPAND_FILL)

func _line(parent: Control, text: String, font: Font, px: int, color: Color) -> Label:
	var label := Label.new()
	ContractScreen.add_line(parent, label, font, px, color)
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# A long list takes more lines. A name or a grid's cell stays on one.
	if parent is VBoxContainer:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
