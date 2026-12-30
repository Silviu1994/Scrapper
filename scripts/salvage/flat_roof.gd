extends RefCounted

## A low-slope metal roof laid over the steel deck. The flashing comes off
## first, then the cover from the ridge down, before the deck can be unbolted.
const PITCH := 0.018
const LIFT := 0.11
const BAY := BuildingModules.CELL
const DECK := BuildingModules.HEIGHT + BuildingModules.SKIN * 0.5
const EAVE := 0.34
const FLANGE := 0.50
const FASCIA := 0.21
const SKIN := 0.018
const SEAM := 0.024
const FLASH := 0.012
const RIDGE := 0.31
const LAP := 0.055
const STEP := 0.004
const BATTEN := 1.03 # Distance from each steel plate centre to the rails that receive the screws.
const FACE := 0.0
const Art := preload("res://scripts/salvage/gable_roof_art.gd")

static func _height(half: float, z: float) -> float:
	return DECK + LIFT + (half - absf(z)) * PITCH

static func _raise(half: float, z: float) -> float:
	return floorf(maxf(half - absf(z), 0.0) / BAY) * STEP

# Peak heights of the two rails fixed to a 1 m steel plate. Roof plates have local +Y towards the rear.
static func supports(bays: Vector2i, row: int) -> Vector2:
	var half := bays.y * BuildingModules.FRAME_CELL * 0.5
	var z := (row + 0.5) * BAY - half
	return Vector2(_height(half, z - BATTEN), _height(half, z + BATTEN)) + Vector2.ONE * (_raise(half, z) - DECK - SKIN)

# All the parts are normal salvage loads. Return the covering load for each 1 m steel plate.
static func attach(recipe: ModularBuilding, bays: Vector2i, finish: Dictionary) -> Dictionary:
	var span := Vector2(bays) * BuildingModules.FRAME_CELL
	var half := span * 0.5
	var columns := roundi(span.x / BAY)
	var rows := roundi(span.y / BAY)
	var roof_art := load("res://scripts/salvage/flat_roof.gd") as GDScript
	var held := {}
	var flashing := {}
	for col in columns:
		var left := col * BAY - half.x
		var right := left + BAY
		_ridge(recipe, roof_art, finish, col, left, right, half.y)
		var start := left - (EAVE if col == 0 else 0.0)
		var end := right + (EAVE if col == columns - 1 else 0.0)
		for side: int in [-1, 1]:
			var z := side * (half.y + EAVE)
			var edge := "rear" if side < 0 else "front"
			var row := 0 if side < 0 else rows - 1
			var a := Vector2(end if side < 0 else start, z)
			var b := Vector2(start if side < 0 else end, z)
			var key := _flashing(recipe, roof_art, finish, edge, col, a, b, half.y, [])
			flashing[Vector2i(col, row)] = [key]
	for row in rows:
		var rear := row * BAY - half.y - (EAVE if row == 0 else 0.0)
		var front := (row + 1) * BAY - half.y + (EAVE if row == rows - 1 else 0.0)
		for side: int in [-1, 1]:
			var x := side * (half.x + EAVE)
			var edge := "left" if side < 0 else "right"
			var col := 0 if side < 0 else columns - 1
			var cell := Vector2i(col, row)
			var a := Vector2(x, rear if side < 0 else front)
			var b := Vector2(x, front if side < 0 else rear)
			# End flashings lap the side laps where they meet at the corners.
			var covered: Array = flashing.get(cell, []).duplicate()
			var key := _flashing(recipe, roof_art, finish, edge, row, a, b, half.y, covered)
			flashing[cell] = covered + [key]
	var centre_row := rows >> 1
	for distance in centre_row:
		for row: int in [centre_row - distance - 1, centre_row + distance]:
			for col in columns:
				var needs: Array = flashing.get(Vector2i(col, row), []).duplicate()
				var upper := row + (1 if row < centre_row else -1)
				needs.append("flat_ridge_%d" % col if distance == 0 else _skin_key(col, upper))
				var at := (Vector2(col, row) + Vector2.ONE * 0.5) * BAY - half
				var key := _skin(recipe, roof_art, finish, col, row, at, half.y, needs)
				for plate in roundi(BAY):
					held["roof:%d:%d" % [col * roundi(BAY) + plate, row]] = [key]
	return held

static func _skin_key(col: int, row: int) -> String:
	return "flat_skin_%d_%d" % [col, row]

static func _load(recipe: ModularBuilding, art: GDScript, finish: Dictionary, key: String, kind: String,
		title: String, size: Vector3, pose: Transform3D, points: PackedVector2Array,
		area: float, seat: float, requires: Array) -> void:
	recipe.parts.append({"key": key, "title": title, "kind": kind, "material": "metal",
		"art": art, "connection": "screw", "size": size, "center": pose.origin,
		"rotation": pose.basis.get_euler() * (180.0 / PI), "points": points, "seat_depth": size.z * 0.5 - seat,
		"finish": finish, "scrap": 1, "scrap_yield": roundi(ScrapLine.SETTINGS.wall_scrap * area / Art.Roof.SHEET_AREA),
		"requires": requires, "hint": "Screws on top, reached from the roof"})

static func _skin(recipe: ModularBuilding, art: GDScript, finish: Dictionary, col: int, row: int,
		at: Vector2, half: float, requires: Array) -> String:
	var sign_value := signf(at.y)
	var rotation := Basis.from_euler(Vector3(atan(PITCH) - PI / 2.0, 0.0 if sign_value > 0 else PI, 0.0))
	var size := Vector3(BAY, BAY / cos(atan(PITCH)) + LAP, SKIN + SEAM)
	var across := BAY * 0.5 - 0.21
	var along := BATTEN / cos(atan(PITCH))
	var points := PackedVector2Array([Vector2(-across, -along + LAP * 0.5), Vector2(across, -along + LAP * 0.5),
		Vector2(-across, along + LAP * 0.5), Vector2(across, along + LAP * 0.5)])
	var key := _skin_key(col, row)
	var centre := Vector3(at.x, _height(half, at.y) + _raise(half, at.y), at.y) - rotation.y * LAP * 0.5
	_load(recipe, art, finish, key, "flat_skin", "Standing-seam roof panel %d-%d" % [col + 1, row + 1], size,
		Transform3D(rotation, centre), points, size.x * size.y, FACE, requires)
	return key

static func _ridge(recipe: ModularBuilding, art: GDScript, finish: Dictionary, col: int, left: float,
		right: float, half: float) -> void:
	var size := Vector3(right - left, RIDGE, FLASH + SEAM)
	var at := Vector3((left + right) * 0.5, _height(half, 0) + _raise(half, 0.1) + SEAM * 0.5, 0)
	var x := size.x * 0.5 - 0.22
	var y := 0.08
	_load(recipe, art, finish, "flat_ridge_%d" % col, "flat_ridge", "Flat roof ridge flashing %d" % (col + 1),
		size, Transform3D(Basis(Vector3.RIGHT, -PI / 2), at),
		PackedVector2Array([Vector2(-x, -y), Vector2(x, -y), Vector2(-x, y), Vector2(x, y)]),
		size.x * size.y, size.z * 0.5, [])

static func _flashing(recipe: ModularBuilding, art: GDScript, finish: Dictionary, edge: String, index: int,
		a: Vector2, b: Vector2, half: float, requires: Array) -> String:
	var tangent := b - a
	# Front/rear trim sits over the ends of the side flashing at the outer corners.
	var end := edge in ["front", "rear"]
	var overlap := 0.024 if end else 0.017
	var inward := Vector2(tangent.y, -tangent.x).normalized()
	var mid := (a + b) * 0.5 + inward * FLANGE * 0.5
	var at := Vector3(mid.x, _height(half, mid.y) + _raise(half, mid.y) + overlap, mid.y)
	var length := Vector3(tangent.x, _height(half, b.y) - _height(half, a.y), tangent.y)
	var x_axis := length.normalized()
	var slope := -signf(mid.y) * inward.y * PITCH
	var y_axis := Vector3(inward.x, slope, inward.y).normalized()
	var plane := Basis(x_axis, y_axis, x_axis.cross(y_axis)).orthonormalized()
	var size := Vector3(length.length(), FLANGE, FASCIA)
	var x := size.x * 0.5 - 0.18
	var y := FLANGE * 0.5 - 0.045
	var key := "flat_flashing_%s_%d" % [edge, index]
	_load(recipe, art, finish, key, "flat_flashing", "%s roof edge flashing %d" % [edge.capitalize(), index + 1],
		size, Transform3D(plane, at - plane.z * size.z * 0.5),
		PackedVector2Array([Vector2(-x, y), Vector2(x, y)]), size.x * (FLANGE + FASCIA), size.z * 0.5, requires)
	return key

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var finish: Dictionary = spec.get("finish", {})
	var cap: String = finish.get("cap", Art.RIDGE)
	if spec.kind == "flat_skin":
		Geo.box(root, Vector3(size.x, size.y, SKIN), Vector3(0, 0, FACE - SKIN * 0.5), finish.get("iron", Art.IRON))
		for lane in 6:
			var x := (lane - 2.5) * size.x / 6.0
			Geo.box(root, Vector3(0.026, size.y, SEAM), Vector3(x, 0, FACE + SEAM * 0.5), finish.get("rib", Art.RIB))
	else:
		var top := size.z * 0.5
		Geo.box(root, Vector3(size.x, size.y, FLASH), Vector3(0, 0, top - FLASH * 0.5), cap)
		if spec.kind == "flat_flashing":
			Geo.box(root, Vector3(size.x, FLASH, size.z), Vector3(0, (FLASH - size.y) * 0.5, 0), cap)
			Geo.box(root, Vector3(size.x, 0.034, FLASH), Vector3(0, (0.034 - size.y) * 0.5, FLASH * 0.5 - top), cap)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.kind == "flat_skin":
		return [AABB(Vector3(-size.x * 0.5, -size.y * 0.5, FACE - SKIN), Vector3(size.x, size.y, SKIN))]
	var sections: Array[AABB] = [
		AABB(Vector3(-size.x * 0.5, -size.y * 0.5, size.z * 0.5 - FLASH), Vector3(size.x, size.y, FLASH))]
	if spec.kind == "flat_flashing":
		sections.append(AABB(-size * 0.5, Vector3(size.x, FLASH, size.z)))
	return sections

static func bundle(shell: Node3D, spec: Dictionary) -> Vector3:
	for child in shell.get_children():
		child.free()
	if spec.kind == "flat_skin":
		return Art._stack(shell, spec.size, spec.get("finish", {}))
	build(shell, spec)
	shell.rotation.x = -PI / 2.0
	return Vector3(spec.size.x, spec.size.z, spec.size.y)
