class_name ContractScreen
extends Control

# Asks before the contract ends. The game is paused behind it.
signal cancelled
signal confirmed

var heading := Label.new()
var body := Label.new()
var confirm := Button.new()
var keep := Button.new()

func setup(normal: Font, bold: Font) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("09151df2")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)
	_line(column, heading, bold, 44, Color("f5f5ec"))
	_line(column, body, normal, 24, Color("bdd2d8"))
	_button(column, confirm, "End contract", bold, "ff9c46", "132431", confirmed.emit)
	_button(column, keep, "Keep going", bold, "294552", "f5f5ec", cancelled.emit)
	hide()

func ask(melted: int, minimum: int) -> void:
	heading.text = "End the contract?"
	body.text = "%d / %d iron melted.\nWhatever is still here stays behind." % [melted, minimum]
	show()

func _line(column: Container, label: Label, font: Font, px: int, color: Color) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	column.add_child(label)

func _button(column: Container, button: Button, caption: String, font: Font, fill: String, ink: String,
		action: Callable) -> void:
	button.text = caption
	button.custom_minimum_size = Vector2(280, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# No key presses it by accident.
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 22)
	for mode: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color = Color(fill).lightened(0.2) if mode in ["hover", "pressed"] else Color(fill)
		button.add_theme_stylebox_override(mode, style)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(key, Color(ink))
	button.pressed.connect(action)
	column.add_child(button)
