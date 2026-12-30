class_name ToolsPage
extends VBoxContainer

# The booth's tools: what each does, its price, and a button to buy it.
signal buy_requested(id: String)

const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const TEAL := Color("7fdfce")
const SHORT := Color("ff9c46")

## Laid out for the truck's screen.
var narrow := false
var credits := Label.new()
var status := Label.new()
var buttons: Dictionary[String, Button] = {}

func setup(normal: Font, bold: Font) -> void:
	add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "Tools"
	ContractScreen.add_line(self, title, bold, 32 if narrow else 44, WHITE)
	ContractScreen.add_line(self, credits, bold, 24, WHITE)
	for id: String in GameState.booth_tools():
		_row(id, normal, bold)
	ContractScreen.add_line(self, status, bold, 20, Color("ff7a6b"))

# Shows what the save holds. "error" says why a purchase did not happen.
func refresh(save: SolSave, error := "") -> void:
	credits.text = "Your credits:  %d" % save.credits
	for id: String in buttons:
		var owned := id in save.upgrades
		var missing := save.missing(id)
		var button := buttons[id]
		button.disabled = owned or missing > 0
		button.text = "Bought" if owned else ("Need %d more" % missing if missing else "Buy")
		button.add_theme_color_override("font_disabled_color", TEAL if owned else SHORT)
	status.text = error
	status.visible = not error.is_empty()

func _row(id: String, normal: Font, bold: Font) -> void:
	var tool := GameState.UPGRADES[id]
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("233f4c")
	style.set_corner_radius_all(4)
	style.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel", style)
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	words.custom_minimum_size.x = 300 if narrow else 390
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	for line: Array in [[tool.title, bold, 26, WHITE], [tool.description, normal, 20, MUTED],
			["%d credits" % tool.price, bold, 22, TEAL]]:
		var label := Label.new()
		label.text = line[0]
		ContractScreen.add_line(words, label, line[1], line[2], line[3])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if narrow else TextServer.AUTOWRAP_OFF
	var button := Button.new()
	ContractScreen.add_button(row, button, "Buy", bold, "ff9c46", "132431", buy_requested.emit.bind(id))
	button.custom_minimum_size.x = 170 if narrow else 220
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buttons[id] = button
