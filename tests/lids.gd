extends "res://tests/play_fixture.gd"

const SharedBattery := preload("res://data/vehicles/parts/battery_pack.tres")

# Every appliance lid has a clean top. Its screws go through the rim into the frame.
func run() -> void:
	for key: String in Devices.KEYS:
		if key not in Devices.FURNITURE:
			_check_corner_lines(key)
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

# The screws near each corner stand in one line, mirrored left and right, and match
# in height where a full side panel meets a full front or back panel. The bottom hinge
# bolts of a front door share the line too. Side hinges and inner parts have their own places.
func _check_corner_lines(key: String) -> void:
	var catalog := {}
	Devices.recipe(key).mount(catalog, key, Vector3.ZERO, 0.0)
	var half: Vector3 = Devices.bounds(key).size * 0.5
	var across := {} # Distance from the middle, on the front, back and lid rims.
	var sides := {-1: {}, 1: {}} # Depth, on the left and right faces.
	var flat: Array[Dictionary] = [] # Upright panels, with the heights of their screws.
	var flank: Array[Dictionary] = []
	var packs := 0
	var pack_cover := "carpet" if key in Devices.VEHICLES else "cover"
	for spec: Dictionary in catalog.values():
		# Pack bolts fasten an internal module under the car carpet or behind the home battery cover.
		if spec.get("vehicle_part", "") == "battery_pack":
			packs += 1
			check(not spec.has("module") and spec.recovery == "intact"
				and spec.connections == ["bolt", "bolt"] and spec.points == SharedBattery.definition.points
				and spec.requires == [key + "/" + pack_cover],
				"%s: %s keeps its two shared battery pack bolts behind %s" % [key, spec.key, pack_cover])
			continue
		if spec.has("module") or (spec.kind == "panel" and catalog.values().any(
			func(panel: Dictionary) -> bool: return _fits_service_opening(spec, panel))):
			continue
		var pose := Transform3D(spec.basis, spec.center)
		var rim: bool = spec.get("edge_screws", false)
		var heights := {}
		var out := Vector3.ZERO
		# Two bolts level with each other, one each side of the front: a bottom hinge.
		var points: PackedVector2Array = spec.points
		if (spec.bolts == 2 and spec.connections == ["bolt", "bolt"] and spec.basis.z.z > 0.9
				and points[0].y == points[1].y and points[0].x * points[1].x < 0):
			for point: Vector2 in points:
				across[snappedf(absf((pose * Vector3(point.x, point.y, 0)).x), 0.001)] = true
		for i in spec.bolts:
			if spec.connections[i] != "screw":
				continue
			var point: Vector2 = spec.points[i]
			var at := pose * Vector3(point.x, signf(point.y) * spec.rim if rim else point.y, 0)
			out = spec.basis.y * signf(point.y) if rim else spec.basis.z
			heights[snappedf(at.y, 0.005)] = true
			if absf(out.z) > 0.9 and absf(at.x) > half.x - 0.1:
				across[snappedf(absf(at.x), 0.001)] = true
			elif absf(out.x) > 0.9 and absf(at.z) > half.z - 0.1:
				sides[int(signf(out.x))][snappedf(at.z, 0.001)] = true
		if heights and not rim:
			var levels := heights.keys()
			levels.sort()
			var panel := {"key": spec.key, "height": spec.size.y, "levels": levels}
			(flank if absf(out.x) > 0.9 else flat).append(panel)
	if key in Devices.HOME_BATTERIES:
		check(packs == Devices.HOME_BATTERIES.find(key) + 1, key + " keeps each shared battery pack")
	check(across.size() <= 1, "%s: front, back, lid and bottom hinge fasteners share one line %s" % [key, across.keys()])
	for side: int in sides:
		check(sides[side].size() <= 2, "%s: each side has one line at the front and one at the back %s" %
				[key, sides[side].keys()])
	if sides[-1] and sides[1]:
		check(sides[-1].keys().all(func(z: float) -> bool: return sides[1].has(z)) and sides[-1].size() == sides[1].size(),
				"%s: the left and right sides mirror each other" % key)
	for side: Dictionary in flank:
		for panel: Dictionary in flat:
			if panel.height >= side.height * 0.85:
				check(panel.levels == side.levels, "%s: %s and %s screws sit at the same heights %s %s" %
						[key, side.key, panel.key, side.levels, panel.levels])

# A cover fitted into a sheet's opening attaches to its own service tabs.
func _fits_service_opening(cover: Dictionary, sheet: Dictionary) -> bool:
	if not sheet.has("opening") or not cover.basis.is_equal_approx(sheet.basis):
		return false
	var center: Vector3 = sheet.basis.inverse() * (cover.center - sheet.center)
	if absf(center.z) > (cover.size.z + sheet.size.z) * 0.5:
		return false
	var opening_size: Vector2 = sheet.opening
	var opening := Rect2(Vector2(sheet.opening_x, sheet.opening_y) - opening_size * 0.5, opening_size)
	var cover_size := Vector2(cover.size.x, cover.size.y)
	return opening.encloses(Rect2(Vector2(center.x, center.y) - cover_size * 0.5, cover_size))
