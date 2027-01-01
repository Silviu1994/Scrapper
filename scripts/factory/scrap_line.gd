class_name ScrapLine
extends RefCounted

signal shredded(id: String)

const SETTINGS: LineSettings = preload("res://data/line.tres")
const Slots := preload("res://scripts/factory/workshop_slots.gd")
const WASTE_STATIONS := {"Compactor": ["wood", "fabric", "ceramic", "glass", "rubber"]}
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
# Parts on the cart, in the order they were loaded. They are neither dropped nor racked.
var carted: Array[String] = []
# Whole appliances standing on the cart, by their object id.
var carted_devices: Array[String] = []
var held := ""
# Moving an assembly changes its origin, never the ownership or yield of its parts.
var held_device := ""
# The name of the workshop's Gear in the hands, or nothing. A tool, so it is nobody's load.
var held_gear := ""
var device_positions: Dictionary = {}
# Quarter turns relative to the original recipe pose, even before the first drop.
var device_turns: Dictionary = {}
# Objects standing upside down.
var device_flips: Dictionary = {}
var shredding := ""
var shredding_shell_scrap := -1
var shred_fraction := 0.0
# One place in the smelter: what melts in it and whether its tray holds the ingot.
class Slot:
	var melting := false
	var fraction := 0.0
	var ingot := false

# The size of the workshop. Changing it empties the smelter, so it is chosen before a contract.
var workshop: WorkshopSize = SETTINGS.sizes[0]:
	set(value):
		workshop = value
		slots = _empty_slots()
var slots: Array[Slot] = _empty_slots()
# Shredded scrap collects in the tank, up to the workshop's storage, until a button
# takes enough for one ingot.
var scrap := 0
var melting_count: int:
	get: return slots.reduce(func(count: int, slot: Slot) -> int: return count + int(slot.melting), 0)
var melting: bool:
	get: return melting_count > 0
# Of the ingot closest to done.
var melt_fraction: float:
	get: return slots.reduce(func(most: float, slot: Slot) -> float: return maxf(most, slot.fraction), 0.0)
# Ingots melted during this contract. Moving or spending one changes nothing here.
var melted := 0
# The contract that is running, or null. With none, nothing is counted or taken apart.
var contract: ContractTerms = preload("res://data/contracts.tres").opening
# What the place held when the contract started, and what it asks for. See JobRule.tally.
var job := {}
# Ingots are in the trays, in the hands or on the rack, all within the same spendable
# Metal balance. A tray and the hands each hold one at most.
var racked_iron := 0
var held_iron := 0
var ready_iron: int:
	get: return slots.reduce(func(count: int, slot: Slot) -> int: return count + int(slot.ingot), 0)

var shred_rate: float:
	get: return 1.0 / SETTINGS.seconds_per_component
var melt_rate: float:
	get: return 1.0 / SETTINGS.seconds_per_ingot

func _empty_slots() -> Array[Slot]:
	var made: Array[Slot] = []
	for i in workshop.slots:
		made.append(Slot.new())
	return made

# The first tray with an ingot in it, or -1.
func full_tray() -> int:
	for i in slots.size():
		if slots[i].ingot:
			return i
	return -1

# The first slot with nothing melting in it and nothing in its tray, or -1.
func free_tray(besides := -1) -> int:
	for i in slots.size():
		if i != besides and not slots[i].melting and not slots[i].ingot:
			return i
	return -1

func setup(owner: GameState) -> void:
	state = owner

func progress(id: String, index: int) -> float:
	if not bolts.has(id) or index < 0 or index >= bolts[id].size():
		return 0.0
	return bolts[id][index]

func detached(id: String) -> bool:
	return bolts.has(id) and (bolts[id].is_empty() or bolts[id].min() == 1.0)

func installed(id: String) -> bool:
	return not detached(id) or id in ready

func insulation_exposed(spec: Dictionary) -> bool:
	if not installed(spec.behind):
		return true
	return spec.outer_sheets.any(func(sheet: String) -> bool: return not installed(sheet))

static func portable(spec: Dictionary) -> bool:
	return spec.get("storage", false) or spec.has("material") or device_part(spec)

static func appliance_part(spec: Dictionary) -> bool:
	return (not spec.has("footprint") and not spec.get("storage", false)
		and spec.get("map_symbol", "") not in ["", "building", "furniture", "vehicle"])

static func device_part(spec: Dictionary) -> bool:
	if spec.get("storage", false):
		return false
	if spec.has("footprint") and spec.get("kind") in ["door", "door_jamb"]:
		return false
	return spec.has("hardware") or appliance_part(spec) or spec.get("map_symbol", "") in ["furniture", "vehicle"]

# A metal piece pays by the area of its two largest sides, at the rate for what it is, to the nearest 5.
# Other materials give nothing, and what comes off whole is never shredded.
static func scrap_for(spec: Dictionary) -> int:
	if spec.get("material", "metal") != "metal" or Slots.accepts(spec):
		return 0
	var rate := SETTINGS.appliance_rate
	var least := SETTINGS.appliance_minimum
	if _roofing(spec):
		rate = SETTINGS.roof_rate
		least = SETTINGS.roof_minimum
	elif spec.has("footprint") and spec.kind in ["wall", "door"]:
		rate = SETTINGS.wall_rate
		least = SETTINGS.wall_minimum
	var size: Vector3 = spec.size
	var area := size.x * size.y * size.z / size[size.min_axis_index()]
	# The small addition keeps an exact half step, stored a hair under, rounding up.
	return maxi(least, floori(area * rate / 5.0 + 0.5001) * 5)

# A building's steel roof plates, pitched iron, ridge caps, flat roof and porch roof sheets.
static func _roofing(spec: Dictionary) -> bool:
	return spec.has("footprint") and (spec.kind in ["roof", "slope", "ridge", "flat_skin", "flat_ridge", "flat_flashing"]
			or spec.key.begins_with("porch_roof_"))

func hands_full() -> bool:
	return held != "" or held_device != "" or held_iron > 0 or held_gear != ""

# Ingots already owned: on the rack, and in the trays where it holds no more.
func set_iron(count: int) -> void:
	state.refined.metal = count
	racked_iron = mini(count, SETTINGS.iron_capacity)
	for i in slots.size():
		slots[i].ingot = count - racked_iron > i
	state.inventory_changed.emit()

# A loose part with every fastener out that already lies at this place on the parts rack.
func own_loose(id: String, place: Array) -> void:
	var work := []
	work.resize(catalog[id].bolts)
	work.fill(1.0)
	bolts[id] = work
	dropped[id] = [0.0, 0.0, 0.0]
	racked_parts[id] = place

# A part that leaves the game, sold off the rack.
func forget(id: String) -> void:
	catalog.erase(id)
	bolts.erase(id)
	dropped.erase(id)
	racked_parts.erase(id)
	state.inventory_changed.emit()

# With no tray named, the first that has one.
func take_iron(from_rack: bool, tray := -1) -> bool:
	if hands_full():
		return false
	if from_rack:
		if racked_iron <= 0:
			return false
		racked_iron -= 1
	else:
		var from := tray if tray >= 0 else full_tray()
		if from < 0 or not slots[from].ingot:
			return false
		slots[from].ingot = false
	held_iron = 1
	state.inventory_changed.emit()
	return true

# With no tray named, into the first that is free.
func put_iron(to_rack: bool, tray := -1) -> bool:
	if held_iron <= 0:
		return false
	if to_rack:
		if racked_iron >= SETTINGS.iron_capacity:
			return false
		racked_iron += 1
	else:
		if return_blocker(tray):
			return false
		slots[tray if tray >= 0 else free_tray()].ingot = true
	held_iron = 0
	state.inventory_changed.emit()
	return true

# Why a carried ingot can't go back into this tray, or into any.
func return_blocker(tray := -1) -> String:
	if tray < 0:
		if free_tray() >= 0:
			return ""
		return "Melting" if melting else "The tray is taken"
	if slots[tray].melting:
		return "Melting"
	return "The tray is taken" if slots[tray].ingot else ""

# Takes what the contract asks for as it starts there, from KeptStock.asked_job. The numbers then stay.
func start_job(asked: Dictionary) -> void:
	job = asked

# Components not yet on the rack and iron not yet melted. See JobRule.missing.
func still_missing() -> Dictionary:
	return JobRule.missing(job, catalog, racked_parts, melted)

func job_met() -> bool:
	var lacking := still_missing()
	return not lacking.components and not lacking.iron

# Ingots that leave with the contract: on the rack, in the trays, in the hands and still melting.
func iron_to_sell() -> int:
	return state.refined.metal + melting_count

# Why this slot's button is dark.
func furnace_blocker(slot := 0) -> String:
	if slots[slot].melting:
		return "Melting"
	if slots[slot].ingot:
		return "Take the ingot first"
	var missing := SCRAP_PER_INGOT - scrap
	if missing > 0:
		return "Add %d more scrap" % missing
	# The carried ingot must keep somewhere to go.
	if held_iron and racked_iron >= SETTINGS.iron_capacity and free_tray(slot) < 0:
		return "Rack full   /   Put the ingot back"
	return ""

func press_furnace(slot := 0) -> bool:
	if furnace_blocker(slot):
		return false
	scrap -= SCRAP_PER_INGOT
	slots[slot].melting = true
	state.inventory_changed.emit()
	return true

# Why the tank has no room for this load. The one still being shredded counts too.
func storage_blocker(id: String) -> String:
	return storage_blocker_for(scrap_for(catalog[id]))

func storage_blocker_for(load_scrap: int) -> String:
	var coming := _pending_scrap() if shredding else 0
	if load_scrap == 0 or scrap + coming + load_scrap <= workshop.storage:
		return ""
	return "Scrap tank %d / %d%s   /   This load brings %d" % [scrap, workshop.storage,
		", %d coming" % coming if coming else "", load_scrap]

func _pending_scrap() -> int:
	return shredding_shell_scrap if shredding_shell_scrap >= 0 else scrap_for(catalog[shredding])

func shredding_title() -> String:
	var spec: Dictionary = catalog[shredding]
	return spec.object_title + " shell" if shredding_shell_scrap >= 0 else spec.title

# Unfastened parts still at their mounts count. Parts that were taken away never do.
func held_shell() -> Dictionary:
	var members: Array[String] = []
	var load := {"members": members, "scrap": 0, "blocker": "Bring a stripped appliance shell"}
	if held_device.is_empty():
		return load
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if spec.get("object_id") != held_device or (detached(id) and id not in ready):
			continue
		if not appliance_part(spec) or spec.get("fixed", false):
			return load
		if spec.get("occupied", false):
			load.blocker = load_blocker(id)
			return load
		if not recyclable(id):
			load.blocker = "%s %s first" % ["Take" if id in ready else "Remove", spec.title]
			return load
		members.append(id)
		load.scrap += scrap_for(spec)
	if not members.is_empty():
		load.blocker = ""
	return load

func deposit_shell() -> bool:
	var load := held_shell()
	if load.blocker or shredding or storage_blocker_for(load.scrap):
		return false
	for id: String in load.members:
		var work := []
		work.resize(catalog[id].bolts)
		work.fill(1.0)
		bolts[id] = work
		ready.erase(id)
	shredding = load.members[0]
	shredding_shell_scrap = load.scrap
	device_positions.erase(held_device)
	device_turns.erase(held_device)
	device_flips.erase(held_device)
	held_device = ""
	state.inventory_changed.emit()
	return true

func can_lift_device(object_id: String) -> bool:
	if object_id.is_empty() or hands_full() or object_id in carted_devices:
		return false
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if (spec.get("object_id") == object_id and not spec.has("footprint")
				and device_part(spec) and not spec.get("fixed", false) and not detached(id)):
			return true
	return false

func connection(id: String, index: int) -> String:
	if not catalog.has(id) or index < 0 or index >= catalog[id].get("bolts", 0):
		return ""
	return catalog[id].connections[index]

func _next_progress(id: String, index: int, delta: float, mode: String) -> float:
	var tool := Connections.select(connection(id, index), mode, state)
	var next := progress(id, index) + delta / Connections.seconds(tool, state.purchased)
	return 1.0 if next >= 1.0 - 1e-9 else next

# A shelf, or an object with something resting on it.
func load_blocker(id: String) -> String:
	if catalog[id].get("storage", false):
		return "Empty this shelf first" if catalog[id].get("occupied", false) else ""
	return "Take the load off the top first" if loaded_part(catalog[id].get("object_id", "")) else ""

# Why a part has to stay on its object, even with every fastener out.
func mount_blocker(id: String) -> String:
	if not catalog.has(id) or dropped.has(id) or held == id or id in carted:
		return ""
	if catalog[id].get("object_id", "") in carted_devices and not racked_parts.has(id):
		return "Take it off the cart first"
	var spec: Dictionary = catalog[id]
	var siding: String = spec.get("under", "")
	if id in ready and spec.has("inner_cover") and siding and installed(siding):
		return "%s %s first" % ["Take" if siding in ready else "Remove", catalog[siding].title]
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
	if catalog[id].get("stays", false):
		return "The frame stays"
	if held_gear:
		return "Set the %s down first" % held_gear
	if held_iron > 0:
		return "Store the ingot first"
	if held_device != "":
		return "Put down the device first"
	if held != "":
		return "Put down the carried part first"
	var mount := mount_blocker(id)
	if mount:
		return mount
	var spec: Dictionary = catalog[id]
	if spec.has("outer_sheets") and not insulation_exposed(spec):
		return "%s %s first" % ["Take" if spec.behind in ready else "Remove", catalog[spec.behind].title]
	for required: String in spec.requires:
		# Siding holds the loose sheet in place, but the nuts can be undone from inside.
		if spec.has("inner_cover") and required == spec.get("under", ""):
			continue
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
	var work: Array = bolts.get(id, [])
	var previous_size := work.size()
	if previous_size < catalog[id].bolts:
		work.resize(catalog[id].bolts)
		for i in range(previous_size, work.size()):
			work[i] = 0.0
	work[index] = _next_progress(id, index, delta, mode)
	bolts[id] = work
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
	if id not in ready and not dropped.has(id) and id not in carted:
		if not catalog.get(id, {}).get("freestanding", false) or blocker(id) != "":
			return false
		# No joints to turn. Record removal only when the player lifts the frame.
		bolts[id] = []
	ready.erase(id)
	dropped.erase(id)
	racked_parts.erase(id)
	carted.erase(id)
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

# The carried part goes on the cart, which keeps it until it is taken off again.
func load_cart() -> bool:
	if held == "":
		return false
	carted.append(held)
	held = ""
	state.inventory_changed.emit()
	return true

# The carried appliance goes on the cart whole, and comes back into the hands whole.
func load_cart_device() -> bool:
	if held_device == "":
		return false
	carted_devices.append(held_device)
	held_device = ""
	state.inventory_changed.emit()
	return true

func take_cart_device(object_id: String) -> bool:
	if hands_full() or object_id not in carted_devices:
		return false
	carted_devices.erase(object_id)
	held_device = object_id
	state.inventory_changed.emit()
	return true

# Transfer against the current source, never a caller-provided yield. These
# bounded operations let a transport use the same checks as a manual handoff.
func accept_component(id: String) -> bool:
	if id == "" or held != id or not _shreds(id):
		return false
	shredding = id
	held = ""
	state.inventory_changed.emit()
	return true

func _shreds(id: String) -> bool:
	return shredding == "" and recyclable(id) and not storage_blocker(id)

func recyclable(id: String) -> bool:
	return catalog.has(id) and not is_valuable(id) and catalog[id].get("material", "metal") == "metal"

# A thrown part lies dropped until its art arrives. In the rollers or the Compactor it is taken from there.
func feed_dropped(id: String) -> bool:
	if not dropped.has(id) or not _shreds(id):
		return false
	dropped.erase(id)
	shredding = id
	state.inventory_changed.emit()
	return true

func compact_dropped(id: String) -> bool:
	if not dropped.has(id) or waste_destination(id) != "Compactor":
		return false
	dropped.erase(id)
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
	for slot in slots:
		if not slot.melting:
			continue
		slot.fraction += delta * melt_rate
		if slot.fraction >= 1.0 - 1e-9:
			slot.melting = false
			slot.fraction = 0.0
			slot.ingot = true
			state.refined.metal += 1
			melted += 1
			state.inventory_changed.emit()
	if shredding != "":
		shred_fraction += delta * shred_rate
		if shred_fraction >= 1.0 - 1e-9:
			var id := shredding
			scrap += _pending_scrap()
			shredding = ""
			shredding_shell_scrap = -1
			shred_fraction = 0.0
			state.inventory_changed.emit()
			shredded.emit(id)
