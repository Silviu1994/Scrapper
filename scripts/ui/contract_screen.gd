class_name ContractScreen
extends Control

# Asks before the contract ends, then shows how it went. The game is paused behind it.
signal cancelled
signal confirmed
signal restart_requested
signal quit_requested

# A double-click on "End contract" must not reach the closing screen's buttons.
const SETTLE := 0.7
# Puts those buttons below the place where "End contract" was.
const DROP := 120.0

var heading := Label.new()
var body := Label.new()
var confirm := Button.new()
var keep := Button.new()
var again := Button.new()
var leave := Button.new()
var settle := Timer.new()
var _drop := Control.new()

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
	_drop.custom_minimum_size.y = DROP
	column.add_child(_drop)
	_button(column, again, "Start again", bold, "ff9c46", "132431", restart_requested.emit)
	_button(column, leave, "Quit", bold, "294552", "f5f5ec", quit_requested.emit)
	settle.one_shot = true
	settle.wait_time = SETTLE
	settle.process_mode = Node.PROCESS_MODE_ALWAYS
	settle.timeout.connect(_arm.bind(true))
	add_child(settle)
	hide()

func ask(melted: int, minimum: int) -> void:
	heading.text = "End the contract?"
	body.text = "%d / %d iron melted.\nWhatever is still here stays behind." % [melted, minimum]
	_open(true)

func summarize(melted: int, minimum: int) -> void:
	heading.text = "Contract complete"
	body.text = "Iron melted   %d\nAbove the contract   %d" % [melted, melted - minimum]
	_open(false)
	_arm(false)
	settle.start()

# The closing screen's buttons, dimmed until they take clicks.
func _arm(on: bool) -> void:
	for button: Button in [again, leave]:
		button.disabled = not on
		button.modulate.a = 1.0 if on else 0.35

# Esc takes back the question. The closing screen is left only by its buttons.
func asking() -> bool:
	return visible and confirm.visible

func _open(question: bool) -> void:
	confirm.visible = question
	keep.visible = question
	again.visible = not question
	leave.visible = not question
	_drop.visible = not question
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
	for mode: String in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color = Color(fill).lightened(0.2) if mode in ["hover", "pressed"] else Color(fill)
		button.add_theme_stylebox_override(mode, style)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(key, Color(ink))
	button.pressed.connect(action)
	column.add_child(button)
