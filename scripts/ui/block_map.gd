extends RefCounted

# Plan view from the spawn end of the lane. World +Z points up, +X left.
const SCALE := 10.0
const CENTER := Vector2(-150, 41)
const PAPER := Color("10222c")
const TARMAC := Color("3b5055")
const EDGE := Color("789395")
const WHITE := Color("f5f5ec")
const TEAL := Color("86e5cd")
const AMBER := Color("ffac51")
const MUTE := Color("b0c1c6")
const EQUIPMENT := {"compressor": "Compressor", "generator": "Generator", "pump": "Water pump", "motor": "Motor"}
const STREET := {"streetlight": "Streetlight", "sign": "Road sign", "utility": "Utility line", "yard_gate": "Service gate"}

func _point(world: Vector3) -> Vector2:
	var offset := world - SiteManager.BLOCK.ORIGIN
	return CENTER - Vector2(offset.x, offset.z) * SCALE

func _box(hud: Control, center: Vector2, extent: Vector2, color: Color) -> void:
	hud.draw_rect(Rect2(center - extent * 0.5, extent), color)

func _label(hud: SalvageHUD, point: Vector2, text: String, color := WHITE) -> void:
	hud._text(point - Vector2(110, -6), text, 18, color, true, 220)

func _badge(hud: SalvageHUD, point: Vector2, symbol: String, tint: Color) -> void:
	hud.draw_circle(point, 14, PAPER)
	hud.draw_circle(point, 12, tint)
	hud._text(point + Vector2(-11, 6), symbol.left(1).to_upper(), 17, PAPER, true, 22)

func _street_icon(hud: SalvageHUD, pos: Vector2, symbol: String) -> void:
	hud.draw_circle(pos, 12, PAPER)
	match symbol:
		"streetlight":
			hud.draw_circle(pos - Vector2(0, 3), 5, AMBER)
			_box(hud, pos + Vector2(0, 5), Vector2(6, 3), AMBER)
		"sign":
			_box(hud, pos - Vector2(0, 3), Vector2(14, 8), TEAL)
			_box(hud, pos + Vector2(0, 5), Vector2(3, 8), TEAL)
		"utility":
			_box(hud, pos, Vector2(4, 15), WHITE)
			_box(hud, pos - Vector2(0, 4), Vector2(14, 3), WHITE)
		"yard_gate":
			hud.draw_rect(Rect2(pos - Vector2(8, 6), Vector2(16, 12)), TEAL, false, 2)
			hud.draw_line(pos - Vector2(7, 5), pos + Vector2(7, 5), TEAL, 2)

func _street(hud: SalvageHUD) -> void:
	var line := hud.state.line
	for id: String in line.catalog:
		var part: Dictionary = line.catalog[id]
		if part.get("map_symbol") not in STREET or line.detached(id):
			continue
		match part.map_symbol:
			"utility":
				if part.kind == "cable":
					var delta := Vector2(part.basis.x.x, part.basis.x.z) * absf(part.points[0].x) * SCALE
					hud.draw_line(_point(part.origin) - delta, _point(part.origin) + delta, WHITE, 2)
				else:
					_street_icon(hud, _point(part.center), "utility")
			"yard_gate":
				var pos := _point(part.center)
				if part.key == "gate":
					_street_icon(hud, pos, "yard_gate")
				elif part.kind == "panel":
					_box(hud, pos, Vector2(part.size.x * SCALE, 5), EDGE)
				elif part.key.begins_with("post"):
					_box(hud, pos, Vector2(5, 10), TEAL)
			_:
				if part.key == "post":
					_street_icon(hud, _point(part.origin), part.map_symbol)
	var x := -505
	for key: String in STREET:
		_street_icon(hud, Vector2(x, 342), key)
		hud._text(Vector2(x + 18, 348), STREET[key], 17, WHITE, true)
		x += 161

func _object_marker(hud: SalvageHUD, part: Dictionary) -> void:
	var point := _point(part.origin)
	if part.map_symbol in EQUIPMENT:
		_badge(hud, point, part.map_symbol, TEAL)
		return
	# Keep the callouts in the alleys between the building and vehicle labels.
	var offset := Vector2(0, -27)
	match part.map_symbol:
		"washer": offset.y = -34
		"dryer": offset = Vector2(58, -97)
		"dishwasher": offset = Vector2(18, -29)
		"oven": offset = Vector2(16, 14)
		"countertop_oven": offset = Vector2(-18, 30)
		"cabinet": offset = Vector2(18, 24)
		"dumpster": offset = Vector2(4, 19)
		"refrigerator": offset.y = -16
		"microwave": offset = Vector2(-6, -163)
		"computer": offset = Vector2(16, -174)
		"fan": offset.y = -31
		"toolbox": offset = Vector2(-20, 38)
	var icon := point + offset
	hud.draw_line(point, icon, TEAL, 2)
	hud.draw_circle(point, 4, TEAL)
	match part.map_symbol:
		"fan":
			hud.draw_arc(icon, 11, 0, TAU, 24, TEAL, 2, true)
			for i in 3:
				hud.draw_circle(icon + Vector2.UP.rotated(i * TAU / 3) * 5, 3.5, TEAL)
		"toolbox":
			_box(hud, icon, Vector2(24, 15), TEAL)
			_box(hud, icon - Vector2(0, 9), Vector2(10, 4), TEAL)
			_box(hud, icon - Vector2(0, 2), Vector2(24, 2), PAPER)
		"refrigerator":
			_box(hud, icon, Vector2(16, 25), TEAL)
			_box(hud, icon - Vector2(0, 4), Vector2(16, 2), PAPER)
			_box(hud, icon + Vector2(-4, 3), Vector2(2, 6), PAPER)
		"microwave":
			_box(hud, icon, Vector2(26, 17), TEAL)
			_box(hud, icon - Vector2(3, 0), Vector2(14, 11), PAPER)
			hud.draw_circle(icon + Vector2(8, 3), 2, PAPER)
		"computer":
			_box(hud, icon, Vector2(15, 25), TEAL)
			_box(hud, icon - Vector2(0, 7), Vector2(10, 3), PAPER)
			hud.draw_circle(icon + Vector2(0, 5), 2.5, PAPER)
		"cabinet":
			_box(hud, icon, Vector2(18, 23), TEAL)
			hud.draw_polyline(PackedVector2Array([icon + Vector2(3, -8), icon + Vector2(-3, 0),
					icon + Vector2(3, 0), icon + Vector2(-3, 8)]), PAPER, 2.5, true)
		"dumpster":
			_box(hud, icon, Vector2(22, 12), TEAL)
			_box(hud, icon - Vector2(0, 9), Vector2(28, 3), TEAL)
			for side in [-1, 1]:
				hud.draw_circle(icon + Vector2(side * 7, 9), 2.5, TEAL)
		_:
			_box(hud, icon, Vector2(18, 19), TEAL)
			hud.draw_circle(icon + Vector2(0, 2), 5, PAPER)
	# Keep the Workshop approach free for the player and loose parts.
	var label: String = "Fan" if part.map_symbol == "fan" else part.object_title
	if part.map_symbol == "cabinet":
		label = "Cabinet"
	var width := hud.heavy.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var label_x := 20.0 if part.map_symbol in ["computer", "dumpster", "dryer", "dishwasher", "oven"] else -width - 22
	hud._text(icon + Vector2(label_x, 6), label, 18, TEAL, true)

# Use the same rotated footprint and surviving assemblies as the yard.
static func building_counts(line: ScrapLine) -> Dictionary:
	var halls := {}
	var furnishings := {}
	for id: String in line.catalog:
		var part: Dictionary = line.catalog[id]
		if not line.custom_plot and ScrapLine.LAYOUT.retired_building_part(part):
			continue
		if not part.has("footprint"):
			var placed: bool = part.has("furnished_by") or not part.get("interior", "").is_empty()
			if placed and part.has("object_id") and not line.detached(id):
				furnishings[part.object_id] = part
			continue
		if not halls.has(part.object_id):
			halls[part.object_id] = {"plan": part.footprint, "title": part.object_title,
				"remaining": [], "furniture": {}, "fixture_label": "", "shutter_closed": false}
		if not line.detached(id):
			halls[part.object_id].remaining.append(part)
			if part.kind == "door":
				halls[part.object_id].shutter_closed = true
	# Furniture can outlive its shell. Count it independently in either mount order.
	for item: Dictionary in furnishings.values():
		var owner: String = item.get("furnished_by", item.get("interior", ""))
		if halls.has(owner):
			halls[owner].furniture[item.object_id] = item.origin
			halls[owner].fixture_label = item.object_title
	return halls

func _blueprints(hud: SalvageHUD) -> void:
	var halls := building_counts(hud.state.line)
	for id: String in halls:
		var hall: Dictionary = halls[id]
		var pose: Transform3D = hall.plan.pose
		var half: Vector2 = hall.plan.size * 0.5
		var corners := PackedVector2Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2.ONE, Vector2(-1, 1)]:
			corners.append(_point(pose * Vector3(corner.x * half.x, 0, corner.y * half.y)))
		var count: int = hall.remaining.size()
		var two_levels: bool = hall.plan.has("stair_opening")
		var local := pose.affine_inverse() * hud.player.global_position
		var upper_view := two_levels and local.y > 1.5 and absf(local.x) < half.x and absf(local.z) < half.y
		var fill := Color("754a38") if count else TARMAC
		if id == "shed" and count:
			fill = Color("996c3c")
		elif id == "workshop" and count:
			fill = Color("486b76")
		if hall.plan.has("tiles"):
			var radius: float = hall.plan.spacing * 0.5
			for tile: Vector3 in hall.plan.tiles:
				var shape := PackedVector2Array()
				for offset: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2.ONE, Vector2(-1, 1)]:
					shape.append(_point(pose * (tile + Vector3(offset.x, 0, offset.y) * radius)))
				hud.draw_colored_polygon(shape, fill)
		else:
			hud.draw_colored_polygon(corners, fill)
		for fixture_id: String in hall.furniture:
			var extent := Vector2(14, 6) if fixture_id in ["shelving_01", "desk_01"] else Vector2(6, 14)
			_box(hud, _point(hall.furniture[fixture_id]), extent, TEAL)
		# Draw the structure under the panels so an intact wall still
		# reads as a solid boundary. Both levels share a grid line.
		for part: Dictionary in hall.remaining:
			if part.kind == "rail":
				var rail_span: Vector3 = part.basis.x * part.size.x * 0.5
				hud.draw_line(_point(part.center - rail_span), _point(part.center + rail_span), WHITE, 1)
		for part: Dictionary in hall.remaining:
			if part.kind == "stairs":
				var rungs := PackedVector2Array()
				var run: float = hall.plan.stair_opening.y * 0.4
				for z in [-run, 0.0, run]:
					rungs.append(_point(pose * Vector3(-0.75, 0, z)))
					rungs.append(_point(pose * Vector3(0.75, 0, z)))
				hud.draw_multiline(rungs, TEAL, 2)
				hud.draw_line(rungs[0], rungs[4], TEAL, 2)
				hud.draw_line(rungs[1], rungs[5], TEAL, 2)
			if part.kind == "door":
				var half_width: Vector3 = part.basis.x * part.size.x * 0.5
				var left := _point(part.center - half_width)
				var right := _point(part.center + half_width)
				hud.draw_line(left, right, AMBER, 8)
				hud.draw_line(left, right, PAPER, 2)
			elif part.kind == "wall":
				if part.get("upper", false) != upper_view:
					continue
				var span: Vector3 = part.basis.x * part.size.x * 0.5
				var color := TEAL if part.get("partition", false) else AMBER
				hud.draw_line(_point(part.center - span), _point(part.center + span), color, 3)
			elif part.kind == "beam":
				_box(hud, _point(part.center), Vector2(5, 5), WHITE)
		if count and not upper_view and not hall.shutter_closed:
			for entry: Vector3 in hall.plan.entries:
				var marker := PackedVector2Array()
				for x in [-1, 0, 1]:
					marker.append(_point(pose * (entry + Vector3(x * 0.65, 0, abs(x) * 0.5 - 0.22))))
				hud.draw_polyline(marker, TEAL, 3)
		var center := _point(pose.origin)
		if hall.plan.get("shutter", false):
			# Keep both labels off the walkable area and the shutter symbol.
			for corner: Vector2 in corners:
				center.y = minf(center.y, corner.y - 28)
			var total := str(count) if count else "Clear"
			var hall_caption := "%s / %s" % [hall.title, total]
			if id == "workshop":
				# Keep the desk label beside the count, above the rear pallet drops.
				hud._text(center + Vector2(-68, 0), hall_caption, 15, WHITE, true, 136)
				if hall.furniture.has("desk_01"):
					hud._text(center + Vector2(60, 0), hall.fixture_label, 15, TEAL, true, 90)
				continue
			if id == "shed":
				var shelves: bool = hall.furniture.has("shelving_01")
				hud._text(center + Vector2(-62, 16), hall_caption, 15, WHITE, true, 94 if shelves else 124)
				if shelves:
					hud._text(center + Vector2(19, 16), "Shelves", 15, TEAL, true, 62)
				continue
			# Leave room for loose pallets along both ends of the rear wall.
			var fixture: String = "Locker 17" if hall.furniture.has("locker_01") else hall.fixture_label
			center.x -= 3
			hud._text(center + Vector2(-80, -3), hall_caption, 16 if count else 15, WHITE, true, 160)
			hud._text(center + Vector2(-70, 15), fixture, 15, TEAL, true, 140)
			continue
		# Keep the plan readable when there is a partition down the middle.
		if hall.plan.has("tiles"):
			# The narrow strip between the shop and motor fits a single line.
			var tally := str(count) if count else "Clear"
			hud._text(center + Vector2(-48, half.x * SCALE + 19), "%s  /  %s" % [hall.title, tally], 16, WHITE, true, 96)
			continue
		elif two_levels:
			var start := center + Vector2(half.x * SCALE, half.y * SCALE - 22)
			hud.draw_line(start, start + Vector2(23, 0), TEAL, 2)
			center = start + Vector2(60, 0)
		else:
			center.y = -245
		var caption: String = hall.title
		if two_levels:
			caption += "  2F" if upper_view else "  1F"
		hud._text(center + Vector2(-48, -3), caption, 16, WHITE, true, 96)
		hud._text(center + Vector2(-48, 15), "%d left" % count if count else "Clear", 15, WHITE, true, 96)

func draw(hud: SalvageHUD) -> void:
	var block := hud.region.block
	var parts := block.parts
	var state := hud.state
	hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color("06141dce"))
	hud.draw_set_transform(hud.size * 0.5)
	hud.draw_rect(Rect2(-570, -370, 1140, 740), PAPER)
	hud.draw_rect(Rect2(-570, -370, 1140, 5), AMBER)
	hud.draw_rect(Rect2(-530, -209, 680, 500), Color("263c41"))
	_box(hud, CENTER + Vector2(0,-29), Vector2(96, 510), TARMAC)
	_box(hud, Vector2(-190, -300), Vector2(660, 54), TARMAC)
	for i in 16:
		_box(hud, Vector2(-500 + 41 * i, -300), Vector2(20, 3), MUTE)
	for part: SalvagePart in parts.values():
		if part.removed or not part.part_id.begins_with("Fence"):
			continue
		var span := Vector2(part.definition.size.x * SCALE - 2, 6)
		if absf(part.global_basis.z.x) > 0.5:
			span = Vector2(span.y, span.x)
		_box(hud, _point(part.global_position), span, EDGE)
	_box(hud, Vector2(-150, -209), Vector2(128, 36), Color("247365") if parts.Gate.removed else Color("ad4b2d"))
	_label(hud, Vector2(-150, -209), "OPEN" if parts.Gate.removed else "EXIT GATE")
	_blueprints(hud)
	var marked := {}
	var equipment_left := {}
	for id: String in state.line.catalog:
		var part: Dictionary = state.line.catalog[id]
		if not part.has("object_id") or part.has("vehicle_index"):
			continue
		var owner: String = part.get("furnished_by", part.get("interior", ""))
		if owner and owner not in ["shack", "shed", "workshop", "garage_01", "mill_01", "repair_01"]:
			continue
		if part.map_symbol == "building" or part.map_symbol in STREET:
			continue
		if marked.has(part.object_id) or state.line.detached(id) or part.object_id == state.line.held_device:
			continue
		marked[part.object_id] = true
		if part.map_symbol in EQUIPMENT:
			equipment_left[part.map_symbol] = true
		_object_marker(hud, part)
	for i in 3:
		var plate := parts["Battery%02d" % (i + 1)]
		var pos := _point(plate.global_position) - Vector2(0, 27)
		var tint: Color = [Color("ad5534"), Color("52869c"), Color("ba924e")][i]
		if parts["CarFrame%02d" % (i + 1)].removed:
			continue
		_box(hud, pos, Vector2(34, 62), EDGE)
		for j in 4:
			if not state.line.detached(plate.vehicle_id + "/wheel_" + str(j + 1)):
				var axle := Vector2(-19 if j % 2 == 0 else 19, 17 if j < 2 else -17)
				_box(hud, pos + axle, Vector2(7, 14), PAPER)
		if not parts["CarBed%02d" % (i + 1)].removed:
			_box(hud, pos + Vector2(0, 17), Vector2(34, 26), tint)
		if not parts["CarHood%02d" % (i + 1)].removed:
			_box(hud, pos - Vector2(0, 23), Vector2(34, 16), tint)
		if not parts["CarCab%02d" % (i + 1)].removed:
			_box(hud, pos - Vector2(0, 6), Vector2(34, 20), tint)
			_box(hud, pos - Vector2(0, 8), Vector2(26, 10), PAPER)
		if not plate.removed:
			_box(hud, pos + Vector2(0, 24), Vector2(22, 7), AMBER)
	_label(hud, Vector2(-14, 131), "Vehicle parking")
	for i in 4:
		var stack := parts["Heap%02d" % (i + 1)]
		if not stack.removed:
			var point := _point(stack.global_position)
			_box(hud, point, Vector2(32, 24), EDGE)
			_box(hud, point, Vector2(6, 24), AMBER)
	_label(hud, Vector2(-14, 261), "Scrap stacks")
	var factory := _point(hud.crawler.to_global(Vector3(0, 0, 6)))
	_box(hud, factory + Vector2(88, 0), Vector2(44, 44), EDGE)
	_box(hud, factory, Vector2(146, 70), Color("c57925"))
	_label(hud, factory, "FACTORY")
	_street(hud)
	for key: String in state.line.dropped.keys() + state.line.ready:
		if key in state.line.racked_parts:
			continue
		if key in state.line.ready and state.line.catalog[key].get("object_id") == state.line.held_device:
			continue
		var pos := _point(hud.tool.town.parts[key].global_position)
		hud.draw_circle(pos.clamp(Vector2(-555, -345), Vector2(170, 345)), 5, AMBER)
	var player := hud.player
	var here := _point(player.global_position).clamp(Vector2(-550, -340), Vector2(163, 340))
	hud.draw_circle(here, 16, PAPER)
	hud.draw_circle(here, 14, TEAL)
	hud._arrow(here, Vector2(sin(player.rotation.y), cos(player.rotation.y)), PAPER)
	hud.draw_line(Vector2(185, -324), Vector2(185, 316), TARMAC, 2)
	hud._text(Vector2(224, -294), "SCRAP TOWN    /    DEMO", 18, AMBER, true)
	hud._text(Vector2(224, -236), "The First Block", 38, WHITE, true)
	hud._text(Vector2(224, -195), "Demo complete" if state.block_exited else "68 × 50 m   /   Salvage yard", 20, TEAL if state.block_exited else MUTE)
	var steps := [
		["Craft the ratchet", "%d iron ingots" % state.UPGRADES.wrench.metal, "wrench" in state.purchased],
		["Craft the powered cutter", "%d iron + battery box or power unit" % state.UPGRADES.powered.metal, "powered" in state.purchased],
		["Dismantle the gate", "Ratchet the lock, cut the weld", parts.Gate.removed],
		["Walk out to the road", "Complete the demo", state.block_exited]
	]
	for i in steps.size():
		var y := -143 + 69 * i
		var done: bool = steps[i][2]
		hud._text(Vector2(224, y), "✓" if done else "0%d" % (i + 1), 19, TEAL if done else AMBER, true)
		hud._text(Vector2(263, y), steps[i][0], 20, WHITE, true)
		hud._text(Vector2(263, y + 28), steps[i][1], 17, MUTE)
	hud.draw_line(Vector2(224, 116), Vector2(525, 116), TARMAC, 2)
	hud._text(Vector2(224, 146), "INDUSTRIAL EQUIPMENT", 17, AMBER, true)
	var index := 0
	for symbol: String in EQUIPMENT:
		var pos := Vector2(236 + 170 * (index % 2), 174 + 35 * floori(index / 2.0))
		var tint := TEAL if equipment_left.has(symbol) else EDGE
		_badge(hud, pos, symbol, tint)
		hud._text(pos + Vector2(19, 6), EQUIPMENT[symbol], 17, tint, true)
		index += 1
	hud.draw_line(Vector2(224, 233), Vector2(525, 233), TARMAC, 2)
	hud.draw_circle(Vector2(233, 259), 8, TEAL)
	hud._text(Vector2(255, 266), "You", 18, WHITE, true)
	hud.draw_circle(Vector2(321, 259), 6, AMBER)
	hud._text(Vector2(337, 266), "Dropped part", 18, WHITE, true)
	hud._text(Vector2(224, 311), "Release M to return", 18, MUTE)
	hud.draw_set_transform(Vector2.ZERO)
