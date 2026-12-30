class_name TruckScreen
extends Control

# The screen at the driver's seat: a Sol dashboard set down one side of the view, with the places the truck
# drives to. The game goes on behind it.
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
var _bold: Font

func setup(normal: Font, bold: Font) -> void:
	_bold = bold
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bezel := PanelContainer.new()
	bezel.name = "Bezel"
	add_child(bezel)
	# As high as what it holds, halfway down the right side.
	bezel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	bezel.offset_top = 0
	bezel.offset_bottom = 0
	bezel.offset_left = -WIDTH - MARGIN
	bezel.offset_right = -MARGIN
	bezel.grow_vertical = Control.GROW_DIRECTION_BOTH
	# A wider page takes its room from the view, never past the edge.
	bezel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bezel.add_theme_stylebox_override("panel", _box(ENAMEL, EDGE, 7, 22, 24))
	bezel.draw.connect(_screws.bind(bezel))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	bezel.add_child(column)
	_plate(column)
	var glass := PanelContainer.new()
	glass.add_theme_stylebox_override("panel", _box(GLASS, EDGE, 5, 10, 16))
	column.add_child(glass)
	glass.add_child(travel)
	travel.setup(normal, bold)
	travel.travel_requested.connect(travel_requested.emit)
	var stand := Button.new()
	ContractScreen.add_button(column, stand, "Stand up   [ E / Esc / W A S D ]", bold, "3d5f61", "efe6cc",
			stand_requested.emit)
	stand.name = "StandUp"
	stand.custom_minimum_size.x = 440
	hide()

func open() -> void:
	show()

# The maker's plate over the list.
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
