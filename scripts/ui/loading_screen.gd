extends CanvasLayer

# The screen over a place while it is built: the plate on plain dark, and under it the workshop truck on a
# road. The truck is the progress bar. It stands at the right end of the road when the place is ready.
# It hangs from the root, so it stays while one scene takes the place of another.
const LOGO := preload("res://data/materials/colony_salvage.png")
const BUDGET := 50 # Milliseconds of building between two frames of the drive.
const DARK := Color("1d3b45")
const ROAD := Color("14252d")
const INK := Color("17232d")
const CREAM := Color("efe4c8")
const ORANGE := Color("e8632c")
const STEEL := Color("7d8b92")
const GLASS := Color("5d8794")
const PLATE := Vector2(500, 270)
const ROAD_LENGTH := 760.0
const TRUCK_LENGTH := 244.0
const WHEEL := 17.0
const ROLL := 0.25 # Radians a drawn frame. The spokes repeat every 1.05, so under half that never reads as backwards.

static var current: Node # The one on the screen, or null. It takes itself out of here as it goes.
## Whether a rebuild of a place puts it up: not where there is no window to see it. A check of its own turns it on.
static var shows := DisplayServer.get_name() != "headless"

var progress := 0.0
var page := Control.new()
var _drawn_at := 0
var _turned := 0.0 # How far round the wheels are, in radians.

# Up over everything, unless it is already. The world behind it is not drawn: nobody sees it.
static func put_up(tree: SceneTree) -> Node:
	if not current:
		current = (load("res://scripts/ui/loading_screen.gd") as GDScript).new()
		tree.root.add_child(current)
		tree.root.disable_3d = true
	return current

static func take_down() -> void:
	if not current:
		return
	current.get_tree().root.disable_3d = false
	current.get_parent().remove_child(current)
	current.queue_free()
	current = null

func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page.draw.connect(_draw_page)
	add_child(page)

# No key or click reaches what is under it.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()

# How much is built, from 0 to 1. A frame is let through at a "mark", or once enough work has passed
# since the last one.
func step(share: float, mark := false) -> void:
	progress = maxf(progress, clampf(share, 0.0, 1.0))
	if mark or Time.get_ticks_msec() - _drawn_at >= BUDGET:
		page.queue_redraw()
		await get_tree().process_frame
		_drawn_at = Time.get_ticks_msec()

# On the screen for certain, before something that holds the game still.
func show_now() -> void:
	await step(progress, true)
	await step(progress, true)

# The place is built. Its first frames are drawn behind the screen, then the truck is there and it goes.
func finish() -> void:
	get_tree().root.disable_3d = false
	await step(0.97, true)
	await step(0.98, true)
	await step(1.0, true)
	take_down()

# Where the truck stands now: the left end of its trailer, on the road.
func truck_at() -> Vector2:
	var mid := page.size * 0.5
	return Vector2(mid.x - ROAD_LENGTH * 0.5 + (ROAD_LENGTH - TRUCK_LENGTH) * progress, mid.y + 214.0)

func _draw_page() -> void:
	var mid := page.size * 0.5
	page.draw_rect(Rect2(Vector2.ZERO, page.size), DARK)
	var plate := Vector2(LOGO.get_size())
	plate *= minf(PLATE.x / plate.x, PLATE.y / plate.y)
	page.draw_texture_rect(LOGO, Rect2(mid - Vector2(plate.x * 0.5, plate.y * 0.5 + 80.0), plate), false)
	var road := Rect2(mid.x - ROAD_LENGTH * 0.5 - 20.0, mid.y + 214.0, ROAD_LENGTH + 40.0, 30.0)
	page.draw_rect(road, ROAD)
	page.draw_rect(Rect2(road.position, Vector2(road.size.x, 3)), STEEL)
	for i in 14:
		page.draw_rect(Rect2(road.position.x + 16.0 + i * 57.0, road.position.y + 17.0, 30, 4), CREAM)
	_draw_truck(truck_at())

# The workshop from its side, facing right: the trailer with its panels, then the flat-faced cab.
func _draw_truck(at: Vector2) -> void:
	# Chassis and coupling.
	_block(at, Rect2(4, -34, 232, 12), INK)
	_block(at, Rect2(146, -48, 20, 16), STEEL)
	# The trailer: cream panels between dark posts, an orange band on top, vents and the smoke stack.
	_block(at, Rect2(112, -128, 14, 18), ORANGE)
	_block(at, Rect2(110, -133, 18, 6), INK)
	_block(at, Rect2(0, -112, 156, 82), INK)
	_block(at, Rect2(4, -108, 148, 74), CREAM)
	_block(at, Rect2(4, -108, 148, 10), ORANGE)
	_block(at, Rect2(4, -46, 148, 6), ORANGE)
	for x: float in [40, 78, 116]:
		_block(at, Rect2(x, -108, 4, 74), INK)
	for x: float in [12, 124]:
		for i in 4:
			_block(at, Rect2(x, -86 + i * 8, 20, 3), STEEL)
	_block(at, Rect2(52, -86, 18, 26), ORANGE)
	_block(at, Rect2(90, -90, 14, 34), GLASS)
	# The cab.
	_shape(at, [Vector2(162, -30), Vector2(162, -116), Vector2(230, -116), Vector2(238, -106), Vector2(244, -30)], INK)
	_shape(at, [Vector2(166, -34), Vector2(166, -112), Vector2(228, -112), Vector2(235, -103), Vector2(240, -34)], CREAM)
	_shape(at, [Vector2(166, -100), Vector2(166, -112), Vector2(228, -112), Vector2(236, -100)], ORANGE)
	_shape(at, [Vector2(204, -92), Vector2(232, -92), Vector2(235, -62), Vector2(204, -62)], GLASS)
	_block(at, Rect2(174, -92, 22, 58), INK)
	_block(at, Rect2(176, -90, 18, 56), CREAM)
	_block(at, Rect2(178, -86, 14, 22), GLASS)
	_block(at, Rect2(166, -48, 75, 6), ORANGE)
	_block(at, Rect2(234, -44, 7, 8), Color("ffd27a"))
	_block(at, Rect2(228, -34, 18, 10), INK)
	# By the frame, not by the clock or the road: frames come far apart and unevenly while a place is built.
	_turned += ROLL
	for x: float in [24, 62, 100, 180, 222]:
		_wheel(at + Vector2(x, -WHEEL), _turned)

func _wheel(center: Vector2, turned: float) -> void:
	page.draw_circle(center, WHEEL, INK, true, -1.0, true)
	page.draw_circle(center, WHEEL * 0.62, CREAM, true, -1.0, true)
	for i in 3:
		var spoke := Vector2.from_angle(turned + i * PI / 3.0) * WHEEL * 0.56
		page.draw_line(center - spoke, center + spoke, INK, 2.5, true)
	page.draw_circle(center, WHEEL * 0.26, ORANGE, true, -1.0, true)

func _block(at: Vector2, rect: Rect2, color: Color) -> void:
	page.draw_rect(Rect2(at + rect.position, rect.size), color)

func _shape(at: Vector2, points: Array, color: Color) -> void:
	var corners := PackedVector2Array(points.map(func(point: Vector2) -> Vector2: return at + point))
	page.draw_colored_polygon(corners, color)
	# A smooth line round the edge, or a slanted side shows steps.
	corners.append(corners[0])
	page.draw_polyline(corners, color, 1.0, true)
