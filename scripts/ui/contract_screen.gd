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
	var column := column_on(self, 22)
	add_line(column, heading, bold, 44, Color("f5f5ec"))
	add_line(column, body, normal, 24, Color("bdd2d8"))
	add_button(column, confirm, "End contract", bold, "ff9c46", "132431", confirmed.emit)
	add_button(column, keep, "Keep going", bold, "294552", "f5f5ec", cancelled.emit)
	hide()

# "spare" is the ingots the scrap in the tank would still make. "no_room" is a component in the hands that
# the parts rack can't take, "shredding" a load still in the Recycler, and "own" the titles of the player's
# components that are off the rack.
func ask(job: Dictionary, lacking: Dictionary, melted: int, spare := 0, no_room := "", shredding := false,
		own := PackedStringArray()) -> void:
	heading.text = "End the contract?"
	body.text = "%d / %d components on the rack.\n%d / %d iron melted.\nFull yield there: %d components, %d iron." % [
		job.components - lacking.components, job.components, melted, job.minimum_iron, job.found, job.iron]
	body.text += "\nYour ingots and the components on the rack or in your hands come with you."
	body.text += " Everything else stays behind."
	if no_room:
		body.text += "\nThe rack is full: the %s in your hands stays behind." % no_room.to_lower()
	if own.size() == 1:
		body.text += "\nYour own %s is not on the rack and stays behind." % own[0].to_lower()
	elif own:
		body.text += "\n%d of your own components are not on the rack and stay behind." % own.size()
	if shredding:
		body.text += "\nThe load in the Recycler stays behind."
	body.text += "\nThen drive on from the wheel."
	if spare > 0:
		body.text += "\nScrap for %d more ingot%s stays in the tank." % [spare, "" if spare == 1 else "s"]
	show()

# A full screen over the paused game with a centred column, as this and the booth's screen are built.
static func column_on(screen: Control, gap: int) -> VBoxContainer:
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("09151df2")
	screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	center.add_child(column)
	return column

static func add_line(column: Container, label: Label, font: Font, px: int, color: Color) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	column.add_child(label)

static func add_button(column: Container, button: Button, caption: String, font: Font, fill: String, ink: String,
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
	var off := StyleBoxFlat.new()
	off.set_corner_radius_all(4)
	off.bg_color = Color("152833")
	button.add_theme_stylebox_override("disabled", off)
	button.add_theme_color_override("font_disabled_color", Color("7fdfce"))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(key, Color(ink))
	button.pressed.connect(action)
	column.add_child(button)
