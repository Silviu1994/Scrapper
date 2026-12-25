class_name RefineryPanel
extends Control

signal close_requested

const WHITE := Color("f5f5ec")
const ACCENT := Color("ff9c46")
const CYAN := Color("8edcd8")
const MUTED := Color("a6bbc4")
var machine: Refinery
var font: Font
var bold: Font

func setup(refinery: Refinery, normal_font: Font, bold_font: Font) -> void:
	machine = refinery
	font = normal_font
	bold = bold_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var close := Button.new()
	add_child(close)
	close.set_anchors_preset(Control.PRESET_CENTER)
	close.offset_left = 176
	close.offset_right = 336
	close.offset_top = 164
	close.offset_bottom = 210
	close.text = "Close   [ Esc ]"
	close.add_theme_font_override("font", bold)
	close.add_theme_font_size_override("font_size", 18)
	close.pressed.connect(close_requested.emit)
	machine.state.inventory_changed.connect(queue_redraw)
	hide()

func _process(_delta: float) -> void:
	if visible and machine.state.pending() > 0:
		queue_redraw()

func _label(pos: Vector2, text: String, px: int, color: Color, strong := false) -> void:
	draw_string(bold if strong else font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _row(y: float, input: String, output: String, pending: int, stored: int, active: bool) -> void:
	draw_rect(Rect2(-336, y, 672, 76), Color("253c47") if active else Color("1b2e38"))
	if active:
		draw_rect(Rect2(-336, y, 4, 76), ACCENT)
		draw_rect(Rect2(-336, y + 73, 672 * machine.state.refinery_fraction, 3), ACCENT)
	_label(Vector2(-314, y + 49), "%02d" % pending, 30, ACCENT if active else WHITE, true)
	_label(Vector2(-245, y + 47), input, 23, WHITE)
	draw_line(Vector2(-32, y + 38), Vector2(26, y + 38), MUTED, 2)
	draw_polyline(PackedVector2Array([Vector2(17, y + 30), Vector2(26, y + 38), Vector2(17, y + 46)]), MUTED, 2)
	_label(Vector2(91, y + 49), "%02d" % stored, 30, CYAN, true)
	_label(Vector2(164, y + 47), output, 23, WHITE)

func _draw() -> void:
	var state := machine.state
	draw_rect(Rect2(Vector2.ZERO, size), Color("08131baf"))
	draw_set_transform(size / 2)
	draw_rect(Rect2(-372, -244, 744, 488), Color("0d1d26"))
	draw_rect(Rect2(-372, -244, 744, 5), ACCENT)
	_label(Vector2(-336, -190), "CRAWLER    /    PROCESSING", 17, ACCENT, true)
	_label(Vector2(-336, -139), "Refinery", 43, WHITE, true)
	_label(Vector2(126, -146), "%s units / second" % String.num(machine.units_per_second, 2), 22, CYAN, true)
	_label(Vector2(-314, -83), "INPUT QUEUE", 16, MUTED, true)
	_label(Vector2(91, -83), "FACTORY STORAGE", 16, MUTED, true)
	_row(-66, "Scrap", "Metal", state.raw.scrap, state.refined.metal, state.raw.scrap > 0)
	_row(18, "Electronics", "Circuits", state.raw.electronics, state.refined.circuits, state.raw.scrap == 0 and state.raw.electronics > 0)
	var status := "Idle   /   Shred batteries to recover Electronics"
	if state.pending() > 0:
		var seconds := (state.pending() - state.refinery_fraction) / machine.units_per_second
		status = "Processing   /   %d queued   /   %.1f s left" % [state.pending(), seconds]
	_label(Vector2(-336, 138), status, 21, WHITE, true)
	_label(Vector2(-336, 193), "Automatic   •   1 to 1   •   Scrap first", 18, MUTED)
