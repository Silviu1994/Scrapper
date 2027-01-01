class_name AgreementSheet
extends Control

# Sol's contract on a sheet of paper, with a line to sign. The game is paused behind it.
signal signed(typed: String)

const WIDTH := 640
const MARGIN := 28
const NAME_WIDTH := 470.0
const NAME_SIZE := 28
## A handwriting with every letter a name may have, or else the screen's own.
const HANDWRITING := "Segoe Print"

var waiting := false # Asked and not yet signed, also while the menu covers it.
var field := LineEdit.new()
var button := Button.new()
var status := Label.new()
var rows := {} # A line of the bill, or "You owe", to its figure.
var handwriting := SystemFont.new()
var _held := "" # What stood on the line before its latest change.

func setup(normal: Font, bold: Font) -> void:
	var column := ContractScreen.column_on(self, 14)
	var bill := SolSave.BILL
	handwriting.font_names = PackedStringArray([HANDWRITING] + SalvageHUD.FONTS)
	var sheet := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BillPage.PAPER
	style.set_content_margin_all(MARGIN)
	sheet.add_theme_stylebox_override("panel", style)
	column.add_child(sheet)
	var page := VBoxContainer.new()
	page.custom_minimum_size.x = WIDTH - MARGIN * 2
	page.add_theme_constant_override("separation", 6)
	sheet.add_child(page)
	var logo := TextureRect.new()
	logo.texture = preload("res://data/materials/sol_washer.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 96
	page.add_child(logo)
	_line(page, bill.seller.to_upper(), bold, 30, BillPage.INK)
	_line(page, "Contractor agreement", normal, 18, BillPage.FADED)
	_text(page, "Our first colony here was built for mining. It failed. We are starting again, this time to settle. "
			+ "The old sites have to be cleared first.", normal)
	_text(page, "You are one of many contractors. You take apart what was left behind. We buy the metal, and "
			+ "every component that comes out whole.", normal)
	_text(page, "Supplied to you on account:", normal)
	_rule(page)
	for row: Array in bill.lines:
		rows[row[0]] = _row(page, row[0], SolBill.figure(row[1]), normal, 19)
	_rule(page)
	rows["You owe"] = _row(page, "You owe", "%s credits" % SolBill.figure(bill.total()), bold, 24)
	var share := "a quarter" if bill.share_percent == 25 else "%d%%" % bill.share_percent
	_text(page, "We keep %s of every sale until it is paid. No interest. No deadline." % share, normal)
	_signature(page, normal)
	ContractScreen.add_line(column, status, bold, 20, Color("ff7a6b"))
	status.hide()
	ContractScreen.add_button(column, button, "Sign", bold, "ff9c46", "132431", _sign)
	hide()

# With the name already on the line when it is being changed.
func open(current := "") -> void:
	waiting = true
	status.hide()
	field.text = current
	_held = current
	show()
	write()
	field.select_all()

# Puts the pen back on the line.
func write() -> void:
	_fit()
	field.grab_focus()
	field.edit()
	field.caret_column = field.text.length()

func close() -> void:
	waiting = false
	hide()

func show_error(error: String) -> void:
	status.text = error
	status.show()

func _sign() -> void:
	if visible:
		signed.emit(field.text)

func _signature(page: Container, normal: Font) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	var caption := _line(row, "Signed:", normal, 22, BillPage.INK)
	caption.size_flags_vertical = Control.SIZE_SHRINK_END
	field.custom_minimum_size = Vector2(NAME_WIDTH, 52)
	field.context_menu_enabled = false
	field.keep_editing_on_text_submit = true
	field.caret_blink = true
	field.add_theme_font_override("font", handwriting)
	field.add_theme_color_override("font_color", BillPage.INK)
	field.add_theme_color_override("caret_color", BillPage.INK)
	field.add_theme_color_override("font_selected_color", BillPage.INK)
	field.add_theme_color_override("selection_color", Color(BillPage.INK, 0.18))
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = BillPage.INK
	line.border_width_bottom = 2
	line.content_margin_left = 6
	line.content_margin_right = 6
	field.add_theme_stylebox_override("normal", line)
	field.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	field.text_changed.connect(_typed)
	field.text_submitted.connect(func(_text_typed: String): _sign())
	# A click beside the line must not put the pen down.
	field.editing_toggled.connect(func(on: bool):
		if not on and is_visible_in_tree():
			write.call_deferred())
	row.add_child(field)

# Anything a name can't have is not typed, and a full line takes no more. The field itself has no
# limit, so that a pasted name is cleaned before it is cut.
func _typed(text_typed: String) -> void:
	var kept := PlayerName.clean(text_typed)
	var caret_at := field.caret_column
	if _held.lstrip(" ").length() >= PlayerName.MAX_LENGTH and text_typed.length() == _held.length() + 1 \
			and caret_at > 0 and text_typed.erase(caret_at - 1) == _held:
		kept = _held # One more letter on a full line.
	if kept != text_typed:
		var caret := field.caret_column - (text_typed.length() - kept.length())
		field.text = kept
		field.caret_column = maxi(0, caret)
	_held = kept
	_fit()

# A long name is written smaller, so that all of it stays on the line.
func _fit() -> void:
	var size_now := NAME_SIZE
	while size_now > 12 and handwriting.get_string_size(field.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x > NAME_WIDTH - 16:
		size_now -= 1
	field.add_theme_font_size_override("font_size", size_now)

func _line(parent: Container, caption: String, font: Font, px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	ContractScreen.add_line(parent, label, font, px, color)
	return label

func _text(page: Container, caption: String, font: Font) -> void:
	var label := _line(page, caption, font, 18, BillPage.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH - MARGIN * 2

func _row(page: Container, caption: String, figure: String, font: Font, px: int) -> Label:
	var row := HBoxContainer.new()
	page.add_child(row)
	var name_label := _line(row, caption, font, px, BillPage.INK)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return _line(row, figure, font, px, BillPage.INK)

func _rule(page: Container) -> void:
	var rule := ColorRect.new()
	rule.color = Color(BillPage.INK, 0.45)
	rule.custom_minimum_size.y = 2
	page.add_child(rule)
