class_name ContractButton
extends PushButton

# Ends the contract, from the ground beside the ramp. Dark until the minimum is melted.
var line: ScrapLine

func setup(source: ScrapLine) -> void:
	line = source
	name = "ContractButton"
	build("Contract button", "FINISH", Color("6bf08a"), Color("26382c"))
	line.state.inventory_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	set_lit(line.contract != null and line.iron_missing() == 0)
