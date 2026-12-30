class_name BillPage
extends VBoxContainer

# Sol's bill as a sheet of paper, and the controls under it for paying extra.
signal pay_requested(amount: int)

const STEP := 10
# A held minus or plus steps again after this long, and then this often.
const HOLD_WAIT := 0.4
const HOLD_EVERY := 0.06
const WIDTH := 480
const PAPER := Color("e9e2cd")
const INK := Color("1d2b31")
const FADED := Color("5d6668")
const RED := Color("a8321f")

var rows := {} # A line of the bill, "Total", "Paid so far" or "Still owed" to its figure.
var made_out := Label.new()
var terms := Label.new() # What Sol still takes, or that nothing is left.
var credits := Label.new()
var controls := HBoxContainer.new()
var minus := Button.new()
var chosen := Label.new()
var plus := Button.new()
var pay := Button.new()
var status := Label.new()
## Laid out for the truck's screen: the sheet a little closer set, so paying stays in sight.
var narrow := false
var amount := 0
var _save: SolSave
var _normal: Font
var _held := 0 # -1 or 1 while minus or plus is down.
var _wait := 0.0

func setup(normal: Font, bold: Font) -> void:
	_normal = normal
	add_theme_constant_override("separation", 8 if narrow else 14)
	_sheet(normal, bold)
	ContractScreen.add_line(self, credits, bold, 24, Color("f5f5ec"))
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 10)
	add_child(controls)
	_stepper(minus, "-", -1, bold)
	ContractScreen.add_line(controls, chosen, bold, 28, Color("f5f5ec"))
	chosen.custom_minimum_size.x = 150
	_stepper(plus, "+", 1, bold)
	ContractScreen.add_button(controls, pay, "Pay", bold, "ff9c46", "132431", _pay)
	pay.custom_minimum_size.x = 150
	ContractScreen.add_line(self, status, bold, 20, Color("ff7a6b"))

# Shows what the save holds. A payment that failed keeps the chosen amount.
func refresh(save: SolSave, error := "") -> void:
	_save = save
	_held = 0
	if not error:
		amount = 0
	var bill := SolSave.BILL
	var owed := save.owed()
	made_out.text = "Made out to:  " + PlayerName.current()
	# A long name is written smaller, so the sheet keeps its width.
	var px := 22
	while px > 12 and _normal.get_string_size(made_out.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > WIDTH - 48:
		px -= 1
	made_out.add_theme_font_size_override("font_size", px)
	rows["Total"].text = str(bill.total())
	rows["Paid so far"].text = str(bill.total() - owed)
	rows["Still owed"].text = "%d credits" % owed if owed else "PAID"
	terms.text = ("Sol keeps %d%% of every sale until this is paid." % bill.share_percent if owed
			else "Account settled. Sol keeps nothing more.")
	credits.text = "Your credits:  %d" % save.credits
	controls.visible = owed > 0
	status.text = error
	status.visible = not error.is_empty()
	_show_amount()

func _sheet(normal: Font, bold: Font) -> void:
	var sheet := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.set_content_margin_all(14 if narrow else 24)
	sheet.add_theme_stylebox_override("panel", style)
	add_child(sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0 if narrow else 4)
	sheet.add_child(column)
	var seller := Label.new()
	seller.text = SolSave.BILL.seller.to_upper()
	ContractScreen.add_line(column, seller, bold, 30, INK)
	var kind := Label.new()
	kind.text = "STATEMENT OF ACCOUNT"
	ContractScreen.add_line(column, kind, normal, 17, FADED)
	ContractScreen.add_line(column, made_out, normal, 22, INK)
	_rule(column)
	for line: Array in SolSave.BILL.lines:
		_row(column, line[0], normal, normal, 22).text = str(line[1])
	_rule(column)
	rows["Total"] = _row(column, "Total", bold, bold, 22)
	rows["Paid so far"] = _row(column, "Paid so far", normal, normal, 22)
	rows["Still owed"] = _row(column, "Still owed", bold, bold, 30)
	rows["Still owed"].add_theme_color_override("font_color", RED)
	ContractScreen.add_line(column, terms, normal, 17, FADED)

func _row(column: Container, caption: String, left: Font, right: Font, px: int) -> Label:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = WIDTH - 48
	column.add_child(row)
	var name_label := Label.new()
	name_label.text = caption
	ContractScreen.add_line(row, name_label, left, px, INK)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var value := Label.new()
	ContractScreen.add_line(row, value, right, px, INK)
	rows[caption] = value
	return value

func _rule(column: Container) -> void:
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.45)
	rule.custom_minimum_size.y = 2
	column.add_child(rule)

func _stepper(button: Button, caption: String, way: int, bold: Font) -> void:
	ContractScreen.add_button(controls, button, caption, bold, "294552", "f5f5ec", _hold.bind(way))
	button.custom_minimum_size.x = 64
	# Steps as it goes down, and again while it stays down.
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.button_up.connect(func(): _held = 0)

func _hold(way: int) -> void:
	_held = way
	_wait = HOLD_WAIT
	_step(way)

func _process(delta: float) -> void:
	if not _held:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait += HOLD_EVERY
		_step(_held)

# A screen that closes under a held button may never hear it come up.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_held = 0

# In tens, with a last step to the exact end of what can be paid.
@warning_ignore("integer_division")
func _step(way: int) -> void:
	var next := (amount / STEP + 1) * STEP if way > 0 else (amount - 1) / STEP * STEP
	amount = clampi(next, 0, _save.payable())
	_show_amount()

func _show_amount() -> void:
	chosen.text = "%d credits" % amount
	minus.disabled = amount <= 0
	plus.disabled = amount >= _save.payable()
	pay.disabled = amount <= 0

# The amount goes once. It is chosen again for the next payment.
func _pay() -> void:
	if amount > 0:
		pay_requested.emit(amount)
