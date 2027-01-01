class_name SellPage
extends VBoxContainer

# What the truck holds to sell, one row for each kind. It only shows a SolSave and asks for sales, so any
# screen can hold it: call open() as it opens and refresh() after whatever changed the save.
signal sell_requested(kind: String, count: int)
signal sell_all_requested

const Kept := preload("res://scripts/factory/kept_stock.gd")
const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const TEAL := Color("7fdfce")
const ACCENT := Color("ff9c46")
const ERROR := Color("ff7a6b")
const BUTTON := Vector2(250, 48)

var last_job := Label.new()
var scroll := ScrollContainer.new()
var list := VBoxContainer.new()
# Kind to {"count": Label, "one": Button, "all": Button}.
var rows := {}
var total := Label.new()
var account := Label.new()
var status := Label.new()
var everything := Button.new()
var question := Label.new()
var confirm := Button.new()
var keep := Button.new()
var _normal: Font
var _bold: Font
var _footer := HBoxContainer.new()

func setup(normal: Font, bold: Font) -> void:
	_normal = normal
	_bold = bold
	add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = "Sell"
	ContractScreen.add_line(self, title, bold, 32, WHITE)
	ContractScreen.add_line(self, last_job, normal, 18, MUTED)
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	add_child(scroll)
	# The list takes the height there is, and scrolls past it, so the buttons under it stay on the screen.
	scroll.custom_minimum_size = Vector2(0, 120)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rule := ColorRect.new()
	rule.color = Color("314852")
	rule.custom_minimum_size = Vector2(0, 2)
	add_child(rule)
	# Of one height with or without the question and the receipt, so that nothing under the pointer moves.
	var figures := VBoxContainer.new()
	figures.custom_minimum_size.y = 112
	figures.add_theme_constant_override("separation", 4)
	add_child(figures)
	ContractScreen.add_line(figures, total, bold, 24, WHITE)
	ContractScreen.add_line(figures, account, normal, 20, MUTED)
	ContractScreen.add_line(figures, status, bold, 20, TEAL)
	ContractScreen.add_line(figures, question, bold, 22, ACCENT)
	for line: Label in [total, account, status, question]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 18)
	_footer.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer.add_theme_constant_override("separation", 12)
	add_child(_footer)
	# "Keep them" takes the very place of "Sell everything", and the yes stands wholly beside it, so no
	# second click on the first button can sell.
	ContractScreen.add_button(_footer, everything, "Sell everything", bold, "ff9c46", "132431", _ask.bind(true))
	ContractScreen.add_button(_footer, keep, "Keep them", bold, "294552", "f5f5ec", _ask.bind(false))
	var beside := HBoxContainer.new()
	beside.custom_minimum_size = BUTTON
	_footer.add_child(beside)
	ContractScreen.add_button(beside, confirm, "Yes, sell everything", bold, "ff9c46", "132431", _confirmed)
	for button: Control in [everything, keep, confirm]:
		button.custom_minimum_size = BUTTON

# Lists what is there now. A row sold out stays in its place, so no second click hits another kind.
func open(save: SolSave) -> void:
	_build(save.stock().keys())
	scroll.scroll_vertical = 0
	_ask(false)
	refresh(save)

# "error" says why a sale did not happen.
func refresh(save: SolSave, error := "") -> void:
	var goods := save.stock()
	if goods.keys().any(func(kind: String) -> bool: return not rows.has(kind)):
		_build(goods.keys())
	for kind: String in rows:
		var count := save.count_of(kind)
		var row: Dictionary = rows[kind]
		row.count.text = "x %d" % count
		row.count.modulate.a = 1.0 if count else 0.4
		row.one.disabled = count == 0
		row.all.disabled = count == 0
		row.all.text = "Sell all %d" % count if count else "Sold"
	var sale := save.quote(goods)
	total.text = ("Everything: %d credits   /   Sol keeps %d   /   You get %d" % [sale.total, sale.share,
			sale.total - sale.share] if goods else "Nothing to sell")
	account.text = "%s   /   Your credits: %d" % [
			"Still owed: %s credits" % SolBill.figure(save.owed()) if save.owed() else "Debt paid", save.credits]
	last_job.visible = save.last.melted > 0
	last_job.text = "Last job: %d iron melted, %d above the minimum" % [save.last.melted,
			maxi(0, save.last.melted - save.last.minimum)]
	status.text = error if error else _receipt(save.last_sale)
	status.add_theme_color_override("font_color", ERROR if error else TEAL)
	status.visible = not question.visible
	everything.disabled = goods.is_empty()
	if goods.is_empty():
		_ask(false)
	else:
		var ingots: int = goods.get(SolSave.IRON, 0)
		var parts: int = goods.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) - ingots
		question.text = "Sell %d ingot%s and %d component%s?\n%d credits, Sol keeps %d, you get %d." % [ingots,
				"" if ingots == 1 else "s", parts, "" if parts == 1 else "s", sale.total, sale.share,
				sale.total - sale.share]

static func caption(kind: String) -> String:
	return "Iron ingot" if kind == SolSave.IRON else Kept.title_of(kind)

static func _receipt(sale: Dictionary) -> String:
	if sale.is_empty():
		return ""
	var count: int = sale.goods.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	var what: String = ("%d x %s" % [count, caption(sale.goods.keys()[0]).to_lower()] if sale.goods.size() == 1
			else "everything")
	return "Sold %s for %d credits. Sol kept %d." % [what, sale.total, sale.share]

func _build(kinds: Array) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	rows = {}
	for kind: String in kinds:
		_row(list, kind)

func _row(column: Container, kind: String) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("233f4c")
	style.set_corner_radius_all(4)
	style.set_content_margin_all(6)
	style.content_margin_left = 12
	card.add_theme_stylebox_override("panel", style)
	column.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	for line: Array in [[caption(kind), _bold, 20, WHITE], ["%d credits each" % SolSave.price_of(kind), _normal, 15, MUTED]]:
		var label := Label.new()
		label.text = line[0]
		ContractScreen.add_line(words, label, line[1], line[2], line[3])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var count := Label.new()
	ContractScreen.add_line(row, count, _bold, 22, TEAL)
	count.custom_minimum_size.x = 52
	var one := Button.new()
	ContractScreen.add_button(row, one, "Sell 1", _bold, "294552", "f5f5ec", sell_requested.emit.bind(kind, 1))
	one.gui_input.connect(_single_sale_click.bind(one))
	var all := Button.new()
	ContractScreen.add_button(row, all, "Sell all", _bold, "ff9c46", "132431", _sell_row.bind(kind))
	for button: Button in [one, all]:
		button.custom_minimum_size = Vector2(70 if button == one else 120, 40)
		button.add_theme_font_size_override("font_size", 17)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rows[kind] = {"count": count, "one": one, "all": all}

func _single_sale_click(event: InputEvent, button: Button) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		button.accept_event()

# A question left open is not found again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and confirm.visible:
		_ask(false)

# Whatever there is of it goes: the save counts.
func _sell_row(kind: String) -> void:
	sell_requested.emit(kind, 10000)

# The question carries the numbers, so the total and the last receipt make room for it.
func _ask(asking: bool) -> void:
	total.visible = not asking
	status.visible = not asking
	question.visible = asking
	confirm.visible = asking
	keep.visible = asking
	everything.visible = not asking

func _confirmed() -> void:
	if confirm.visible:
		_ask(false)
		sell_all_requested.emit()
