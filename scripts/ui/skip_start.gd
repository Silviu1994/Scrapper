extends Control

# Asks once before the start of the game is skipped. The game is paused behind it.
signal cancelled
signal confirmed

var heading := Label.new()
var body := Label.new()
var confirm := Button.new()
var keep := Button.new()

func setup(normal: Font, bold: Font) -> void:
	var column := ContractScreen.column_on(self, 22)
	heading.text = "Skip the start?"
	body.text = "Your truck will be waiting."
	ContractScreen.add_line(column, heading, bold, 44, Color("f5f5ec"))
	ContractScreen.add_line(column, body, normal, 24, Color("bdd2d8"))
	ContractScreen.add_button(column, confirm, "Skip the start", bold, "ff9c46", "132431", confirmed.emit)
	ContractScreen.add_button(column, keep, "Keep going", bold, "294552", "f5f5ec", cancelled.emit)
	hide()
