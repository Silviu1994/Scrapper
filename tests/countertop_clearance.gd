extends SceneTree

var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func bounds(part: Dictionary) -> AABB:
	return Transform3D(part.basis, part.center) * AABB(-part.size * 0.5, part.size)

func _initialize() -> void:
	var catalog := {}
	var oven: Resource = load("res://data/objects/countertop_oven.tres")
	oven.mount(catalog, "oven", Vector3.ZERO, 0.0)
	var board: Dictionary = catalog["oven/board"]
	var heater: Dictionary = catalog["oven/heating_element"]
	var board_box := bounds(board)
	var heater_box := bounds(heater)
	check(not board_box.intersects(heater_box), "motherboard and heater bodies do not overlap")
	check(board_box.position.y >= heater_box.end.y + 0.005, "motherboard clears the heater by at least 5 mm")
	check(board.requires == ["oven/top"] and heater.requires == ["oven/rear"], "top and rear independently cover board and heater")
	check(board.bolts == 2 and heater.bolts == 2 and board.approach.y > 0.9 and heater.approach.z < -0.9, "both components have two accessible fasteners facing their covers")
	check("oven/board" in catalog["oven/base"].requires and "oven/heating_element" in catalog["oven/base"].requires, "both components lock the frame")
	print("%d/%d passed" % [checks - failures, checks])
	quit(1 if failures else 0)
