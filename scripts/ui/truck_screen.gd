class_name TruckScreen
extends Control

# The screen at the driver's seat: a Sol dashboard set down one side of the view, with a row of page
# buttons over the page. The game goes on behind it.
signal stand_requested
signal travel_requested(place: TravelPlace)

const WIDTH := 660.0
const MARGIN := 22.0
const ENAMEL := Color("2f4a4c")
const EDGE := Color("16262b")
const GLASS := Color("0a2730")
const CREAM := Color("efe6cc")
const ORANGE := Color("e8863a")

var travel := TravelPage.new()
var pages := {} # The id of a page to its button and, when it is here, its control.
var _tabs := HBoxContainer.new()
var _scroll := ScrollContainer.new()
var _sheets := VBoxContainer.new() # The pages, one shown at a time.
var _turned := ""
var _font: Font
var _bold: Font
var _seller := "" # Where the dark tabs send to.

func setup(normal: Font, bold: Font) -> void:
	_font = normal
	_bold = bold
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bezel := PanelContainer.new()
	bezel.name = "Bezel"
	add_child(bezel)
	bezel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	bezel.offset_left = -WIDTH - MARGIN
	bezel.offset_right = -MARGIN
	bezel.offset_top = MARGIN
	bezel.offset_bottom = -MARGIN
	# A wider page takes its room from the view, never past the edge.
	bezel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bezel.add_theme_stylebox_override("panel", _box(ENAMEL, EDGE, 7, 22, 24))
	bezel.draw.connect(_screws.bind(bezel))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	bezel.add_child(column)
	_plate(column)
	_tabs.add_theme_constant_override("separation", 8)
	column.add_child(_tabs)
	var glass := PanelContainer.new()
	glass.add_theme_stylebox_override("panel", _box(GLASS, EDGE, 5, 10, 16))
	glass.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(glass)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	glass.add_child(_scroll)
	_sheets.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheets.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_sheets)
	travel.setup(normal, bold)
	travel.travel_requested.connect(travel_requested.emit)
	add_page("travel", "TRAVEL", travel)
	add_page("sell", "SELL")
	add_page("buy", "BUY")
	add_page("bill", "BILL")
	var stand := Button.new()
	ContractScreen.add_button(column, stand, "Stand up   [ E / Esc / W A S D ]", bold, "3d5f61", "efe6cc",
			stand_requested.emit)
	stand.name = "StandUp"
	stand.custom_minimum_size.x = 440
	hide()

# A page of the screen. With no control yet its button stays dark: it is only where Sol deals.
func add_page(id: String, caption: String, page: Control = null) -> void:
	if not pages.has(id):
		var tab := Button.new()
		ContractScreen.add_button(_tabs, tab, caption, _bold, "e8863a", "132431", turn_to.bind(id))
		tab.custom_minimum_size = Vector2(0, 58)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 19)
		pages[id] = {"tab": tab, "caption": caption, "page": null}
	pages[id].page = page
	_label(id)
	if page:
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.visible = false
		_sheets.add_child(page)

# A tab with no page stays dark and says where it is.
func _label(id: String) -> void:
	var button: Button = pages[id].tab
	var page: Control = pages[id].page
	button.disabled = page == null
	button.text = pages[id].caption if page else "%s\nAt the %s" % [pages[id].caption, _seller]
	button.add_theme_font_size_override("font_size", 19 if page else 15)

func open(seller: String) -> void:
	_seller = seller
	for id: String in pages:
		_label(id)
	turn_to("travel")
	show()

func turn_to(id: String) -> void:
	_turned = id
	for other: String in pages:
		_mark(pages[other].tab, other == id)
	for other: String in pages:
		if pages[other].page:
			pages[other].page.visible = other == id
	_scroll.scroll_vertical = 0

# The open page's tab is the colour of the glass under it, with an orange line along its top.
func _mark(tab: Button, open_now: bool) -> void:
	var ink := CREAM if open_now else Color("132431")
	for mode: String in ["normal", "hover", "pressed"]:
		var style := _box(GLASS, ORANGE, 0, 4, 4) if open_now else _box(ORANGE, EDGE, 0, 4, 4)
		if open_now:
			style.border_width_top = 6
			style.border_width_left = 2
			style.border_width_right = 2
		elif mode != "normal":
			style.bg_color = ORANGE.lightened(0.2)
		tab.add_theme_stylebox_override(mode, style)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		tab.add_theme_color_override(key, ink)

# The maker's plate over the pages.
func _plate(column: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	var mark := PanelContainer.new()
	mark.add_theme_stylebox_override("panel", _box(ORANGE, EDGE, 3, 6, 4))
	row.add_child(mark)
	var sol := Label.new()
	ContractScreen.add_line(mark, sol, _bold, 24, CREAM)
	sol.text = "  S O L  "
	var model := Label.new()
	ContractScreen.add_line(row, model, _bold, 17, CREAM)
	model.text = "SUNFINCH   /   ROAD COMPUTER"

static func _box(fill: Color, border: Color, width: int, radius: int, inside: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(inside)
	return style

# A screw in each corner of the bezel.
func _screws(bezel: Control) -> void:
	for at: Vector2 in [Vector2(16, 16), Vector2(bezel.size.x - 16, 16), Vector2(16, bezel.size.y - 16),
			bezel.size - Vector2(16, 16)]:
		bezel.draw_circle(at, 6.0, EDGE)
		bezel.draw_circle(at, 4.5, Color("9aa8a8"))
		bezel.draw_line(at + Vector2(-3, 3), at + Vector2(3, -3), EDGE, 1.6)
