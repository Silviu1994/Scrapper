class_name ShutterHall
extends Resource

## Rectangular hall with one centered shutter, uninterrupted side and rear
## skins and a pair of roof cassettes. Bay counts set the outside dimensions.
@export var bay_size := Vector3(BuildingModules.CELL, BuildingModules.HEIGHT, BuildingModules.CELL)
@export var shutter_width := 2.4
@export var shutter_paint := "b85925"
## Shutters and corner beams store their joint progress in placement order.
@export var upper_bolt_first := false
@export var post_width := 0.3
@export var overhang := 0.14
@export var roof_thickness := 0.4
@export var stack_heights := Vector2.ZERO
@export var clerestories := false
@export var glazing_width := 1.84
@export var fitting_height := 1.66
@export var machine_title := "Generator"
@export_enum("generator", "cooler", "compressor") var machine_model := "generator"
@export var machine_z := -0.75
@export var release_radius := 1.32
@export var panel_inset := 0.085
@export var yields: BuildingRecipes = preload("res://data/parts/building.tres")
@export var art: Script = preload("res://scripts/salvage/shack_art.gd")
## Route these solid assemblies through the hall's art alongside the inserts.
@export var custom_shell_kinds := PackedStringArray()

# The fitted assemblies were shipped before namespaced wall inserts.
const FITTING_KEYS := {"window": "window", "guard": "vent", "fan": "fan"}

func validation_error(size: Vector3, modules: BuildingModules, inserts: Dictionary) -> String:
	var panel := (size.x - post_width * 2 - shutter_width) * 0.5
	if not size.is_finite() or bay_size[bay_size.min_axis_index()] <= 0 or not art or not yields:
		return "Provide positive bay dimensions, art and hall yields"
	if post_width <= 0 or overhang < 0 or roof_thickness <= 0 or shutter_width < 1.2:
		return "Invalid shutter, roof or post dimensions"
	if panel < 1.2 or size.y < 2.0 or size.z - post_width * 2 < 1.2:
		return "Leave space for both front panels and the side fasteners"
	if clerestories and (stack_heights != Vector2.ZERO or size.z + 2 * overhang <= 1.7):
		return "Clerestories need clear roof sections deeper than 1.7 metres"
	if absf(machine_z) + 0.44 + post_width >= size.z * 0.5 or machine_title.strip_edges().is_empty():
		return "The machine must fit inside the hall"
	if release_radius <= 0 or panel_inset <= 0 or panel_inset >= modules.opening.y * 0.5:
		return "Invalid release radius or frame inset"
	var used := {}
	for key: String in inserts:
		var insert: String = inserts[key]
		if key not in ["front_l", "front_r"] or insert not in ["window", "vent"] or used.has(insert):
			return "Use at most one window and one vent on the front panels"
		used[insert] = true
		if not modules.fittings.has(insert) or modules.fittings[insert].is_empty():
			return "Missing fitting " + insert
		var opening_width := glazing_width if insert == "window" else modules.opening.x
		var margin := minf(fitting_height, size.y - fitting_height)
		if opening_width <= 0 or opening_width + 0.24 > panel or margin < modules.opening.y * 0.5 + 0.12:
			return "Fitting does not fit the front panel"
	return ""

func _part(template: Dictionary, key: String, title: String, center: Vector3, size: Vector3,
		angle := 0) -> Dictionary:
	var part := template.duplicate(true)
	part.key = key
	part.title = title
	part.center = center
	part.size = size
	part.rotation = Vector3(0, angle, 0)
	var composition: Vector2i = yields.composition[part.kind]
	part.scrap = composition.x
	part.electronics = composition.y
	part.board_count = yields.board_counts.get(part.kind, 0)
	return part

func build(recipe: ModularBuilding, size: Vector3, modules: BuildingModules, inserts: Dictionary) -> void:
	recipe.style = "shutter_hall"
	recipe.art = art
	recipe.custom_shell_kinds = custom_shell_kinds
	recipe.release_radius = release_radius
	recipe.panel_inset = panel_inset
	var x := (size.x - post_width) * 0.5
	var z := (size.z - post_width) * 0.5
	var y := size.y * 0.5
	var width := size.x - post_width * 2
	var flank := (width - shutter_width) * 0.5
	var span := size.x * 0.5 + overhang
	recipe.entry_center = Vector3(0, 0, z)
	recipe.entries.append(recipe.entry_center)
	var door := _part({"kind": "door", "connection": "bolt"}, "door", "Roller shutter",
		Vector3(0, y, z), Vector3(shutter_width, size.y, BuildingModules.SKIN))
	var rise := -0.52 if upper_bolt_first else 0.52
	var bolt := Vector2(shutter_width * 0.5 - 0.19, rise)
	door.shutter_paint = shutter_paint
	door.points = PackedVector2Array([-bolt, bolt])
	recipe.parts.append(door)
	var machine := _part({"kind": "machine", "connections": ["bolt", "seized"]}, "pump", machine_title,
		Vector3(0, 0.61, machine_z), Vector3(1.1, 1.22, 0.88))
	machine.points = PackedVector2Array([Vector2(-0.36, -0.29), Vector2(0.36, -0.29)])
	machine.machine_model = machine_model
	recipe.parts.append(machine)

	# Emit all inserts before their panels, retaining the original catalog order.
	var fronts: Array[Dictionary] = []
	for i in 2:
		var key := "front_l" if i == 0 else "front_r"
		var center := Vector3((i - 0.5) * (shutter_width + flank), y, z)
		var panel := _part(modules.wall, key, "Front panel " + ("A" if i == 0 else "B"),
			center, Vector3(flank, size.y, BuildingModules.SKIN))
		if inserts.has(key):
			var aperture := modules.opening
			if inserts[key] == "window":
				aperture.x = glazing_width
			modules.fit_wall(recipe, panel, inserts[key], aperture, fitting_height - y, FITTING_KEYS)
		fronts.append(panel)
	recipe.parts.append(_part(modules.wall, "rear", "Rear panel", Vector3(0, y, -z),
		Vector3(width, size.y, BuildingModules.SKIN), 180))
	for i in 2:
		var side := 2 * i - 1
		var suffix := "_l" if i == 0 else "_r"
		var tag := "A" if i == 0 else "B"
		recipe.parts.append(fronts[i])
		recipe.parts.append(_part(modules.wall, "side" + suffix, "Side panel " + tag, Vector3(side * x, y, 0),
			Vector3(size.z - post_width * 2, size.y, BuildingModules.SKIN), side * 90))
		var roof := _part(modules.roof, "roof" + suffix, "Roof " + tag,
			Vector3(side * span * 0.5, size.y + roof_thickness * 0.5, 0),
			Vector3(span, roof_thickness, size.z + 2 * overhang))
		var head := Vector2(span * 0.5 - 0.19, 0)
		roof.points = PackedVector2Array([-head, head])
		if clerestories:
			roof.clerestory = true
		elif stack_heights[i] > 0:
			roof.stack_height = stack_heights[i]
		recipe.parts.append(roof)
		for front: bool in [true, false]:
			var key := ("post" if front else "back") + suffix
			var title := ("Front" if front else "Rear") + " beam " + tag
			var post := _part(modules.post, key, title, Vector3(side * x, y, z if front else -z),
				Vector3(post_width, size.y, post_width), 0 if front else 180)
			post.connection = "seized"
			post.points = PackedVector2Array([Vector2(0, -rise), Vector2(0, rise)])
			post.requires = [roof.key, fronts[i].key if front else "rear", "side" + suffix]
			recipe.parts.append(post)
