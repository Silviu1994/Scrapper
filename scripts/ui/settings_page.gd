extends Control

# The settings, over the title screen and over the paused game. Each choice counts and is kept at once.
signal closed
signal changed
signal sound_requested(on: bool)

const Settings := preload("res://scripts/systems/settings.gd")
const CAPTION_WIDTH := 170.0

var choices := {} # A row to its values, each to its button.
var back := Button.new()
var _bold: Font

func setup(normal: Font, bold: Font) -> void:
	_bold = bold
	var column := ContractScreen.column_on(self, 18)
	ContractScreen.add_line(column, _label("Settings"), bold, 44, SalvageHUD.WHITE)
	var sizes := {}
	for choice in Settings.sizes_for(DisplayServer.screen_get_size(get_window().current_screen)):
		sizes[choice] = "%d × %d" % [choice.x, choice.y]
	_row(column, "Resolution", "size", sizes, _choose_size)
	_row(column, "Display", "full_screen", {false: "Window", true: "Full screen"}, _choose_display)
	_row(column, "Graphics", "low", {true: "Low", false: "High"}, _choose_graphics)
	_row(column, "Sound", "sound", {true: "On", false: "Off"}, sound_requested.emit)
	ContractScreen.add_line(column, _label("A lower resolution and Low graphics run faster. Low leaves out the soft shadows in corners."),
			normal, 19, SalvageHUD.MUTED)
	ContractScreen.add_button(column, back, "Back", bold, "ff9c46", "132431", closed.emit)
	refresh()
	hide()

func open() -> void:
	refresh()
	show()

# The chosen button of each row is lit.
func refresh() -> void:
	var now := {"size": Settings.size, "full_screen": Settings.full_screen, "low": Settings.low, "sound": GameState.sound_choice}
	for row: String in choices:
		for value: Variant in choices[row]:
			choices[row][value].disabled = value == now[row]

func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label

func _row(column: Container, caption: String, key: String, options: Dictionary, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var name_label := _label(caption)
	ContractScreen.add_line(row, name_label, _bold, 22, SalvageHUD.WHITE)
	name_label.custom_minimum_size.x = CAPTION_WIDTH
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	choices[key] = {}
	for value: Variant in options:
		var button := Button.new()
		ContractScreen.add_button(row, button, options[value], _bold, "294552", "f5f5ec", action.bind(value))
		button.custom_minimum_size = Vector2(156, 48)
		var lit := StyleBoxFlat.new()
		lit.set_corner_radius_all(4)
		lit.bg_color = SalvageHUD.TEAL
		button.add_theme_stylebox_override("disabled", lit)
		button.add_theme_color_override("font_disabled_color", Color("10222c"))
		choices[key][value] = button

func _choose_size(value: Vector2i) -> void:
	Settings.size = value
	_keep()

func _choose_display(value: bool) -> void:
	Settings.full_screen = value
	_keep()

func _choose_graphics(value: bool) -> void:
	Settings.low = value
	Settings.fit()
	Settings.save()
	refresh()
	changed.emit()

func _keep() -> void:
	Settings.apply()
	Settings.save()
	refresh()
