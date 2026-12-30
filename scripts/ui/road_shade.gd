class_name RoadShade
extends ColorRect

# The short dark moment of a drive: it falls before leaving and lifts on arriving.
const SECONDS := 0.4

var falling := false

func _init() -> void:
	color = Color(0.02, 0.04, 0.05, 0.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

# Dark, and nothing is clicked through it.
func fall() -> void:
	falling = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	show()
	var move := create_tween()
	move.tween_property(self, "color:a", 1.0, SECONDS)
	await move.finished

func lift() -> void:
	falling = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color.a = 1.0
	show()
	var move := create_tween()
	move.tween_interval(SECONDS * 0.5)
	move.tween_property(self, "color:a", 0.0, SECONDS)
	move.tween_callback(hide)
