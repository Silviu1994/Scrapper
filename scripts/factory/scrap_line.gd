class_name ScrapLine
extends RefCounted

signal shredded(id: String)
signal smelted(amount: int)

const SETTINGS: LineSettings = preload("res://data/line.tres")
const Slots := preload("res://scripts/factory/workshop_slots.gd")
const WASTE_STATIONS := {"Burner": ["wood", "fabric", "ceramic", "glass"]}
static var SCRAP_PER_INGOT: int:
	get: return SETTINGS.scrap_per_ingot

var state: GameState
var catalog := {}
# Sparse arrays of normalized bolt work are permanent, including after shredding.
# Each detached load has one owner until processed.
var bolts: Dictionary = {}
# Unfastened device parts stay at their mounts until picked up.
var ready: Array[String] = []
var dropped: Dictionary = {}
# Workshop positions refer to existing dropped parts by their stable IDs.
var racked_parts: Dictionary = {}
var held := ""
# Moving an assembly changes its origin, never the ownership or yield of its parts.
var held_device := ""
# The workshop's ladder is in the hands. It is a tool, so it is nobody's load.
var held_ladder := false
var device_positions: Dictionary = {}
# Quarter turns relative to the original recipe pose, even before the first drop.
var device_turns: Dictionary = {}
# Objects standing upside down.
var device_flips: Dictionary = {}
# Upgrade ID to the exact original part IDs installed at the Workbench.
var crafted: Dictionary = {}
var shredding := ""
var shred_fraction := 0.0
# Shredded scrap collects in the furnace, without limit, until the button melts
# enough for one ingot.
var scrap := 0
var melting := false
var melt_fraction := 0.0
# Ingots melted during this contract. Moving or spending one changes nothing here.
var melted := 0
# The contract that is running, or null. With none, nothing is counted or taken apart.
var contract: ContractTerms = preload("res://data/contracts.tres").opening
# Ingots are in the tray, in the hands or on the rack, all within the same spendable
# Metal balance. The tray and the hands each hold one at most.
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

func _multiplier(id: String) -> float:
	return GameState.UPGRADES[id].speed_multiplier if id in state.purchased else 1.0

func progress(id: String, index: int) -> float:
	if not bolts.has(id) or index < 0 or index >= bolts[id].size():
		return 0.0
	return bolts[id][index]

func detached(id: String) -> bool:
	return bolts.has(id) and (bolts[id].is_empty() or bolts[id].min() == 1.0)

static func portable(spec: Dictionary) -> bool:
	return spec.get("storage", false) or spec.has("material") or device_part(spec)

static func device_part(spec: Dictionary) -> bool:
	if spec.get("storage", false):
		return false
	return spec.has("hardware") or spec.get("map_symbol", "") in ["washer", "dryer", "dishwasher", "oven", "countertop_oven", "microwave",
		"refrigerator", "furniture", "television", "water_heater", "chest_freezer", "air_conditioner", "boiler", "vehicle"]

# Applied to metal loads only. Intake still protects intact valuables.
static func scrap_for(spec: Dictionary) -> int:
	if spec.get("material", "metal") != "metal":
		return 0
	if spec.has("scrap_yield"):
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
	return int(spec.metal) * SETTINGS.scrap_per_metal

func hands_full() -> bool:
	return held != "" or held_device != "" or held_iron > 0 or held_ladder

func take_iron(from_rack: bool) -> bool:
	if hands_full():
		return false
	var available := racked_iron if from_rack else ready_iron
	if available <= 0:
		return false
	held_iron = 1
	if from_rack:
		racked_iron -= 1
	state.inventory_changed.emit()
	return true

func put_iron(to_rack: bool) -> bool:
	if held_iron <= 0:
		return false
	if to_rack:
		if racked_iron >= SETTINGS.iron_capacity:
			return false
		racked_iron += 1
	elif return_blocker():
		return false
	held_iron = 0
	state.inventory_changed.emit()
	return true

# Why a carried ingot can't go back into the tray.
func return_blocker() -> String:
	if melting:
		return "Melting"
	return "The tray is taken" if ready_iron else ""

# Iron still to melt before the contract can end.
func iron_missing() -> int:
	return maxi(0, contract.minimum_iron - melted)

# Ingots that leave with the contract: on the rack, in the tray, in the hands and still melting.
func iron_to_sell() -> int:
	return state.refined.metal + int(melting)

# Why the furnace button is dark.
func furnace_blocker() -> String:
	if melting:
		return "Melting"
	if ready_iron:
		return "Take the ingot first"
	var missing := SCRAP_PER_INGOT - scrap
	if missing > 0:
		return "Add %d more scrap" % missing
	# A second ingot would leave the carried one nowhere to go.
	if held_iron and racked_iron >= SETTINGS.iron_capacity:
		return "Rack full   /   Put the ingot back"
	return ""

func press_furnace() -> bool:
	if furnace_blocker():
		return false
	scrap -= SCRAP_PER_INGOT
	melting = true
	state.inventory_changed.emit()
	return true

func can_lift_device(object_id: String) -> bool:
	if object_id.is_empty() or hands_full():
		return false
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if spec.get("object_id") == object_id and device_part(spec) and not spec.get("fixed", false) and not detached(id):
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

# A shelf, or an object with something resting on it.
func load_blocker(id: String) -> String:
	if catalog[id].get("storage", false):
		return "Empty this shelf first" if catalog[id].get("occupied", false) else ""
	return "Take the load off the top first" if loaded_part(catalog[id].get("object_id", "")) else ""

# Why a part has to stay on its object, even with every fastener out.
func mount_blocker(id: String) -> String:
	if not catalog.has(id) or dropped.has(id) or held == id:
		return ""
	var weight := load_blocker(id)
	if weight.is_empty() and catalog[id].get("underside", false) and catalog[id].object_basis.y.y > 0:
		return "Turn it over first"
	return weight

# The part of this object that carries a load, if any.
func loaded_part(object_id: String) -> String:
	for id: String in catalog:
		if catalog[id].get("object_id") == object_id and catalog[id].get("occupied", false):
			return id
	return ""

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
	if held_ladder:
		return "Set the ladder down first"
	if held_iron > 0:
		return "Store the ingot first"
	if held_device != "":
		return "Put down the device first"
	if held != "":
		return "Put down the carried part first"
	var mount := mount_blocker(id)
	if mount:
		return mount
	for required: String in catalog[id].requires:
		if required in ready:
			return "Take %s first" % catalog[required].title
		if not detached(required):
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

func pick_up(id: String) -> bool:
	if hands_full():
		return false
	if mount_blocker(id):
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
	for station: String in WASTE_STATIONS:
		if spec.get("material", "metal") in WASTE_STATIONS[station]:
			return station
	return ""

func dispose_waste(station: String) -> bool:
	if held.is_empty() or not WASTE_STATIONS.has(station) or waste_destination(held) != station:
		return false
	held = ""
	state.inventory_changed.emit()
	return true

func is_valuable(id: String) -> bool:
	return catalog.has(id) and Slots.accepts(catalog[id])

func deposit() -> bool:
	return accept_component(held)

func advance(delta: float) -> void:
	if delta <= 0 or not is_finite(delta):
		return
	if melting:
		melt_fraction += delta * melt_rate
		if melt_fraction >= 1.0 - 1e-9:
			melting = false
			melt_fraction = 0.0
			state.refined.metal += 1
			melted += 1
			state.inventory_changed.emit()
			smelted.emit(1)
	if shredding != "":
		shred_fraction += delta * shred_rate
		if shred_fraction >= 1.0 - 1e-9:
			var id := shredding
			shredding = ""
			shred_fraction = 0.0
			scrap += scrap_for(catalog[id])
			state.inventory_changed.emit()
			shredded.emit(id)
