class_name SaveManager
extends Node

signal save_failed
signal before_snapshot
const VERSION := 7
const BLOCK_PATH := "user://first_block_demo.json"
const PREVIOUS_BLOCK_PATH := "Planetary Salvager/first_block.json"
const FIELDS := ["version", "block", "block_exited", "line", "backpack", "raw", "refined",
	"refinery_fraction", "purchased", "sound_enabled"]
const AUTOSAVE_SECONDS := 15.0
const MAX_BYTES := 1024 * 1024
const Slots := preload("res://scripts/factory/workshop_slots.gd")
# Version 7 saves made before crafting paid these prices. Leave that debit
# unchanged when later upgrades on the same save use intact components.
const OLD_COSTS := {"powered": Vector2i(45, 10), "radio": Vector2i(1, 1)}
const SHACK_WALLS := ["shack_rear", "shack_side_l", "shack_side_r", "shack_front_l", "shack_front_r"]
const HALL_WALLS := ["rear", "side_l", "side_r", "front_l", "front_r"]
const SHACK_FITTINGS := {
	"shack_front_l": ["shack_window"],
	"shack_front_r": ["shack_vent", "shack_fan"],
}
const GARAGE_FITTINGS := {
	"garage_01_wall_right_0": ["garage_01_wall_right_0_guard", "garage_01_wall_right_0_fan"],
	"garage_01_wall_right_1": ["garage_01_wall_right_1_window"],
}
const REAR_POST := "garage_01_post_1_0"
const PARTITION := "garage_01_partition_x_1_0"
const CENTER_POST := "garage_01_post_1_1"

var sites: SiteManager
var state: GameState
var path := ""
var elapsed := 0.0
var status := ""
var _last_written := ""
var _valid_primary := false
# Old cab and engine welds can be part-cut before their new parts come off.
# Only the original remaining durability is exempt from the new prerequisites.
var _legacy_welds := {}
# Preserve the original shack bolt pairs and garage screw arrays. A finished
# wall carried its fittings away. Partial walls must shed them to resume.
var _legacy_walls := {}
var _legacy_garage := {}
# An old open bay must stay open even after the conflicting pallet moves.
var _legacy_partition := false

func setup(filename: String, manager: SiteManager) -> void:
	sites = manager
	state = sites.state
	path = filename
	set_process(not path.is_empty())

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= AUTOSAVE_SECONDS:
		elapsed = 0.0
		save()

func _snapshot() -> Dictionary:
	before_snapshot.emit()
	var block := sites.block.snapshot()
	var line := state.line.snapshot()
	line.mill_layout = true
	line.repair_layout = true
	line.storage_layout = true
	line.workshop_layout = true
	line.legacy_partition = _legacy_partition
	line.legacy_walls = {}
	for id: String in _legacy_walls:
		if line.bolts.get(id) == _wall_screws(_legacy_walls[id]):
			line.legacy_walls[id] = _legacy_walls[id]
	line.legacy_garage = {}
	for id: String in _legacy_garage:
		if line.bolts.get(id) == _legacy_garage[id]:
			line.legacy_garage[id] = _legacy_garage[id]
	for key: String in _legacy_welds:
		if block.partial.get(key) == _legacy_welds[key]:
			if not block.has("legacy_welds"):
				block.legacy_welds = {}
			block.legacy_welds[key] = _legacy_welds[key]
	return {
		"version": VERSION, "block": block, "block_exited": state.block_exited,
		"line": line,
		"backpack": state.backpack, "raw": state.raw, "refined": state.refined,
		"refinery_fraction": state.refinery_fraction, "purchased": state.purchased,
		"sound_enabled": state.sound_enabled,
	}

func load_progress() -> bool:
	if path.is_empty():
		return false
	# Only the interactive demo slot may import a previous player save.
	if path == BLOCK_PATH and not (FileAccess.file_exists(path)
			or FileAccess.file_exists(path + ".tmp") or FileAccess.file_exists(path + ".bak")):
		var previous := OS.get_user_data_dir().get_base_dir().path_join(PREVIOUS_BLOCK_PATH)
		return _load_slot(previous, true)
	return _load_slot(path)

func _load_slot(source: String, importing := false) -> bool:
	var found := false
	for candidate: String in [source, source + ".tmp", source + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		found = true
		var text := _read(candidate)
		var json := JSON.new()
		if json.parse(text) != OK or not json.data is Dictionary:
			continue
		var data: Dictionary = json.data
		if importing:
			# Only import progress whose loads and earnings reconcile inside the demo.
			# The original slot, including its backup, is always read-only.
			if not _number(data.get("version")) or data.version != 6:
				continue
			for key in data.keys():
				if key not in FIELDS:
					data.erase(key)
			data.version = VERSION
		elif _number(data.get("version")) and data.version > VERSION and candidate == path:
			status = "Newer save   /   Saving disabled"
			path = ""
			return false
		if (not _migrate_vehicles(data) or not _migrate_shack(data.line)
				or not _migrate_hall(data.line, "shed_", "storage_layout")
				or not _migrate_hall(data.line, "workshop_", "workshop_layout")
				or not _migrate_garage(data.line)):
			continue
		if not data.line.has("steel_frame"):
			data.line.steel_frame = _can_add_frame(data.line)
		if not _migrate_partition(data.line):
			continue
		if not data.line.has("wide_cells"):
			data.line.wide_cells = _can_resize(data.line)
		_migrate_washer_base(data.line)
		var loads := {}
		var legacy_paid: Array[String] = []
		var prior_scrap := {}
		if not validate(data, loads, legacy_paid, prior_scrap):
			continue
		_migrate_mixed_batch(data, loads)
		_legacy_welds = data.block.get("legacy_welds", {})
		sites.block.restore(data.block)
		state.block_exited = data.block_exited
		var line_record: Dictionary = data.line
		if not line_record.has("prior_scrap"):
			line_record = line_record.duplicate()
			line_record.prior_scrap = prior_scrap
		if not line_record.has("scrap_remainder"):
			# Preserve the old yield only for loads whose metal was already paid.
			# The missing remainder tells ScrapLine to convert loose shreds once.
			line_record.legacy_shredded = legacy_paid
		state.line.restore(line_record, loads)
		# Use the restored footprint when clearing old pallets. The freshly
		# constructed yard may be on a different grid from the save.
		if not data.line.has("mill_layout"):
			_clear_old_mill_drops(data.line)
		if not data.line.has("repair_layout"):
			_clear_old_repair_drops(data.line)
		# These parts left with a single load in an older yard. Do not spawn
		# them on an empty mount or treat them as additional paid scrap.
		for key: String in state.line.absorbed:
			for id: String in sites.block_manifest[key].components:
				state.line.catalog.erase(id)
		_legacy_walls = data.line.legacy_walls
		_legacy_garage = data.line.legacy_garage
		_omit_fittings(_legacy_walls, SHACK_FITTINGS)
		_omit_fittings(_legacy_garage, GARAGE_FITTINGS)
		_legacy_partition = data.line.legacy_partition
		if _legacy_partition:
			state.line.catalog.erase(PARTITION)
			state.line.catalog.erase(CENTER_POST)
			state.line.catalog[REAR_POST].requires.erase(PARTITION)
		state.purchased.assign(data.purchased)
		state.sound_enabled = data.sound_enabled
		for key in state.backpack:
			state.backpack[key] = int(data.backpack[key])
			state.raw[key] = int(data.raw[key])
		for key in state.refined:
			state.refined[key] = int(data.refined[key])
		state.refinery_fraction = data.refinery_fraction
		_valid_primary = not importing and candidate == path
		if _valid_primary:
			_last_written = text
		elif importing:
			status = "First Block progress imported"
		else:
			status = "Progress recovered from backup"
		return true
	if importing:
		if found:
			status = "Previous save incompatible   /   Original kept"
		return false
	if found:
		status = "Invalid save   /   Starting fresh"
		if FileAccess.file_exists(path):
			var quarantine := path + ".invalid-" + str(Time.get_unix_time_from_system())
			if DirAccess.rename_absolute(path, quarantine) != OK:
				status = "Invalid save   /   Saving disabled"
				path = ""
	return false

func _omit_fittings(legacy: Dictionary, fittings: Dictionary) -> void:
	for wall: String in legacy:
		if state.line.detached(wall):
			for id: String in fittings[wall]:
				state.line.catalog.erase(id)
				state.line.catalog[wall].requires.erase(id)

func _split_support(key: String) -> bool:
	return key.begins_with("CarCab") or key.begins_with("CarHood")

# Convert only the parsed candidate. Malformed candidates must not affect
# the live yard or the next candidate from the temporary file or backup.
func _migrate_vehicles(data: Dictionary) -> bool:
	var record: Variant = data.get("line")
	var block: Variant = data.get("block")
	if not record is Dictionary or not block is Dictionary:
		return false
	if record.has("absorbed"):
		return true
	if (not block.get("removed") is Array or not block.get("partial") is Dictionary
			or not record.get("bolts") is Dictionary or not record.get("dropped") is Dictionary
			or not data.get("purchased") is Array or block.has("legacy_welds")):
		return false
	for id: String in record.bolts:
		if id.begins_with("vehicle_"):
			return false
	record.absorbed = []
	for key in block.removed:
		if not key is String:
			return false
		if _split_support(key):
			record.absorbed.append(key)
	for key: String in block.partial:
		if _split_support(key):
			if not block.has("legacy_welds"):
				block.legacy_welds = {}
			block.legacy_welds[key] = block.partial[key]
	for car in range(1, 4):
		for wheel in range(1, 5):
			var old := "CarWheel%02d%d" % [car, wheel]
			var id := "vehicle_%02d/wheel_%d" % [car, wheel]
			if old not in block.removed and not block.partial.has(old):
				continue
			if "powered" not in data.purchased:
				return false
			if block.partial.has(old):
				# A legacy wheel was one weld with 35 durability. Spread the
				# completed fraction across four lugs in the authored order.
				var hp: Variant = block.partial[old]
				if old in block.removed or not _number(hp) or hp <= 0 or hp >= 35:
					return false
				var work: float = 4.0 * (1.0 - hp / 35.0)
				var lugs := []
				for i in 4:
					lugs.append(clampf(work - i, 0.0, 1.0))
				record.bolts[id] = lugs
				block.partial.erase(old)
				continue
			block.removed.erase(old)
			record.bolts[id] = [1.0, 1.0, 1.0, 1.0]
			var load_id := "block/" + old
			for field in ["held", "shredding"]:
				if record.get(field) == load_id:
					record[field] = id
			if record.dropped.has(load_id):
				if record.dropped.has(id):
					return false
				record.dropped[id] = record.dropped[load_id]
				record.dropped.erase(load_id)
	return true

# Preserve the fraction completed on each side in clockwise screw order.
func _wall_screws(pair: Variant) -> Array:
	if not pair is Array or pair.size() != 2 or not pair.all(_number):
		return []
	return [pair[0], pair[1], pair[1], pair[0]]

# The original Storage and Workshop walls had two bolts and no separately paid inserts.
# Preserve the work on each side, including completed loads in transit.
func _migrate_hall(record: Dictionary, prefix: String, marker: String) -> bool:
	if record.has(marker):
		return record[marker] is bool and record[marker]
	if not record.get("bolts") is Dictionary:
		return false
	for key: String in HALL_WALLS:
		var id := prefix + key
		if record.bolts.has(id):
			var screws := _wall_screws(record.bolts[id])
			if screws.is_empty():
				return false
			record.bolts[id] = screws
	record[marker] = true
	return true

func _migrate_shack(record: Dictionary) -> bool:
	if record.has("legacy_walls"):
		return true
	if not record.get("bolts") is Dictionary:
		return false
	for fittings: Array in SHACK_FITTINGS.values():
		for id: String in fittings:
			if record.bolts.has(id):
				return false
	record.legacy_walls = {}
	for id: String in SHACK_WALLS:
		if record.bolts.has(id):
			var screws := _wall_screws(record.bolts[id])
			if screws.is_empty():
				return false
			if SHACK_FITTINGS.has(id):
				record.legacy_walls[id] = record.bolts[id]
			record.bolts[id] = screws
	return true

func _migrate_garage(record: Dictionary) -> bool:
	if record.has("legacy_garage"):
		return true
	if not record.get("bolts") is Dictionary:
		return false
	var legacy := {}
	for wall: String in GARAGE_FITTINGS:
		for fitting: String in GARAGE_FITTINGS[wall]:
			if record.bolts.has(fitting):
				return false
		if record.bolts.has(wall):
			var screws: Variant = record.bolts[wall]
			if not screws is Array or screws.size() != 4:
				return false
			# Turning a screw must not advance the historical exemption.
			legacy[wall] = screws.duplicate()
	record.legacy_garage = legacy
	return true

func _can_resize(record: Dictionary) -> bool:
	if record.get("steel_frame") != true or not record.get("bolts") is Dictionary or not record.get("dropped") is Dictionary:
		return false
	# All three footprints and the two nearby machines move together.
	# Keep their original mounts if a job or loose pallet is in the way.
	for key: String in record.bolts:
		for prefix: String in ["garage_01_", "repair_01_", "mill_01_", "motor_01/", "pump_01/"]:
			if key.begins_with(prefix):
				return false
	for xyz in record.dropped.values():
		if not xyz is Array or xyz.size() != 3 or not xyz.all(_number) or xyz[0] > 20.5:
			return false
	return true

# Decide before migrating the partition. Preserve old post work and never
# push a new exterior panel through a pallet parked against the old skin.
func _can_add_frame(record: Dictionary) -> bool:
	if record.get("legacy_partition") != false or not record.get("bolts") is Dictionary or not record.get("dropped") is Dictionary:
		return false
	for id in record.bolts:
		if id is String and id.begins_with("garage_01_"):
			return false
	if record.dropped.is_empty():
		return true
	var catalog := ScrapLine.LAYOUT.catalog(true, false)
	for part: Dictionary in catalog.values():
		if part.get("object_id") != "garage_01" or part.kind != "wall" or part.get("partition", false):
			continue
		var bounds := Transform3D(part.basis, part.center) * AABB(-part.size * 0.5, part.size)
		for xyz in record.dropped.values():
			if not xyz is Array or xyz.size() != 3 or not xyz.all(_number):
				return false
			if bounds.grow(0.52).has_point(Vector3(xyz[0], xyz[1], xyz[2])):
				return false
	return true

func _migrate_partition(record: Dictionary) -> bool:
	if record.has("legacy_partition"):
		return true
	if not record.get("bolts") is Dictionary or not record.get("dropped") is Dictionary:
		return false
	if record.bolts.has(PARTITION) or record.bolts.has(CENTER_POST):
		return false
	# Don't add a new prerequisite to an already loosened or removed post.
	record.legacy_partition = record.bolts.has(REAR_POST)
	if record.legacy_partition or record.dropped.is_empty():
		return true
	# Use the shipped mounts, allowing for the pallet and protruding screw
	# heads. A loaded slot may have already omitted these two catalog entries.
	var catalog := ScrapLine.LAYOUT.catalog(false, false)
	for id: String in [PARTITION, CENTER_POST]:
		var part: Dictionary = catalog[id]
		var mount := Transform3D(part.basis, part.center)
		var bounds := mount * AABB(-part.size * 0.5, part.size)
		var clearance := bounds.grow(0.52)
		for xyz in record.dropped.values():
			if not xyz is Array or xyz.size() != 3 or not xyz.all(_number):
				return false
			if clearance.has_point(Vector3(xyz[0], xyz[1], xyz[2])):
				record.legacy_partition = true
				return true
	return true

# Before Mill 05 the corner was open ground. Move only pallets that would
# be embedded in the shell or blocked by the new stair flight. Do this
# after validation and before spawning their bodies, never on a new save.
func _clear_old_mill_drops(record: Dictionary) -> void:
	if record.dropped.is_empty():
		return
	var stairs: Dictionary = state.line.catalog.mill_01_stairs
	var plan: Dictionary = stairs.footprint
	var half: Vector2 = plan.size * 0.5
	var occupied: Array[Vector2] = []
	var conflicts: Array[String] = []
	for id: String in record.dropped:
		var xyz: Array = record.dropped[id]
		var pos: Vector3 = plan.pose.affine_inverse() * Vector3(xyz[0], xyz[1], xyz[2])
		var point := Vector2(pos.x, pos.z)
		var delta := point.abs() - half
		var wall := delta.x < 0.68 and delta.y < 0.68 and maxf(delta.x, delta.y) > -0.68
		var flight: bool = absf(point.x) < stairs.size.x / 2 + 0.54 and absf(point.y) < stairs.size.z / 2 + 0.54
		if wall or flight:
			conflicts.append(id)
		else:
			occupied.append(point)
	# Clear strips beside the mill, then the open floor under its deck.
	var spaces: Array[Vector2] = []
	for x: float in [-4.1, 4.1, -2.0, 2.0]:
		for i in 10:
			spaces.append(Vector2(x, (i - 4.5) * 1.08))
	_move_pallets(record, plan.pose, occupied, conflicts, spaces)

# Use the actual mounted boxes so a pallet in the open notch stays put.
func _clear_old_repair_drops(record: Dictionary) -> void:
	if record.dropped.is_empty():
		return
	var blocks: Array[AABB] = []
	for spec: Dictionary in state.line.catalog.values():
		if spec.get("object_id") != "repair_01" and spec.get("furnished_by") != "repair_01":
			continue
		var pose := Transform3D(spec.basis, spec.center)
		var box := pose * AABB(-spec.size * 0.5, spec.size)
		if box.position.y < 0.6:
			blocks.append(box.grow(0.52))
	var occupied: Array[Vector2] = []
	var conflicts: Array[String] = []
	for id: String in record.dropped:
		var xyz: Array = record.dropped[id]
		var pos := Vector3(xyz[0], 0.14, xyz[2])
		if blocks.any(func(box: AABB) -> bool: return box.has_point(pos)):
			conflicts.append(id)
		else:
			occupied.append(Vector2(pos.x, pos.z))
	var spaces: Array[Vector2] = []
	# Check the clear perimeter aisles first, then the open floor.
	for x: float in [21.15, 29.1, 22.25, 23.35, 24.45, 25.55, 26.65, 27.75]:
		for i in 8:
			var point := Vector3(x, 0.14, -81.75 + i * 1.1)
			if not blocks.any(func(box: AABB) -> bool: return box.has_point(point)):
				spaces.append(Vector2(x, point.z))
	_move_pallets(record, Transform3D.IDENTITY, occupied, conflicts, spaces)

func _move_pallets(record: Dictionary, pose: Transform3D, occupied: Array[Vector2],
		conflicts: Array[String], spaces: Array[Vector2]) -> void:
	for id: String in conflicts:
		while spaces:
			var point: Vector2 = spaces.pop_front()
			if occupied.any(func(other: Vector2) -> bool: return point.distance_squared_to(other) < 1.08):
				continue
			var world := pose * Vector3(point.x, 0.16, point.y)
			record.dropped[id] = [world.x, world.y, world.z]
			break

func _migrate_mixed_batch(data: Dictionary, loads: Dictionary) -> void:
	# Older batches started with electronics inside. Only migrate once the
	# original unpaid balances validate. The next save records the stripped ID.
	var record: Dictionary = data.line
	if record.has("board_counts") or record.shredding == "":
		return
	var id: String = record.shredding
	var spec: Dictionary
	if loads.has(id):
		spec = state.line.wreck_spec(id, loads[id])
	else:
		spec = _catalog_for(record)[id]
	var count := ScrapLine.board_slots(spec)
	if count > 0:
		record.board_counts = {}
		record.board_counts[id] = count
		data.refined.circuits += spec.electronics

func _read(filename: String) -> String:
	var file := FileAccess.open(filename, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return ""
	return file.get_as_text()

func save() -> bool:
	if path.is_empty():
		return false
	var data := _snapshot()
	var text := JSON.stringify(data, "", true, true)
	if text == _last_written and FileAccess.file_exists(path) and _read(path) == text:
		status = ""
		return true
	if not validate(data) or not _write(text):
		status = "Save failed   /   Check local storage"
		save_failed.emit()
		return false
	_last_written = text
	_valid_primary = true
	status = ""
	return true

func _write(text: String) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or _read(temp) != text:
		return false
	# Keep the last known good file. Never rotate a broken primary over a backup.
	if _valid_primary and FileAccess.file_exists(path) and _read(path) == _last_written:
		if DirAccess.copy_absolute(path, path + ".bak.tmp") != OK:
			return false
		if DirAccess.rename_absolute(path + ".bak.tmp", path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(temp, path) == OK

func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)

func _amount(n: Variant) -> bool:
	return _number(n) and n >= 0 and n <= 1000000 and floorf(n) == n

func _amounts(value: Variant, keys: Array) -> bool:
	if not value is Dictionary or value.size() != keys.size():
		return false
	for key in keys:
		if not _amount(value.get(key)):
			return false
	return true

func _ids(value: Variant, allowed: Array) -> bool:
	if not value is Array or value.size() > allowed.size():
		return false
	var seen := {}
	for id in value:
		if not id is String or not id in allowed or seen.has(id):
			return false
		seen[id] = true
	return true

func _used_legacy_circuits(upgrade: String, ids: Variant) -> bool:
	return upgrade == "powered" and ids is Array and ids == ["legacy/circuits"]

func validate(data: Dictionary, loads: Dictionary = {}, legacy_paid: Array[String] = [],
		prior_scrap: Dictionary = {}) -> bool:
	# Validate everything before changing the live game. JSON decodes numbers as floats.
	if data.size() != FIELDS.size() or not data.has_all(FIELDS):
		return false
	if not _number(data.version) or data.version != VERSION:
		return false
	if not _ids(data.purchased, GameState.UPGRADES.keys()):
		return false
	if not data.line is Dictionary:
		return false
	var crafted: Variant = data.line.get("crafted", {})
	if not crafted is Dictionary or not _ids(crafted.keys(), data.purchased):
		return false
	if not data.sound_enabled is bool or not data.block_exited is bool:
		return false
	if not _amounts(data.get("backpack"), state.backpack.keys()) or not _amounts(data.get("raw"), state.raw.keys()):
		return false
	if not _amounts(data.get("refined"), state.refined.keys()):
		return false
	var fraction: Variant = data.get("refinery_fraction")
	if not _number(fraction) or fraction < 0 or fraction >= 1:
		return false
	if data.raw.scrap + data.raw.electronics == 0 and fraction != 0:
		return false
	var capacity := state.starting_capacity
	var spent := Vector2i.ZERO
	for id: String in data.purchased:
		var item := GameState.UPGRADES[id]
		if item.prerequisite != "" and item.prerequisite not in data.purchased:
			return false
		if not crafted.has(id) and OLD_COSTS.has(id):
			spent += OLD_COSTS[id]
		elif _used_legacy_circuits(id, crafted.get(id)):
			spent += Vector2i(item.metal, 10)
		else:
			spent += Vector2i(item.metal, item.circuits)
		capacity = maxi(capacity, item.capacity)
	if data.backpack.scrap + data.backpack.electronics > capacity:
		return false
	# Fully processed loads have no physical owner. Live mixed loads may
	# have already paid for individual boards, but never for casing metal.
	var removed := {}
	if not _block_progress(data, removed):
		return false
	var earned := _line_yield(data, removed, loads, legacy_paid, prior_scrap)
	if earned.x < 0:
		return false
	var rate := ScrapLine.SCRAP_PER_INGOT
	for id: String in removed:
		if loads.has(id):
			continue
		var part: PartDefinition = removed[id]
		earned += Vector2i(part.yield_items.get("scrap", 0) * rate, part.yield_items.get("electronics", 0))
	# Reconcile in scrap. Pending jobs, old refinery inputs, purchases and
	# finished metal (including carried and shelved bars) are whole ingots.
	var loose := int(data.line.output + data.line.shreds)
	if not data.line.has("scrap_remainder"):
		loose *= rate
	var ingots := int(data.line.pending + spent.x + data.backpack.scrap + data.raw.scrap + data.refined.metal)
	return (earned.x == loose + data.line.get("scrap_remainder", 0) + ingots * rate
		and earned.y == spent.y + data.backpack.electronics + data.raw.electronics + data.refined.circuits)

const INVALID := Vector2i(-1, -1)

func _valid_bench(work: Array, kind: String) -> bool:
	# Pre-crafting jobs had two or four independent screws followed by five
	# ordered steps. The load retired immediately on the final lift.
	var screws := 2 if kind == "board" else 4
	if work.size() != screws + 5:
		return false
	var incomplete := false
	for i in work.size():
		if not _number(work[i]) or work[i] < 0 or work[i] > 1:
			return false
		if i >= screws and incomplete and work[i] > 0:
			return false
		if work[i] < 1:
			incomplete = true
	return work.back() < 1

# Validate against this save's recipe, including wrecks absent from the live catalog.
func _valid_owner(record: Dictionary, spec: Dictionary, id: String, done: int) -> bool:
	var slots := ScrapLine.board_slots(spec)
	if done > slots or (done > 0 and spec.metal == 0):
		return false
	if record.get("bench_id", "") == id:
		if slots > 0:
			if done == slots or (spec.metal > 0 and not record.has("board_counts")):
				return false
			return _valid_bench(record.bench_work, "board")
		return spec.kind == "motor" and _valid_bench(record.bench_work, "motor")
	if record.shredding == id:
		if spec.kind == "motor":
			return not record.has("bench_id")
		return spec.metal > 0 and (done == slots or not record.has("board_counts"))
	# Migrated interrupted jobs can return to inventory with some boards paid.
	# Empty casings are scrap and can no longer occupy a component shelf.
	if done > 0 and done == slots and record.get("racked_parts", {}).has(id):
		return false
	return done == 0 or done == slots or record.has("crafted")

# Structural supports live in the block snapshot, while their removable
# components are persisted with per-fastener work in the factory line.
func _vehicle_progress(block: Dictionary, record: Dictionary, detached: Dictionary) -> bool:
	if not _ids(record.get("absorbed"), block.removed):
		return false
	var legacy: Variant = block.get("legacy_welds", {})
	if not legacy is Dictionary:
		return false
	for key: String in legacy:
		if (not _split_support(key) or not block.partial.has(key)
				or not _number(legacy[key]) or legacy[key] != block.partial[key]):
			return false
	for key: String in record.absorbed:
		if not _split_support(key):
			return false
	for key: String in block.removed + block.partial.keys():
		for id: String in sites.block_manifest[key].components:
			if key in record.absorbed:
				if record.bolts.has(id):
					return false
			elif not legacy.has(key) and not detached.has(id):
				return false
	return true

# Only unchanged historical work can predate the new prerequisites. Completed
# legacy walls account for their fittings without any extra yield.
func _valid_legacy_walls(record: Dictionary, detached: Dictionary, field: String, fittings: Dictionary) -> bool:
	var legacy: Variant = record.get(field)
	if not legacy is Dictionary:
		return false
	for wall in legacy:
		if not fittings.has(wall) or not record.bolts.has(wall):
			return false
		var work: Variant = _wall_screws(legacy[wall]) if field == "legacy_walls" else legacy[wall]
		if not work is Array or record.bolts[wall] != work:
			return false
		if detached.has(wall):
			for fitting: String in fittings[wall]:
				if record.bolts.has(fitting):
					return false
	return true

func _migrate_washer_base(record: Dictionary) -> void:
	# Older washers had two bottom bolts. Preserve the load's owner if
	# released, otherwise the frame is still waiting at the machine.
	var id := "washer_01/base"
	if not record.get("bolts") is Dictionary:
		return
	var work: Variant = record.bolts.get(id)
	if work is Array and work.size() == 2 and work.all(_number) and work.min() >= 0 and work.max() <= 1:
		if work.min() == 1:
			record.bolts[id] = []
		else:
			record.bolts.erase(id)

func _catalog_for(record: Dictionary) -> Dictionary:
	var frame: bool = record.get("steel_frame", false)
	var wide: bool = record.get("wide_cells", false)
	var history := ScrapLine.appliance_history(record)
	if frame == state.line.steel_frame and wide == state.line.wide_cells and history == state.line.legacy_appliances:
		return state.line.catalog
	return ScrapLine.LAYOUT.catalog(frame, wide, history)

func _valid_position(xyz: Variant) -> bool:
	return (xyz is Array and xyz.size() == 3 and xyz.all(_number)
		and ScrapLine.valid_drop(Vector3(xyz[0], xyz[1], xyz[2])))

func _valid_storage(record: Dictionary, metal: int, catalog: Dictionary, removed: Dictionary) -> bool:
	var held: Variant = record.get("held_iron", 0)
	var stored: Variant = record.get("racked_iron", 0)
	if not _amount(held) or held > ScrapLine.SETTINGS.iron_batch:
		return false
	if not _amount(stored) or stored > ScrapLine.SETTINGS.iron_capacity or stored + held > metal:
		return false
	if held > 0 and (record.get("held") != "" or record.get("held_device", "") != ""):
		return false
	var slots: Variant = record.get("racked_parts", {})
	if not slots is Dictionary:
		return false
	# Wreck recipes are reconstructed on load, after validation. Resolve them
	# from the saved block here without changing the live catalog.
	var shelved := {}
	for id in slots:
		if removed.has(id):
			shelved[id] = state.line.wreck_spec(id, removed[id])
		elif catalog.has(id):
			shelved[id] = catalog[id]
	return Slots.valid(slots, record.dropped, shelved)

# Claim an ingredient only after all live owners have been accounted for.
# Erasing it from the local yield pools prevents both reuse and scrap payout.
func _claim_crafted(crafted: Dictionary, detached: Dictionary, removed: Dictionary,
		loads: Dictionary, catalog: Dictionary) -> bool:
	for upgrade: String in crafted:
		var ids: Variant = crafted[upgrade]
		if not ids is Array or upgrade in GameState.LEGACY_UPGRADES:
			return false
		if _used_legacy_circuits(upgrade, ids):
			continue
		var recipe := GameState.UPGRADES[upgrade].ingredients
		if ids.size() != recipe.size():
			return false
		for i in ids.size():
			var id: Variant = ids[i]
			if not id is String:
				return false
			var spec: Dictionary
			if detached.erase(id):
				spec = catalog[id]
			elif removed.has(id) and not loads.has(id):
				spec = state.line.wreck_spec(id, removed[id])
				removed.erase(id)
			else:
				return false
			if not Slots.matches_ingredient(spec, recipe[i]):
				return false
	return true

func _valid_devices(record: Dictionary, catalog: Dictionary, detached: Dictionary) -> bool:
	var held: Variant = record.get("held_device", "")
	var positions: Variant = record.get("device_positions", {})
	var turns: Variant = record.get("device_turns", {})
	if not held is String or not positions is Dictionary or not turns is Dictionary:
		return false
	if held == "" and positions.is_empty() and turns.is_empty():
		return true
	if held != "" and record.get("held") != "":
		return false
	# A moved assembly can later be dismantled completely. Its old position
	# remains valid, but lifting it requires at least one attached component.
	var devices := {}
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if ScrapLine.device_part(spec):
			var object_id: String = spec.object_id
			devices[object_id] = not detached.has(id) or devices.get(object_id, false)
	if held != "" and not devices.get(held, false):
		return false
	for object_id in positions:
		if not devices.has(object_id) or not _valid_position(positions[object_id]):
			return false
	for object_id in turns:
		if not devices.has(object_id) or not _amount(turns[object_id]) or turns[object_id] > 3:
			return false
	return true

# Buildings, vehicles and appliances store per-fastener progress. Other block loads
# derive their removal state from the assembly snapshot below.
func _line_yield(data: Dictionary, removed: Dictionary, loads: Dictionary, legacy_paid: Array[String],
		prior_scrap: Dictionary) -> Vector2i:
	var record: Variant = data.get("line")
	if not record is Dictionary or not record.get("bolts") is Dictionary or not record.get("dropped") is Dictionary:
		return INVALID
	if not record.get("legacy_partition") is bool:
		return INVALID
	if record.legacy_partition and (record.bolts.has(PARTITION) or record.bolts.has(CENTER_POST)):
		return INVALID
	var frame: Variant = record.get("steel_frame", false)
	if not frame is bool or (frame and record.legacy_partition):
		return INVALID
	var wide: Variant = record.get("wide_cells", false)
	if not wide is bool or (wide and not frame):
		return INVALID
	var history: Variant = record.get("legacy_appliances", [])
	if not _ids(history, ScrapLine.LAYOUT.LEGACY_APPLIANCES.keys() + ScrapLine.LAYOUT.RETIRED_DEVICES):
		return INVALID
	if not record.get("separate_covers", false) is bool or not record.get("shared_heaters", false) is bool:
		return INVALID
	if ("microwave_01" in history and "microwave_v2" in history) or ("washer_01" in history and "washer_v2" in history):
		return INVALID
	var catalog := _catalog_for(record)
	var detached := {}
	for id in record.bolts:
		var work: Variant = record.bolts[id]
		if not catalog.has(id) or not work is Array or work.size() != catalog[id].get("bolts", -1):
			return INVALID
		for i in work.size():
			var value: Variant = work[i]
			if not _number(value) or value < 0 or value > 1:
				return INVALID
			if value > 0 and not Connections.can_work(catalog[id].connections[i], data.purchased):
				return INVALID
		if work.is_empty() or work.min() == 1.0:
			detached[id] = true
	if not _valid_devices(record, catalog, detached):
		return INVALID
	var ready: Variant = record.get("ready", [])
	if not _ids(ready, detached.keys()):
		return INVALID
	for id in ready:
		if not ScrapLine.device_part(catalog[id]) and not catalog[id].has("footprint"):
			return INVALID
	if not _vehicle_progress(data.block, record, detached):
		return INVALID
	if not _valid_legacy_walls(record, detached, "legacy_walls", SHACK_FITTINGS):
		return INVALID
	if not _valid_legacy_walls(record, detached, "legacy_garage", GARAGE_FITTINGS):
		return INVALID
	for id in record.bolts:
		if record.legacy_walls.has(id) or record.legacy_garage.has(id):
			continue
		if (SHACK_FITTINGS.has(id) or GARAGE_FITTINGS.has(id)) and catalog[id].requires.is_empty():
			# This live catalog has already omitted a legacy panel's fittings.
			return INVALID
		if id == REAR_POST and not record.legacy_partition and not detached.has(PARTITION):
			return INVALID
		for required in catalog[id].requires:
			if record.legacy_partition and id == REAR_POST and required == PARTITION:
				continue
			if not detached.has(required) or required in ready:
				return INVALID
	var active: Array = record.dropped.keys()
	for id in active:
		if not _valid_position(record.dropped[id]):
			return INVALID
	if not _valid_storage(record, int(data.refined.metal), catalog, removed):
		return INVALID
	active.append_array(ready)
	for key in ["held", "shredding"]:
		var id: Variant = record.get(key)
		if not id is String:
			return INVALID
		if id != "":
			active.append(id)
	# Older motor batches lack both bench fields. Keep them paired on new saves.
	if record.has("bench_id") != record.has("bench_work"):
		return INVALID
	if record.has("bench_id"):
		if not record.bench_id is String or not record.bench_work is Array:
			return INVALID
		if record.bench_id != "":
			active.append(record.bench_id)
		elif not record.bench_work.is_empty():
			return INVALID
	var counts: Variant = record.get("board_counts", {})
	if not counts is Dictionary or counts.size() > active.size():
		return INVALID
	for id in counts:
		if not id in active or id in ready or not _amount(counts[id]) or counts[id] == 0:
			return INVALID
	var earned := Vector2i.ZERO
	for id in active:
		var spec: Dictionary
		if detached.erase(id):
			spec = catalog[id]
		elif removed.has(id) and not loads.has(id):
			loads[id] = removed[id]
			spec = state.line.wreck_spec(id, removed[id])
		else:
			return INVALID
		var done := int(counts.get(id, 0))
		if not _valid_owner(record, spec, id, done):
			return INVALID
		earned.y += ScrapLine.paid_electronics(spec, done)
	if not _claim_crafted(record.get("crafted", {}), detached, removed, loads, catalog):
		return INVALID
	for key in ["output", "shreds", "pending"]:
		if not _amount(record.get(key)):
			return INVALID
	for key in ["shred_fraction", "melt_fraction"]:
		var fraction: Variant = record.get(key)
		if not _number(fraction) or fraction < 0 or fraction >= 1:
			return INVALID
	if (record.shredding == "" and record.shred_fraction != 0) or (record.pending == 0 and record.melt_fraction != 0):
		return INVALID
	# Only ownerless, unclaimed parts can have paid out at an earlier rate.
	var modern: bool = record.has("scrap_remainder")
	if modern != record.has("legacy_shredded"):
		return INVALID
	if modern and (not _amount(record.scrap_remainder) or record.scrap_remainder >= ScrapLine.SCRAP_PER_INGOT
			or not _ids(record.legacy_shredded, detached.keys())):
		return INVALID
	# The first scrap standard predates the washer price changes. Record the
	# old amount only for affected loads that had already left the Shredder.
	var first_standard: bool = modern and not record.has("prior_scrap")
	var prior: Variant = record.get("prior_scrap", {})
	if record.has("prior_scrap") and (not modern or not prior is Dictionary or not _ids(prior.keys(), detached.keys())):
		return INVALID
	for id: String in detached:
		var spec: Dictionary = catalog[id]
		var previous := int(spec.metal) * ScrapLine.SCRAP_PER_INGOT
		var scrap := ScrapLine.scrap_for(spec)
		if not modern:
			if previous != scrap:
				legacy_paid.append(id)
			scrap = previous
		elif id in record.legacy_shredded:
			if prior.has(id) or previous == ScrapLine.scrap_for(spec, first_standard):
				return INVALID
			scrap = previous
		elif first_standard:
			var original := ScrapLine.scrap_for(spec, true)
			if original != scrap:
				prior_scrap[id] = original
				scrap = original
		elif prior.has(id):
			if not _amount(prior[id]) or prior[id] == scrap or prior[id] != ScrapLine.scrap_for(spec, true):
				return INVALID
			scrap = int(prior[id])
		earned += Vector2i(scrap, spec.electronics)
	return earned

func _block_progress(data: Dictionary, removed: Dictionary) -> bool:
	var progress: Variant = data.block
	var manifest := sites.block_manifest
	if not progress is Dictionary or not _ids(progress.get("removed"), manifest.keys()):
		return false
	if not progress.get("partial") is Dictionary:
		return false
	if data.block_exited and "Gate" not in progress.removed:
		return false
	for key in progress.removed + progress.partial.keys():
		if not manifest.has(key) or (not data.block_exited and key.begins_with("Fence")):
			return false
		var part: PartDefinition = manifest[key].data
		if not Connections.can_work(part.connection, data.purchased) or (part.tier > 1 and "powered" not in data.purchased):
			return false
		for required in manifest[key].requires:
			if required not in progress.removed:
				return false
		if progress.partial.has(key):
			var hp: Variant = progress.partial[key]
			if key in progress.removed or not _number(hp) or hp <= 0 or hp >= part.durability:
				return false
		else:
			removed["block/" + key] = part
	return true
