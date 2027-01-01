extends Control

# The settings, over the title screen and over the paused game. Each choice counts and is kept at once.
signal closed
signal changed
signal hud_size_changed
signal sound_requested(on: bool)

const Settings := preload("res://scripts/systems/settings.gd")
const CAPTION_WIDTH := 170.0

var choices := {} # A row to its values, each to its button.
var back := Button.new()
var _bold: Font

func setup(normal: Font, bold: Font) -> void:
	_bold = bold
	var column := ContractScreen.column_on(self, 11)
	ContractScreen.add_line(column, _label("Settings"), bold, 44, SalvageHUD.WHITE)
	var sizes := {}
	for choice in Settings.sizes_for(DisplayServer.screen_get_size(get_window().current_screen)):
		sizes[choice] = "%d × %d" % [choice.x, choice.y]
	_row(column, "Resolution", "size", sizes, _choose_size)
	_row(column, "Display", "full_screen", {false: "Window", true: "Full screen"}, _choose_display)
	_row(column, "HUD size", "hud_size", {80: "Small", 100: "Medium", 120: "Large"}, _choose_hud_size)
	_row(column, "Graphics", "graphics", {"low": "Low", "high": "High"}, _choose_graphics)
	_row(column, "Shadows", "shadows", {Settings.Shadows.OFF: "Off", Settings.Shadows.NEAR: "Near", Settings.Shadows.FAR: "Far"},
			func(value: int) -> void: Settings.shadows = value; _redraw())
	_row(column, "Corner shading", "corners", {false: "Off", true: "On"}, func(value: bool) -> void: Settings.corners = value; _redraw())
	_row(column, "Glow", "glow", {false: "Off", true: "On"}, func(value: bool) -> void: Settings.glow = value; _redraw())
	_row(column, "Smooth edges", "smoothing", {Viewport.MSAA_DISABLED: "Off", Viewport.MSAA_2X: "Some", Viewport.MSAA_4X: "Full"},
			func(value: int) -> void: Settings.smoothing = value; _redraw())
	_row(column, "Frame limit", "limit", {30: "30 FPS", 60: "60 FPS", 0: "Unlimited"}, func(value: int) -> void: Settings.limit = value; _redraw())
	_row(column, "Frame counter", "frame_counter", {false: "Off", true: "On"}, _choose_counter)
	_row(column, "Sound", "sound", {true: "On", false: "Off"}, sound_requested.emit)
	ContractScreen.add_line(column, _label("Low and High set the shadows, shading, glow and edges together. Shadows and resolution cost the most speed."),
			normal, 19, SalvageHUD.MUTED)
	ContractScreen.add_button(column, back, "Back", bold, "ff9c46", "132431", closed.emit)
	refresh()
	hide()

func open() -> void:
	refresh()
	show()

# The chosen button of each row is lit.
func refresh() -> void:
	var now := {"size": Settings.size, "full_screen": Settings.full_screen, "graphics": Settings.graphics(),
			"shadows": Settings.shadows, "corners": Settings.corners, "glow": Settings.glow,
			"smoothing": Settings.smoothing, "limit": Settings.limit,
			"frame_counter": Settings.frame_counter, "hud_size": Settings.hud_size, "sound": GameState.sound_choice}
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
		button.custom_minimum_size = Vector2(156, 44)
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

func _choose_graphics(value: String) -> void:
	Settings.choose(value == "low")
	_redraw()

func _redraw() -> void:
	Settings.fit()
	Settings.save()
	refresh()
	changed.emit()

func _choose_counter(value: bool) -> void:
	Settings.frame_counter = value
	Settings.save()
	refresh()

func _choose_hud_size(value: int) -> void:
	Settings.hud_size = value
	Settings.save()
	refresh()
	hud_size_changed.emit()

func _keep() -> void:
	Settings.apply()
	Settings.save()
	refresh()
