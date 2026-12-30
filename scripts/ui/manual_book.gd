extends Control

# Drawn as an open bound volume. The two paper faces sit above the page block and the cloth cover.
const PAPER := Color("efe2bf")
const PAPER_LIGHT := Color("f5e9cc")
const INK := Color("322a20")
const GUTTER := 28.0
const COVER := Color("493026")

class Leaf extends Control:
	var progress := 1.0:
		set(value):
			progress = value
			queue_redraw()

	func _draw() -> void:
		if progress >= 1.0:
			return
		var spine := size.x * 0.5
		var sweep := cos(progress * PI)
		var lift := sin(progress * PI)
		var edge := spine + (spine - 17.0) * sweep
		var shade_edge := edge + lift * 36
		if absf(shade_edge - spine) > 1.0:
			var shadow := Color(0.18, 0.10, 0.07, 0.20 * lift)
			draw_colored_polygon(PackedVector2Array([
				Vector2(spine, 13), Vector2(shade_edge, 20),
				Vector2(shade_edge, size.y - 20), Vector2(spine, size.y - 24)]), shadow)
		if absf(edge - spine) < 1.0:
			draw_line(Vector2(spine, 8), Vector2(spine, size.y - 22), Color("a18156"), 2.0, true)
			return
		var ink := Color(Color("efe2bf").darkened(0.08 + lift * 0.14), clampf((1.0 - progress) * 8.0, 0, 1))
		var sheet := PackedVector2Array([
			Vector2(spine, 9), Vector2(lerpf(spine, edge, 0.54), 9 - lift * 22),
			Vector2(edge, 14 - lift * 35), Vector2(edge, size.y - 25 - lift * 48),
			Vector2(lerpf(spine, edge, 0.54), size.y - 19 - lift * 24), Vector2(spine, size.y - 17)])
		draw_colored_polygon(sheet, ink)
		draw_polyline(sheet, Color("a18156"), 1.0, true)

class Plate extends PanelContainer:
	func _draw() -> void:
		# A faint drafting grid is printed behind the model.
		var line := Color(0.39, 0.31, 0.19, 0.12)
		for x in range(22, floori(size.x) - 12, 22):
			draw_line(Vector2(x, 12), Vector2(x, size.y - 12), line)
		for y in range(22, floori(size.y) - 12, 22):
			draw_line(Vector2(12, y), Vector2(size.x - 12, y), line)

var leaf := Leaf.new()
var _opening: Tween
var _turning: Tween

func _ready() -> void:
	resized.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf.z_index = 2
	add_child(leaf)
	leaf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func lift(top: float) -> void:
	if _opening:
		_opening.kill()
	pivot_offset = size * Vector2(0.5, 0.94)
	position.y = top + 156.0
	scale = Vector2(0.79, 0.93)
	rotation = deg_to_rad(-6)
	modulate.a = 0.42
	_opening = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening.tween_property(self, "position:y", top, 0.31)
	_opening.tween_property(self, "scale", Vector2.ONE, 0.32)
	_opening.tween_property(self, "rotation", 0.0, 0.32)
	_opening.tween_property(self, "modulate:a", 1.0, 0.18)
	turn(0.38)

func turn(duration := 0.30) -> void:
	if _turning:
		_turning.kill()
	leaf.progress = 0.12
	_turning = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_turning.tween_property(leaf, "progress", 1.0, duration)

func _draw() -> void:
	if size.x < 80 or size.y < 80:
		return
	var cover := Rect2(-14, -10, size.x + 28, size.y + 21)
	for spread in [16.0, 10.0, 5.0]:
		var shadow := cover.grow(spread)
		shadow.position += Vector2(2, 8)
		_draw_round(shadow, Color(0.08, 0.04, 0.025, 0.12), 21)
	_draw_round(cover, Color("231911"), 16)
	_draw_round(cover.grow(-3), COVER, 13, Color("8c5e40"), 2)
	_draw_round(cover.grow(-9), Color("553b2e"), 9, Color("b88655"))
	# Stitches and small changes in tone keep a wide leather edge from reading as a flat rectangle.
	for x in range(3, floori(size.x) - 3, 10):
		draw_line(Vector2(x, -6), Vector2(x + 4, -6), Color("ba8153"), 1.1, true)
		draw_line(Vector2(x, size.y + 7), Vector2(x + 4, size.y + 7), Color("ba8153"), 1.1, true)
	var spine := size.x * 0.5
	draw_rect(Rect2(spine - 19, -10, 38, size.y + 21), Color("39271e"))
	for i in range(4, -1, -1):
		var page := Rect2(0, i * 1.8, size.x, size.y - 10)
		_draw_round(page, Color("b49a70").lightened(0.06 * (4 - i)), 8, Color("947b58"))
	var left := Rect2(0, 0, spine + 0.5, size.y - 12)
	var right := Rect2(spine - 0.5, 0, spine + 0.5, size.y - 12)
	_draw_round(left, PAPER_LIGHT, 8, Color("ac9166"))
	_draw_round(right, PAPER, 8, Color("ac9166"))
	_shade(Rect2(spine - 36, 0, 36, size.y - 12), Color.TRANSPARENT, Color(0.28, 0.17, 0.09, 0.23))
	_shade(Rect2(spine, 0, 30, size.y - 12), Color(0.28, 0.17, 0.09, 0.30), Color.TRANSPARENT)
	draw_line(Vector2(spine, 2), Vector2(spine, size.y - 13), Color("98784e"), 1.1, true)
	# Just enough grain to read as paper at the edge without competing with the illustrations.
	for i in 98:
		var at := Vector2(7.0 + fmod(i * 83.3, size.x - 14.0), 6.0 + fmod(i * 47.7, size.y - 24.0))
		draw_line(at, at + Vector2(3.0 + i % 5, 0), Color(0.45, 0.33, 0.20, 0.075), 1.0)

func _draw_round(rect: Rect2, fill: Color, radius: int, edge := Color.TRANSPARENT, width := 1) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_corner_radius_all(radius)
	box.set_border_width_all(width)
	draw_style_box(box, rect)

func _shade(rect: Rect2, left: Color, right: Color) -> void:
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
		rect.end, Vector2(rect.position.x, rect.end.y)]), PackedColorArray([left, right, right, left]))
