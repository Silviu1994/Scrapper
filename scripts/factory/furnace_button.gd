class_name FurnaceButton
extends PushButton

# The CAST button beside the furnace door.
func setup(caption: String) -> void:
	name = "FurnaceButton"
	build(caption, "CAST", Color("ffbf45"), Color("4a3c2b"))
