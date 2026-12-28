class_name UpgradePanel
extends Control

signal close_requested

const WHITE := Color("f5f5ec")
const ACCENT := Color("ffa552")
const CYAN := Color("87e4d7")
const MUTED := Color("b0c5ce")
const STEP := 84
const HEADER := 190 # The panel above the rows, and below them.
const FOOTER := 126
const ROW_HEIGHT := 76

var state: GameState
var font: Font
var bold: Font
var buttons: Dictionary[String, Button] = {}
var _half := 0 # Half the panel's height, which follows the number of rows.
var _top := 0 # Of the first row.

func setup(cutter: SalvageTool, normal_font: Font, bold_font: Font) -> void:
	state = cutter.state
	font = normal_font
	bold = bold_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# What has a price is sold at the Sol booth instead.
	var rows: Array = GameState.UPGRADES.keys().filter(func(id: String) -> bool: return not GameState.UPGRADES[id].price)
	_half = (HEADER + STEP * rows.size() + FOOTER) / 2
	_top = HEADER - _half
	for id: String in rows:
		var button := _button(360, _top + STEP * buttons.size() + 15, 224)
		button.pressed.connect(_buy.bind(id))
		buttons[id] = button
	var close := _button(429, _top + STEP * rows.size() + 33, 171)
	close.text = "Close   [ Esc ]"
	close.pressed.connect(close_requested.emit)
	close.add_theme_stylebox_override("normal", _style("293f4d"))
	close.add_theme_color_override("font_color", WHITE)
	close.add_theme_color_override("font_focus_color", WHITE)
	state.inventory_changed.connect(refresh)
	hide()

func _style(color: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(4)
	return style

func _button(x: int, y: int, width: int) -> Button:
	var button := Button.new()
	add_child(button)
	button.set_anchors_preset(Control.PRESET_CENTER)
	button.offset_left = x
	button.offset_right = x + width
	button.offset_top = y
	button.offset_bottom = y + 46
	button.add_theme_font_override("font", bold)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", _style("ffa552"))
	button.add_theme_stylebox_override("hover", _style("ffcb8d"))
	button.add_theme_stylebox_override("pressed", _style("f18d34"))
	button.add_theme_stylebox_override("disabled", _style("152833"))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Color("122431"))
	return button

func _buy(id: String) -> void:
	if visible:
		state.purchase(id)

func refresh() -> void:
	if not visible:
		return
	for id in buttons:
		var reason := state.purchase_blocker(id)
		var button := buttons[id]
		button.disabled = not reason.is_empty()
		button.text = reason if button.disabled else "Craft & install"
		button.add_theme_color_override("font_disabled_color", CYAN if id in state.purchased else MUTED)
		var wide := bold.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 208
		button.add_theme_font_size_override("font_size", 16 if wide else 18)
	queue_redraw()

func _label(x: float, y: float, text: String, px: int, color: Color, strong := false) -> void:
	draw_string(bold if strong else font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("06141dbe"))
	draw_set_transform(size / 2)
	draw_rect(Rect2(-636, -_half, 1272, 2 * _half), Color("0d1d26"))
	draw_rect(Rect2(-636, -_half, 1272, 5), ACCENT)
	_label(-600, 46 - _half, "WORKSHOP    /    CRAFTING", 17, ACCENT, true)
	_label(-600, 94 - _half, "Workbench", 42, WHITE, true)
	var held := state.line.held
	var carrying: String = state.line.catalog[held].title if held else "Empty"
	_label(-184, 51 - _half, "IRON INGOTS", 16, MUTED, true)
	_label(-184, 91 - _half, str(state.refined.metal), 32, WHITE, true)
	_label(0, 51 - _half, "PARTS ON RACK", 16, MUTED, true)
	_label(0, 91 - _half, str(state.line.racked_parts.size()), 32, WHITE, true)
	_label(219, 51 - _half, "IN HAND", 16, MUTED, true)
	_label(219, 91 - _half, carrying, 24, CYAN if held else MUTED, true)
	_label(-600, 136 - _half, "Crafting uses the part in your hand first, then matching parts from the rack. Each part is used once.", 19, WHITE)
	_label(-584, 174 - _half, "EQUIPMENT", 15, MUTED, true)
	_label(-195, 174 - _half, "IRON", 15, MUTED, true)
	_label(-78, 174 - _half, "COMPONENTS     /     HAVE • NEED", 15, MUTED, true)
	_label(371, 174 - _half, "INSTALLATION", 15, MUTED, true)
	var y := _top
	for id in buttons:
		_recipe(id, y)
		y += STEP
	draw_line(Vector2(-600, y + 12), Vector2(600, y + 12), Color("314852"), 2)
	_label(-600, y + 66, "Power module", 18, CYAN, true)
	_label(-449, y + 66, "Transformer, magnetron, pump or compressor", 18, WHITE)

func _recipe(id: String, y: int) -> void:
	var item := GameState.UPGRADES[id]
	var owned := id in state.purchased
	var ready := not buttons[id].disabled
	var tint := CYAN if owned else (ACCENT if ready else MUTED)
	draw_rect(Rect2(-600, y, 1200, ROW_HEIGHT), Color("163238") if owned else Color("1b2e38"))
	if owned or ready:
		draw_rect(Rect2(-600, y, 4, ROW_HEIGHT), tint)
	_icon(id, Vector2(-559, y + 38), tint)
	_label(-520, y + 32, item.title, 22, WHITE, true)
	_label(-520, y + 57, item.effect_text(), 17, MUTED)
	var iron := str(item.metal) if owned else "%d / %d" % [state.refined.metal, item.metal]
	_label(-195, y + 45, iron, 19, MUTED if owned else (CYAN if state.refined.metal >= item.metal else ACCENT), true)
	if item.ingredients.is_empty():
		_label(-78, y + 45, "Iron only", 18, MUTED)
		return
	var sources := state.recipe_parts(id)
	var baseline := y + 45 if item.ingredients.size() == 1 else y + 31
	for index in item.ingredients.size():
		var ingredient: String = item.ingredients[index]
		if owned:
			_label(-78, baseline, ingredient, 18, MUTED)
		else:
			var source: String = sources[index]
			var count := state.available_ingredients(ingredient)
			_label(-78, baseline, "%d / 1" % count, 18, CYAN if source else ACCENT, true)
			_label(-10, baseline, ingredient, 18, WHITE, true)
			var detail := "Missing"
			if source:
				var origin := "Hand" if source == state.line.held else WorkshopRack.Slots.label(state.line.racked_parts[source][0])
				detail = "%s   /   %s" % [origin, state.line.catalog[source].title]
			_label(128, baseline, detail, 17, MUTED if source else ACCENT)
		baseline += 27

# Draw the tool silhouettes in the same palette as their installation states.
func _icon(id: String, p: Vector2, tint: Color) -> void:
	draw_rect(Rect2(p - Vector2(25, 25), Vector2(50, 50)), Color("10222c"))
	match id:
		"radio":
			draw_rect(Rect2(p + Vector2(-15, -7), Vector2(30, 21)), tint, false, 3)
			draw_line(p + Vector2(-11, -7), p + Vector2(10, -16), tint, 2, true)
			draw_circle(p + Vector2(-5, 4), 5, tint)
			draw_line(p + Vector2(5, 1), p + Vector2(10, 1), tint, 3)
			draw_line(p + Vector2(5, 7), p + Vector2(10, 7), tint, 3)
		"shredder":
			for x in [-8, 8]:
				draw_arc(p + Vector2(x, 4), 6, 0, TAU, 16, tint, 3, true)
				draw_line(p + Vector2(2 * x, -13), p + Vector2(x, -6), tint, 3, true)
		"smelter":
			draw_rect(Rect2(p + Vector2(-13, 5), Vector2(26, 9)), tint, false, 3)
			for x in [-9, 0, 9]:
				draw_line(p + Vector2(x, -2), p + Vector2(x + 2, -13), tint, 3, true)
		"speed":
			for x in [-10, 2]:
				draw_line(p + Vector2(x, -12), p + Vector2(x + 10, 0), tint, 4, true)
				draw_line(p + Vector2(x + 10, 0), p + Vector2(x, 12), tint, 4, true)
