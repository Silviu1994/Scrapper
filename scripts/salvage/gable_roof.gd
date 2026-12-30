extends RefCounted

# The pitched roof people built over Sol's flat steel one: iron sheets on timber. It follows from
# the lining and a whole steel roof, so nothing extra is saved. The ridge runs along the longer side.
#
# Order: from the top down. The ridge cap, then the top sheets, then the ones under them down to the
# lower sheets, then the trusses and gable ends that carried them, then the steel plates those stood on.
# Everything is placed from the middle of the house: `u` runs along the ridge and `v` towards the eaves.
const Art := preload("res://scripts/salvage/gable_roof_art.gd")
const BAY := BuildingModules.CELL # Between trusses, which stand on the seams of the steel plates.
const SLOPE := 0.42 # Rise per metre.
const EAVE := 0.7 # Past the frame line, half a metre past the wall.
const RAKE := 0.7
# Top of the boards at the eave. The outer doors reach 3 m and swing out under it.
const EAVE_TOP := 3.21
const DECK := 0.025 # From the roof line down to the timber under the sheets.
# Along the slope. A little over 3 m at most, so little of a sheet hangs past the Recycler's rollers.
const LOWER := 2.9
const UPPER := 1.0 # The least that is left for the sheets above the lower ones.
const LAP := 0.08 # How far a sheet lies over the one below it.
const STEP := 0.022 # How much higher it lies for that.
const SHEET_AREA := 3.0 # Of one steel wall sheet. Iron pays at the same rate.
const FOOT := BuildingModules.HEIGHT + BuildingModules.SKIN * 0.5 # Top of the steel plates.
const TRUSS := 0.09
const GABLE := 0.16
const WALL := 0.2 # Outer face of the walls, from the frame line.
const SCREW_INSET := 0.15 # Across from the middle of a truss, clear of the ribs.
const SCREW_UP := 0.18 # Up the slope from the lower edge, clear of the lap.
const SHEET_THICK := 0.015
const FACE_DROP := 0.01 # Flat steel below each course's roof line.
const RIB_TOP := 0.03 # Of the ribs, above the roof line of their course.
# The ridge cap, one folded length to a bay: a flat crown and a wing down each slope.
const CROWN := 0.09
const WING := 0.24
const FOLD := 0.012 # How thick the folded steel is drawn.

static func wanted(fittings: Dictionary, bays: Vector2i) -> bool:
	if not fittings.has(BuildingBlueprint.LINING):
		return false
	for x in bays.x * BuildingModules.FRAME_CELL:
		for row in bays.y * BuildingModules.ROOF_ROWS:
			if not fittings.has("roof:%d:%d" % [x, row]):
				return false
	return true

static func ridge_top(half: float) -> float:
	return EAVE_TOP + (half + EAVE) * SLOPE

# Adds the roof and returns, by slot, what holds each steel plate.
static func attach(recipe: ModularBuilding, bays: Vector2i, finish := {}) -> Dictionary:
	var span := Vector2(bays) * BuildingModules.FRAME_CELL
	var turned := span.y > span.x
	var length := span.y if turned else span.x
	var half := (span.x if turned else span.y) * 0.5
	var yaw := 90.0 if turned else 0.0
	var count := roundi(length / BAY)
	var sheets := {}
	var rows := courses(half)
	var first := recipe.parts.size()
	for bay in count:
		_cap(recipe, bay, count, half, yaw, rows)
	for side: int in [1, -1]:
		for bay in count:
			var laid: Array[Dictionary] = []
			# Top first, as each sheet is added after the one it waits for.
			for row in range(rows.size() - 2, -1, -1):
				laid.push_front(_sheet(recipe, side, bay, count, half, yaw, rows, row))
			sheets[Vector2i(side, bay)] = laid
	for index in range(first, recipe.parts.size()):
		recipe.parts[index].finish = finish
	var stands: Array[String] = []
	for joint in count + 1:
		var carried := []
		for bay: int in [joint - 1, joint]:
			for side: int in [1, -1]:
				for sheet: Dictionary in sheets.get(Vector2i(side, bay), []):
					carried.append(sheet.key)
		stands.append(_stand(recipe, joint, count, half, yaw, carried))
	# A plate waits for the sheets of its bay, then for whatever stands on it.
	var held := {}
	var back := Basis(Vector3.UP, deg_to_rad(-yaw))
	var plate := Vector2(1, float(BuildingModules.FRAME_CELL) / BuildingModules.ROOF_ROWS)
	for x in roundi(span.x):
		for row in bays.y * BuildingModules.ROOF_ROWS:
			var center := back * Vector3(x + 0.5 - span.x * 0.5, 0, (row + 0.5) * plate.y - span.y * 0.5)
			var reach := (plate.y if turned else plate.x) * 0.5
			var along := center.x + length * 0.5
			var over: Array[String] = []
			for sheet: Dictionary in sheets[Vector2i(1 if center.z > 0 else -1, floori(along / BAY))]:
				over.append(sheet.key)
			for joint in count + 1:
				if absf(joint * BAY - along) < reach + 0.01:
					over.append(stands[joint])
			held["roof:%d:%d" % [x, row]] = over
	return held

static func _put(yaw: float, at: Vector3) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * at

# Where the rows of sheets meet, in metres up the slope from the eave.
static func courses(half: float) -> Array[float]:
	var length := (half + EAVE) / cos(atan(SLOPE))
	var lower := minf(LOWER, length - UPPER)
	var above := ceili((length - lower) / LOWER)
	var rows: Array[float] = [0.0]
	for i in above + 1:
		rows.append(lower + (length - lower) * i / above)
	return rows

# Lies over the top of both slopes, on the ribs, and is screwed down through its crown. Local +Z is up
# and local X runs along the ridge.
static func _cap(recipe: ModularBuilding, bay: int, count: int, half: float, yaw: float, rows: Array[float]) -> void:
	var angle := atan(SLOPE)
	var from := (bay - count * 0.5) * BAY - (RAKE if bay == 0 else 0.0)
	var to := (bay + 1 - count * 0.5) * BAY + (RAKE if bay == count - 1 else 0.0)
	var ribs := (rows.size() - 2) * STEP + RIB_TOP
	var top := ridge_top(half) + ribs / cos(angle) - CROWN * 0.5 * SLOPE + FOLD
	var size := Vector3(to - from, CROWN + 2.0 * WING * cos(angle), FOLD + WING * sin(angle))
	var middle := (from + to) * 0.5
	# Its screws stand in line with those of the sheets under it.
	var screws := PackedVector2Array([Vector2((bay - count * 0.5) * BAY + SCREW_INSET - middle, 0),
			Vector2((bay + 1 - count * 0.5) * BAY - SCREW_INSET - middle, 0)])
	recipe.parts.append({"key": "gable_ridge_%d" % bay, "title": "Ridge cap %d" % (bay + 1), "kind": "ridge",
			"material": "metal", "connection": "screw", "art": Art, "size": size,
			"center": _put(yaw, Vector3(middle, top - size.z * 0.5, 0)), "rotation": Vector3(-90, yaw, 0),
			"points": screws, "scrap": 1,
			"scrap_yield": roundi(ScrapLine.SETTINGS.wall_scrap * size.x * size.y / SHEET_AREA),
			"hint": "Two screws along its top, from the roof"})

# One bay's width of iron. Local +Z is the exposed face and local +Y runs uphill.
static func _sheet(recipe: ModularBuilding, side: int, bay: int, count: int, half: float, yaw: float,
		rows: Array[float], row: int) -> Dictionary:
	var side_name := ("Front" if side > 0 else "Rear") if yaw == 0.0 else ("Right" if side > 0 else "Left")
	var angle := atan(SLOPE)
	var from := (bay - count * 0.5) * BAY - (RAKE if bay == 0 else 0.0)
	var to := (bay + 1 - count * 0.5) * BAY + (RAKE if bay == count - 1 else 0.0)
	var foot: float = rows[row] - (LAP if row else 0.0)
	var length := rows[row + 1] - foot
	var raise := row * STEP
	var low := raise + (-0.035 if row else -0.1)
	var high := raise + (0.05 if row else 0.03)
	var size := Vector3(to - from, length, high - low)
	var normal := Vector3(0, cos(angle), sin(angle) * side)
	var v := half + EAVE - (foot + length * 0.5) * cos(angle)
	var middle := Vector3((from + to) * 0.5, ridge_top(half) - v * SLOPE, side * v) + normal * (low + high) * 0.5
	# Local X runs backwards on the rear.
	var screws := [((bay - count * 0.5) * BAY + SCREW_INSET - middle.x) * side,
			((bay + 1 - count * 0.5) * BAY - SCREW_INSET - middle.x) * side]
	screws.sort()
	var rank := "lower" if row == 0 else "upper" if row == rows.size() - 2 else "middle"
	var key := "gable_sheet_%s_%d_%d" % [side_name.to_lower(), bay, row]
	# Ribs keep one pitch over the whole roof, so the one on a seam covers where two sheets meet.
	var ribs := PackedFloat32Array()
	for k in range(ceili(from / Art.RIB_PITCH - 0.001), ceili(to / Art.RIB_PITCH - 0.001)):
		var u := k * Art.RIB_PITCH
		if bay == 0 and u < from + 0.03:
			continue
		ribs.append((u - middle.x) * side)
	var part := {"key": key, "title": "%s roof sheet %d %s" % [side_name, bay + 1, rank], "kind": "slope",
			"material": "metal", "connection": "screw", "art": Art, "size": size, "center": _put(yaw, middle),
			"rotation": Vector3(rad_to_deg(angle) - 90, yaw + (0 if side > 0 else 180), 0),
			"points": PackedVector2Array([Vector2(screws[0], SCREW_UP - length * 0.5),
				Vector2(screws[1], SCREW_UP - length * 0.5)]),
			"scrap": 1, "scrap_yield": roundi(ScrapLine.SETTINGS.wall_scrap * size.x * length / SHEET_AREA),
			"ribs": ribs, "seat": raise - (low + high) * 0.5, "seat_depth": high - raise + FACE_DROP,
			"hint": "Two screws on top near its lower edge, from %s" % ("the ladder or the roof" if row == 0 else "the roof")}
	# A sheet waits for the one above it, and the top one for the ridge cap.
	part.requires = ["gable_ridge_%d" % bay if row == rows.size() - 2
			else "gable_sheet_%s_%d_%d" % [side_name.to_lower(), bay, row + 1]]
	recipe.parts.append(part)
	return {"key": key}

# A truss on every seam and a closed gable at both ends. Local X runs across the house.
static func _stand(recipe: ModularBuilding, joint: int, count: int, half: float, yaw: float, carried: Array) -> String:
	var angle := atan(SLOPE)
	var top := ridge_top(half) - DECK / cos(angle)
	var u := (joint - count * 0.5) * BAY
	var part := {"material": "wood", "connection": "screw", "art": Art, "requires": carried, "half": half}
	if joint in [0, count]:
		var out := 1 if joint else -1
		var end_name := ("Right" if out > 0 else "Left") if yaw == 0.0 else ("Rear" if out > 0 else "Front")
		part.merge({"key": "gable_end_" + end_name.to_lower(), "title": end_name + " gable", "kind": "gable_end",
				"hint": "Two screws along its foot, from outside"})
		part.size = Vector3((half + WALL) * 2, top - BuildingModules.HEIGHT, GABLE)
		part.center = _put(yaw, Vector3(u + out * (WALL + 0.04 - GABLE * 0.5), BuildingModules.HEIGHT + part.size.y * 0.5, 0))
		part.rotation = Vector3(0, yaw + 90 * out, 0)
		# Through the foot board into the edge of the steel roof.
		var y: float = 0.075 - part.size.y * 0.5
		part.points = PackedVector2Array([Vector2(-1.5, y), Vector2(1.5, y)])
	else:
		part.merge({"key": "gable_truss_%d" % joint, "title": "Roof truss %d" % joint, "kind": "truss",
				"hint": "Two screws at its ends, from the roof"})
		part.size = Vector3(half * 2, top - FOOT, TRUSS)
		part.center = _put(yaw, Vector3(u, FOOT + part.size.y * 0.5, 0))
		part.rotation = Vector3(0, yaw + 90, 0)
		var x := half - 0.45
		var y: float = Art.CHORD * 0.5 - part.size.y * 0.5
		part.points = PackedVector2Array([Vector2(-x, y), Vector2(x, y)])
	recipe.parts.append(part)
	return part.key
