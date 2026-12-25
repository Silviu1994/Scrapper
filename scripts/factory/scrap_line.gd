class_name ScrapLine
extends RefCounted

signal shredded(id: String)
signal smelted(amount: int)
signal wreck_released(id: String)


const SETTINGS: LineSettings = preload("res://data/line.tres")
const LAYOUT := preload("res://scripts/salvage/town_layout.gd")
const Slots := preload("res://scripts/factory/workshop_slots.gd")
const WRECK_SIZE := Vector3(0.59, 0.33, 0.72)
const WASTE_STATIONS := {"Wood burner": "wood", "Rubble bin": "ceramic"}
static var SCRAP_PER_INGOT: int:
	get: return SETTINGS.scrap_per_ingot

var state: GameState
var catalog: Dictionary
var custom_plot := false
var steel_frame := true
var wide_cells := true
var legacy_appliances: Array[String] = []
# Sparse arrays of normalized bolt work are permanent, including after shredding.
# Each detached load has one owner until processed.
var bolts: Dictionary = {}
# Older saves can have a welded assembly already salvaged as one load.
# Its newly separable parts must never return or pay out a second time.
var absorbed: Array[String] = []
# Unfastened device parts stay at their mounts until picked up.
var ready: Array[String] = []
var dropped: Dictionary = {}
# Workshop positions refer to existing dropped parts by their stable IDs.
var racked_parts: Dictionary = {}
var held := ""
# Moving an assembly changes its origin, never the ownership or yield of its parts.
var held_device := ""
var device_positions: Dictionary = {}
# Quarter turns relative to the original recipe pose, even before the first drop.
var device_turns: Dictionary = {}
# Upgrade ID to the exact original part IDs installed at the Workbench.
var crafted: Dictionary = {}
# Mixed loads keep their original ID. Only live casings need a paid board count.
var board_counts: Dictionary = {}
var shredding := ""
var _legacy_motor_id := ""
var shred_fraction := 0.0
# Output, carried shreds and the unfilled portion of the next ingot are
# measured in scrap. Only complete ingots enter the timed melting queue.
var output := 0
var shreds := 0
var scrap_remainder := 0
var legacy_shredded: Array[String] = []
# Actual scrap already paid before individual recipe yields were introduced.
var prior_scrap: Dictionary = {}
var pending := 0
var melt_fraction := 0.0
# Ingots occupy one of three locations within the same spendable Metal balance.
var racked_iron := 0
var held_iron := 0
var ready_iron: int:
	get: return state.refined.metal - racked_iron - held_iron

var bolt_rate: float:
	get: return _multiplier("wrench") / SETTINGS.seconds_per_bolt
var shred_rate: float:
	get: return _multiplier("shredder") / SETTINGS.seconds_per_component
var melt_rate: float:
	get: return _multiplier("smelter") / SETTINGS.seconds_per_ingot

func setup(owner: GameState) -> void:
	state = owner
	catalog = LAYOUT.catalog()

func _multiplier(id: String) -> float:
	return GameState.UPGRADES[id].speed_multiplier if id in state.purchased else 1.0

func progress(id: String, index: int) -> float:
	if not bolts.has(id) or index < 0 or index >= bolts[id].size():
		return 0.0
	return bolts[id][index]

func detached(id: String) -> bool:
	return (catalog.has(id) and catalog[id].kind == "wreck"
		or bolts.has(id) and (bolts[id].is_empty() or bolts[id].min() == 1.0))

static func portable(spec: Dictionary) -> bool:
	return spec.get("storage", false) or spec.has("material") or device_part(spec)

static func device_part(spec: Dictionary) -> bool:
	if spec.get("storage", false):
		return false
	return spec.has("hardware") or spec.get("map_symbol", "") in ["washer", "dryer", "dishwasher", "oven", "countertop_oven", "microwave", "computer", "fan",
		"refrigerator", "cabinet", "generator", "compressor", "motor", "pump"]

# Applied to metal loads only. Intake still protects intact valuables.
# The original metal field is also the historical value used by older saves.
static func scrap_for(spec: Dictionary, original_rates := false) -> int:
	if spec.get("material", "metal") != "metal":
		return 0
	if not original_rates and spec.has("scrap_yield"):
		return spec.scrap_yield
	if spec.kind == "wall":
		return SETTINGS.wall_scrap
	if device_part(spec):
		var key: String = spec.get("key", "")
		if spec.has("porthole") or key == "grille" or (spec.kind == "panel" and spec.has("opening")):
			return SETTINGS.cutout_scrap
		if spec.kind == "panel" or key == "console":
			return SETTINGS.panel_scrap
	# Other loads retain the size and weight grades of their recipes.
	return int(spec.metal) * SCRAP_PER_INGOT

func hands_full() -> bool:
	return held != "" or held_device != "" or held_iron > 0

func take_iron(from_rack: bool) -> bool:
	if hands_full():
		return false
	var available := racked_iron if from_rack else ready_iron
	if available <= 0:
		return false
	held_iron = mini(available, SETTINGS.iron_batch)
	if from_rack:
		racked_iron -= held_iron
	state.inventory_changed.emit()
	return true

func put_iron(to_rack: bool) -> bool:
	if held_iron <= 0:
		return false
	if to_rack:
		var amount := mini(held_iron, SETTINGS.iron_capacity - racked_iron)
		if amount <= 0:
			return false
		racked_iron += amount
		held_iron -= amount
	else:
		held_iron = 0
	state.inventory_changed.emit()
	return true

func can_lift_device(object_id: String) -> bool:
	if object_id.is_empty() or hands_full():
		return false
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if spec.get("object_id") == object_id and device_part(spec) and not detached(id):
			return true
	return false

func connection(id: String, index: int) -> String:
	if not catalog.has(id) or index < 0 or index >= catalog[id].get("bolts", 0):
		return ""
	return catalog[id].connections[index]

func _next_progress(id: String, index: int, delta: float, mode: String) -> float:
	var tool := Connections.select(connection(id, index), mode, state)
	var rate := bolt_rate if tool == "ratchet" else 1.0 / SETTINGS.seconds_per_bolt
	var next := progress(id, index) + delta * rate
	return 1.0 if next >= 1.0 - 1e-9 else next

func will_release(id: String, index: int, delta: float, mode: String) -> bool:
	if blocker(id, index, mode) or _next_progress(id, index, delta, mode) < 1:
		return false
	for other in catalog[id].bolts:
		if other != index and progress(id, other) < 1:
			return false
	return true

func blocker(id: String, index := -1, mode := "auto") -> String:
	if not catalog.has(id) or detached(id):
		return "Already removed"
	if held_iron > 0:
		return "Store the ingots first"
	if held_device != "":
		return "Put down the device first"
	if held != "":
		return "Put down the carried part first"
	if catalog[id].get("occupied", false):
		return "Empty this shelf first"
	for required: String in catalog[id].requires:
		if required in ready:
			return "Take %s first" % catalog[required].title
		if not detached(required):
			if catalog[required].kind == "cable":
				return "Undo both cable clamps above"
			return "Remove %s first" % catalog[required].title
	if index >= 0:
		return Connections.blocker(connection(id, index), mode, state)
	return ""

static func valid_drop(point: Vector3) -> bool:
	return (point.is_finite() and point.y >= -5.0 and point.y <= 50.0
		and SiteManager.TERRAIN.PLAY_AREA.has_point(Vector2(point.x, point.z)))

func turn(id: String, index: int, delta: float, drop_position: Vector3, mode := "auto") -> bool:
	if not is_finite(delta) or delta <= 0 or blocker(id, index, mode) != "" or not valid_drop(drop_position):
		return false
	if index < 0 or index >= catalog[id].bolts or progress(id, index) >= 1.0:
		return false
	if not bolts.has(id):
		var work := []
		work.resize(catalog[id].bolts)
		work.fill(0.0)
		bolts[id] = work
	bolts[id][index] = _next_progress(id, index, delta, mode)
	if detached(id):
		if portable(catalog[id]) or catalog[id].has("footprint"):
			ready.append(id)
		else:
			dropped[id] = [drop_position.x, drop_position.y, drop_position.z]
	return true

# The source manager owns the permanent removal. Only loads in transit
# need a live entry here. Rebuild their recipes from the source on load.
func wreck_spec(id: String, data: PartDefinition) -> Dictionary:
	var spec := {
		"title": data.title, "part_id": id.get_file(), "paint": data.paint,
		"kind": "wreck", "size": WRECK_SIZE,
		"board_count": data.board_count,
		"connection": data.connection,
		"metal": data.yield_items.get("scrap", 0), "electronics": data.yield_items.get("electronics", 0),
	}
	if Slots.accepts(spec):
		spec.source_size = WRECK_SIZE
		spec.size = Slots.standard_size(spec)
	return spec

func release_wreck(id: String, data: PartDefinition) -> bool:
	if id.is_empty() or catalog.has(id) or hands_full():
		return false
	if not Connections.can_work(data.connection, state.purchased):
		return false
	held = id
	catalog[id] = wreck_spec(id, data)
	wreck_released.emit(id)
	state.inventory_changed.emit()
	return true

func pick_up(id: String) -> bool:
	if hands_full():
		return false
	if id not in ready and not dropped.has(id):
		if not catalog.get(id, {}).get("freestanding", false) or blocker(id) != "":
			return false
		# No joints to turn. Record removal only when the player lifts the frame.
		bolts[id] = []
	ready.erase(id)
	dropped.erase(id)
	racked_parts.erase(id)
	held = id
	state.inventory_changed.emit()
	return true

func drop_at(point: Vector3) -> bool:
	if held == "" or not valid_drop(point):
		return false
	dropped[held] = [point.x, point.y, point.z]
	held = ""
	state.inventory_changed.emit()
	return true

# Transfer against the current source, never a caller-provided yield. These
# bounded operations let a transport use the same checks as a manual handoff.
func accept_component(id: String) -> bool:
	if id == "" or held != id or shredding != "" or is_valuable(id) or waste_destination(id) != "":
		return false
	shredding = id
	held = ""
	state.inventory_changed.emit()
	return true

func waste_destination(id: String) -> String:
	var spec: Dictionary = catalog.get(id, {})
	var station: Variant = WASTE_STATIONS.find_key(spec.get("material", "metal"))
	return "" if station == null else String(station)

func dispose_waste(station: String) -> bool:
	if not custom_plot or held.is_empty() or not WASTE_STATIONS.has(station) or waste_destination(held) != station:
		return false
	held = ""
	state.inventory_changed.emit()
	return true

func is_valuable(id: String) -> bool:
	if not catalog.has(id) or not Slots.accepts(catalog[id]):
		return false
	# Old saves may still contain the empty shell of a battery box.
	return boards_done(id) == 0 or boards_done(id) < board_count(id)

# Old saves include partially paid electronics jobs and stripped casings.
static func board_slots(spec: Dictionary) -> int:
	if spec.electronics <= 0:
		return 0
	return clampi(spec.get("board_count", 1), 1, spec.electronics)

static func paid_electronics(spec: Dictionary, count: int) -> int:
	var slots := board_slots(spec)
	if count >= slots:
		return spec.electronics
	return count * floori(float(spec.electronics) / slots)

func board_count(id: String) -> int:
	return board_slots(catalog[id]) if catalog.has(id) else 0

func boards_done(id: String) -> int:
	return int(board_counts.get(id, 0))

func take_output(limit: int) -> int:
	var amount := mini(output, limit)
	if held_iron > 0 or amount <= 0:
		return 0
	output -= amount
	shreds += amount
	state.inventory_changed.emit()
	return amount

func accept_shreds(amount: int) -> bool:
	if held_iron > 0 or amount <= 0 or amount > shreds:
		return false
	shreds -= amount
	var available := scrap_remainder + amount
	@warning_ignore("integer_division")
	pending += available / SCRAP_PER_INGOT
	scrap_remainder = available % SCRAP_PER_INGOT
	state.inventory_changed.emit()
	return true

func deposit() -> bool:
	return accept_component(held)

func collect() -> bool:
	return held_device == "" and take_output(output) > 0

func feed() -> bool:
	return held_device == "" and accept_shreds(shreds)

func advance(delta: float) -> void:
	if delta <= 0 or not is_finite(delta):
		return
	if shredding != "":
		shred_fraction += delta * shred_rate
		if shred_fraction >= 1.0 - 1e-9:
			var id := shredding
			shredding = ""
			_legacy_motor_id = ""
			shred_fraction = 0.0
			output += scrap_for(catalog[id])
			# The Workbench already paid for every board in this casing.
			board_counts.erase(id)
			state.inventory_changed.emit()
			shredded.emit(id)
			if catalog[id].kind == "wreck":
				catalog.erase(id)
	if pending > 0:
		var work := melt_fraction + delta * melt_rate
		var count := floori(minf(pending, work + 1e-9))
		pending -= count
		melt_fraction = maxf(0.0, work - count) if pending > 0 else 0.0
		if count > 0:
			state.refined.metal += count
			state.inventory_changed.emit()
			smelted.emit(count)

# An unmarked save predates modular appliances. The bolt history survives even
# after delivery, so it covers loose parts, bench jobs and paid-out loads alike.
static func appliance_history(record: Dictionary) -> Array:
	var modular := record.has("legacy_appliances")
	var covers: bool = modular and record.get("separate_covers", false)
	var heaters: bool = modular and record.get("shared_heaters", false)
	var history: Array = record.get("legacy_appliances", []).duplicate()
	# A carried or relocated machine may have no fastener history yet.
	var carried: Variant = record.get("held_device", "")
	var positions: Variant = record.get("device_positions", {})
	var turns: Variant = record.get("device_turns", {})
	for id: String in LAYOUT.RETIRED_DEVICES:
		if id not in history and ((carried is String and carried == id)
				or (positions is Dictionary and positions.has(id))
				or (turns is Dictionary and turns.has(id))):
			history.append(id)
	for key in record.bolts:
		if not key is String:
			continue
		var machine: String = key.get_slice("/", 0)
		if machine in history:
			continue
		if machine in LAYOUT.RETIRED_DEVICES:
			history.append(machine)
			continue
		# Each redesign applies only to machines untouched at that upgrade.
		var recipe := ""
		match machine:
			"microwave_01", "refrigerator_01":
				if not covers:
					recipe = "microwave_v2" if modular and machine == "microwave_01" else machine
			"washer_01", "dryer_01", "dishwasher_01":
				if not heaters:
					recipe = machine.trim_suffix("_01") + "_v2" if modular else machine
		if recipe in LAYOUT.LEGACY_APPLIANCES and recipe not in history:
			history.append(recipe)
	return history

func snapshot() -> Dictionary:
	var record := {
		"steel_frame": steel_frame,
		"wide_cells": wide_cells,
		"legacy_appliances": legacy_appliances,
		"separate_covers": true,
		"shared_heaters": true,
		"absorbed": absorbed,
		"bolts": bolts, "ready": ready, "dropped": dropped, "held": held, "board_counts": board_counts,
		"crafted": crafted, "held_device": held_device, "device_positions": device_positions, "device_turns": device_turns,
		"shredding": shredding, "shred_fraction": shred_fraction, "output": output,
		"shreds": shreds, "pending": pending, "melt_fraction": melt_fraction,
		"scrap_remainder": scrap_remainder, "legacy_shredded": legacy_shredded,
		"prior_scrap": prior_scrap,
		"racked_iron": racked_iron, "held_iron": held_iron, "racked_parts": racked_parts,
	}
	# Preserve a pre-Workbench motor batch across repeated saves until it finishes.
	if _legacy_motor_id == "" or shredding != _legacy_motor_id:
		record.bench_id = ""
		record.bench_work = []
	return record

func restore(data: Dictionary, loads: Dictionary) -> void:
	steel_frame = data.get("steel_frame", false)
	wide_cells = data.get("wide_cells", false)
	legacy_appliances.assign(appliance_history(data))
	catalog = LAYOUT.catalog(steel_frame, wide_cells, legacy_appliances)
	absorbed.assign(data.get("absorbed", []))
	for id: String in loads:
		catalog[id] = wreck_spec(id, loads[id])
	bolts = data.bolts
	ready.assign(data.get("ready", []))
	dropped = data.dropped
	racked_parts = Slots.restore(data.get("racked_parts", {}), catalog)
	racked_iron = int(data.get("racked_iron", 0))
	held_iron = int(data.get("held_iron", 0))
	held = data.held
	held_device = data.get("held_device", "")
	device_positions = data.get("device_positions", {})
	device_turns = {}
	for object_id: String in data.get("device_turns", {}):
		device_turns[object_id] = int(data.device_turns[object_id])
	crafted = data.get("crafted", {})
	# An unfinished teardown never paid for the current part. Return it
	# without disturbing an existing carried load or paying any new yield.
	var unfinished: String = data.get("bench_id", "")
	if unfinished:
		if not hands_full():
			held = unfinished
		else:
			dropped[unfinished] = [8.43, 1.24, -89.35]
	board_counts = data.get("board_counts", {})
	shredding = data.shredding
	_legacy_motor_id = ""
	if not data.has("bench_id") and shredding != "" and catalog[shredding].kind == "motor":
		_legacy_motor_id = shredding
	shred_fraction = data.shred_fraction
	# A pre-standard shred was worth one whole ingot. Preserve the value
	# of the tray and carried shreds without changing an active ingot timer.
	var scale := 1 if data.has("scrap_remainder") else SCRAP_PER_INGOT
	output = int(data.output) * scale
	shreds = int(data.shreds) * scale
	scrap_remainder = int(data.get("scrap_remainder", 0))
	legacy_shredded.assign(data.get("legacy_shredded", []))
	prior_scrap = data.get("prior_scrap", {})
	pending = int(data.pending)
	melt_fraction = data.melt_fraction
