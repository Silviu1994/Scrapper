extends Label

# Frames drawn in the last second, at the top middle, where no panel or screen reaches. Switched on the settings page.
const Settings := preload("res://scripts/systems/settings.gd")

func setup(bold: Font) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # The menu shows it too, so a choice there can be compared.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1
	add_theme_font_override("font", bold)
	add_theme_font_size_override("font_size", 17)
	add_theme_color_override("font_color", SalvageHUD.TEAL)
	var back := StyleBoxFlat.new()
	back.bg_color = SalvageHUD.PANEL
	back.set_corner_radius_all(4)
	back.content_margin_left = 10
	back.content_margin_right = 10
	add_theme_stylebox_override("normal", back)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 5
	_process(0)

func _process(_delta: float) -> void:
	visible = Settings.frame_counter
	text = "%d FPS" % Engine.get_frames_per_second()
