class_name TravelPage
extends VBoxContainer

# What the wheel lists: the places the truck can drive to now. See Travel.entries for what an entry holds.
signal travel_requested(place: TravelPlace)

const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const ACCENT := Color("ff9c46")
const TEAL := Color("7fdfce")
const WRAP := 500.0
const Travel := preload("res://scripts/factory/travel.gd")

var buttons := {} # The title of a place to its button.
var _font: Font
var _bold: Font

func setup(normal: Font, bold: Font) -> void:
	_font = normal
	_bold = bold
	add_theme_constant_override("separation", 10)

# `hint` says where to go when the list alone doesn't, or nothing.
func show_entries(entries: Array[Dictionary], hint := "") -> void:
	for child in get_children():
		child.free()
	buttons.clear()
	for entry: Dictionary in entries:
		_row(entry)
	if hint:
		_line(self, hint, _bold, 19, ACCENT)

# Everything the page says, line by line.
func said() -> PackedStringArray:
	var lines := PackedStringArray()
	for label: Label in find_children("*", "Label", true, false):
		lines.append(label.text)
	return lines

func _row(entry: Dictionary) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("103540")
	style.border_color = ACCENT if entry.open else Color("2d4a52")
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
	button.disabled = not entry.open
	button.add_theme_color_override("font_disabled_color", Color("5c7880"))
	buttons[entry.title] = button
	if entry.here:
		_line(column, Travel.HERE, _bold, 18, TEAL)
	if entry.note and entry.note != Travel.HERE:
		_line(column, entry.note, _bold, 18, ACCENT)

func _line(parent: Control, text: String, font: Font, px: int, color: Color) -> Label:
	var label := Label.new()
	ContractScreen.add_line(parent, label, font, px, color)
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# A long list takes more lines. A name stays on one.
	if parent is VBoxContainer:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Without a width of its own a new label is for a moment a letter wide and very tall.
		label.custom_minimum_size.x = WRAP
	return label
