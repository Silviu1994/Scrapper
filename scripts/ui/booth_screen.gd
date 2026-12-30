class_name BoothScreen
extends Control

# The booth's three pages: Sol's iron sale, the bill for what the player owes, and the tools it sells.
signal sell_requested
signal pay_requested(amount: int)
signal buy_requested(id: String)
signal closed

const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const ACCENT := Color("ff9c46")
const TEAL := Color("7fdfce")

var sale_page := VBoxContainer.new()
var bill_page := BillPage.new()
var tools_page := ToolsPage.new()
var sale := VBoxContainer.new() # The rows of the last contract.
var values := {} # Row name to the label on its right.
var status := Label.new()
var sell := Button.new()
var see_bill := Button.new()
var see_tools := Button.new()
var back := Button.new()
var close := Button.new()
var _head := Label.new()

func setup(normal: Font, bold: Font) -> void:
	var column := ContractScreen.column_on(self, 14)
	# A solid panel, so the booth behind does not show through the figures.
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0d1d26")
	style.border_color = ACCENT
	style.border_width_top = 5
	style.set_content_margin_all(40)
	panel.add_theme_stylebox_override("panel", style)
	column.get_parent().add_child(panel)
	column.reparent(panel)
	ContractScreen.add_line(column, _head, bold, 17, ACCENT)
	sale_page.add_theme_constant_override("separation", 12)
	column.add_child(sale_page)
	var title := Label.new()
	title.text = "Iron sale"
	ContractScreen.add_line(sale_page, title, bold, 44, WHITE)
	sale_page.add_child(sale)
	sale.add_theme_constant_override("separation", 6)
	for row: String in ["Iron melted", "Above the contract", "Ingots brought", "Price per ingot", "Total",
			"Sol's share", "You keep"]:
		values[row] = _row(sale, row, normal, bold, 24)
	var rule := ColorRect.new()
	rule.color = Color("314852")
	rule.custom_minimum_size = Vector2(BillPage.WIDTH, 2)
	sale_page.add_child(rule)
	values["Still owed"] = _row(sale_page, "Still owed", normal, bold, 24)
	values["Credits"] = _row(sale_page, "Credits", normal, bold, 34)
	ContractScreen.add_line(sale_page, status, bold, 22, TEAL)
	ContractScreen.add_button(sale_page, sell, "Sell all ingots", bold, "ff9c46", "132431", sell_requested.emit)
	column.add_child(bill_page)
	bill_page.setup(normal, bold)
	bill_page.pay_requested.connect(pay_requested.emit)
	column.add_child(tools_page)
	tools_page.setup(normal, bold)
	tools_page.buy_requested.connect(buy_requested.emit)
	# Under each page: the ways to the other two, and out.
	var ways := HBoxContainer.new()
	ways.alignment = BoxContainer.ALIGNMENT_CENTER
	ways.add_theme_constant_override("separation", 12)
	column.add_child(ways)
	ContractScreen.add_button(ways, back, "Back to the sale", bold, "294552", "f5f5ec", _turn_to.bind(sale_page))
	ContractScreen.add_button(ways, see_bill, "See the bill", bold, "294552", "f5f5ec", _turn_to.bind(bill_page))
	ContractScreen.add_button(ways, see_tools, "Tools", bold, "294552", "f5f5ec", _turn_to.bind(tools_page))
	ContractScreen.add_button(ways, close, "Close   [ E / Esc ]", bold, "294552", "f5f5ec", closed.emit)
	for button: Button in [back, see_bill, see_tools, close]:
		button.custom_minimum_size.x = 210
	_turn_to(sale_page)
	hide()

# Always opens on the sale.
func open(save: SolSave) -> void:
	_turn_to(sale_page)
	refresh(save)
	show()

func _turn_to(page: Control) -> void:
	var heads := {sale_page: "", bill_page: "   /   BILL", tools_page: "   /   TOOLS"}
	_head.text = "SOL   /   BOOTH" + heads[page]
	for other: Control in heads:
		other.visible = other == page
	back.visible = page != sale_page
	see_bill.visible = page != bill_page
	see_tools.visible = page != tools_page

# "error" says why a sale, a payment or a purchase did not happen.
func refresh(save: SolSave, error := "") -> void:
	sale.visible = save.iron > 0
	values["Iron melted"].text = str(save.melted)
	values["Above the contract"].text = str(maxi(0, save.melted - save.minimum))
	values["Ingots brought"].text = str(save.iron)
	values["Price per ingot"].text = "%d credits" % save.price
	values["Total"].text = "%d credits" % save.total()
	values["Sol's share"].text = "%d credits" % save.share()
	values["You keep"].text = "%d credits" % (save.total() - save.share())
	values["Still owed"].text = "%d credits" % save.owed() if save.owed() else "Paid"
	values["Credits"].text = str(save.credits)
	sell.visible = save.iron > 0
	sell.disabled = not save.unsold()
	sell.text = "Sell all ingots" if save.unsold() else "Sold"
	status.text = error if error else ("" if save.unsold() else ("Contract finished" if save.iron else "Nothing to sell") + "   /   Go to the wheel")
	status.add_theme_color_override("font_color", Color("ff7a6b") if error else TEAL)
	status.visible = not status.text.is_empty()
	bill_page.refresh(save, error)
	tools_page.refresh(save, error)

func _row(parent: Container, caption: String, normal: Font, bold: Font, px: int) -> Label:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = BillPage.WIDTH
	parent.add_child(row)
	var name_label := Label.new()
	name_label.text = caption
	ContractScreen.add_line(row, name_label, normal, px, MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var value := Label.new()
	ContractScreen.add_line(row, value, bold, px, WHITE)
	return value
