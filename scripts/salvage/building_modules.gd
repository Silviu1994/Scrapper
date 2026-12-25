class_name BuildingModules
extends Resource

## Shared modules for editable frames and presets. Copy each template before assigning
## positions or dependencies so two placements never share mutable parts.
const CELL := 3.0
const WIDE_CELL := 5.0
const FRAME_CELL := 6
const ROOF_ROWS := 2
const HEIGHT := 3.0
const SHELF_SIZE := Vector3(1.0, 0.24, 0.44)
const SHELF_HEIGHTS := [0.65, 1.35, 2.05]
const SHEETS := 3
const POST := 0.24
const SKIN := 0.16
const RAIL_HEIGHT := 0.12
const CUT_INSET := 0.25

@export var art: Script
@export var post: Dictionary
@export var rail: Dictionary
@export var stairs: Dictionary
@export var deck: Dictionary
@export var roof: Dictionary
@export var wall: Dictionary
@export var sheet: Dictionary
@export var wide_sheet_points: PackedVector2Array
@export var frame_door: Dictionary
@export var frame_plate: Dictionary
@export var frame_shelf: Dictionary
@export var frame_steps: Dictionary
@export var frame_landing: Dictionary
@export var opening: Vector2
@export var opening_y: float
@export var fittings: Dictionary

# Frame slots run in world metres along the unrotated footprint, even on
# the rear and right sides where the panel's own X axis runs backwards.
func frame_wall(edge: String, slot: int, center: Vector3, door: bool, width := 1, right_hinge := false) -> Dictionary:
	var part := frame_door.duplicate(true) if door else sheet.duplicate(true)
	var angle: int = {"front": 0, "rear": 180, "left": -90, "right": 90}[edge]
	var normal := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(angle))
	part.key = "%s_%s_%d" % [part.kind, edge, slot]
	part.title = "%s %s %d" % [edge.capitalize(), "door" if door else "sheet", slot + 1]
	part.size = Vector3(width, HEIGHT, SKIN * 0.5)
	if door:
		part.right_hinge = right_hinge
		var hinge_x := (width * 0.5 - 0.23) * (1 if right_hinge else -1)
		part.points = PackedVector2Array([Vector2(hinge_x, 0.85), Vector2(hinge_x, -0.85)])
	part.rotation = Vector3(0, angle, 0)
	part.center = center + Vector3.UP * HEIGHT * 0.5 + normal * ((POST + part.size.z) * 0.5)
	part.edge = edge
	part.index = slot
	if not door:
		part.sheet = slot % SHEETS
	return part

# The deck starts 1 cm inside the innermost face of the steel columns.
# Reverse the normal so the sockets and loose pallet face into the building.
static func shelf_pose(wall_pose: Transform3D, row: int) -> Transform3D:
	var setback := POST + SKIN * 0.25 + 0.01 + SHELF_SIZE.z * 0.5
	var offset := Vector3(0, SHELF_HEIGHTS[row - 1] - HEIGHT * 0.5, -setback)
	return wall_pose * Transform3D(Basis(Vector3.UP, PI), offset)

func add_shelves(recipe: ModularBuilding, panel: Dictionary, placements: Dictionary) -> void:
	var wall_pose := Transform3D(Basis(Vector3.UP, deg_to_rad(panel.rotation.y)), panel.center)
	var rows: Array[int] = []
	var loads: Array[String] = []
	for row in range(1, SHELF_HEIGHTS.size() + 1):
		var slot := "%s:%d:%d" % [panel.edge, panel.index, row]
		if not placements.has(slot):
			continue
		var pose := shelf_pose(wall_pose, row)
		var part := frame_shelf.duplicate(true)
		part.key = "shelf_%s_%d_%d" % [panel.edge, panel.index, row]
		part.title = "%s shelf %d-%d" % [panel.edge.capitalize(), panel.index + 1, row]
		part.frame_slot = slot
		part.edge = panel.edge
		part.index = panel.index
		part.size = SHELF_SIZE
		part.center = pose.origin
		part.rotation = Vector3(0, panel.rotation.y + 180, 0)
		recipe.parts.append(part)
		rows.append(row)
		loads.append(part.key)
	if rows:
		panel.shelf_rows = rows
		panel.requires = loads

func roof_plate(x: int, row: int, center: Vector3) -> Dictionary:
	var part := frame_plate.duplicate(true)
	part.key = "roof_%d_%d" % [x, row]
	part.title = "Roof plate %d-%d" % [x + 1, row + 1]
	part.index = x
	part.quadrant = Vector2i(floori(float(x) / SHEETS), row)
	# Local +Z faces skyward. Each end occupies half of the 24 cm flange.
	# The bolts sit 6 cm in from each edge, centered on that bearing area.
	part.size = Vector3(1, float(FRAME_CELL) / ROOF_ROWS, SKIN * 0.5)
	part.rotation = Vector3(-90, 0, 0)
	part.center = center + Vector3.UP * (HEIGHT + part.size.z * 0.5)
	return part

func roof_strip(x: int, center: Vector3, depth: int, entrance: bool, floors: int, spacing: float) -> Dictionary:
	var part := roof.duplicate(true)
	part.key = "roof_%d" % x
	part.title = "Roof %d" % (x + 1)
	part.center = center + Vector3.UP * (HEIGHT * floors + SKIN)
	part.size = Vector3(spacing, SKIN * 2, depth * spacing + 2 * SKIN)
	var end := spacing / 2 - 0.28
	part.points = PackedVector2Array([Vector2(-end, 0), Vector2(end, 0)])
	if floors == 2:
		# Work from the upper landing, away from the open stairwell.
		part.upper = true
		part.rotation = Vector3(90, 0, 0)
		part.size = Vector3(part.size.x, part.size.z, part.size.y)
		end -= 0.1
		part.points = PackedVector2Array([Vector2(-end, -1.5 * spacing), Vector2(end, -1.5 * spacing)])
	part.entrance = entrance
	return part

func span(start: Vector2i, along_z: bool, level: int, center: Vector3, spacing: float) -> Dictionary:
	var part := rail.duplicate(true)
	var axis := "z" if along_z else "x"
	part.key = "rail_%s_%d_%d_%d" % [axis, start.x, level, start.y]
	part.ground = level == 0
	part.title = "%s beam %s%d-%d" % ["Ground" if part.ground else "Top", axis.to_upper(), start.x + 1, start.y + 1]
	# The yard's paving extends slightly above the physics floor. Expose
	# the upper flange just above it. Overhead cuts face down instead.
	var surface := 0.018 if part.ground else HEIGHT * level
	part.center = center + Vector3.UP * (surface - RAIL_HEIGHT * 0.5)
	part.size = Vector3(spacing - POST, POST, RAIL_HEIGHT)
	part.rotation = Vector3(-90 if part.ground else 90, -90 if along_z else 0, 0)
	var cut := Vector2.RIGHT * ((spacing - POST) * 0.5 - CUT_INSET)
	part.points = PackedVector2Array([-cut, cut])
	part.requires = []
	return part

func support(joint: Vector2i, label: String, center: Vector3, angle: int, loads: Array, floors: int, steel := false) -> Dictionary:
	var part := post.duplicate(true)
	part.key = "post_%d_%d" % [joint.x, joint.y]
	part.title = label
	part.center = center + Vector3.UP * HEIGHT * floors * 0.5
	part.size = Vector3(POST, HEIGHT * floors, POST)
	if steel:
		part.connection = rail.connection
		var cut := Vector2.UP * (HEIGHT * 0.5 - CUT_INSET)
		part.points = PackedVector2Array([cut, -cut])
	elif floors == 2:
		part.points = PackedVector2Array([Vector2(0, -2.05), Vector2(0, -0.95)])
	part.rotation = Vector3(0, angle, 0)
	part.requires = loads
	return part

func add_access(recipe: ModularBuilding, upper_loads: Array[String]) -> void:
	# Both landings and the side walkways travel as one bolted deck.
	recipe.stair_opening = Vector2(1.8, 2 * recipe.spacing)
	var flight := stairs.duplicate(true)
	flight.center = Vector3.UP * HEIGHT * 0.5
	flight.size = Vector3(recipe.stair_opening.x - 0.04, HEIGHT, recipe.stair_opening.y)
	flight.requires = upper_loads
	recipe.parts.append(flight)
	var floor_part := deck.duplicate(true)
	floor_part.center = Vector3.UP * (HEIGHT - 0.11)
	var landing := 1.5 * recipe.spacing
	floor_part.points = PackedVector2Array([Vector2(-1.12, landing), Vector2(1.12, landing)])
	floor_part.size = Vector3(recipe.footprint.x - POST, recipe.footprint.y - POST, 0.22)
	floor_part.rotation = Vector3(90, 0, 0)
	floor_part.requires = [flight.key]
	recipe.parts.append(floor_part)

func add_sheets(recipe: ModularBuilding, key: String, edge: String, index: int,
		center: Vector3, angle: int, insert: String) -> Array[String]:
	var keys: Array[String] = []
	var width := recipe.spacing / SHEETS
	var basis := Basis(Vector3.UP, deg_to_rad(angle))
	var size := Vector3(width, HEIGHT, SKIN * 0.5)
	for slot in SHEETS:
		var panel := sheet.duplicate(true)
		if recipe.spacing == WIDE_CELL:
			panel.points = wide_sheet_points.duplicate()
		panel.key = "%s_sheet_%d" % [key, slot]
		panel.title = "%s sheet %d-%d" % [edge.capitalize(), index + 1, slot + 1]
		panel.size = size
		panel.rotation = Vector3(0, angle, 0)
		panel.center = center + basis * Vector3((slot - 1) * width, HEIGHT / 2, (POST + size.z) / 2)
		panel.edge = edge
		panel.index = index
		panel.sheet = slot
		# Keep the original fitting IDs and gate only the pierced sheet.
		if insert and slot == 1:
			var keys_by_type := {}
			for fitting: Dictionary in fittings[insert]:
				keys_by_type[fitting.fitting] = key + "_" + fitting.fitting
			var fitting_scale := recipe.spacing / WIDE_CELL
			fit_wall(recipe, panel, insert, opening * fitting_scale, opening_y, keys_by_type, fitting_scale)
		recipe.parts.append(panel)
		keys.append(panel.key)
	return keys

func add_wall(recipe: ModularBuilding, key: String, edge: String, index: int,
		center: Vector3, angle: int, insert: String, upper := false, steel := false) -> void:
	var panel := wall.duplicate(true)
	panel.key = key
	panel.title = "%s panel %d" % [edge.capitalize(), index + 1]
	panel.center = center + Vector3.UP * HEIGHT * 0.5
	panel.size = Vector3(recipe.spacing - POST, HEIGHT, SKIN)
	panel.rotation = Vector3(0, angle, 0)
	panel.edge = edge
	panel.index = index
	if upper:
		panel.title = "Upper %s %d" % [edge, index + 1]
		panel.upper = true
		panel.center += Vector3.UP * HEIGHT
		panel.rotation = Vector3(0, angle + 180, 0)
	if edge == "partition":
		panel.title = "Bay partition"
		panel.partition = true
		if steel:
			panel.size.y -= RAIL_HEIGHT
			panel.center.y -= RAIL_HEIGHT * 0.5
	elif steel:
		# Place the skin on the outside flange, keeping the inside clear.
		panel.center += Vector3.BACK.rotated(Vector3.UP, deg_to_rad(angle)) * ((POST + SKIN) * 0.5)
	if insert:
		fit_wall(recipe, panel, insert, opening, opening_y)
	recipe.parts.append(panel)

# Preserve the frame lip when a hall has wider glazing. Both layers of a
# ventilation fitting keep the original aperture and removal sequence.
func fit_wall(recipe: ModularBuilding, panel: Dictionary, insert: String, aperture: Vector2,
		height: float, keys: Dictionary = {}, fitting_scale := 1.0) -> void:
	panel.opening = aperture
	panel.opening_y = height
	var normal := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(panel.rotation.y))
	var required: Array[String] = []
	for template: Dictionary in fittings[insert]:
		var part := template.duplicate(true)
		part.key = keys.get(part.fitting, panel.key + "_" + part.fitting)
		part.rotation = panel.rotation
		part.center = panel.center + Vector3.UP * height + normal * part.offset
		if fitting_scale != 1.0:
			# Scale the insert face and fan mounts together. Keep the full
			# screw inset and depth so the hardware sits inside each frame.
			part.art_size = part.size
			part.size *= Vector3(fitting_scale, fitting_scale, 1)
			if part.has("points"):
				var points: PackedVector2Array = part.points.duplicate()
				for i in points.size():
					points[i] *= fitting_scale
				part.points = points
		elif part.fitting == "window":
			part.size.x += aperture.x - opening.x
		part.requires = required.duplicate()
		required.append(part.key)
		recipe.parts.append(part)
	panel.requires = required
