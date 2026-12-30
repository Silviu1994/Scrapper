class_name BoothScreen
extends Control

# The booth's three pages: what is sold from the truck, the bill for what the player owes, and the tools
# Sol sells.
signal sell_requested(kind: String, count: int)
signal sell_all_requested
signal pay_requested(amount: int)
signal buy_requested(id: String)
signal closed

const ACCENT := Color("ff9c46")
# As tall as the tallest page, so the buttons under the pages stay in one place and no page's own button is
# ever where they are.
const PAGE_HEIGHT := 710.0

var sell_page := SellPage.new()
var bill_page := BillPage.new()
var tools_page := ToolsPage.new()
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
	style.set_content_margin_all(32)
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	column.get_parent().add_child(panel)
	column.reparent(panel)
	ContractScreen.add_line(column, _head, bold, 17, ACCENT)
	var pages := VBoxContainer.new()
	pages.custom_minimum_size.y = PAGE_HEIGHT
	column.add_child(pages)
	pages.add_child(sell_page)
	sell_page.empty_hint = "   /   Go to the wheel"
	sell_page.setup(normal, bold)
	sell_page.sell_requested.connect(sell_requested.emit)
	sell_page.sell_all_requested.connect(sell_all_requested.emit)
	pages.add_child(bill_page)
	bill_page.setup(normal, bold)
	bill_page.pay_requested.connect(pay_requested.emit)
	pages.add_child(tools_page)
	tools_page.setup(normal, bold)
	tools_page.buy_requested.connect(buy_requested.emit)
	# Under each page: the ways to the other two, and out.
	var ways := HBoxContainer.new()
	ways.alignment = BoxContainer.ALIGNMENT_CENTER
	ways.add_theme_constant_override("separation", 12)
	column.add_child(ways)
	ContractScreen.add_button(ways, back, "Back to selling", bold, "294552", "f5f5ec", _turn_to.bind(sell_page))
	ContractScreen.add_button(ways, see_bill, "See the bill", bold, "294552", "f5f5ec", _turn_to.bind(bill_page))
	ContractScreen.add_button(ways, see_tools, "Tools", bold, "294552", "f5f5ec", _turn_to.bind(tools_page))
	ContractScreen.add_button(ways, close, "Close   [ E / Esc ]", bold, "294552", "f5f5ec", closed.emit)
	for button: Button in [back, see_bill, see_tools, close]:
		button.custom_minimum_size.x = 210
	_turn_to(sell_page)
	hide()

# Always opens on selling.
func open(save: SolSave) -> void:
	_turn_to(sell_page)
	sell_page.open(save)
	refresh(save)
	show()

func _turn_to(page: Control) -> void:
	var heads := {sell_page: "", bill_page: "   /   BILL", tools_page: "   /   TOOLS"}
	_head.text = "SOL   /   BOOTH" + heads[page]
	for other: Control in heads:
		other.visible = other == page
	back.visible = page != sell_page
	see_bill.visible = page != bill_page
	see_tools.visible = page != tools_page

# "error" says why a sale, a payment or a purchase did not happen.
func refresh(save: SolSave, error := "") -> void:
	sell_page.refresh(save, error)
	bill_page.refresh(save, error)
	tools_page.refresh(save, error)
