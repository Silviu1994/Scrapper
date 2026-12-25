class_name SiteManager
extends Node3D

const BLOCK := preload("res://scripts/sites/first_block.gd")
const TERRAIN := preload("res://scripts/sites/desert.gd")
var block: SalvageManager
var block_manifest := {}
var state: GameState
var vehicles := {}

var custom_plot := false

func prepare(game_state: GameState, blank := false) -> void:
	custom_plot = blank
	state = game_state
	state.line.custom_plot = blank
	var ground := TERRAIN.new()
	add_child(ground)
	var home_pose := ground.track_crawler(get_node("../Crawler"))
	block = SalvageManager.new()
	block.name = "Yard"
	block.position = BLOCK.ORIGIN
	block.state = state
	block.load_prefix = "block/"
	add_child(block)
	if custom_plot:
		BLOCK.build_plot(block, home_pose)
		return
	BLOCK.build(block, home_pose)
	# Vehicle supports remain welded block parts. Their removable fittings
	# use the same per-joint progress as the other modular objects.
	for i in ScrapLine.LAYOUT.VEHICLE_TITLES.size():
		var number := "%02d" % (i + 1)
		var id := "vehicle_" + number
		var mounts: Array[SalvagePart] = []
		for key: String in ["Battery", "CarCab", "CarBed", "CarHood", "CarFrame"]:
			var part := block.parts[key + number]
			part.vehicle_id = id
			mounts.append(part)
		vehicles[id] = {"title": ScrapLine.LAYOUT.VEHICLE_TITLES[i], "mounts": mounts}
	for key: String in state.line.catalog:
		var spec: Dictionary = state.line.catalog[key]
		if spec.has("support"):
			var parent := block.parts[spec.support]
			assert(parent.vehicle_id == spec.object_id)
			parent.components.append(key)
	block_manifest = block.manifest()

func update_budget() -> void:
	# Compute after migration. Loads already in transit are included in
	# the block's budget, and a legacy whole cab cannot pay for doors again.
	state.tier_one_budget = block.starting_budget()
	for spec: Dictionary in state.line.catalog.values():
		if not custom_plot and ScrapLine.LAYOUT.retired_building_part(spec):
			continue
		if spec.kind != "wreck":
			state.tier_one_budget += Vector2i(spec.metal, spec.electronics)

func vehicle_progress(id: String) -> Vector2i:
	var counts := Vector2i.ZERO
	for part: SalvagePart in vehicles[id].mounts:
		counts.y += 1
		counts.x += int(part.removed)
		for key in part.components:
			if state.line.catalog.has(key):
				counts.y += 1
				counts.x += int(state.line.detached(key))
	return counts

func is_block_closed() -> bool:
	return custom_plot or not block.parts.Gate.removed

func departure_locked() -> bool:
	return not state.block_exited
