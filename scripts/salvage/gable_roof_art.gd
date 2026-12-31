extends RefCounted

# How the gable roof looks and where it is solid. See gable_roof.gd for its shape.
const Roof := preload("res://scripts/salvage/gable_roof.gd")
const IRON := "9a5243" # Faded oxide red.
const RIB := "a9604e"
const RIDGE := "78402f"
const TRIM := "e7daba"
const SIDING := "d3bd96"
const SIDING_LINE := "9c8361"
const TIMBER := "a87b50"
const TIMBER_DARK := "8a6340"
const INK := "263c47"
const GLASS := "183740"
const OXIDE := "ae482c"
const CHORD := 0.12
const RIB_DEEP := 0.04
const TRUSS_WIDE := 0.09 # Of a porch's rafters and battens.
const RIB_PITCH := 0.25
const SHEET := 1.0 # Width of one sheet in a carried stack.
const STEPS := 7 # Boxes that follow a slope, for collision.

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.kind:
		"slope":
			_sheets(root, spec)
		"ridge":
			_ridge(root, spec.size, spec.get("finish", {}).get("cap", RIDGE))
		"truss":
			_truss(root, spec.half, _floor(spec), 0.0)
			_blocks(root, spec, 0.0)
			_eave(root, spec, -Roof.BAY * 0.5, Roof.BAY * 0.5)
			for point: Vector2 in spec.points:
				# A steel angle joins the truss to the plate under it.
				Geo.box(root, Vector3(0.2, 0.13, 0.006), Vector3(point.x, _floor(spec) + 0.065, spec.size.z * 0.5), Geo.STEEL)
				Geo.box(root, Vector3(0.2, 0.012, 0.1), Vector3(point.x, _floor(spec) + 0.006, spec.size.z * 0.5 + 0.05), Geo.STEEL)
		"gable_end":
			_gable(root, spec)
			# From half way to the first truss out to the end of the overhang.
			var wall := -(Roof.WALL + 0.04 - Roof.GABLE * 0.5)
			_blocks(root, spec, wall)
			_eave(root, spec, wall - Roof.BAY * 0.5, wall + Roof.RAKE)
			_verge(root, spec, wall + Roof.RAKE)

# Height of the steel plates in the part's own space.
static func _floor(spec: Dictionary) -> float:
	return -spec.size.y * 0.5 + (Roof.FOOT - BuildingModules.HEIGHT if spec.kind == "gable_end" else 0.0)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	var sections: Array[AABB] = []
	if spec.kind == "slope":
		var face: float = spec.seat - Roof.FACE_DROP
		var lip: float = face + size.z * 0.5
		sections.append(_block(Vector3(size.x, size.y, 0.03), Vector3(0, 0, face)))
		sections.append(_block(Vector3(size.x, 0.03, lip), Vector3(0, -size.y * 0.5 + 0.015, face - lip * 0.5)))
		return sections
	if spec.kind == "ridge":
		var peak := size.z * 0.5
		sections.append(_block(Vector3(size.x, Roof.CROWN, Roof.FOLD), Vector3(0, 0, peak - Roof.FOLD * 0.5)))
		var run := (size.y - Roof.CROWN) * 0.5 / 3.0
		for i in 3:
			for side: int in [-1, 1]:
				sections.append(_block(Vector3(size.x, run, run * Roof.SLOPE + Roof.FOLD), Vector3(0,
						side * (Roof.CROWN * 0.5 + (i + 0.5) * run), peak - (i + 0.5) * run * Roof.SLOPE - Roof.FOLD * 0.5)))
		return sections
	var half: float = spec.half
	var low := _floor(spec)
	var top := size.y * 0.5
	if spec.kind == "truss":
		sections.append(_block(Vector3(size.x, CHORD, size.z), Vector3(0, low + CHORD * 0.5, 0)))
		sections.append(_block(Vector3(CHORD, size.y - 0.1, size.z), Vector3(0, -0.05, 0)))
	else:
		half += Roof.WALL
		var foot := size.y - half * Roof.SLOPE
		sections.append(_block(Vector3(size.x, foot, size.z), Vector3(0, (foot - size.y) * 0.5, 0)))
	var step := half / STEPS
	for i in STEPS:
		# Under the outer corner of each step, so nothing solid sticks through the boards.
		var under := top - (i + 1) * step * Roof.SLOPE
		var bottom := under - 0.16 if spec.kind == "truss" else -size.y * 0.5
		for side: int in [-1, 1]:
			sections.append(_block(Vector3(step, under - bottom, size.z), Vector3(side * (i + 0.5) * step, (under + bottom) * 0.5, 0)))
	return sections

static func _block(size: Vector3, center: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

# The library's ribbed iron: a flat sheet with its face at local z `face` and ribs running uphill.
static func iron(root: Node3D, width: float, length: float, face: float, ribs: PackedFloat32Array,
		finish := {}) -> void:
	Geo.box(root, Vector3(width, length, Roof.SHEET_THICK), Vector3(0, 0, face - Roof.SHEET_THICK * 0.5),
		finish.get("iron", IRON))
	for x: float in ribs:
		Geo.box(root, Vector3(0.055, length - 0.03, RIB_DEEP), Vector3(x, 0.015, face + RIB_DEEP * 0.5),
			finish.get("rib", RIB))

# The library's timber frame under a porch's iron: rafters at `xs` running uphill, battens across at `ys`.
static func frame(root: Node3D, size: Vector3, xs: Array, ys: Array) -> void:
	for x: float in xs:
		Geo.box(root, Vector3(TRUSS_WIDE, size.y, size.z), Vector3(x, 0, 0), TIMBER)
	for y: float in ys:
		Geo.box(root, Vector3(size.x, TRUSS_WIDE, size.z - 0.004), Vector3(0, y, 0), TIMBER_DARK)

# Ribs run from the ridge down to the eave. The lower edge folds down below the screw seats.
static func _sheets(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face: float = spec.seat - Roof.FACE_DROP
	var lip := face + size.z * 0.5
	var finish: Dictionary = spec.get("finish", {})
	iron(root, size.x, size.y, face, spec.ribs, finish)
	Geo.box(root, Vector3(size.x, 0.025, lip), Vector3(0, -size.y * 0.5 + 0.0125, face - lip * 0.5), finish.get("iron", IRON))

# One folded piece: the crown and a wing lying down each slope, meeting it without a gap.
static func _ridge(root: Node3D, size: Vector3, paint := RIDGE) -> void:
	var angle := atan(Roof.SLOPE)
	var peak := size.z * 0.5
	Geo.box(root, Vector3(size.x, Roof.CROWN, Roof.FOLD), Vector3(0, 0, peak - Roof.FOLD * 0.5), paint)
	for side: int in [-1, 1]:
		var along := Vector3(0, side * cos(angle), -sin(angle))
		var normal := Vector3(0, side * sin(angle), cos(angle))
		var middle := Vector3(0, side * Roof.CROWN * 0.5, peak - Roof.FOLD) + along * Roof.WING * 0.5 + normal * Roof.FOLD * 0.5
		Geo.box(root, Vector3(size.x, Roof.WING, Roof.FOLD), middle, paint, false, Vector3(-side * rad_to_deg(angle), 0, 0))

# Each block widens the rafter under the two screw seats where neighboring sheets meet.
static func _blocks(root: Node3D, spec: Dictionary, z: float) -> void:
	const DEPTH := 0.09
	var angle := atan(Roof.SLOPE)
	var courses := Roof.courses(spec.half)
	var run: float = (spec.half + Roof.EAVE) / cos(angle)
	var ridge := Vector3(0, _floor(spec) + Roof.ridge_top(spec.half) - Roof.FOOT, z)
	for side: int in [-1, 1]:
		var along := Vector3(side * cos(angle), -sin(angle), 0)
		var normal := Vector3(side * sin(angle), cos(angle), 0)
		for row in courses.size() - 1:
			var up := courses[row] - (Roof.LAP if row else 0.0) + Roof.SCREW_UP
			var top := ridge + along * (run - up) + normal * (row * Roof.STEP - Roof.FACE_DROP - Roof.SHEET_THICK)
			Geo.box(root, Vector3(0.18, DEPTH, 0.42), top - normal * DEPTH * 0.5, TIMBER_DARK,
					false, Vector3(0, 0, -side * rad_to_deg(angle)))

# The eave boards that close the roof from below: a fascia behind the sheets' lower edge and level
# boards back to the wall. Each truss and gable carries its share, `from` and `to` along the ridge.
static func _eave(root: Node3D, spec: Dictionary, from: float, to: float) -> void:
	var low := _floor(spec) - Roof.FOOT
	var out: float = spec.half + Roof.EAVE
	var z := (from + to) * 0.5
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.03, 0.15, to - from), Vector3(side * (out - 0.085), low + 3.085, z), TRIM)
		var depth := out - 0.1 - Roof.WALL
		Geo.box(root, Vector3(depth, 0.02, to - from), Vector3(side * (Roof.WALL + depth * 0.5), low + 3.04, z), TRIM)

# The bargeboard at the end of the overhang and the boards under the sheets behind it.
static func _verge(root: Node3D, spec: Dictionary, at: float) -> void:
	var angle := atan(Roof.SLOPE)
	var out: float = spec.half + Roof.EAVE
	var run := out / cos(angle)
	var peak := _floor(spec) + Roof.ridge_top(spec.half) - Roof.FOOT
	var inner: float = spec.size.z * 0.5 - 0.04
	for side: int in [-1, 1]:
		var along := Vector3(side * cos(angle), -sin(angle), 0)
		var normal := Vector3(side * sin(angle), cos(angle), 0)
		var turn := Vector3(0, 0, -side * rad_to_deg(angle))
		var middle := Vector3(0, peak, 0) + along * run * 0.5
		Geo.box(root, Vector3(run, 0.23, 0.04), middle - normal * 0.045 + Vector3(0, 0, at + 0.02), TRIM, false, turn)
		Geo.box(root, Vector3(run - 0.04, 0.02, at - inner), middle - normal * 0.05 + Vector3(0, 0, (inner + at) * 0.5), TRIM, false, turn)

# Rafters, a bottom chord and struts.
static func _truss(root: Node3D, half: float, low: float, z: float) -> void:
	var angle := atan(Roof.SLOPE)
	var thick := Roof.TRUSS
	var peak := low + Roof.ridge_top(half) - Roof.DECK / cos(angle) - Roof.FOOT
	Geo.box(root, Vector3(half * 2, CHORD, thick), Vector3(0, low + CHORD * 0.5, z), TIMBER)
	var post := peak - 0.14 - low - CHORD
	Geo.box(root, Vector3(CHORD, post, thick * 0.8), Vector3(0, low + CHORD + post * 0.5, z), TIMBER)
	# The tail ends behind the eave board, which is square to the slope.
	var run := (half + Roof.EAVE - 0.12) / cos(angle)
	for side: int in [-1, 1]:
		var along := Vector3(side * cos(angle), -sin(angle), 0)
		var normal := Vector3(side * sin(angle), cos(angle), 0)
		var turn := Vector3(0, 0, -side * rad_to_deg(angle))
		var start := Vector3(0, peak, z) - normal * CHORD * 0.5
		Geo.box(root, Vector3(run, CHORD, thick), start + along * run * 0.5, TIMBER, false, turn)
		# The heel, then a strut from the middle of the chord to the middle of the rafter.
		var heel := peak - half * Roof.SLOPE - low - 0.04
		Geo.box(root, Vector3(0.14, heel, thick * 0.9), Vector3(side * (half - 0.07), low + heel * 0.5, z), TIMBER)
		var from := Vector2(side * 0.1, low + CHORD)
		var to := Vector2(side * half * 0.5, peak - half * 0.5 * Roof.SLOPE - 0.1)
		var strut := to - from
		Geo.box(root, Vector3(strut.length(), 0.09, thick * 0.7), Vector3((from.x + to.x) * 0.5, (from.y + to.y) * 0.5, z),
				TIMBER_DARK, false, Vector3(0, 0, rad_to_deg(strut.angle())))

# A closed triangle of lapped boards over a foot board, with a small attic window.
static func _gable(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var half := size.x * 0.5
	var foot := size.y - half * Roof.SLOPE
	var low := -size.y * 0.5
	var skin := size.z - 0.04
	var back := -0.02
	var face := back + skin * 0.5
	_truss(root, spec.half, _floor(spec), 0.04 - Roof.WALL - Roof.TRUSS * 0.5)
	var sheet := PrismMesh.new()
	sheet.size = Vector3(size.x, size.y - foot, skin)
	Geo.mesh_node(root, sheet, Vector3(0, foot * 0.5, back), SIDING, Vector3.ZERO, false)
	Geo.box(root, Vector3(size.x, foot, skin), Vector3(0, low + foot * 0.5, back), SIDING)
	Geo.box(root, Vector3(size.x, 0.15, 0.04), Vector3(0, low + 0.075, size.z * 0.5 - 0.02), TRIM)
	var y := low + 0.15 + 0.17
	while y < size.y * 0.5 - 0.12:
		var reach := minf(half, (size.y * 0.5 - y) / Roof.SLOPE) - 0.03
		Geo.box(root, Vector3(reach * 2, 0.022, 0.024), Vector3(0, y, face), SIDING_LINE)
		y += 0.17
	_cheeks(root, spec, back, skin)
	_window(root, Vector3(0, low + foot + (size.y - foot) * 0.36, face), clampf((size.y - foot) * 0.32, 0.4, 0.8))

# Closes the gap between the gable and the eave boards, up to the sheets.
static func _cheeks(root: Node3D, spec: Dictionary, z: float, skin: float) -> void:
	var width := Roof.EAVE - 0.1 - Roof.WALL
	var base := _floor(spec) - Roof.FOOT + 3.045
	var line := _floor(spec) + Roof.ridge_top(spec.half) - Roof.DECK - Roof.FOOT
	var inner: float = spec.half + Roof.WALL
	var low := line - (inner + width) * Roof.SLOPE
	for side: int in [-1, 1]:
		var x := side * (inner + width * 0.5)
		Geo.box(root, Vector3(width, low - base, skin), Vector3(x, (base + low) * 0.5, z), SIDING)
		var wedge := PrismMesh.new()
		wedge.size = Vector3(width, width * Roof.SLOPE, skin)
		wedge.left_to_right = 0.0 if side > 0 else 1.0
		Geo.mesh_node(root, wedge, Vector3(x, low + wedge.size.y * 0.5, z), SIDING, Vector3.ZERO, false)

static func _window(root: Node3D, at: Vector3, width: float) -> void:
	Geo.box(root, Vector3(width, width, 0.04), at, GLASS)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.09, width + 0.18, 0.08), at + Vector3(side * (width + 0.09) * 0.5, 0, 0), TRIM)
		Geo.box(root, Vector3(width, 0.09, 0.08), at + Vector3(0, side * (width + 0.09) * 0.5, 0), TRIM)
	Geo.box(root, Vector3(0.035, width, 0.05), at, TRIM)
	Geo.box(root, Vector3(width, 0.035, 0.05), at, TRIM)
	Geo.box(root, Vector3(width + 0.26, 0.06, 0.15), at + Vector3(0, -(width + 0.2) * 0.5, 0.03), OXIDE)

# Off the house a piece is too big to carry, so it goes as a strapped stack: the sheets of a bay laid
# on each other, or the boards of a truss or gable.
static func bundle(shell: Node3D, spec: Dictionary) -> Vector3:
	for child in shell.get_children():
		child.free()
	if spec.kind == "slope":
		return _stack(shell, spec)
	if spec.kind == "ridge":
		# A folded length is carried as it is.
		_ridge(shell, spec.size, spec.get("finish", {}).get("cap", RIDGE))
		if spec.get("weathered", true) and spec.has("house_surface"):
			Geo.soil_house_surface(shell, spec)
		return spec.size
	var tints: Array = [TIMBER, TIMBER_DARK]
	if spec.kind == "gable_end":
		tints = [SIDING, TIMBER, SIDING, TRIM]
	var size := Vector3(2.2, 0.3, 0.5)
	for layer in 5:
		for row in 3:
			Geo.box(shell, Vector3(size.x - 0.03 * ((layer + row * 2) % 3), 0.052, size.z / 3 - 0.008),
					Vector3(0, (layer - 2) * 0.058, (row - 1) * size.z / 3), tints[(layer + row) % tints.size()])
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(0.05, size.y, size.z + 0.012), Vector3(side * 0.7, 0, 0), INK)
	return size

# Long side along X, as the Recycler takes it.
static func _stack(shell: Node3D, spec: Dictionary) -> Vector3:
	var size: Vector3 = spec.size
	var finish: Dictionary = spec.get("finish", {})
	var sheets := ceili(size.x / SHEET - 0.01)
	var long := size.y
	for i in sheets:
		var at := Vector3((i % 2) * 0.03 - 0.015, (i - (sheets - 1) * 0.5) * 0.045, 0)
		var sheet := Geo.box(shell, Vector3(long, 0.012, SHEET), at + Vector3.DOWN * 0.01, finish.get("iron", IRON))
		# Each layer is a strip of the installed bay, turned flat with its long side along X.
		var width := minf(SHEET, size.x - i * SHEET)
		var from := i * SHEET - size.x * 0.5
		var laid := Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT * width),
				Vector3(from + width * 0.5, 0, 0))
		Geo.house_dirt_on_mesh(sheet, spec, laid)
		for rib in 4:
			Geo.box(shell, Vector3(long - 0.04, 0.026, 0.055), at + Vector3(0, 0.006, (rib - 1.5) * RIB_PITCH), finish.get("rib", RIB))
	var height := sheets * 0.045 + 0.02
	for side: int in [-1, 1]:
		Geo.box(shell, Vector3(0.05, height, SHEET + 0.012), Vector3(side * long * 0.32, 0, 0), INK)
	return Vector3(long + 0.03, height, SHEET + 0.012)
