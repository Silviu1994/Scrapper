class_name FurnaceButton
extends PushButton

# The CAST button beside one furnace door.
var slot := 0

func setup(caption: String, of_slot: int) -> void:
	slot = of_slot
	name = "FurnaceButton"
	build(caption, "CAST", Color("ffbf45"), Color("4a3c2b"))
