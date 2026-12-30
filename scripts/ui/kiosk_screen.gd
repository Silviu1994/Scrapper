class_name KioskScreen
extends Control

# The Sol kiosk's one screen: the job to hand in or take, what is sold from the truck, the tools Sol
# sells, and the bill for what the player owes.
signal hand_in_requested
signal take_requested(terms: ContractTerms)
signal sell_requested(kind: String, count: int)
signal sell_all_requested
signal pay_requested(amount: int)
signal buy_requested(id: String)
signal closed

const ACCENT := Color("ff9c46")
# As tall as the tallest page, so the buttons under the pages stay in one place and no page's own button is
# ever where they are.
const PAGE_HEIGHT := 710.0

var job_page := JobPage.new()
var sell_page := SellPage.new()
var bill_page := BillPage.new()
var tools_page := ToolsPage.new()
var ways := {} # A page to its button under the pages.
var close := Button.new()
var _head := Label.new()

func setup(normal: Font, bold: Font) -> void:
	var column := ContractScreen.column_on(self, 14)
	# A solid panel, so the kiosk behind does not show through the figures.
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
	pages.add_child(job_page)
	job_page.setup(normal, bold)
	job_page.hand_in_requested.connect(hand_in_requested.emit)
	job_page.take_requested.connect(take_requested.emit)
	pages.add_child(sell_page)
	sell_page.setup(normal, bold)
	sell_page.sell_requested.connect(sell_requested.emit)
	sell_page.sell_all_requested.connect(sell_all_requested.emit)
	pages.add_child(tools_page)
	tools_page.setup(normal, bold)
	tools_page.buy_requested.connect(buy_requested.emit)
	pages.add_child(bill_page)
	bill_page.setup(normal, bold)
	bill_page.pay_requested.connect(pay_requested.emit)
	# Under every page: the way to each, and out.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	for entry: Array in [[job_page, "Jobs"], [sell_page, "Sell"], [tools_page, "Buy"], [bill_page, "Bill"]]:
		var button := Button.new()
		ContractScreen.add_button(row, button, entry[1], bold, "294552", "f5f5ec", turn_to.bind(entry[0]))
		button.custom_minimum_size.x = 150
		ways[entry[0]] = button
	ContractScreen.add_button(row, close, "Close   [ E / Esc ]", bold, "294552", "f5f5ec", closed.emit)
	close.custom_minimum_size.x = 210
	turn_to(job_page)
	hide()

# Always opens on the jobs.
func open(save: SolSave, jobs: Array[Dictionary], start := {}) -> void:
	turn_to(job_page)
	sell_page.open(save)
	refresh(save, jobs, "", "", start)
	show()

# The open page's button stays dark.
func turn_to(page: Control) -> void:
	var heads := {job_page: "JOBS", sell_page: "SELL", tools_page: "BUY", bill_page: "BILL"}
	_head.text = "SOL   /   KIOSK   /   " + heads[page]
	for other: Control in heads:
		other.visible = other == page
		if ways.has(other):
			ways[other].disabled = other == page

# `handed` says what has just been handed in. "error" says why nothing happened.
func refresh(save: SolSave, jobs: Array[Dictionary], handed := "", error := "", start := {}) -> void:
	job_page.refresh(save, jobs, handed, error, start)
	sell_page.refresh(save, error)
	bill_page.refresh(save, error)
	tools_page.refresh(save, error)
