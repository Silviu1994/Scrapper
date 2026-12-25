extends "res://tests/play_fixture.gd"

# Every appliance lid has a clean top. Its screws go through the rim into the frame.
func run() -> void:
	check(appliances().save(slot).is_empty(), "Stage the appliances")
	await restore()
	for symbol: String in ["washer", "dryer", "dishwasher", "oven", "countertop_oven", "microwave", "fridge", "boiler"]:
		var id := device_id(symbol)
		var lid: ScrapComponent = parts[id + ("/lid" if symbol == "boiler" else "/top")]
		check(lid.bolts.size() == 4 and lid.bolts.all(func(screw: Node3D) -> bool: return absf(screw.global_basis.z.y) < 0.01),
			symbol + " has no screws on top")
		check(_tabs_meet(lid), symbol + " screws go into steel tabs on the frame")
		for i in 4:
			check(sight(lid.id, i), "Reach %s lid screw %d while standing" % [symbol, i + 1])
			turn_bolt(10)
		check(lid.id in line.ready and game.town.pick_up(lid) and line.held == lid.id, "Lift the %s lid off" % symbol)
		check(game.town.drop_at(Vector3(-15 + line.dropped.size() * 1.5, 0.3, -60)), "Put the %s lid down" % symbol)
	finish()

func _tabs_meet(lid: ScrapComponent) -> bool:
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		if spec.object_id != lid.data.object_id or not spec.has("lid_tabs"):
			continue
		var pose := Transform3D(spec.basis, spec.center)
		return lid.bolts.all(func(screw: Node3D) -> bool:
			return spec.lid_tabs.any(func(tab: Dictionary) -> bool:
				return (pose * tab.rim).distance_to(screw.global_position) < 0.02))
	return false
