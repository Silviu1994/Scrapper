class_name BoothScreen
extends Control

# Sol's iron sale: the last contract's iron, what it is worth and the credits owned.
signal sell_requested
signal closed

const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const ACCENT := Color("ff9c46")
const TEAL := Color("7fdfce")

var sale := VBoxContainer.new() # The rows of the last contract.
var values := {} # Row name to the label on its right.
var status := Label.new()
var sell := Button.new()
var close := Button.new()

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
	var head := Label.new()
	head.text = "SOL   /   BOOTH"
	ContractScreen.add_line(column, head, bold, 17, ACCENT)
	var title := Label.new()
	title.text = "Iron sale"
	ContractScreen.add_line(column, title, bold, 44, WHITE)
	column.add_child(sale)
	sale.add_theme_constant_override("separation", 8)
	for row: String in ["Iron melted", "Above the contract", "Ingots brought", "Price per ingot", "Total"]:
		values[row] = _row(sale, row, normal, bold, 24)
	var rule := ColorRect.new()
	rule.color = Color("314852")
	rule.custom_minimum_size = Vector2(440, 2)
	column.add_child(rule)
	values["Credits"] = _row(column, "Credits", normal, bold, 34)
	ContractScreen.add_line(column, status, bold, 22, TEAL)
	ContractScreen.add_button(column, sell, "Sell all ingots", bold, "ff9c46", "132431", sell_requested.emit)
	ContractScreen.add_button(column, close, "Close   [ E / Esc ]", bold, "294552", "f5f5ec", closed.emit)
	hide()

# "error" says why a sale did not happen.
func refresh(save: SolSave, error := "") -> void:
	sale.visible = save.iron > 0
	values["Iron melted"].text = str(save.melted)
	values["Above the contract"].text = str(maxi(0, save.melted - save.minimum))
	values["Ingots brought"].text = str(save.iron)
	values["Price per ingot"].text = "%d credits" % save.price
	values["Total"].text = "%d credits" % save.total()
	values["Credits"].text = str(save.credits)
	sell.visible = save.iron > 0
	sell.disabled = not save.unsold()
	sell.text = "Sell all ingots" if save.unsold() else "Sold"
	status.text = error if error else ("" if save.unsold() else ("Contract finished" if save.iron else "Nothing to sell"))
	status.add_theme_color_override("font_color", Color("ff7a6b") if error else TEAL)
	status.visible = not status.text.is_empty()

func _row(parent: Container, caption: String, normal: Font, bold: Font, px: int) -> Label:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = 440
	parent.add_child(row)
	var name_label := Label.new()
	name_label.text = caption
	ContractScreen.add_line(row, name_label, normal, px, MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var value := Label.new()
	ContractScreen.add_line(row, value, bold, px, WHITE)
	return value
